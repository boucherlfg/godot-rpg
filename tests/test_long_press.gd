extends "res://tests/test_base.gd"
## Touch screens: holding a finger still for half a second is a right click (interact); taps and drags are not.

func _touch(pressed: bool, at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION # (a touch pretends to be the mouse)
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	return e


func _move(at: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.position = at
	return e


func run() -> void:
	var lp: Control = main.long_press
	check(lp != null and lp.touch_only, "there is a long press handler, for touches only")
	var fired := [0]
	var where := [Vector2.ZERO]
	lp.fired.connect(func(p): fired[0] += 1; where[0] = p)

	# A tap is not a long press.
	lp.handle_event(_touch(true, Vector2(200, 300)))
	lp._process(0.2)
	lp.handle_event(_touch(false, Vector2(200, 300)))
	lp._process(1.0)
	check(fired[0] == 0 and lp.held < 0.0, "a tap (lifted early) does nothing")

	# Holding still does.
	lp.handle_event(_touch(true, Vector2(200, 300)))
	lp._process(0.3)
	check(fired[0] == 0 and lp.held > 0.0, "not yet after 0.3 s")
	main.player.moving = true
	lp._process(0.25)
	check(fired[0] == 1 and where[0] == Vector2(200, 300), "after half a second it goes off, where the finger is")
	check(lp.injected == 1 and lp.held < 0.0, "and makes one right click")
	check(not main.player.moving, "the player stops walking (the tap is undone)")
	lp._process(1.0)
	check(fired[0] == 1, "it only goes off once per press")

	# A drag is not a long press.
	lp.handle_event(_touch(true, Vector2(200, 300)))
	lp.handle_event(_move(Vector2(200, 300) + Vector2(60, 0)))
	lp._process(1.0)
	check(fired[0] == 1 and lp.held < 0.0, "dragging the finger cancels it")
	# A small wobble is fine.
	lp.handle_event(_touch(true, Vector2(200, 300)))
	lp.handle_event(_move(Vector2(200, 300) + Vector2(8, 5)))
	lp._process(0.6)
	check(fired[0] == 2, "a small wobble does not")

	# A real mouse has a right button: no long press. Its own events are ignored.
	var mouse := _touch(true, Vector2(50, 50))
	mouse.device = 0
	lp.handle_event(mouse)
	lp._process(1.0)
	check(fired[0] == 2, "a real mouse press is not a long press")
	var own := _touch(true, Vector2(50, 50))
	own.device = lp.SYNTHETIC
	lp.handle_event(own)
	lp._process(1.0)
	check(fired[0] == 2, "and its own injected events are ignored")

	# End to end: a long press in the world casts the armed power there, like a right click.
	main.player.dead = false
	main.player.powers["creation"] = true
	main.player.armed_power = "creation"
	main.creation_panel.select("tree")
	var inv: Transform2D = main.get_viewport().get_canvas_transform().affine_inverse()
	var screen := Vector2.INF
	for x in range(300, 800, 30):
		for y in range(200, 500, 30):
			if screen == Vector2.INF and main.prop_legal("tree", inv * Vector2(x, y)):
				screen = Vector2(x, y)
	check(screen != Vector2.INF, "(a legal spot for a tree is on screen)")
	lp.handle_event(_touch(true, screen))
	lp._process(0.6)
	for i in 3:
		await process_frame
	check(main.creation_busy, "a long press with Creation armed and a tree chosen starts the cast")
	main.player.armed_power = ""

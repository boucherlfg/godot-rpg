extends "res://tests/test_base.gd"
## Explore mode: the camera detaches, pans with the drag, zooms with the wheel, and recenters when switched off.

func run() -> void:
	main.explore_btn.set_on(true)
	check(main.player.exploring and main.cam.top_level, "explore detaches the camera and stops player input")
	var start: Vector2 = main.cam.global_position
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(-100, 0)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	main._unhandled_input(drag)
	check(main.cam.global_position.is_equal_approx(start + Vector2(100, 0)), "dragging left moves the camera right")
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	main._unhandled_input(wheel)
	check(main.cam.zoom.x < 1.0, "scrolling down zooms out")
	main.explore_btn.set_on(false)
	check(main.cam.zoom == Vector2.ONE and main.cam.position == Vector2.ZERO and not main.cam.top_level, "turning it off recenters on the player")

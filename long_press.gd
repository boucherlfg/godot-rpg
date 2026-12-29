extends Control
## Touch screens have no right button: holding a finger still for HOLD seconds does a right click there (interact: attack,
## pick up, open, eat, cast the armed power...). The tap that started it is cancelled (the player stops walking), then a
## right click is injected at the same place, so it works in the world and on every panel alike. A ring around the finger
## shows how long is left. Moving the finger more than SLOP (a drag), or lifting it early, cancels it. Only touches count
## (a real mouse has a right button); `touch_only` is off in tests.

signal fired(screen_pos: Vector2) # the long press went off (main stops the player walking)

const HOLD := 0.5
const SLOP := 24.0 # screen pixels the finger may wander
const SHOW_AFTER := 0.15 # the ring appears after this long
const SYNTHETIC := 4242 # device id of the events this makes (it ignores its own)

var touch_only := true
var pos := Vector2.ZERO # where the finger is (viewport coordinates)
var held := -1.0 # seconds the finger has been down, or -1
var injected := 0 # how many right clicks it has made


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resize()
	get_viewport().size_changed.connect(_resize)


func _resize() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


func _input(event: InputEvent) -> void:
	handle_event(event)


func handle_event(e: InputEvent) -> void:
	if e.device == SYNTHETIC:
		return # its own events
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if not touch_only or e.device == InputEvent.DEVICE_ID_EMULATION: # (a touch pretends to be the mouse)
				pos = e.position
				held = 0.0
		else:
			held = -1.0
			queue_redraw()
	elif e is InputEventMouseMotion and held >= 0.0 and e.position.distance_to(pos) > SLOP:
		held = -1.0 # a drag, not a press
		queue_redraw()


func _process(delta: float) -> void:
	if held < 0.0:
		return
	held += delta
	queue_redraw()
	if held >= HOLD:
		_fire()


func _fire() -> void:
	held = -1.0
	queue_redraw()
	fired.emit(pos)
	# let go of the left button (undoing the tap), then right click at the same place
	var motion := InputEventMouseMotion.new() # (so that the game knows where the "mouse" is)
	motion.device = SYNTHETIC
	motion.position = pos
	motion.global_position = pos
	Input.parse_input_event(motion)
	_inject(MOUSE_BUTTON_LEFT, false)
	_inject(MOUSE_BUTTON_RIGHT, true)
	_inject(MOUSE_BUTTON_RIGHT, false)
	injected += 1
	Input.vibrate_handheld(30)


func _inject(button: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = SYNTHETIC
	e.position = pos
	e.global_position = pos
	e.button_index = button
	e.pressed = pressed
	e.button_mask = (MOUSE_BUTTON_MASK_RIGHT if button == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT) if pressed else 0
	Input.parse_input_event(e)


func _draw() -> void:
	if held < SHOW_AFTER:
		return
	var k := clampf(held / HOLD, 0.0, 1.0)
	draw_arc(pos, 34.0, -PI / 2.0, -PI / 2.0 + TAU * k, 32, Color(1, 1, 1, 0.85), 4.0)
	draw_arc(pos, 34.0, 0.0, TAU, 32, Color(1, 1, 1, 0.2), 2.0)

extends Control
## Game speed buttons, top right: freeze (the world stops), play (normal speed) and fast forward (3x). Icons are drawn.

const BTN := Vector2(44, 34)
const GAP := 6.0
const MARGIN := 12.0
const SPEEDS := [0.0, 1.0, 3.0] # freeze, play, fast forward
const KEY_LABELS := ["Spc", "", "F"] # the keyboard shortcuts (see main.gd), shown in the corner of the buttons


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(BTN.x * SPEEDS.size() + GAP * (SPEEDS.size() - 1), BTN.y)
	get_viewport().size_changed.connect(_reposition)
	_reposition()


func _reposition() -> void:
	position = Vector2(get_viewport_rect().size.x - size.x - MARGIN, MARGIN)


func _rect(i: int) -> Rect2:
	return Rect2(i * (BTN.x + GAP), 0, BTN.x, BTN.y)


## Whether a screen position is over the buttons.
func contains(screen_pos: Vector2) -> bool:
	return visible and Rect2(position, size).has_point(screen_pos)


## Space: freezes the world, or lets it run again.
func toggle_freeze() -> void:
	Engine.time_scale = SPEEDS[1] if is_zero_approx(Engine.time_scale) else SPEEDS[0]
	queue_redraw()


## F: fast forward, or back to normal speed.
func toggle_fast() -> void:
	Engine.time_scale = SPEEDS[1] if is_equal_approx(Engine.time_scale, SPEEDS[2]) else SPEEDS[2]
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in SPEEDS.size():
			if _rect(i).has_point(event.position):
				Engine.time_scale = SPEEDS[i]
				queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		accept_event() # no clicks fall through to the world


func _process(_delta: float) -> void:
	queue_redraw() # the speed can also change elsewhere


func _draw() -> void:
	for i in SPEEDS.size():
		var r := _rect(i)
		var active := is_equal_approx(Engine.time_scale, SPEEDS[i])
		draw_rect(r, Color(0.08, 0.08, 0.12, 0.85))
		draw_rect(r, Color("ffd54f") if active else Color(0.75, 0.75, 0.8, 0.6), false, 3.0 if active else 1.5)
		var c := r.get_center()
		var col := Color("ffd54f") if active else Color(0.85, 0.85, 0.9)
		if KEY_LABELS[i] != "":
			draw_string(ThemeDB.fallback_font, r.position + Vector2(3, 11), KEY_LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.6))
		var tri := func(x: float) -> void:
			draw_colored_polygon(PackedVector2Array([c + Vector2(x - 6, -9), c + Vector2(x + 6, 0), c + Vector2(x - 6, 9)]), col)
		if i == 0: # two bars
			draw_rect(Rect2(c + Vector2(-8, -9), Vector2(5, 18)), col)
			draw_rect(Rect2(c + Vector2(3, -9), Vector2(5, 18)), col)
		elif i == 1:
			tri.call(1.0)
		else:
			tri.call(-6.0)
			tri.call(6.0)

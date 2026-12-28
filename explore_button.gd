extends Control
## Magnifier button, top right next to the speed buttons. While on, the camera lets go of the player:
## drag to pan and scroll to zoom (see main.gd). Pressing it again recenters on the player.

signal toggled(on: bool)

const BTN := Vector2(44, 34)
const MARGIN := 12.0
const SPEED_PANEL_W := 144.0 # width of speed_panel.gd

var on := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = BTN
	get_viewport().size_changed.connect(_reposition)
	_reposition()


func _reposition() -> void:
	position = Vector2(get_viewport_rect().size.x - SPEED_PANEL_W - MARGIN * 2.0 - BTN.x, MARGIN)


func contains(screen_pos: Vector2) -> bool:
	return visible and Rect2(position, size).has_point(screen_pos)


func set_on(v: bool) -> void:
	if v == on:
		return
	on = v
	queue_redraw()
	toggled.emit(on)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			set_on(not on)
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.85))
	draw_rect(Rect2(Vector2.ZERO, size), Color("ffd54f") if on else Color(0.75, 0.75, 0.8, 0.6), false, 3.0 if on else 1.5)
	var col := Color("ffd54f") if on else Color(0.85, 0.85, 0.9)
	var c := size / 2.0 + Vector2(-2, -2)
	draw_arc(c, 8.0, 0.0, TAU, 20, col, 2.5)
	draw_line(c + Vector2(6, 6), c + Vector2(12, 12), col, 3.5)
	draw_string(ThemeDB.fallback_font, Vector2(3, 11), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.6)) # its keyboard shortcut

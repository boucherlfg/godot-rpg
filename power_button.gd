extends Control
## A button for a power that is aimed (armed, then right-click a target). Sits left of the explore button.
## The icon is drawn. While armed it is highlighted and a hint shows under it.

signal toggled(power: String, on: bool)

const BTN := Vector2(44, 34)
const MARGIN := 12.0
const SPEED_PANEL_W := 144.0 # width of speed_panel.gd
const KEYS := {"creation": "G", "life": "L"} # the keyboard shortcuts (see main.gd)
const HINTS := {"creation": "Right-click: grow something immature, or place the chosen prop (Esc to cancel)", "life": "Choose a creature, then right-click the ground (Esc to cancel)"}

var power := "creation"
var slot := 1 # 0 would be where the explore button is
var on := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = BTN
	get_viewport().size_changed.connect(_reposition)
	_reposition()


func _reposition() -> void:
	position = Vector2(get_viewport_rect().size.x - SPEED_PANEL_W - MARGIN * 2.0 - BTN.x - (BTN.x + 6.0) * slot, MARGIN)


func contains(screen_pos: Vector2) -> bool:
	return visible and Rect2(position, size).has_point(screen_pos)


func set_on(v: bool) -> void:
	if v == on:
		return
	on = v
	queue_redraw()
	toggled.emit(power, on)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			set_on(not on)
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.85))
	draw_rect(Rect2(Vector2.ZERO, size), Color("ffd54f") if on else Color(0.75, 0.75, 0.8, 0.6), false, 3.0 if on else 1.5)
	var col := Color("9be564") if not on else Color("c8ff8a")
	var c := size / 2.0
	if power == "life": # a heart
		col = Color("ff6f8e") if not on else Color("ffb0c2")
		draw_circle(c + Vector2(-5, -3), 6.0, col)
		draw_circle(c + Vector2(5, -3), 6.0, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10.5, 0), c + Vector2(10.5, 0), c + Vector2(0, 12)]), col)
	else: # a sprout: stem and two leaves
		draw_line(c + Vector2(0, 11), c + Vector2(0, -2), col, 3.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -2), c + Vector2(-11, -6), c + Vector2(-9, -12), c + Vector2(0, -6)]), col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(10, -9), c + Vector2(11, -15), c + Vector2(0, -8)]), col)
	draw_string(ThemeDB.fallback_font, Vector2(3, 11), KEYS.get(power, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.6))
	if on:
		var font := ThemeDB.fallback_font
		var hint: String = HINTS.get(power, "")
		draw_string(font, Vector2(size.x - font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, size.y + 18), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.9))

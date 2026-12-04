extends Control
## Inventory bar drawn at the bottom of the screen. Select a slot by clicking it,
## pressing 1-9/0, or scrolling the mouse wheel.

const SLOT := 56.0
const GAP := 6.0
const MARGIN := 12.0
const ICON_SCALE := 2.0
const ICONS := {"axe": 0, "log": 1}

var inventory: Node
var icons: Texture2D = preload("res://assets/items.png")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var n: int = inventory.SLOT_COUNT
	size = Vector2(n * SLOT + (n - 1) * GAP, SLOT)
	inventory.changed.connect(queue_redraw)
	get_viewport().size_changed.connect(_reposition)
	_reposition()


func _reposition() -> void:
	var vs := get_viewport_rect().size
	position = Vector2((vs.x - size.x) / 2.0, vs.y - SLOT - MARGIN)


func _slot_rect(i: int) -> Rect2:
	return Rect2(i * (SLOT + GAP), 0, SLOT, SLOT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in inventory.SLOT_COUNT:
			if _slot_rect(i).has_point(event.position):
				inventory.selected = i
				accept_event()
				return


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			inventory.selected = event.keycode - KEY_1
		elif event.keycode == KEY_0:
			inventory.selected = 9
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			inventory.selected -= 1
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			inventory.selected += 1


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in inventory.SLOT_COUNT:
		var r := _slot_rect(i)
		var sel: bool = i == inventory.selected
		draw_rect(r, Color(0.08, 0.08, 0.12, 0.8))
		draw_rect(r, Color("ffd54f") if sel else Color(0.75, 0.75, 0.8, 0.6), false, 3.0 if sel else 1.5)
		draw_string(font, r.position + Vector2(5, 14), str((i + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.8))
		var s: Dictionary = inventory.slots[i]
		if s.is_empty():
			continue
		var idx: int = ICONS[s["item"]]
		var isz := 16.0 * ICON_SCALE
		var dst := Rect2(r.position + (Vector2(SLOT, SLOT) - Vector2(isz, isz)) / 2.0, Vector2(isz, isz))
		draw_texture_rect_region(icons, dst, Rect2(idx * 16, 0, 16, 16))
		if s["count"] > 1:
			draw_string(font, r.position + Vector2(0, SLOT - 5), str(s["count"]), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 5, 14, Color.WHITE)

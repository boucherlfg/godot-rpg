extends Control
## Inventory bar drawn at the bottom of the screen. Select a slot by clicking it,
## pressing 1-9/0, or scrolling the mouse wheel.

const SLOT := 56.0
const GAP := 6.0
const MARGIN := 12.0
const ICON_SCALE := 2.0

signal drop_requested(slot: int, screen_pos: Vector2) # an item was dragged out of the bar into the world
signal eat_requested(slot: int) # right-click on a slot

const DRAG_START := 6.0 # pixels the mouse must move before a press becomes a drag

var inventory: Node
var icons: Texture2D = preload("res://assets/items.png")
var press_slot := -1 # slot the left button went down on
var press_pos := Vector2.ZERO
var drag_from := -1 # slot being dragged, or -1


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


## Slot index under a screen position, or -1 (also -1 in the gaps between slots).
func slot_at(screen_pos: Vector2) -> int:
	var local := screen_pos - position
	for i in inventory.SLOT_COUNT:
		if _slot_rect(i).has_point(local):
			return i
	return -1


## Whether a screen position is over the inventory bar.
func contains(screen_pos: Vector2) -> bool:
	return Rect2(position, size).has_point(screen_pos)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			for i in inventory.SLOT_COUNT:
				if _slot_rect(i).has_point(event.position):
					eat_requested.emit(i)
					break
		accept_event() # the bar's right clicks never reach the world
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for i in inventory.SLOT_COUNT:
				if _slot_rect(i).has_point(event.position):
					inventory.selected = i
					press_slot = i
					press_pos = event.position
					accept_event()
					return
		else:
			# The release is delivered here even when the mouse is outside the bar.
			if drag_from >= 0:
				_finish_drag(position + event.position)
			press_slot = -1
			drag_from = -1
			queue_redraw()
			accept_event()
	elif event is InputEventMouseMotion and press_slot >= 0:
		if drag_from < 0 and event.position.distance_to(press_pos) > DRAG_START \
				and not inventory.slots[press_slot].is_empty():
			drag_from = press_slot
		if drag_from >= 0:
			queue_redraw()


## Dropped on a slot: move/merge/swap. Dropped in the world: drop the stack on the ground.
func _finish_drag(screen_pos: Vector2) -> void:
	var target := slot_at(screen_pos)
	if target >= 0:
		inventory.move(drag_from, target)
		inventory.selected = target
	elif not contains(screen_pos):
		drop_requested.emit(drag_from, screen_pos)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.has_meta("exploring") and event is InputEventMouseButton:
		return # the wheel zooms the camera in explore mode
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
		var idx: int = inventory.icon_index(s["item"])
		var isz := 16.0 * ICON_SCALE
		var dst := Rect2(r.position + (Vector2(SLOT, SLOT) - Vector2(isz, isz)) / 2.0, Vector2(isz, isz))
		var fade := Color(1, 1, 1, 0.3 if i == drag_from else 1.0) # the slot being dragged looks empty-ish
		draw_texture_rect_region(icons, dst, Rect2(idx * 16, 0, 16, 16), fade)
		if s["count"] > 1:
			draw_string(font, r.position + Vector2(0, SLOT - 5), str(s["count"]), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 5, 14, Color(1, 1, 1, fade.a))
	if drag_from >= 0:
		_draw_drag(font)


## The stack being dragged follows the cursor; the slot it would land in is highlighted.
func _draw_drag(font: Font) -> void:
	var mouse := get_local_mouse_position()
	var target := slot_at(mouse + position)
	if target >= 0:
		draw_rect(_slot_rect(target), Color(1, 1, 1, 0.9), false, 2.5)
	var s: Dictionary = inventory.slots[drag_from]
	if s.is_empty():
		return
	var idx: int = inventory.icon_index(s["item"])
	var isz := 16.0 * ICON_SCALE * 1.15
	draw_texture_rect_region(icons, Rect2(mouse - Vector2(isz, isz) / 2.0, Vector2(isz, isz)),
			Rect2(idx * 16, 0, 16, 16), Color(1, 1, 1, 0.9))
	if s["count"] > 1:
		draw_string(font, mouse + Vector2(4, isz / 2.0 + 2), str(s["count"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

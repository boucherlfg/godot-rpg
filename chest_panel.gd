extends Control
## The window of a chest the player placed: the chest's contents on top, the bag below.
## Left click moves a whole stack to the other side, right click moves one. Esc, walking away or the X closes it.

const SLOT := 52.0
const GAP := 5.0
const PAD := 10.0
const COLS := 6
const CHEST_ROWS := 4
const BAG_COLS := 5
const TITLE_H := 26.0
const CLOSE_DIST := 150.0
const ICON_SCALE := 2.0
const Inv := preload("res://inventory.gd")
const Data := preload("res://data/data.gd")

var inventory: Node
var player: Node2D
var chest: Node2D = null
var icons: Texture2D = preload("res://assets/items.png")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	size = Vector2(PAD * 2 + COLS * SLOT + (COLS - 1) * GAP,
		PAD * 2 + TITLE_H + CHEST_ROWS * SLOT + (CHEST_ROWS - 1) * GAP + 22.0 + 2 * SLOT + GAP)
	inventory.changed.connect(queue_redraw)
	get_viewport().size_changed.connect(_center)


func open(c: Node2D) -> void:
	chest = c
	visible = true
	_center()
	queue_redraw()


func close() -> void:
	chest = null
	visible = false


func _center() -> void:
	position = (get_viewport_rect().size - size) / 2.0 - Vector2(0, 40)


func contains(screen_pos: Vector2) -> bool:
	return visible and Rect2(position, size).has_point(screen_pos)


func _chest_slot(i: int) -> Rect2:
	return Rect2(PAD + (i % COLS) * (SLOT + GAP), PAD + TITLE_H + (i / COLS) * (SLOT + GAP), SLOT, SLOT)


func _bag_slot(i: int) -> Rect2:
	var top := PAD + TITLE_H + CHEST_ROWS * (SLOT + GAP) + 22.0
	return Rect2(PAD + (i % BAG_COLS) * (SLOT + GAP), top + (i / BAG_COLS) * (SLOT + GAP), SLOT, SLOT)


func _close_rect() -> Rect2:
	return Rect2(size.x - PAD - 22, PAD - 2, 22, 22)


func _kinds() -> Array:
	var k: Array = chest.contents().keys()
	k.sort()
	return k


func _process(_delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(chest) or player.dead or player.position.distance_to(chest.position) > CLOSE_DIST:
		close()
	else:
		queue_redraw() # the faction-less chest can't change by itself, but a cheap redraw keeps it honest


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	accept_event()
	var one: bool = event.button_index == MOUSE_BUTTON_RIGHT
	if event.button_index != MOUSE_BUTTON_LEFT and not one:
		return
	if _close_rect().has_point(event.position):
		close()
		return
	var kinds := _kinds()
	for i in mini(kinds.size(), COLS * CHEST_ROWS):
		if _chest_slot(i).has_point(event.position):
			_to_bag(kinds[i], one)
			return
	for i in inventory.SLOT_COUNT:
		if _bag_slot(i).has_point(event.position):
			_to_chest(i, one)
			return


func _to_bag(item: String, one: bool) -> void:
	var have: int = chest.contents()[item]
	var n := 1 if one else have
	var left: int = inventory.add_stack(item, n)
	if n - left > 0:
		chest.take(item, n - left)
	queue_redraw()


## Whether the chest can take another stack of `item` (it holds COLS * CHEST_ROWS kinds).
static func has_room(c: Node2D, item: String) -> bool:
	return c.contents().has(item) or c.contents().size() < COLS * CHEST_ROWS


## A bag slot dragged into the window: the whole stack goes in.
func deposit(i: int) -> void:
	_to_chest(i, false)


func _to_chest(i: int, one: bool) -> void:
	var s: Dictionary = inventory.slots[i]
	if s.is_empty():
		return
	if not has_room(chest, s["item"]):
		return # no room for another kind of item
	var stack: Dictionary = inventory.take_one(i) if one else inventory.take(i)
	chest.put(stack["item"], stack["count"])
	queue_redraw()


func _draw_slot(r: Rect2, item: String, count: int, font: Font) -> void:
	draw_rect(r, Color(0.08, 0.08, 0.12, 0.8))
	draw_rect(r, Color(0.75, 0.75, 0.8, 0.6), false, 1.5)
	if item == "":
		return
	var isz := 16.0 * ICON_SCALE
	var dst := Rect2(r.position + (Vector2(SLOT, SLOT) - Vector2(isz, isz)) / 2.0, Vector2(isz, isz))
	draw_texture_rect_region(icons, dst, Rect2(Inv.icon_index(item) * 16, 0, 16, 16))
	if count > 1:
		draw_string(font, r.position + Vector2(0, SLOT - 5), str(count), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 5, 14, Color.WHITE)


func _draw() -> void:
	if chest == null or not is_instance_valid(chest):
		return
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.09, 0.14, 0.94))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.75, 0.8, 0.7), false, 2.0)
	draw_string(font, Vector2(PAD, PAD + 16), "Chest", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffd54f"))
	var cr := _close_rect()
	draw_rect(cr, Color(0.3, 0.12, 0.12, 0.9))
	draw_string(font, cr.position + Vector2(0, 16), "X", HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 14, Color.WHITE)
	var kinds := _kinds()
	for i in COLS * CHEST_ROWS:
		if i < kinds.size():
			_draw_slot(_chest_slot(i), kinds[i], chest.contents()[kinds[i]], font)
		else:
			_draw_slot(_chest_slot(i), "", 0, font)
	draw_string(font, Vector2(PAD, _bag_slot(0).position.y - 7), "Bag  (left click: all, right click: one)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.75))
	for i in inventory.SLOT_COUNT:
		var s: Dictionary = inventory.slots[i]
		_draw_slot(_bag_slot(i), s.get("item", ""), s.get("count", 0), font)

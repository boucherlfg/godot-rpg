extends Control
## The crafting window, shown above the inventory bar: 3 input slots, a Craft button, 3 output slots.
## A "Craft" button left of the bar (or the C key) opens and closes it. Drag stacks from the bag into the inputs,
## press Craft, then drag the results from the outputs back to the bag (clicking a slot sends its stack there too).

const SLOT := 56.0
const GAP := 6.0
const PAD := 14.0
const TITLE_H := 22.0
const MID := 124.0 # width of the gap between inputs and outputs, holding the Craft button
const STATUS_H := 22.0
const ICON_SCALE := 2.0
const DRAG_START := 6.0
const BUTTON_SIZE := Vector2(84, 56)
const Inv := preload("res://inventory.gd")

var crafting: Node
var inventory: Node
var hud: Control # the inventory bar: where stacks are dragged to and from

var icons: Texture2D = preload("res://assets/items.png")
var craft_button: Button
var toggle_button: Button
var press_code := -1 # slot the left button went down on
var press_pos := Vector2.ZERO
var drag_from := -1 # slot being dragged, or -1. Codes: 0-2 inputs, 3-5 outputs.


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var n: int = crafting.SLOTS
	size = Vector2(PAD * 2 + 2 * (n * SLOT + (n - 1) * GAP) + MID, PAD * 2 + TITLE_H + SLOT + STATUS_H)
	visible = false

	craft_button = Button.new()
	craft_button.text = "Craft"
	craft_button.focus_mode = Control.FOCUS_NONE
	craft_button.add_theme_font_size_override("font_size", 22)
	craft_button.position = Vector2(PAD + n * SLOT + (n - 1) * GAP + 12.0, PAD + TITLE_H + 8.0)
	craft_button.size = Vector2(MID - 24.0, SLOT - 16.0)
	craft_button.pressed.connect(func(): crafting.craft())
	add_child(craft_button)

	toggle_button = Button.new()
	toggle_button.text = "Craft"
	toggle_button.focus_mode = Control.FOCUS_NONE
	toggle_button.add_theme_font_size_override("font_size", 20)
	toggle_button.size = BUTTON_SIZE
	toggle_button.pressed.connect(toggle)
	get_parent().add_child.call_deferred(toggle_button) # the parent is still setting up its children

	crafting.changed.connect(_refresh)
	inventory.changed.connect(_refresh)
	get_viewport().size_changed.connect(_reposition)
	_reposition()
	_refresh()


func _reposition() -> void:
	var vs := get_viewport_rect().size
	position = Vector2((vs.x - size.x) / 2.0, hud.position.y - size.y - 10.0)
	toggle_button.position = Vector2(maxf(4.0, hud.position.x - BUTTON_SIZE.x - 10.0), hud.position.y)


func toggle() -> void:
	if visible:
		_close()
	else:
		visible = true
		_refresh()


## Closing sends whatever is in the slots back to the bag (what doesn't fit stays in its slot).
func _close() -> void:
	drag_from = -1
	press_code = -1
	for code in range(crafting.SLOTS * 2):
		if not _slot(code).is_empty():
			_quick_move(code)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		toggle()


func _arr(code: int) -> Array:
	return crafting.inputs if code < crafting.SLOTS else crafting.outputs


func _idx(code: int) -> int:
	return code % crafting.SLOTS


func _slot(code: int) -> Dictionary:
	return _arr(code)[_idx(code)]


func _slot_rect(code: int) -> Rect2:
	var n: int = crafting.SLOTS
	var col := _idx(code)
	var x := PAD + col * (SLOT + GAP)
	if code >= n:
		x += n * SLOT + (n - 1) * GAP + MID
	return Rect2(x, PAD + TITLE_H, SLOT, SLOT)


func _code_at_local(p: Vector2) -> int:
	for code in range(crafting.SLOTS * 2):
		if _slot_rect(code).has_point(p):
			return code
	return -1


## Slot code under a screen position, or -1.
func slot_at(screen_pos: Vector2) -> int:
	return _code_at_local(screen_pos - position) if visible else -1


## Whether a screen position is over the window or the open/close button.
func contains(screen_pos: Vector2) -> bool:
	if toggle_button != null and Rect2(toggle_button.position, toggle_button.size).has_point(screen_pos):
		return true
	return visible and Rect2(position, size).has_point(screen_pos)


## Name of the item in the slot under a screen position ("" if none), for the tooltip.
func item_name_at(screen_pos: Vector2) -> String:
	var code := slot_at(screen_pos)
	if code < 0 or _slot(code).is_empty():
		return ""
	return Inv.display_name(_slot(code)["item"])


## The inventory bar released a drag over the window: slot `inv_slot` goes into the input slot under the cursor.
func drop_from_inventory(inv_slot: int, screen_pos: Vector2) -> void:
	var code := slot_at(screen_pos)
	if code < 0 or code >= crafting.SLOTS:
		return
	if crafting.transfer(inventory.slots, inv_slot, crafting.inputs, code, false, false):
		inventory.changed.emit()
		crafting.changed.emit()


func _refresh() -> void:
	craft_button.disabled = not crafting.can_craft()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var code := _code_at_local(event.position)
			if code >= 0:
				press_code = code
				press_pos = event.position
		else:
			if drag_from >= 0:
				_finish_drag(position + event.position)
			elif press_code >= 0 and press_code == _code_at_local(event.position) and not _slot(press_code).is_empty():
				_quick_move(press_code) # a plain click sends the stack to the bag
			press_code = -1
			drag_from = -1
			queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and press_code >= 0:
		if drag_from < 0 and event.position.distance_to(press_pos) > DRAG_START and not _slot(press_code).is_empty():
			drag_from = press_code
		if drag_from >= 0:
			queue_redraw()
		accept_event()


## Sends the stack in a slot to the bag; whatever doesn't fit stays where it was.
func _quick_move(code: int) -> void:
	var arr := _arr(code)
	var i := _idx(code)
	var s: Dictionary = arr[i]
	var left: int = inventory.add_stack(s["item"], s["count"])
	if left <= 0:
		arr[i] = {}
	else:
		s["count"] = left
	crafting.changed.emit()


## Released a drag: onto a bag slot, onto another slot of this window, or nowhere (it stays put).
func _finish_drag(screen_pos: Vector2) -> void:
	var from_output: bool = drag_from >= crafting.SLOTS
	var inv_target: int = hud.slot_at(screen_pos)
	if inv_target >= 0:
		if crafting.transfer(_arr(drag_from), _idx(drag_from), inventory.slots, inv_target, from_output, false):
			inventory.changed.emit()
			crafting.changed.emit()
		return
	var target := slot_at(screen_pos)
	if target >= 0 and target != drag_from:
		if crafting.transfer(_arr(drag_from), _idx(drag_from), _arr(target), _idx(target), from_output, target >= crafting.SLOTS):
			crafting.changed.emit()


func _status() -> String:
	var r: Resource = crafting.matching_recipe()
	if r != null:
		if not crafting.has_room_for(r):
			return "The output slots are full"
		var parts: PackedStringArray = []
		for item in r.results:
			parts.append(Inv.display_name(item) + (" x%d" % r.results[item] if r.results[item] > 1 else ""))
		return "Makes: " + ", ".join(parts)
	if crafting.input_totals().is_empty():
		return "Drag items from your bag into the slots"
	return "These don't make anything"


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.92))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.75, 0.8, 0.6), false, 2.0)
	draw_string(font, Vector2(PAD, PAD + 14.0), "Crafting", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f0e6b8"))
	for code in range(crafting.SLOTS * 2):
		var r := _slot_rect(code)
		draw_rect(r, Color(0.16, 0.16, 0.22, 0.9) if code >= crafting.SLOTS else Color(0.05, 0.05, 0.08, 0.9))
		draw_rect(r, Color(0.75, 0.75, 0.8, 0.6), false, 1.5)
		var s := _slot(code)
		if s.is_empty():
			continue
		var fade := Color(1, 1, 1, 0.3 if code == drag_from else 1.0)
		_draw_stack(font, r.position + Vector2(SLOT, SLOT) / 2.0, 1.0, s, fade, r)
	draw_string(font, Vector2(PAD, size.y - 8.0), _status(), HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 2.0, 14, Color(1, 1, 1, 0.8))
	if drag_from >= 0:
		_draw_drag(font)


## Icon of a stack centred on `center`, with its count in the corner of `r`.
func _draw_stack(font: Font, center: Vector2, scale: float, s: Dictionary, tint: Color, r: Rect2) -> void:
	var isz := 16.0 * ICON_SCALE * scale
	var idx: int = Inv.icon_index(s["item"])
	draw_texture_rect_region(icons, Rect2(center - Vector2(isz, isz) / 2.0, Vector2(isz, isz)), Rect2(idx * 16, 0, 16, 16), tint)
	if s["count"] > 1:
		draw_string(font, r.position + Vector2(0, SLOT - 5), str(s["count"]), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 5, 14, Color(1, 1, 1, tint.a))


## The stack being dragged follows the cursor; the slot it would land in is highlighted.
func _draw_drag(font: Font) -> void:
	var mouse := get_local_mouse_position()
	var inv_target: int = hud.slot_at(mouse + position)
	if inv_target < 0:
		var target := _code_at_local(mouse)
		if target >= 0 and target < crafting.SLOTS: # only input slots take things
			draw_rect(_slot_rect(target), Color(1, 1, 1, 0.9), false, 2.5)
	var s := _slot(drag_from)
	if s.is_empty():
		return
	_draw_stack(font, mouse, 1.15, s, Color(1, 1, 1, 0.9), Rect2(mouse - Vector2(SLOT, SLOT) / 2.0, Vector2(SLOT, SLOT)))

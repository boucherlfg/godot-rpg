extends Control
## The crafting list: a column of everything the bag has the ingredients for (like Terraria), above the hammer button.
## Hover a result to see what it needs; click it to craft. The hammer button (or the C key) shows and hides the list.

const SLOT := 56.0
const GAP := 6.0
const PAD := 8.0
const MAX_ROWS := 6 # more recipes than this scroll with the mouse wheel
const ICON_SCALE := 2.0
const BUTTON_SIZE := Vector2(84, 56)
const EMPTY_SIZE := Vector2(150, 40)
const TIP_W := 200.0
const Inv := preload("res://inventory.gd")
const Data := preload("res://data/data.gd")

var crafting: Node
var inventory: Node
var hud: Control # the inventory bar: the list sits above the hammer button beside it

var icons: Texture2D = preload("res://assets/items.png")
var toggle_button: Button
var ids: Array[String] = [] # craftable recipes
var scroll := 0 # first recipe shown
var hover := -1 # row under the mouse, or -1


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	mouse_exited.connect(func(): _set_hover(-1))

	toggle_button = Button.new()
	toggle_button.icon = preload("res://assets/hammer.png")
	toggle_button.focus_mode = Control.FOCUS_NONE
	toggle_button.size = BUTTON_SIZE
	toggle_button.pressed.connect(toggle)
	get_parent().add_child.call_deferred(toggle_button) # the parent is still setting up its children

	inventory.changed.connect(_refresh)
	get_viewport().size_changed.connect(_refresh)
	_refresh()


func toggle() -> void:
	visible = not visible
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		toggle()


func _rows() -> int:
	return mini(ids.size() - scroll, MAX_ROWS)


## Recompute the list, resize the window and put it above the hammer button.
func _refresh() -> void:
	ids = crafting.craftable()
	scroll = clampi(scroll, 0, maxi(0, ids.size() - MAX_ROWS))
	if ids.is_empty():
		size = EMPTY_SIZE
	else:
		var n := _rows()
		size = Vector2(SLOT + PAD * 2.0, PAD * 2.0 + n * SLOT + (n - 1) * GAP)
	var bx := maxf(4.0, hud.position.x - BUTTON_SIZE.x - 10.0)
	toggle_button.position = Vector2(bx, hud.position.y)
	position = Vector2(bx + (BUTTON_SIZE.x - SLOT - PAD * 2.0) / 2.0 if not ids.is_empty() else bx, hud.position.y - size.y - 10.0)
	_set_hover(_row_at_local(get_local_mouse_position()) if visible else -1)
	queue_redraw()


func _row_rect(row: int) -> Rect2:
	return Rect2(PAD, PAD + row * (SLOT + GAP), SLOT, SLOT)


func _row_at_local(p: Vector2) -> int:
	if ids.is_empty():
		return -1
	for row in _rows():
		if _row_rect(row).has_point(p):
			return row
	return -1


func _set_hover(row: int) -> void:
	if row != hover:
		hover = row
		queue_redraw()


## Whether a screen position is over the list or the hammer button.
func contains(screen_pos: Vector2) -> bool:
	if toggle_button != null and Rect2(toggle_button.position, toggle_button.size).has_point(screen_pos):
		return true
	return visible and Rect2(position, size).has_point(screen_pos)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(_row_at_local(event.position))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var row := _row_at_local(event.position)
			if row >= 0:
				crafting.craft(ids[scroll + row]) # the inventory's changed signal refreshes the list
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll = maxi(0, scroll - 1)
			_refresh()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll = mini(maxi(0, ids.size() - MAX_ROWS), scroll + 1)
			_refresh()
	accept_event()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.92))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.75, 0.8, 0.6), false, 2.0)
	if ids.is_empty():
		draw_string(font, Vector2(0, size.y / 2.0 + 5.0), "Nothing to craft", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(1, 1, 1, 0.7))
		return
	for row in _rows():
		var r := _row_rect(row)
		var res: Dictionary = _results_of(ids[scroll + row])
		draw_rect(r, Color(0.2, 0.2, 0.28, 0.95) if row == hover else Color(0.05, 0.05, 0.08, 0.9))
		draw_rect(r, Color("ffd54f") if row == hover else Color(0.75, 0.75, 0.8, 0.6), false, 2.0 if row == hover else 1.5)
		var item: String = res.keys()[0]
		_draw_icon(item, r.position + Vector2(SLOT, SLOT) / 2.0, ICON_SCALE)
		if res[item] > 1:
			draw_string(font, r.position + Vector2(0, SLOT - 5), str(res[item]), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 5, 14, Color.WHITE)
	if scroll > 0:
		draw_string(font, Vector2(0, 11), "^", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(1, 1, 1, 0.8))
	if scroll + MAX_ROWS < ids.size():
		draw_string(font, Vector2(0, size.y - 1), "v", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(1, 1, 1, 0.8))
	if hover >= 0:
		_draw_requirements(font, ids[scroll + hover], _row_rect(hover))


func _results_of(id: String) -> Dictionary:
	return Data.recipe(id).results


func _draw_icon(item: String, center: Vector2, scale: float) -> void:
	var isz := 16.0 * scale
	var idx: int = Inv.icon_index(item)
	draw_texture_rect_region(icons, Rect2(center - Vector2(isz, isz) / 2.0, Vector2(isz, isz)), Rect2(idx * 16, 0, 16, 16))


## The hover box beside a result: its name and the ingredients it uses up.
func _draw_requirements(font: Font, id: String, row_rect: Rect2) -> void:
	var recipe: Resource = Data.recipe(id)
	var res: Dictionary = recipe.results
	var h: float = 14.0 + 22.0 + 20.0 + recipe.ingredients.size() * 24.0
	var x := size.x + 8.0
	var y := row_rect.position.y
	var below: float = get_viewport_rect().size.y - position.y - (y + h) # keep it on screen
	if below < 4.0:
		y += below - 4.0
	draw_rect(Rect2(x, y, TIP_W, h), Color(0.08, 0.08, 0.12, 0.95))
	draw_rect(Rect2(x, y, TIP_W, h), Color(0.75, 0.75, 0.8, 0.6), false, 1.5)
	var names: PackedStringArray = []
	for item in res:
		names.append(Inv.display_name(item) + (" x%d" % res[item] if res[item] > 1 else ""))
	draw_string(font, Vector2(x + 10, y + 24), ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, TIP_W - 20, 17, Color("f0e6b8"))
	draw_string(font, Vector2(x + 10, y + 44), "Requires:", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.65))
	var line := 0
	for item in recipe.ingredients:
		var cy := y + 66.0 + line * 24.0
		_draw_icon(item, Vector2(x + 22, cy - 5), 1.25)
		draw_string(font, Vector2(x + 38, cy), "%s x%d" % [Inv.display_name(item), recipe.ingredients[item]], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		line += 1

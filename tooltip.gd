extends Control
## A tooltip that follows the mouse: just the name of the inventory item or the thing in the world under it.

const QUERY_EVERY := 0.05 # seconds between lookups (the world has ~2000 objects)
const PREFILTER := Vector2(90, 110) # only test objects within this distance of the mouse
const FONT_SIZE := 16

var world: Node2D # main: used to convert the mouse to world coordinates
var hud: Control
var inventory: Node
var panel: Control # the crafting list

var title := ""
var mouse := Vector2.ZERO
var query_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


func _process(delta: float) -> void:
	mouse = get_viewport().get_mouse_position()
	query_left -= delta
	if query_left <= 0.0:
		query_left = QUERY_EVERY
		_query()
	if title != "":
		queue_redraw()


func _query() -> void:
	var old_title := title
	title = _lookup()
	if title == "" and old_title != "":
		queue_redraw() # clear the last frame of the tooltip


func _lookup() -> String:
	if hud.drag_from >= 0: # no tooltip while dragging a stack
		return ""
	var slot: int = hud.slot_at(mouse)
	if slot >= 0:
		var s: Dictionary = inventory.slots[slot]
		if s.is_empty():
			return ""
		return inventory.display_name(s["item"])
	if hud.contains(mouse) or (panel != null and panel.contains(mouse)):
		return ""
	var thing := _thing_under(world.get_global_mouse_position())
	return thing.tooltip_title() if thing != null else ""


## What is under a world point. Items on the ground win, then plants, then boulders and trees
## (the one drawn in front).
func _thing_under(p: Vector2) -> Node2D:
	var drop := _frontmost(p, "drops")
	if drop != null:
		return drop
	var animal := _frontmost(p, "animals")
	if animal != null:
		return animal
	var plant := _frontmost(p, "plants")
	if plant != null:
		return plant
	var bush := _frontmost(p, "bushes")
	if bush != null:
		return bush
	var burrow := _frontmost(p, "burrows")
	if burrow != null:
		return burrow
	var den := _frontmost(p, "dens")
	if den != null:
		return den
	var grave := _frontmost(p, "graves")
	if grave != null:
		return grave
	var shrine := _frontmost(p, "shrines")
	if shrine != null:
		return shrine
	var house := _frontmost(p, "houses")
	if house != null:
		return house
	var chest := _frontmost(p, "chests")
	if chest != null:
		return chest
	var own_chest := _frontmost(p, "player_chests")
	if own_chest != null:
		return own_chest
	var tent := _frontmost(p, "tents")
	if tent != null:
		return tent
	var farm := _frontmost(p, "farms")
	if farm != null:
		return farm
	var rock := _frontmost(p, "boulders")
	var tree := _frontmost(p, "trees")
	if rock != null and tree != null:
		return rock if rock.position.y > tree.position.y else tree
	return rock if rock != null else tree


func _frontmost(p: Vector2, group: String) -> Node2D:
	var best: Node2D = null
	for n in get_tree().get_nodes_in_group(group):
		var d := p - (n as Node2D).position
		if absf(d.x) > PREFILTER.x or absf(d.y) > PREFILTER.y:
			continue
		if not n.hover_contains(p):
			continue
		if best == null or n.position.y > best.position.y:
			best = n
	return best


func _draw() -> void:
	if title == "":
		return
	var font := ThemeDB.fallback_font
	var tsz := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var box := Vector2(tsz.x + 16.0, tsz.y + 10.0)
	var pos := mouse + Vector2(16, 20)
	pos.x = minf(pos.x, size.x - box.x - 4.0)
	if pos.y + box.y > size.y - 4.0:
		pos.y = mouse.y - box.y - 10.0 # flip above the cursor near the bottom edge
	draw_rect(Rect2(pos, box), Color(0.07, 0.07, 0.1, 0.92))
	draw_rect(Rect2(pos, box), Color(0.75, 0.75, 0.8, 0.7), false, 1.5)
	draw_string(font, pos + Vector2(8, 5 + font.get_ascent(FONT_SIZE)), title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)

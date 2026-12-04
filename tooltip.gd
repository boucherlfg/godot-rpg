extends Control
## A tooltip that follows the mouse: names the inventory slot or the thing in the world under it.

const QUERY_EVERY := 0.05 # seconds between lookups (the world has ~2000 objects)
const PREFILTER := Vector2(90, 110) # only test objects within this distance of the mouse
const TITLE_SIZE := 16
const HINT_SIZE := 12

var world: Node2D # main: used to convert the mouse to world coordinates
var hud: Control
var inventory: Node

var title := ""
var hint := ""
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
	elif has_meta("was_visible"):
		remove_meta("was_visible")
		queue_redraw()


func _query() -> void:
	var old_title := title
	title = ""
	hint = ""
	if hud.drag_from >= 0: # no tooltip while dragging a stack
		if old_title != "":
			queue_redraw()
		return
	var slot: int = hud.slot_at(mouse)
	if slot >= 0:
		var s: Dictionary = inventory.slots[slot]
		if not s.is_empty():
			title = inventory.display_name(s["item"])
			if s["count"] > 1:
				title += " x%d" % s["count"]
			hint = inventory.hint_for(s["item"])
	elif not hud.contains(mouse):
		var thing := _thing_under(world.get_global_mouse_position())
		if thing != null:
			title = thing.tooltip_title()
			hint = thing.tooltip_hint()
	if title != "":
		set_meta("was_visible", true)
	elif old_title != "":
		queue_redraw()


## What is under a world point. Items on the ground win, then plants, then boulders and trees
## (the one drawn in front).
func _thing_under(p: Vector2) -> Node2D:
	var drop := _frontmost(p, "drops")
	if drop != null:
		return drop
	var plant := _frontmost(p, "plants")
	if plant != null:
		return plant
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
	var tsz := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE)
	var hsz := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE) if hint != "" else Vector2.ZERO
	var w := maxf(tsz.x, hsz.x) + 16.0
	var h := tsz.y + (hsz.y + 3.0 if hint != "" else 0.0) + 12.0
	var pos := mouse + Vector2(16, 20)
	pos.x = minf(pos.x, size.x - w - 4.0)
	if pos.y + h > size.y - 4.0:
		pos.y = mouse.y - h - 10.0 # flip above the cursor near the bottom edge
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.07, 0.07, 0.1, 0.92))
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.75, 0.75, 0.8, 0.7), false, 1.5)
	draw_string(font, pos + Vector2(8, 6 + font.get_ascent(TITLE_SIZE)), title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, Color.WHITE)
	if hint != "":
		draw_string(font, pos + Vector2(8, 6 + tsz.y + 3.0 + font.get_ascent(HINT_SIZE)), hint,
				HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, Color(0.8, 0.82, 0.88))

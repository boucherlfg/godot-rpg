extends Node2D
## A villager farm: a patch of tilled soil with CELLS crop spots. Villagers plant the vegetables they found
## (real wild plants, see plant.gd) and harvest them when ripe. The soil is drawn by main.gd (draw_soil) so it
## lies under everything else.

const COST := {"log": 2}
const WORK_NEEDED := 4.0
const CELLS := 4
const SOIL := Rect2(-58, -46, 116, 108)

var work := 0.0
var builder: Node = null
var plants: Array = [null, null, null, null] # the plant growing in each cell
var claims: Array = [null, null, null, null] # the villager on their way to plant in each cell


func _init() -> void:
	add_to_group("farms")


func is_built() -> bool:
	return work >= WORK_NEEDED


func needs_builder() -> bool:
	return not is_built() and not is_instance_valid(builder)


func add_work(delta: float) -> void:
	if is_built():
		return
	work += delta
	get_parent().queue_redraw()


## Where the crop of a cell stands (its feet).
func cell_pos(i: int) -> Vector2:
	return position + Vector2(-28.0 + 56.0 * (i % 2), 0.0 + 52.0 * (i / 2))


## Whether `who` may plant in the cell now.
func cell_free(i: int, who: Node) -> bool:
	if is_instance_valid(plants[i]):
		return false
	return not is_instance_valid(claims[i]) or claims[i] == who


func draw_soil(c: CanvasItem) -> void:
	var a := 1.0 if is_built() else 0.35 + 0.65 * work / WORK_NEEDED
	var r := Rect2(position + SOIL.position, SOIL.size)
	c.draw_rect(r, Color(0.36, 0.24, 0.14, a))
	c.draw_rect(r, Color(0.2, 0.12, 0.07, a), false, 3.0)
	var y := r.position.y + 10.0
	while y < r.end.y - 4.0:
		c.draw_line(Vector2(r.position.x + 5, y), Vector2(r.end.x - 5, y), Color(0.27, 0.17, 0.1, a), 3.0)
		y += 13.0


func tooltip_title() -> String:
	return "Farm" if is_built() else "Farm (%d%% built)" % int(100.0 * work / WORK_NEEDED)


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + SOIL.position, SOIL.size).has_point(p)

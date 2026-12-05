extends Node2D
## A cemetery: a fenced zone a faction marks out away from its homes. Its NPCs bury the bones they pick up in its
## plots. The graves in it are peaceful (they never raise skeletons). The ground is drawn by main.gd (draw_soil).

const COLS := 3
const CELLS := 6
const AREA := Rect2(-78, -50, 156, 118)

var faction := "villager"
var plots: Array = [null, null, null, null, null, null] # the grave in each plot
var claims: Array = [null, null, null, null, null, null] # who is on the way to bury in each plot


func _init() -> void:
	add_to_group("cemeteries")


## Where the grave of a plot stands.
func cell_pos(i: int) -> Vector2:
	return position + Vector2(-46.0 + 46.0 * (i % COLS), 8.0 + 52.0 * (i / COLS) - 10.0)


func cell_free(i: int, who: Node) -> bool:
	if is_instance_valid(plots[i]):
		return false
	return not is_instance_valid(claims[i]) or claims[i] == who


func draw_soil(c: CanvasItem) -> void:
	var r := Rect2(position + AREA.position, AREA.size)
	c.draw_rect(r, Color(0.33, 0.36, 0.33))
	c.draw_rect(r, Color(0.2, 0.17, 0.14), false, 3.0)
	var x := r.position.x
	while x <= r.end.x + 0.1: # fence posts along the top and bottom
		for y in [r.position.y, r.end.y]:
			c.draw_rect(Rect2(x - 2, y - 7, 4, 10), Color(0.38, 0.27, 0.16))
		x += 26.0


func tooltip_title() -> String:
	return "Cemetery"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + AREA.position, AREA.size).has_point(p)

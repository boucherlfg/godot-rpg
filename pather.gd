extends RefCounted
## Tells a mover where to head next: straight at the goal when the way is clear, otherwise along an A* path around the water
## (see terrain.gd). One per mover; it remembers the path so that it is only computed again when the goal moves.

const Terrain := preload("res://terrain.gd")
const REPATH_DIST := 48.0 # the goal moved this far: new path
const REPATH_COOLDOWN := 0.5 # seconds between two A* searches of one mover
const REACHED := 22.0 # how close to a waypoint counts as being there

var path := PackedVector2Array()
var idx := 0
var goal := Vector2.INF
var cooldown := 0.0


## The point to walk towards now, to get from `from` to `to`.
func waypoint(from: Vector2, to: Vector2, delta: float) -> Vector2:
	cooldown = maxf(0.0, cooldown - delta)
	if Terrain.line_clear(from, to):
		path = PackedVector2Array()
		goal = Vector2.INF
		return to
	if path.is_empty() or goal.distance_to(to) > REPATH_DIST:
		if cooldown > 0.0 and path.is_empty():
			return to # (it has just searched: heads straight and gets stopped at the shore for now)
		if cooldown <= 0.0:
			path = Terrain.find_path(from, to)
			idx = 0
			goal = to
			cooldown = REPATH_COOLDOWN
		if path.is_empty():
			return to # no way there: it heads straight and gives up when blocked
	while idx < path.size() - 1 and (from.distance_to(path[idx]) < REACHED or Terrain.line_clear(from, path[idx + 1])):
		idx += 1 # reached it, or can already see further along
	return path[mini(idx, path.size() - 1)]

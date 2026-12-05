extends Node2D
## A cemetery: an invisible zone a faction marks out away from its homes. Its NPCs bury the bones they pick up in
## its plots; the graves are ordinary ones and raise skeletons.

const COLS := 3
const CELLS := 6

var faction := "villager"
var plots: Array = [null, null, null, null, null, null] # the grave in each plot
var claims: Array = [null, null, null, null, null, null] # who is on the way to bury in each plot


func _init() -> void:
	add_to_group("cemeteries")


## Where the grave of a plot stands.
func cell_pos(i: int) -> Vector2:
	return position + Vector2(-64.0 + 64.0 * (i % COLS), 64.0 * (i / COLS)) # plots lie on the grave grid


func cell_free(i: int, who: Node) -> bool:
	if is_instance_valid(plots[i]):
		return false
	return not is_instance_valid(claims[i]) or claims[i] == who

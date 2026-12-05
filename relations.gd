extends Node
## How each faction (villagers, goblins) feels about the player. Hitting one of them (or their buildings)
## lowers their relation; below HOSTILE_BELOW the whole faction attacks the player on sight. The relation
## then creeps back to neutral by itself.

const HIT_PENALTY := 25.0
const MIN := -100.0
const RECOVER := 1.0 # per second
const HOSTILE_BELOW := -10.0

var value := {"villager": 0.0, "goblin": 0.0}


func offend(faction: String) -> void:
	value[faction] = maxf(MIN, value[faction] - HIT_PENALTY)


func hostile(faction: String) -> bool:
	return value[faction] < HOSTILE_BELOW


func _process(delta: float) -> void:
	for f in value:
		value[f] = minf(0.0, value[f] + RECOVER * delta)

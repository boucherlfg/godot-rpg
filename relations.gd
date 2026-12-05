extends Node
## How each faction (village) feels about the player. Hitting one of them (or their buildings)
## lowers their relation; below HOSTILE_BELOW the whole faction attacks the player on sight. The relation
## then creeps back to neutral by itself.

const HIT_PENALTY := 25.0
const MIN := -100.0
const RECOVER := 1.0 # per second
const HOSTILE_BELOW := -10.0

var value := {} # village id -> relation (0: neutral; villages start neutral)


func offend(village: int) -> void:
	value[village] = maxf(MIN, value.get(village, 0.0) - HIT_PENALTY)


## The player did the village a favour (fed one of them, helped build): it warms up, up to neutral.
func improve(village: int, amount: float) -> void:
	value[village] = minf(0.0, value.get(village, 0.0) + amount)


## Everybody forgives (the player died).
func reset() -> void:
	for v in value:
		value[v] = 0.0


func hostile(village: int) -> bool:
	return value.get(village, 0.0) < HOSTILE_BELOW


func _process(delta: float) -> void:
	for f in value:
		value[f] = minf(0.0, value[f] + RECOVER * delta)

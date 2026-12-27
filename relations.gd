extends Node
## How each faction (village) feels about the player. Hitting one of them (or their buildings)
## lowers their relation; below HOSTILE_BELOW the whole faction attacks the player on sight. Feeding them and
## helping them build raises it, above neutral up to MAX (above FRIENDLY_ABOVE they count the player as a friend, and a
## few hits no longer turn them hostile). Either way the relation drifts back to neutral by itself.

const HIT_PENALTY := 25.0
const MIN := -100.0
const MAX := 100.0
const RECOVER := 1.0 # per second: grudges are forgiven
const FADE := 0.1 # per second: friendship has to be kept up
const FRIENDLY_ABOVE := 25.0
const HOSTILE_BELOW := -10.0

var value := {} # village id -> relation (0: neutral; villages start neutral)


func offend(village: int) -> void:
	value[village] = maxf(MIN, value.get(village, 0.0) - HIT_PENALTY)


## The player did the village a favour (fed one of them, helped build): it warms up, even beyond neutral.
func improve(village: int, amount: float) -> void:
	value[village] = minf(MAX, value.get(village, 0.0) + amount)


## Everybody forgives (the player died).
func reset() -> void:
	for v in value: # (friendships too: the player starts over)
		value[v] = 0.0


func hostile(village: int) -> bool:
	return value.get(village, 0.0) < HOSTILE_BELOW


func friendly(village: int) -> bool:
	return value.get(village, 0.0) > FRIENDLY_ABOVE


func _process(delta: float) -> void:
	for f in value:
		if value[f] < 0.0:
			value[f] = minf(0.0, value[f] + RECOVER * delta)
		else:
			value[f] = maxf(0.0, value[f] - FADE * delta)

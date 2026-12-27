extends Node
## How each faction (village) feels about the player, and about wolves and skeletons ("subjects").
## Hitting one of them (or their buildings) lowers their relation to the attacker; below HOSTILE_BELOW the whole
## faction attacks that subject on sight. For the player, feeding them and helping them build raises it, above neutral up
## to MAX (above FRIENDLY_ABOVE they count the player as a friend, and a few hits no longer turn them hostile).
## Every relation drifts back to neutral by itself.

const HIT_PENALTY := 25.0
const MIN := -100.0
const MAX := 100.0
const RECOVER := 1.0 # per second: grudges are forgiven
const FADE := 0.1 # per second: friendship has to be kept up
const FRIENDLY_ABOVE := 25.0
const HOSTILE_BELOW := -10.0

var value := {} # village id -> relation to the player (0: neutral; villages start neutral)
var creatures := {"wolf": {}, "skeleton": {}} # subject -> village id -> relation to wolves / skeletons


func _table(subject: String) -> Dictionary:
	return value if subject == "player" else creatures[subject]


## `subject` ("player", "wolf" or "skeleton") hurt one of the village (or its buildings).
func offend(village: int, subject := "player") -> void:
	var t := _table(subject)
	t[village] = maxf(MIN, t.get(village, 0.0) - HIT_PENALTY)


## The player did the village a favour (fed one of them, helped build): it warms up, even beyond neutral.
func improve(village: int, amount: float) -> void:
	value[village] = minf(MAX, value.get(village, 0.0) + amount)


## Everybody forgives the player (who died).
func reset() -> void:
	for v in value: # (friendships too: the player starts over)
		value[v] = 0.0


func hostile(village: int, subject := "player") -> bool:
	return _table(subject).get(village, 0.0) < HOSTILE_BELOW


func friendly(village: int) -> bool:
	return value.get(village, 0.0) > FRIENDLY_ABOVE


func _process(delta: float) -> void:
	for t in [value, creatures["wolf"], creatures["skeleton"]]:
		for f in t:
			if t[f] < 0.0:
				t[f] = minf(0.0, t[f] + RECOVER * delta)
			else:
				t[f] = maxf(0.0, t[f] - FADE * delta)

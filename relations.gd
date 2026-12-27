extends Node
## How each faction (village) feels about the player, and about the creature species that provoke it (wolves, skeletons: "subjects").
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
var creatures := {} # species -> village id -> relation to that species (created when one first attacks)


func _table(subject: String) -> Dictionary:
	if subject == "player":
		return value
	if not creatures.has(subject):
		creatures[subject] = {}
	return creatures[subject]


## `subject` ("player" or a creature species such as "wolf") hurt one of the village (or its buildings).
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
	for t in [value] + creatures.values():
		for f in t:
			if t[f] < 0.0:
				t[f] = minf(0.0, t[f] + RECOVER * delta)
			else:
				t[f] = maxf(0.0, t[f] - FADE * delta)

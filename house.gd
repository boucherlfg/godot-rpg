extends Sprite2D
## A home: a villager house (logs + rocks) or a goblin tent (logs + branches). It starts as a translucent site
## that builders put work into; once built it stands and lets its faction grow. It can be attacked by the
## other faction (or the player) and falls apart after HP hits.

signal finished(house: Node2D)
signal destroyed(house: Node2D)

const TEXTURES := {"villager": preload("res://assets/house.png"), "goblin": preload("res://assets/tent.png")}
const COSTS := {"villager": {"log": 8, "rock": 6}, "goblin": {"log": 4, "branch": 6}}
const WORK := {"villager": 8.0, "goblin": 6.0}
const HP := {"villager": 10, "goblin": 6}
const NAMES := {"villager": "House", "goblin": "Tent"}

var faction := "villager" # the species: decides the look
var village := 0 # the village that owns it
var work := 0.0
var work_needed := 8.0
var hp := 10
var cleared := false # destroyed
var builder: Node = null # the villager working on it (null / freed: any of the faction may take over)


func setup(f: String, v: int) -> void:
	faction = f
	village = v
	texture = TEXTURES[f]
	work_needed = WORK[f]
	hp = HP[f]
	modulate = Color(0.8, 0.9, 1.0, 0.35)
	add_to_group("houses" if f == "villager" else "tents")
	add_to_group("buildings")


func is_built() -> bool:
	return work >= work_needed


func needs_builder() -> bool:
	return not is_built() and not is_instance_valid(builder)


func add_work(delta: float) -> void:
	if is_built():
		return
	work += delta
	if is_built():
		modulate = Color.WHITE
		finished.emit(self)
	else:
		modulate = Color(0.8, 0.9, 1.0, 0.35 + 0.65 * work / work_needed)


## One blow. Returns true if it brought the building down.
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	var back := modulate
	modulate = Color(1.0, 0.5, 0.5, back.a)
	create_tween().tween_property(self, "modulate", back, 0.2)
	if hp > 0:
		return false
	cleared = true
	for g in ["houses", "tents", "buildings"]:
		remove_from_group(g)
	destroyed.emit(self)
	queue_free()
	return true


func attacked_by(attacker: Node2D) -> void:
	if attacker.is_in_group("player"):
		get_parent().relations.offend(village)
	elif attacker.is_in_group("folk"):
		get_parent().defend_village(village, attacker, position)


func tooltip_title() -> String:
	var n: String = NAMES[faction]
	return n if is_built() else "%s (%d%% built)" % [n, int(100.0 * work / work_needed)]


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-36, -72), Vector2(72, 76)).has_point(p)


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)

extends "res://skeleton.gd"
## A treant: a tree that a druid woke up. It has a skeleton's brain, with the spot where the tree stood as its "grave": it
## walks around there, and goes for whoever is chopping trees near it (the player with an axe, a villager or goblin
## felling or clearing a tree), chasing them until they get too far away. It dies after a few hits and drops what a tree drops.

const TREANT_SHEET: Texture2D = preload("res://assets/treant.png")
const TREANT_DATA: Resource = preload("res://data/props/treant.tres")


func _init() -> void:
	texture = TREANT_SHEET
	remove_from_group("skeletons")
	add_to_group("treants")
	species = TREANT_DATA.species
	hp = TREANT_DATA.hit_points
	wander_radius = 220.0 # it walks around a good part of the wood...
	guard_range = 420.0 # ...and protects the trees within this distance of its spot
	leash = 700.0
	base_y = -19.0 # (40 px tall art, feet on the origin)


func tooltip_title() -> String:
	return "Treant (%s)" % Health.label(hp, TREANT_DATA.hit_points)


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-30, -78), Vector2(60, 80)).has_point(p)


## Whether `n` is busy chopping a tree (or a stump): the player with an axe in hand, a villager or goblin at work.
static func is_chopping(n: Node) -> bool:
	if n.is_in_group("player"):
		return n.get("attack_target") != null and is_instance_valid(n.attack_target) and n.attack_target.is_in_group("trees")
	if n.is_in_group("folk"):
		return n.task == n.Task.CHOP and is_instance_valid(n.target)
	return false


## The nearest chopper within guard_range of its spot, or null.
func _intruder() -> Node2D:
	var best: Node2D = null
	var best_d := guard_range * guard_range
	for n in get_tree().get_nodes_in_group("living"):
		var sq := home.position.distance_squared_to(n.position)
		if sq < best_d and is_chopping(n):
			best_d = sq
			best = n
	return best


func _find_bone() -> Node2D:
	return null # not interested in bones

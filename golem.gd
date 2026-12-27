extends "res://skeleton.gd"
## A golem: a rock that came alive from the magic of a shard, and guards it. It has a skeleton's brain (it stands
## around its "grave", the shard, attacks anything living that comes near it and gives up a chase far from it), but
## it is tougher, leaves bones alone, and drops what a boulder drops. When the shard is taken the magic fades and
## the golems that are left crumble.

const GOLEM_SHEET: Texture2D = preload("res://assets/golem.png")
const GOLEM_DATA: Resource = preload("res://data/props/golem.tres")


func _init() -> void:
	texture = GOLEM_SHEET
	remove_from_group("skeletons")
	add_to_group("golems")
	species = GOLEM_DATA.species
	hp = GOLEM_DATA.hit_points


func tooltip_title() -> String:
	return "Golem (%s)" % Health.label(hp, GOLEM_DATA.hit_points)


## Anything living that is not a skeleton or a golem.
func _intruder() -> Node2D:
	var best: Node2D = null
	var best_d := GUARD_RANGE * GUARD_RANGE
	for n in get_tree().get_nodes_in_group("living"):
		if n.is_in_group("skeletons") or n.is_in_group("golems") or (not n.has_method("hit") and not n.has_method("take_hit")):
			continue
		var sq := home.position.distance_squared_to(n.position)
		if sq < best_d:
			best_d = sq
			best = n
	return best


func _find_bone() -> Node2D:
	return null # not interested in bones

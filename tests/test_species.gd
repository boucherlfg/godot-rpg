extends "res://tests/test_base.gd"
## The species data (data/props/<species>.tres) drives creatures, homes, bones and hostility.

func run() -> void:
	for id in ["villager", "goblin", "rabbit", "wolf", "skeleton"]:
		var d: Resource = Data.prop(id)
		check(d.species == id, "%s names its species" % id)
		check(d.bone_item != "" and Data.item(d.bone_item).species == id, "%s leaves a bone that names it" % id)
		var drops: Array = d.drops.map(func(e): return e["item"])
		check(d.bone_item in drops, "%s drops its bone" % id)

	for id in Data.FOLK:
		var d: Resource = Data.prop(id)
		check(d.humanoid and Data.is_humanoid_bone(d.bone_item), "%s is a person: necromancers can raise its bones" % id)
		check(d.sheet != null and d.home_texture != null and d.group != "" and d.home_group != "" and d.home_name != "", "%s has a look, a home and a group" % id)
		for item in d.home_cost:
			check(Data.item(item) != null, "%s home cost item %s exists" % [id, item])
		var folk := get_nodes_in_group(d.group)
		check(folk.size() >= d.start_count, "%s start with %d settlers" % [id, d.start_count])
		var home: Node2D = main.add_home(main.player.position + Vector2(0, 300), id, 0)
		check(home.hp == d.home_hp and home.work_needed == d.home_work and home.is_in_group(d.home_group) and home.tooltip_title().begins_with(d.home_name), "a %s home follows the data" % id)
		home.queue_free()
	check(Data.prop("villager").builds_farms and not Data.prop("goblin").builds_farms, "only villagers farm")
	check(Data.prop("goblin").move_in_scale < Data.prop("villager").move_in_scale, "goblins reproduce faster")
	check(not Data.prop("villager").start_supplies.is_empty() and Data.prop("goblin").start_supplies.is_empty(), "only the first villagers arrive with supplies")

	for id in ["rabbit", "wolf", "skeleton"]:
		check(not Data.prop(id).humanoid and not Data.is_humanoid_bone(Data.prop(id).bone_item), "%s bones are not humanoid" % id)
	check(Data.prop("wolf").provokes_villages and Data.prop("skeleton").provokes_villages and not Data.prop("rabbit").provokes_villages, "wolves and skeletons provoke villages, rabbits do not")
	check(Data.prop("skeleton").has_grave and not Data.prop("wolf").has_grave, "only skeletons have a grave")
	check("graves" in Data.prop("skeleton").hunt_groups, "a village hostile to skeletons hunts their graves too")

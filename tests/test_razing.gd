extends "res://tests/test_base.gd"
## A village that killed a skeleton which had attacked it goes on to destroy that skeleton's grave.

func _skeleton_at(p: Vector2) -> Node2D:
	main.occupied.clear()
	var grave: Node2D = main.bury_bone(p)
	main._spawn_skeleton(grave)
	return grave.skeletons[0]


func run() -> void:
	var v = get_nodes_in_group("villagers")[0]
	v.hunger_left = 1000.0
	var base: Vector2 = main.player.position + Vector2(0, 900)

	# A skeleton that attacked the village: after it dies, the grave is next.
	var skeleton := _skeleton_at(base)
	var grave: Node2D = skeleton.home
	main.mark_hostile(v.village, skeleton)
	v.position = skeleton.position + Vector2(20, 0)
	skeleton.hp = 1
	v._begin_fight(skeleton)
	v.swing_left = 0.0
	v._fight(0.01)
	check(skeleton.cleared, "the villager killed the skeleton")
	check(v.raze == grave, "it now has the skeleton's grave in its sights")
	v._decide()
	check(v.task == v.Task.FIGHT and v.target == grave, "and goes to destroy it")
	for i in 20:
		v.swing_left = 0.0
		v.position = grave.position + Vector2(20, 0)
		v._fight(0.01)
	check(grave.cleared or not is_instance_valid(grave), "the grave is destroyed")

	# A skeleton that never attacked the village: its grave is left alone.
	var other := _skeleton_at(base + Vector2(900, 0))
	var other_grave: Node2D = other.home
	v.raze = null
	v.position = other.position + Vector2(20, 0)
	other.hp = 1
	v._begin_fight(other)
	v.swing_left = 0.0
	v._fight(0.01)
	check(other.cleared and v.raze == null, "a skeleton that was not hostile to the village does not get its grave razed")
	check(not other_grave.cleared, "that grave stays")

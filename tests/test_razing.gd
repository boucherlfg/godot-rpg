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

	# While the alert lasts, every skeleton and grave in sight is a target, and it wears off.
	check(main.skeleton_alert_on(v.village), "an attack by a skeleton puts the village on alert")
	var third := _skeleton_at(base + Vector2(0, 300))
	v.position = third.position + Vector2(40, 0)
	check(v._find_enemy() == third, "an alerted village attacks any skeleton in sight, not only the attacker")
	third.cleared = true
	check(v._find_enemy() == third.home, "and then any grave in sight")
	main._decay_alerts(main.SKELETON_ALERT_TIME + 1.0)
	check(not main.skeleton_alert_on(v.village) and v._find_enemy() == null, "once the alert wears off they are left alone again")
	main.mark_hostile(v.village, third)
	main.skeleton_alert[v.village] = 5.0
	main._decay_alerts(6.0)
	check(not main.skeleton_alert_on(v.village), "the alert counts down")
	main.skeleton_alert.clear()

	# A skeleton killed when there is no alert: its grave is left alone.
	var other := _skeleton_at(base + Vector2(900, 0))
	var other_grave: Node2D = other.home
	v.raze = null
	v.position = other.position + Vector2(20, 0)
	other.hp = 1
	v._begin_fight(other)
	v.swing_left = 0.0
	v._fight(0.01)
	check(other.cleared and v.raze == null, "without an alert the grave is not razed")
	check(not other_grave.cleared, "that grave stays")

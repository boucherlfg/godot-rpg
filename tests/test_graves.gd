extends "res://tests/test_base.gd"
## Graves: placed on a grid, at most GRAVE_CLUSTER within GRAVE_RADIUS, one skeleton per grave.

func run() -> void:
	main.occupied.clear() # nothing blocks the test area
	var center: Vector2 = main.player.position + Vector2(0, 600)
	var first: Node2D = main.bury_bone(center)
	check(first != null, "the first grave is placed")
	var snapped: Vector2 = (first.position / main.GRAVE_GRID).round() * main.GRAVE_GRID
	check(first.position.distance_to(snapped) < 1.0, "it sits on the grave grid")

	var placed := 1
	var refused := 0
	for i in 20:
		var p := center + Vector2.from_angle(i * 0.7) * randf_range(20.0, 120.0)
		if main.bury_bone(p) != null:
			placed += 1
		else:
			refused += 1
	check(placed >= 1 and refused > 0, "some bones are refused once the area is full")
	var worst := 0
	for g in get_nodes_in_group("graves"):
		worst = maxi(worst, main.grave_count(g.position))
	check(worst <= 6, "never more than 6 graves within 220 px of each other (worst: %d)" % worst)
	check(not main.grave_room(center), "a full area has no room for another grave")

	# One skeleton per grave.
	var grave: Node2D = first
	grave.spawn_left = 0.0
	grave._process(0.1)
	check(grave.live_skeletons() == 1, "an empty grave raises a skeleton")
	grave.spawn_left = 0.0
	grave._process(0.1)
	grave._process(0.1)
	check(grave.live_skeletons() == 1 and grave.skeletons.size() == 1, "but never a second one while the first lives")

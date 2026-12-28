extends "res://tests/test_base.gd"
## Growth and respawn timers run a few times a second from main (the group "slow"), not every frame.

const Terrain := preload("res://terrain.gd")


func run() -> void:
	var mature := get_nodes_in_group("trees").filter(func(t): return t.stage == t.Stage.MATURE and not t.is_stump)
	check(mature.size() > 0 and not mature[0].is_in_group("slow"), "a mature tree has nothing to count down: not in the group")
	check(mature[0].is_processing() == false, "and does not run every frame")

	# A sprout grows through its stages.
	var p: Vector2 = main.player.position + Vector2(0, 160)
	var sprout: Node2D = main._add_tree(p)
	sprout.make_sprout()
	check(sprout.is_in_group("slow"), "a sprout is in the group")
	sprout.grow_left = 0.1
	sprout.slow_tick(0.5)
	check(sprout.stage == sprout.Stage.YOUNG and sprout.is_in_group("slow"), "it becomes a young tree and keeps growing")
	sprout.grow_left = 0.1
	sprout.slow_tick(0.5)
	check(sprout.stage == sprout.Stage.MATURE and not sprout.is_in_group("slow"), "then a mature tree, which leaves the group")

	# A felled tree regrows.
	for i in sprout.MAX_HP:
		sprout.hit()
	check(sprout.is_stump and sprout.is_in_group("slow"), "a stump counts down to regrowing")
	sprout.regrow_left = 0.1
	sprout.slow_tick(0.5)
	check(not sprout.is_stump and not sprout.is_in_group("slow"), "and grows back")

	# Bushes ripen, plants grow ripe.
	var bush: Node2D = main._add_bush(p + Vector2(100, 0), 0) # young
	check(bush.is_in_group("slow"), "a young bush is in the group")
	bush.grow_left = 0.1
	bush.slow_tick(0.5)
	bush.grow_left = 0.1
	bush.slow_tick(0.5)
	check(bush.stage == bush.Stage.BERRY and not bush.is_in_group("slow"), "it ripens into a berry bush and stops counting")
	var plant: Node2D = main._add_plant(p + Vector2(0, 100), "carrot", 0)
	check(plant.is_in_group("slow"), "a young plant is in the group")
	for i in plant.RIPE_STAGE:
		plant.grow_left = 0.1
		plant.slow_tick(0.5)
	check(plant.is_ripe() and not plant.is_in_group("slow"), "it ripens")

	# Burrows and dens spawn from the same tick.
	var burrow: Node2D = get_nodes_in_group("burrows")[0]
	var asked := [0]
	burrow.rabbit_wanted.connect(func(_b): asked[0] += 1)
	burrow.spawn_left = 0.1
	burrow.slow_tick(0.5)
	check(burrow.is_in_group("slow") and asked[0] == 1, "a burrow asks for a rabbit when its timer runs out")

	# main drives the tick.
	var young: Node2D = main._add_tree(p + Vector2(-100, 0))
	young.make_sprout()
	var before: float = young.grow_left
	main.slow_acc = 0.0
	main._process(0.5)
	check(young.grow_left < before, "main ticks everything in the group")

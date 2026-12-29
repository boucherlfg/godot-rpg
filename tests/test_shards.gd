extends "res://tests/test_base.gd"
## Shards of power guarded by golems: placement, the golem brain and drops, taking a shard, and what it unlocks.

func run() -> void:
	var shards := get_nodes_in_group("shards")
	check(shards.size() == main.SHARD_POWERS.size(), "one shard per power is placed")
	var powers: Array = shards.map(func(s): return s.power)
	check(powers.has("time") and powers.has("sight") and powers.has("creation") and powers.has("life"), "there is a shard of time, of sight, of growth and of life")
	for s in shards:
		check(s.position.distance_to(main.player.spawn_point) > main.SHARD_DIST_MIN - 300.0, "the %s shard is far from the shrine" % s.power)
		var guards := get_nodes_in_group("golems").filter(func(g): return g.home == s)
		check(guards.size() == main.GOLEMS_PER_SHARD, "the %s shard has %d golems" % [s.power, main.GOLEMS_PER_SHARD])
	for a in shards:
		for b in shards:
			if a != b:
				check(a.position.distance_to(b.position) >= main.SHARD_SPACING, "shards are far from each other")

	await process_frame
	for s in shards:
		var cluttered := 0
		for g in ["trees", "boulders", "bushes", "plants"]:
			for n in get_nodes_in_group(g):
				if not n.is_queued_for_deletion() and n.position.distance_to(s.position) < main.SHARD_CLEAR:
					cluttered += 1
		check(cluttered == 0, "the ground around the %s shard is cleared" % s.power)

	# Nothing is unlocked at the start.
	check(not main.speed_panel.visible and not main.explore_btn.visible, "the time and explore buttons start locked")

	# Golems: a skeleton's brain, a boulder's drops.
	var golem: Node2D = get_nodes_in_group("golems")[0]
	check(golem.get_script().get_base_script().resource_path == "res://skeleton.gd", "a golem runs the skeleton brain")
	check(not golem.is_in_group("skeletons"), "but it is not a skeleton")
	check(Data.prop("golem").drops == Data.prop("boulder").drops, "a golem drops what a boulder drops")
	var shard: Node2D = golem.home
	main.player.dead = false
	main.player.add_to_group("living") # (the player joins it when they spawn)
	main.player.position = shard.position + Vector2(30, 0)
	check(golem._intruder() == main.player, "a golem goes for whoever comes near its shard")
	var den: Node2D = get_nodes_in_group("dens")[0]
	main.occupied.clear()
	var grave: Node2D = main.bury_bone(shard.position + Vector2(60, 0))
	if grave != null:
		main._spawn_skeleton(grave)
		var skeleton: Node2D = grave.skeletons[0]
		main.player.position = Vector2(-9000, -9000)
		skeleton.position = shard.position + Vector2(20, 0)
		check(golem._intruder() != skeleton, "and leaves skeletons alone")
		skeleton.queue_free()
	main.player.position = shard.position + Vector2(30, 0)

	golem.hp = 1
	var drops_before := get_nodes_in_group("drops").size()
	golem.position = shard.position + Vector2(100, 0)
	golem.hit()
	check(golem.cleared and get_nodes_in_group("drops").size() > drops_before, "a destroyed golem drops loot")

	# Golems come back while the shard is there.
	check(shard.live_golems() == main.GOLEMS_PER_SHARD - 1, "one golem is missing")
	shard.spawn_left = 0.0
	shard._process(0.1)
	check(shard.live_golems() == main.GOLEMS_PER_SHARD, "a missing golem is replaced")
	shard.spawn_left = 0.0
	shard._process(0.1)
	check(shard.live_golems() == main.GOLEMS_PER_SHARD, "but never more than %d" % main.GOLEMS_PER_SHARD)
	var replacement: Node2D = shard.golems.back()
	check(replacement.home == shard and replacement.is_in_group("golems"), "the new golem guards the shard")

	# Taking a shard.
	var power: String = shard.power
	main.player.shard_target = shard
	main.player._process(0.01)
	check(main.player.powers.has(power), "taking a shard gives its power")
	check(not is_instance_valid(shard) or shard.is_queued_for_deletion(), "and the shard is gone")
	match power:
		"time":
			check(main.speed_panel.visible, "the shard of time unlocks the time buttons")
		"sight":
			check(main.explore_btn.visible, "the shard of sight unlocks explore mode")
		"creation":
			check(main.creation_btn.visible, "the shard of growth unlocks the Growth button")
		"life":
			check(main.life_btn.visible, "the shard of life unlocks the Life button")
	var left := get_nodes_in_group("golems").filter(func(g): return not g.cleared and g.home == shard)
	for g in left:
		g._process(0.1)
		check(g.cleared, "the golems crumble when their shard is gone")

	# The others too.
	for other in get_nodes_in_group("shards"):
		main.player.position = other.position + Vector2(0, 20)
		main.player.shard_target = other
		main.player._process(0.01)
	check(main.speed_panel.visible and main.explore_btn.visible and main.creation_btn.visible and main.life_btn.visible, "with every shard everything is unlocked")

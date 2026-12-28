extends "res://tests/test_base.gd"
## Druids: founders of a new village may become one. They roam casting Growth (10 +- 2 s cooldown): ungrown things first,
## and only when there are none in sight a mature tree, which wakes up as a treant that guards the trees near it.

func _vfx() -> Array:
	return main.get_children().filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("growth_vfx.gd"))


func _finish_casts() -> void:
	for v in _vfx():
		v._process(1.5) # (past the burst: it frees itself)


func _druid_at(p: Vector2) -> Node2D:
	var d = main._add_folk(p, "villager", 0)
	d.become_druid()
	return d


func run() -> void:
	check(main.NECRO_CHANCE == 0.10 and main.DRUID_CHANCE == 0.10, "10% of new villages get a necromancer and 10% a druid")

	# Founders become druids now and then.
	var found := false
	for i in 200:
		var a = main._add_folk(main.player.spawn_point + Vector2(50, 0), "villager", 0)
		var b = main._add_folk(main.player.spawn_point + Vector2(80, 0), "villager", 0)
		a.party = 7000 + i
		b.party = 7000 + i
		main.parties[7000 + i] = {"village": 0, "species": "villager", "left": 0.0, "alerted": false, "dest": Vector2.ZERO, "members": [a, b]}
		main._update_parties(0.1)
		if a.druid or b.druid:
			found = true
			var d = a if a.druid else b
			check(d.village == -1 and not d.necromancer, "a druid belongs to no village")
			check(d.tooltip_title().begins_with("Druid ("), "its tooltip says Druid")
			check(d.druid_cd >= 8.0 and d.druid_cd <= 12.0, "its first cooldown is 10 +- 2 s")
			break
	check(found, "founding a village can make a founder a druid")

	# A druid looks the same whichever people it comes from, and not like a villager, a goblin or a necromancer.
	var from_v = main._add_folk(main.player.spawn_point + Vector2(200, 0), "villager", 0)
	var from_g = main._add_folk(main.player.spawn_point + Vector2(240, 0), "goblin", 1)
	var look_v: Texture2D = from_v.texture
	var look_g: Texture2D = from_g.texture
	from_v.become_druid()
	from_g.become_druid()
	check(from_v.texture == from_g.texture and from_v.texture != look_v and from_g.texture != look_g, "druids from both peoples look the same, and not like a villager or a goblin")
	check(from_v.texture != preload("res://assets/necromancer.png") and from_v.texture.get_size() == look_v.get_size() and from_v.self_modulate == Color.WHITE, "nor like a necromancer; same frame size, no tint")

	# A clear patch of ground to test on.
	var base: Vector2 = main.player.spawn_point + Vector2(0, 700)
	main._clear_around(base, 1200.0)
	await process_frame
	main.occupied.clear()
	var druid := _druid_at(base)
	druid.druid_cd = 0.0

	# Ungrown things come first, even when a mature tree is closer.
	var mature: Node2D = main._add_tree(base + Vector2(80, 0))
	var sprout: Node2D = main._add_tree(base + Vector2(400, 0))
	sprout.make_sprout()
	check(mature.is_mature_tree(), "(a mature tree)")
	check(druid._druid_target() == sprout, "it grows ungrown things before it wakes any tree")
	# Nothing ungrown in sight: the mature tree.
	sprout.queue_free()
	sprout.remove_from_group("trees")
	check(druid._druid_target() == mature, "with nothing ungrown in sight it picks a mature tree")

	# Casting: a sprout within range, ready: it takes a second, then the cooldown starts.
	var sprout2: Node2D = main._add_tree(base + Vector2(100, 60))
	sprout2.make_sprout()
	check(druid._druid_target() == sprout2, "(a new sprout)")
	druid._druid_step()
	check(druid.druid_casting and _vfx().size() == 1, "it casts Growth with the vfx")
	check(sprout2.stage != sprout2.Stage.MATURE, "which takes a second to have an effect")
	_finish_casts()
	await process_frame
	check(sprout2.stage == sprout2.Stage.MATURE and not druid.druid_casting, "then the sprout is a mature tree")
	check(druid.druid_cd >= 8.0 and druid.druid_cd <= 12.0, "and its cooldown is 10 +- 2 s (%.1f)" % druid.druid_cd)

	# On cooldown it waits.
	var sprout3: Node2D = main._add_tree(base + Vector2(100, -60))
	sprout3.make_sprout()
	druid._druid_step()
	check(_vfx().is_empty() and not druid.druid_casting, "on cooldown it does not cast")
	sprout3.queue_free()
	sprout3.remove_from_group("trees")

	# Waking a tree.
	for t in get_nodes_in_group("trees"): # only mature trees left around
		if t.position.distance_to(base) < 1000.0 and t.can_grow():
			t.remove_from_group("trees")
			t.queue_free()
	druid.druid_cd = 0.0
	var target: Node2D = druid._druid_target()
	check(target != null and target.is_mature_tree(), "a mature tree is the target")
	druid.position = target.position + Vector2(-60, -10) # (nearer to it than to the other trees)
	druid._druid_step()
	check(druid.druid_casting and _vfx().size() == 1, "it casts at the tree")
	var spot: Vector2 = target.position
	_finish_casts()
	await process_frame
	var treants := get_nodes_in_group("treants")
	check(treants.size() == 1 and treants[0].position.is_equal_approx(spot), "the tree is now a treant, where the tree stood")
	check(not is_instance_valid(target) or target.is_queued_for_deletion(), "and the tree is gone")
	check(druid.druid_cd >= 7.0 and druid.druid_cd <= 12.0, "and the druid's cooldown started")
	var next_target: Node2D = druid._druid_target()
	check(next_target == null or next_target.position != spot, "the awakened tree is no longer a target")

	# A treant guards the trees near it: it goes for whoever is chopping.
	var treant: Node2D = treants[0]
	var tree_near: Node2D = main._add_tree(spot + Vector2(150, 0))
	main.player.dead = false
	main.player.add_to_group("living")
	main.player.position = spot + Vector2(200, 0)
	check(treant._intruder() == null, "it leaves someone who is not chopping alone")
	main.player.attack_target = tree_near
	check(treant._intruder() == main.player, "it goes for the player chopping a tree near it")
	main.player.attack_target = null
	var v = main._add_folk(spot + Vector2(-200, 0), "villager", 0)
	v.task = v.Task.CHOP
	v.target = tree_near
	check(treant._intruder() == v, "or a villager at work on a tree")
	v.position = spot + Vector2(1500, 0)
	check(treant._intruder() == null, "but not one far away")
	v.task = v.Task.IDLE
	check(treant.get_script().get_base_script().resource_path == "res://skeleton.gd" and not treant.is_in_group("skeletons"), "it runs the skeleton brain, and is not a skeleton")

	# Treants drop what a tree drops.
	var drops_before := get_nodes_in_group("drops").size()
	treant.hp = 1
	treant.hit()
	check(treant.cleared and get_nodes_in_group("drops").size() > drops_before, "a dead treant drops loot like a tree")

	# A druid hits back when the player attacks it.
	main.player.position = druid.position + Vector2(30, 0)
	druid.attacked_by(main.player)
	check(druid.task == druid.Task.FIGHT and druid.target == main.player, "a druid hits back at the player")

	# The number of treants is capped.
	var woken := 0
	for i in main.MAX_TREANTS + 5:
		var t: Node2D = main._add_tree(base + Vector2(-900 + 60 * (i % 30), -500 + 80 * (i / 30)))
		if main.awaken_tree(t) != null:
			woken += 1
	check(get_nodes_in_group("treants").size() <= main.MAX_TREANTS, "druids stop at %d treants" % main.MAX_TREANTS)

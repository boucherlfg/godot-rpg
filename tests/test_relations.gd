extends "res://tests/test_base.gd"
## How villages feel about the player, and who attacks whom on sight.

func run() -> void:
	var rel = main.relations
	var villagers := get_nodes_in_group("villagers")
	var goblins := get_nodes_in_group("goblins")
	var v = villagers[0]
	var g = goblins[0]
	var player = main.player

	check(not rel.hostile(v.village), "villages start neutral")
	v.attacked_by(player)
	check(rel.hostile(v.village), "hitting a villager makes its village hostile")
	check(not rel.hostile(g.village), "other villages stay neutral")
	rel._process(60.0)
	check(not rel.hostile(v.village) and rel.value[v.village] <= 0.0, "the relation recovers by itself, up to neutral")
	rel.offend(v.village)
	rel.improve(v.village, 10.0)
	check(rel.value[v.village] == -15.0, "a favour softens a grudge")
	rel.reset()
	rel.improve(v.village, 10.0)
	check(rel.value[v.village] == 10.0 and not rel.friendly(v.village), "a favour raises the relation above neutral")
	rel.improve(v.village, 20.0)
	check(rel.friendly(v.village), "enough favours make the village a friend")
	rel.improve(v.village, 1000.0)
	check(rel.value[v.village] == 100.0, "the relation stops at its maximum")
	rel.offend(v.village)
	check(rel.value[v.village] == 75.0 and not rel.hostile(v.village), "a friend forgives a hit")
	rel._process(100.0)
	check(rel.value[v.village] < 75.0 and rel.value[v.village] > 0.0, "friendship slowly fades towards neutral")
	rel.reset()
	rel.offend(v.village)
	rel.offend(g.village)
	rel.reset()
	check(not rel.hostile(v.village) and not rel.hostile(g.village), "reset forgives everyone")
	rel.improve(g.village, 50.0)
	rel.reset()
	check(not rel.friendly(g.village), "and forgets friendships too")
	check(player.died.is_connected(rel.reset), "the player's death resets every grudge")

	# On-sight fights.
	player.dead = false
	player.position = v.position + Vector2(30, 0)
	check(v._find_enemy() != player, "a neutral village leaves the player alone")
	rel.offend(v.village)
	check(v._find_enemy() == player, "a hostile village attacks the player on sight")
	rel.reset()

	g.position = v.position + Vector2(40, 0)
	player.position = Vector2(-5000, -5000)
	check(v._find_enemy() != g, "villages ignore each other unless they are scouting")
	v.party = 12345
	check(v._find_enemy() == g, "a scout party attacks another village on sight")
	v.party = -1

	# Feeding and helping to build raise the relation, for villagers and goblins alike.
	main.player.attack_tool = "berry"
	for npc in [v, g]:
		var species: String = npc.species
		rel.reset()
		var before: float = rel.value.get(npc.village, 0.0)
		npc.feed(main.player)
		check(rel.value[npc.village] > before, "feeding a %s raises its village's relation" % species)
		var site = main.add_chest(main.player.position + Vector2(200, 0), npc.village)
		main.player.build_target = site
		var before_build: float = rel.value[npc.village]
		main.player._help_build(0.5)
		check(rel.value[npc.village] > before_build, "helping a %s village build raises its relation" % species)
		main.player.build_target = null
		site.queue_free()
		rel.reset()
		rel.improve(npc.village, 30.0)
		check(rel.friendly(npc.village), "a %s village can become a friend" % species)

	# Wolves and skeletons work like the player: attacks drop the relation, it recovers by itself.
	rel.reset()
	for kind in ["wolf", "skeleton"]:
		check(not rel.hostile(v.village, kind), "%s: villages start neutral" % kind)
		rel.offend(v.village, kind)
		check(rel.hostile(v.village, kind), "%s: an attack makes the village hostile to them" % kind)
		check(not rel.hostile(g.village, kind) and not rel.hostile(v.village), "%s: only that village, and only that kind" % kind)
		rel.offend(v.village, kind)
		rel.reset()
		check(rel.hostile(v.village, kind), "%s: the player's death does not wipe it" % kind)
		rel._process(200.0)
		check(not rel.hostile(v.village, kind), "%s: it calms down by itself like any grudge" % kind)

	# While hostile to wolves, a village attacks any wolf in sight.
	var den: Node2D = get_nodes_in_group("dens")[0]
	main._spawn_wolf(den)
	var wolf: Node2D = den.wolves[0]
	wolf.position = v.position + Vector2(50, 0)
	player.position = Vector2(-5000, -5000)
	check(v._find_enemy() != wolf, "a calm village leaves wolves alone")
	rel.offend(v.village, "wolf")
	check(v._find_enemy() == wolf, "a village hostile to wolves attacks the ones it sees")
	wolf.queue_free()

	# Creatures say what they are (PropData.species), and hostility is filed under it.
	for id in ["villager", "goblin", "rabbit", "wolf", "skeleton"]:
		check(main.Data.prop(id).species == id, "%s data names its species" % id)
	var before_wolf: float = rel.creatures["wolf"].get(v.village, 0.0)
	var den2: Node2D = get_nodes_in_group("dens")[0]
	main._spawn_wolf(den2)
	main.mark_hostile(v.village, den2.wolves.back())
	check(rel.creatures["wolf"][v.village] < before_wolf, "an attack by a wolf is filed under wolves")
	check(rel.creatures.get("skeleton", {}).get(v.village, 0.0) == 0.0, "and not under skeletons")

	# A village that is attacked by another village turns on all of its members for a while.
	rel.creatures.clear()
	var b = goblins[0]
	var other_goblin = goblins[1]
	main.defend_village(v.village, b, v.position)
	check(rel.hostile(v.village, "village:%d" % b.village), "an attack by another village makes the village hostile to it")
	check(not rel.hostile(g.village, "village:%d" % v.village), "only the attacked village")
	player.position = Vector2(-5000, -5000)
	b.position = v.position + Vector2(60, 0)
	other_goblin.position = v.position + Vector2(80, 0)
	v.party = -1
	check(v._find_enemy() in [b, other_goblin], "and it attacks the members of that village in sight, not only the attacker")
	rel._process(200.0)
	check(not rel.hostile(v.village, "village:%d" % b.village), "it calms down by itself")

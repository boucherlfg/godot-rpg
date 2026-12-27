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
	rel.improve(v.village, 1000.0)
	check(rel.value[v.village] == 0.0, "feeding and helping never push a relation above neutral")
	rel.offend(v.village)
	rel.offend(g.village)
	rel.reset()
	check(not rel.hostile(v.village) and not rel.hostile(g.village), "reset forgives everyone")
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

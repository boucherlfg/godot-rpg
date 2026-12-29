extends "res://tests/test_base.gd"
## Scouting: a village of 10 sends a party of 5 spaced apart; a party still alive after its time founds a new village.

func _members(v: int) -> Array:
	return get_nodes_in_group("v%d" % v)


func run() -> void:
	var seed_npc = get_nodes_in_group("villagers")[0]
	var v: int = seed_npc.village
	var species: String = main.village_species[v]

	# A small village sends nobody.
	main.scout_cd[v] = 0.0
	main.scout_check_left = 0.0
	main._check_scouts(0.1)
	var small_parties: Array = main.parties.values().filter(func(p): return p["village"] == v)
	if _members(v).size() < main.SCOUT_POP:
		check(small_parties.is_empty(), "a village under %d people sends no scouts" % main.SCOUT_POP)

	# At the population threshold it does.
	while _members(v).size() < main.SCOUT_POP:
		main._add_folk(seed_npc.position + Vector2(randf_range(-80, 80), randf_range(-80, 80)), species, v)
	main.scout_cd[v] = 0.0
	main.scout_check_left = 0.0
	main._check_scouts(0.1)
	var mine: Array = main.parties.keys().filter(func(id): return main.parties[id]["village"] == v)
	check(mine.size() == 1, "a village of %d sends one scout party" % main.SCOUT_POP)
	if mine.is_empty():
		return
	var id: int = mine[0]
	var party: Dictionary = main.parties[id]
	check(party["members"].size() == main.SCOUT_PARTY, "the party has %d members" % main.SCOUT_PARTY)
	check(party["left"] == main.PARTY_TIME, "it has %d seconds before it settles" % main.PARTY_TIME)
	check(Rect2(Vector2.ZERO, main.WORLD_SIZE).has_point(party["dest"]), "its waypoint is somewhere in the world")
	var spaced := true
	for a in party["members"]:
		check(a.party == id, "every member knows it is scouting")
		for b in party["members"]:
			if a != b and a.scout_off.distance_to(b.scout_off) < 150.0:
				spaced = false
	check(spaced, "the members keep their distance from each other")
	main.scout_check_left = 0.0
	main._check_scouts(0.1)
	check(main.parties.keys().filter(func(i): return main.parties[i]["village"] == v).size() == 1, "no second party while the cooldown runs")

	# Alive after the time: a new village.
	var villages_before: int = main.village_species.size()
	var members: Array = party["members"].duplicate()
	party["left"] = 0.0
	main._update_parties(0.1)
	check(not main.parties.has(id), "the party is dissolved")
	check(main.village_species.size() == villages_before + 1, "a new village exists")
	var nv := -1
	for m in members:
		nv = maxi(nv, m.village) # (a founder may have turned into a necromancer or a druid, who have no village)
	check(nv != v and main.village_species[nv] == species, "the founders belong to a new village of the same species")
	for m in members:
		check((m.village == nv or m.necromancer or m.druid) and m.party == -1, "every founder joined the new village (or became a loner necromancer or druid) and stopped scouting")

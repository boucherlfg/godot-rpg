extends "res://tests/test_base.gd"
## Bones crumble after a minute, ordinary villagers leave them alone, new villages may get a necromancer,
## and a necromancer turns humanoid bones into graves.

const DropScript := preload("res://drop.gd")


func _bone(at: Vector2, kind := "bone_villager") -> Node2D:
	var d := DropScript.new()
	d.item = kind
	d.position = at
	main.add_child(d)
	return d


func run() -> void:
	check(get_nodes_in_group("cemeteries").is_empty(), "no cemeteries exist")
	var folk := get_nodes_in_group("villagers")
	check(folk.size() >= 2, "there are villagers to work with")

	var b := _bone(main.player.position + Vector2(300, 0))
	check(b.lifetime == 60.0, "a bone gets a one minute lifetime")
	var rabbit_bone := _bone(main.player.position + Vector2(320, 0), "bone_rabbit")
	check(rabbit_bone.lifetime == 60.0, "so does every species' bone")
	var log := DropScript.new()
	log.item = "log"
	main.add_child(log)
	check(log.lifetime == INF, "other items are unaffected")

	var v = folk[0]
	var near := _bone(v.position + Vector2(20, 0))
	v._pickup_floor()
	check(v.target != near, "a villager does not pick bones up to bury them")

	# New villages sometimes get a necromancer.
	var found := false
	var n = null
	var novice_village := -1
	for i in 200: # (10% of the new villages: new founders every time)
		var a = main._add_folk(main.player.spawn_point + Vector2(50, 0), "villager", 0)
		var c = main._add_folk(main.player.spawn_point + Vector2(80, 0), "villager", 0)
		a.party = 900 + i
		c.party = 900 + i
		main.parties[900 + i] = {"village": a.village, "species": "villager", "left": 0.0, "alerted": false, "dest": Vector2.ZERO, "members": [a, c]}
		main._update_parties(0.1)
		if a.necromancer or c.necromancer:
			found = true
			n = a if a.necromancer else c
			novice_village = (c if n == a else a).village
			break
	check(found, "founding a village can turn a founder into a necromancer")

	# A necromancer raises a grave from a humanoid bone.
	n.hunger_left = 1000.0
	n.position = main.player.position + Vector2(0, 400)
	var bone := _bone(n.position + Vector2(150, 0))
	var graves_before := get_nodes_in_group("graves").size()
	n._necromancer_step()
	check(n.task == n.Task.RAISE and n.target == bone, "a necromancer heads for a humanoid bone")
	Engine.time_scale = 10.0
	for i in 400:
		await process_frame
		if not is_instance_valid(bone) or bone.is_queued_for_deletion():
			break
	Engine.time_scale = 1.0
	check(get_nodes_in_group("graves").size() == graves_before + 1, "the bone became a grave")

	# Necromancers fight back, but feebly.
	check(n.max_hp <= n.NECRO_HP and n.hp <= n.NECRO_HP, "a necromancer is frail")
	for f in get_nodes_in_group("folk"):
		f._release()
	n._rest(0.1)
	n.position = main.player.position + Vector2(0, 700)
	var raider = get_nodes_in_group("goblins")[0]
	raider.position = n.position + Vector2(20, 0)
	n.attacked_by(raider)
	check(n.task == n.Task.FIGHT and n.target == raider, "a necromancer hits back at whoever attacks it")
	n.swing_left = 0.0
	n._fight(0.01)
	check(n.swing_left == n.NECRO_SWING and n.NECRO_SWING > n.SWING, "its blows come slower than a fighter's")

	main.player.dead = false
	main.player.position = n.position + Vector2(20, 0)
	n._rest(0.1)
	var offended_before: int = main.relations.value.size()
	n.attacked_by(main.player)
	check(main.relations.value.size() == offended_before, "a loner has no village whose relation could drop")
	check(n.task == n.Task.FIGHT and n.target == main.player and n._enemy_ok(), "a necromancer fights back against the player who hit it")

	# A necromancer belongs to no village.
	check(n.village == -1, "a necromancer is part of no village")
	for g in n.get_groups():
		check(not str(g).begins_with("v") or str(g) == "villagers", "and is in no village group (%s)" % g)
	check(get_nodes_in_group("v%d" % novice_village).filter(func(m): return m == n).is_empty(), "the founded village does not count it")
	check(n.tooltip_title().begins_with("Necromancer ("), "its tooltip just says Necromancer")

	# A necromancer looks the same whichever people it comes from: a hooded, caped figure of its own.
	var from_villagers = main._add_folk(main.player.spawn_point + Vector2(200, 0), "villager", 0)
	var from_goblins = main._add_folk(main.player.spawn_point + Vector2(240, 0), "goblin", 1)
	var villager_look: Texture2D = from_villagers.texture
	var goblin_look: Texture2D = from_goblins.texture
	from_villagers.become_necromancer()
	from_goblins.become_necromancer()
	check(from_villagers.texture == from_goblins.texture, "necromancers from both peoples look the same")
	check(from_villagers.texture != villager_look and from_goblins.texture != goblin_look, "and not like a villager or a goblin")
	check(from_villagers.texture.get_size() == villager_look.get_size() and from_villagers.self_modulate == Color.WHITE, "same frame size, no tint")

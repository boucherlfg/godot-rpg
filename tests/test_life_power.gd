extends "res://tests/test_base.gd"
## The power of Life: choose a creature in the list, right-click the ground, and after a time that depends on its size it
## appears. Rabbits and wolves join the nearest burrow or den; people join the nearest village in view or found a new one;
## treants, skeletons and golems guard where they appeared. The player's own limits make the oldest spawn fade away.

const Terrain := preload("res://terrain.gd")


func _vfx() -> Array:
	return main.get_children().filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("growth_vfx.gd"))


func _finish_casts() -> void:
	for v in _vfx():
		v._process(v.duration + 0.5)


func _land() -> Vector2:
	return main.player.spawn_point + Vector2(0, 500)


func run() -> void:
	check(not main.life_btn.visible, "the Life button is hidden until the shard is taken")
	main.player.powers["life"] = true
	main.player.power_gained.emit("life")
	check(main.life_btn.visible and not main.life_panel.visible, "the shard of life shows the button (the list opens when armed)")
	main.player.dead = false
	main.hud_group.visible = true

	# Times by size, smallest first; limits.
	var order: Array = main.life_panel.CREATURES
	var times: Array = order.map(func(sp): return main.LIFE_TIME[sp])
	var sorted_times := times.duplicate()
	sorted_times.sort()
	check(times == sorted_times and times[0] == 1.0 and times[times.size() - 1] == 3.0, "the list runs from small to big, and bigger creatures take longer (1 to 3 s)")
	check(main.LIFE_TOTAL_CAP == 100, "the total limit is 100")
	check(order.all(func(sp): return main.LIFE_CAPS.has(sp) and main.LIFE_TIME.has(sp)), "every creature has a time and a limit")

	# The button, the list and the key.
	main.creation_btn.visible = true
	main.creation_btn.set_on(true)
	main.life_btn.set_on(true)
	check(main.player.armed_power == "life" and main.life_panel.visible and not main.creation_btn.on, "arming Life shows the list and puts Growth away")
	check(main.life_panel.choice == "rabbit", "the first choice is the rabbit")
	main.life_panel.select("wolf")
	check(main.life_panel.choice == "wolf", "clicking a creature chooses it")
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	main.life_panel._gui_input(wheel)
	check(main.life_panel.choice == "villager", "the wheel over the list changes the choice")
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	main._unhandled_input(esc)
	check(main.player.armed_power == "" and not main.life_panel.visible, "Esc puts it away and closes the list")
	var l_key := InputEventKey.new()
	l_key.pressed = true
	l_key.keycode = KEY_L
	main._unhandled_input(l_key)
	check(main.player.armed_power == "life", "L arms it")
	main._unhandled_input(l_key)

	# A cast: it takes the creature's time, with a vfx, one at a time; not on water.
	main.life_btn.set_on(true)
	main.life_panel.select("wolf")
	var water := Vector2.INF
	for i in Terrain.tiles.size():
		if Terrain.tiles[i] == Terrain.WATER:
			water = Vector2((i % Terrain.n) + 0.5, (i / Terrain.n) + 0.5) * Terrain.tile_px
			break
	main.player.right_click(water)
	check(not main.life_busy, "nothing happens on water")
	var p := _land()
	var wolves_before := get_nodes_in_group("wolves").size()
	main.player.right_click(p)
	check(main.life_busy and _vfx().size() == 1 and _vfx()[0].duration == main.LIFE_TIME["wolf"], "a cast starts, as long as a wolf takes")
	check(get_nodes_in_group("wolves").size() == wolves_before, "and the wolf is not there yet")
	main.player.right_click(p + Vector2(100, 0))
	check(_vfx().size() == 1, "a second cast is refused while one is under way")
	_finish_casts()
	await process_frame
	check(get_nodes_in_group("wolves").size() == wolves_before + 1 and not main.life_busy, "then the wolf appears")
	var wolf: Node2D = main.life_alive("wolf")[0]["node"]
	check(wolf.position.is_equal_approx(p), "where it was cast")
	var den: Node2D = main._nearest_of("dens", p)
	check(wolf.home == den and not den.wolves.has(wolf), "it joined the nearest den (seen or not), without using up the den's own limit")

	# A rabbit joins the nearest burrow.
	var rabbit: Node2D = main.spawn_life("rabbit", p + Vector2(0, 100))
	check(rabbit.home == main._nearest_of("burrows", rabbit.position) and not rabbit.home.rabbits.has(rabbit), "a rabbit joins the nearest burrow")

	# People join the nearest village of their kind in view, else found a new one.
	var folk = get_nodes_in_group("goblins")[0]
	var gv: int = folk.village
	var around := Rect2(folk.position - Vector2(300, 300), Vector2(600, 600))
	check(main._visible_village("goblin", folk.position + Vector2(50, 0), around) == gv, "a goblin village in view is found")
	check(main._visible_village("goblin", folk.position, Rect2(-100000, -100000, 10, 10)) == -1, "none in view: -1")
	check(main._visible_village("villager", folk.position, around) != gv, "and only villages of the same kind count")
	var villages_before: int = main.village_species.size()
	var stranger: Node2D = main.spawn_life("goblin", Vector2(500, 5000)) # (nothing of ours is in view there: the camera is elsewhere)
	if stranger != null and main._visible_village("goblin", stranger.position, Rect2(-100000, -100000, 10, 10)) == -1:
		check(stranger.village >= 0, "a goblin spawned out of sight of any goblin village is a founder")
	check(main.village_species.size() >= villages_before, "(villages only ever grow in number)")

	# Treants, skeletons and golems guard where they appeared.
	for sp in ["treant", "skeleton", "golem"]:
		var c: Node2D = main.spawn_life(sp, p + Vector2(300, 0))
		check(c != null and is_instance_valid(c.home) and c.home.position.is_equal_approx(c.position) and c.species == sp, "a %s guards its spawn point" % sp)

	# The player's limits: over a limit the oldest of that kind fades.
	var first_rabbits: Array = []
	for i in main.LIFE_CAPS["rabbit"] + 3:
		var r: Node2D = main.spawn_life("rabbit", p + Vector2(i * 10, 200))
		if first_rabbits.size() < 3:
			first_rabbits.append(r)
	check(main.life_count("rabbit") == main.LIFE_CAPS["rabbit"], "only %d rabbits stay alive" % main.LIFE_CAPS["rabbit"])
	check(first_rabbits.all(func(r): return r.cleared), "the oldest ones faded away")
	await create_timer(0.8).timeout
	check(first_rabbits.all(func(r): return not is_instance_valid(r)), "and are gone")

	# Dead spawns free their slot.
	var victim: Node2D = main.life_alive("rabbit").back()["node"]
	for i in 5:
		victim.hit()
	check(main.life_count("rabbit") == main.LIFE_CAPS["rabbit"] - 1, "a rabbit that dies frees its slot")

	# The total limit.
	for sp in ["skeleton", "goblin", "wolf", "villager", "treant", "golem"]:
		for i in main.LIFE_CAPS[sp]:
			main.spawn_life(sp, p + Vector2(-600 + i * 20, 400))
	for i in 3:
		main.spawn_life("rabbit", p + Vector2(i * 10, 300))
	check(main.life_count() <= main.LIFE_TOTAL_CAP, "never more than %d in all (%d)" % [main.LIFE_TOTAL_CAP, main.life_count()])

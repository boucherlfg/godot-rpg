extends "res://tests/test_base.gd"
## The power of Creation: armed with its button, a right click makes whatever grows fully grown one second later (nothing chosen
## in the list), or places the chosen prop after its time if the spot is legal.

const Terrain := preload("res://terrain.gd")


## Plays a cast to its end (the vfx runs the second).
## A spot near `around` where a prop of this kind is legal.
func _legal_spot(kind: String, around: Vector2) -> Vector2:
	for r in range(0, 1400, 40):
		for a in 12:
			var p := around + Vector2.from_angle(a * TAU / 12.0) * r
			if main.prop_legal(kind, p):
				return p
	return Vector2.INF


func _vfx() -> Array:
	return main.get_children().filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("growth_vfx.gd") and not n.is_queued_for_deletion())


func _finish_cast() -> void:
	for n in main.get_children():
		if n.get_script() != null and n.get_script().resource_path.ends_with("growth_vfx.gd"):
			n._process(5.0) # (past the burst: it frees itself)


func run() -> void:
	check(not main.creation_btn.visible, "the Creation button is hidden until the shard is taken")
	main.player.powers["creation"] = true
	main.player.power_gained.emit("creation")
	check(main.creation_btn.visible, "the shard of creation shows it")

	var base: Vector2 = main.player.spawn_point + Vector2(0, 600)
	main.occupied.clear()

	# Arming and disarming.
	main.creation_btn.set_on(true)
	check(main.player.armed_power == "creation", "the button arms the power")
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	main._unhandled_input(esc)
	check(main.player.armed_power == "" and not main.creation_btn.on, "Esc puts it away")
	main.creation_btn.set_on(true)

	# A sprout, anywhere in view (not near the player).
	var far: Vector2 = main.player.position + Vector2(900, 0)
	var sprout: Node2D = main._add_tree(far)
	sprout.make_sprout()
	main.player.right_click(sprout.position + Vector2(0, -20))
	check(main.creation_busy, "a cast starts")
	check(sprout.stage != sprout.Stage.MATURE, "and takes a second to have an effect")
	var spare: Node2D = main._add_tree(far + Vector2(200, 0))
	spare.make_sprout()
	main.player.right_click(spare.position + Vector2(0, -20))
	check(_vfx().size() == 1, "a second cast is refused while one is under way: one at a time")
	_finish_cast()
	await process_frame
	check(sprout.stage == sprout.Stage.MATURE and not sprout.is_in_group("slow"), "a sprout is a mature tree after the second")
	check(not main.creation_busy, "and the power is ready again")
	check(spare.stage != spare.Stage.MATURE, "the second target was not touched")

	# A young tree, a stump, a bush, a plant (also a crop).
	var young: Node2D = main._add_tree(far + Vector2(0, 200))
	young.make_sprout()
	young.stage = young.Stage.YOUNG
	main.player.right_click(young.position + Vector2(0, -20))
	_finish_cast()
	await process_frame
	check(young.stage == young.Stage.MATURE, "a young tree grows up")

	var stump: Node2D = main._add_tree(far + Vector2(0, -200))
	for i in stump.MAX_HP:
		stump.hit()
	check(stump.is_stump, "(a felled tree)")
	main.player.right_click(stump.position + Vector2(0, -10))
	_finish_cast()
	await process_frame
	check(not stump.is_stump and stump.is_mature_tree(), "a stump grows back into a tree")

	var bush: Node2D = main._add_bush(far + Vector2(-300, 0), 0)
	main.player.right_click(bush.position + Vector2(0, -20))
	_finish_cast()
	await process_frame
	check(bush.stage == bush.Stage.BERRY, "a young bush becomes a berry bush")

	var plant: Node2D = main._add_plant(far + Vector2(-300, 200), "carrot", 0)
	main.player.right_click(plant.position + Vector2(0, -20))
	_finish_cast()
	await process_frame
	check(plant.is_ripe(), "a young plant is ripe")

	# Things that are already grown, and empty ground, do nothing.
	main.player.right_click(plant.position + Vector2(0, -20))
	check(not main.creation_busy, "a ripe plant is not a target")
	main.player.right_click(far + Vector2(5000, 5000))
	check(not main.creation_busy, "neither is empty ground")

	# Unarmed, a right click is a right click again.
	main.creation_btn.set_on(false)
	check(main.player.armed_power == "", "the power is disarmed")
	var sprout2: Node2D = main._add_tree(far + Vector2(0, 400))
	sprout2.make_sprout()
	main.player.right_click(sprout2.position + Vector2(0, -20))
	check(not main.creation_busy, "unarmed: nothing is cast")


	# --- placing props -------------------------------------------------------------------------------------------
	main.creation_btn.set_on(true)
	check(main.creation_panel.visible and main.creation_panel.choice == "", "the list opens with Grow chosen (nothing)")
	base = main.player.spawn_point + Vector2(0, 700)
	main._clear_around(base, 900.0)
	await process_frame
	main.occupied.clear()
	check(main.creation_panel.CHOICES.slice(1).all(func(k): return main.PROP_TIME.has(k)), "every prop has a time")

	# A tree: legal on grass, after two seconds, mature.
	main.creation_panel.select("tree")
	var spot := _legal_spot("tree", base)
	check(main.prop_legal("tree", spot), "(a legal spot for a tree)")
	var trees_before := get_nodes_in_group("trees").size()
	main.player.right_click(spot)
	check(main.creation_busy and _vfx().size() == 1 and _vfx()[0].duration == main.PROP_TIME["tree"], "placing a tree takes as long as a tree takes")
	check(get_nodes_in_group("trees").size() == trees_before, "and it is not there yet")
	_finish_cast()
	await process_frame
	check(get_nodes_in_group("trees").size() == trees_before + 1 and not main.creation_busy, "then the tree stands there")
	var placed: Node2D = get_nodes_in_group("trees").filter(func(t): return t.position.is_equal_approx(spot))[0]
	check(placed.is_mature_tree(), "mature")

	# The same spot is no longer legal (no room), water and the wrong terrain are refused.
	check(not main.prop_legal("tree", spot), "no room for another tree on top of it")
	main.player.right_click(spot)
	check(not main.creation_busy, "so the cast is refused")
	var water := Vector2.INF
	var gravel := Vector2.INF
	for i in Terrain.tiles.size():
		var q := Vector2((i % Terrain.n) + 0.5, (i / Terrain.n) + 0.5) * Terrain.tile_px
		if water == Vector2.INF and Terrain.tiles[i] == Terrain.WATER:
			water = q
		if gravel == Vector2.INF and Terrain.tiles[i] == Terrain.GRAVEL and q.x > 400 and q.y > 400 and q.x < main.WORLD_SIZE.x - 400 and q.y < main.WORLD_SIZE.y - 400:
			gravel = q
	check(not main.prop_legal("tree", water) and not main.prop_legal("grave", water), "nothing is placed in water")
	var on_grass := Vector2.INF
	for r in range(0, 1600, 40):
		for k in 12:
			var cand := base + Vector2(0, 300) + Vector2.from_angle(k * TAU / 12.0) * r
			if on_grass == Vector2.INF and Terrain.kind_at(cand) == Terrain.GRASS and main.prop_legal("tree", cand):
				on_grass = cand
	check(on_grass != Vector2.INF and not main.prop_legal("boulder", on_grass), "boulders are not placed on grass")
	main._clear_around(gravel, 300.0)
	await process_frame
	check(main.prop_legal("boulder", gravel) and not main.prop_legal("tree", gravel), "a boulder is legal on gravel, a tree is not")
	check(main.place_prop("tree", gravel) == null, "placing an illegal prop does nothing")

	# The other props.
	main.creation_panel.select("boulder")
	main.player.right_click(gravel)
	check(main.creation_busy and _vfx()[0].duration == main.PROP_TIME["boulder"], "a boulder cast starts")
	_finish_cast()
	await process_frame
	check(get_nodes_in_group("boulders").any(func(b): return b.position.is_equal_approx(gravel)), "and the boulder is there")
	main.occupied.clear()
	var made := {}
	for kind in ["bush", "berry_bush", "plant", "grave"]:
		var where := _legal_spot(kind, base + Vector2(0, 200))
		var node: Node2D = main.place_prop(kind, where)
		made[kind] = node
	check(made["bush"] != null and made["bush"].stage == made["bush"].Stage.BUSH, "a bush is a plain bush")
	check(made["berry_bush"] != null and made["berry_bush"].stage == made["berry_bush"].Stage.BERRY, "a berry bush is ripe")
	check(made["plant"] != null and made["plant"].is_ripe(), "a wild plant is ripe")
	check(made["grave"] != null and made["grave"].is_in_group("graves"), "a grave is a grave")

	# Back to nothing chosen: a right click grows again.
	main.creation_panel.select("")
	var sprout3: Node2D = main._add_tree(base + Vector2(-400, 300))
	sprout3.make_sprout()
	main.player.right_click(sprout3.position + Vector2(0, -20))
	check(main.creation_busy, "with nothing chosen it grows immature things again")
	_finish_cast()

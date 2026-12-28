extends "res://tests/test_base.gd"
## The power of Growth: armed with its button, a right click makes whatever grows fully grown one second later.

const Terrain := preload("res://terrain.gd")


## Plays a cast to its end (the vfx runs the second).
func _vfx() -> Array:
	return main.get_children().filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("growth_vfx.gd"))


func _finish_cast() -> void:
	for n in main.get_children():
		if n.get_script() != null and n.get_script().resource_path.ends_with("growth_vfx.gd"):
			n._process(1.2)


func run() -> void:
	check(not main.growth_btn.visible, "the Growth button is hidden until the shard is taken")
	main.player.powers["growth"] = true
	main.player.power_gained.emit("growth")
	check(main.growth_btn.visible, "the shard of growth shows it")

	var base: Vector2 = main.player.spawn_point + Vector2(0, 600)
	main.occupied.clear()

	# Arming and disarming.
	main.growth_btn.set_on(true)
	check(main.player.armed_power == "growth", "the button arms the power")
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	main._unhandled_input(esc)
	check(main.player.armed_power == "" and not main.growth_btn.on, "Esc puts it away")
	main.growth_btn.set_on(true)

	# A sprout, anywhere in view (not near the player).
	var far: Vector2 = main.player.position + Vector2(900, 0)
	var sprout: Node2D = main._add_tree(far)
	sprout.make_sprout()
	main.player.right_click(sprout.position + Vector2(0, -20))
	check(main.growth_busy, "a cast starts")
	check(sprout.stage != sprout.Stage.MATURE, "and takes a second to have an effect")
	var spare: Node2D = main._add_tree(far + Vector2(200, 0))
	spare.make_sprout()
	main.player.right_click(spare.position + Vector2(0, -20))
	check(_vfx().size() == 1, "a second cast is refused while one is under way: one at a time")
	_finish_cast()
	await process_frame
	check(sprout.stage == sprout.Stage.MATURE and not sprout.is_in_group("slow"), "a sprout is a mature tree after the second")
	check(not main.growth_busy, "and the power is ready again")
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
	check(not main.growth_busy, "a ripe plant is not a target")
	main.player.right_click(far + Vector2(5000, 5000))
	check(not main.growth_busy, "neither is empty ground")

	# Unarmed, a right click is a right click again.
	main.growth_btn.set_on(false)
	check(main.player.armed_power == "", "the power is disarmed")
	var sprout2: Node2D = main._add_tree(far + Vector2(0, 400))
	sprout2.make_sprout()
	main.player.right_click(sprout2.position + Vector2(0, -20))
	check(not main.growth_busy, "unarmed: nothing is cast")

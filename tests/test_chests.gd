extends "res://tests/test_base.gd"
## Player chests: placing, opening, moving stacks in and out, drag-and-drop, and NPCs staying away from them.

func run() -> void:
	var inv = main.inventory
	inv.add_item("log", 7)
	inv.add_item("rock", 5)
	var p: Vector2 = main.player.position + Vector2(100, 0)
	check(main.can_plant_at(p, "chest"), "a chest can be placed on free ground")
	check(main.plant_seed("chest", p), "the chest is placed")
	var chests := get_nodes_in_group("player_chests")
	check(chests.size() == 1, "one player chest exists")
	check(get_nodes_in_group("chests").is_empty() and get_nodes_in_group("buildings").is_empty(), "NPCs can't see the player's chest")
	var c: Node2D = chests[0]
	main.player.dead = false
	main.player.position = c.position + Vector2(0, 30)
	main.chest_panel.open(c)

	var log_slot := -1
	var rock_slot := -1
	for i in inv.SLOT_COUNT:
		if inv.slots[i].get("item", "") == "log": log_slot = i
		if inv.slots[i].get("item", "") == "rock": rock_slot = i
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = main.chest_panel._bag_slot(log_slot).get_center()
	main.chest_panel._gui_input(click)
	check(c.contents().get("log", 0) == 7 and inv.count_of("log") == 0, "left click moves the whole stack in")
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = main.chest_panel._chest_slot(0).get_center()
	main.chest_panel._gui_input(click)
	check(c.contents()["log"] == 6 and inv.count_of("log") == 1, "right click takes one out")

	main._on_inventory_drop(rock_slot, main.chest_panel.position + Vector2(20, 20))
	check(c.contents().get("rock", 0) == 5 and inv.count_of("rock") == 0, "dragging a stack into the window stores it")

	main.chest_panel.close()
	inv.add_item("flint", 4)
	var flint_slot := -1
	for i in inv.SLOT_COUNT:
		if inv.slots[i].get("item", "") == "flint": flint_slot = i
	main._on_inventory_drop(flint_slot, Vector2(5, 5))
	var piles := get_nodes_in_group("drops").filter(func(d): return d.item == "flint")
	check(piles.size() == 1 and piles[0].count == 4, "dropping to the floor drops the whole stack as one pile")

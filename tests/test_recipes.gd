extends "res://tests/test_base.gd"
## Every recipe id loads, only uses items that exist, and the chest/sword recipes are craftable from the right bag.

func run() -> void:
	for id in Data.RECIPES:
		var r: Resource = Data.recipe(id)
		check(r != null, "recipe %s loads" % id)
		for item in r.ingredients:
			check(Data.item(item) != null, "%s ingredient %s exists" % [id, item])
		for item in r.results:
			check(Data.item(item) != null, "%s result %s exists" % [id, item])
	var inv = main.inventory
	inv.add_item("log", 5)
	check("chest" in main.crafting.craftable(), "5 logs craft a chest")
	inv.add_item("branch", 1); inv.add_item("ore", 2); inv.add_item("flint", 1)
	check("sword" in main.crafting.craftable(), "branch + 2 ore + flint craft a sword")

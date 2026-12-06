extends RefCounted
## Lookup of the .tres definitions: Data.item("log"), Data.prop("tree").

static func item(id: String) -> Resource:
	return load("res://data/items/%s.tres" % id)


static func prop(id: String) -> Resource:
	return load("res://data/props/%s.tres" % id)


## Ids of the crafting recipes (data/recipes/<id>.tres), listed because exported games can't scan folders.
const RECIPES := ["axe", "pickaxe", "sword", "chest", "flint", "branches"]


static func recipe(id: String) -> Resource:
	return load("res://data/recipes/%s.tres" % id)

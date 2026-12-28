extends RefCounted
## Lookup of the .tres definitions: Data.item("log"), Data.prop("tree").

static var _items := {} # the definitions are read-only and looked up all the time (scans over hundreds of drops), so keep them
static var _props := {}


static func item(id: String) -> Resource:
	if not _items.has(id):
		_items[id] = load("res://data/items/%s.tres" % id)
	return _items[id]


static func prop(id: String) -> Resource:
	if not _props.has(id):
		_props[id] = load("res://data/props/%s.tres" % id)
	return _props[id]


## Ids of the crafting recipes (data/recipes/<id>.tres), listed because exported games can't scan folders.
const RECIPES := ["axe", "pickaxe", "sword", "chest", "flint", "branches"]


static func recipe(id: String) -> Resource:
	return load("res://data/recipes/%s.tres" % id)


## The species that live in villages.
const FOLK := ["villager", "goblin"]


## Whether the item is the remains (a bone) of any species.
static func is_remains(id: String) -> bool:
	return item(id).species != "none"


## Whether the item is the bone of a person (a necromancer can raise it into a grave).
static func is_humanoid_bone(id: String) -> bool:
	var sp: String = item(id).species
	return sp != "none" and prop(sp).humanoid

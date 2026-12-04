extends RefCounted
## Lookup of the .tres definitions: Data.item("log"), Data.prop("tree").

static func item(id: String) -> Resource:
	return load("res://data/items/%s.tres" % id)


static func prop(id: String) -> Resource:
	return load("res://data/props/%s.tres" % id)

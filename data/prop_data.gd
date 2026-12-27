extends Resource
## One kind of world prop (tree, stump, boulder, wild plant). Loaded from data/props/<id>.tres.

@export var display_name := ""
## Tool needed to work on it ("axe", "pickaxe"); "none" means bare hands (foraging).
@export_enum("none", "axe", "pickaxe") var tool_kind := "none"
@export var hit_points := 1
## What kind of creature it is ("none" for props that aren't creatures); lets the code tell creatures apart.
@export_enum("none", "villager", "goblin", "rabbit", "wolf", "skeleton") var species := "none"
## What it drops when finished. Entries: {"item": id, "min": int, "max": int, "chance": 0..1}.
## The item id "@veg" stands for the vegetable of the plant that was foraged.
@export var drops: Array = []
## What a standing tree sheds now and then. Entries: {"item": id, "weight": float}.
@export var shed: Array = []


## Rolls `drops`: returns {item id: count} for everything that dropped.
func roll_drops() -> Dictionary:
	var out := {}
	for e in drops:
		if randf() > float(e.get("chance", 1.0)):
			continue
		var n := randi_range(int(e.get("min", 1)), int(e.get("max", 1)))
		if n > 0:
			out[e["item"]] = out.get(e["item"], 0) + n
	return out


## Picks one of the `shed` items by weight ("" if none).
func pick_shed() -> String:
	var total := 0.0
	for e in shed:
		total += float(e["weight"])
	var r := randf() * total
	for e in shed:
		r -= float(e["weight"])
		if r <= 0.0:
			return e["item"]
	return shed[0]["item"] if not shed.is_empty() else ""

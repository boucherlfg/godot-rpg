extends Resource
## One kind of world prop (tree, stump, boulder, wild plant). Loaded from data/props/<id>.tres.

@export var display_name := ""
## Tool needed to work on it ("axe", "pickaxe"); "none" means bare hands (foraging).
@export_enum("none", "axe", "pickaxe") var tool_kind := "none"
@export var hit_points := 1
## What kind of creature it is ("none" for props that aren't creatures); lets the code tell creatures apart.
@export_enum("none", "villager", "goblin", "rabbit", "wolf", "skeleton", "golem", "treant") var species := "none"
## The bone item it leaves behind ("" if none); the item's own `species` says whose remains it is.
@export var bone_item := ""
## A person (villager, goblin): lives in a village, its bones can be raised into graves by necromancers.
@export var humanoid := false
## Attacking a village makes the village hostile to this species (see relations.gd).
@export var provokes_villages := false
## The node groups a village hostile to this species attacks on sight (the creatures and what they come from).
@export var hunt_groups: Array = []
## Has a grave it climbs out of (destroyed by villages that fought it, see villager.gd).
@export var has_grave := false

@export_group("Village life (people only)")
@export var group := "" # node group all of them are in ("villagers")
@export var sheet: Texture2D # the NPC's look
@export var build_speed := 1.0
@export var builds_farms := false # else it only builds homes
@export var start_supplies: Dictionary = {} # what the first settlers arrive with
@export var start_count := 3 # settlers in the starting village
@export var start_distance := Vector2(1000, 1300) # (min, max) distance of the starting village from the shrine
@export var move_in_scale := 1.0 # scales the time between newcomers (smaller: more of them, faster)
@export var home_group := "" # node group of its homes ("houses", "tents")
@export var home_name := "" # "House" / "Tent"
@export var home_texture: Texture2D
@export var home_cost: Dictionary = {}
@export var home_work := 8.0 # build seconds
@export var home_hp := 10
@export var max_homes := 4
@export var home_room := 4 # people per finished home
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

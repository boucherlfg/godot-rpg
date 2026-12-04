extends Node
## 10-slot inventory with a selected slot. Slots are {} (empty) or {"item": String, "count": int}.

signal changed

const SLOT_COUNT := 10
const STACK_MAX := 99
const STACKABLE := ["log", "leaf", "branch", "berry", "acorn", "rock", "flint", "ore", "gem",
		"turnip", "carrot", "wheat", "potato", "tomato", "corn", "pumpkin"]
## Icon index of each item in assets/items.png (16x16 cells).
const ICONS := {"axe": 0, "log": 1, "leaf": 2, "branch": 3, "berry": 4, "acorn": 5, "pickaxe": 6, "rock": 7,
		"turnip": 8, "carrot": 9, "wheat": 10, "potato": 11, "tomato": 12, "corn": 13, "pumpkin": 14,
		"flint": 15, "ore": 16, "gem": 17}

var slots: Array[Dictionary] = []
var selected := 0:
	set(v):
		selected = posmod(v, SLOT_COUNT)
		changed.emit()


func _init() -> void:
	slots.resize(SLOT_COUNT)
	for i in SLOT_COUNT:
		slots[i] = {}
	slots[0] = {"item": "axe", "count": 1}
	slots[1] = {"item": "pickaxe", "count": 1}


func selected_item() -> String:
	var s := slots[selected]
	return s.get("item", "")


## Returns true if everything was stored.
func add_item(item: String, count: int = 1) -> bool:
	if item in STACKABLE:
		for s in slots:
			if s.get("item", "") == item and s["count"] < STACK_MAX:
				s["count"] += count
				changed.emit()
				return true
	for i in SLOT_COUNT:
		if slots[i].is_empty():
			slots[i] = {"item": item, "count": count}
			changed.emit()
			return true
	return false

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


static func display_name(item: String) -> String:
	return item.capitalize()


func selected_item() -> String:
	var s := slots[selected]
	return s.get("item", "")


## Whether at least one of `item` would fit (room in a stack, or a free slot).
func can_add(item: String) -> bool:
	if item in STACKABLE:
		for s in slots:
			if s.get("item", "") == item and s["count"] < STACK_MAX:
				return true
	for s in slots:
		if s.is_empty():
			return true
	return false


## Stores as many as fit (stacks of STACK_MAX for stackable items) and returns how many are left over.
func add_stack(item: String, count: int = 1) -> int:
	var left := count
	if item in STACKABLE:
		for s in slots:
			if left > 0 and s.get("item", "") == item and s["count"] < STACK_MAX:
				var moved := mini(STACK_MAX - s["count"], left)
				s["count"] += moved
				left -= moved
	for i in SLOT_COUNT:
		if left <= 0:
			break
		if slots[i].is_empty():
			var moved := mini(STACK_MAX if item in STACKABLE else 1, left)
			slots[i] = {"item": item, "count": moved}
			left -= moved
	if left != count:
		changed.emit()
	return left


## Returns true if everything was stored.
func add_item(item: String, count: int = 1) -> bool:
	return add_stack(item, count) == 0


## Uses up one of the selected item (the slot empties when the last one goes).
func consume_selected() -> void:
	var s := slots[selected]
	if s.is_empty():
		return
	s["count"] -= 1
	if s["count"] <= 0:
		slots[selected] = {}
	changed.emit()


## Removes and returns the whole stack in slot i ({} if empty).
func take(i: int) -> Dictionary:
	var s := slots[i]
	slots[i] = {}
	changed.emit()
	return s


## Drag-and-drop between slots: moves into an empty slot, merges equal stackable items, else swaps.
func move(from: int, to: int) -> void:
	if from == to:
		return
	var a := slots[from]
	var b := slots[to]
	if not b.is_empty() and a["item"] == b["item"] and a["item"] in STACKABLE:
		var moved := mini(STACK_MAX - b["count"], a["count"])
		b["count"] += moved
		a["count"] -= moved
		if a["count"] <= 0:
			slots[from] = {}
	else:
		slots[from] = b
		slots[to] = a
	changed.emit()

extends Node
## 10-slot inventory with a selected slot. Slots are {} (empty) or {"item": String, "count": int}.

signal changed

const SLOT_COUNT := 10
const STACK_MAX := 99
const Data := preload("res://data/data.gd")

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
	return Data.item(item).display_name


static func is_stackable(item: String) -> bool:
	return Data.item(item).stackable


## Index of the item's icon in assets/items.png.
static func icon_index(item: String) -> int:
	return Data.item(item).icon_index


func selected_item() -> String:
	var s := slots[selected]
	return s.get("item", "")


## Total of `item` over all slots.
func count_of(item: String) -> int:
	var n := 0
	for s in slots:
		if s.get("item", "") == item:
			n += s["count"]
	return n


## Whether at least one of `item` would fit (room in a stack, or a free slot).
func can_add(item: String) -> bool:
	if is_stackable(item):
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
	if is_stackable(item):
		for s in slots:
			if left > 0 and s.get("item", "") == item and s["count"] < STACK_MAX:
				var moved := mini(STACK_MAX - s["count"], left)
				s["count"] += moved
				left -= moved
	for i in SLOT_COUNT:
		if left <= 0:
			break
		if slots[i].is_empty():
			var moved := mini(STACK_MAX if is_stackable(item) else 1, left)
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


## Removes one item from slot i and returns it as a stack of 1 ({} if empty).
func take_one(i: int) -> Dictionary:
	var s := slots[i]
	if s.is_empty():
		return {}
	var one := {"item": s["item"], "count": 1}
	s["count"] -= 1
	if s["count"] <= 0:
		slots[i] = {}
	changed.emit()
	return one


## Drag-and-drop between slots: moves into an empty slot, merges equal stackable items, else swaps.
func move(from: int, to: int) -> void:
	if from == to:
		return
	var a := slots[from]
	var b := slots[to]
	if not b.is_empty() and a["item"] == b["item"] and is_stackable(a["item"]):
		var moved := mini(STACK_MAX - b["count"], a["count"])
		b["count"] += moved
		a["count"] -= moved
		if a["count"] <= 0:
			slots[from] = {}
	else:
		slots[from] = b
		slots[to] = a
	changed.emit()

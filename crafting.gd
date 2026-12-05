extends Node
## The crafting table's state: 3 input slots and 3 output slots (same {} / {"item","count"} slots as the inventory).
## Inputs are filled by the player; craft() turns a matching recipe's ingredients into results in the outputs.

signal changed

const SLOTS := 3
const Data := preload("res://data/data.gd")
const Inv := preload("res://inventory.gd")

var inputs: Array[Dictionary] = []
var outputs: Array[Dictionary] = []


func _init() -> void:
	inputs.resize(SLOTS)
	outputs.resize(SLOTS)
	for i in SLOTS:
		inputs[i] = {}
		outputs[i] = {}


## Item id -> total count over all input slots.
func input_totals() -> Dictionary:
	var totals := {}
	for s in inputs:
		if not s.is_empty():
			totals[s["item"]] = totals.get(s["item"], 0) + s["count"]
	return totals


## The recipe the inputs currently satisfy (exactly its kinds of items, enough of each), or null.
func matching_recipe() -> Resource:
	var totals := input_totals()
	if totals.is_empty():
		return null
	for id in Data.RECIPES:
		var r: Resource = Data.recipe(id)
		if r.ingredients.size() != totals.size():
			continue
		var ok := true
		for item in r.ingredients:
			if totals.get(item, 0) < r.ingredients[item]:
				ok = false
				break
		if ok:
			return r
	return null


## Whether the recipe's results fit in the output slots as they are now.
func has_room_for(r: Resource) -> bool:
	var sim: Array = []
	for s in outputs:
		sim.append(s.duplicate())
	for item in r.results:
		if _place(sim, item, r.results[item]) > 0:
			return false
	return true


func can_craft() -> bool:
	var r := matching_recipe()
	return r != null and has_room_for(r)


## Uses up the ingredients and puts the results in the outputs. False if nothing matches or the outputs are full.
func craft() -> bool:
	var r := matching_recipe()
	if r == null or not has_room_for(r):
		return false
	for item in r.ingredients:
		var need: int = r.ingredients[item]
		for i in SLOTS:
			var s := inputs[i]
			if need > 0 and s.get("item", "") == item:
				var used := mini(need, s["count"])
				s["count"] -= used
				need -= used
				if s["count"] <= 0:
					inputs[i] = {}
	for item in r.results:
		_place(outputs, item, r.results[item])
	changed.emit()
	return true


## Stores `count` of `item` in the slot array (merging into stacks, then empty slots); returns how many didn't fit.
static func _place(slots: Array, item: String, count: int) -> int:
	var left := count
	var stackable := Inv.is_stackable(item)
	if stackable:
		for s in slots:
			if left > 0 and s.get("item", "") == item and s["count"] < Inv.STACK_MAX:
				var moved := mini(Inv.STACK_MAX - s["count"], left)
				s["count"] += moved
				left -= moved
	for i in slots.size():
		if left <= 0:
			break
		if slots[i].is_empty():
			var moved := mini(Inv.STACK_MAX if stackable else 1, left)
			slots[i] = {"item": item, "count": moved}
			left -= moved
	return left


## Drag-and-drop between two slot arrays: moves into an empty slot, merges equal stackable items, else swaps.
## Output slots never receive anything, and a swap that would put something into one is refused.
## Returns whether anything moved (the caller emits the `changed` signals).
static func transfer(src: Array, i: int, dst: Array, j: int, src_is_output := false, dst_is_output := false) -> bool:
	if is_same(src, dst) and i == j:
		return false
	var a: Dictionary = src[i]
	var b: Dictionary = dst[j]
	if a.is_empty() or dst_is_output:
		return false
	if b.is_empty():
		dst[j] = a
		src[i] = {}
	elif a["item"] == b["item"] and Inv.is_stackable(a["item"]):
		var moved := mini(Inv.STACK_MAX - b["count"], a["count"])
		if moved <= 0:
			return false
		b["count"] += moved
		a["count"] -= moved
		if a["count"] <= 0:
			src[i] = {}
	else:
		if src_is_output:
			return false
		src[i] = b
		dst[j] = a
	return true

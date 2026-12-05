extends Node
## Crafting straight from the bag: a recipe is available when the inventory holds all its ingredients,
## and crafting uses them up and puts the results back in the inventory.

const Data := preload("res://data/data.gd")
const Inv := preload("res://inventory.gd")

var inventory: Node


## Ids of the recipes the inventory has the ingredients for, in Data.RECIPES order.
func craftable() -> Array[String]:
	var ids: Array[String] = []
	for id in Data.RECIPES:
		if has_ingredients(Data.recipe(id)):
			ids.append(id)
	return ids


func has_ingredients(r: Resource) -> bool:
	for item in r.ingredients:
		if inventory.count_of(item) < r.ingredients[item]:
			return false
	return true


## Crafts recipe `id` once. False (and nothing changes) if the ingredients are missing or the results wouldn't fit.
func craft(id: String) -> bool:
	var r: Resource = Data.recipe(id)
	if not has_ingredients(r):
		return false
	var sim: Array = []
	for s in inventory.slots:
		sim.append(s.duplicate())
	_remove(sim, r.ingredients)
	for item in r.results:
		if _place(sim, item, r.results[item]) > 0:
			return false
	_remove(inventory.slots, r.ingredients)
	for item in r.results:
		inventory.add_stack(item, r.results[item])
	inventory.changed.emit()
	return true


## Takes the ingredients (item id -> count) out of the slot array.
static func _remove(slots: Array, ingredients: Dictionary) -> void:
	for item in ingredients:
		var need: int = ingredients[item]
		for i in slots.size():
			if need <= 0:
				break
			var s: Dictionary = slots[i]
			if s.get("item", "") == item:
				var used := mini(need, s["count"])
				s["count"] -= used
				need -= used
				if s["count"] <= 0:
					slots[i] = {}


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

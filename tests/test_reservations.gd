extends "res://tests/test_base.gd"
## The reservation system: no target is worked on by more NPCs than its task allows, and claims are freed.

const DropScript := preload("res://drop.gd")


func _dummy() -> Node2D:
	var n := Node2D.new()
	n.position = get_nodes_in_group("folk")[0].position # (on land, on the NPCs' own island: they can reach it)
	main.add_child(n)
	return n


func run() -> void:
	var folk := get_nodes_in_group("folk")
	check(folk.size() >= 4, "there are enough NPCs to crowd a target")
	var Task = folk[0].Task
	var limits: Dictionary = folk[0].LIMITS

	for t in limits:
		for f in folk:
			f._release()
		var target := _dummy()
		for f in folk:
			if f._open(target, t):
				f._start(t, target)
		check(f_claimers(folk[0], target) == limits[t], "task %s is capped at %d workers" % [Task.keys()[t], limits[t]])
		for f in folk:
			f._release()
		check(f_claimers(folk[0], target) == 0, "task %s: releasing frees every claim" % Task.keys()[t])
		target.queue_free()

	# The worker that holds a claim still counts as allowed (it can keep working).
	var t2 := _dummy()
	folk[0]._start(Task.PICKUP, t2)
	check(folk[0]._open(t2, Task.PICKUP), "the claimer itself is still allowed on its target")
	check(not folk[1]._open(t2, Task.PICKUP), "a second NPC is refused a one-person task")

	# Dying frees the claim.
	var victim = folk[2]
	victim._start(Task.PICKUP, t2) if victim._open(t2, Task.PICKUP) else null
	for f in folk:
		f._release()
	var drop := DropScript.new()
	drop.item = "log"
	drop.position = folk[0].position
	main.add_child(drop)
	victim._start(Task.PICKUP, drop)
	check(f_claimers(victim, drop) == 1, "the NPC holds the item")
	for i in 50:
		if victim.cleared:
			break
		victim.hit()
	check(victim.cleared and f_claimers(folk[0], drop) == 0, "a dead NPC no longer holds a claim")


func f_claimers(any_npc: Node, n: Node) -> int:
	return any_npc._claimers(n).size()

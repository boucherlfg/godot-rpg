extends "res://tests/test_base.gd"
## A few minutes of simulated time at 20x: the world must run without script errors (they would show in the output)
## and villages must keep functioning.

var t := 0.0


func run() -> void:
	Engine.time_scale = 20.0
	check(get_nodes_in_group("villagers").size() > 0 and get_nodes_in_group("goblins").size() > 0, "both factions start with people")
	for i in 1200: # ~120 s of game time per 600 frames at 20x
		await process_frame
	check(get_nodes_in_group("folk").size() > 0, "someone is still alive after the run")
	check(get_nodes_in_group("houses").size() + get_nodes_in_group("tents").size() > 0, "someone built a home")
	Engine.time_scale = 1.0

extends "res://tests/test_base.gd"
## A village with no grass near it can still build homes (farms need a field of grass and used to block everything).

const Terrain := preload("res://terrain.gd")


func run() -> void:
	var v = get_nodes_in_group("villagers")[0]
	var village: int = v.village
	# Gravel all around: no field of grass to be found near the village.
	var c := Vector2(int(v.position.x / Terrain.tile_px), int(v.position.y / Terrain.tile_px))
	for dy in range(-14, 15):
		for dx in range(-14, 15):
			var x := int(c.x) + dx
			var y := int(c.y) + dy
			if x >= 0 and y >= 0 and x < Terrain.n and y < Terrain.n and Terrain.tiles[y * Terrain.n + x] != Terrain.WATER:
				Terrain.tiles[y * Terrain.n + x] = Terrain.GRAVEL
	for h in get_nodes_in_group("houses") + get_nodes_in_group("farms"):
		if h.village == village:
			h.queue_free()
	await process_frame
	for i in 2: # two finished homes and one farm: it is the turn of the second farm
		var home: Node2D = main.add_home(v.position + Vector2(60 * i, 60), "villager", village)
		home.add_work(100.0)
	var farm: Node2D = main.add_farm(v.position + Vector2(-100, 40), village)
	farm.add_work(100.0)
	check(main.find_build_spot(v.position, 70.0, 700.0, 112.0, "grows", Vector2(58, 56)) == Vector2.INF, "there is no room for a farm near the village")
	v.stock = {"log": 50, "rock": 50, "branch": 10}
	var homes_before := get_nodes_in_group("houses").filter(func(h): return h.village == village).size()
	var started: bool = v._plan_build()
	var homes_after := get_nodes_in_group("houses").filter(func(h): return h.village == village).size()
	check(started and homes_after == homes_before + 1, "it builds a home instead of waiting for a farm it cannot place")

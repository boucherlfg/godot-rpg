extends "res://tests/test_base.gd"
## Terrain: the five kinds of ground, what may be placed on which, and that nothing walks on water.

const Terrain := preload("res://terrain.gd")


func _tile_pos(i: int) -> Vector2:
	return Vector2((i % Terrain.n) + 0.5, (i / Terrain.n) + 0.5) * Terrain.tile_px


## A world position on a tile of terrain `kind` (the first one, or the nth).
func _find(kind: int, nth := 0) -> Vector2:
	var seen := 0
	for i in Terrain.tiles.size():
		var p := _tile_pos(i)
		if Terrain.tiles[i] == kind and p.x > 300.0 and p.y > 300.0 and p.x < main.WORLD_SIZE.x - 300.0 and p.y < main.WORLD_SIZE.y - 300.0: # (not at the edge)
			if seen == nth:
				return p
			seen += 1
	return Vector2.INF


func _kind_names(nodes: Array) -> Dictionary:
	var out := {}
	for n in nodes:
		var k: String = Terrain.NAMES[Terrain.kind_at(n.position)]
		out[k] = out.get(k, 0) + 1
	return out


func run() -> void:
	# All five kinds exist, in sensible proportions.
	var counts := [0, 0, 0, 0, 0]
	for t in Terrain.tiles:
		counts[t] += 1
	var total: float = Terrain.n * Terrain.n
	for k in 5:
		check(counts[k] > 0, "there is %s" % Terrain.NAMES[k])
	check(counts[Terrain.GRASS] > counts[Terrain.DIRT] and counts[Terrain.GRASS] > counts[Terrain.GRAVEL] and counts[Terrain.GRASS] > counts[Terrain.SAND], "grass is the most common ground on land")
	check(counts[Terrain.WATER] / total > 0.3 and counts[Terrain.WATER] / total < 0.6, "a big share of the world is sea")
	check(counts[Terrain.GRAVEL] > 0 and counts[Terrain.DIRT] > counts[Terrain.GRAVEL], "gravel peaks sit inside the dirt")
	check(Terrain.wet_tiles_near(main.player.spawn_point, Terrain.START_LAND_RADIUS) == 0, "the spawn point is surrounded by dry land")
	check(not Terrain.is_water(main.player.spawn_point), "and stands on land")
	check(Terrain.kind_at(main.player.spawn_point) == Terrain.GRASS, "on grass")
	# The edge of the world is sea (an island group), like the coast of a map.
	var edge_water := 0
	for i in Terrain.n:
		for p in [Vector2(i, 0), Vector2(i, Terrain.n - 1), Vector2(0, i), Vector2(Terrain.n - 1, i)]:
			if Terrain.tiles[int(p.y) * Terrain.n + int(p.x)] == Terrain.WATER:
				edge_water += 1
	check(edge_water > Terrain.n * 3, "most of the edge of the world is sea")

	# Placement rules for what the world generated.
	var grown := get_nodes_in_group("trees") + get_nodes_in_group("plants") + get_nodes_in_group("bushes")
	check(grown.size() > 0 and _kind_names(grown).keys() == ["grass"], "everything that grows is on grass: %s" % _kind_names(grown))
	var burrows := _kind_names(get_nodes_in_group("burrows"))
	check(burrows.keys().all(func(k): return k == "grass" or k == "dirt") and not burrows.is_empty(), "burrows are on grass or dirt: %s" % burrows)
	var dens := _kind_names(get_nodes_in_group("dens"))
	check(dens.keys().all(func(k): return k == "dirt" or k == "gravel") and not dens.is_empty(), "dens are on dirt or gravel: %s" % dens)
	var rocks := _kind_names(get_nodes_in_group("boulders"))
	check(rocks.keys() == ["gravel"], "rocks are only on gravel: %s" % rocks)
	for group in ["folk", "shards", "golems", "houses", "tents", "chests", "farms"]:
		for n in get_nodes_in_group(group):
			check(not Terrain.is_water(n.position), "%s is not in the water" % group)

	# Things that appear later follow the same rules.
	var trees_before := get_nodes_in_group("trees").size()
	for i in 300:
		main._spawn_sprout()
	var new_trees := get_nodes_in_group("trees").size() - trees_before
	check(new_trees > 0, "new sprouts appear")
	var off_grass := get_nodes_in_group("trees").filter(func(t): return Terrain.kind_at(t.position) != Terrain.GRASS)
	check(off_grass.is_empty(), "new sprouts are on grass")
	var boulders_before := get_nodes_in_group("boulders").size()
	for i in 60:
		main._spawn_boulder()
	var bad_rocks := get_nodes_in_group("boulders").filter(func(b): return Terrain.kind_at(b.position) != Terrain.GRAVEL)
	check(get_nodes_in_group("boulders").size() > boulders_before and bad_rocks.is_empty(), "new boulders appear on gravel only")
	for i in 100:
		main._spawn_bush()
		main._spawn_wild_plant()
	var bad := get_nodes_in_group("bushes") + get_nodes_in_group("plants")
	check(bad.filter(func(b): return Terrain.kind_at(b.position) != Terrain.GRASS).is_empty(), "new bushes and plants are on grass")

	# The player's own planting follows the rules too.
	var grass := _find(Terrain.GRASS, 400)
	var dirt := _find(Terrain.DIRT, 10)
	var sand := _find(Terrain.SAND, 10)
	var water := _find(Terrain.WATER, 10)
	main.occupied.clear()
	check(main.can_plant_at(grass, "acorn"), "an acorn can be planted on grass")
	check(not main.can_plant_at(dirt, "acorn") and not main.can_plant_at(sand, "acorn") and not main.can_plant_at(water, "acorn"), "but not on dirt, sand or water")
	check(not main.can_plant_at(dirt, "berry"), "berries are plants: grass only")
	check(main.can_plant_at(dirt, "chest") and main.can_plant_at(sand, "chest"), "a chest can go on dirt or sand")
	check(not main.can_plant_at(water, "chest"), "but not on water")

	# Farms need grass, other buildings anything but water.
	var spot: Vector2 = main.find_build_spot(grass, 50.0, 300.0, 112.0, "grows", Vector2(58, 56))
	check(spot == Vector2.INF or Terrain.allows_area("grows", spot, Vector2(58, 56)), "a farm spot has grass under the whole field")

	# Nothing moves on water.
	var shore := Vector2.INF
	for i in Terrain.tiles.size():
		if Terrain.tiles[i] == Terrain.SAND:
			var p := _tile_pos(i)
			if Terrain.is_water(p + Vector2(Terrain.tile_px, 0)) and not Terrain.is_water(p):
				shore = p
				break
	check(shore != Vector2.INF, "there is a shore")
	var into := shore + Vector2(Terrain.tile_px * 3, 0)
	check(Terrain.step(shore, into) != into and not Terrain.is_water(Terrain.step(shore, into)), "step refuses to enter water")
	main.player.dead = false
	main.player.position = shore
	main.player._set_target(shore + Vector2(Terrain.tile_px * 5, 0))
	for i in 60:
		main.player._process(0.05)
	check(not Terrain.is_water(main.player.position), "the player stops at the shore")
	var v = get_nodes_in_group("villagers")[0]
	v.position = shore
	for i in 120:
		v._step_to(shore + Vector2(Terrain.tile_px * 5, 0), 85.0, 0.05)
	check(not Terrain.is_water(v.position), "a villager can't walk into the lake")
	check(v.avoid_left > 0.0 or v.task == v.Task.IDLE, "and gives up on a target it can't reach")
	var den: Node2D = get_nodes_in_group("dens")[0]
	main._spawn_wolf(den)
	var wolf: Node2D = den.wolves.back()
	wolf.position = shore
	for i in 120:
		wolf._step_to(shore + Vector2(Terrain.tile_px * 5, 0), 100.0, 0.05)
	check(not Terrain.is_water(wolf.position), "nor can a wolf")

	# Targets across the water are out of reach (another island).
	var regions := {}
	for i in Terrain.tiles.size():
		var r: int = Terrain.regions[i]
		if r >= 0 and not regions.has(r):
			regions[r] = _tile_pos(i)
	check(regions.size() >= 2, "the land has more than one island")
	if regions.size() >= 2:
		var other_pos: Vector2 = regions.values().filter(func(p): return Terrain.region_at(p) != Terrain.region_at(v.position))[0]
		var near := Node2D.new()
		main.add_child(near)
		near.position = v.position
		var far := Node2D.new()
		main.add_child(far)
		far.position = other_pos
		check(v._open(near, v.Task.PICKUP) and not v._open(far, v.Task.PICKUP), "a villager only works on targets on its own island")

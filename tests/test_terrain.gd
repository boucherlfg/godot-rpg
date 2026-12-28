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
	# The world is 400 x 400 tiles, with twice the props that the 200 x 200 one had.
	check(Terrain.n == 400 and main.WORLD_TILES == 400 and main.WORLD_SIZE == Vector2(25600, 25600), "the world is 400 x 400 tiles")
	check(get_nodes_in_group("trees").size() <= main.MAX_TREES and get_nodes_in_group("trees").size() > 4000, "about 4500 trees")
	check(get_nodes_in_group("boulders").size() > 700 and get_nodes_in_group("boulders").size() <= main.MAX_BOULDERS, "about 900 boulders")
	check(get_nodes_in_group("bushes").size() > 1000 and get_nodes_in_group("plants").size() > 500, "about 1200 bushes and 600 wild plants")
	check(get_nodes_in_group("dens").size() > 50 and get_nodes_in_group("dens").size() <= 80, "about 80 dens")
	check(get_nodes_in_group("burrows").size() > 150 and get_nodes_in_group("burrows").size() <= 200, "about 200 burrows")

	# The ground is drawn in blocks, so that only the visible ones cost anything (thousands of draw commands in one item
	# made the browser version slow).
	var view: Node2D = null
	for c in main.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("terrain_view.gd"):
			view = c
	check(view != null and view.chunks == (Terrain.n / view.CHUNK_TILES) * (Terrain.n / view.CHUNK_TILES), "the ground is cut into blocks of %d tiles" % [16])
	if view != null:
		check(view.get_child_count() == view.chunks and view.get_children().all(func(ch): return ch.size == view.CHUNK_TILES), "one node per block")

	# The blocks on screen are baked into one texture each (a handful of draw commands), the far ones are not.
	if view != null:
		view._process(0.0)
		var near: int = view.baked.size()
		check(near > 0 and near < 60, "the blocks near the screen are baked (%d)" % near)
		var far_chunk: Node2D = view.grid[Vector2i(0, 0)]
		var near_chunk: Node2D = view.baked[0]
		check(near_chunk.baked != null and near_chunk.baked.get_width() == 256, "a baked block is one 256 px texture")
		var pixel: Color = near_chunk.baked.get_image().get_pixel(8, 8)
		var expected: Color = view.tile_images[Terrain.tiles[near_chunk.ty * Terrain.n + near_chunk.tx]].get_pixel(8, 8)
		check(pixel.is_equal_approx(expected), "and shows the tile art")
		if far_chunk.baked == null:
			check(far_chunk.baked == null, "far blocks keep no texture")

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
	check(Terrain.wet_tiles_near(main.player.spawn_point, Terrain.START_LAND_RADIUS) == 0, "there is no water within 1500 px of the spawn point")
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
	var grown_on := _kind_names(grown)
	check(grown_on.keys().all(func(k): return k == "grass" or k == "dirt") and grown_on.has("dirt") and grown_on.has("grass"), "everything that grows is on grass or dirt: %s" % grown_on)
	var burrows := _kind_names(get_nodes_in_group("burrows"))
	check(burrows.keys().all(func(k): return k == "grass" or k == "dirt") and not burrows.is_empty(), "burrows are on grass or dirt: %s" % burrows)
	var dens := _kind_names(get_nodes_in_group("dens"))
	check(dens.keys().all(func(k): return k == "dirt" or k == "gravel") and not dens.is_empty(), "dens are on dirt or gravel: %s" % dens)
	var rocks := _kind_names(get_nodes_in_group("boulders"))
	check(rocks.keys().all(func(k): return k == "gravel" or k == "dirt") and rocks.has("gravel") and rocks.has("dirt"), "rocks are on gravel or dirt: %s" % rocks)
	for group in ["folk", "shards", "golems", "houses", "tents", "chests", "farms"]:
		for n in get_nodes_in_group(group):
			check(not Terrain.is_water(n.position), "%s is not in the water" % group)

	# Things that appear later follow the same rules.
	var trees_before := get_nodes_in_group("trees").size()
	for i in 300:
		main._spawn_sprout()
	var new_trees := get_nodes_in_group("trees").size() - trees_before
	check(new_trees > 0, "new sprouts appear")
	var off_soil := get_nodes_in_group("trees").filter(func(t): return Terrain.kind_at(t.position) != Terrain.GRASS and Terrain.kind_at(t.position) != Terrain.DIRT)
	check(off_soil.is_empty(), "new sprouts are on grass or dirt")
	var boulders_before := get_nodes_in_group("boulders").size()
	for i in 60:
		main._spawn_boulder()
	var bad_rocks := get_nodes_in_group("boulders").filter(func(b): return Terrain.kind_at(b.position) != Terrain.GRAVEL and Terrain.kind_at(b.position) != Terrain.DIRT)
	check(get_nodes_in_group("boulders").size() > boulders_before and bad_rocks.is_empty(), "new boulders appear on gravel or dirt only")
	for i in 100:
		main._spawn_bush()
		main._spawn_wild_plant()
	var bad := get_nodes_in_group("bushes") + get_nodes_in_group("plants")
	check(bad.filter(func(b): return Terrain.kind_at(b.position) != Terrain.GRASS and Terrain.kind_at(b.position) != Terrain.DIRT).is_empty(), "new bushes and plants are on grass or dirt")

	# The player's own planting follows the rules too.
	var grass := _find(Terrain.GRASS, 400)
	var dirt := _find(Terrain.DIRT, 10)
	var sand := _find(Terrain.SAND, 10)
	var gravel := _find(Terrain.GRAVEL, 10)
	var water := _find(Terrain.WATER, 10)
	main.occupied.clear()
	check(main.can_plant_at(grass, "acorn") and main.can_plant_at(dirt, "acorn"), "an acorn can be planted on grass or dirt")
	check(not main.can_plant_at(gravel, "acorn") and not main.can_plant_at(sand, "acorn") and not main.can_plant_at(water, "acorn"), "but not on gravel, sand or water")
	check(main.can_plant_at(dirt, "berry") and not main.can_plant_at(gravel, "berry"), "berries are plants too: grass or dirt only")
	check(main.can_plant_at(gravel, "chest") and main.can_plant_at(sand, "chest"), "a chest can go on gravel or sand")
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
	var into := shore + Vector2(Terrain.tile_px, 0)
	check(Terrain.step(shore, into) != into and not Terrain.is_water(Terrain.step(shore, into)), "step refuses to enter water")

	# A* finds the way around the water: two spots of one island with water between them.
	var a_pos := Vector2.INF
	var b_pos := Vector2.INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var home_region: int = Terrain.region_at(main.player.spawn_point)
	for attempt in 4000:
		var p: Vector2 = Terrain.random_point("other", rng)
		var q: Vector2 = Terrain.random_point("other", rng)
		var d := p.distance_to(q)
		if d > 400.0 and d < 1800.0 and Terrain.region_at(p) == home_region and Terrain.region_at(q) == home_region and not Terrain.line_clear(p, q):
			a_pos = p
			b_pos = q
			break
	check(a_pos != Vector2.INF, "found two spots on one island with water in between")
	if a_pos != Vector2.INF:
		var path := Terrain.find_path(a_pos, b_pos)
		check(not path.is_empty() and path[path.size() - 1] == b_pos, "A* finds a path around the water")
		var wet := 0
		var prev := a_pos
		var length := 0.0
		for pt in path:
			length += prev.distance_to(pt)
			if Terrain.is_water(pt):
				wet += 1
			prev = pt
		check(wet == 0, "no waypoint of it is in the water")
		check(length >= a_pos.distance_to(b_pos), "and it is no shorter than the straight line")
		# The player walks it.
		main.player.dead = false
		main.player.position = a_pos
		main.player._set_target(b_pos)
		var wet_steps := 0
		for i in 1200:
			main.player._process(0.05)
			if Terrain.is_water(main.player.position):
				wet_steps += 1
			if main.player.position.distance_to(b_pos) < 6.0:
				break
		check(wet_steps == 0 and main.player.position.distance_to(b_pos) < 6.0, "the player walks round the water to the other side")
		# So does a villager.
		var v = get_nodes_in_group("villagers")[0]
		v.position = a_pos
		var v_wet := 0
		var arrived := false
		for i in 2400:
			if v._step_to(b_pos, 85.0, 0.05):
				arrived = true
				break
			if Terrain.is_water(v.position):
				v_wet += 1
		check(arrived and v_wet == 0, "a villager walks round the water too")
		# And a wolf.
		var den: Node2D = get_nodes_in_group("dens")[0]
		main._spawn_wolf(den)
		var wolf: Node2D = den.wolves.back()
		wolf.position = a_pos
		var w_wet := 0
		var w_arrived := false
		for i in 2400:
			if wolf._step_to(b_pos, 100.0, 0.05):
				w_arrived = true
				break
			if Terrain.is_water(wolf.position):
				w_wet += 1
		check(w_arrived and w_wet == 0, "and a wolf")

	# Another island: no path, nobody walks into the sea trying.
	var island_b := Vector2.INF
	for attempt in 4000:
		var p: Vector2 = Terrain.random_point("other", rng)
		if Terrain.region_at(p) != home_region and Terrain.region_at(p) >= 0:
			island_b = p
			break
	var v2 = get_nodes_in_group("villagers")[0]
	if island_b != Vector2.INF and shore != Vector2.INF and Terrain.region_at(shore) == Terrain.region_at(main.player.spawn_point):
		check(Terrain.find_path(shore, island_b).is_empty(), "there is no path to another island")
		v2.position = shore
		var sea_wet := 0
		for i in 400:
			v2._step_to(island_b, 85.0, 0.05)
			if Terrain.is_water(v2.position):
				sea_wet += 1
		check(sea_wet == 0, "a villager does not walk into the sea trying to reach it")

	# Targets across the water are out of reach (another island).
	var regions := {}
	for i in Terrain.tiles.size():
		var r: int = Terrain.regions[i]
		if r >= 0 and not regions.has(r):
			regions[r] = _tile_pos(i)
	check(regions.size() >= 2, "the land has more than one island")
	if regions.size() >= 2:
		var other_pos: Vector2 = regions.values().filter(func(p): return Terrain.region_at(p) != Terrain.region_at(v2.position))[0]
		var near := Node2D.new()
		main.add_child(near)
		near.position = v2.position
		var far := Node2D.new()
		main.add_child(far)
		far.position = other_pos
		check(v2._open(near, v2.Task.PICKUP) and not v2._open(far, v2.Task.PICKUP), "a villager only works on targets on its own island")

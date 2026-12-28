extends RefCounted
## The ground: a grid of tiles (grass, dirt, gravel, sand, water) generated from noise. Static, one per world.
## Where things may be placed depends on the terrain (RULES); nothing can walk on water (step), and paths around the
## water are found with A* (find_path). The land is split into regions (islands) so that targets across the sea can be told
## apart from reachable ones.

enum { GRASS, DIRT, GRAVEL, SAND, WATER }

const NAMES := ["grass", "dirt", "gravel", "sand", "water"]
const TEXTURES := [
	preload("res://assets/grass.png"), preload("res://assets/dirt.png"), preload("res://assets/gravel.png"),
	preload("res://assets/sand.png"), preload("res://assets/water.png"),
]
## Which terrain each kind of thing may be placed on.
const RULES := {
	"grows": [GRASS, DIRT], # trees, bushes, wild plants, crops
	"burrow": [GRASS, DIRT],
	"den": [DIRT, GRAVEL],
	"rock": [GRAVEL, DIRT], # boulders
	"other": [GRASS, DIRT, GRAVEL, SAND], # everything else: anything but water
}
const NOISE_FREQUENCY := 0.02 # per tile: the bigger, the smaller the shapes of the land
const OCTAVES := 5 # layers of noise, each with twice the frequency and half the weight of the one before
const GAIN := 0.6
const WATER_SHARE := 0.45 # the lowest part of the island's height is sea (the world is an archipelago)
const BEACH_RING := 2 # tiles of sand around the water...
const BEACH_SHARE := 0.05 # ...and the lowest part of the land (gentle slopes by the sea) is sand too
const DIRT_SHARE := 0.30 # the highest part of the land is dirt (the dark inland), its highest tenth gravel
const GRAVEL_SHARE := 0.10
const NOISE_WEIGHT := 1.0 # the height is mostly noise...
const ISLAND_WEIGHT := 0.55 # ...pulled down towards the world's edges so that the land is surrounded by sea
const START_LAND_RADIUS := 1500.0 # around the spawn point there is no water: the world seed is chosen for that
const SEED_TRIES := 80 # (the default seed already works for the usual spawn point, so normally the first one is used)
const GRASS_AT_START := 0.6 # share of the tiles within 600 px of the spawn point that are grass
const GRAVEL_NEAR_VILLAGE := 25 # tiles of gravel within 700 px: a village that builds with rocks settles near some
const CLEAR_STEP := 24.0 # how finely a straight line is checked for water

static var chosen_seed := 0 # the noise seed that was used
static var n := 0 # tiles per side
static var tile_px := 64.0
static var tiles := PackedByteArray()
static var regions := PackedInt32Array() # land tile -> island id (-1 for water)
static var by_rule := {} # rule -> PackedInt32Array of the tiles it allows (to pick random spots quickly)
static var astar: AStarGrid2D


## Builds the terrain. The noise seed is not fixed: it is the first one (from `seed_value` up) that leaves the spawn point
## surrounded by dry land, so the start looks natural instead of having land forced onto it.
static func generate(tiles_per_side: int, px: float, spawn: Vector2, seed_value := 4389) -> void:
	n = tiles_per_side
	tile_px = px
	var best_seed := seed_value
	var best_score := 1 << 30
	for k in SEED_TRIES:
		_build(seed_value + k)
		var score := wet_tiles_near(spawn, START_LAND_RADIUS) + start_penalty(spawn) + (0 if kind_at(spawn) == GRASS else 100)
		if score < best_score:
			best_score = score
			best_seed = seed_value + k
		if score == 0:
			break
	if best_score != 0:
		_build(best_seed)
	chosen_seed = best_seed
	_label_regions()
	_index_rules()
	_build_astar()


## How many tiles near the spawn point are not grass (above GRASS_AT_START of the tiles within 600 px are wanted to be).
static func start_penalty(spawn: Vector2) -> int:
	var near := count_near(GRASS, spawn, 600.0)
	var all := near + count_near(DIRT, spawn, 600.0) + count_near(GRAVEL, spawn, 600.0) + count_near(SAND, spawn, 600.0) + count_near(WATER, spawn, 600.0)
	return 0 if near >= GRASS_AT_START * all else int(GRASS_AT_START * all) - near


## How many water tiles lie within `radius` of p.
static func wet_tiles_near(p: Vector2, radius: float) -> int:
	return count_near(WATER, p, radius)


## How many tiles of terrain `t` lie within `radius` of p.
static func count_near(t: int, p: Vector2, radius: float) -> int:
	var c := p / tile_px
	var r := radius / tile_px
	var total := 0
	for y in range(maxi(0, int(c.y - r)), mini(n, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(n, int(c.x + r) + 1)):
			if tiles[y * n + x] == t and Vector2(x + 0.5, y + 0.5).distance_to(c) < r:
				total += 1
	return total


static func _build(seed_value: int) -> void:
	tiles = PackedByteArray()
	tiles.resize(n * n)
	var raw := _perlin(seed_value, NOISE_FREQUENCY).get_image(n, n, false, false, true).get_data() # 0..255 per tile
	# Height: noise, minus a pull towards the sea at the edges of the world (so the land is an island group).
	var height := PackedFloat32Array()
	height.resize(n * n)
	for y in n:
		var ny := (y + 0.5) / n * 2.0 - 1.0
		for x in n:
			var nx := (x + 0.5) / n * 2.0 - 1.0
			var d2 := (nx * nx + ny * ny) / 1.3225 # (distance / 1.15) squared
			height[y * n + x] = NOISE_WEIGHT * raw[y * n + x] / 255.0 + ISLAND_WEIGHT * (1.0 - minf(d2, 1.0))
	# Sea level, then the land split into bands by height: sand (the low slopes), grass, dirt, gravel (the highest ground).
	var sea := _quantile(height, WATER_SHARE)
	var land := PackedFloat32Array()
	for v in height:
		if v >= sea:
			land.append(v)
	var beach_below := _quantile(land, BEACH_SHARE)
	var dirt_above := _quantile(land, 1.0 - DIRT_SHARE)
	var gravel_above := _quantile(land, 1.0 - GRAVEL_SHARE)
	for i in n * n:
		var h := height[i]
		var t := GRASS
		if h < sea:
			t = WATER
		elif h < beach_below:
			t = SAND
		elif h > gravel_above:
			t = GRAVEL
		elif h > dirt_above:
			t = DIRT
		tiles[i] = t
	# A beach around the water: every tile within BEACH_RING of a shore tile (water next to land).
	var shore: Array[int] = []
	for y in range(1, n - 1):
		for x in range(1, n - 1):
			var i := y * n + x
			if tiles[i] == WATER and (tiles[i - 1] != WATER or tiles[i + 1] != WATER or tiles[i - n] != WATER or tiles[i + n] != WATER):
				shore.append(i)
	for i in shore:
		var sx := i % n
		var sy := i / n
		for dy in range(-BEACH_RING, BEACH_RING + 1):
			for dx in range(-BEACH_RING, BEACH_RING + 1):
				var nx := sx + dx
				var ny := sy + dy
				if nx >= 0 and ny >= 0 and nx < n and ny < n and tiles[ny * n + nx] != WATER:
					tiles[ny * n + nx] = SAND


## Multi-octave Perlin noise (fractal Brownian motion): big shapes with finer detail on top.
static func _perlin(seed_value: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = OCTAVES
	noise.fractal_lacunarity = 2.0
	noise.fractal_gain = GAIN
	return noise


## The value below which `share` (0..1) of the values lie.
static func _quantile(values: PackedFloat32Array, share: float) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[clampi(int(share * sorted.size()), 0, sorted.size() - 1)]


## Flood fill: every connected stretch of land gets an id.
static func _label_regions() -> void:
	regions = PackedInt32Array()
	regions.resize(n * n)
	regions.fill(-1)
	var next_id := 0
	for start in n * n:
		if tiles[start] == WATER or regions[start] != -1:
			continue
		var stack: Array[int] = [start]
		regions[start] = next_id
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var x := i % n
			var neighbours: Array[int] = []
			if x > 0:
				neighbours.append(i - 1)
			if x < n - 1:
				neighbours.append(i + 1)
			if i >= n:
				neighbours.append(i - n)
			if i < n * n - n:
				neighbours.append(i + n)
			for j in neighbours:
				if tiles[j] != WATER and regions[j] == -1:
					regions[j] = next_id
					stack.append(j)
		next_id += 1


static func _index_rules() -> void:
	by_rule = {}
	for rule in RULES:
		var list := PackedInt32Array()
		for i in n * n:
			if RULES[rule].has(tiles[i]):
				list.append(i)
		by_rule[rule] = list


## The grid A* walks on: every water tile is solid; corners can't be cut.
static func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, n, n)
	astar.cell_size = Vector2(tile_px, tile_px)
	astar.offset = Vector2(tile_px, tile_px) / 2.0 # the points of a path are the centres of the tiles
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for i in n * n:
		if tiles[i] == WATER:
			astar.set_point_solid(Vector2i(i % n, i / n), true)


static func _index(p: Vector2) -> int:
	var x := clampi(int(p.x / tile_px), 0, n - 1)
	var y := clampi(int(p.y / tile_px), 0, n - 1)
	return y * n + x


static func kind_at(p: Vector2) -> int:
	return tiles[_index(p)] if n > 0 else GRASS


static func is_water(p: Vector2) -> bool:
	return n > 0 and tiles[_index(p)] == WATER


static func region_at(p: Vector2) -> int:
	return regions[_index(p)] if n > 0 else 0


## Whether the terrain at p is allowed for this kind of thing (see RULES).
static func allows(rule: String, p: Vector2) -> bool:
	return n == 0 or RULES[rule].has(kind_at(p))


## A random spot on terrain that the rule allows (anywhere inside a random allowed tile), or Vector2.INF if there is none.
static func random_point(rule: String, rng: RandomNumberGenerator = null) -> Vector2:
	var list: PackedInt32Array = by_rule.get(rule, PackedInt32Array())
	if list.is_empty():
		return Vector2.INF
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var i := list[r.randi() % list.size()]
	return Vector2(i % n + r.randf(), i / n + r.randf()) * tile_px


## Whether the terrain is allowed at the centre and the four corners of a rectangle around p (for farms, houses...).
static func allows_area(rule: String, p: Vector2, half: Vector2) -> bool:
	for off in [Vector2.ZERO, Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(-half.x, half.y), Vector2(half.x, half.y)]:
		if not allows(rule, p + off):
			return false
	return true


## Where something at `from` ends up when it tries to move to `to`: it can't enter water, but slides along the shore.
static func step(from: Vector2, to: Vector2) -> Vector2:
	if not is_water(to) or is_water(from): # (something already in the water may move out of it)
		return to
	var slide_x := Vector2(to.x, from.y)
	if not is_water(slide_x):
		return slide_x
	var slide_y := Vector2(from.x, to.y)
	if not is_water(slide_y):
		return slide_y
	return from


## Whether the straight line from a to b stays out of the water.
static func line_clear(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var steps := int(d / CLEAR_STEP)
	for i in range(1, steps + 1):
		if is_water(a.lerp(b, float(i) * CLEAR_STEP / d)):
			return false
	return not is_water(b)


## The way around the water from `from` to `to` (A*): the points to walk through, ending at `to`. Empty when there is no
## way (the goal is water or on another island).
static func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Vector2i(clampi(int(from.x / tile_px), 0, n - 1), clampi(int(from.y / tile_px), 0, n - 1))
	var b := Vector2i(clampi(int(to.x / tile_px), 0, n - 1), clampi(int(to.y / tile_px), 0, n - 1))
	if astar.is_point_solid(a) or astar.is_point_solid(b):
		return PackedVector2Array()
	var path := astar.get_point_path(a, b)
	if path.is_empty():
		return path
	path.remove_at(0) # (it starts at the centre of the tile it is already on)
	if path.is_empty():
		path.append(to)
	else:
		path[path.size() - 1] = to
	return path

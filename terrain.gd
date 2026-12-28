extends RefCounted
## The ground: a grid of tiles (grass, dirt, gravel, sand, water) generated from noise. Static, one per world.
## Where things may be placed depends on the terrain (RULES); nothing can walk on water (step), and the land is split into
## regions (islands) so that targets across a lake can be told apart from reachable ones.

enum { GRASS, DIRT, GRAVEL, SAND, WATER }

const NAMES := ["grass", "dirt", "gravel", "sand", "water"]
const TEXTURES := [
	preload("res://assets/grass.png"), preload("res://assets/dirt.png"), preload("res://assets/gravel.png"),
	preload("res://assets/sand.png"), preload("res://assets/water.png"),
]
## Which terrain each kind of thing may be placed on.
const RULES := {
	"grows": [GRASS], # trees, bushes, wild plants, crops
	"burrow": [GRASS, DIRT],
	"den": [DIRT, GRAVEL],
	"rock": [GRAVEL], # boulders
	"other": [GRASS, DIRT, GRAVEL, SAND], # everything else: anything but water
}
const OCTAVES := 6 # layers of noise, each with twice the frequency and half the weight of the one before
const GAIN := 0.6
const WATER_SHARE := 0.45 # the lowest part of the island's height is sea (the world is an archipelago)
const BEACH_RING := 2 # tiles of sand around the water...
const BEACH_SHARE := 0.05 # ...and the lowest part of the land (gentle slopes by the sea) is sand too
const DIRT_SHARE := 0.30 # the highest part of the land is dirt (the dark inland), its highest tenth gravel
const GRAVEL_SHARE := 0.10
const NOISE_WEIGHT := 1.0 # the height is mostly noise...
const ISLAND_WEIGHT := 0.55 # ...pulled down towards the world's edges so that the land is surrounded by sea
const START_LAND_RADIUS := 1500.0 # around the spawn point there is no water and no beach: the world seed is chosen for that
const SEED_TRIES := 60 # (the default seed already works for the usual spawn point, so normally the first one is used)
const GRASS_AT_START := 0.6 # share of the tiles within 600 px of the spawn point that are grass
const GRAVEL_NEAR_VILLAGE := 25 # tiles of gravel within 700 px: a village that builds with rocks settles near some

static var chosen_seed := 0 # the noise seed that was used
static var n := 0 # tiles per side
static var tile_px := 64.0
static var tiles := PackedByteArray()
static var regions := PackedInt32Array() # land tile -> island id (-1 for water)


## Builds the terrain. The noise seed is not fixed: it is the first one (from `seed_value` up) that leaves the spawn point
## surrounded by dry land, so the start looks natural instead of having land forced onto it.
static func generate(tiles_per_side: int, px: float, spawn: Vector2, seed_value := 4282) -> void:
	n = tiles_per_side
	tile_px = px
	var best_seed := seed_value
	var best_score := 1 << 30
	for k in SEED_TRIES:
		_build(seed_value + k)
		var score := wet_tiles_near(spawn, START_LAND_RADIUS) + start_penalty(spawn)
		if score < best_score:
			best_score = score
			best_seed = seed_value + k
		if score == 0:
			break
	if best_score != 0:
		_build(best_seed)
	chosen_seed = best_seed
	_label_regions()


## How many tiles near the spawn point are not grass (above GRASS_AT_START of the tiles within 600 px are wanted to be).
static func start_penalty(spawn: Vector2) -> int:
	var near := count_near(GRASS, spawn, 600.0)
	var all := count_near(GRASS, spawn, 600.0) + count_near(DIRT, spawn, 600.0) + count_near(GRAVEL, spawn, 600.0) + count_near(SAND, spawn, 600.0) + count_near(WATER, spawn, 600.0)
	return 0 if near >= GRASS_AT_START * all else int(GRASS_AT_START * all) - near


## How many water and beach tiles lie within `radius` of p.
static func wet_tiles_near(p: Vector2, radius: float) -> int:
	return count_near(WATER, p, radius) + count_near(SAND, p, radius)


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
	var noise := _perlin(seed_value, 0.016)
	var raw := _sample(noise)
	var lo := 1e9
	var hi := -1e9
	for v in raw:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	# Height: noise, minus a pull towards the sea at the edges of the world (so the land is an island group).
	var height := PackedFloat32Array()
	height.resize(n * n)
	for y in n:
		for x in n:
			var nx := (x + 0.5) / n * 2.0 - 1.0
			var ny := (y + 0.5) / n * 2.0 - 1.0
			var d := clampf(sqrt(nx * nx + ny * ny) / 1.15, 0.0, 1.0)
			height[y * n + x] = NOISE_WEIGHT * (raw[y * n + x] - lo) / (hi - lo) + ISLAND_WEIGHT * (1.0 - d * d)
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
	# A beach around the water.
	var water := tiles.duplicate()
	for y in n:
		for x in n:
			if water[y * n + x] == WATER:
				continue
			var near := false
			for dy in range(-BEACH_RING, BEACH_RING + 1):
				for dx in range(-BEACH_RING, BEACH_RING + 1):
					var nx := x + dx
					var ny := y + dy
					if nx >= 0 and ny >= 0 and nx < n and ny < n and water[ny * n + nx] == WATER:
						near = true
			if near:
				tiles[y * n + x] = SAND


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


static func _sample(noise: FastNoiseLite) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n * n)
	for y in n:
		for x in n:
			out[y * n + x] = noise.get_noise_2d(x, y)
	return out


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
		var stack := [start]
		regions[start] = next_id
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var x := i % n
			var y := i / n
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= n or ny >= n:
					continue
				var j := ny * n + nx
				if tiles[j] != WATER and regions[j] == -1:
					regions[j] = next_id
					stack.append(j)
		next_id += 1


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

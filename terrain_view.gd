extends Node2D
## The ground (see terrain.gd), under everything else: cut into square blocks (terrain_chunk.gd). The blocks on screen
## (and the ring around them) are baked into one texture each; the ones far away give their texture back.

const Terrain := preload("res://terrain.gd")
const Chunk := preload("res://terrain_chunk.gd")
const CHUNK_TILES := 16
const BAKE_RING := 1 # blocks around the screen that are baked too (so that they are ready when scrolling)
const KEEP_RING := 3 # blocks farther than this from the screen lose their texture
const BAKES_PER_FRAME := 3

var chunks := 0
var grid := {} # Vector2i (block column, row) -> chunk
var baked: Array[Node2D] = []
var tile_images: Array = [] # the 16 px art of each terrain kind, as images
var side := 0 # blocks per side


func _init() -> void:
	z_index = -20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	for tex in Terrain.TEXTURES:
		var img: Image = tex.get_image()
		if img == null or img.is_empty():
			tile_images.clear() # (the art can't be read back: the blocks are simply drawn from their runs)
			set_process(false)
			break
		img.convert(Image.FORMAT_RGBA8)
		tile_images.append(img)
	side = ceili(float(Terrain.n) / CHUNK_TILES)
	for ty in range(0, Terrain.n, CHUNK_TILES):
		for tx in range(0, Terrain.n, CHUNK_TILES):
			var chunk := Chunk.new()
			chunk.tx = tx
			chunk.ty = ty
			chunk.size = CHUNK_TILES
			chunk.position = Vector2(tx, ty) * Terrain.tile_px
			add_child(chunk)
			grid[Vector2i(tx / CHUNK_TILES, ty / CHUNK_TILES)] = chunk
			chunks += 1


## The blocks that the screen covers, grown by `ring` blocks: first and last column and row.
func _visible_blocks(ring: int) -> Rect2i:
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var screen := inv * Rect2(Vector2.ZERO, get_viewport_rect().size)
	var block := CHUNK_TILES * Terrain.tile_px
	var x0 := clampi(int(floorf(screen.position.x / block)) - ring, 0, side - 1)
	var y0 := clampi(int(floorf(screen.position.y / block)) - ring, 0, side - 1)
	var x1 := clampi(int(floorf(screen.end.x / block)) + ring, 0, side - 1)
	var y1 := clampi(int(floorf(screen.end.y / block)) + ring, 0, side - 1)
	return Rect2i(x0, y0, x1 - x0, y1 - y0) # (end inclusive: size is last - first)


func _process(_delta: float) -> void:
	var want := _visible_blocks(BAKE_RING)
	var done := 0
	for by in range(want.position.y, want.position.y + want.size.y + 1):
		for bx in range(want.position.x, want.position.x + want.size.x + 1):
			var chunk: Node2D = grid[Vector2i(bx, by)]
			if chunk.baked == null and done < BAKES_PER_FRAME:
				chunk.bake(tile_images)
				baked.append(chunk)
				done += 1
	if done > 0 or baked.size() > 40:
		var keep := _visible_blocks(KEEP_RING)
		for chunk in baked.duplicate():
			var b := Vector2i(chunk.tx / CHUNK_TILES, chunk.ty / CHUNK_TILES)
			if not Rect2i(keep.position, keep.size + Vector2i.ONE).has_point(b):
				chunk.unbake()
				baked.erase(chunk)

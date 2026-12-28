extends Node2D
## The ground (see terrain.gd), under everything else: cut into square blocks (terrain_chunk.gd) so that only the ones on
## screen are drawn.

const Terrain := preload("res://terrain.gd")
const Chunk := preload("res://terrain_chunk.gd")
const CHUNK_TILES := 16

var chunks := 0


func _init() -> void:
	z_index = -20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	for ty in range(0, Terrain.n, CHUNK_TILES):
		for tx in range(0, Terrain.n, CHUNK_TILES):
			var chunk := Chunk.new()
			chunk.tx = tx
			chunk.ty = ty
			chunk.size = CHUNK_TILES
			chunk.position = Vector2(tx, ty) * Terrain.tile_px
			add_child(chunk)
			chunks += 1

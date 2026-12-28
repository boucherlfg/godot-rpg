extends Node2D
## Draws the ground (see terrain.gd) under everything else: runs of equal tiles are drawn as one tiled rectangle.

const Terrain := preload("res://terrain.gd")


func _init() -> void:
	z_index = -20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var px := Terrain.tile_px
	var scale := px / 16.0 # the 16 px art is drawn at 4x
	draw_set_transform(Vector2.ZERO, 0, Vector2(scale, scale))
	for y in Terrain.n:
		var x := 0
		while x < Terrain.n:
			var t: int = Terrain.tiles[y * Terrain.n + x]
			var x2 := x + 1
			while x2 < Terrain.n and Terrain.tiles[y * Terrain.n + x2] == t:
				x2 += 1
			draw_texture_rect(Terrain.TEXTURES[t], Rect2(x * 16.0, y * 16.0, (x2 - x) * 16.0, 16.0), true)
			x = x2

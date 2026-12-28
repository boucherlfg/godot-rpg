extends Node2D
## One square block of the ground (CHUNK tiles on a side), drawn as runs of equal tiles. The ground is cut into blocks
## so that only the ones on screen are drawn each frame: one item with every run of the whole world (thousands of
## draw commands) made the browser version crawl.

const Terrain := preload("res://terrain.gd")

var tx := 0 # first tile (column) of the block
var ty := 0 # first tile (row)
var size := 16 # tiles per side


func _draw() -> void:
	var scale := Terrain.tile_px / 16.0 # the 16 px art is drawn at 4x
	draw_set_transform(Vector2.ZERO, 0, Vector2(scale, scale))
	for y in range(ty, mini(ty + size, Terrain.n)):
		var x := tx
		var x_end := mini(tx + size, Terrain.n)
		while x < x_end:
			var t: int = Terrain.tiles[y * Terrain.n + x]
			var x2 := x + 1
			while x2 < x_end and Terrain.tiles[y * Terrain.n + x2] == t:
				x2 += 1
			draw_texture_rect(Terrain.TEXTURES[t], Rect2((x - tx) * 16.0, (y - ty) * 16.0, (x2 - x) * 16.0, 16.0), true)
			x = x2

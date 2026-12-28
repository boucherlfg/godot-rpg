extends Node2D
## One square block of the ground (CHUNK tiles on a side). While it is on screen (see terrain_view.gd) it is baked into
## one texture and drawn with a single command; otherwise it is drawn as runs of equal tiles. The ground is cut into blocks
## and baked so that the browser version has a handful of draw commands per frame instead of thousands.

const Terrain := preload("res://terrain.gd")

var tx := 0 # first tile (column) of the block
var ty := 0 # first tile (row)
var size := 16 # tiles per side
var baked: ImageTexture = null


## Renders the block into a texture (the 16 px art of every tile, side by side) and draws that from now on.
func bake(tile_images: Array) -> void:
	var img := Image.create(size * 16, size * 16, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var gx := tx + x
			var gy := ty + y
			var t: int = Terrain.tiles[mini(gy, Terrain.n - 1) * Terrain.n + mini(gx, Terrain.n - 1)]
			img.blit_rect(tile_images[t], Rect2i(0, 0, 16, 16), Vector2i(x * 16, y * 16))
	baked = ImageTexture.create_from_image(img)
	queue_redraw()


## Throws the texture away (the block is far from the screen): it is drawn from its runs again if it comes back.
func unbake() -> void:
	baked = null
	queue_redraw()


func _draw() -> void:
	var scale := Terrain.tile_px / 16.0 # the 16 px art is drawn at 4x
	draw_set_transform(Vector2.ZERO, 0, Vector2(scale, scale))
	if baked != null:
		draw_texture(baked, Vector2.ZERO)
		return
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

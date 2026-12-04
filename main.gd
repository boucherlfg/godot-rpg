extends Node2D
## Simple grass field with a click marker.

var marker_pos := Vector2.ZERO
var marker_time := 0.0


func _ready() -> void:
	$Player.target_set.connect(_on_target_set)


func _on_target_set(pos: Vector2) -> void:
	marker_pos = pos
	marker_time = 0.6


func _process(delta: float) -> void:
	if marker_time > 0.0:
		marker_time -= delta
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("5a9e4b"))
	# Checker pattern for a sense of movement.
	var tile := 64
	for x in range(0, int(size.x) / tile + 1):
		for y in range(0, int(size.y) / tile + 1):
			if (x + y) % 2 == 0:
				draw_rect(Rect2(x * tile, y * tile, tile, tile), Color("62a853"))
	if marker_time > 0.0:
		var r := 8.0 + (0.6 - marker_time) * 20.0
		draw_arc(marker_pos, r, 0, TAU, 24, Color(1, 1, 1, marker_time / 0.6), 2.0)

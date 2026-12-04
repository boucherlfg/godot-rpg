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
	# Tile the 16px grass texture at 4x scale.
	var grass: Texture2D = preload("res://assets/grass.png")
	draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
	draw_texture_rect(grass, Rect2(Vector2.ZERO, size / 4.0), true)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if marker_time > 0.0:
		var r := 8.0 + (0.6 - marker_time) * 20.0
		draw_arc(marker_pos, r, 0, TAU, 24, Color(1, 1, 1, marker_time / 0.6), 2.0)

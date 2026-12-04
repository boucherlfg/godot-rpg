extends Control
## The player's health state, top left of the screen.

const Health := preload("res://health.gd")

var player: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(12, 12)
	size = Vector2(230, 34)
	player.health_changed.connect(queue_redraw)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.1, 0.85))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.75, 0.8, 0.6), false, 1.5)
	draw_string(font, Vector2(10, 23), "Health:", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.85, 0.9))
	draw_string(font, Vector2(78, 23), Health.label(player.hp, player.MAX_HP), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Health.color(player.hp, player.MAX_HP))

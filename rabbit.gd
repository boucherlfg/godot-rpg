extends Sprite2D
## A rabbit that lives at a burrow. (Behaviour comes later: for now it just sits there.)

const SHEET: Texture2D = preload("res://assets/rabbit.png")

var home: Node2D


func _init() -> void:
	texture = SHEET
	add_to_group("rabbits")


func tooltip_title() -> String:
	return "Rabbit"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-18, -30), Vector2(36, 34)).has_point(p)

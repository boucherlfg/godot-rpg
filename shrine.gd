extends Sprite2D
## The shrine: where the player comes back after dying. Not solid, can't be worked on.

const SHEET: Texture2D = preload("res://assets/shrine.png")
const RESPAWN_OFFSET := Vector2(0, 58) # where the player appears, relative to the shrine


func _init() -> void:
	texture = SHEET
	add_to_group("shrines")


func respawn_point() -> Vector2:
	return position + RESPAWN_OFFSET


func tooltip_title() -> String:
	return "Shrine"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-46, -62), Vector2(92, 66)).has_point(p)

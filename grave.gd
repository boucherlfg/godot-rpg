extends Sprite2D
## A grave: what a bone turns into after lying around for too long. It keeps up to MAX_SKELETONS skeletons
## around: when it has fewer, a new one climbs out every RESPAWN_MIN-RESPAWN_MAX seconds. Not solid, can't be
## worked on.

signal skeleton_wanted(grave: Node2D)

const SHEET: Texture2D = preload("res://assets/grave.png")
const MAX_SKELETONS := 2
const RESPAWN_MIN := 60.0
const RESPAWN_MAX := 120.0

var skeletons: Array[Node2D] = []
var spawn_left := randf_range(RESPAWN_MIN, RESPAWN_MAX)


func _init() -> void:
	texture = SHEET
	add_to_group("graves")


func live_skeletons() -> int:
	skeletons = skeletons.filter(func(s): return is_instance_valid(s) and not s.cleared)
	return skeletons.size()


func tooltip_title() -> String:
	return "Grave"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-24, -30), Vector2(48, 34)).has_point(p)


func _process(delta: float) -> void:
	spawn_left -= delta
	if spawn_left > 0.0:
		return
	spawn_left = randf_range(RESPAWN_MIN, RESPAWN_MAX)
	if live_skeletons() < MAX_SKELETONS:
		skeleton_wanted.emit(self)

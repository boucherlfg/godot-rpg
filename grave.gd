extends Sprite2D
## A grave: what a bone turns into after lying around for too long. It keeps up to MAX_SKELETONS skeletons
## around: when it has fewer, a new one climbs out every RESPAWN_MIN-RESPAWN_MAX seconds. Not solid, can't be
## worked on.

signal skeleton_wanted(grave: Node2D)

const SHEET: Texture2D = preload("res://assets/grave.png")
const DATA: Resource = preload("res://data/props/grave.tres")
const MAX_SKELETONS := 2
const RESPAWN_MIN := 60.0
const RESPAWN_MAX := 120.0

var skeletons: Array[Node2D] = []
var hp: int = DATA.hit_points
var cleared := false # destroyed
var peaceful := false # a cemetery grave: raises no skeletons
var spawn_left := randf_range(RESPAWN_MIN, RESPAWN_MAX)


func _init() -> void:
	texture = SHEET
	add_to_group("graves")


func live_skeletons() -> int:
	skeletons = skeletons.filter(func(s): return is_instance_valid(s) and not s.cleared)
	return skeletons.size()


## One hit. Returns true if it destroyed the grave (it drops nothing; its skeletons crumble, see skeleton.gd).
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)
	if hp > 0:
		return false
	cleared = true
	remove_from_group("graves")
	queue_free()
	return true


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)


func tooltip_title() -> String:
	return "Grave"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-34, -44), Vector2(68, 48)).has_point(p)


func _process(delta: float) -> void:
	if peaceful:
		return
	spawn_left -= delta
	if spawn_left > 0.0:
		return
	spawn_left = randf_range(RESPAWN_MIN, RESPAWN_MAX)
	if live_skeletons() < MAX_SKELETONS:
		skeleton_wanted.emit(self)

extends Sprite2D
## A rabbit burrow. It keeps up to MAX_RABBITS rabbits around: when it has fewer, a new one pops
## out every RESPAWN_MIN-RESPAWN_MAX seconds. Not solid, can't be worked on.

signal rabbit_wanted(burrow: Node2D)

const SHEET: Texture2D = preload("res://assets/burrow.png")
const MAX_RABBITS := 2
const RESPAWN_MIN := 60.0
const RESPAWN_MAX := 120.0

var rabbits: Array[Node2D] = []
var spawn_left := randf_range(RESPAWN_MIN, RESPAWN_MAX)


func _init() -> void:
	texture = SHEET
	add_to_group("burrows")
	add_to_group("slow")


func live_rabbits() -> int:
	rabbits = rabbits.filter(func(r): return is_instance_valid(r) and not r.cleared)
	return rabbits.size()


func tooltip_title() -> String:
	return "Burrow"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-30, -26), Vector2(60, 30)).has_point(p)




## The respawn timer: called a few times a second by main (the group "slow"), not every frame.
func slow_tick(delta: float) -> void:
	spawn_left -= delta
	if spawn_left > 0.0:
		return
	spawn_left = randf_range(RESPAWN_MIN, RESPAWN_MAX)
	if live_rabbits() < MAX_RABBITS:
		rabbit_wanted.emit(self)

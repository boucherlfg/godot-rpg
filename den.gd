extends Sprite2D
## A wolf den. It keeps up to MAX_WOLVES wolves around: when it has fewer, a new one comes out every
## RESPAWN_MIN-RESPAWN_MAX seconds. Not solid, can't be worked on.

signal wolf_wanted(den: Node2D)

const SHEET: Texture2D = preload("res://assets/den.png")
const MAX_WOLVES := 2
const RESPAWN_MIN := 60.0
const RESPAWN_MAX := 120.0

var wolves: Array[Node2D] = []
var spawn_left := randf_range(RESPAWN_MIN, RESPAWN_MAX)


func _init() -> void:
	texture = SHEET
	add_to_group("dens")
	add_to_group("slow")


func live_wolves() -> int:
	wolves = wolves.filter(func(w): return is_instance_valid(w) and not w.cleared)
	return wolves.size()


func tooltip_title() -> String:
	return "Den"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-30, -26), Vector2(60, 30)).has_point(p)




## The respawn timer: called a few times a second by main (the group "slow"), not every frame.
func slow_tick(delta: float) -> void:
	spawn_left -= delta
	if spawn_left > 0.0:
		return
	spawn_left = randf_range(RESPAWN_MIN, RESPAWN_MAX)
	if live_wolves() < MAX_WOLVES:
		wolf_wanted.emit(self)

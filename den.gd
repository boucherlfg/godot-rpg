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


func live_wolves() -> int:
	wolves = wolves.filter(func(w): return is_instance_valid(w) and not w.cleared)
	return wolves.size()


func tooltip_title() -> String:
	return "Den"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-30, -26), Vector2(60, 30)).has_point(p)


var _slow := 0.0 # the respawn timer only needs to tick once a second (there are hundreds of these)


func _process(delta: float) -> void:
	_slow += delta
	if _slow < 1.0:
		return
	spawn_left -= _slow
	_slow = 0.0
	if spawn_left > 0.0:
		return
	spawn_left = randf_range(RESPAWN_MIN, RESPAWN_MAX)
	if live_wolves() < MAX_WOLVES:
		wolf_wanted.emit(self)

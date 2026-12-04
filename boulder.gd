extends Sprite2D
## A boulder: a solid obstacle with one of three looks. Walk around it, or break it with the
## pickaxe (MAX_HP hits) to get rocks.

signal destroyed(boulder: Node2D)

const SHEET: Texture2D = preload("res://assets/boulder.png")
const FRAMES := 3
const DATA: Resource = preload("res://data/props/boulder.tres")
const MAX_HP: int = DATA.hit_points
const SHAKE_TIME := 0.2

var radius := 20.0 # collision radius (pixels)
var cleared := false # set when broken; solids share this flag with trees
var hp := MAX_HP
var shake := 0.0


func _init() -> void:
	texture = SHEET
	hframes = FRAMES
	frame = randi() % FRAMES
	add_to_group("boulders")
	add_to_group("solids")


func _ready() -> void:
	set_process(false) # only runs while shaking


## Returns true when this hit broke the boulder.
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	shake = SHAKE_TIME
	set_process(true)
	if hp > 0:
		return false
	cleared = true
	remove_from_group("boulders")
	remove_from_group("solids")
	destroyed.emit(self)
	queue_free()
	return true


func tooltip_title() -> String:
	return "Boulder"


func hover_contains(p: Vector2) -> bool:
	return contains_point(p)


## Clickable area in world space.
func contains_point(p: Vector2) -> bool:
	return not cleared and Rect2(position + Vector2(-26, -40), Vector2(52, 44)).has_point(p)


func _process(delta: float) -> void:
	shake -= delta
	if shake > 0.0:
		offset.x = sin(shake * 90.0) * 3.0 * (shake / SHAKE_TIME)
	else:
		offset.x = 0.0
		set_process(false)

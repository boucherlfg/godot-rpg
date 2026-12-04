extends Sprite2D
## A choppable tree. Takes MAX_HP hits, then becomes a stump.

signal chopped(tree: Node2D)

const MAX_HP := 5
const STUMP_TEX: Texture2D = preload("res://assets/stump.png")
const SHAKE_TIME := 0.25

var hp := MAX_HP
var is_stump := false
var radius := 14.0 # trunk collision radius
var shake := 0.0


func hit() -> void:
	if is_stump:
		return
	hp -= 1
	shake = SHAKE_TIME
	if hp <= 0:
		is_stump = true
		texture = STUMP_TEX
		radius = 10.0
		rotation = 0.0
		chopped.emit(self)


## Clickable area (canopy + trunk), in world space.
func contains_point(p: Vector2) -> bool:
	return Rect2(position + Vector2(-26, -72), Vector2(52, 70)).has_point(p)


func _process(delta: float) -> void:
	if shake > 0.0:
		shake -= delta
		rotation = sin(shake * 70.0) * 0.07 * clampf(shake / SHAKE_TIME, 0.0, 1.0) if not is_stump else 0.0
	elif rotation != 0.0:
		rotation = 0.0

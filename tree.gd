extends Sprite2D
## A choppable tree. Takes MAX_HP hits, then becomes a stump.

signal chopped(tree: Node2D)

const MAX_HP := 5
const STUMP_TEX: Texture2D = preload("res://assets/stump.png")
const SHAKE_TIME := 0.25
const REGROW_MIN := 30.0
const REGROW_MAX := 60.0

var hp := MAX_HP
var is_stump := false
var radius := 14.0 # trunk collision radius
var shake := 0.0
var tree_tex: Texture2D
var regrow_left := 0.0 # seconds until a stump grows back into a tree


func _ready() -> void:
	set_process(false) # only runs while shaking or regrowing (there are ~2000 trees)


func hit() -> void:
	if is_stump:
		return
	set_process(true)
	hp -= 1
	shake = SHAKE_TIME
	if hp <= 0:
		tree_tex = texture
		is_stump = true
		texture = STUMP_TEX
		radius = 10.0
		rotation = 0.0
		regrow_left = randf_range(REGROW_MIN, REGROW_MAX)
		chopped.emit(self)


func _regrow() -> void:
	is_stump = false
	texture = tree_tex
	hp = MAX_HP
	radius = 14.0
	shake = SHAKE_TIME # little wobble as it pops back


## Clickable area (canopy + trunk), in world space.
func contains_point(p: Vector2) -> bool:
	return Rect2(position + Vector2(-26, -72), Vector2(52, 70)).has_point(p)


func _process(delta: float) -> void:
	if is_stump:
		regrow_left -= delta
		if regrow_left <= 0.0:
			_regrow()
	if shake > 0.0:
		shake -= delta
		rotation = sin(shake * 70.0) * 0.07 * clampf(shake / SHAKE_TIME, 0.0, 1.0) if not is_stump else 0.0
	else:
		rotation = 0.0
		if not is_stump:
			set_process(false)

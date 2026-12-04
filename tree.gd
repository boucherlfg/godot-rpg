extends Sprite2D
## A choppable tree. MAX_HP hits fell it into a stump; STUMP_HP more hits clear the stump.
## A felled tree (stump or cleared ground) grows back after REGROW_MIN-REGROW_MAX seconds.

signal chopped(tree: Node2D)       # tree felled into a stump
signal stump_cleared(tree: Node2D) # stump chopped away

const MAX_HP := 5
const STUMP_HP := 3
const STUMP_TEX: Texture2D = preload("res://assets/stump.png")
const SHAKE_TIME := 0.25
const REGROW_MIN := 30.0
const REGROW_MAX := 60.0

var hp := MAX_HP
var is_stump := false
var cleared := false # stump chopped away: nothing visible or solid until it regrows
var radius := 14.0 # trunk collision radius
var shake := 0.0
var tree_tex: Texture2D
var regrow_left := 0.0 # seconds until the spot grows back into a tree
var next_shed := 0.0 # world clock time of the next leaf/branch/berry shed (managed by main.gd)


func _ready() -> void:
	set_process(false) # only runs while shaking or regrowing (there are ~2000 trees)


## Returns true when this hit finished the current stage (tree felled / stump cleared).
func hit() -> bool:
	if cleared:
		return false
	set_process(true)
	hp -= 1
	shake = SHAKE_TIME
	if hp > 0:
		return false
	if is_stump:
		cleared = true
		visible = false
		radius = 0.0
		shake = 0.0
		rotation = 0.0
		stump_cleared.emit(self)
	else:
		tree_tex = texture
		is_stump = true
		texture = STUMP_TEX
		hp = STUMP_HP
		radius = 10.0
		shake = 0.0
		rotation = 0.0
		regrow_left = randf_range(REGROW_MIN, REGROW_MAX)
		chopped.emit(self)
	return true


func _regrow() -> void:
	is_stump = false
	cleared = false
	visible = true
	texture = tree_tex
	hp = MAX_HP
	radius = 14.0
	shake = SHAKE_TIME # little wobble as it pops back


## Clickable area in world space: canopy + trunk for a tree, a small box for a stump.
func contains_point(p: Vector2) -> bool:
	if cleared:
		return false
	if is_stump:
		return Rect2(position + Vector2(-18, -26), Vector2(36, 30)).has_point(p)
	return Rect2(position + Vector2(-26, -72), Vector2(52, 70)).has_point(p)


func _process(delta: float) -> void:
	if is_stump:
		regrow_left -= delta
		if regrow_left <= 0.0:
			_regrow()
	if shake > 0.0:
		shake -= delta
		rotation = sin(shake * 70.0) * 0.07 * clampf(shake / SHAKE_TIME, 0.0, 1.0)
	else:
		rotation = 0.0
		if not is_stump:
			set_process(false)

extends Sprite2D
## A tree spot. It can be a sprout -> young tree -> mature tree (each stage lasts GROW_MIN-GROW_MAX
## seconds). A mature tree takes MAX_HP hits to fell into a stump; STUMP_HP more hits clear the stump.
## A felled tree (stump or cleared ground) grows back after REGROW_MIN-REGROW_MAX seconds.
## Sprouts and young trees can't be chopped and don't shed.

signal chopped(tree: Node2D)       # tree felled into a stump
signal stump_cleared(tree: Node2D) # stump chopped away

enum Stage { SPROUT, YOUNG, MATURE }

const TREE_DATA: Resource = preload("res://data/props/tree.tres")
const STUMP_DATA: Resource = preload("res://data/props/stump.tres")
const MAX_HP: int = TREE_DATA.hit_points
const STUMP_HP: int = STUMP_DATA.hit_points
const MATURE_TEX: Texture2D = preload("res://assets/tree.png")
const YOUNG_TEX: Texture2D = preload("res://assets/young.png")
const SPROUT_TEX: Texture2D = preload("res://assets/sprout.png")
const STUMP_TEX: Texture2D = preload("res://assets/stump.png")
const SHAKE_TIME := 0.25
const REGROW_MIN := 30.0
const REGROW_MAX := 60.0
const GROW_MIN := 60.0
const GROW_MAX := 120.0

var stage := Stage.MATURE
var hp := MAX_HP
var is_stump := false
var cleared := false # stump chopped away: nothing visible or solid until it regrows
var shake := 0.0
var regrow_left := 0.0 # seconds until a stump / cleared spot grows back into a tree
var grow_left := 0.0 # seconds until a sprout / young tree reaches its next stage
var next_shed := 0.0 # world clock time of the next leaf/branch/berry/acorn shed (managed by main.gd)


func _init() -> void:
	texture = MATURE_TEX


func _ready() -> void:
	set_process(false) # only runs while shaking (there are thousands of trees)
	_sync_slow()


## Turns this spot into a freshly planted sprout.
func make_sprout() -> void:
	stage = Stage.SPROUT
	texture = SPROUT_TEX
	grow_left = randf_range(GROW_MIN, GROW_MAX)
	_sync_slow()


func is_mature_tree() -> bool:
	return stage == Stage.MATURE and not is_stump and not cleared


## Returns true when this hit finished the current stage (tree felled / stump cleared).
func hit() -> bool:
	if cleared or stage != Stage.MATURE:
		return false
	set_process(true)
	hp -= 1
	shake = SHAKE_TIME
	if hp > 0:
		return false
	if is_stump:
		cleared = true
		visible = false
		shake = 0.0
		rotation = 0.0
		stump_cleared.emit(self)
	else:
		is_stump = true
		texture = STUMP_TEX
		hp = STUMP_HP
		shake = 0.0
		rotation = 0.0
		regrow_left = randf_range(REGROW_MIN, REGROW_MAX)
		chopped.emit(self)
	_sync_slow()
	return true


## The power of Growth: whether there is something left to grow (a sprout, a young tree, a stump).
func can_grow() -> bool:
	return stage != Stage.MATURE or is_stump


## The power of Growth: a mature tree at once.
func grow_now() -> void:
	if is_stump:
		_regrow()
	else:
		stage = Stage.MATURE
		texture = MATURE_TEX
		hp = MAX_HP
		shake = SHAKE_TIME
	set_process(true)
	_sync_slow()


func _regrow() -> void:
	is_stump = false
	cleared = false
	visible = true
	texture = MATURE_TEX
	hp = MAX_HP
	shake = SHAKE_TIME # little wobble as it pops back


func _grow() -> void:
	shake = SHAKE_TIME # little wobble on each growth stage
	if stage == Stage.SPROUT:
		stage = Stage.YOUNG
		texture = YOUNG_TEX
		grow_left = randf_range(GROW_MIN, GROW_MAX)
	else:
		stage = Stage.MATURE
		texture = MATURE_TEX
		hp = MAX_HP


func tooltip_title() -> String:
	if is_stump:
		return "Stump"
	match stage:
		Stage.SPROUT:
			return "Sprout"
		Stage.YOUNG:
			return "Young tree"
	return "Tree"


## Whether the mouse is over this spot, for tooltips (unlike contains_point, also true for
## sprouts and young trees, which can't be chopped).
func hover_contains(p: Vector2) -> bool:
	if cleared:
		return false
	if stage != Stage.MATURE:
		return Rect2(position + Vector2(-20, -44), Vector2(40, 48)).has_point(p)
	return contains_point(p)


## Clickable area in world space: canopy + trunk for a tree, a small box for a stump.
## Sprouts and young trees can't be targeted.
func contains_point(p: Vector2) -> bool:
	if cleared or stage != Stage.MATURE:
		return false
	if is_stump:
		return Rect2(position + Vector2(-18, -26), Vector2(36, 30)).has_point(p)
	return Rect2(position + Vector2(-26, -72), Vector2(52, 70)).has_point(p)


## Growing and regrowing: called a few times a second by main (the group "slow"), not every frame.
func slow_tick(delta: float) -> void:
	if stage != Stage.MATURE:
		grow_left -= delta
		if grow_left <= 0.0:
			_grow()
	elif is_stump:
		regrow_left -= delta
		if regrow_left <= 0.0:
			_regrow()
	_sync_slow()


## Only in the group while there is something to count down (a sprout, a young tree, a stump).
func _sync_slow() -> void:
	if stage != Stage.MATURE or is_stump:
		add_to_group("slow")
	else:
		remove_from_group("slow")


## Only runs while shaking.
func _process(delta: float) -> void:
	shake -= delta
	if shake > 0.0:
		rotation = sin(shake * 70.0) * 0.07 * clampf(shake / SHAKE_TIME, 0.0, 1.0)
	else:
		rotation = 0.0
		set_process(false)

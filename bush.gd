extends Sprite2D
## A bush spot: young bush -> bush -> berry bush (each stage lasts GROW_MIN-GROW_MAX seconds).
## A berry bush gives berries to anything that hits it and goes back to being a plain bush
## (it ripens again later). A plain bush needs the axe: it gives branches and leaves and is removed.
## Young bushes can't be worked on.

signal finished(bush: Node2D, prop_id: String) # worked to completion; main rolls the drops

enum Stage { YOUNG, BUSH, BERRY }

const SHEET: Texture2D = preload("res://assets/bush.png")
const BUSH_DATA: Resource = preload("res://data/props/bush.tres")
const BERRY_DATA: Resource = preload("res://data/props/berry_bush.tres")
const GROW_MIN := 60.0
const GROW_MAX := 120.0
const SHAKE_TIME := 0.2

var stage := Stage.YOUNG
var hp := 1
var cleared := false
var grow_left := 0.0
var shake := 0.0


func _init() -> void:
	texture = SHEET
	hframes = 3
	add_to_group("bushes")


func setup(start_stage: int) -> void:
	_set_stage(start_stage)
	grow_left = randf_range(GROW_MIN, GROW_MAX)


func _ready() -> void:
	set_process(stage != Stage.BERRY) # a ripe berry bush has nothing to count down


func _set_stage(s: int) -> void:
	stage = s as Stage
	frame = s
	remove_from_group("bush_wood")
	remove_from_group("berry_bushes")
	match stage:
		Stage.BUSH:
			add_to_group("bush_wood")
			hp = BUSH_DATA.hit_points
		Stage.BERRY:
			add_to_group("berry_bushes")
			hp = BERRY_DATA.hit_points


## Returns true when this swing finished the bush off (berries picked or bush chopped down).
func hit() -> bool:
	if cleared or stage == Stage.YOUNG:
		return false
	hp -= 1
	shake = SHAKE_TIME
	set_process(true)
	if hp > 0:
		return false
	if stage == Stage.BERRY:
		finished.emit(self, "berry_bush")
		_set_stage(Stage.BUSH) # picked clean: ripens again later
		grow_left = randf_range(GROW_MIN, GROW_MAX)
	else:
		cleared = true
		remove_from_group("bushes")
		remove_from_group("bush_wood")
		finished.emit(self, "bush")
		queue_free()
	return true


func tooltip_title() -> String:
	match stage:
		Stage.YOUNG:
			return "Young bush"
		Stage.BERRY:
			return "Berry bush"
	return "Bush"


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-28, -44), Vector2(56, 46)).has_point(p)


## Clickable area in world space (young bushes can't be worked on).
func contains_point(p: Vector2) -> bool:
	return not cleared and stage != Stage.YOUNG and hover_contains(p)


const SLOW_TICK := 0.4
var _slow := 0.0


func _process(delta: float) -> void:
	# The slow growth timers only need to tick a few times a second (there are thousands of these nodes);
	# shaking needs every frame.
	_slow += delta
	if shake <= 0.0 and _slow < SLOW_TICK:
		return
	delta = _slow
	_slow = 0.0
	if stage != Stage.BERRY:
		grow_left -= delta
		if grow_left <= 0.0:
			if stage == Stage.YOUNG:
				_set_stage(Stage.BUSH)
				grow_left = randf_range(GROW_MIN, GROW_MAX)
			else:
				_set_stage(Stage.BERRY)
			shake = SHAKE_TIME
	if shake > 0.0:
		shake -= delta
		offset.x = sin(shake * 90.0) * 1.5
	else:
		offset.x = 0.0
		if stage == Stage.BERRY:
			set_process(false)

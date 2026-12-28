extends Sprite2D
## A wild vegetable plant (modelled on the wild plants in the farmin project). It grows through
## 3 stages, STAGE_MIN-STAGE_MAX seconds each. A ripe plant yields the amount in data/props/plant.tres of its
## vegetable when foraged; a younger one is just pulled up for nothing. Foraging takes FORAGE_HITS
## swings and works with any item in hand. Plants are walk-through.

signal foraged(plant: Node2D, veg: String, count: int)

const STAGE_MIN := 40.0
const STAGE_MAX := 80.0
const DATA: Resource = preload("res://data/props/plant.tres")
const FORAGE_HITS: int = DATA.hit_points
const RIPE_STAGE := 2

## Vegetable -> value; rarer plants are the more valuable ones (spawn weight = 1 / value, as in farmin).
const VEG_VALUE := {"turnip": 25, "carrot": 60, "wheat": 18, "potato": 40, "tomato": 70, "corn": 90, "pumpkin": 150}

static var textures := {} # veg -> Array[Texture2D] (3 stages), filled on first use

var veg := "turnip"
var stage := 0
var grow_left := 0.0
var hp := FORAGE_HITS
var cleared := false # set once picked; targets share this flag
var shake := 0.0


static func pick_random_veg() -> String:
	var total := 0.0
	for v in VEG_VALUE:
		total += 1.0 / VEG_VALUE[v]
	var r := randf() * total
	for v in VEG_VALUE:
		r -= 1.0 / VEG_VALUE[v]
		if r <= 0.0:
			return v
	return "turnip"


static func stage_textures(v: String) -> Array:
	if not textures.has(v):
		var arr := []
		for i in 3:
			arr.append(load("res://assets/wild_%s_%d.png" % [v, i]))
		textures[v] = arr
	return textures[v]


func setup(vegetable: String, start_stage: int) -> void:
	veg = vegetable
	stage = start_stage
	grow_left = randf_range(STAGE_MIN, STAGE_MAX)
	texture = stage_textures(veg)[stage]


func _init() -> void:
	add_to_group("plants")


func _ready() -> void:
	set_process(false) # only runs while shaking
	if stage < RIPE_STAGE:
		add_to_group("slow")


func is_ripe() -> bool:
	return stage >= RIPE_STAGE


## Returns true when this swing finished foraging the plant.
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	shake = 0.15
	set_process(true)
	if hp > 0:
		return false
	cleared = true
	remove_from_group("plants")
	foraged.emit(self, veg, DATA.roll_drops().get("@veg", 0) if is_ripe() else 0)
	queue_free()
	return true


func tooltip_title() -> String:
	return "Wild " + veg


## The power of Growth: whether it is not yet ripe.
func can_grow() -> bool:
	return not cleared and stage < RIPE_STAGE


## The power of Growth: ripe at once.
func grow_now() -> void:
	stage = RIPE_STAGE
	texture = stage_textures(veg)[stage]
	remove_from_group("slow")
	shake = 0.15
	set_process(true)


func hover_contains(p: Vector2) -> bool:
	return contains_point(p)


## Clickable area in world space.
func contains_point(p: Vector2) -> bool:
	return not cleared and Rect2(position + Vector2(-20, -40), Vector2(40, 44)).has_point(p)


## Growth: called a few times a second by main (the group "slow"), not every frame.
func slow_tick(delta: float) -> void:
	if stage >= RIPE_STAGE:
		remove_from_group("slow")
		return
	grow_left -= delta
	if grow_left <= 0.0:
		stage += 1
		grow_left = randf_range(STAGE_MIN, STAGE_MAX)
		texture = stage_textures(veg)[stage]
		if stage >= RIPE_STAGE:
			remove_from_group("slow")


## Only runs while shaking.
func _process(delta: float) -> void:
	shake -= delta
	if shake > 0.0:
		offset.x = sin(shake * 90.0) * 1.5
	else:
		offset.x = 0.0
		set_process(false)

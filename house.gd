extends Sprite2D
## A villager house, built from logs and rocks (COST). It starts as a translucent site that builders
## put WORK_NEEDED seconds of work into; once built it stands for good and lets the village grow.

signal finished(house: Node2D)

const TEX: Texture2D = preload("res://assets/house.png")
const COST := {"log": 4, "rock": 3}
const WORK_NEEDED := 8.0

var work := 0.0
var builder: Node = null # the villager working on it (null / freed: any villager may take over)


func _init() -> void:
	texture = TEX
	modulate = Color(0.8, 0.9, 1.0, 0.35)
	add_to_group("houses")


func is_built() -> bool:
	return work >= WORK_NEEDED


func needs_builder() -> bool:
	return not is_built() and not is_instance_valid(builder)


func add_work(delta: float) -> void:
	if is_built():
		return
	work += delta
	if is_built():
		modulate = Color.WHITE
		finished.emit(self)
	else:
		modulate = Color(0.8, 0.9, 1.0, 0.35 + 0.65 * work / WORK_NEEDED)


func tooltip_title() -> String:
	return "House" if is_built() else "House (%d%% built)" % int(100.0 * work / WORK_NEEDED)


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-36, -72), Vector2(72, 76)).has_point(p)

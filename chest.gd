extends Sprite2D
## A storage chest built by a faction. Its builders (and the rest of the faction) put surplus goods in it and take
## supplies out of it, like they would from trees, boulders or plants. It can be attacked by the other faction or
## the player; when it breaks, everything inside spills out.

signal destroyed(chest: Node2D)

const TEX: Texture2D = preload("res://assets/chest.png")
const COST := {"log": 3}
const WORK_NEEDED := 3.0
const HP := 5

var village := 0
var items := {} # item id -> count
var work := 0.0
var hp := HP
var cleared := false


func setup(v: int) -> void:
	village = v
	texture = TEX
	modulate = Color(0.8, 0.9, 1.0, 0.35)
	add_to_group("chests")
	add_to_group("buildings")


func is_built() -> bool:
	return work >= WORK_NEEDED


func add_work(delta: float) -> void:
	if is_built():
		return
	work += delta
	modulate = Color.WHITE if is_built() else Color(0.8, 0.9, 1.0, 0.35 + 0.65 * work / WORK_NEEDED)


func put(item: String, n: int) -> void:
	items[item] = items.get(item, 0) + n


func take(item: String, n: int) -> void:
	items[item] = items.get(item, 0) - n
	if items[item] <= 0:
		items.erase(item)


func contents() -> Dictionary:
	return items


func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	var back := modulate
	modulate = Color(1.0, 0.5, 0.5, back.a)
	create_tween().tween_property(self, "modulate", back, 0.2)
	if hp > 0:
		return false
	cleared = true
	for g in ["chests", "buildings"]:
		remove_from_group(g)
	destroyed.emit(self)
	queue_free()
	return true


func attacked_by(attacker: Node2D) -> void:
	if attacker.is_in_group("player"):
		get_parent().relations.offend(village)
	elif attacker.is_in_group("folk"):
		get_parent().defend_village(village, attacker, position)


func tooltip_title() -> String:
	if not is_built():
		return "Chest (%d%% built)" % int(100.0 * work / WORK_NEEDED)
	var n := 0
	for i in items:
		n += items[i]
	return "Chest (%d items)" % n


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-24, -46), Vector2(48, 50)).has_point(p)


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)

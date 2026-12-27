extends Sprite2D
## A home: a villager house or a goblin tent (look, cost and size come from the species data). It starts as a translucent site
## that builders put work into; once built it stands and lets its faction grow. It can be attacked by the
## other faction (or the player) and falls apart after HP hits.

signal finished(house: Node2D)
signal destroyed(house: Node2D)

const Data := preload("res://data/data.gd")

var species := "villager" # decides the look, cost and rules (see data/props/<species>.tres)
var village := 0 # the village that owns it
var work := 0.0
var work_needed := 8.0
var hp := 10
var cleared := false # destroyed
var builder: Node = null # the villager working on it (null / freed: any of the faction may take over)


func setup(sp: String, v: int) -> void:
	species = sp
	village = v
	var data: Resource = Data.prop(sp)
	texture = data.home_texture
	work_needed = data.home_work
	hp = data.home_hp
	modulate = Color(0.8, 0.9, 1.0, 0.35)
	add_to_group(data.home_group)
	add_to_group("buildings")


func is_built() -> bool:
	return work >= work_needed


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
		modulate = Color(0.8, 0.9, 1.0, 0.35 + 0.65 * work / work_needed)


## One blow. Returns true if it brought the building down.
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
	for g in [Data.prop(species).home_group, "buildings"]:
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
	var n: String = Data.prop(species).home_name
	return n if is_built() else "%s (%d%% built)" % [n, int(100.0 * work / work_needed)]


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-36, -72), Vector2(72, 76)).has_point(p)


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)

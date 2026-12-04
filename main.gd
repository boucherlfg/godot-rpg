extends Node2D
## Simple grass field with a click marker.

var marker_pos := Vector2.ZERO
var marker_time := 0.0


const TREE_SCALE := 2.0
const TREE_H := 40

const TreeScript := preload("res://tree.gd")
const LogScript := preload("res://log_drop.gd")

var inventory: Node


func _ready() -> void:
	y_sort_enabled = true # trees and player overlap correctly by depth
	inventory = preload("res://inventory.gd").new()
	add_child(inventory)
	$Player.inventory = inventory
	var layer := CanvasLayer.new()
	var hud: Control = preload("res://hud.gd").new()
	hud.inventory = inventory
	layer.add_child(hud)
	add_child(layer)
	$Player.target_set.connect(_on_target_set)
	_spawn_trees()


func _on_tree_chopped(tree: Node2D) -> void:
	for i in randi_range(2, 3):
		var log_item := LogScript.new()
		log_item.position = tree.position
		add_child(log_item)
		var dest := tree.position + Vector2(randf_range(-34, 34), randf_range(10, 32))
		var tw := log_item.create_tween()
		tw.tween_property(log_item, "position", dest, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spawn_trees() -> void:
	var size := get_viewport_rect().size
	var tex: Texture2D = preload("res://assets/tree.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var spots: Array[Vector2] = []
	# Ring of trees around the edges.
	var step := 90.0
	var x := 40.0
	while x < size.x:
		spots.append(Vector2(x + rng.randf_range(-15, 15), 70 + rng.randf_range(-10, 15)))
		spots.append(Vector2(x + rng.randf_range(-15, 15), size.y - 8 + rng.randf_range(-5, 0)))
		x += step
	var y := 160.0
	while y < size.y - 60.0:
		spots.append(Vector2(30 + rng.randf_range(-10, 15), y + rng.randf_range(-15, 15)))
		spots.append(Vector2(size.x - 30 + rng.randf_range(-15, 10), y + rng.randf_range(-15, 15)))
		y += step
	# A few scattered inside, keeping the spawn area clear.
	var inner := 0
	while inner < 7:
		var p := Vector2(rng.randf_range(140, size.x - 140), rng.randf_range(150, size.y - 90))
		if p.distance_to($Player.position) > 130.0:
			spots.append(p)
			inner += 1
	for p in spots:
		var t := TreeScript.new()
		t.chopped.connect(_on_tree_chopped)
		t.texture = tex
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.scale = Vector2(TREE_SCALE, TREE_SCALE)
		t.offset = Vector2(0, -(TREE_H / 2.0 - 2.0)) # trunk base at the node origin
		t.position = p
		t.add_to_group("trees")
		add_child(t)


func _on_target_set(pos: Vector2) -> void:
	marker_pos = pos
	marker_time = 0.6


func _process(delta: float) -> void:
	if marker_time > 0.0:
		marker_time -= delta
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	# Tile the 16px grass texture at 4x scale.
	var grass: Texture2D = preload("res://assets/grass.png")
	draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
	draw_texture_rect(grass, Rect2(Vector2.ZERO, size / 4.0), true)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if marker_time > 0.0:
		var r := 8.0 + (0.6 - marker_time) * 20.0
		draw_arc(marker_pos, r, 0, TAU, 24, Color(1, 1, 1, marker_time / 0.6), 2.0)

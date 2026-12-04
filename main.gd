extends Node2D
## A large grass world (100 x 100 tiles) full of trees, with a camera that follows the player.

const TILE_PX := 64 # one grass tile (16px art at 4x)
const WORLD_TILES := 100
const WORLD_SIZE := Vector2(WORLD_TILES * TILE_PX, WORLD_TILES * TILE_PX)

const TREE_SCALE := 2.0
const TREE_H := 40
const TREE_COUNT := 1500 # scattered over the whole world
const TREE_SPACING := 56.0 # minimum distance between trees
const SPAWN_CLEAR := 140.0

# New sprouts appear at random spots every SPROUT_MIN-SPROUT_MAX seconds, up to MAX_TREES tree spots.
const SPROUT_MIN := 60.0
const SPROUT_MAX := 120.0
const MAX_TREES := 2000
const SPROUT_PLAYER_CLEAR := 80.0 # don't plant right on top of the player

const TreeScript := preload("res://tree.gd")
const DropScript := preload("res://drop.gd")

# Trees shed leaves, branches, berries or acorns within 1 m (= one 64px tile) every 60-120 s.
const METER := 64.0
const SHED_RADIUS := 1.0 * METER
const SHED_MIN := 60.0
const SHED_MAX := 120.0
const SHED_ACTIVE_RANGE := 650.0 # only trees about this close to the player shed (keeps the world tidy)
const SHED_LIFETIME := 45.0 # shed items vanish after this long
const SHED_DROP_CAP := 150 # max shed items lying around at once
const SHED_CHECK_EVERY := 0.25
# [item, weight]
const SHED_TABLE := [["leaf", 50.0], ["branch", 20.0], ["berry", 15.0], ["acorn", 15.0]]

var inventory: Node
var clock := 0.0
var shed_check_left := 0.0
var sprout_left := randf_range(SPROUT_MIN, SPROUT_MAX)
var player: Node2D
var marker_pos := Vector2.ZERO
var marker_time := 0.0


func _ready() -> void:
	y_sort_enabled = true # trees and player overlap correctly by depth
	inventory = preload("res://inventory.gd").new()
	add_child(inventory)

	player = $Player
	player.position = WORLD_SIZE / 2.0
	player.inventory = inventory
	player.world_rect = Rect2(Vector2.ZERO, WORLD_SIZE).grow(-16.0)
	player.target_set.connect(_on_target_set)
	_add_camera(player)

	var layer := CanvasLayer.new()
	var hud: Control = preload("res://hud.gd").new()
	hud.inventory = inventory
	layer.add_child(hud)
	add_child(layer)

	_spawn_trees(player.position)


func _add_camera(player: Node2D) -> void:
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(WORLD_SIZE.x)
	cam.limit_bottom = int(WORLD_SIZE.y)
	player.add_child(cam)
	cam.reset_smoothing()


func _on_tree_chopped(tree: Node2D) -> void:
	# A felled tree drops logs, branches and 0-2 acorns.
	_drop_items(tree.position, "log", randi_range(2, 3))
	_drop_items(tree.position, "branch", randi_range(1, 3))
	_drop_items(tree.position, "acorn", randi_range(0, 2))


func _on_stump_cleared(tree: Node2D) -> void:
	_drop_items(tree.position, "log", randi_range(1, 2))


func _drop_items(at: Vector2, item: String, count: int) -> void:
	for i in count:
		var drop := DropScript.new()
		drop.item = item
		drop.position = at
		add_child(drop)
		var dest := at + Vector2(randf_range(-34, 34), randf_range(10, 32))
		var tw := drop.create_tween()
		tw.tween_property(drop, "position", dest, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pick_shed_item() -> String:
	var total := 0.0
	for e in SHED_TABLE:
		total += e[1]
	var r := randf() * total
	for e in SHED_TABLE:
		r -= e[1]
		if r <= 0.0:
			return e[0]
	return SHED_TABLE[0][0]


func _shed_from(tree: Node2D) -> void:
	var drop := DropScript.new()
	drop.item = _pick_shed_item()
	drop.lifetime = SHED_LIFETIME
	# Starts up in the canopy and falls to a random spot within SHED_RADIUS of the trunk.
	drop.position = tree.position + Vector2(randf_range(-18, 18), -52)
	add_child(drop)
	var angle := randf() * TAU
	var dist := sqrt(randf()) * SHED_RADIUS # uniform over the disc
	var dest := tree.position + Vector2(cos(angle), sin(angle)) * dist
	var tw := drop.create_tween()
	tw.tween_property(drop, "position", dest, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Called a few times a second: sheds from every standing tree whose timer ran out.
func _update_shedding() -> void:
	var active_sq := SHED_ACTIVE_RANGE * SHED_ACTIVE_RANGE
	var shed_count := 0
	for d in get_tree().get_nodes_in_group("drops"):
		if d.lifetime != INF:
			shed_count += 1
	for tree in get_tree().get_nodes_in_group("trees"):
		if clock < tree.next_shed:
			continue
		tree.next_shed = clock + randf_range(SHED_MIN, SHED_MAX)
		if not tree.is_mature_tree(): # sprouts, young trees and stumps don't shed
			continue
		if shed_count >= SHED_DROP_CAP:
			continue
		if tree.position.distance_squared_to(player.position) > active_sq:
			continue
		_shed_from(tree)
		shed_count += 1


func _spawn_trees(spawn: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var spots: Array[Vector2] = []

	# Scatter trees over the whole world with a minimum spacing (spatial hash keeps this fast).
	var cell := TREE_SPACING
	var grid := {}
	var placed := 0
	var attempts := 0
	while placed < TREE_COUNT and attempts < TREE_COUNT * 30:
		attempts += 1
		var p := Vector2(rng.randf_range(40, WORLD_SIZE.x - 40), rng.randf_range(90, WORLD_SIZE.y - 20))
		if p.distance_to(spawn) < SPAWN_CLEAR:
			continue
		var c := Vector2i(p / cell)
		var ok := true
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for q in grid.get(c + Vector2i(dx, dy), []):
					if p.distance_to(q) < TREE_SPACING:
						ok = false
		if ok:
			grid[c] = grid.get(c, []) + [p]
			spots.append(p)
			placed += 1

	for p in spots:
		_add_tree(p)


func _add_tree(p: Vector2) -> Node2D:
	var tree := TreeScript.new() # starts as a mature tree
	tree.chopped.connect(_on_tree_chopped)
	tree.stump_cleared.connect(_on_stump_cleared)
	tree.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree.scale = Vector2(TREE_SCALE, TREE_SCALE)
	tree.offset = Vector2(0, -(TREE_H / 2.0 - 2.0)) # trunk base at the node origin
	tree.position = p
	tree.next_shed = clock + randf_range(SHED_MIN, SHED_MAX)
	tree.add_to_group("trees")
	add_child(tree)
	return tree


## Plants one sprout at a random free spot, unless the world already holds MAX_TREES tree spots
## (sprouts, young trees, trees and stumps all count; they are all on their way to being trees).
func _spawn_sprout() -> void:
	var trees := get_tree().get_nodes_in_group("trees")
	if trees.size() >= MAX_TREES:
		return
	for attempt in 40:
		var p := Vector2(randf_range(40, WORLD_SIZE.x - 40), randf_range(90, WORLD_SIZE.y - 20))
		if p.distance_to(player.position) < SPROUT_PLAYER_CLEAR:
			continue
		var free := true
		for t in trees:
			if t.position.distance_squared_to(p) < TREE_SPACING * TREE_SPACING:
				free = false
				break
		if free:
			_add_tree(p).make_sprout()
			return


func _on_target_set(pos: Vector2) -> void:
	marker_pos = pos
	marker_time = 0.6


func _process(delta: float) -> void:
	clock += delta
	sprout_left -= delta
	if sprout_left <= 0.0:
		sprout_left = randf_range(SPROUT_MIN, SPROUT_MAX)
		_spawn_sprout()
	shed_check_left -= delta
	if shed_check_left <= 0.0:
		shed_check_left = SHED_CHECK_EVERY
		_update_shedding()
	if marker_time > 0.0:
		marker_time -= delta
		queue_redraw()


func _draw() -> void:
	# Tile the 16px grass texture at 4x scale over the whole world.
	var grass: Texture2D = preload("res://assets/grass.png")
	draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
	draw_texture_rect(grass, Rect2(Vector2.ZERO, WORLD_SIZE / 4.0), true)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if marker_time > 0.0:
		var r := 8.0 + (0.6 - marker_time) * 20.0
		draw_arc(marker_pos, r, 0, TAU, 24, Color(1, 1, 1, marker_time / 0.6), 2.0)

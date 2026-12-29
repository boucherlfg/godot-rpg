extends Node2D
## Sprite-based character (front-facing sprite only). Left-click (or hold) to walk
## toward the cursor; a sine-wave sway is the walk animation. Right-click a tree with
## the axe selected to walk up to it and chop it down.

signal target_set(pos: Vector2)
signal health_changed
signal died # hp ran out: waits for respawn()
signal power_gained(power: String) # the player took a shard and got that power back
signal disassemble_chest(chest: Node2D) # the player reached one of their own chests to take it apart
signal spawned # the player appeared (first spawn or respawn)

const Terrain := preload("res://terrain.gd")
const Pather := preload("res://pather.gd")
const SPEED := 220.0
const FRAME_H := 28
const SPRITE_SCALE := 2.0
const SWAY_ANGLE := deg_to_rad(8.0)
const SWAY_SPEED := 14.0 # radians/sec of the sine phase
const REACH := 40.0 # max distance from a trunk to chop it
const SWORD_DAMAGE := 4 # hits dealt per swing with a sword (other tools deal 1)
const STAND_DIST := 30.0 # where the player stops next to the trunk
const CHOP_INTERVAL := 0.4 # seconds per swing (was 0.7)
const CHOP_WINDUP := 0.3 # fraction of the swing spent winding up
const CHOP_HIT_AT := 0.45 # fraction of the swing at which the axe lands
const CHOP_LEAN := deg_to_rad(22.0)
## Which tool kind (ItemData.tool_kind) works on what: right-click a target from the group.
const TOOL_TARGETS := {"axe": ["trees", "bush_wood"], "pickaxe": ["boulders"]}
## Wild plants and berry bushes can only be harvested with a tool in hand (not vegetables, rocks, logs...).
const FORAGE_GROUPS := ["plants", "berry_bushes"]
const MAX_HP := 8 # shown as Healthy / Scratched / Wounded / Dying (see health.gd)
const REGEN_DELAY := 10.0 # seconds without being hit before health comes back
const REGEN_EVERY := 6.0 # then one hit point per this many seconds
const Data := preload("res://data/data.gd")
const PLANT_TIME := 0.5 # seconds to plant an acorn
const PLANT_REACH := 48.0 # how close the player must stand to plant
const PICKUP_RANGE := 24.0
const BUILD_REACH := 80.0 # how close the player must be to help build
const BUILD_STAND := 56.0 # where the player stands next to the site
const MAGNET_RANGE := 80.0

var inventory: Node
var hp := MAX_HP
var since_hit := 0.0
var regen_t := 0.0
var spawn_point := Vector2.ZERO # where the player comes back after dying (the shrine)
var dead := false # waiting on the death menu
var world_rect := Rect2(-1e9, -1e9, 2e9, 2e9) # set by main; keeps the player inside the world
var holding := false # left button held in the world: keep walking toward the cursor
var target := Vector2.ZERO
var pather := Pather.new()
var moving := false
var phase := 0.0

var build_target: Node2D = null # an unfinished house, tent, farm or chest the player is helping to build
var armed_power := "" # a power waiting for a target: the next right click casts it
var powers := {} # power id -> true: the godly powers regained from shards ("time", "sight")
var shard_target: Node2D = null # a shard the player is walking to, to take
var chest_target: Node2D = null # their own chest the player is walking to, to disassemble
var pickup_target: Node2D = null # the item the player right-clicked and is walking to
var attack_target: Node2D = null # tree (with the axe) or boulder (with the pickaxe) being worked on
var attack_tool := ""
var feeding := false # the 'attack' is really feeding the animal the item in hand
var world: Node # main: asked whether an acorn can be planted at a spot
var planting := false # walking to / bowing at a spot to plant an acorn
var plant_pos := Vector2.ZERO
var plant_t := 0.0
var chop_t := 0.0
var hit_done := false

var sprite := Sprite2D.new()


func _ready() -> void:
	add_to_group("living") # scares rabbits
	add_to_group("player")
	target = position
	sprite.texture = preload("res://assets/player.png")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	# Feet (sprite bottom minus the 2px margin) sit on the origin, which is also the rotation pivot.
	sprite.offset = Vector2(0, -(FRAME_H / 2.0 - 2.0))
	add_child(sprite)


var exploring := false # explore mode: clicks pan the camera instead of acting in the world


func _unhandled_input(event: InputEvent) -> void:
	if dead or exploring:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			holding = true
			_walk_to(get_global_mouse_position())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			right_click(get_global_mouse_position())


## Stops walking (a long press on a touch screen undoes the tap that began it).
func stop_moving() -> void:
	holding = false
	moving = false
	target = position


## A right click at world point p: casts the armed power, or else acts on what is there (see _try_attack).
func right_click(p: Vector2) -> void:
	if armed_power != "":
		world.cast_power(armed_power, p)
	else:
		_try_attack(p)


func _walk_to(p: Vector2) -> void:
	_cancel_attack()
	_set_target(p)


func _set_target(p: Vector2) -> void:
	target = p
	moving = true
	target_set.emit(p)


func _try_attack(p: Vector2) -> void:
	if inventory == null:
		return
	var shard := _target_at(p, ["shards"]) # right-clicking a shard takes it
	if shard != null:
		_cancel_attack()
		shard_target = shard
		_set_target(shard.position + Vector2(0, 24))
		return
	var own_chest := _target_at(p, ["player_chests"]) # right-clicking their own chest takes it apart
	if own_chest != null:
		_cancel_attack()
		chest_target = own_chest
		var away := position - own_chest.position
		_set_target(own_chest.position + (away.normalized() if away.length() > 0.001 else Vector2.DOWN) * STAND_DIST)
		return
	var site := _find_site(p) # right-clicking a building site helps build it
	if site != null:
		_cancel_attack()
		build_target = site
		_approach_build()
		return
	var drop := _target_at(p, ["drops"]) # right-clicking an item picks it up
	if drop != null:
		_cancel_attack()
		pickup_target = drop
		_set_target(drop.position)
		return
	var tool: String = inventory.selected_item() # "" when the slot is empty
	var data: Resource = Data.item(tool) if tool != "" else null
	if data != null and data.food != "":
		var animal := _target_at(p, ["animals"])
		if animal != null and (animal.diet == data.food or (data.heal > 0 and animal.is_in_group("folk"))): # food it eats: feed it instead of fighting
			feeding = true
			attack_target = animal
			attack_tool = tool
			chop_t = 0.0
			hit_done = false
			_approach_attack_target()
			return
	feeding = false
	var found: Node2D = null
	if data != null and TOOL_TARGETS.has(data.tool_kind):
		found = _target_at(p, TOOL_TARGETS[data.tool_kind])
	if found == null and data != null and data.tool_kind != "" and data.tool_kind != "sword":
		found = _target_at(p, FORAGE_GROUPS)
	if found == null:
		found = _target_at(p, ["animals", "graves", "buildings"]) # fight bare-handed (graves can be destroyed too)
	if found == null:
		if data != null and data.plants != "": # free ground: plant the seed / berry / vegetable
			_try_plant(p)
		return
	attack_target = found
	attack_tool = tool
	chop_t = 0.0
	hit_done = false
	_approach_attack_target()


## Right-click free ground with an acorn selected: walk up, plant a sprout, use up the acorn.
func _try_plant(p: Vector2) -> void:
	if world == null or not world.can_plant_at(p, inventory.selected_item()):
		return
	_cancel_attack()
	planting = true
	plant_pos = p
	plant_t = 0.0
	if position.distance_to(p) > PLANT_REACH:
		_approach_plant_spot()


func _holding_seed() -> bool:
	var item: String = inventory.selected_item()
	return item != "" and Data.item(item).plants != ""


func _approach_plant_spot() -> void:
	var away := position - plant_pos
	var dir := away.normalized() if away.length() > 0.001 else Vector2.DOWN
	_set_target(plant_pos + dir * STAND_DIST)


## Bow down for PLANT_TIME seconds, then plant (if the spot is still free) and use up one acorn.
func _do_plant(delta: float) -> void:
	plant_t += delta
	var k := clampf(plant_t / PLANT_TIME, 0.0, 1.0)
	var dir := 1.0 if plant_pos.x >= position.x else -1.0
	sprite.rotation = dir * sin(k * PI) * deg_to_rad(16.0)
	if k >= 1.0:
		planting = false
		if _holding_seed() and world.plant_seed(inventory.selected_item(), plant_pos):
			inventory.consume_selected()


func _approach_attack_target() -> void:
	var away := position - attack_target.position
	var dir := away.normalized() if away.length() > 0.001 else Vector2.DOWN
	_set_target(attack_target.position + dir * STAND_DIST)


func _cancel_attack() -> void:
	build_target = null
	pickup_target = null
	chest_target = null
	shard_target = null
	feeding = false
	planting = false
	attack_target = null
	chop_t = 0.0
	hit_done = false


## The frontmost thing from `group` (trees or boulders) under the point, or null.
func _target_at(p: Vector2, groups: Array) -> Node2D:
	var best: Node2D = null
	for group in groups:
		for t in get_tree().get_nodes_in_group(group):
			if not t.contains_point(p): # also false for cleared stumps / broken boulders
				continue
			if best == null or t.position.y > best.position.y:
				best = t
	return best


## The unfinished building under the point, if any.
func _find_site(p: Vector2) -> Node2D:
	for b in get_tree().get_nodes_in_group("buildings"):
		if b.has_method("is_built") and not b.is_built() and b.contains_point(p):
			return b
	return null


func _approach_build() -> void:
	var away := position - build_target.position
	var dir := away.normalized() if away.length() > 0.001 else Vector2.DOWN
	_set_target(build_target.position + dir * BUILD_STAND)


## Works on the site this frame: its village warms up to the player meanwhile.
func _help_build(delta: float) -> void:
	build_target.add_work(delta)
	world.relations.improve(build_target.village, delta * 3.0)
	sprite.rotation = sin(Time.get_ticks_msec() * 0.02) * 0.15
	if build_target.is_built():
		_cancel_attack()


## Whether the item in hand is food of this kind ("plant", "meat"): animals don't fear someone offering it.
func offers_food(diet: String) -> bool:
	var item: String = inventory.selected_item() if inventory != null else ""
	return item != "" and Data.item(item).food == diet


## An animal bit the player: loses a hit point (no knockback). At 0 the player wakes up again at the spawn point with full health.
func take_hit(from: Vector2, damage := 1, attacker: Node2D = null) -> void:
	if dead:
		return
	for w in get_tree().get_nodes_in_group("wolves"):
		w.defend(self, attacker) # friendly wolves go after whoever hit the player
	hp -= damage
	since_hit = 0.0
	regen_t = 0.0
	if hp <= 0:
		hp = 0
		dead = true
		holding = false
		_cancel_attack()
		target = position
		moving = false
		remove_from_group("living") # animals leave a dead player alone
		sprite.modulate = Color(0.5, 0.5, 0.55)
		sprite.rotation = deg_to_rad(90.0)
		health_changed.emit()
		died.emit()
		return
	health_changed.emit()
	sprite.modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)


## Eating restores health (up to MAX_HP).
func heal(n: int) -> void:
	if dead:
		return
	hp = mini(MAX_HP, hp + n)
	health_changed.emit()
	sprite.modulate = Color(0.6, 1.0, 0.6)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.3)


## Not in the world yet (the start menu is up): invisible, untouchable, until respawn().
func wait_for_spawn() -> void:
	dead = true
	visible = false
	remove_from_group("living")


## Back at the shrine with full health (the death menu's Respawn button).
func respawn() -> void:
	dead = false
	visible = true
	hp = MAX_HP
	since_hit = 0.0
	position = spawn_point
	target = position
	moving = false
	sprite.rotation = 0.0
	sprite.modulate = Color.WHITE
	add_to_group("living")
	sprite.modulate = Color(1, 1, 1, 0) # fades in with the spawn effect
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.6)
	health_changed.emit()
	spawned.emit()


## Items are only picked up by right-clicking them: the player walks to the clicked item and takes it. (Items the
## player dropped become free for villagers and goblins once the player has walked away from them.)
func _pick_up_drops(_delta: float) -> void:
	for d in get_tree().get_nodes_in_group("drops"):
		if not d.armed and position.distance_to(d.position) > MAGNET_RANGE + 10.0:
			d.armed = true
	if pickup_target == null:
		return
	if not is_instance_valid(pickup_target) or not pickup_target.is_in_group("drops") or not inventory.can_add(pickup_target.item):
		pickup_target = null # gone, or the bag is full: the item stays where it is
		return
	if position.distance_to(pickup_target.position) < PICKUP_RANGE and pickup_target.can_pick():
		pickup_target.count = inventory.add_stack(pickup_target.item, pickup_target.count) # leftovers stay if the bag fills
		if pickup_target.count <= 0:
			pickup_target.remove_from_group("drops")
			pickup_target.queue_free()
		pickup_target = null


## Snappy chop: a quick wind-up away from the tree, a fast strike into it (the hit lands at
## CHOP_HIT_AT), then a recovery. Returns -1..1 (1 = fully leaning into the tree).
func _swing_angle(k: float) -> float:
	if k < CHOP_WINDUP:
		return lerpf(0.0, -0.35, ease(k / CHOP_WINDUP, 0.4))
	if k < CHOP_HIT_AT:
		return lerpf(-0.35, 1.0, ease((k - CHOP_WINDUP) / (CHOP_HIT_AT - CHOP_WINDUP), 2.5))
	return lerpf(1.0, 0.0, ease((k - CHOP_HIT_AT) / (1.0 - CHOP_HIT_AT), 0.5))


func _chop(delta: float) -> void:
	var dir := 1.0 if attack_target.position.x >= position.x else -1.0
	chop_t += delta
	var k := clampf(chop_t / CHOP_INTERVAL, 0.0, 1.0)
	sprite.rotation = dir * _swing_angle(k) * CHOP_LEAN
	if not hit_done and k >= CHOP_HIT_AT:
		hit_done = true
		if feeding:
			attack_target.feed(self)
			inventory.consume_selected()
			_cancel_attack()
			return
		if attack_target.has_method("attacked_by"):
			attack_target.attacked_by(self) # animals fight back
		var done: bool = attack_target.hit() # felled a tree or cleared a stump: done
		if attack_tool == "sword": # a sword does SWORD_DAMAGE hits' worth of damage per swing
			for i in SWORD_DAMAGE - 1:
				if done or not is_instance_valid(attack_target):
					break
				done = attack_target.hit()
		if done:
			_cancel_attack()
			return
	if k >= 1.0:
		chop_t = 0.0
		hit_done = false


func _process(delta: float) -> void:
	if dead:
		return
	if shard_target != null:
		if not is_instance_valid(shard_target) or shard_target.cleared:
			shard_target = null
		elif position.distance_to(shard_target.position) < 50.0:
			var power: String = shard_target.collect()
			shard_target = null
			powers[power] = true
			power_gained.emit(power)
	if chest_target != null:
		if not is_instance_valid(chest_target):
			chest_target = null
		elif position.distance_to(chest_target.position) < 60.0:
			disassemble_chest.emit(chest_target)
			chest_target = null
	if hp < MAX_HP:
		since_hit += delta
		if since_hit >= REGEN_DELAY:
			regen_t += delta
			if regen_t >= REGEN_EVERY:
				regen_t = 0.0
				hp += 1
				health_changed.emit()
	# Held button: follow the cursor, even while the camera scrolls under a still mouse.
	if holding:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not exploring:
			_walk_to(get_global_mouse_position())
		else:
			holding = false

	# Keep working only while the right tool stays selected and the target still exists.
	if attack_target != null and (not is_instance_valid(attack_target) or attack_target.cleared
			or inventory.selected_item() != attack_tool):
		_cancel_attack()

	if moving:
		var aim := pather.waypoint(position, target, delta) # (straight at it, or around the water)
		var to := aim - position
		var step := SPEED * delta
		var before := position
		if to.length() <= step:
			position = Terrain.step(before, aim)
			if aim == target:
				moving = false
		else:
			position = Terrain.step(before, before + to.normalized() * step) # (can't walk into water)
		if position.distance_squared_to(before) < 0.0001:
			moving = false # blocked (no way round the water): stops
	position = position.clamp(world_rect.position, world_rect.end)
	_pick_up_drops(delta)

	if build_target != null and (not is_instance_valid(build_target) or build_target.cleared or build_target.is_built()):
		build_target = null
	if build_target != null and not moving:
		if position.distance_to(build_target.position) <= BUILD_REACH:
			_help_build(delta)
			return
		_approach_build() # got pushed away; walk back

	if planting and not _holding_seed():
		planting = false # switched items
	if planting and not moving:
		if position.distance_to(plant_pos) <= PLANT_REACH:
			_do_plant(delta)
			return
		_approach_plant_spot() # got pushed away; walk back

	if attack_target != null and not moving:
		if position.distance_to(attack_target.position) <= REACH:
			_chop(delta)
			return
		_approach_attack_target() # got pushed away; walk back

	if moving:
		phase += delta * SWAY_SPEED
		sprite.rotation = sin(phase) * SWAY_ANGLE
	else:
		phase = 0.0
		sprite.rotation = lerp_angle(sprite.rotation, 0.0, minf(1.0, delta * 15.0))

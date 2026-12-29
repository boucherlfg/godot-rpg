extends Node2D
## A large world (400 x 400 tiles) full of trees, with a camera that follows the player.

const ChestPanel := preload("res://chest_panel.gd")
const TILE_PX := 64 # one grass tile (16px art at 4x)
const WORLD_TILES := 400
const WORLD_SIZE := Vector2(WORLD_TILES * TILE_PX, WORLD_TILES * TILE_PX)

const TREE_SCALE := 2.0
const TREE_H := 40
const TREE_COUNT := 4500 # scattered over the whole world
const TREE_SPACING := 56.0 # minimum distance between trees
const SPAWN_CLEAR := 140.0
# Procedural placement rule: dens, shards and villages (starting ones and the ones scouts found) are never placed closer
# than this to the player's spawn point (the shrine).
const SPAWN_SAFE_DIST := 1000.0
const VILLAGE_DEN_DIST := 900.0 # the starting villages are not settled this close to a wolf den (dens and rocks both like the high ground)

# New sprouts appear at random spots every SPROUT_MIN-SPROUT_MAX seconds, up to MAX_TREES tree spots.
const SPROUT_MIN := 60.0
const SPROUT_MAX := 120.0
const MAX_TREES := 6000
const SPROUT_PLAYER_CLEAR := 80.0 # don't plant right on top of the player (sprouts and boulders)

# Boulders: BOULDER_COUNT at the start, then a new one every BOULDER_SPAWN_MIN-MAX seconds up to MAX_BOULDERS.
const BOULDER_COUNT := 900
const MAX_BOULDERS := 1800
const BOULDER_SPAWN_MIN := 60.0
const BOULDER_SPAWN_MAX := 120.0
const BOULDER_SPACING := 64.0 # minimum distance from any other tree or boulder
const DROP_REACH := 90.0 # farthest a dragged-out stack lands from the player
const DROPPED_LIFETIME_MIN := 30.0 # seconds before an item the player dropped disappears
const DROPPED_LIFETIME_MAX := 60.0
const CELL := 64.0 # spatial hash cell size (>= every spacing above)

# Wild vegetable plants (from the farmin project): they grow in 3 stages (see plant.gd), and you
# forage a ripe one for its vegetable. farmin has 24 on a small map; this world is much bigger.
const WILD_START := 600 # at the start, in random growth stages
const MAX_WILD := 1200 # on the map at once
const WILD_SPAWN_MIN := 15.0 # seconds between new wild plants
const WILD_SPAWN_MAX := 35.0
const WILD_SPACING := 48.0 # minimum distance from any other tree, boulder or plant
const PLANT_SCALE := 3.0

# Bushes: young bush -> bush -> berry bush (see bush.gd).
const BUSH_START := 1200
const MAX_BUSHES := 2400
const BUSH_SPAWN_MIN := 60.0 # seconds between new young bushes
const BUSH_SPAWN_MAX := 120.0
const BUSH_SPACING := 48.0
# Burrows spawn rabbits (see burrow.gd). Burrows are only placed at the start of the game.
const BURROW_COUNT := 200
const BURROW_SPACING := 80.0
const BURROW_SCALE := 2.0
const RABBIT_SCALE := 2.0
# Dens spawn wolves (see den.gd). Dens are only placed at the start of the game.
const DEN_COUNT := 80
const DEN_SPACING := 160.0
const DEN_SCALE := 2.0
const WOLF_SCALE := 2.0
# Bones lying around turn into graves (see drop.gd), which spawn skeletons (see grave.gd).
const MAX_GRAVES := 60
const GRAVE_SCALE := 3.0
const GRAVE_GRID := 64.0 # graves are placed on this grid when there is room
const GRAVE_CLUSTER := 6 # at most this many graves within GRAVE_RADIUS of each other
const GRAVE_RADIUS := 220.0
const SHRINE_SCALE := 3.0
const SHRINE_OFFSET := Vector2(0, -130) # from the world centre (where the player starts)
const SKELETON_SCALE := 3.0
const GOLEM_SCALE := 3.5
const SHARD_SCALE := 3.0
const SHARD_POWERS := ["time", "sight", "creation", "life"] # one shard each (see POWER_TEXT)
const SHARD_DIST_MIN := 1800.0 # from the shrine
const SHARD_DIST_MAX := 9000.0
const SHARD_SPACING := 1500.0 # from each other and from the starting villages
const GOLEMS_PER_SHARD := 3
const SHARD_CLEAR := 170.0 # nothing grows this close to a shard
const BUSH_SCALE := 2.0 # 32x24 art, same pixel size as the trees
# Villagers (see villager.gd) build houses and farms; what each species needs and costs is in data/props/<species>.tres.
const MAX_VILLAGERS := 14 # per village
# A village with SCOUT_POP people sends SCOUT_PARTY of them to scout the map. Scouts attack the villages they find;
# the survivors found a new village after PARTY_TIME seconds. A village sends the next party SCOUT_COOLDOWN later.
const DEFEND_RADIUS := 1000.0 # members of a village this close to an attack come to its defence
const SLOW_TICK := 0.4 # seconds between two updates of everything in the group "slow" (growing trees, bushes, plants; burrows, dens)
const NECRO_CHANCE := 0.10 # chance that a newly founded village has a necromancer
const DRUID_CHANCE := 0.10 # ...and that it has a druid
const MAX_TREANTS := 30 # druids stop waking trees up at this many
# The power of Life: seconds a cast takes by size of the creature, and how many of each (alive, spawned by the player) are
# allowed. Over a limit, the oldest one of that kind fades away. The world's own limits do not apply to them.
# The power of Creation: seconds a prop takes to appear (by size). Growing an immature thing takes a second.
const PROP_TIME := {"plant": 1.0, "bush": 1.0, "berry_bush": 1.0, "grave": 1.5, "tree": 2.0, "boulder": 2.0}
const LIFE_TIME := {"rabbit": 1.0, "skeleton": 1.5, "goblin": 1.5, "wolf": 2.0, "villager": 2.0, "treant": 3.0, "golem": 3.0}
const LIFE_CAPS := {"rabbit": 30, "skeleton": 15, "goblin": 15, "wolf": 15, "villager": 15, "treant": 10, "golem": 8}
const LIFE_TOTAL_CAP := 100 # and over this many in all, the oldest of any kind fades away
const SCOUT_POP := 10
const SCOUT_PARTY := 5
const SCOUT_SPACING := 160.0 # radius of the ring the scouts spread out on
const PARTY_TIME := 120.0
const SCOUT_COOLDOWN := 240.0
const VILLAGER_SCALE := 2.0
const HOUSE_SCALE := 3.0
const MOVE_IN_MIN := 90.0 # seconds between newcomers (while there is room in the homes)
const MOVE_IN_MAX := 150.0

const Terrain := preload("res://terrain.gd")
const TreantScript := preload("res://treant.gd")
const ShardScript := preload("res://shard.gd")
const GolemScript := preload("res://golem.gd")
const TreeScript := preload("res://tree.gd")
const BoulderScript := preload("res://boulder.gd")
const BushScript := preload("res://bush.gd")
const BurrowScript := preload("res://burrow.gd")
const RabbitScript := preload("res://rabbit.gd")
const DenScript := preload("res://den.gd")
const WolfScript := preload("res://wolf.gd")
const ShrineScript := preload("res://shrine.gd")
const GraveScript := preload("res://grave.gd")
const SkeletonScript := preload("res://skeleton.gd")
const PlantScript := preload("res://plant.gd")
const DropScript := preload("res://drop.gd")
const VillagerScript := preload("res://villager.gd")
const HouseScript := preload("res://house.gd")
const FarmScript := preload("res://farm.gd")
const ChestScript := preload("res://chest.gd")

# Trees shed leaves, branches, berries or acorns within 1 m (= one 64px tile) every 60-120 s.
const METER := 64.0
const SHED_RADIUS := 1.0 * METER
const SHED_MIN := 60.0
const SHED_MAX := 120.0
const SHED_ACTIVE_RANGE := 650.0 # only trees about this close to the player shed (keeps the world tidy)
const SHED_LIFETIME := 45.0 # shed items vanish after this long
const SHED_DROP_CAP := 150 # max shed items lying around at once
const SHED_CHECK_EVERY := 0.25
const Data := preload("res://data/data.gd")

var inventory: Node
var crafting: Node
var cam: Camera2D
var speed_panel: Control # the time buttons: unlocked by the shard of time
var chest_panel: Control
var explore_btn: Control
var long_press: Control # touch: hold a finger still to right click
var creation_btn: Control # arms the power of Creation (grow what is immature, or place a prop)
var creation_panel: Control # what it does: grow, or which prop to place
var life_btn: Control # arms the power of Life
var life_panel: Control # the list of creatures it can spawn
var life_busy := false # a Life cast is under way
var spawned: Array = [] # what the player spawned with Life, oldest first: {"node", "species"}
var creation_busy := false # a cast is under way
var hud_group: Control # the HUD: hidden while the player is dead or has not spawned yet
var relations: Node # how villagers and goblins feel about the player
var clock := 0.0
var slow_acc := 0.0
var shed_check_left := 0.0
var sprout_left := randf_range(SPROUT_MIN, SPROUT_MAX)
var boulder_left := randf_range(BOULDER_SPAWN_MIN, BOULDER_SPAWN_MAX)
var bush_left := randf_range(BUSH_SPAWN_MIN, BUSH_SPAWN_MAX)
var wild_left := randf_range(WILD_SPAWN_MIN, WILD_SPAWN_MAX)
var next_village := 0
var village_species := {} # village id -> species ("villager" / "goblin")
var move_in_left := {} # village id -> seconds until the next newcomer
var scout_cd := {} # village id -> seconds until it may send scouts again
var scout_check_left := 5.0
var parties := {} # party id -> {"village", "species", "left", "alerted", "dest", "members"}
var next_party := 0
var occupied := {} # spatial hash: Vector2i cell -> Array of reserved spots (trees and boulders)
var player: Node2D
var marker_pos := Vector2.ZERO
var marker_time := 0.0


func _ready() -> void:
	y_sort_enabled = true # trees and player overlap correctly by depth
	Terrain.generate(WORLD_TILES, TILE_PX, WORLD_SIZE / 2.0 + SHRINE_OFFSET + preload("res://shrine.gd").RESPAWN_OFFSET) # the ground: grass, dirt, gravel, sand, water
	add_child(preload("res://terrain_view.gd").new())
	inventory = preload("res://inventory.gd").new()
	add_child(inventory)
	relations = preload("res://relations.gd").new()
	add_child(relations)
	crafting = preload("res://crafting.gd").new()
	crafting.inventory = inventory
	add_child(crafting)

	player = $Player
	player.position = WORLD_SIZE / 2.0
	player.inventory = inventory
	player.world = self
	var shrine := _add_shrine(WORLD_SIZE / 2.0 + SHRINE_OFFSET)
	player.spawn_point = shrine.respawn_point()
	player.position = player.spawn_point # the camera starts at the shrine; the player appears when Spawn is pressed
	player.wait_for_spawn()
	player.world_rect = Rect2(Vector2.ZERO, WORLD_SIZE).grow(-16.0)
	player.target_set.connect(_on_target_set)
	player.died.connect(relations.reset) # dying clears every grudge
	player.spawned.connect(func(): _spawn_vfx(player.position))
	_add_camera(player)

	var layer := CanvasLayer.new()
	hud_group = Control.new() # everything the player sees while playing; hidden while dead or before Spawn
	hud_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud_group)
	hud_group.visible = not player.dead # hidden until Spawn is pressed...
	player.health_changed.connect(func(): hud_group.visible = not player.dead) # ...and again whenever the player is dead
	var hud: Control = preload("res://hud.gd").new()
	hud.inventory = inventory
	hud_group.add_child(hud)
	var craft_panel: Control = preload("res://crafting_panel.gd").new()
	craft_panel.crafting = crafting
	craft_panel.inventory = inventory
	craft_panel.hud = hud
	hud_group.add_child(craft_panel) # after the hud: it positions itself from the bar
	chest_panel = ChestPanel.new()
	chest_panel.inventory = inventory
	chest_panel.player = player
	hud_group.add_child(chest_panel)
	player.disassemble_chest.connect(_disassemble_chest)
	var health_hud: Control = preload("res://health_hud.gd").new()
	health_hud.player = player
	hud_group.add_child(health_hud)
	speed_panel = preload("res://speed_panel.gd").new()
	hud_group.add_child(speed_panel)
	explore_btn = preload("res://explore_button.gd").new()
	explore_btn.toggled.connect(_set_explore)
	hud_group.add_child(explore_btn)
	creation_btn = preload("res://power_button.gd").new()
	creation_btn.power = "creation"
	creation_btn.toggled.connect(func(power, on):
		creation_panel.visible = on
		if on:
			life_btn.set_on(false) # (one power is armed at a time)
			player.armed_power = power
		elif player.armed_power == power:
			player.armed_power = "")
	hud_group.add_child(creation_btn)
	creation_panel = preload("res://creation_panel.gd").new()
	creation_panel.world = self
	hud_group.add_child(creation_panel)
	life_btn = preload("res://power_button.gd").new()
	life_btn.power = "life"
	life_btn.slot = 2
	life_btn.toggled.connect(func(power, on):
		life_panel.visible = on
		if on:
			creation_btn.set_on(false)
			player.armed_power = power
		elif player.armed_power == power:
			player.armed_power = "")
	hud_group.add_child(life_btn)
	life_panel = preload("res://life_panel.gd").new()
	life_panel.world = self
	hud_group.add_child(life_panel)
	player.health_changed.connect(func():
		if player.dead:
			explore_btn.set_on(false)
			creation_btn.set_on(false)
			life_btn.set_on(false))
	player.power_gained.connect(_on_power_gained)
	_apply_powers()
	hud.drop_requested.connect(_on_inventory_drop)
	hud.eat_requested.connect(_on_eat_requested)
	var death_menu: Control = preload("res://death_menu.gd").new()
	death_menu.player = player
	layer.add_child(death_menu)
	var tip: Control = preload("res://tooltip.gd").new()
	tip.world = self
	tip.hud = hud
	tip.inventory = inventory
	tip.panel = craft_panel
	layer.add_child(tip) # after the hud, so it draws on top
	var start_menu: Control = preload("res://start_menu.gd").new()
	start_menu.spawned.connect(player.respawn) # the player appears at the shrine
	layer.add_child(start_menu) # on top of everything: the world waits for Spawn
	layer.add_child(preload("res://fps_label.gd").new()) # debug readout, always visible
	long_press = preload("res://long_press.gd").new() # on touch screens a long press is the right click
	long_press.fired.connect(func(_p): player.stop_moving())
	layer.add_child(long_press)
	add_child(layer)

	_spawn_trees(player.position)
	_spawn_folk(player.position)
	_spawn_shards(player.position)


func _add_camera(player: Node2D) -> void:
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(WORLD_SIZE.x)
	cam.limit_bottom = int(WORLD_SIZE.y)
	player.add_child(cam)
	cam.reset_smoothing()


## Explore mode: the camera detaches from the player; drag pans, scroll zooms. Turning it off recenters.
func _set_explore(on: bool) -> void:
	player.exploring = on
	if on:
		Engine.set_meta("exploring", true)
		var at := cam.get_screen_center_position()
		cam.top_level = true
		cam.global_position = at
		cam.position_smoothing_enabled = false
	else:
		Engine.remove_meta("exploring")
		cam.top_level = false
		cam.position = Vector2.ZERO
		cam.zoom = Vector2.ONE
		cam.position_smoothing_enabled = true
		cam.reset_smoothing()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and _power_key(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and (creation_btn.on or life_btn.on):
		creation_btn.set_on(false) # Esc puts the armed power away
		life_btn.set_on(false)
		return
	if not player.exploring:
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		cam.global_position -= event.relative / cam.zoom
	elif event is InputEventMouseButton and event.pressed:
		var f := 1.0
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			f = 1.15
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			f = 1.0 / 1.15
		if f != 1.0:
			var z := clampf(cam.zoom.x * f, 0.2, 3.0)
			cam.zoom = Vector2(z, z)


## What the player can do depends on the shards they took: time (freeze / play / fast forward) and sight (explore).
func _apply_powers() -> void:
	speed_panel.visible = player.powers.has("time")
	explore_btn.visible = player.powers.has("sight")
	if not explore_btn.visible:
		explore_btn.set_on(false)
	creation_btn.visible = player.powers.has("creation")
	if not creation_btn.visible:
		creation_btn.set_on(false)
	life_btn.visible = player.powers.has("life")
	if not life_btn.visible:
		life_btn.set_on(false)


const POWER_TEXT := {"time": "You regained the power over Time", "sight": "You regained the power of Sight", "creation": "You regained the power of Creation", "life": "You regained the power of Life"}


func _on_power_gained(power: String) -> void:
	_apply_powers()
	_spawn_vfx(player.position)
	_toast(POWER_TEXT[power])


## A line of text in the upper middle of the screen that fades away.
func _toast(text: String) -> void:
	var toast := Label.new()
	toast.text = text
	toast.add_theme_font_size_override("font_size", 28)
	toast.add_theme_color_override("font_color", Color("ffd54f"))
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	toast.add_theme_constant_override("outline_size", 6)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 120.0
	toast.size.x = 800.0
	toast.position.x = (get_viewport_rect().size.x - 800.0) / 2.0
	hud_group.add_child(toast)
	var tw := toast.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(toast, "modulate:a", 0.0, 1.5)
	tw.tween_callback(toast.queue_free)


## Cheat (F8): every power at once, without finding the shards.
func unlock_all_powers() -> void:
	for power in SHARD_POWERS:
		player.powers[power] = true
	_apply_powers()
	_toast("All powers unlocked (cheat)")


## Keyboard shortcuts for the powers (once unlocked) and the cheat. Returns whether the key was used.
##   E: explore mode (Sight)   G: Creation   L: Life   F8: unlock every power.   Time has no key: its buttons are always there.
func _power_key(key: int) -> bool:
	if key == KEY_F8:
		unlock_all_powers()
		return true
	if player.dead or not hud_group.visible:
		return false
	match key:
		KEY_E:
			if explore_btn.visible:
				explore_btn.set_on(not explore_btn.on)
				return true
		KEY_G:
			if creation_btn.visible:
				creation_btn.set_on(not creation_btn.on)
				return true
		KEY_L:
			if life_btn.visible:
				life_btn.set_on(not life_btn.on)
				return true
	return false


# --- powers ---------------------------------------------------------------------------------------

## The power `power` (armed with its button) is cast at world point p.
func cast_power(power: String, p: Vector2) -> void:
	match power:
		"creation":
			_cast_creation(p)
		"life":
			_cast_life(p)


## Creation: with nothing chosen in the list, whatever is immature at p grows up (see _cast_creation_grow); with a prop
## chosen, the prop appears at p after its time, if p is a legal spot. One cast at a time.
func _cast_creation(p: Vector2) -> void:
	if creation_busy:
		return
	var kind: String = creation_panel.choice
	if kind == "":
		_cast_creation_grow(p)
		return
	if not prop_legal(kind, p):
		return
	creation_busy = true
	var vfx := preload("res://growth_vfx.gd").new()
	vfx.position = p
	vfx.duration = PROP_TIME[kind]
	add_child(vfx)
	vfx.finished.connect(func():
		creation_busy = false
		if prop_legal(kind, p): # (nothing else took the spot meanwhile)
			place_prop(kind, p))


## Whether a prop of this kind may be placed at p: the terrain it needs, room around it and inside the world.
func prop_legal(kind: String, p: Vector2) -> bool:
	var rule: String = {"tree": "grows", "bush": "grows", "berry_bush": "grows", "plant": "grows", "boulder": "rock", "grave": "other"}[kind]
	var spacing: float = {"tree": TREE_SPACING, "boulder": BOULDER_SPACING, "bush": BUSH_SPACING, "berry_bush": BUSH_SPACING, "plant": WILD_SPACING, "grave": 40.0}[kind]
	if not Rect2(40, 90, WORLD_SIZE.x - 80, WORLD_SIZE.y - 110).has_point(p) or not Terrain.allows(rule, p):
		return false
	if kind == "grave":
		return grave_room(p) and grave_room(_grave_spot(p))
	return _is_free(p, spacing)


## Puts a finished prop at p (a mature tree, a ripe plant, a berry bush...). Returns it, or null if the spot is not legal.
func place_prop(kind: String, p: Vector2) -> Node2D:
	if not prop_legal(kind, p):
		return null
	if kind == "grave":
		return _add_grave(_grave_spot(p), true)
	_reserve(p)
	match kind:
		"tree":
			return _add_tree(p)
		"boulder":
			return _add_boulder(p)
		"bush":
			return _add_bush(p, BushScript.Stage.BUSH)
		"berry_bush":
			return _add_bush(p, BushScript.Stage.BERRY)
		"plant":
			return _add_plant(p, PlantScript.pick_random_veg(), PlantScript.RIPE_STAGE)
	return null


## Growing: whatever grows at p (a tree, a stump, a bush, a plant, a crop in a field) is fully grown one second later,
## wherever the player can see it. Only one cast at a time: the second it takes is the cost.
func _cast_creation_grow(p: Vector2) -> void:
	if creation_busy:
		return
	var best: Node2D = null
	for group in ["trees", "bushes", "plants"]:
		for n in get_tree().get_nodes_in_group(group):
			if n.hover_contains(p) and n.can_grow() and (best == null or n.position.y > best.position.y):
				best = n
	if best == null:
		return
	creation_busy = true
	grow_with_vfx(best, false, func(): creation_busy = false)


## The power of Growth works on `target`: the vfx plays for a second, then it grows (or, with `awaken`, a mature tree wakes
## up as a treant). `done` is called when the second is up.
func grow_with_vfx(target: Node2D, awaken := false, done := Callable()) -> void:
	var vfx := preload("res://growth_vfx.gd").new()
	vfx.position = target.position
	add_child(vfx)
	vfx.finished.connect(func():
		if is_instance_valid(target):
			if awaken:
				awaken_tree(target)
			elif target.can_grow():
				target.grow_now()
		if done.is_valid():
			done.call())


## A mature tree comes alive: it is replaced by a treant that walks around where the tree stood. Returns the treant.
func awaken_tree(tree: Node2D) -> Node2D:
	if not tree.is_mature_tree() or get_tree().get_nodes_in_group("treants").size() >= MAX_TREANTS:
		return null
	var treant := _make_treant_at(tree.position)
	_unreserve(tree.position)
	for g in ["trees", "slow"]:
		tree.remove_from_group(g)
	tree.queue_free()
	return treant


## A home for a treant, skeleton or golem that has no grave, shard or tree: an invisible marker that goes away with it.
func _marker_for(creature: Node2D, at: Vector2) -> Node2D:
	var spot := Node2D.new()
	spot.position = at
	add_child(spot)
	creature.tree_exited.connect(func(): if is_instance_valid(spot): spot.queue_free())
	return spot


## A treant standing at `at`, walking around there and guarding the trees near it.
func _make_treant_at(at: Vector2) -> Node2D:
	var treant := TreantScript.new()
	treant.home = _marker_for(treant, at)
	treant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	treant.scale = Vector2(TREE_SCALE, TREE_SCALE)
	treant.position = at
	treant.died.connect(_on_animal_died)
	add_child(treant)
	return treant


## A skeleton with no grave: it guards the spot where it appeared.
func _make_skeleton_at(at: Vector2) -> Node2D:
	var skeleton := SkeletonScript.new()
	skeleton.home = _marker_for(skeleton, at)
	skeleton.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skeleton.scale = Vector2(SKELETON_SCALE, SKELETON_SCALE)
	skeleton.offset = Vector2(0, -7)
	skeleton.position = at
	skeleton.died.connect(_on_animal_died)
	skeleton.buried.connect(_on_skeleton_buried)
	add_child(skeleton)
	return skeleton


## A golem with no shard: it guards the spot where it appeared.
func _make_golem_at(at: Vector2) -> Node2D:
	var golem := GolemScript.new()
	golem.home = _marker_for(golem, at)
	golem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	golem.scale = Vector2(GOLEM_SCALE, GOLEM_SCALE)
	golem.offset = Vector2(0, -7)
	golem.position = at
	golem.died.connect(_on_animal_died)
	add_child(golem)
	return golem


# --- the power of Life --------------------------------------------------------------------------------

## Life: the creature chosen in the list is spawned at p after LIFE_TIME[creature] seconds (with a vfx), anywhere on land
## the player can see. One cast at a time.
func _cast_life(p: Vector2) -> void:
	if life_busy or not Terrain.allows("other", p):
		return
	var species: String = life_panel.choice
	life_busy = true
	var vfx := preload("res://growth_vfx.gd").new()
	vfx.position = p
	vfx.duration = LIFE_TIME[species]
	vfx.main_col = Color(1.0, 0.5, 0.62)
	vfx.light_col = Color(1.0, 0.85, 0.9)
	add_child(vfx)
	vfx.finished.connect(func():
		life_busy = false
		spawn_life(species, p))


## Spawns a creature of `species` at p for the player (no world limits; the player's own limits apply). Returns it, or null.
func spawn_life(species: String, p: Vector2) -> Node2D:
	var node: Node2D = null
	match species:
		"rabbit": # a rabbit joins the nearest burrow, a wolf the nearest den: seen or not
			var burrow := _nearest_of("burrows", p)
			if burrow != null:
				node = _spawn_rabbit(burrow, p, false)
		"wolf":
			var den := _nearest_of("dens", p)
			if den != null:
				node = _spawn_wolf(den, p, false)
		"villager", "goblin": # people join the nearest village of their kind in view, else found a new one
			var village := _visible_village(species, p)
			node = _add_folk(p, species, village if village >= 0 else new_village(species), village < 0)
		"treant":
			node = _make_treant_at(p)
		"skeleton":
			node = _make_skeleton_at(p)
		"golem":
			node = _make_golem_at(p)
	if node != null:
		spawned.append({"node": node, "species": species})
		_enforce_life_limits(species)
	return node


func _nearest_of(group: String, p: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group(group):
		var d := p.distance_squared_to(n.position)
		if d < best_d:
			best_d = d
			best = n
	return best


## The village of `species` nearest to p among those in view (a member or a home on screen); -1 if there is none.
## `view` is the world rectangle that counts as in view (the screen, by default).
func _visible_village(species: String, p: Vector2, view := Rect2()) -> int:
	if view.size == Vector2.ZERO:
		view = get_viewport().get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, get_viewport_rect().size)
	var best := -1
	var best_d := INF
	var seen: Array[Node2D] = []
	for n in get_tree().get_nodes_in_group("folk"):
		seen.append(n)
	for h in get_tree().get_nodes_in_group(Data.prop(species).home_group):
		seen.append(h)
	for n in seen:
		if n.village >= 0 and village_species.get(n.village, "") == species and view.has_point(n.position):
			var d := p.distance_squared_to(n.position)
			if d < best_d:
				best_d = d
				best = n.village
	return best


## The creatures the player spawned that are still alive, oldest first (of one species, or all with "").
func life_alive(species := "") -> Array:
	spawned = spawned.filter(func(e): return is_instance_valid(e["node"]) and not e["node"].is_queued_for_deletion() and not e["node"].get("cleared"))
	return spawned.filter(func(e): return species == "" or e["species"] == species)


func life_count(species := "") -> int:
	return life_alive(species).size()


## Over the limit of its kind, or the total: the oldest spawns fade away.
func _enforce_life_limits(species: String) -> void:
	var same := life_alive(species)
	while same.size() > LIFE_CAPS[species]:
		_fade_away(same.pop_front()["node"])
	var all := life_alive()
	while all.size() > LIFE_TOTAL_CAP:
		_fade_away(all.pop_front()["node"])


## A creature leaves the world quietly (it is not killed: no drops): it fades out and is gone.
func _fade_away(node: Node2D) -> void:
	if "cleared" in node:
		node.cleared = true
	if node.has_method("_release"):
		node._release()
	for g in node.get_groups():
		if not str(g).begins_with("_"): # (the engine's own groups stay)
			node.remove_from_group(g)
	node.set_process(false)
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 0.0, 0.5)
	tw.tween_callback(node.queue_free)


func _on_tree_chopped(tree: Node2D) -> void:
	_drop_rolled(tree.position, Data.prop("tree")) # logs, branches, 0-2 acorns


func _on_stump_cleared(tree: Node2D) -> void:
	_drop_rolled(tree.position, Data.prop("stump"))


## Drops whatever the prop's data says it yields (see PropData.drops).
func _drop_rolled(at: Vector2, prop: Resource, veg := "") -> void:
	var rolled: Dictionary = prop.roll_drops()
	for item in rolled:
		_drop_items(at, veg if item == "@veg" else item, rolled[item])


func _drop_items(at: Vector2, item: String, count: int) -> void:
	for i in count:
		var drop := DropScript.new()
		drop.item = item
		drop.position = at
		add_child(drop)
		var dest := Terrain.step(at, at + Vector2(randf_range(-34, 34), randf_range(10, 32))) # (never into the water)
		var tw := drop.create_tween()
		tw.tween_property(drop, "position", dest, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The player took one of their chests apart: it is gone and everything in it lies on the floor.
func _disassemble_chest(chest: Node2D) -> void:
	if not is_instance_valid(chest) or chest.cleared:
		return
	chest.cleared = true
	chest.remove_from_group("player_chests")
	_unreserve(chest.position)
	var held: Dictionary = chest.contents()
	for item in held:
		var drop := DropScript.new()
		drop.item = item
		drop.count = held[item]
		drop.position = chest.position
		add_child(drop)
		var dest: Vector2 = Terrain.step(chest.position, chest.position + Vector2(randf_range(-40, 40), randf_range(10, 40)))
		drop.create_tween().tween_property(drop, "position", dest, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	chest.queue_free()


## An item was dragged out of the inventory: one of the stack is dropped on the ground toward where it was released
## (at most DROP_REACH from the player). It can't be picked up again until the player walks away.
func _on_inventory_drop(slot: int, screen_pos: Vector2) -> void:
	if inventory.slots[slot].is_empty():
		return
	if chest_panel.contains(screen_pos): # dragged into the open chest window
		chest_panel.deposit(slot)
		return
	for c in get_tree().get_nodes_in_group("player_chests"): # dragged onto a chest lying in the world
		if c.contains_point(get_global_mouse_position()) and c.position.distance_to(player.position) < ChestPanel.CLOSE_DIST \
				and ChestPanel.has_room(c, inventory.slots[slot]["item"]):
			c.put(inventory.slots[slot]["item"], inventory.slots[slot]["count"])
			inventory.take(slot)
			return
	var s: Dictionary = inventory.take(slot) # the whole stack goes on the floor
	var to := get_global_mouse_position() - player.position
	var dest := player.position + to.limit_length(DROP_REACH)
	if to.length() < 24.0:
		dest = player.position + Vector2(0, 28)
	dest = Terrain.step(player.position, dest) # (never into the water)
	var drop := DropScript.new()
	drop.item = s["item"]
	drop.count = s["count"]
	drop.armed = false
	drop.lifetime = randf_range(DROPPED_LIFETIME_MIN, DROPPED_LIFETIME_MAX) # it fades away if left lying
	drop.position = player.position + Vector2(0, -20)
	add_child(drop)
	var tw := drop.create_tween()
	tw.tween_property(drop, "position", dest, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The light effect where the player appears.
func _spawn_vfx(p: Vector2) -> void:
	var fx := preload("res://spawn_vfx.gd").new()
	fx.position = p
	add_child(fx)


## Right-click on an inventory slot: eats one of the food there (if it heals and the player is hurt).
func _on_eat_requested(slot: int) -> void:
	var s: Dictionary = inventory.slots[slot]
	if s.is_empty() or player.dead or player.hp >= player.MAX_HP:
		return
	var heal: int = Data.item(s["item"]).heal
	if heal <= 0:
		return
	inventory.take_one(slot)
	player.heal(heal)


func _shed_from(tree: Node2D) -> void:
	var drop := DropScript.new()
	drop.item = Data.prop("tree").pick_shed()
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

	for p in _scatter(rng, TREE_COUNT, TREE_SPACING, spawn, SPAWN_CLEAR, "grows"):
		_add_tree(p)
	for p in _scatter(rng, BOULDER_COUNT, BOULDER_SPACING, spawn, SPAWN_CLEAR, "rock"):
		_add_boulder(p)
	for p in _scatter(rng, WILD_START, WILD_SPACING, spawn, SPAWN_CLEAR, "grows"):
		_add_plant(p, PlantScript.pick_random_veg(), randi_range(0, 2)) # like farmin: random stages
	for p in _scatter(rng, BUSH_START, BUSH_SPACING, spawn, SPAWN_CLEAR, "grows"):
		_add_bush(p, BushScript.Stage.BUSH)
	for p in _scatter(rng, BURROW_COUNT, BURROW_SPACING, spawn, SPAWN_CLEAR, "burrow"):
		_add_burrow(p) # rabbits only come out later, on the burrow's timer
	for p in _scatter(rng, DEN_COUNT, DEN_SPACING, spawn, SPAWN_SAFE_DIST, "den"):
		_add_den(p) # same for wolves


## Picks `count` random world positions, each at least `spacing` from everything already
## placed (trees and boulders) and SPAWN_CLEAR from the spawn point, and reserves them.
func _scatter(rng: RandomNumberGenerator, count: int, spacing: float, spawn: Vector2, min_spawn_dist := SPAWN_CLEAR, rule := "other") -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var attempts := 0
	while spots.size() < count and attempts < count * 30:
		attempts += 1
		var p := Terrain.random_point(rule, rng) # (a random spot on terrain the rule allows)
		if p == Vector2.INF:
			break
		if p.x < 40 or p.y < 90 or p.x > WORLD_SIZE.x - 40 or p.y > WORLD_SIZE.y - 20 or p.distance_to(spawn) < min_spawn_dist or not Terrain.allows(rule, p) or not _is_free(p, spacing):
			continue
		_reserve(p)
		spots.append(p)
	return spots


func _reserve(p: Vector2) -> void:
	var c := Vector2i(p / CELL)
	occupied[c] = occupied.get(c, []) + [p]


func _unreserve(p: Vector2) -> void:
	var c := Vector2i(p / CELL)
	if occupied.has(c):
		occupied[c].erase(p)


func _is_free(p: Vector2, min_dist: float) -> bool:
	var c := Vector2i(p / CELL)
	var sq := min_dist * min_dist
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for q in occupied.get(c + Vector2i(dx, dy), []):
				if p.distance_squared_to(q) < sq:
					return false
	return true


func _random_world_point() -> Vector2:
	return Vector2(randf_range(40, WORLD_SIZE.x - 40), randf_range(90, WORLD_SIZE.y - 20))


func _add_boulder(p: Vector2) -> Node2D:
	var boulder := BoulderScript.new()
	boulder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boulder.scale = Vector2(TREE_SCALE, TREE_SCALE)
	boulder.offset = Vector2(0, -14) # rock base sits on the node origin
	boulder.position = p
	boulder.destroyed.connect(_on_boulder_destroyed)
	add_child(boulder)
	return boulder


func _on_boulder_destroyed(boulder: Node2D) -> void:
	_drop_rolled(boulder.position, Data.prop("boulder")) # rocks, flints, ores, rarely a gem
	_unreserve(boulder.position) # the spot is free again


func _add_plant(p: Vector2, veg: String, stage: int) -> Node2D:
	var plant := PlantScript.new()
	plant.setup(veg, stage)
	plant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plant.scale = Vector2(PLANT_SCALE, PLANT_SCALE)
	plant.offset = Vector2(0, -8) # 16px art, bottom edge on the node origin
	plant.position = p
	plant.foraged.connect(_on_plant_foraged)
	add_child(plant)
	return plant


func _on_plant_foraged(plant: Node2D, veg: String, count: int) -> void:
	# A ripe plant drops its vegetable directly (farmin gave seeds here); a young one gives nothing.
	_drop_items(plant.position, veg, count)
	_unreserve(plant.position)


## Plants one new wild plant (stage 0) at a random free spot, unless MAX_WILD are already out there.
func _spawn_wild_plant() -> void:
	if get_tree().get_nodes_in_group("plants").size() >= MAX_WILD:
		return
	for attempt in 40:
		var p := Terrain.random_point("grows")
		if p.distance_to(player.position) < SPROUT_PLAYER_CLEAR or not Terrain.allows("grows", p) or not _is_free(p, WILD_SPACING):
			continue
		_reserve(p)
		_add_plant(p, PlantScript.pick_random_veg(), 0)
		return


## Drops one more boulder at a random free spot, unless there are already MAX_BOULDERS.
func _spawn_boulder() -> void:
	if get_tree().get_nodes_in_group("boulders").size() >= MAX_BOULDERS:
		return
	for attempt in 150: # (boulders only come up on gravel, which is a small part of the world)
		var p := Terrain.random_point("rock")
		if p.distance_to(player.position) < SPROUT_PLAYER_CLEAR or not Terrain.allows("rock", p) or not _is_free(p, BOULDER_SPACING):
			continue
		_reserve(p)
		_add_boulder(p)
		return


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


## Whether the player may plant `item` (an acorn, berry or vegetable) at p: free ground inside the world,
## and the tree / bush cap not reached.
func can_plant_at(p: Vector2, item := "acorn") -> bool:
	var kind: String = Data.item(item).plants
	if kind == "bush":
		if get_tree().get_nodes_in_group("bushes").size() >= MAX_BUSHES:
			return false
	elif kind == "plant":
		if get_tree().get_nodes_in_group("plants").size() >= MAX_WILD:
			return false
	elif kind == "grave":
		if get_tree().get_nodes_in_group("graves").size() >= MAX_GRAVES or not grave_room(p):
			return false
	elif kind == "chest":
		pass # only needs a free spot
	elif get_tree().get_nodes_in_group("trees").size() >= MAX_TREES:
		return false
	var rule := "other" if kind == "grave" or kind == "chest" else "grows" # anything that grows needs grass
	return Rect2(40, 90, WORLD_SIZE.x - 80, WORLD_SIZE.y - 110).has_point(p) and Terrain.allows(rule, p) and _is_free(p, TREE_SPACING)


## Plants a sprout (acorn), young bush (berry), wild plant (vegetable) or buries a bone (grave) at p. Returns false if the spot is no longer free.
func plant_seed(item: String, p: Vector2) -> bool:
	if not can_plant_at(p, item):
		return false
	var kind: String = Data.item(item).plants
	if kind != "grave": # graves can be destroyed and don't take up room
		_reserve(p)
	if kind == "grave":
		_add_grave(p)
	elif kind == "chest":
		var chest := add_chest(p, -1)
		chest.setup_player()
	elif kind == "bush":
		_add_bush(p, BushScript.Stage.YOUNG)
	elif kind == "plant":
		_add_plant(p, item, 0) # the vegetable itself is the seed
	else:
		_add_tree(p).make_sprout()
	return true


func _add_burrow(p: Vector2) -> Node2D:
	var burrow := BurrowScript.new()
	burrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	burrow.scale = Vector2(BURROW_SCALE, BURROW_SCALE)
	burrow.offset = Vector2(0, -7) # 16px-tall art, bottom edge on the node origin
	burrow.position = p
	burrow.rabbit_wanted.connect(_spawn_rabbit)
	add_child(burrow)
	return burrow


## A rabbit pops out next to the burrow.
func _spawn_rabbit(burrow: Node2D, at := Vector2.INF, tracked := true) -> Node2D:
	var rabbit := RabbitScript.new()
	rabbit.home = burrow
	rabbit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rabbit.scale = Vector2(RABBIT_SCALE, RABBIT_SCALE)
	rabbit.offset = Vector2(0, -7) # 16px-tall art, feet on the node origin
	rabbit.position = at if at != Vector2.INF else burrow.position + Vector2(randf_range(-36, 36), randf_range(14, 30))
	add_child(rabbit)
	rabbit.died.connect(_on_animal_died)
	if tracked: # (rabbits the player spawned do not count against the burrow's own limit)
		burrow.rabbits.append(rabbit)
	return rabbit


## How many graves lie within GRAVE_RADIUS of p.
func grave_count(p: Vector2) -> int:
	var n := 0
	for g in get_tree().get_nodes_in_group("graves"):
		if g.position.distance_squared_to(p) < GRAVE_RADIUS * GRAVE_RADIUS:
			n += 1
	return n


## Whether another grave may be placed at p: no more than GRAVE_CLUSTER graves would be within GRAVE_RADIUS of
## each other (counting the new one).
func grave_room(p: Vector2) -> bool:
	if grave_count(p) >= GRAVE_CLUSTER:
		return false
	for g in get_tree().get_nodes_in_group("graves"): # and it must not overfill a neighbour's surroundings
		if g.position.distance_squared_to(p) < GRAVE_RADIUS * GRAVE_RADIUS and grave_count(g.position) >= GRAVE_CLUSTER:
			return false
	return true


## The grid spot nearest to p (within a cell or so) that is free of trees and other graves; p itself if none is.
func _grave_spot(p: Vector2) -> Vector2:
	var area := Rect2(40, 90, WORLD_SIZE.x - 80, WORLD_SIZE.y - 110)
	var cell := (p / GRAVE_GRID).round()
	var best := p
	var best_d := GRAVE_GRID * 1.1
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var c := (cell + Vector2(dx, dy)) * GRAVE_GRID
			var d := c.distance_to(p)
			if d >= best_d or not area.has_point(c) or not _is_free(c, 40.0) or not grave_room(c):
				continue
			var taken := false
			for g in get_tree().get_nodes_in_group("graves"):
				if g.position.distance_to(c) < GRAVE_GRID * 0.9:
					taken = true
					break
			if not taken:
				best_d = d
				best = c
	return best


## A grave appears at p (a buried bone), snapped to the grave grid when possible. `exact` skips the snapping
## (an already snapped spot).
func _add_grave(p: Vector2, exact := false) -> Node2D:
	var grave := GraveScript.new()
	grave.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grave.scale = Vector2(GRAVE_SCALE, GRAVE_SCALE)
	grave.offset = Vector2(0, -7)
	grave.position = p if exact else _grave_spot(p)
	grave.skeleton_wanted.connect(_spawn_skeleton)
	add_child(grave)
	return grave


func _spawn_skeleton(grave: Node2D) -> void:
	var skeleton := SkeletonScript.new()
	skeleton.home = grave
	skeleton.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skeleton.scale = Vector2(SKELETON_SCALE, SKELETON_SCALE)
	skeleton.offset = Vector2(0, -7)
	skeleton.position = grave.position + Vector2(randf_range(-16, 16), randf_range(14, 26))
	skeleton.died.connect(_on_animal_died)
	skeleton.buried.connect(_on_skeleton_buried)
	add_child(skeleton)
	grave.skeletons.append(skeleton)


func _add_shrine(p: Vector2) -> Node2D:
	var shrine := ShrineScript.new()
	shrine.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shrine.scale = Vector2(SHRINE_SCALE, SHRINE_SCALE)
	shrine.offset = Vector2(0, -12) # 24px-tall art, bottom edge on the node origin
	shrine.position = p
	add_child(shrine)
	return shrine


## A skeleton buried a bone at p: a grave, unless there are already MAX_GRAVES (then the bone is just gone).
func _on_skeleton_buried(p: Vector2) -> void:
	if get_tree().get_nodes_in_group("graves").size() < MAX_GRAVES and grave_room(p):
		_add_grave(p)


func _add_den(p: Vector2) -> Node2D:
	var den := DenScript.new()
	den.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	den.scale = Vector2(DEN_SCALE, DEN_SCALE)
	den.offset = Vector2(0, -7)
	den.position = p
	den.wolf_wanted.connect(_spawn_wolf)
	add_child(den)
	return den


func _spawn_wolf(den: Node2D, at := Vector2.INF, tracked := true) -> Node2D:
	var wolf := WolfScript.new()
	wolf.home = den
	wolf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wolf.scale = Vector2(WOLF_SCALE, WOLF_SCALE)
	wolf.offset = Vector2(0, -7)
	wolf.position = at if at != Vector2.INF else den.position + Vector2(randf_range(-40, 40), randf_range(16, 34))
	wolf.died.connect(_on_animal_died)
	add_child(wolf)
	if tracked:
		den.wolves.append(wolf)
	return wolf


## A rabbit or wolf was killed: it drops what its data file says (meat, bones, fur).
func _on_animal_died(animal: Node2D, prop_id: String) -> void:
	_drop_rolled(animal.position, Data.prop(prop_id))
	if animal.has_method("carried"): # a villager's belongings
		var stock: Dictionary = animal.carried()
		for item in stock:
			var n := randi_range(0, mini(stock[item], 6)) # only some of the loot is lost with them
			if n > 0:
				_drop_items(animal.position, item, n)


func _add_bush(p: Vector2, stage: int) -> Node2D:
	var bush := BushScript.new()
	bush.setup(stage)
	bush.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bush.scale = Vector2(BUSH_SCALE, BUSH_SCALE)
	bush.offset = Vector2(0, -11) # 24px-tall art, bottom edge (1px margin) on the node origin
	bush.position = p
	bush.finished.connect(_on_bush_finished)
	add_child(bush)
	return bush


func _on_bush_finished(bush: Node2D, prop_id: String) -> void:
	_drop_rolled(bush.position, Data.prop(prop_id))
	if prop_id == "bush":
		_unreserve(bush.position) # chopped down: the spot is free again


## Adds one young bush at a random free spot, unless there are already MAX_BUSHES.
func _spawn_bush() -> void:
	if get_tree().get_nodes_in_group("bushes").size() >= MAX_BUSHES:
		return
	for attempt in 40:
		var p := Terrain.random_point("grows")
		if p.distance_to(player.position) < SPROUT_PLAYER_CLEAR or not Terrain.allows("grows", p) or not _is_free(p, BUSH_SPACING):
			continue
		_reserve(p)
		_add_bush(p, BushScript.Stage.YOUNG)
		return


## Plants one sprout at a random free spot, unless the world already holds MAX_TREES tree spots
## (sprouts, young trees, trees and stumps all count; they are all on their way to being trees).
func _spawn_sprout() -> void:
	if get_tree().get_nodes_in_group("trees").size() >= MAX_TREES:
		return
	for attempt in 40:
		var p := Terrain.random_point("grows")
		if p.distance_to(player.position) < SPROUT_PLAYER_CLEAR or not Terrain.allows("grows", p) or not _is_free(p, TREE_SPACING):
			continue
		_reserve(p)
		_add_tree(p).make_sprout()
		return


## The first villagers and goblins settle far from the shrine (and from each other); how far is in their data.
func _spawn_folk(spawn: Vector2) -> void:
	var rect := Rect2(60, 120, WORLD_SIZE.x - 120, WORLD_SIZE.y - 160)
	var inner := rect.grow(-250.0)
	var taken: Array[Vector2] = []
	for species in Data.FOLK:
		var d: Resource = Data.prop(species)
		var at := WORLD_SIZE / 2.0
		var needs_rocks: bool = d.home_cost.has("rock") # (the village builds with rocks: it settles near some gravel)
		for attempt in 200:
			var reach := 1.0 + attempt / 100.0 # looks farther out if nothing suitable is found
			at = spawn + Vector2.from_angle(randf() * TAU) * randf_range(maxf(d.start_distance.x, SPAWN_SAFE_DIST), maxf(d.start_distance.y, SPAWN_SAFE_DIST)) * reach
			if inner.has_point(at) and Terrain.allows_area("other", at, Vector2(80, 80)) and Terrain.region_at(at) == Terrain.region_at(spawn) \
					and taken.all(func(t): return at.distance_to(t) > 1300.0) \
					and get_tree().get_nodes_in_group("dens").all(func(den): return den.position.distance_to(at) > VILLAGE_DEN_DIST) \
					and (not needs_rocks or Terrain.count_near(Terrain.GRAVEL, at, 700.0) >= Terrain.GRAVEL_NEAR_VILLAGE):
				break
		taken.append(at)
		var vid := new_village(species)
		for i in d.start_count:
			for attempt in 40:
				var p := at + Vector2(randf_range(-50, 50), randf_range(-50, 50))
				if rect.has_point(p) and not Terrain.is_water(p) and _is_free(p, 24.0):
					_add_folk(p, species, vid, true)
					break


## The shards of power lie far from the shrine, far from each other and from the villages, each guarded by golems.
func _spawn_shards(spawn: Vector2) -> void:
	var inner := Rect2(60, 120, WORLD_SIZE.x - 120, WORLD_SIZE.y - 160).grow(-250.0)
	var taken: Array[Vector2] = []
	for f in get_tree().get_nodes_in_group("folk"):
		taken.append(f.position)
	for power in SHARD_POWERS:
		var at := Vector2.INF
		for attempt in 200:
			var p := spawn + Vector2.from_angle(randf() * TAU) * randf_range(SHARD_DIST_MIN, SHARD_DIST_MAX)
			if inner.has_point(p) and p.distance_to(spawn) >= SPAWN_SAFE_DIST and Terrain.allows_area("other", p, Vector2(130, 130)) \
					and Terrain.region_at(p) == Terrain.region_at(spawn) and _is_free(p, 110.0) and taken.all(func(t): return p.distance_to(t) > SHARD_SPACING):
				at = p
				break
		if at == Vector2.INF:
			continue
		taken.append(at)
		_clear_around(at, SHARD_CLEAR)
		_reserve(at)
		var shard := ShardScript.new()
		shard.setup(power)
		shard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shard.scale = Vector2(SHARD_SCALE, SHARD_SCALE)
		shard.position = at
		shard.max_golems = GOLEMS_PER_SHARD
		shard.golem_wanted.connect(func(s): _add_golem(s, _golem_spot(s)))
		add_child(shard)
		var spread := randf() * TAU
		for i in GOLEMS_PER_SHARD:
			_add_golem(shard, _ring_spot(at, spread + TAU * i / GOLEMS_PER_SHARD))


## Removes the trees, boulders, bushes and plants within `radius` of p (a clearing for a shard and its golems).
func _clear_around(p: Vector2, radius: float) -> void:
	for g in ["trees", "boulders", "bushes", "plants"]:
		for n in get_tree().get_nodes_in_group(g):
			if n.position.distance_to(p) < radius:
				_unreserve(n.position)
				n.remove_from_group(g)
				n.queue_free()


## A spot on the ring around the shard where a new golem may appear (never in the water).
func _golem_spot(shard: Node2D) -> Vector2:
	return _ring_spot(shard.position, randf() * TAU)


## The spot at `angle` on the ring around a shard; if that is water, the next free angle round the ring.
func _ring_spot(center: Vector2, angle: float) -> Vector2:
	for i in 16:
		var p := center + Vector2.from_angle(angle + TAU * i / 16.0) * 85.0
		if not Terrain.is_water(p):
			return p
	return center + Vector2(0, 40)


func _add_golem(shard: Node2D, p: Vector2) -> Node2D:
	var golem := GolemScript.new()
	golem.home = shard
	golem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	golem.scale = Vector2(GOLEM_SCALE, GOLEM_SCALE)
	golem.offset = Vector2(0, -7)
	golem.position = p
	golem.died.connect(_on_animal_died)
	add_child(golem)
	shard.golems.append(golem)
	return golem


## A new village (faction) of the species; returns its id.
func new_village(species: String) -> int:
	var id := next_village
	next_village += 1
	village_species[id] = species
	scout_cd[id] = SCOUT_COOLDOWN * 0.5
	move_in_left[id] = randf_range(MOVE_IN_MIN, MOVE_IN_MAX) * Data.prop(species).move_in_scale
	return id


func _add_folk(p: Vector2, species: String, village: int, supplies := false) -> Node2D:
	var v := VillagerScript.new()
	v.setup(species, village)
	if supplies: # the first settlers may arrive with some building materials
		v.stock = Data.prop(species).start_supplies.duplicate()
	v.world = self
	v.world_rect = Rect2(Vector2.ZERO, WORLD_SIZE).grow(-24.0)
	v.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.scale = Vector2(VILLAGER_SCALE, VILLAGER_SCALE)
	v.offset = Vector2(0, -14) # 28px-tall art, feet on the node origin
	v.position = p
	v.died.connect(_on_animal_died)
	add_child(v)
	return v


## A free spot for a house or farm: between min_r and max_r of `near`, `spacing` from everything, inside the world.
## Returns Vector2.INF when none was found.
func find_build_spot(near: Vector2, min_r: float, max_r: float, spacing: float, rule := "other", half := Vector2(36, 36)) -> Vector2:
	var area := Rect2(80, 140, WORLD_SIZE.x - 160, WORLD_SIZE.y - 200)
	var region := Terrain.region_at(near)
	for attempt in 60:
		var p := near + Vector2.from_angle(randf() * TAU) * randf_range(min_r, max_r)
		if area.has_point(p) and Terrain.region_at(p) == region and Terrain.allows_area(rule, p, half) \
				and _is_free(p, spacing) and p.distance_to(player.position) > 60.0:
			return p
	return Vector2.INF


## A house (villagers) or tent (goblins) site at p.
func add_home(p: Vector2, species: String, village: int) -> Node2D:
	var house := HouseScript.new()
	house.setup(species, village)
	house.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	house.scale = Vector2(HOUSE_SCALE, HOUSE_SCALE)
	house.offset = Vector2(0, -12) # 24px-tall art, bottom edge on the node origin
	house.position = p
	house.finished.connect(_on_house_finished)
	house.destroyed.connect(_on_building_destroyed)
	_reserve(p)
	add_child(house)
	return house


func add_chest(p: Vector2, village: int) -> Node2D:
	var chest := ChestScript.new()
	chest.setup(village)
	chest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chest.scale = Vector2(3, 3)
	chest.offset = Vector2(0, -8) # 16px art, bottom edge on the node origin
	chest.position = p
	chest.destroyed.connect(_on_building_destroyed)
	_reserve(p)
	add_child(chest)
	return chest


## A necromancer turns the bone at p into a grave (so it raises a skeleton too), on the grave grid. Null when
## there are already too many graves around.
func bury_bone(p: Vector2) -> Node2D:
	var spot := _grave_spot(p)
	if not grave_room(p) or not grave_room(spot):
		return null
	return _add_grave(spot, true)


func add_farm(p: Vector2, village: int) -> Node2D:
	var farm := FarmScript.new()
	farm.village = village
	farm.position = p
	farm.destroyed.connect(_on_building_destroyed)
	_reserve(p)
	add_child(farm)
	for i in farm.CELLS:
		_reserve(farm.cell_pos(i)) # keeps wild plants and trees off the soil
	queue_redraw()
	return farm


## A villager plants a vegetable it carries on a farm cell.
func villager_plant(veg: String, p: Vector2) -> Node2D:
	_reserve(p)
	return _add_plant(p, veg, 0)


func _on_house_finished(_house: Node2D) -> void:
	pass # newcomers arrive on the move-in timer


## A house, tent or farm was knocked down: its spot is free again.
func _on_building_destroyed(b: Node2D) -> void:
	_unreserve(b.position)
	if b.has_method("contents"): # a chest spills what it held
		var held: Dictionary = b.contents()
		for item in held:
			_drop_items(b.position, item, mini(held[item], 6))
	if b.has_method("cell_pos"):
		for i in b.CELLS:
			_unreserve(b.cell_pos(i))


func _built_homes(village: int) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for h in get_tree().get_nodes_in_group(Data.prop(village_species[village]).home_group):
		if h.village == village and h.is_built():
			out.append(h)
	return out


## A newcomer settles at a home of the village, if the homes have room (4 each).
func _move_in(at: Vector2, village: int) -> void:
	var species: String = village_species[village]
	var count := get_tree().get_nodes_in_group("v%d" % village).size()
	if count < MAX_VILLAGERS and count < Data.prop(species).home_room * _built_homes(village).size():
		_add_folk(at + Vector2(randf_range(-20, 20), 20), species, village)


# --- scouting parties ---------------------------------------------------------------------------------

## A random waypoint anywhere inside the world, except near the player's spawn point (scouts found villages there)
## and except in the water. With a `region` (see terrain.gd) it is on that stretch of land, so that the scouts can walk there.
func _scout_point(region := -1) -> Vector2:
	var p := Vector2.ZERO
	for attempt in 100:
		p = Vector2(randf_range(300, WORLD_SIZE.x - 300), randf_range(400, WORLD_SIZE.y - 300))
		if p.distance_to(player.spawn_point) >= SPAWN_SAFE_DIST and not Terrain.is_water(p) and (region < 0 or Terrain.region_at(p) == region):
			break
	return p


## Every few seconds: villages that reached SCOUT_POP people send a party of SCOUT_PARTY of them scouting.
func _check_scouts(delta: float) -> void:
	scout_check_left -= delta
	if scout_check_left > 0.0:
		return
	scout_check_left = 5.0
	for v in village_species:
		scout_cd[v] -= 5.0
		var members := get_tree().get_nodes_in_group("v%d" % v)
		if members.size() < SCOUT_POP or scout_cd[v] > 0.0:
			continue
		var ready := members.filter(func(m): return m.party == -1 and m.task != m.Task.FIGHT and m.task != m.Task.FLEE)
		if ready.size() < SCOUT_PARTY:
			continue
		ready.shuffle()
		scout_cd[v] = SCOUT_COOLDOWN
		var id := next_party
		next_party += 1
		var party := {"village": v, "species": village_species[v], "left": PARTY_TIME, "alerted": false,
				"dest": _scout_point(Terrain.region_at(ready[0].position)), "region": Terrain.region_at(ready[0].position), "members": []}
		parties[id] = party
		var spread := randf() * TAU
		for i in SCOUT_PARTY: # they keep their distance: each walks to its own spot on a ring around the waypoint
			party["members"].append(ready[i])
			ready[i].scout_off = Vector2.from_angle(spread + TAU * i / SCOUT_PARTY) * SCOUT_SPACING
			ready[i].join_party(id)


func party_dest(id: int) -> Vector2:
	return parties[id]["dest"]


func party_alerted(id: int) -> bool:
	return parties[id]["alerted"]


## The party found another village at `at`: from now on it attacks (they all head there).
func alert_party(id: int, at: Vector2) -> void:
	if parties.has(id):
		parties[id]["alerted"] = true
		parties[id]["dest"] = at


## A member reached the waypoint: the party moves on (an alerted one sweeps around where it found the enemy).
func party_arrived(id: int) -> void:
	var party: Dictionary = parties[id]
	if party["alerted"]:
		party["dest"] = party["dest"] + Vector2(randf_range(-250, 250), randf_range(-250, 250))
	else:
		party["dest"] = _scout_point(party.get("region", -1))


func _update_parties(delta: float) -> void:
	for id in parties.keys():
		var party: Dictionary = parties[id]
		party["members"] = party["members"].filter(func(m): return is_instance_valid(m) and not m.cleared and m.party == id)
		if party["members"].is_empty():
			parties.erase(id)
			continue
		party["left"] -= delta
		if party["left"] <= 0.0: # still alive: they found a village of their own
			var v := new_village(party["species"])
			for m in party["members"]:
				m.change_village(v)
			if randf() < NECRO_CHANCE: # one of the founders may turn to necromancy
				party["members"].pick_random().become_necromancer()
			if randf() < DRUID_CHANCE: # and another to the druid's way
				var rest: Array = party["members"].filter(func(m): return not m.necromancer)
				if not rest.is_empty():
					rest.pick_random().become_druid()
			parties.erase(id)


## `creature` (a wolf or skeleton) attacked someone of `village`: the village's relation to that kind drops, and
## while it is hostile the village attacks every wolf (or every skeleton and grave) in sight. It calms down over time.
func mark_hostile(village: int, creature: Node2D) -> void:
	var kind: String = creature.species
	if Data.prop(kind).provokes_villages:
		relations.offend(village, kind)


## A building or member of `village` was attacked: its people nearby fight the attacker.
func defend_village(village: int, attacker: Node2D, at: Vector2) -> void:
	if attacker.is_in_group("folk") and attacker.village >= 0: # another village attacked: it is hostile to that village for a while
		relations.offend(village, "village:%d" % attacker.village)
	for m in get_tree().get_nodes_in_group("v%d" % village):
		if m != attacker and m.task != m.Task.FIGHT and m.position.distance_squared_to(at) < DEFEND_RADIUS * DEFEND_RADIUS:
			m._begin_fight(attacker)


func _on_target_set(pos: Vector2) -> void:
	marker_pos = pos
	marker_time = 0.6


func _process(delta: float) -> void:
	clock += delta
	slow_acc += delta
	if slow_acc >= SLOW_TICK: # growth and respawn timers: a few times a second instead of every frame
		get_tree().call_group("slow", "slow_tick", slow_acc)
		slow_acc = 0.0
	sprout_left -= delta
	if sprout_left <= 0.0:
		sprout_left = randf_range(SPROUT_MIN, SPROUT_MAX)
		_spawn_sprout()
	boulder_left -= delta
	if boulder_left <= 0.0:
		boulder_left = randf_range(BOULDER_SPAWN_MIN, BOULDER_SPAWN_MAX)
		_spawn_boulder()
	bush_left -= delta
	if bush_left <= 0.0:
		bush_left = randf_range(BUSH_SPAWN_MIN, BUSH_SPAWN_MAX)
		_spawn_bush()
	wild_left -= delta
	if wild_left <= 0.0:
		wild_left = randf_range(WILD_SPAWN_MIN, WILD_SPAWN_MAX)
		_spawn_wild_plant()
	for v in move_in_left.keys():
		move_in_left[v] -= delta
		if move_in_left[v] <= 0.0:
			move_in_left[v] = randf_range(MOVE_IN_MIN, MOVE_IN_MAX) * Data.prop(village_species[v]).move_in_scale
			var homes := _built_homes(v)
			if not homes.is_empty():
				_move_in(homes.pick_random().position, v)
	_check_scouts(delta)
	_update_parties(delta)
	shed_check_left -= delta
	if shed_check_left <= 0.0:
		shed_check_left = SHED_CHECK_EVERY
		_update_shedding()
	if marker_time > 0.0:
		marker_time -= delta
		queue_redraw()


func _draw() -> void:
	# (the ground itself is drawn by terrain_view.gd)
	for farm in get_tree().get_nodes_in_group("farms"):
		farm.draw_soil(self)
	if marker_time > 0.0:
		var r := 8.0 + (0.6 - marker_time) * 20.0
		draw_arc(marker_pos, r, 0, TAU, 24, Color(1, 1, 1, marker_time / 0.6), 2.0)

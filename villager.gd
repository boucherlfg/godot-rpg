extends Sprite2D
## A villager or a goblin (`species`, set with setup()). It wanders and works through a list of priorities each time it is free (see _decide):
## eat when hungry -> get food (pick up food, take it from a chest, forage ripe plants and berry bushes, hunt
## rabbits) when the stock is low -> finish a site nobody is building -> pick up whatever lies on the ground ->
## store surplus goods in a chest (building one if needed) -> plant the vegetables it found in a farm ->
## build a farm (once a house stands) or a house (logs + rocks it gathered), alternating, up to a limit.
## Chests of its own faction are a source of logs, rocks, food... like trees, boulders and plants are.
## Every target can only be worked on by a few at a time (LIMITS), so the NPCs spread out over the tasks.
## Goblins do the same but build tents (no farms), are squishier, and build and reproduce faster.
## Every NPC belongs to a village (its faction, see main.gd): villages leave each other alone until one reaches
## SCOUT_POP people and sends a party of scouts across the map. Scouts that find another village attack it; the
## ones still alive when PARTY_TIME is up found a village of their own. Everyone defends against attackers. Villagers and goblins attack each other on sight (agents and
## buildings); the player is only attacked by a faction that is hostile to them (see relations.gd).
## It carries what it gathers in `stock` and drops it when it dies. It isn't afraid of wolves or skeletons: it fights them when they attack.

signal died(villager: Node2D, prop_id: String)


enum Task { IDLE, WALK, EAT, CHOP, MINE, HUNT, FORAGE, PICKUP, BUILD, PLANT, FLEE, FIGHT, WITHDRAW, DEPOSIT, RAISE, SCOUT }

const NECRO_SHEET: Texture2D = preload("res://assets/necromancer.png")
const DRUID_SHEET: Texture2D = preload("res://assets/druid.png")
const Health := preload("res://health.gd")
const Terrain := preload("res://terrain.gd")
const Pather := preload("res://pather.gd")
const Data := preload("res://data/data.gd")
const Farm := preload("res://farm.gd")
const Chest := preload("res://chest.gd")
## How many NPCs may work on the same target at once (anything not listed is unlimited).
const LIMITS := {Task.PICKUP: 1, Task.CHOP: 1, Task.MINE: 2, Task.HUNT: 2, Task.FORAGE: 1, Task.BUILD: 2,
		Task.FIGHT: 3, Task.WITHDRAW: 1, Task.DEPOSIT: 1, Task.RAISE: 1}
## What it keeps for building and eating; the rest of what it carries goes into a chest.
const KEEP := {"log": 4, "rock": 3, "branch": 4}
const FOOD_KEEP := 3
const STORE_MIN := 4 # it goes to a chest when carrying this many surplus items
const MAX_CHESTS := 3
const PICKUP_RANGE := 500.0
const SCOUT_SIGHT := 450.0 # scouts spot other villages this far away
const NECRO_SIGHT := 1400.0 # a necromancer spots bones this far away
const NECRO_ROAM_MIN := 500.0 # and roams the world in hops of this length
const NECRO_ROAM_MAX := 1200.0
const DRUID_SIGHT := 900.0 # a druid sees things to grow this far away
const DRUID_CAST_RANGE := 220.0 # and casts Growth from this close
const DRUID_COOLDOWN := 10.0 # seconds between two casts...
const DRUID_COOLDOWN_SPREAD := 2.0 # ...give or take this much
const TREANT_SPACING := 260.0 # a druid does not wake a tree this close to a treant
const RAZE_RANGE := 700.0 # after killing a skeleton that attacked the village, nearby kin go and destroy its grave
const NECRO_HP := 3 # necromancers are not fighters: frail...
const NECRO_SWING := 1.8 # ...slow...
const NECRO_HIT_CHANCE := 0.5 # ...and half of their blows miss

const STUCK_GIVE_UP := 1.5
const AVOID_TIME := 30.0
const SPEED := 85.0
const FLEE_SPEED := 120.0
const SEEK_RANGE := 700.0
const REACH := 34.0 # how close it stands to a thing it works on
const SWING := 0.7 # seconds between blows
const EAT_TIME := 1.5
const PLANT_TIME := 0.9
const HUNGER_MIN := 50.0
const HUNGER_MAX := 80.0
const FOOD_WANT := 2 # it goes looking for food when it carries fewer
const SIGHT := 300.0 # it attacks enemies this close
const FIGHT_REACH := 30.0
const REGEN_EVERY := 12.0
## Edible items, most liked first. The vegetables (everything after berries) are also what it plants.
const FOODS := ["meat", "berry", "carrot", "corn", "potato", "pumpkin", "tomato", "turnip", "wheat"]
const VEGS := ["carrot", "corn", "potato", "pumpkin", "tomato", "turnip", "wheat"]
const LABELS := {
	Task.IDLE: "resting", Task.WALK: "wandering", Task.EAT: "eating", Task.CHOP: "chopping wood",
	Task.MINE: "breaking rocks", Task.HUNT: "hunting", Task.FORAGE: "foraging", Task.PICKUP: "gathering",
	Task.BUILD: "building", Task.PLANT: "planting", Task.FLEE: "running away", Task.FIGHT: "fighting",
	Task.WITHDRAW: "fetching supplies", Task.DEPOSIT: "storing goods", Task.RAISE: "raising a grave", Task.SCOUT: "scouting",
}

var world: Node2D # main: finds build spots, adds houses and farms
var world_rect := Rect2(-1e9, -1e9, 2e9, 2e9)
var species := "villager" # what kind of person it is (data/props/<species>.tres: look, homes, rules)
var data: Resource # that data
var home_group := "houses" # where its village lives: houses or tents
var village := 0 # which village (faction) it belongs to
var party := -1 # the scout party it is in (-1: none)
var scout_off := Vector2.from_angle(randf() * TAU) * randf_range(10.0, 50.0)
var diet := "" # not fed by the player
var stock := {} # item id -> count carried
var max_hp := 6
var hp := 6
var build_speed := 1.0 # goblins build faster
var claimed: Node = null # the target this NPC has a reservation on
var want_item := "" # what a chest trip is for
var want_n := 1
var raze: Node2D = null # the grave of a skeleton the village just killed: destroyed next
var grudge: Node2D = null # a necromancer fights back against the player who hit it
var druid := false # roams the world casting Growth: grows what is ungrown, else wakes a tree up as a treant
var druid_cd := 0.0 # seconds until it may cast again
var druid_casting := false
var necromancer := false # walks the world turning humanoid bones into graves instead of doing village work
var last_attacker: Node2D = null # who hit it last (to see what kills them)
var cleared := false # dead
var task := Task.IDLE
var target: Node2D = null # tree / boulder / rabbit / plant / drop / house / farm being worked on
var cell := 0 # farm cell being planted
var dest := Vector2.ZERO
var pause_left := randf_range(0.2, 1.5)
var hunger_left := randf_range(HUNGER_MIN, HUNGER_MAX)
var swing_left := 0.0
var work_left := 0.0 # eating / planting countdown
var regen_left := REGEN_EVERY
var flee_from: Node2D = null
var flee_left := 0.0
var phase := 0.0
var lean := 0.0
var scan_left := randf_range(0.0, 0.4)
var pather := Pather.new()
var stuck_t := 0.0 # seconds it has been blocked on its way somewhere
var avoid: Node2D = null # a target it could not reach: left alone for AVOID_TIME seconds
var avoid_left := 0.0


func _init() -> void:
	add_to_group("folk")
	add_to_group("animals")
	add_to_group("living")


func setup(f: String, v: int) -> void:
	species = f
	data = Data.prop(f)
	village = v
	add_to_group("v%d" % v)
	home_group = data.home_group
	texture = data.sheet
	add_to_group(data.group)
	max_hp = data.hit_points
	hp = max_hp
	build_speed = data.build_speed


## What it is carrying (main drops it when the villager dies).
func carried() -> Dictionary:
	return stock


func tooltip_title() -> String:
	var what: String = LABELS[task]
	if task == Task.BUILD and is_instance_valid(target):
		what = "building a " + ("farm" if target.is_in_group("farms") else data.home_name.to_lower())
	var extra := ""
	if hunger_left <= 0.0:
		extra += ", hungry"
	if world.relations.hostile(village):
		extra += ", hostile to you"
	elif world.relations.friendly(village):
		extra += ", friendly to you"
	if village < 0:
		return "%s (%s, %s%s)" % ["Druid" if druid else "Necromancer", Health.label(hp, max_hp), what, extra]
	return "%s of village %d (%s, %s%s)" % [species.capitalize(), village + 1, Health.label(hp, max_hp), what, extra]


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-18, -54), Vector2(36, 58)).has_point(p)


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)


## One hit. Returns true if it killed the villager.
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)
	if hp > 0:
		return false
	cleared = true
	_release()
	for g in ["folk", data.group, "v%d" % village, "animals", "living"]:
		remove_from_group(g)
	died.emit(self, species)
	queue_free()
	return true


## The player feeds it: it heals by what the food gives, loses its hunger, and its village warms up to the player.
func feed(feeder: Node2D) -> void:
	hp = mini(max_hp, hp + Data.item(feeder.attack_tool).heal)
	hunger_left = randf_range(HUNGER_MIN, HUNGER_MAX)
	world.relations.improve(village, 10.0)
	modulate = Color(0.6, 1.0, 0.6)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.4)


## Hit by someone. The player costs its faction goodwill; the other faction, wolves and skeletons get fought back.
func attacked_by(attacker: Node2D) -> void:
	last_attacker = attacker
	if attacker.is_in_group("player"):
		if village >= 0:
			world.relations.offend(village)
		if necromancer or druid: # it hits back whatever its village thinks (a necromancer feebly)
			grudge = attacker
			if task != Task.FIGHT:
				_begin_fight(attacker)
	elif attacker.is_in_group("folk") or attacker.is_in_group("wolves") or attacker.is_in_group("skeletons"):
		if attacker.is_in_group("folk"):
			if party != -1:
				world.alert_party(party, attacker.position) # scouts that are attacked know where to look
		else:
			if village >= 0:
				world.mark_hostile(village, attacker) # a wolf or skeleton that attacks one of them is attacked on sight from now on
		if village >= 0:
			world.defend_village(village, attacker, position)
		if task != Task.FIGHT: # another village, a wolf or a skeleton: it hits back
			_begin_fight(attacker)
	else:
		flee_from = attacker
		flee_left = 4.0


# --- stock -----------------------------------------------------------------------------------------

func _has(cost: Dictionary) -> bool:
	for item in cost:
		if stock.get(item, 0) < cost[item]:
			return false
	return true


func _spend(cost: Dictionary) -> void:
	for item in cost:
		stock[item] -= cost[item]


func _add_stock(item: String, n: int) -> void:
	stock[item] = stock.get(item, 0) + n


func _food_count() -> int:
	var n := 0
	for f in FOODS:
		n += stock.get(f, 0)
	return n


func _best_food() -> String:
	for f in FOODS:
		if stock.get(f, 0) > 0:
			return f
	return ""


func _seed_veg() -> String:
	for v in VEGS:
		if stock.get(v, 0) > 0:
			return v
	return ""


# --- choosing what to do ---------------------------------------------------------------------------

## The NPCs currently holding a reservation on `n` (dead ones dropped).
static func _claimers(n: Node) -> Array:
	var a: Array = n.get_meta("claimers", []).filter(func(c): return is_instance_valid(c))
	n.set_meta("claimers", a)
	return a


## Whether there is room for this NPC to work on `n` for task `t`.
func _open(n: Node, t: Task) -> bool:
	if n == avoid and avoid_left > 0.0:
		return false
	if Terrain.region_at(n.position) != Terrain.region_at(position): # across the water: it can't get there
		return false
	var a := _claimers(n)
	return a.has(self) or a.size() < LIMITS[t]


func _release() -> void:
	if is_instance_valid(claimed):
		_claimers(claimed).erase(self)
	claimed = null


func _start(t: Task, tgt: Node2D = null) -> void:
	_release()
	if tgt != null and LIMITS.has(t):
		_claimers(tgt).append(self)
		claimed = tgt
	task = t
	target = tgt
	swing_left = 0.3
	work_left = EAT_TIME if t == Task.EAT else PLANT_TIME


func _rest(seconds: float) -> void:
	_release()
	task = Task.IDLE
	target = null
	pause_left = seconds


func _wander() -> void:
	var near: Vector2 = _village_center()
	dest = (near if near != Vector2.INF and randf() < 0.6 else position) + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 180.0)
	dest = dest.clamp(world_rect.position, world_rect.end)
	if Terrain.is_water(dest):
		dest = position
	_release()
	task = Task.WALK
	target = null


## The buildings of `group` that belong to its village.
func _mine(group: String) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n in get_tree().get_nodes_in_group(group):
		if n.village == village:
			out.append(n)
	return out


## The spot of a random finished house (or INF if there is none yet).
func _village_center() -> Vector2:
	var built: Array[Node2D] = []
	for h in _mine(home_group):
		if h.is_built():
			built.append(h)
	return built.pick_random().position if not built.is_empty() else Vector2.INF


## Heads for the party's current waypoint.
func scout() -> void:
	_release()
	task = Task.SCOUT
	target = null


## Joins a scout party: leaves whatever it was doing and goes scouting.
func join_party(id: int) -> void:
	if task == Task.PLANT and is_instance_valid(target):
		target.claims[cell] = null
	party = id
	scout()


## The party settles: the NPC now belongs to a new village (a new faction).
## One of the founders of a new village turns to necromancy: it no longer does village work and walks the world
## turning the bones of villagers and goblins into graves.
func become_necromancer() -> void:
	necromancer = true
	texture = NECRO_SHEET # the same hooded, caped figure whichever people it comes from
	remove_from_group("v%d" % village) # a loner: it belongs to no village (nobody defends it, it defends nobody)
	village = -1
	max_hp = mini(max_hp, NECRO_HP)
	hp = mini(hp, max_hp)


## A necromancer goes for the nearest humanoid bone it can see, else roams to somewhere far off.
func _necromancer_step() -> void:
	var best: Node2D = null
	var best_d := NECRO_SIGHT * NECRO_SIGHT
	for d in get_tree().get_nodes_in_group("drops"):
		if Data.is_humanoid_bone(d.item) and d.armed and not d.has_meta("no_grave"):
			var sq := position.distance_squared_to(d.position)
			if sq < best_d and _open(d, Task.RAISE):
				best_d = sq
				best = d
	if best != null:
		_start(Task.RAISE, best)
		return
	_roam()


## Walks to somewhere far off, on dry land, on its own island.
func _roam() -> void:
	for attempt in 10:
		dest = (position + Vector2.from_angle(randf() * TAU) * randf_range(NECRO_ROAM_MIN, NECRO_ROAM_MAX)).clamp(world_rect.position, world_rect.end)
		if not Terrain.is_water(dest) and Terrain.region_at(dest) == Terrain.region_at(position):
			break
	_release()
	task = Task.WALK
	target = null


## One of the founders of a new village takes the druid's way: it belongs to no village and roams the world casting the
## power of Growth (see _druid_step).
func become_druid() -> void:
	druid = true
	texture = DRUID_SHEET # animal skins, a deer-skull helmet with antlers over the whole face, a staff
	remove_from_group("v%d" % village)
	village = -1
	druid_cd = randf_range(DRUID_COOLDOWN - DRUID_COOLDOWN_SPREAD, DRUID_COOLDOWN + DRUID_COOLDOWN_SPREAD)


## What a druid works on next: the nearest thing that is not fully grown (a sprout, a young bush, a stump...); only when
## there is none in sight, the nearest mature tree that has no treant close by (to wake it up). Null if there is nothing.
func _druid_target() -> Node2D:
	var region := Terrain.region_at(position)
	var best: Node2D = null
	var best_d := DRUID_SIGHT * DRUID_SIGHT
	for group in ["trees", "bushes", "plants"]:
		for n in get_tree().get_nodes_in_group(group):
			var sq := position.distance_squared_to(n.position)
			if sq < best_d and n.can_grow() and Terrain.region_at(n.position) == region:
				best_d = sq
				best = n
	if best != null:
		return best
	if get_tree().get_nodes_in_group("treants").size() >= world.MAX_TREANTS:
		return null
	best_d = DRUID_SIGHT * DRUID_SIGHT
	var treants := get_tree().get_nodes_in_group("treants")
	for n in get_tree().get_nodes_in_group("trees"):
		var sq := position.distance_squared_to(n.position)
		if sq < best_d and n.is_mature_tree() and Terrain.region_at(n.position) == region \
				and treants.all(func(t): return t.position.distance_to(n.position) > TREANT_SPACING):
			best_d = sq
			best = n
	return best


## A druid walks up to the thing it will work on and casts Growth at it when its cooldown allows.
func _druid_step() -> void:
	var picked := _druid_target()
	if picked == null:
		_roam()
		return
	if position.distance_to(picked.position) > DRUID_CAST_RANGE:
		dest = picked.position + (position - picked.position).normalized() * (DRUID_CAST_RANGE * 0.5)
		if Terrain.is_water(dest):
			dest = picked.position
		_release()
		task = Task.WALK
		target = null
		return
	if druid_cd > 0.0 or druid_casting:
		_rest(0.6) # waits for the power to be ready
		return
	druid_casting = true
	var awaken: bool = not picked.can_grow() # nothing left to grow in it: a mature tree wakes up
	world.grow_with_vfx(picked, awaken, func():
		druid_casting = false
		druid_cd = randf_range(DRUID_COOLDOWN - DRUID_COOLDOWN_SPREAD, DRUID_COOLDOWN + DRUID_COOLDOWN_SPREAD))
	_rest(1.2) # it stands still while the second goes by


func change_village(v: int) -> void:
	remove_from_group("v%d" % village)
	village = v
	add_to_group("v%d" % v)
	party = -1
	_rest(0.3)


func _decide() -> void:
	if party != -1:
		scout()
		return
	var hungry := hunger_left <= 0.0
	if hungry and _food_count() > 0:
		_start(Task.EAT)
		return
	if raze != null and not hungry: # finish the job: destroy the grave of the skeleton it just killed
		var grave := raze
		raze = null
		if is_instance_valid(grave) and not grave.cleared and _open(grave, Task.FIGHT):
			_begin_fight(grave)
			return
	if (hungry or _food_count() < FOOD_WANT) and _seek_food():
		return
	if necromancer:
		_necromancer_step()
		return
	if druid:
		_druid_step()
		return
	if _claim_site():
		return
	if _pickup_floor():
		return
	if _plan_store():
		return
	if _plan_plant():
		return
	if _plan_build():
		return
	if _harvest_farm():
		return
	if _clear_stump():
		return
	if randf() < 0.5:
		_wander()
	else:
		_rest(randf_range(1.0, 3.0))


## Goes for the nearest food: an edible item on the ground or in a chest, a ripe plant, a berry bush or a rabbit.
func _seek_food() -> bool:
	var best: Node2D = null
	var best_task := Task.IDLE
	var best_d := SEEK_RANGE * SEEK_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		if d.armed and FOODS.has(d.item):
			var sq := position.distance_squared_to(d.position)
			if sq < best_d and _open(d, Task.PICKUP):
				best_d = sq
				best = d
				best_task = Task.PICKUP
	for b in get_tree().get_nodes_in_group("berry_bushes"):
		var sq := position.distance_squared_to(b.position)
		if sq < best_d and not b.cleared and _open(b, Task.FORAGE):
			best_d = sq
			best = b
			best_task = Task.FORAGE
	for p in get_tree().get_nodes_in_group("plants"):
		var sq := position.distance_squared_to(p.position)
		if sq < best_d and p.is_ripe() and not p.cleared and _open(p, Task.FORAGE):
			best_d = sq
			best = p
			best_task = Task.FORAGE
	for r in get_tree().get_nodes_in_group("rabbits"):
		var sq := position.distance_squared_to(r.position)
		if sq < best_d and not r.cleared and _open(r, Task.HUNT):
			best_d = sq
			best = r
			best_task = Task.HUNT
	var chest := _chest_with(FOODS, best_d)
	if chest != null:
		return _fetch(chest, _first_in(chest, FOODS), FOOD_KEEP)
	if best == null:
		return false
	_start(best_task, best)
	return true


## A house, farm or chest of its faction that fewer than 2 are building: lend a hand.
func _claim_site() -> bool:
	for group in [home_group, "farms", "chests"]:
		for s in _mine(group):
			if not s.is_built() and _open(s, Task.BUILD):
				_start(Task.BUILD, s)
				return true
	return false


## Picks up the nearest item lying on the ground, whatever it is (bones excepted).
func _pickup_floor() -> bool:
	var best: Node2D = null
	var best_d := PICKUP_RANGE * PICKUP_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		var sq := position.distance_squared_to(d.position) # (distance first: most drops are far away)
		if sq < best_d and d.armed and not Data.is_remains(d.item) and _open(d, Task.PICKUP): # bones are for necromancers, wolves and skeletons
			best_d = sq
			best = d
	if best == null:
		return false
	_start(Task.PICKUP, best)
	return true


# --- chests ----------------------------------------------------------------------------------------

## What it carries beyond what it keeps (item id -> count).
func _surplus() -> Dictionary:
	var out := {}
	for item in stock:
		var keep: int = KEEP.get(item, FOOD_KEEP if FOODS.has(item) else 0)
		if stock[item] > keep:
			out[item] = stock[item] - keep
	return out


## The nearest finished chest of its faction (within `max_sq` squared distance) holding any of `items` that
## has room for it, or null.
func _chest_with(items: Array, max_sq: float) -> Node2D:
	var best: Node2D = null
	for c in _mine("chests"):
		var sq := position.distance_squared_to(c.position)
		if sq < max_sq and c.is_built() and _first_in(c, items) != "" and _open(c, Task.WITHDRAW):
			max_sq = sq
			best = c
	return best


func _first_in(chest: Node2D, items: Array) -> String:
	for i in items:
		if chest.items.get(i, 0) > 0:
			return i
	return ""


## Goes to a chest to take up to `n` of `item`.
func _fetch(chest: Node2D, item: String, n: int) -> bool:
	want_item = item
	want_n = n
	_start(Task.WITHDRAW, chest)
	return true


## Carries surplus to a chest; builds a chest first when there is none (once a home stands).
func _plan_store() -> bool:
	var total := 0
	var s := _surplus()
	for item in s:
		total += s[item]
	if total < STORE_MIN:
		return false
	var chests: Array[Node2D] = _mine("chests")
	var best: Node2D = null
	var best_d := INF
	for c in chests:
		var sq := position.distance_squared_to(c.position)
		if c.is_built() and sq < best_d and _open(c, Task.DEPOSIT):
			best_d = sq
			best = c
	if best != null:
		_start(Task.DEPOSIT, best)
		return true
	if _village_center() == Vector2.INF or chests.size() >= mini(MAX_CHESTS, 1 + _mine(home_group).size() / 2):
		return false
	return _build_or_gather("chest", Chest.COST)


## Harvests a ripe crop on a farm.
func _harvest_farm() -> bool:
	for f in _mine("farms"):
		for pl in f.plants:
			if is_instance_valid(pl) and pl.is_ripe() and not pl.cleared:
				_start(Task.FORAGE, pl)
				return true
	return false


## Chops out the nearest stump left by a felled tree.
func _clear_stump() -> bool:
	var best: Node2D = null
	var best_d := SEEK_RANGE * SEEK_RANGE
	for t in get_tree().get_nodes_in_group("trees"):
		var sq := position.distance_squared_to(t.position)
		if sq < best_d and t.is_stump and not t.cleared and _open(t, Task.CHOP):
			best_d = sq
			best = t
	if best == null:
		return false
	_start(Task.CHOP, best)
	return true


## Plants a vegetable it carries in an empty cell of a finished farm.
func _plan_plant() -> bool:
	var no_seed := _seed_veg() == ""
	for f in _mine("farms"):
		if not f.is_built():
			continue
		for i in Farm.CELLS:
			if f.cell_free(i, self):
				if no_seed: # none on it: maybe a chest has some
					var chest := _chest_with(VEGS, SEEK_RANGE * SEEK_RANGE)
					return chest != null and _fetch(chest, _first_in(chest, VEGS), 2)
				f.claims[i] = self
				cell = i
				_start(Task.PLANT, f)
				return true
	return false


## Villagers: houses and farms alternate (a farm once a house stands, then another house, and so on).
## Goblins just keep building tents.
func _plan_build() -> bool:
	var homes := _mine(home_group)
	if not data.builds_farms:
		return homes.size() < data.max_homes and _build_or_gather("home", data.home_cost)
	var farms := _mine("farms")
	var built := 0
	for h in homes:
		if h.is_built():
			built += 1
	var no_farm := false
	if built >= 1 and farms.size() < homes.size():
		if _build_or_gather("farm", Farm.COST):
			return true
		no_farm = true # (no room for a field of grass near the village: it must not stop it from building homes)
	if homes.size() < data.max_homes and (homes.size() <= farms.size() or no_farm):
		return _build_or_gather("home", data.home_cost)
	return false


## Places the site if it carries enough, otherwise gathers what is missing.
func _build_or_gather(kind: String, cost: Dictionary) -> bool:
	if _has(cost):
		var near: Vector2 = _village_center()
		if near == Vector2.INF:
			near = position
		var farm := kind == "farm" # crops need grass under the whole field
		var p: Vector2 = world.find_build_spot(near, 70.0, 700.0 if farm else 300.0, {"farm": 112.0, "chest": 70.0}.get(kind, 96.0),
				"grows" if farm else "other", Vector2(58, 56) if farm else Vector2(36, 36))
		if p == Vector2.INF:
			return false
		_spend(cost)
		var site: Node2D
		match kind:
			"home":
				site = world.add_home(p, species, village)
			"farm":
				site = world.add_farm(p, village)
			_:
				site = world.add_chest(p, village)
		_start(Task.BUILD, site)
		return true
	for item in cost:
		if stock.get(item, 0) < cost[item] and _gather(item, cost[item] - stock.get(item, 0)):
			return true
	return false


## Goes for `n` of an item (logs, branches, rocks): lying ones first, then a chest, else a tree to chop /
## a boulder to break.
func _gather(item: String, n := 1) -> bool:
	var best: Node2D = null
	var best_d := SEEK_RANGE * SEEK_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		if d.item == item and d.armed:
			var sq := position.distance_squared_to(d.position)
			if sq < best_d and _open(d, Task.PICKUP):
				best_d = sq
				best = d
	if best != null:
		_start(Task.PICKUP, best)
		return true
	var chest := _chest_with([item], best_d)
	if chest != null:
		return _fetch(chest, item, n)
	var chop := item == "log" or item == "branch"
	var group := "trees" if chop else "boulders"
	var task_kind := Task.CHOP if chop else Task.MINE
	for t in get_tree().get_nodes_in_group(group):
		var sq := position.distance_squared_to(t.position)
		if sq < best_d and (group == "boulders" or t.is_mature_tree()) and _open(t, task_kind):
			best_d = sq
			best = t
	if best == null:
		return false
	_start(task_kind, best)
	return true


# --- fighting --------------------------------------------------------------------------------------

## The nearest enemy to attack: only scouts go after other villages (their agents first, then buildings); any NPC
## attacks a wolf or skeleton that attacked its village, and the player when its village is hostile to them. Null if none is in sight.
func _find_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := SIGHT * SIGHT
	if party != -1:
		var scout_sq := SCOUT_SIGHT * SCOUT_SIGHT
		best_d = scout_sq
		for n in get_tree().get_nodes_in_group("folk"):
			var sq := position.distance_squared_to(n.position)
			if sq < best_d and n.village != village and not n.cleared and _open(n, Task.FIGHT):
				best_d = sq
				best = n
		if best == null:
			for b in get_tree().get_nodes_in_group("buildings"):
				var sq := position.distance_squared_to(b.position)
				if sq < best_d and b.village != village and not b.cleared and _open(b, Task.FIGHT):
					best_d = sq
					best = b
		if best != null:
			return best
	best_d = SIGHT * SIGHT
	var hated: Array = [] # creatures and villages that attacked it (and what they come from): all in sight are targets until it calms down
	for sp in world.relations.creatures:
		if world.relations.hostile(village, sp):
			if sp.begins_with("village:"):
				hated.append("v" + sp.substr(8)) # the members of the village that attacked
			else:
				hated.append_array(Data.prop(sp).hunt_groups)
	for g in hated:
		for n in get_tree().get_nodes_in_group(g):
			var sq := position.distance_squared_to(n.position)
			if sq < best_d and not n.cleared and _open(n, Task.FIGHT):
				best_d = sq
				best = n
	if best != null:
		return best
	var pl: Node2D = world.player
	if world.relations.hostile(village) and not pl.dead:
		if position.distance_squared_to(pl.position) < SIGHT * SIGHT * 2.0:
			return pl
	return null


func _begin_fight(e: Node2D) -> void:
	if task == Task.PLANT and is_instance_valid(target):
		target.claims[cell] = null
	_start(Task.FIGHT, e)


func _enemy_ok() -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if target.is_in_group("player"):
		return not target.dead and (world.relations.hostile(village) or target == grudge)
	return not target.cleared


func _fight(delta: float) -> bool:
	if not _enemy_ok() or position.distance_to(target.position) > SIGHT * 2.5:
		_rest(0.5)
		return false
	var reach := 46.0 if target.is_in_group("buildings") else FIGHT_REACH
	if position.distance_to(target.position) > reach:
		_step_to(target.position, SPEED * 1.15, delta)
		return true
	swing_left -= delta
	if swing_left <= 0.0:
		swing_left = NECRO_SWING if necromancer else SWING
		lean = 0.3
		if necromancer and randf() > NECRO_HIT_CHANCE:
			pass # it misses
		elif target.is_in_group("player"):
			target.take_hit(position, 1, self)
		else:
			if target.has_method("attacked_by"):
				target.attacked_by(self)
			var skeleton := target
			if target.hit():
				_after_kill(skeleton)
				_rest(0.6)
	return false


## A village that has just killed a skeleton which attacked it goes on to destroy the skeleton's grave.
func _after_kill(victim: Node2D) -> void:
	var sp = victim.get("species") # (graves, buildings and others have none)
	if village < 0 or sp == null or not Data.prop(sp).has_grave or not world.relations.hostile(village, sp):
		return
	var grave: Node2D = victim.home
	if not is_instance_valid(grave) or grave.cleared:
		return
	for m in get_tree().get_nodes_in_group("v%d" % village):
		if not m.cleared and m.position.distance_squared_to(grave.position) < RAZE_RANGE * RAZE_RANGE:
			m.raze = grave


# --- acting ----------------------------------------------------------------------------------------

func _target_ok() -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	match task:
		Task.CHOP:
			return target.is_mature_tree() or (target.is_stump and not target.cleared)
		Task.MINE, Task.HUNT:
			return not target.cleared
		Task.FORAGE:
			if target.has_method("is_ripe"): # a wild plant
				return not target.cleared and target.is_ripe()
			return target.is_in_group("berry_bushes") # a bush that was picked clean isn't one any more
		Task.PICKUP:
			return target.is_in_group("drops")
		Task.BUILD, Task.PLANT:
			return true
		Task.RAISE:
			return target.is_in_group("drops") and Data.is_humanoid_bone(target.item)
		Task.WITHDRAW, Task.DEPOSIT:
			return not target.cleared and target.is_built()
	return false


func _step_to(p: Vector2, speed: float, delta: float) -> bool:
	var aim := pather.waypoint(position, p, delta) # (straight at it, or around the water)
	var to := aim - position
	if to.length() <= speed * delta:
		position = Terrain.step(position, aim)
		return aim == p
	var before := position
	position = Terrain.step(before, before + to.normalized() * speed * delta) # (it can't walk into water)
	position = position.clamp(world_rect.position, world_rect.end)
	if position.distance_squared_to(before) < 0.0001: # blocked (a lake in the way): give up on this target for a while
		stuck_t += delta
		if stuck_t > STUCK_GIVE_UP:
			stuck_t = 0.0
			avoid = target
			avoid_left = AVOID_TIME
			_rest(1.0)
			return false
	else:
		stuck_t = 0.0
	phase += delta * speed * 0.07
	return false


func _process(delta: float) -> void:
	avoid_left = maxf(0.0, avoid_left - delta)
	druid_cd = maxf(0.0, druid_cd - delta)
	if task != Task.EAT:
		hunger_left -= delta
	if hp < max_hp:
		regen_left -= delta
		if regen_left <= 0.0:
			regen_left = REGEN_EVERY
			hp += 1
	if flee_left > 0.0:
		flee_left -= delta
	scan_left -= delta
	if scan_left <= 0.0:
		scan_left = 0.4
		if task != Task.FIGHT and task != Task.FLEE and task != Task.EAT:
			var enemy := _find_enemy()
			if enemy != null:
				if party != -1 and not enemy.is_in_group("player"):
					world.alert_party(party, enemy.position) # found another village: the whole party attacks
				_begin_fight(enemy)
	if flee_left > 0.0 and is_instance_valid(flee_from):
		if task != Task.FLEE:
			_release()
		task = Task.FLEE
	elif task == Task.FLEE:
		_rest(0.5)
	var moving := false
	match task:
		Task.IDLE:
			pause_left -= delta
			if pause_left <= 0.0:
				_decide()
		Task.WALK:
			moving = true
			if _step_to(dest, SPEED, delta):
				_rest(randf_range(0.5, 2.5))
		Task.FLEE:
			moving = true
			var away: Vector2 = (position - flee_from.position).normalized()
			_step_to(position + away * 100.0, FLEE_SPEED, delta)
		Task.FIGHT:
			moving = _fight(delta)
		Task.SCOUT:
			moving = true
			if not world.parties.has(party):
				party = -1
				_rest(0.2)
			elif _step_to(world.party_dest(party) + scout_off, SPEED, delta):
				world.party_arrived(party)
		Task.EAT:
			work_left -= delta
			if work_left <= 0.0:
				var f := _best_food()
				if f != "":
					stock[f] -= 1
				hunger_left = randf_range(HUNGER_MIN, HUNGER_MAX)
				_rest(0.5)
		_:
			moving = _work(delta)
	rotation = sin(phase) * 0.12 if moving else lean
	lean = move_toward(lean, 0.0, delta * 2.0)
	offset.y = -14.0 - (absf(sin(phase)) * 2.0 if moving else 0.0)


## Goes to the target and works on it. Returns whether the villager walked this frame.
func _work(delta: float) -> bool:
	if not _target_ok():
		_rest(0.8) # whatever it dropped has had time to land
		return false
	var spot := target.position
	if task == Task.PLANT:
		spot = target.cell_pos(cell)
	var reach := REACH
	if task == Task.PICKUP:
		reach = 14.0
	elif task == Task.BUILD or task == Task.WITHDRAW or task == Task.DEPOSIT:
		reach = 46.0
	var to := spot + Vector2(0, 8) - position
	if to.length() > reach:
		_step_to(spot + Vector2(0, 8), SPEED, delta)
		return true
	match task:
		Task.PICKUP:
			if target.can_pick():
				_add_stock(target.item, target.count)
				target.remove_from_group("drops")
				target.queue_free()
				_rest(0.1)
		Task.BUILD:
			target.add_work(delta * build_speed)
			lean = sin(Time.get_ticks_msec() * 0.02) * 0.1
			if target.is_built():
				_rest(0.6)
		Task.WITHDRAW:
			var n: int = mini(target.items.get(want_item, 0), want_n)
			if n > 0:
				target.take(want_item, n)
				_add_stock(want_item, n)
			_rest(0.4)
		Task.DEPOSIT:
			var give := _surplus()
			for item in give:
				stock[item] -= give[item]
				target.put(item, give[item])
			_rest(0.4)
		Task.RAISE:
			work_left -= delta
			lean = 0.15
			if work_left <= 0.0:
				if target.can_pick() and world.bury_bone(target.position) != null: # the bone turns into a grave
					target.count -= 1
					if target.count <= 0:
						target.remove_from_group("drops")
						target.queue_free()
				else:
					target.set_meta("no_grave", true) # no room for graves here: leave it be
				_rest(0.5)
		Task.PLANT:
			work_left -= delta
			lean = 0.15
			if work_left <= 0.0:
				var veg := _seed_veg()
				if veg != "":
					stock[veg] -= 1
					target.plants[cell] = world.villager_plant(veg, target.cell_pos(cell))
				target.claims[cell] = null
				_rest(0.5)
		_:
			swing_left -= delta
			if swing_left <= 0.0:
				swing_left = SWING
				lean = 0.3
				if task == Task.HUNT and target.has_method("attacked_by"):
					target.attacked_by(self)
				if target.hit():
					_rest(0.9)
	return false

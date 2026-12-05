extends Sprite2D
## A villager. It wanders and works through a list of priorities each time it is free (see _decide):
## eat when hungry -> get food (pick up food, forage ripe plants and berry bushes, hunt rabbits) when the
## stock is low -> finish a house / farm nobody is building -> plant the vegetables it found in a farm ->
## build a farm (once a house stands) or a house (logs + rocks it gathered), alternating, up to a limit.
## It carries what it gathers in `stock` and drops it when it dies. Wolves and skeletons are run away from.

signal died(villager: Node2D, prop_id: String)

enum Task { IDLE, WALK, EAT, CHOP, MINE, HUNT, FORAGE, PICKUP, BUILD, PLANT, FLEE }

const SHEET: Texture2D = preload("res://assets/villager.png")
const Health := preload("res://health.gd")
const Data := preload("res://data/data.gd")
const House := preload("res://house.gd")
const Farm := preload("res://farm.gd")
const DATA: Resource = preload("res://data/props/villager.tres")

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
const FEAR_RANGE := 150.0 # wolves / skeletons this close make it run
const MAX_HOUSES := 6
const REGEN_EVERY := 12.0
## Edible items, most liked first. The vegetables (everything after berries) are also what it plants.
const FOODS := ["meat", "berry", "carrot", "corn", "potato", "pumpkin", "tomato", "turnip", "wheat"]
const VEGS := ["carrot", "corn", "potato", "pumpkin", "tomato", "turnip", "wheat"]
const LABELS := {
	Task.IDLE: "resting", Task.WALK: "wandering", Task.EAT: "eating", Task.CHOP: "chopping wood",
	Task.MINE: "breaking rocks", Task.HUNT: "hunting", Task.FORAGE: "foraging", Task.PICKUP: "gathering",
	Task.BUILD: "building", Task.PLANT: "planting", Task.FLEE: "running away",
}

var world: Node2D # main: finds build spots, adds houses and farms
var world_rect := Rect2(-1e9, -1e9, 2e9, 2e9)
var diet := "" # not fed by the player
var stock := {} # item id -> count carried
var hp: int = DATA.hit_points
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


func _init() -> void:
	texture = SHEET
	add_to_group("villagers")
	add_to_group("animals")
	add_to_group("living")


## What it is carrying (main drops it when the villager dies).
func carried() -> Dictionary:
	return stock


func tooltip_title() -> String:
	var what: String = LABELS[task]
	if task == Task.BUILD and is_instance_valid(target):
		what = "building a " + ("farm" if target.is_in_group("farms") else "house")
	return "Villager (%s, %s%s)" % [Health.label(hp, DATA.hit_points), what, ", hungry" if hunger_left <= 0.0 else ""]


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
	for g in ["villagers", "animals", "living"]:
		remove_from_group(g)
	died.emit(self, "villager")
	queue_free()
	return true


## Hit by someone: it runs from them for a few seconds.
func attacked_by(attacker: Node2D) -> void:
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

func _start(t: Task, tgt: Node2D = null) -> void:
	task = t
	target = tgt
	swing_left = 0.3
	work_left = EAT_TIME if t == Task.EAT else PLANT_TIME


func _rest(seconds: float) -> void:
	task = Task.IDLE
	target = null
	pause_left = seconds


func _wander() -> void:
	var near: Vector2 = _village_center()
	dest = (near if near != Vector2.INF and randf() < 0.6 else position) + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 180.0)
	dest = dest.clamp(world_rect.position, world_rect.end)
	task = Task.WALK
	target = null


## The spot of a random finished house (or INF if there is none yet).
func _village_center() -> Vector2:
	var built: Array[Node2D] = []
	for h in get_tree().get_nodes_in_group("houses"):
		if h.is_built():
			built.append(h)
	return built.pick_random().position if not built.is_empty() else Vector2.INF


func _decide() -> void:
	var hungry := hunger_left <= 0.0
	if hungry and _food_count() > 0:
		_start(Task.EAT)
		return
	if (hungry or _food_count() < FOOD_WANT) and _seek_food():
		return
	if _claim_site():
		return
	if _plan_plant():
		return
	if _plan_build():
		return
	if _harvest_farm():
		return
	if randf() < 0.5:
		_wander()
	else:
		_rest(randf_range(1.0, 3.0))


## Goes for the nearest food: an edible item on the ground, a ripe plant, a berry bush or a rabbit.
func _seek_food() -> bool:
	var best: Node2D = null
	var best_task := Task.IDLE
	var best_d := SEEK_RANGE * SEEK_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		if d.armed and FOODS.has(d.item):
			var sq := position.distance_squared_to(d.position)
			if sq < best_d:
				best_d = sq
				best = d
				best_task = Task.PICKUP
	for b in get_tree().get_nodes_in_group("berry_bushes"):
		var sq := position.distance_squared_to(b.position)
		if sq < best_d and not b.cleared:
			best_d = sq
			best = b
			best_task = Task.FORAGE
	for p in get_tree().get_nodes_in_group("plants"):
		var sq := position.distance_squared_to(p.position)
		if sq < best_d and p.is_ripe() and not p.cleared:
			best_d = sq
			best = p
			best_task = Task.FORAGE
	for r in get_tree().get_nodes_in_group("rabbits"):
		var sq := position.distance_squared_to(r.position)
		if sq < best_d and not r.cleared:
			best_d = sq
			best = r
			best_task = Task.HUNT
	if best == null:
		return false
	_start(best_task, best)
	return true


## A house or farm nobody is working on (its builder died): take over.
func _claim_site() -> bool:
	for group in ["houses", "farms"]:
		for s in get_tree().get_nodes_in_group(group):
			if s.needs_builder():
				s.builder = self
				_start(Task.BUILD, s)
				return true
	return false


## Harvests a ripe crop on a farm.
func _harvest_farm() -> bool:
	for f in get_tree().get_nodes_in_group("farms"):
		for pl in f.plants:
			if is_instance_valid(pl) and pl.is_ripe() and not pl.cleared:
				_start(Task.FORAGE, pl)
				return true
	return false


## Plants a vegetable it carries in an empty cell of a finished farm.
func _plan_plant() -> bool:
	if _seed_veg() == "":
		return false
	for f in get_tree().get_nodes_in_group("farms"):
		if not f.is_built():
			continue
		for i in Farm.CELLS:
			if f.cell_free(i, self):
				f.claims[i] = self
				cell = i
				_start(Task.PLANT, f)
				return true
	return false


## Houses and farms alternate: a farm once a house stands, then another house, and so on.
func _plan_build() -> bool:
	var houses := get_tree().get_nodes_in_group("houses")
	var farms := get_tree().get_nodes_in_group("farms")
	var built := 0
	for h in houses:
		if h.is_built():
			built += 1
	if built >= 1 and farms.size() < houses.size():
		return _build_or_gather("farm", Farm.COST)
	if houses.size() < MAX_HOUSES and houses.size() <= farms.size():
		return _build_or_gather("house", House.COST)
	return false


## Places the site if it carries enough, otherwise gathers what is missing.
func _build_or_gather(kind: String, cost: Dictionary) -> bool:
	if _has(cost):
		var near: Vector2 = _village_center()
		if near == Vector2.INF:
			near = position
		var p: Vector2 = world.find_build_spot(near, 70.0, 300.0, 112.0 if kind == "farm" else 96.0)
		if p == Vector2.INF:
			return false
		_spend(cost)
		var site: Node2D = world.add_house(p) if kind == "house" else world.add_farm(p)
		site.builder = self
		_start(Task.BUILD, site)
		return true
	for item in cost:
		if stock.get(item, 0) < cost[item] and _gather(item):
			return true
	return false


## Goes for logs or rocks: lying ones first, else a tree to chop / a boulder to break.
func _gather(item: String) -> bool:
	var best: Node2D = null
	var best_d := SEEK_RANGE * SEEK_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		if d.item == item and d.armed:
			var sq := position.distance_squared_to(d.position)
			if sq < best_d:
				best_d = sq
				best = d
	if best != null:
		_start(Task.PICKUP, best)
		return true
	var group := "trees" if item == "log" else "boulders"
	for n in get_tree().get_nodes_in_group(group):
		var sq := position.distance_squared_to(n.position)
		if sq < best_d and (group == "boulders" or n.is_mature_tree()):
			best_d = sq
			best = n
	if best == null:
		return false
	_start(Task.CHOP if item == "log" else Task.MINE, best)
	return true


# --- acting ----------------------------------------------------------------------------------------

func _target_ok() -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	match task:
		Task.CHOP:
			return target.is_mature_tree()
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
	return false


func _threat() -> Node2D:
	var best: Node2D = null
	var best_d := FEAR_RANGE * FEAR_RANGE
	for g in ["wolves", "skeletons"]:
		for n in get_tree().get_nodes_in_group(g):
			var sq := position.distance_squared_to(n.position)
			if sq < best_d:
				best_d = sq
				best = n
	return best


func _step_to(p: Vector2, speed: float, delta: float) -> bool:
	var to := p - position
	if to.length() <= speed * delta:
		position = p
		return true
	position += to.normalized() * speed * delta
	position = position.clamp(world_rect.position, world_rect.end)
	phase += delta * speed * 0.07
	return false


func _process(delta: float) -> void:
	if task != Task.EAT:
		hunger_left -= delta
	if hp < DATA.hit_points:
		regen_left -= delta
		if regen_left <= 0.0:
			regen_left = REGEN_EVERY
			hp += 1
	if flee_left > 0.0:
		flee_left -= delta
	var threat: Node2D = _threat()
	if threat != null:
		flee_from = threat
		flee_left = maxf(flee_left, 1.5)
	if flee_left > 0.0 and is_instance_valid(flee_from):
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
	elif task == Task.BUILD:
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
			target.add_work(delta)
			lean = sin(Time.get_ticks_msec() * 0.02) * 0.1
			if target.is_built():
				_rest(0.6)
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

extends Sprite2D
## A rabbit that lives at a burrow. It wanders around the burrow. Every HUNGER_MIN-HUNGER_MAX
## seconds it gets hungry: it goes for the nearest edible item lying around (berries, vegetables);
## if there are none it attacks a ripe wild plant or a berry bush until food drops, then eats that.
## It only runs when it is attacked: it flees back to its burrow and disappears (the burrow sends out a new
## rabbit later). Things merely walking close don't scare it.

signal died(rabbit: Node2D, prop_id: String)

enum State { IDLE, WALK, FOOD, EAT, ATTACK, FLEE, FOLLOW }

const SHEET: Texture2D = preload("res://assets/rabbit.png")
const Health := preload("res://health.gd")
const Data := preload("res://data/data.gd")
const Terrain := preload("res://terrain.gd")
const Pather := preload("res://pather.gd")
const DATA: Resource = preload("res://data/props/rabbit.tres")
const WANDER_RADIUS := 140.0
const WALK_SPEED := 55.0
const RUN_SPEED := 120.0
const SEEK_RANGE := 500.0
const REACH := 20.0
const EAT_TIME := 1.2
const ATTACK_INTERVAL := 0.7
const FLEE_SPEED := 130.0
const FRIENDLY_TIME := 60.0
const FOLLOW_STOP := 60.0 # a friendly rabbit stops this far from the one it follows
const HUNGER_MIN := 30.0
const HUNGER_MAX := 60.0
const BLOCKED_GIVE_UP := 1.0 # seconds blocked by water before it stops going there
const BASE_Y := -7.0 # sprite offset when on the ground

var home: Node2D
const DIET := "plant"
var diet := DIET # what feeds it (ItemData.food)
var friend: Node2D = null # the one who fed it
var follow_off := _roll_follow_off() # where it stands around its friend (re-rolled each time it gets there)
var follow_pause := 0.0
var friendly_left := 0.0 # seconds it stays friendly (follows `friend`)
var species: String = DATA.species
var hp: int = DATA.hit_points
var cleared := false # dead
var state := State.IDLE
var dest := Vector2.ZERO
var target: Node2D = null
var pause_left := randf_range(0.5, 3.0)
var hunger_left := randf_range(HUNGER_MIN, HUNGER_MAX)
var search_left := 0.0
var eat_left := 0.0
var attack_left := 0.0
var phase := 0.0
var pather := Pather.new()
var blocked_t := 0.0


func _init() -> void:
	texture = SHEET
	add_to_group("rabbits")
	add_to_group("animals")
	add_to_group("living")


func tooltip_title() -> String:
	return "Rabbit (%s%s)" % [Health.label(hp, DATA.hit_points), ", friendly" if is_friendly() else ""]


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-18, -30), Vector2(36, 34)).has_point(p)


func is_friendly() -> bool:
	return friendly_left > 0.0 and is_instance_valid(friend)


## Fed by `feeder`: healed, friendly for FRIENDLY_TIME more seconds, and no longer hungry.
func feed(feeder: Node2D) -> void:
	friend = feeder
	friendly_left += FRIENDLY_TIME
	hp = mini(DATA.hit_points, hp + maxi(1, Data.item(feeder.attack_tool).heal)) # a good meal heals
	hunger_left = randf_range(HUNGER_MIN, HUNGER_MAX)


## Anyone who attacks a rabbit loses its trust, and it runs for its burrow.
func attacked_by(_attacker: Node2D) -> void:
	friendly_left = 0.0
	if not cleared and state != State.FLEE:
		state = State.FLEE
		target = null


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)


## One hit. Returns true if it killed the rabbit (it drops meat, bones and fur).
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)
	if hp > 0:
		return false
	cleared = true
	for g in ["rabbits", "animals", "living"]:
		remove_from_group(g)
	died.emit(self, species)
	queue_free()
	return true


func is_hungry() -> bool:
	return hunger_left <= 0.0


## Nearest edible item on the ground, else nearest ripe wild plant / berry bush (or null).
func _find_food() -> Node2D:
	var best: Node2D = null
	var best_d := SEEK_RANGE * SEEK_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		var sq := position.distance_squared_to(d.position)
		if sq < best_d and Data.item(d.item).food == "plant": # (distance first: it is far cheaper than the data lookup)
			best_d = sq
			best = d
	if best != null:
		return best
	best_d = SEEK_RANGE * SEEK_RANGE
	for group in ["plants", "berry_bushes"]:
		for n in get_tree().get_nodes_in_group(group):
			var sq := position.distance_squared_to(n.position)
			if sq < best_d and not (group == "plants" and not n.is_ripe()):
				best_d = sq
				best = n
	return best


func _is_item(n: Node) -> bool:
	return n.is_in_group("drops")


func _roll_follow_off() -> Vector2:
	return Vector2.from_angle(randf() * TAU) * randf_range(FOLLOW_STOP * 0.7, FOLLOW_STOP * 2.2)


## Blocked by water for too long: forget where it was going.
func _give_up() -> void: # (the target is left alone: the code that was walking to it may still read it this frame)
	state = State.IDLE
	pause_left = 1.0


func _step_to(p: Vector2, speed: float, delta: float) -> bool:
	var aim := pather.waypoint(position, p, delta) # (straight at it, or around the water)
	var to := aim - position
	if to.x != 0.0:
		flip_h = to.x < 0.0
	if to.length() <= speed * delta:
		position = Terrain.step(position, aim)
		return aim == p
	var before := position
	position = Terrain.step(before, before + to.normalized() * speed * delta) # (it can't enter water)
	if position.distance_squared_to(before) < 0.0001: # blocked by a lake: gives up on where it was going
		blocked_t += delta
		if blocked_t > BLOCKED_GIVE_UP:
			blocked_t = 0.0
			_give_up()
	else:
		blocked_t = 0.0
	phase += delta * speed * 0.14
	return false


func _process(delta: float) -> void:
	var hopping := false
	if friendly_left > 0.0:
		friendly_left -= delta
		if state == State.IDLE or state == State.WALK or state == State.FOOD or state == State.EAT or state == State.ATTACK:
			state = State.FOLLOW
			target = null
	if state == State.FOLLOW and not is_friendly():
		state = State.IDLE
		friendly_left = 0.0
	if state != State.EAT and state != State.ATTACK:
		hunger_left -= delta
	match state:
		State.IDLE, State.WALK:
			if is_hungry():
				search_left -= delta
				if search_left <= 0.0:
					search_left = 2.0
					target = _find_food()
					if target != null:
						state = State.FOOD
			if state == State.IDLE:
				pause_left -= delta
				if pause_left <= 0.0:
					var a := randf() * TAU
					dest = home.position + Vector2(cos(a), sin(a)) * sqrt(randf()) * WANDER_RADIUS
					state = State.WALK
			elif state == State.WALK:
				hopping = true
				if _step_to(dest, WALK_SPEED, delta):
					state = State.IDLE
					pause_left = randf_range(1.0, 4.0)
		State.FLEE:
			hopping = true
			if _step_to(home.position, FLEE_SPEED, delta): # made it to the burrow: it vanishes inside
				remove_from_group("rabbits")
				remove_from_group("living")
				queue_free()
		State.FOLLOW:
			var spot := friend.position + follow_off # each follower keeps its own spot, so they don't pile up
			var d := position.distance_to(spot)
			if d > 8.0:
				hopping = true
				_step_to(spot, RUN_SPEED if d > 220.0 else WALK_SPEED * 2.2, delta)
			else: # it got there: after a short rest, picks another spot around its friend
				follow_pause -= delta
				if follow_pause <= 0.0:
					follow_off = _roll_follow_off()
					follow_pause = randf_range(0.4, 2.0)
		State.FOOD:
			if not is_instance_valid(target) or target.is_queued_for_deletion() or (not _is_item(target) and target.cleared):
				state = State.IDLE
				search_left = 0.3
			else:
				hopping = true
				if _step_to(target.position + Vector2(0, 6), RUN_SPEED, delta) or position.distance_to(target.position) <= REACH:
					if _is_item(target):
						state = State.EAT
						eat_left = EAT_TIME
					else:
						state = State.ATTACK
						attack_left = ATTACK_INTERVAL
		State.EAT:
			eat_left -= delta
			if eat_left <= 0.0:
				if is_instance_valid(target) and not target.is_queued_for_deletion():
					target.count -= 1 # one bite of the stack
					if target.count <= 0:
						target.remove_from_group("drops")
						target.queue_free()
				hunger_left = randf_range(HUNGER_MIN, HUNGER_MAX)
				state = State.IDLE
				pause_left = randf_range(1.0, 3.0)
		State.ATTACK:
			attack_left -= delta
			if attack_left <= 0.0:
				attack_left = ATTACK_INTERVAL
				if not is_instance_valid(target) or target.cleared or target.hit():
					state = State.IDLE
					search_left = 0.6 # let the food drop, then go eat it
	if hopping:
		offset.y = BASE_Y - absf(sin(phase)) * 5.0
	elif state == State.EAT:
		offset.y = BASE_Y + absf(sin(eat_left * 14.0)) * 1.5 # nibbling
	elif state == State.ATTACK:
		offset.y = BASE_Y - maxf(0.0, sin(attack_left / ATTACK_INTERVAL * PI)) * 3.0
	else:
		offset.y = BASE_Y

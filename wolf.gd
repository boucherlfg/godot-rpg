extends Sprite2D
## A wolf that lives at a den. It wanders around the den. Every HUNGER_MIN-HUNGER_MAX seconds it gets
## hungry: it goes for the nearest meat or bone lying around; if there is none it hunts the nearest
## rabbit. While hungry it is jittery: it also attacks any other living thing that comes close, except
## someone holding food it eats (or its friend). A wolf fights back against anything that attacks it (it keeps after the attacker for
## AGGRO_TIME seconds after the last hit). Dies after hit_points hits and drops what data/props/wolf.tres says.

signal died(wolf: Node2D, prop_id: String)

enum State { IDLE, WALK, FOOD, EAT, HUNT, FIGHT, FOLLOW }

const SHEET: Texture2D = preload("res://assets/wolf.png")
const Health := preload("res://health.gd")
const Data := preload("res://data/data.gd")
const Terrain := preload("res://terrain.gd")
const Pather := preload("res://pather.gd")
const DATA: Resource = preload("res://data/props/wolf.tres")
const WANDER_RADIUS := 200.0
const WALK_SPEED := 50.0
const RUN_SPEED := 195.0
const SEEK_RANGE := 650.0
const REACH := 26.0
const EAT_TIME := 1.5
const BITE_INTERVAL := 0.8
const FRIENDLY_TIME := 60.0
const FOLLOW_STOP := 70.0
const JITTER_RANGE := 100.0 # a hungry wolf attacks any living thing this close
const HUNGER_MIN := 40.0
const HUNGER_MAX := 80.0
const AGGRO_TIME := 8.0
const AGGRO_RANGE := 700.0
const BLOCKED_GIVE_UP := 1.0 # seconds blocked by water before it stops going there
const BASE_Y := -7.0

var home: Node2D
var diet := "meat" # what feeds it (ItemData.food)
var friend: Node2D = null # the one who fed it
var follow_off := _roll_follow_off() # where it stands around its friend (re-rolled each time it gets there)
var follow_pause := 0.0
var friendly_left := 0.0 # seconds it stays friendly (follows `friend`)
var state := State.IDLE
var species: String = DATA.species
var hp: int = DATA.hit_points
var cleared := false # dead
var dest := Vector2.ZERO
var target: Node2D = null
var aggro: Node2D = null # whoever attacked it last
var aggro_left := 0.0
var pause_left := randf_range(0.5, 3.0)
var hunger_left := randf_range(HUNGER_MIN, HUNGER_MAX)
var search_left := 0.0
var jitter_left := 0.0
var eat_left := 0.0
var bite_left := 0.0
var phase := 0.0
var pather := Pather.new()
var blocked_t := 0.0


func _init() -> void:
	texture = SHEET
	add_to_group("wolves")
	add_to_group("animals")
	add_to_group("living")


func tooltip_title() -> String:
	return "Wolf (%s%s)" % [Health.label(hp, DATA.hit_points), ", friendly" if is_friendly() else ""]


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-26, -30), Vector2(52, 34)).has_point(p)


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)


## Called by whoever is about to hit it: the wolf will go after them (and stops being friendly).
func attacked_by(attacker: Node2D) -> void:
	if attacker == friend:
		friendly_left = 0.0 # it only stops trusting the one who hit it
	aggro = attacker
	aggro_left = AGGRO_TIME


## The wolf's friend was attacked by `attacker`: a friendly wolf goes after it.
func defend(who: Node2D, attacker: Node2D) -> void:
	if is_friendly() and friend == who and attacker != self and attacker != who and _alive(attacker):
		aggro = attacker
		aggro_left = AGGRO_TIME


## One hit. Returns true if it killed the wolf.
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)
	if hp > 0:
		return false
	cleared = true
	for g in ["wolves", "animals", "living"]:
		remove_from_group(g)
	died.emit(self, species)
	queue_free()
	return true


func _alive(n) -> bool: # untyped: n may be an already freed object
	return is_instance_valid(n) and not n.is_queued_for_deletion() and not ("cleared" in n and n.cleared)


func is_friendly() -> bool:
	return friendly_left > 0.0 and is_instance_valid(friend)


## Fed by `feeder`: healed, friendly for FRIENDLY_TIME more seconds, and no longer hungry.
func feed(feeder: Node2D) -> void:
	friend = feeder
	friendly_left += FRIENDLY_TIME
	hp = mini(DATA.hit_points, hp + maxi(1, Data.item(feeder.attack_tool).heal)) # a good meal heals
	hunger_left = randf_range(HUNGER_MIN, HUNGER_MAX)


func is_hungry() -> bool:
	return hunger_left <= 0.0


## Nearest meat/bone on the ground, else the nearest rabbit (or null).
func _find_food() -> Node2D:
	var best: Node2D = null
	var best_d := SEEK_RANGE * SEEK_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		var sq := position.distance_squared_to(d.position)
		if sq < best_d and Data.item(d.item).food == "meat": # (distance first: it is far cheaper than the data lookup)
			best_d = sq
			best = d
	if best != null:
		return best
	best_d = SEEK_RANGE * SEEK_RANGE
	for r in get_tree().get_nodes_in_group("rabbits"):
		var sq := position.distance_squared_to(r.position)
		if sq < best_d:
			best_d = sq
			best = r
	return best


## While hungry: the nearest living thing (not a wolf, not its friend, not someone offering it food)
## that is within JITTER_RANGE, or null.
func _jitter_victim() -> Node2D:
	var best: Node2D = null
	var best_d := JITTER_RANGE * JITTER_RANGE
	for n in get_tree().get_nodes_in_group("living"):
		var sq := position.distance_squared_to(n.position)
		if sq >= best_d or n == self: # (distance first: most of them are far away)
			continue
		if n.is_in_group("wolves") or not n.has_method("hit") and not n.has_method("take_hit"):
			continue
		if (n == friend and is_friendly()) or _offers_food(n):
			continue
		best_d = sq
		best = n
	return best


func _offers_food(n) -> bool:
	return is_instance_valid(n) and n.has_method("offers_food") and n.offers_food(diet)


func _roll_follow_off() -> Vector2:
	return Vector2.from_angle(randf() * TAU) * randf_range(FOLLOW_STOP * 0.7, FOLLOW_STOP * 2.2)


## Blocked by water for too long: forget where it was going.
func _give_up() -> void: # (the target is left alone: the code that was walking to it may still read it this frame)
	state = State.IDLE
	aggro = null
	pause_left = 1.0


func _step_to(p: Vector2, speed: float, delta: float) -> bool:
	var aim := pather.waypoint(position, p, delta) # (straight at it, or around the water)
	var to := aim - position
	if absf(to.x) > 1.0:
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
	phase += delta * speed * 0.1
	return false


func _bite(victim: Node2D) -> bool:
	if victim.has_method("take_hit"): # the player: gets knocked back
		victim.take_hit(position, 1, self)
		return false
	if victim.has_method("attacked_by"):
		victim.attacked_by(self)
	return victim.hit()


func _process(delta: float) -> void:
	var hopping := false
	if state != State.EAT:
		hunger_left -= delta
	if friendly_left > 0.0:
		friendly_left -= delta
		if aggro == friend:
			aggro = null # a friend doesn't fight its friend
		if state != State.FOLLOW and aggro == null and is_friendly():
			state = State.FOLLOW
			target = null
	if state == State.FOLLOW and not is_friendly():
		state = State.IDLE
		friendly_left = 0.0
	# Fight back against whoever hit it.
	if aggro != null:
		aggro_left -= delta
		if not _alive(aggro) or aggro_left <= 0.0 or position.distance_to(aggro.position) > AGGRO_RANGE:
			aggro = null
			if state == State.FIGHT:
				state = State.IDLE
		elif state != State.FIGHT:
			state = State.FIGHT
			target = aggro
	# Jittery when hungry: lashes out at whatever comes close.
	if is_hungry() and (state == State.IDLE or state == State.WALK or state == State.FOOD):
		jitter_left -= delta
		if jitter_left <= 0.0:
			jitter_left = 0.2
			var victim := _jitter_victim()
			if victim != null:
				target = victim
				state = State.HUNT
	match state:
		State.IDLE, State.WALK:
			if is_hungry():
				search_left -= delta
				if search_left <= 0.0:
					search_left = 2.0
					target = _find_food()
					if target != null:
						state = State.FOOD if target.is_in_group("drops") else State.HUNT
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
		State.FOLLOW:
			var spot := friend.position + follow_off # each follower keeps its own spot, so they don't pile up
			var d := position.distance_to(spot)
			if d > 8.0:
				hopping = true
				_step_to(spot, RUN_SPEED if d > 240.0 else WALK_SPEED * 2.4, delta)
			else: # it got there: after a short rest, picks another spot around its friend
				follow_pause -= delta
				if follow_pause <= 0.0:
					follow_off = _roll_follow_off()
					follow_pause = randf_range(0.4, 2.0)
		State.FOOD:
			if not _alive(target):
				state = State.IDLE
				search_left = 0.3
			else:
				hopping = true
				if _step_to(target.position + Vector2(0, 6), RUN_SPEED, delta) or position.distance_to(target.position) <= REACH:
					state = State.EAT
					eat_left = EAT_TIME
		State.EAT:
			eat_left -= delta
			if eat_left <= 0.0:
				if _alive(target):
					target.count -= 1 # one bite of the stack
					if target.count <= 0:
						target.remove_from_group("drops")
						target.queue_free()
				hunger_left = randf_range(HUNGER_MIN, HUNGER_MAX)
				state = State.IDLE
				pause_left = randf_range(1.0, 3.0)
		State.HUNT, State.FIGHT:
			if not _alive(target) or ("dead" in target and target.dead) or (state == State.HUNT and _offers_food(target)):
				state = State.IDLE
				search_left = 0.6 # let the meat drop, then go eat it
			else:
				var close := position.distance_to(target.position) <= REACH
				if not close:
					hopping = true
					_step_to(target.position, RUN_SPEED, delta)
					bite_left = minf(bite_left, BITE_INTERVAL * 0.5)
				else:
					bite_left -= delta
					if bite_left <= 0.0:
						bite_left = BITE_INTERVAL
						if _bite(target):
							state = State.IDLE
							search_left = 0.6
	if hopping:
		offset.y = BASE_Y - absf(sin(phase)) * 3.0
	elif state == State.EAT:
		offset.y = BASE_Y + absf(sin(eat_left * 12.0)) * 1.5
	elif state == State.HUNT or state == State.FIGHT:
		offset.y = BASE_Y - maxf(0.0, sin(bite_left / BITE_INTERVAL * PI)) * 4.0
	else:
		offset.y = BASE_Y

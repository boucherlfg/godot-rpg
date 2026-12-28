extends Sprite2D
## A skeleton that climbs out of a grave. It stands around its grave and attacks anything living (except other
## skeletons) that comes within guard_range of the tomb, chasing it until it dies or gets beyond leash from the
## grave, then goes back. It also fights back against whatever hits it. Dies after hit_points hits and drops
## what data/props/skeleton.tres says. When there are already too many graves around (see main.gd grave_room)
## it leaves the bones alone.

signal died(skeleton: Node2D, prop_id: String)
signal buried(pos: Vector2) # it buried a bone here: a new grave

enum State { IDLE, WALK, CHASE, FETCH, BURY }

const SHEET: Texture2D = preload("res://assets/skeleton.png")
const Health := preload("res://health.gd")
const Data := preload("res://data/data.gd")
const Terrain := preload("res://terrain.gd")
const Pather := preload("res://pather.gd")
const DATA: Resource = preload("res://data/props/skeleton.tres")
const WANDER_RADIUS := 70.0
const WALK_SPEED := 40.0
const RUN_SPEED := 120.0
const GUARD_RANGE := 130.0 # anything this close to the grave gets attacked
const LEASH := 320.0 # it gives up a chase this far from the grave
const REACH := 30.0
const BITE_INTERVAL := 1.0
const BONE_RANGE := 320.0 # it grabs bones lying this close to its grave
const BURY_TIME := 1.5
const BLOCKED_GIVE_UP := 1.0 # seconds blocked by water before it stops going there
const BASE_Y := -7.0

var home: Node2D # its grave
var diet := "" # eats nothing (animals have a diet so the player can feed them)
var species: String = DATA.species
var hp: int = DATA.hit_points
var cleared := false
var state := State.IDLE
var dest := Vector2.ZERO
var target: Node2D = null
var pause_left := randf_range(0.5, 3.0)
var scan_left := 0.0
var bone_scan_left := randf_range(1.0, 4.0)
var bury_left := 0.0
var bite_left := 0.0
var phase := 0.0
var wander_radius := WANDER_RADIUS # (golems and treants guard a bigger or smaller area)
var guard_range := GUARD_RANGE
var leash := LEASH
var base_y := BASE_Y
var pather := Pather.new()
var blocked_t := 0.0


func _init() -> void:
	texture = SHEET
	add_to_group("skeletons")
	add_to_group("animals")
	add_to_group("living")


func tooltip_title() -> String:
	return "Skeleton (%s)" % Health.label(hp, DATA.hit_points)


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-22, -44), Vector2(44, 48)).has_point(p)


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)


func _alive(n) -> bool: # untyped: n may be an already freed object
	return is_instance_valid(n) and not n.is_queued_for_deletion() and not ("cleared" in n and n.cleared)


## Called by whoever is about to hit it: it turns on them (if they are within reach of its grave).
func attacked_by(attacker: Node2D) -> void:
	if _alive(attacker) and _alive(home) and attacker.position.distance_to(home.position) <= leash:
		target = attacker
		state = State.CHASE


## One hit. Returns true if it killed the skeleton.
func hit() -> bool:
	if cleared:
		return false
	hp -= 1
	modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)
	if hp > 0:
		return false
	cleared = true
	for g in ["skeletons", "animals", "living"]:
		remove_from_group(g)
	died.emit(self, species)
	queue_free()
	return true


## The nearest living thing (not a skeleton) within guard_range of the grave, or null.
func _intruder() -> Node2D:
	var best: Node2D = null
	var best_d := guard_range * guard_range
	for n in get_tree().get_nodes_in_group("living"):
		if n.is_in_group("skeletons") or (not n.has_method("hit") and not n.has_method("take_hit")):
			continue
		var sq := home.position.distance_squared_to(n.position)
		if sq < best_d:
			best_d = sq
			best = n
	return best


## The nearest bone lying on the ground within BONE_RANGE of the grave, or null.
func _find_bone() -> Node2D:
	var best: Node2D = null
	var best_d := BONE_RANGE * BONE_RANGE
	for d in get_tree().get_nodes_in_group("drops"):
		if not Data.is_remains(d.item) or not d.can_pick():
			continue
		var sq := home.position.distance_squared_to(d.position)
		if sq < best_d:
			best_d = sq
			best = d
	return best


## Blocked by water for too long: forget where it was going.
func _give_up() -> void: # (the target is left alone: the code that was walking to it may still read it this frame)
	state = State.IDLE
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
	phase += delta * speed * 0.12
	return false


func _bite(victim: Node2D) -> bool:
	if victim.has_method("take_hit"): # the player
		victim.take_hit(position, 1, self)
		return false
	if victim.has_method("attacked_by"):
		victim.attacked_by(self)
	return victim.hit()


func _process(delta: float) -> void:
	if not _alive(home): # its grave was destroyed: it crumbles
		cleared = true
		for g in ["skeletons", "animals", "living"]:
			remove_from_group(g)
		queue_free()
		return
	var hopping := false
	if state != State.CHASE:
		scan_left -= delta
		if scan_left <= 0.0:
			scan_left = 0.2
			var intruder := _intruder()
			if intruder != null:
				target = intruder
				state = State.CHASE
	if state == State.IDLE or state == State.WALK:
		bone_scan_left -= delta
		if bone_scan_left <= 0.0:
			bone_scan_left = 2.0
			target = _find_bone() if get_parent().grave_room(position) else null # no bones fetched where graves are full
			if target != null:
				state = State.FETCH
	match state:
		State.FETCH:
			if not _alive(target) or not target.is_in_group("drops"):
				target = null
				state = State.IDLE
			else:
				hopping = true
				if _step_to(target.position, WALK_SPEED * 2.0, delta) or position.distance_to(target.position) <= 6.0:
					target.count -= 1 # grabs one bone
					if target.count <= 0:
						target.remove_from_group("drops")
						target.queue_free()
					target = null
					state = State.BURY
					bury_left = BURY_TIME
		State.BURY:
			bury_left -= delta
			if bury_left <= 0.0:
				if get_parent().grave_room(position): # (main refuses too, if a neighbour's area filled up meanwhile)
					buried.emit(position + Vector2(0, -2))
				state = State.IDLE
				pause_left = randf_range(1.0, 3.0)
		State.IDLE:
			pause_left -= delta
			if pause_left <= 0.0:
				var a := randf() * TAU
				dest = home.position + Vector2(cos(a), sin(a)) * sqrt(randf()) * wander_radius + Vector2(0, 20)
				state = State.WALK
		State.WALK:
			hopping = true
			if _step_to(dest, WALK_SPEED, delta):
				state = State.IDLE
				pause_left = randf_range(1.5, 4.0)
		State.CHASE:
			if not _alive(target) or ("dead" in target and target.dead) or target.position.distance_to(home.position) > leash:
				target = null
				dest = home.position + Vector2(0, 20)
				state = State.WALK # walks back to the tomb
			else:
				if position.distance_to(target.position) > REACH:
					hopping = true
					_step_to(target.position, RUN_SPEED, delta)
					bite_left = minf(bite_left, BITE_INTERVAL * 0.5)
				else:
					bite_left -= delta
					if bite_left <= 0.0:
						bite_left = BITE_INTERVAL
						if _bite(target):
							target = null
							state = State.IDLE
	if hopping:
		offset.y = base_y - absf(sin(phase)) * 3.0
	elif state == State.BURY: # digging
		offset.y = base_y + absf(sin(bury_left * 10.0)) * 1.5
	elif state == State.CHASE:
		offset.y = base_y - maxf(0.0, sin(bite_left / BITE_INTERVAL * PI)) * 4.0
	else:
		offset.y = base_y

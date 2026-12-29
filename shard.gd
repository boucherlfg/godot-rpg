extends Sprite2D
## A shard of the player's lost godly power, lying in the world guarded by golems. Right-click it to take it:
## the player regains the power it holds (see player.gd `powers`, main.gd for what each one unlocks).

signal golem_wanted(shard: Node2D) # a guard is missing: main raises a new golem

const RESPAWN_MIN := 60.0 # seconds before a missing golem is replaced (while the shard is still there)
const RESPAWN_MAX := 120.0
const TEXTURES := {
	"time": preload("res://assets/shard_time.png"),
	"sight": preload("res://assets/shard_sight.png"),
	"creation": preload("res://assets/shard_creation.png"),
	"life": preload("res://assets/shard_life.png"),
}
const NAMES := {"time": "Shard of Time", "sight": "Shard of Sight", "creation": "Shard of Creation", "life": "Shard of Life"}

var power := "time"
var cleared := false # taken
var t := randf() * TAU
var max_golems := 3
var golems: Array[Node2D] = []
var spawn_left := randf_range(RESPAWN_MIN, RESPAWN_MAX)


func live_golems() -> int:
	golems = golems.filter(func(g): return is_instance_valid(g) and not g.cleared)
	return golems.size()


func setup(p: String) -> void:
	power = p
	texture = TEXTURES[p]
	add_to_group("shards")


func tooltip_title() -> String:
	return NAMES[power]


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-30, -66), Vector2(60, 70)).has_point(p)


func contains_point(p: Vector2) -> bool:
	return not cleared and hover_contains(p)


## The player takes it. Returns the power it held.
func collect() -> String:
	cleared = true
	remove_from_group("shards")
	queue_free()
	return power


func _process(delta: float) -> void:
	if live_golems() < max_golems:
		spawn_left -= delta
		if spawn_left <= 0.0:
			spawn_left = randf_range(RESPAWN_MIN, RESPAWN_MAX)
			golem_wanted.emit(self)
	else:
		spawn_left = randf_range(RESPAWN_MIN, RESPAWN_MAX)
	t += delta
	offset.y = -14.0 + sin(t * 2.0) * 3.0 # hovers
	modulate = Color(1, 1, 1).lerp(Color(1.3, 1.3, 1.3), 0.5 + 0.5 * sin(t * 3.0)) # pulses

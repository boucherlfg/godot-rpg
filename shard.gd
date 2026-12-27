extends Sprite2D
## A shard of the player's lost godly power, lying in the world guarded by golems. Right-click it to take it:
## the player regains the power it holds (see player.gd `powers`, main.gd for what each one unlocks).

const TEXTURES := {
	"time": preload("res://assets/shard_time.png"),
	"sight": preload("res://assets/shard_sight.png"),
}
const NAMES := {"time": "Shard of Time", "sight": "Shard of Sight"}

var power := "time"
var cleared := false # taken
var t := randf() * TAU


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
	t += delta
	offset.y = -14.0 + sin(t * 2.0) * 3.0 # hovers
	modulate = Color(1, 1, 1).lerp(Color(1.3, 1.3, 1.3), 0.5 + 0.5 * sin(t * 3.0)) # pulses

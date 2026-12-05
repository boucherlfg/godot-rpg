extends Node2D
## One-shot effect where the player (re)appears: a beam of light, an expanding ring and rising sparkles.

const DURATION := 1.2
const SPARKS := 14

var age := 0.0
var sparks: Array = [] # {angle, dist, speed, size}


func _ready() -> void:
	z_index = 20
	for i in SPARKS:
		sparks.append({"angle": randf() * TAU, "dist": randf_range(8.0, 38.0), "speed": randf_range(60.0, 130.0), "size": randf_range(2.0, 4.0)})


func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := age / DURATION # 0 -> 1
	var fade := 1.0 - k
	# beam: starts wide and bright, narrows to nothing
	var w := 34.0 * (1.0 - k) * (1.0 - k)
	draw_rect(Rect2(-w / 2.0, -150.0 * minf(1.0, k * 4.0 + 0.3), w, 150.0 * minf(1.0, k * 4.0 + 0.3)), Color(1.0, 0.97, 0.7, 0.55 * fade))
	draw_rect(Rect2(-w / 5.0, -170.0 * minf(1.0, k * 4.0 + 0.3), w * 0.4, 170.0 * minf(1.0, k * 4.0 + 0.3)), Color(1, 1, 1, 0.8 * fade))
	# ground ring (flattened so it lies on the ground)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 12.0 + 70.0 * sqrt(k), 0.0, TAU, 40, Color(0.7, 0.9, 1.0, 0.9 * fade), 3.0)
	draw_arc(Vector2.ZERO, 6.0 + 44.0 * sqrt(k), 0.0, TAU, 32, Color(1.0, 0.95, 0.6, 0.7 * fade), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# sparkles drift up from around the spot
	for s in sparks:
		var p := Vector2(cos(s["angle"]) * s["dist"], sin(s["angle"]) * s["dist"] * 0.45 - age * s["speed"])
		var a: float = clampf(fade * 1.4, 0.0, 1.0)
		draw_rect(Rect2(p - Vector2(s["size"], s["size"]) / 2.0, Vector2(s["size"], s["size"])), Color(1.0, 0.95, 0.65, a))

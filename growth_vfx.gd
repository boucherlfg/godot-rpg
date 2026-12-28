extends Node2D
## The power of Growth at work: for DURATION seconds green motes spiral up around the target and a ring gathers on the
## ground, ending in a burst of leaves. Emits `finished` when the second is up (that is when the target grows).

signal finished

const DURATION := 1.0
const MOTES := 12

var age := 0.0
var done := false
var motes: Array = [] # {phase, radius, speed, size}


func _ready() -> void:
	z_index = 20
	for i in MOTES:
		motes.append({"phase": randf() * TAU, "radius": randf_range(14.0, 36.0), "speed": randf_range(1.5, 3.0), "size": randf_range(2.0, 4.0)})


func _process(delta: float) -> void:
	age += delta
	queue_redraw()
	if age >= DURATION and not done:
		done = true
		finished.emit()
	if age >= DURATION + 0.3: # a short afterglow (the burst), then it is gone
		queue_free()


func _draw() -> void:
	var k := clampf(age / DURATION, 0.0, 1.0)
	if age < DURATION:
		# a ring gathers on the ground (flattened), tightening towards the target
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 60.0 * (1.0 - k) + 12.0, 0.0, TAU, 36, Color(0.55, 1.0, 0.5, 0.35 + 0.5 * k), 2.5)
		draw_arc(Vector2.ZERO, 36.0 * (1.0 - k) + 8.0, 0.0, TAU, 28, Color(0.85, 1.0, 0.7, 0.3 + 0.4 * k), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# motes spiral up
		for m in motes:
			var a: float = m["phase"] + age * m["speed"] * 3.0
			var r: float = m["radius"] * (1.0 - 0.6 * k)
			var p := Vector2(cos(a) * r, sin(a) * r * 0.45 - 8.0 - k * 60.0 * (0.5 + float(m["speed"]) / 3.0))
			draw_rect(Rect2(p - Vector2(m["size"], m["size"]) / 2.0, Vector2(m["size"], m["size"])), Color(0.7, 1.0, 0.55, 0.9))
		# a soft glow grows on the target
		draw_circle(Vector2(0, -20), 10.0 + 26.0 * k, Color(0.6, 1.0, 0.5, 0.10 + 0.12 * k))
	else:
		var b := (age - DURATION) / 0.3 # the burst: leaves fly out
		for i in 10:
			var ang := TAU * i / 10.0
			var p := Vector2(cos(ang), sin(ang) * 0.6) * (10.0 + 50.0 * b) + Vector2(0, -20.0 - 10.0 * b)
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.75, 1.0, 0.5, 1.0 - b))
		draw_circle(Vector2(0, -20), 30.0 * (1.0 + b), Color(0.8, 1.0, 0.65, 0.35 * (1.0 - b)))

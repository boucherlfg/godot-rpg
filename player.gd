extends Node2D
## A clothed character drawn in code. Click (or hold) the left mouse button
## to walk toward the cursor.

signal target_set(pos: Vector2)

const SPEED := 220.0

var target := Vector2.ZERO
var moving := false
var facing := 1.0
var walk_t := 0.0


func _ready() -> void:
	target = position


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_set_target(get_global_mouse_position())
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_set_target(get_global_mouse_position())


func _set_target(p: Vector2) -> void:
	target = p
	moving = true
	target_set.emit(p)


func _process(delta: float) -> void:
	if moving:
		var to := target - position
		var step := SPEED * delta
		if to.length() <= step:
			position = target
			moving = false
		else:
			position += to.normalized() * step
			if absf(to.x) > 1.0:
				facing = signf(to.x)
		walk_t += delta * 12.0
	else:
		walk_t = 0.0
	queue_redraw()


func _draw() -> void:
	var swing := sin(walk_t) if moving else 0.0
	var bob := -absf(sin(walk_t)) * 3.0 if moving else 0.0
	var f := facing

	# Shadow
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 16, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, bob), 0, Vector2(f, 1))

	var skin := Color("f1c27d")
	var shirt := Color("3b6fd1")
	var pants := Color("5a4632")
	var shoes := Color("2b2b2b")
	var hair := Color("3a2414")

	# Legs (pants) + shoes
	for side in [-1, 1]:
		var lx: float = side * 5.0
		var lift: float = swing * side * 4.0
		draw_rect(Rect2(lx - 3, -16, 6, 14 + minf(lift, 0.0)), pants)
		draw_rect(Rect2(lx - 4 + (2 if side > 0 else 0), -3 + minf(lift, 0.0), 8, 4), shoes)

	# Back arm (skin hand, shirt sleeve)
	var arm := swing * 5.0
	draw_rect(Rect2(-12, -40 + arm * 0.3, 5, 14), shirt)
	draw_rect(Rect2(-12, -27 + arm * 0.3, 5, 4), skin)

	# Torso (shirt) with belt
	draw_rect(Rect2(-9, -42, 18, 26), shirt)
	draw_rect(Rect2(-9, -20, 18, 3), Color("2a2a2a"))
	draw_rect(Rect2(-3, -42, 6, 3), skin) # collar / neck

	# Front arm
	draw_rect(Rect2(7, -40 - arm * 0.3, 5, 14), shirt)
	draw_rect(Rect2(7, -27 - arm * 0.3, 5, 4), skin)

	# Head
	draw_circle(Vector2(0, -52), 10, skin)
	# Hair
	draw_arc(Vector2(0, -53), 10.5, PI, TAU, 16, hair, 5.0)
	draw_rect(Rect2(-10, -58, 20, 4), hair)
	# Eye (faces right in local space)
	draw_circle(Vector2(4, -52), 1.5, Color.BLACK)

	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

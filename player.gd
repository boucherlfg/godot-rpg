extends Node2D
## Sprite-based character with a front and a back sprite. Click (or hold) the
## left mouse button to walk toward the cursor; a sine-wave sway is the walk animation.

signal target_set(pos: Vector2)

const SPEED := 220.0
const FRAME_H := 28
const SPRITE_SCALE := 3.0
const SWAY_ANGLE := deg_to_rad(8.0)
const SWAY_SPEED := 14.0 # radians/sec of the sine phase

const FRONT := 0
const BACK := 1

var target := Vector2.ZERO
var moving := false
var phase := 0.0

var sprite := Sprite2D.new()


func _ready() -> void:
	target = position
	sprite.texture = preload("res://assets/player.png")
	sprite.hframes = 2
	sprite.frame = FRONT
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	# Feet (sprite bottom minus the 2px margin) sit on the origin, which is also the rotation pivot.
	sprite.offset = Vector2(0, -(FRAME_H / 2.0 - 2.0))
	add_child(sprite)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_set_target(get_global_mouse_position())
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_set_target(get_global_mouse_position())


func _set_target(p: Vector2) -> void:
	target = p
	moving = true
	target_set.emit(p)


func _push_out_of_trees() -> void:
	# Trunks are circles; slide around them instead of walking through.
	var min_dist := 14.0 + 8.0 # tree radius + player radius
	for t in get_tree().get_nodes_in_group("trees"):
		var off := position - (t as Node2D).position
		var d := off.length()
		if d < min_dist:
			position = (t as Node2D).position + (off / d if d > 0.001 else Vector2.DOWN) * min_dist


func _process(delta: float) -> void:
	if moving:
		var to := target - position
		var step := SPEED * delta
		if to.length() <= step:
			position = target
			moving = false
		else:
			position += to.normalized() * step
			if absf(to.y) > 1.0:
				sprite.frame = BACK if to.y < 0.0 else FRONT
		_push_out_of_trees()
		phase += delta * SWAY_SPEED
		sprite.rotation = sin(phase) * SWAY_ANGLE
	else:
		# Ease back upright.
		phase = 0.0
		sprite.rotation = lerp_angle(sprite.rotation, 0.0, minf(1.0, delta * 15.0))

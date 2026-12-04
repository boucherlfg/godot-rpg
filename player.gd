extends Node2D
## Sprite-based character. Click (or hold) the left mouse button to walk
## toward the cursor.

signal target_set(pos: Vector2)

const SPEED := 220.0
const FRAME_SIZE := Vector2i(20, 28)
const FRAME_COUNT := 5 # 0 = idle, 1-4 = walk cycle
const SPRITE_SCALE := 3.0

var target := Vector2.ZERO
var moving := false

@onready var sprite: AnimatedSprite2D = AnimatedSprite2D.new()


func _ready() -> void:
	target = position
	var sheet: Texture2D = preload("res://assets/player.png")
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 9)
	frames.set_animation_loop("walk", true)
	for i in FRAME_COUNT:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * FRAME_SIZE.x, 0, FRAME_SIZE.x, FRAME_SIZE.y)
		if i == 0:
			frames.add_frame("idle", atlas)
		else:
			frames.add_frame("walk", atlas)
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	# Feet (sprite bottom, minus 2px outline margin) sit on the node origin.
	sprite.offset = Vector2(0, -(FRAME_SIZE.y / 2.0 - 2.0))
	add_child(sprite)
	sprite.play("idle")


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
				sprite.flip_h = to.x < 0.0 # sprite art faces right
	var anim := "walk" if moving else "idle"
	if sprite.animation != anim:
		sprite.play(anim)

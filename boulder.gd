extends Sprite2D
## A boulder: a solid obstacle with one of three looks. Walk around it.

const SHEET: Texture2D = preload("res://assets/boulder.png")
const FRAMES := 3

var radius := 20.0 # collision radius (pixels)
var cleared := false # solids share this flag with trees; boulders are always there


func _init() -> void:
	texture = SHEET
	hframes = FRAMES
	frame = randi() % FRAMES
	add_to_group("boulders")
	add_to_group("solids")

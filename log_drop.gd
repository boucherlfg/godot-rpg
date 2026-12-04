extends Sprite2D
## A log lying on the ground. The player picks it up by walking near it.

const PICKUP_DELAY := 0.5

var item := "log"
var age := 0.0


func _ready() -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/items.png")
	atlas.region = Rect2(16, 0, 16, 16)
	texture = atlas
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(2, 2)
	offset = Vector2(0, -6)
	add_to_group("drops")


func can_pick() -> bool:
	return age >= PICKUP_DELAY


func _process(delta: float) -> void:
	age += delta

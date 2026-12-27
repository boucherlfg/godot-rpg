extends Sprite2D
## An item lying on the ground (log, leaf, branch, berry). The player picks it up by
## walking near it. Set `item` (and optionally `lifetime`) before adding it to the tree.

const PICKUP_DELAY := 0.5
const FADE_TIME := 5.0
const Data := preload("res://data/data.gd")
const BONE_LIFETIME := 60.0 # bones nobody takes crumble away after a minute

var item := "log"
var count := 1 # a stack dropped from the inventory can hold several
var armed := true # items dropped by the player stay put until the player has walked away from them
var lifetime := INF # seconds until it disappears; logs from chopping never expire
var age := 0.0


func _ready() -> void:
	if Data.is_remains(item): # bones
		lifetime = minf(lifetime, BONE_LIFETIME)
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/items.png")
	atlas.region = Rect2(preload("res://inventory.gd").icon_index(item) * 16, 0, 16, 16)
	texture = atlas
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(2, 2)
	offset = Vector2(0, -6)
	add_to_group("drops")
	set_process(lifetime != INF or age < PICKUP_DELAY)


func can_pick() -> bool:
	return age >= PICKUP_DELAY


func tooltip_title() -> String:
	return preload("res://inventory.gd").display_name(item)


## The player right-clicks an item to pick it up.
func contains_point(p: Vector2) -> bool:
	return hover_contains(p)


func hover_contains(p: Vector2) -> bool:
	return Rect2(position + Vector2(-16, -22), Vector2(32, 32)).has_point(p)


func _process(delta: float) -> void:
	age += delta
	if lifetime == INF:
		if age >= PICKUP_DELAY:
			set_process(false)
		return
	var left := lifetime - age
	if left <= FADE_TIME:
		modulate.a = clampf(left / FADE_TIME, 0.0, 1.0)
	if left <= 0.0:
		remove_from_group("drops")
		queue_free()

extends Control
## The list of creatures the power of Life can spawn, under the buttons at the top right while the power is armed.
## Click one to choose it (the mouse wheel over the list changes the choice too). Each row shows how long the cast takes
## and how many of that kind you have alive out of how many you may have.

const CREATURES := ["rabbit", "skeleton", "goblin", "wolf", "villager", "treant", "golem"] # smallest first
const NAMES := {"rabbit": "Rabbit", "skeleton": "Skeleton", "goblin": "Goblin", "wolf": "Wolf", "villager": "Villager", "treant": "Treant", "golem": "Golem"}
const ICONS := {
	"rabbit": preload("res://assets/rabbit.png"), "skeleton": preload("res://assets/skeleton.png"), "goblin": preload("res://assets/goblin.png"),
	"wolf": preload("res://assets/wolf.png"), "villager": preload("res://assets/villager.png"), "treant": preload("res://assets/treant.png"),
	"golem": preload("res://assets/golem.png"),
}
const WIDTH := 270.0
const ROW := 40.0
const HEADER := 30.0
const FOOTER := 24.0
const MARGIN := 12.0

var world: Node2D # main: the limits and the counts
var choice := "rabbit"


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(WIDTH, HEADER + ROW * CREATURES.size() + FOOTER)
	visible = false
	get_viewport().size_changed.connect(_reposition)
	_reposition()


func _reposition() -> void:
	position = Vector2(get_viewport_rect().size.x - WIDTH - MARGIN, 86.0)


func contains(screen_pos: Vector2) -> bool:
	return visible and Rect2(position, size).has_point(screen_pos)


func select(species: String) -> void:
	if CREATURES.has(species):
		choice = species
		queue_redraw()


func _row_rect(i: int) -> Rect2:
	return Rect2(6, HEADER + ROW * i, WIDTH - 12, ROW - 4)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			for i in CREATURES.size():
				if _row_rect(i).has_point(event.position):
					select(CREATURES[i])
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			select(CREATURES[posmod(CREATURES.find(choice) - 1, CREATURES.size())])
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select(CREATURES[posmod(CREATURES.find(choice) + 1, CREATURES.size())])
	if event is InputEventMouseButton:
		accept_event() # no clicks fall through to the world


func _process(_delta: float) -> void:
	if visible:
		queue_redraw() # the counts change as creatures are spawned and die


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.92))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.75, 0.8, 0.7), false, 1.5)
	draw_string(font, Vector2(10, 21), "Life: choose a creature", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ff8fa8"))
	for i in CREATURES.size():
		var sp: String = CREATURES[i]
		var r := _row_rect(i)
		var chosen := sp == choice
		draw_rect(r, Color(0.2, 0.12, 0.16, 0.9) if chosen else Color(0.13, 0.13, 0.18, 0.8))
		draw_rect(r, Color("ffd54f") if chosen else Color(0.5, 0.5, 0.55, 0.5), false, 2.0 if chosen else 1.0)
		var tex: Texture2D = ICONS[sp]
		var s := minf(30.0 / tex.get_width(), 32.0 / tex.get_height())
		var isz := tex.get_size() * s
		draw_texture_rect(tex, Rect2(r.position + Vector2(5 + (32 - isz.x) / 2.0, 2 + (32 - isz.y) / 2.0), isz), false)
		draw_string(font, r.position + Vector2(46, 15), NAMES[sp], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		var count: int = world.life_count(sp) if world != null else 0
		var cap: int = world.LIFE_CAPS[sp] if world != null else 0
		var line := "%.1f s    %d / %d" % [world.LIFE_TIME[sp] if world != null else 1.0, count, cap]
		draw_string(font, r.position + Vector2(46, 31), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7) if count < cap else Color("ff9a70"))
	var total: int = world.life_count("") if world != null else 0
	var total_cap: int = world.LIFE_TOTAL_CAP if world != null else 0
	draw_string(font, Vector2(10, size.y - 7), "Yours alive: %d / %d (oldest fades when full)" % [total, total_cap], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.6))

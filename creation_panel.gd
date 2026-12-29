extends Control
## What the power of Creation does, as a list under the buttons at the top right while it is armed. The first row,
## "Grow", is the default: a right click makes an immature thing grow up. Any other row is a prop to place: a right click on
## a legal spot puts it there after its time. Click a row (or use the wheel over the list) to choose.

const CHOICES := ["", "plant", "bush", "berry_bush", "grave", "tree", "boulder"] # "" is Grow; the props smallest first
const NAMES := {"": "Grow (nothing chosen)", "tree": "Tree", "boulder": "Boulder", "bush": "Bush", "berry_bush": "Berry bush", "plant": "Wild plant", "grave": "Grave"}
const TEXTURES := {
	"tree": preload("res://assets/tree.png"), "boulder": preload("res://assets/boulder.png"), "bush": preload("res://assets/bush.png"),
	"berry_bush": preload("res://assets/bush.png"), "plant": preload("res://assets/wild_carrot_2.png"), "grave": preload("res://assets/grave.png"),
	"": preload("res://assets/sprout.png"),
}
const FRAMES := {"boulder": [3, 0], "bush": [3, 1], "berry_bush": [3, 2]} # sprite sheets: [frames, which one to show]
const WIDTH := 270.0
const ROW := 36.0
const HEADER := 30.0
const MARGIN := 12.0

var world: Node2D # main: the times
var choice := "" # "" = Grow


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(WIDTH, HEADER + ROW * CHOICES.size() + 8)
	visible = false
	get_viewport().size_changed.connect(_reposition)
	_reposition()


func _reposition() -> void:
	position = Vector2(get_viewport_rect().size.x - WIDTH - MARGIN, 86.0)


func contains(screen_pos: Vector2) -> bool:
	return visible and Rect2(position, size).has_point(screen_pos)


func select(kind: String) -> void:
	if CHOICES.has(kind):
		choice = kind
		queue_redraw()


func _row_rect(i: int) -> Rect2:
	return Rect2(6, HEADER + ROW * i, WIDTH - 12, ROW - 4)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			for i in CHOICES.size():
				if _row_rect(i).has_point(event.position):
					select(CHOICES[i])
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			select(CHOICES[posmod(CHOICES.find(choice) - 1, CHOICES.size())])
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select(CHOICES[posmod(CHOICES.find(choice) + 1, CHOICES.size())])
	if event is InputEventMouseButton:
		accept_event() # no clicks fall through to the world


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.92))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.75, 0.8, 0.7), false, 1.5)
	draw_string(font, Vector2(10, 21), "Creation: grow, or place a prop", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("9be564"))
	for i in CHOICES.size():
		var kind: String = CHOICES[i]
		var r := _row_rect(i)
		var chosen := kind == choice
		draw_rect(r, Color(0.12, 0.2, 0.12, 0.9) if chosen else Color(0.13, 0.13, 0.18, 0.8))
		draw_rect(r, Color("ffd54f") if chosen else Color(0.5, 0.5, 0.55, 0.5), false, 2.0 if chosen else 1.0)
		var tex: Texture2D = TEXTURES[kind]
		var src := Rect2(Vector2.ZERO, tex.get_size())
		if FRAMES.has(kind):
			src = Rect2(tex.get_width() / FRAMES[kind][0] * FRAMES[kind][1], 0, tex.get_width() / FRAMES[kind][0], tex.get_height())
		var s := minf(28.0 / src.size.x, 28.0 / src.size.y)
		var isz := src.size * s
		draw_texture_rect_region(tex, Rect2(r.position + Vector2(5 + (28 - isz.x) / 2.0, 2 + (28 - isz.y) / 2.0), isz), src)
		draw_string(font, r.position + Vector2(44, 14), NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		var line := "grows what is immature (1 s)" if kind == "" else "%.1f s" % (world.PROP_TIME[kind] if world != null else 1.0)
		draw_string(font, r.position + Vector2(44, 27), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.65))

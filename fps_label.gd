extends Label
## Debug readout at the top left: frames per second, the script process time per frame, and how much there is to draw.

const REFRESH := 0.25

var left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(10, 6)
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override("outline_size", 4)
	_refresh()


func _refresh() -> void:
	text = "FPS %d  (process %.1f ms, %d draw calls, %d nodes)" % [
		Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]


func _process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		left = REFRESH
		_refresh()

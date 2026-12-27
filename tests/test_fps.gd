extends "res://tests/test_base.gd"
## The debug FPS readout is shown at the top of the screen.

func run() -> void:
	var label: Label = null
	for n in main.get_children():
		if n is CanvasLayer:
			for c in n.get_children():
				if c.get_script() != null and c.get_script().resource_path.ends_with("fps_label.gd"):
					label = c
	check(label != null, "there is an FPS label")
	if label == null:
		return
	check(label.text.begins_with("FPS "), "it shows the frames per second")
	check(label.position.y < 40.0 and label.position.x < 100.0, "at the top left")
	check(label.visible and label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "visible and not in the way of clicks")

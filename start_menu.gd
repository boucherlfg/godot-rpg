extends Control
## The start menu: the game's name and a Spawn button. The world is paused until the player spawns.


signal spawned

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # the button must work while the world is paused
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = true
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.06, 0.85)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 36)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.add_child(box)
	var title := Label.new()
	title.text = "Retespege"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color("f0e6b8"))
	title.add_theme_color_override("font_outline_color", Color(0.11, 0.1, 0.14))
	title.add_theme_constant_override("outline_size", 12)
	box.add_child(title)
	var button := Button.new()
	button.name = "Spawn"
	button.text = "Spawn"
	button.custom_minimum_size = Vector2(220, 56)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(_on_spawn)
	box.add_child(button)


func _on_spawn() -> void:
	get_tree().paused = false
	spawned.emit()
	queue_free()

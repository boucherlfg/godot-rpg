extends Control
## Shown when the player dies: a dimmed screen with a Respawn button (the player comes back at the shrine).

var player: Node


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.0, 0.0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.add_child(box)
	var title := Label.new()
	title.text = "You died"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color("e8473f"))
	box.add_child(title)
	var button := Button.new()
	button.name = "Respawn"
	button.text = "Respawn"
	button.custom_minimum_size = Vector2(200, 52)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(_on_respawn)
	box.add_child(button)
	player.died.connect(func(): visible = true)


func _on_respawn() -> void:
	visible = false
	player.respawn()

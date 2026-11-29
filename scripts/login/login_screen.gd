extends Control


## Independent login / registration / first-character screen root.
## Startup owns authentication state and network requests; this scene owns the
## visual boundary so the login flow can be evolved without touching the lobby.

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func build_shell() -> PanelContainer:
	var background := ColorRect.new()
	background.color = Color("#080f19")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var glow_left := ColorRect.new()
	glow_left.color = Color(0.12, 0.28, 0.38, 0.18)
	glow_left.position = Vector2(-180, -220)
	glow_left.size = Vector2(620, 900)
	glow_left.rotation = -0.18
	add_child(glow_left)
	var glow_right := ColorRect.new()
	glow_right.color = Color(0.48, 0.31, 0.15, 0.10)
	glow_right.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	glow_right.anchor_left = 0.72
	glow_right.offset_left = 0
	glow_right.offset_right = 280
	glow_right.offset_top = -180
	glow_right.offset_bottom = 180
	add_child(glow_right)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_theme_constant_override("margin_left", 24)
	center.add_theme_constant_override("margin_right", 24)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(940, 570)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#111c28")
	panel_style.border_color = Color("#425466")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(18)
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	return panel

func style_input(field: LineEdit) -> void:
	field.custom_minimum_size.y = 44
	field.add_theme_color_override("font_color", Color("#edf2f5"))
	field.add_theme_color_override("font_placeholder_color", Color("#8295a4"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#172633")
	normal.border_color = Color("#3d5365")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(7)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = Color("#c4a36d")
	field.add_theme_stylebox_override("normal", normal)
	field.add_theme_stylebox_override("focus", focus)

func style_button(button: Button, primary: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#9c7947") if primary else Color("#263a49")
	normal.border_color = Color("#d0b27c") if primary else Color("#455c6e")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#b18d58") if primary else Color("#344c5d")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_color_override("font_color", Color("#fff8eb") if primary else Color("#d7e1e8"))
	button.add_theme_font_size_override("font_size", 14)

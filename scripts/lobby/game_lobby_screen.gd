extends Control


## Independent character-lobby scene root.
## Character data and API orchestration remain in Startup during this
## incremental extraction; the lobby presentation is mounted as its own scene.

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func build_shell() -> VBoxContainer:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#080d18")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 28)
	margins.add_theme_constant_override("margin_top", 22)
	margins.add_theme_constant_override("margin_right", 28)
	margins.add_theme_constant_override("margin_bottom", 22)
	add_child(margins)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#111a29")
	panel_style.border_color = Color("#34445d")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", panel_style)
	margins.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)
	return layout

func style_button(button: Button, primary: bool) -> void:
	button.custom_minimum_size.y = maxi(int(button.custom_minimum_size.y), 44)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#9c7947") if primary else Color("#1c2b3d")
	normal.border_color = Color("#d0b27c") if primary else Color("#40566d")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#b18d58") if primary else Color("#2b4055")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_color_override("font_color", Color("#fff8eb") if primary else Color("#cbd8e2"))
	button.add_theme_font_size_override("font_size", 14)

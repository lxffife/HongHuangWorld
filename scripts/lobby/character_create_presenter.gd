extends RefCounted
## First login creates only an unawakened soul body in the Underworld.
## Race, reincarnation route, and birth world are decided later by the rebirth flow.

static func build(container: VBoxContainer, login_screen: Control, _on_race_selected: Callable, on_create_pressed: Callable) -> Dictionary:
	var result: Dictionary = {}
	var title := Label.new()
	title.text = "幽冥初生 · 建立魂体"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#e9d7b8"))
	container.add_child(title)
	title.hide()

	var name_input := LineEdit.new()
	name_input.placeholder_text = "魂名 / 角色名（2–24 个字符）"
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	login_screen.call("style_input", name_input)
	container.add_child(name_input)
	name_input.hide()

	# Keep compatibility references for Startup's existing lobby wiring.
	# These controls are intentionally hidden: first-life creation has no race
	# or destination-world selection.
	var race_label := Label.new()
	race_label.text = "种族将在六道轮回时确定"
	container.add_child(race_label)
	race_label.hide()
	var race_select := OptionButton.new()
	container.add_child(race_select)
	race_select.hide()
	var cultivation_preview := Label.new()
	container.add_child(cultivation_preview)
	cultivation_preview.hide()
	var world_label := Label.new()
	world_label.text = "出生世界由轮回结果决定"
	container.add_child(world_label)
	world_label.hide()
	var world_select := OptionButton.new()
	container.add_child(world_select)
	world_select.hide()

	var action_button := Button.new()
	action_button.text = "诞生于幽冥魂池"
	action_button.disabled = true
	action_button.custom_minimum_size.y = 48
	action_button.pressed.connect(on_create_pressed)
	login_screen.call("style_button", action_button, true)
	container.add_child(action_button)
	action_button.hide()

	result["title"] = title
	result["name_input"] = name_input
	result["race_label"] = race_label
	result["race_select"] = race_select
	result["cultivation_preview"] = cultivation_preview
	result["world_label"] = world_label
	result["world_select"] = world_select
	result["action_button"] = action_button
	return result

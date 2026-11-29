extends RefCounted
## Builds the reincarnation form only. Eligibility and submission remain in Startup.

static func build(container: VBoxContainer, owner: Node, on_race_selected: Callable, on_route_selected: Callable, on_check_eligibility: Callable, on_submit: Callable) -> Dictionary:
	var result: Dictionary = {}
	var separator := HSeparator.new()
	container.add_child(separator)

	var title := Label.new()
	title.text = "转生殿 · 选择来世种族"
	title.add_theme_font_size_override("font_size", 18)
	container.add_child(title)
	var status := Label.new()
	status.text = "首次投胎可选择符合条件的种族，出生世界与地点由中心服自动匹配。此后普通转生默认继承前世的种族、世界和出生地；只有获得特殊机缘，才能主动改变被授权的项目。"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(status)
	var name_input := LineEdit.new()
	name_input.placeholder_text = "新肉身名称（2–24 个字符）"
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_child(name_input)
	var race_select := OptionButton.new()
	race_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	race_select.item_selected.connect(on_race_selected)
	container.add_child(race_select)
	var race_unlock_label := Label.new()
	race_unlock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	race_unlock_label.add_theme_color_override("font_color", Color("#d7c59a"))
	container.add_child(race_unlock_label)
	var route_label := Label.new()
	route_label.text = "出生世界与地点 · 中心服自动分配"
	container.add_child(route_label)
	var route_select := OptionButton.new()
	route_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_select.item_selected.connect(on_route_selected)
	route_select.hide()
	container.add_child(route_select)
	var route_description := Label.new()
	route_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route_description.add_theme_color_override("font_color", Color("#aab6cc"))
	container.add_child(route_description)
	var inheritance := Label.new()
	inheritance.text = "选择种族后，将显示灵魂吞噬资质对下一世出生属性的影响。"
	inheritance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inheritance.add_theme_color_override("font_color", Color("#d7c59a"))
	container.add_child(inheritance)
	var check_button := Button.new()
	check_button.text = "查询转生资格"
	check_button.pressed.connect(on_check_eligibility)
	container.add_child(check_button)
	var submit_button := Button.new()
	submit_button.text = "确认转生并创建新肉身"
	submit_button.disabled = true
	container.add_child(submit_button)

	var confirm := ConfirmationDialog.new()
	confirm.title = "确认转生"
	confirm.dialog_text = "此操作不可撤销：当前肉身将归档为前世，并为同一灵魂创建新的肉身。灵魂经验、功德、业力会保留。是否继续转生？"
	confirm.confirmed.connect(on_submit)
	owner.add_child(confirm)
	submit_button.pressed.connect(func(): confirm.popup_centered())

	for control in [title, status, name_input, race_select, race_unlock_label, route_label, route_select, route_description, inheritance, check_button, submit_button]:
		control.hide()

	result["status"] = status
	result["name_input"] = name_input
	result["race_select"] = race_select
	result["race_unlock_label"] = race_unlock_label
	result["route_select"] = route_select
	result["route_label"] = route_label
	result["route_description"] = route_description
	result["inheritance_label"] = inheritance
	result["check_button"] = check_button
	result["submit_button"] = submit_button
	result["confirm_dialog"] = confirm
	return result

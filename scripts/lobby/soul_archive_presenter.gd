extends RefCounted
## Builds the soul archive presentation. Network requests remain owned by Startup; this module builds archive widgets and renders returned data.

static func build(container: VBoxContainer, on_life_refresh: Callable, on_memory_refresh: Callable, on_fate_refresh: Callable) -> Dictionary:
	var result: Dictionary = {}

	var life_title := _make_title("灵魂历世档案")
	container.add_child(life_title)
	var life_status := _make_status("登录后读取同一灵魂的历世记录。")
	container.add_child(life_status)
	var life_box := _make_list(8)
	container.add_child(life_box)
	var life_refresh := _make_button("刷新历世档案", on_life_refresh)
	container.add_child(life_refresh)
	_hide_all([life_title, life_status, life_box, life_refresh])
	result["life_title"] = life_title
	result["life_status"] = life_status
	result["life_box"] = life_box
	result["life_refresh"] = life_refresh

	var memory_title := _make_title("前世记忆 · 灵魂深处")
	container.add_child(memory_title)
	var memory_status := _make_status("部分前世记忆需要更高的灵魂境界才能稳定显现。")
	container.add_child(memory_status)
	var memory_box := _make_list(8)
	container.add_child(memory_box)
	var memory_refresh := _make_button("感知前世记忆", on_memory_refresh)
	container.add_child(memory_refresh)
	_hide_all([memory_title, memory_status, memory_box, memory_refresh])
	result["memory_title"] = memory_title
	result["memory_status"] = memory_status
	result["memory_box"] = memory_box
	result["memory_refresh"] = memory_refresh

	var fate_title := _make_title("因果簿 · 功德与业力")
	container.add_child(fate_title)
	var fate_status := _make_status("功德与业力属于灵魂，轮回后不会清零。")
	container.add_child(fate_status)
	var fate_box := _make_list(4)
	container.add_child(fate_box)
	var fate_refresh := _make_button("查看因果记录", on_fate_refresh)
	container.add_child(fate_refresh)
	_hide_all([fate_title, fate_status, fate_box, fate_refresh])
	result["fate_title"] = fate_title
	result["fate_status"] = fate_status
	result["fate_box"] = fate_box
	result["fate_refresh"] = fate_refresh

	return result


static func render_life_history(life_box: VBoxContainer, life_status: Label, items: Array) -> void:
	for child in life_box.get_children():
		child.queue_free()
	if items.is_empty():
		life_status.text = "当前灵魂尚无肉身记录。"
		return
	life_status.text = "共 " + str(items.size()) + " 世。历世肉身分别保存，灵魂身份持续延续。"
	for item_variant in items:
		if not (item_variant is Dictionary):
			continue
		var item: Dictionary = item_variant
		var card := PanelContainer.new()
		var layout := VBoxContainer.new()
		layout.add_theme_constant_override("separation", 4)
		card.add_child(layout)
		var heading := Label.new()
		var life_number := int(item.get("life_index", 0))
		heading.text = "第 " + str(life_number) + " 世 · " + str(item.get("name", "无名"))
		if bool(item.get("is_current", false)):
			heading.text += "  【当前肉身】"
		heading.add_theme_font_size_override("font_size", 16)
		layout.add_child(heading)
		var details := Label.new()
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.text = "种族：" + str(item.get("race_name", "未知")) + "    世界：" + str(item.get("world_name", item.get("world_id", "未知"))) + "\n境界：" + str(item.get("realm_name", "尚未记录")) + " · " + str(item.get("realm_stage", 1)) + "阶    等级：" + str(item.get("level", 1)) + "\n状态：" + str(item.get("status", "未知")) + "    初生：" + str(item.get("created_at", "未知")) + "\n命格：" + str(item.get("fate_aspect", "因果未定")) + "    功德：" + str(item.get("fate_merit", 0)) + "    业力：" + str(item.get("fate_karma", 0)) + "\n命格特性：" + str(item.get("fate_trait_name", "因果未定")) + "——" + str(item.get("fate_trait_description", ""))
		layout.add_child(details)
		if not str(item.get("reincarnated_at", "")).is_empty():
			var transition := Label.new()
			transition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			transition.text = "转入此世的轮回时间：" + str(item.get("reincarnated_at", "")) + "\n前世出生世界：" + str(item.get("previous_world_id", "未知")) + " → 今世出生世界：" + str(item.get("next_world_id", "未知")) + "\n出生路线：" + str(item.get("birth_route_name", "未记录"))
			layout.add_child(transition)
		life_box.add_child(card)



static func render_memories(memory_box: VBoxContainer, memory_status: Label, items: Array) -> void:
	for child in memory_box.get_children():
		child.queue_free()
	if items.is_empty():
		memory_status.text = "尚无可供回忆的前世片段。每次主动轮回后，灵魂都会留下记忆印记。"
		return
	var unlocked_count := 0
	for item_variant in items:
		if item_variant is Dictionary and bool(item_variant.get("unlocked", false)):
			unlocked_count += 1
	memory_status.text = "记忆印记 " + str(items.size()) + " 条 · 已显现 " + str(unlocked_count) + " 条。灵魂境界越高，可稳定回忆的前世越多。"
	for item_variant in items:
		if not (item_variant is Dictionary):
			continue
		var item: Dictionary = item_variant
		var card := PanelContainer.new()
		var layout := VBoxContainer.new()
		layout.add_theme_constant_override("separation", 4)
		card.add_child(layout)
		var heading := Label.new()
		heading.text = str(item.get("title", "无名记忆"))
		heading.add_theme_font_size_override("font_size", 16)
		layout.add_child(heading)
		var body := Label.new()
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if bool(item.get("unlocked", false)):
			body.text = str(item.get("summary", "记忆片段已显现。"))
			var details: Variant = item.get("details", {})
			if details is Dictionary:
				body.text += "\n种族：" + str(details.get("race_name", "未知")) + "    世界：" + str(details.get("world_name", "未知"))
				body.text += "\n境界：" + str(details.get("realm_name", "未知")) + " · " + str(details.get("realm_stage", 1)) + "阶    等级：" + str(details.get("level", 1))
				body.text += "\n修为：" + str(details.get("cultivation_value", 0)) + "    肉身经验：" + str(details.get("cultivation_experience", 0))
		else:
			body.text = "记忆尚未解封。需要灵魂达到 " + str(item.get("required_realm_name", "更高境界")) + "（境界序号 " + str(item.get("min_realm_order", 5)) + "）后，才能稳定读取。"
		layout.add_child(body)
		memory_box.add_child(card)



static func render_fate(fate_box: VBoxContainer, fate_status: Label, data: Dictionary) -> void:
	for child in fate_box.get_children():
		child.queue_free()
	fate_status.text = "累计功德：" + str(data.get("merit", 0)) + "    累计业力：" + str(data.get("karma", 0))
	var events: Variant = data.get("recent_events", [])
	if not (events is Array) or events.is_empty():
		var empty := Label.new()
		empty.text = "尚无已记录的因果事件。"
		fate_box.add_child(empty)
		return
	for event_variant in events:
		if not (event_variant is Dictionary):
			continue
		var event: Dictionary = event_variant
		var row := Label.new()
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var merit_delta := int(event.get("merit_delta", 0))
		var karma_delta := int(event.get("karma_delta", 0))
		var change_text := ""
		if merit_delta > 0:
			change_text += "功德 +" + str(merit_delta)
		elif merit_delta < 0:
			change_text += "功德 " + str(merit_delta)
		if karma_delta > 0:
			if not change_text.is_empty():
				change_text += " · "
			change_text += "业力 +" + str(karma_delta)
		elif karma_delta < 0:
			if not change_text.is_empty():
				change_text += " · "
			change_text += "业力 " + str(karma_delta)
		row.text = str(event.get("created_at", "")) + "  " + str(event.get("source", "未知因果")) + "  " + change_text
		fate_box.add_child(row)


static func _make_title(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 18)
	return label


static func _make_status(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func _make_list(separation: int) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", separation)
	return list


static func _make_button(value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.pressed.connect(callback)
	return button


static func _hide_all(controls: Array) -> void:
	for control in controls:
		control.hide()
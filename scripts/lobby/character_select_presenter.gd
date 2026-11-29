extends RefCounted
## Presents the selected character's identity and progression summary in the lobby.
## Preview model, equipment, visibility and network requests remain outside this module.

static func render_summary(labels: Dictionary, character: Dictionary, races: Array, worlds: Array, fallback_name: String = "") -> void:
	var character_name := str(character.get("name", fallback_name))
	labels["name"].text = character_name if not character_name.is_empty() else "无名灵身"

	var race_id := str(character.get("race_id", ""))
	var race_name := race_id if not race_id.is_empty() else "未知种族"
	for race_value in races:
		if race_value is Dictionary and str(race_value.get("race_id", "")) == race_id:
			race_name = str(race_value.get("race_name", race_id))
			break
	labels["race"].text = "种族：" + race_name

	var progression: Dictionary = character.get("progression", {})
	var realm_text := str(progression.get("system_name", "")) + " · " + str(progression.get("realm_name", "待载入")) + str(progression.get("realm_stage_name", ""))
	labels["realm"].text = "修炼境界：" + realm_text

	var world_id := str(character.get("world_id", character.get("birth_world_id", "")))
	var world_name := "未返回世界信息" if world_id.is_empty() else world_id
	for world_value in worlds:
		if world_value is Dictionary and str(world_value.get("id", "")) == world_id:
			world_name = str(world_value.get("name", world_id))
			break
	labels["world"].text = "当前世界：" + world_name

	var level := int(character.get("level", 1))
	labels["level"].text = "角色等级  Lv." + str(level)
	labels["progress"].text = "经验：" + _number_text(progression.get("experience", 0)) + "  ·  修为：" + _number_text(progression.get("cultivation", 0)) + "  ·  " + str(progression.get("power_tier_name", "未定阶"))
	labels["points"].text = "可分配属性点：" + str(int(progression.get("unspent_attribute_points", 0)))


static func _number_text(value: Variant) -> String:
	if value is float:
		return str(int(value))
	if value is int:
		return str(value)
	return str(value)

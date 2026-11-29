extends RefCounted

## Pure presentation helpers shared by the character lobby equipment views.

static func stat_display_name(key: String) -> String:
	var labels := {
		"attack": "攻击", "defense": "防御", "health": "生命", "max_health": "生命上限",
		"mana": "灵力", "max_mana": "灵力上限", "spirit": "灵识", "strength": "力量",
		"constitution": "体质", "agility": "敏捷", "vitality": "气血",
		"intelligence": "灵识", "critical": "暴击", "critical_rate": "暴击率",
		"speed": "速度", "move_speed": "移动速度"
	}
	return str(labels.get(key, key))

static func format_stat_summary(raw_stats: Variant) -> String:
	if not (raw_stats is Dictionary) or raw_stats.is_empty():
		return "暂无属性加成"
	var labels := {
		"attack": "攻击", "defense": "防御", "strength": "力量",
		"constitution": "体质", "agility": "敏捷", "spirit": "灵识",
		"vitality": "气血", "max_health": "生命上限", "max_mana": "灵力上限"
	}
	var parts := PackedStringArray()
	var keys: Array = raw_stats.keys()
	keys.sort()
	for key_variant in keys:
		var key := str(key_variant)
		var value := int(raw_stats[key_variant])
		if value == 0:
			continue
		var prefix := "+" if value > 0 else ""
		parts.append(str(labels.get(key, key)) + " " + prefix + str(value))
	if parts.is_empty():
		return "暂无属性加成"
	return "  ·  ".join(parts)

static func quality_name(quality: int) -> String:
	match quality:
		1: return "普通"
		2: return "优秀"
		3: return "精良"
		4: return "稀有"
		_: return "传说"

static func quality_color(quality: int) -> Color:
	match quality:
		1: return Color("#b8c0cc")
		2: return Color("#55b879")
		3: return Color("#4b91dc")
		4: return Color("#a66be0")
		_: return Color("#e7ad4d")

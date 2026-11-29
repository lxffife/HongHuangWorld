extends RefCounted

static func _resolve_rank(entity: Dictionary) -> String:
	if bool(entity.get("is_boss", false)):
		return "boss"
	if bool(entity.get("is_elite", false)):
		return "elite"
	for key in ["rarity", "rank", "monster_rank"]:
		var value := str(entity.get(key, "")).to_lower()
		if value in ["boss", "world_boss", "首领"]:
			return "boss"
		if value in ["elite", "精英"]:
			return "elite"
	return "normal"


static func build_boss_bar_state(entity: Dictionary, selected: bool) -> Dictionary:
	var rank := _resolve_rank(entity)
	var current_hp := maxi(0, int(entity.get("health", 0)))
	var maximum_hp := maxi(0, int(entity.get("max_health", 0)))
	var active := selected and rank == "boss" and not bool(entity.get("death_pending", false)) and current_hp > 0 and maximum_hp > 0
	var phase_label := ""
	if entity.has("boss_phase_name") and not str(entity.get("boss_phase_name", "")).is_empty():
		phase_label = str(entity.get("boss_phase_name", ""))
	elif entity.has("boss_phase"):
		phase_label = "阶段 %s" % str(entity.get("boss_phase"))
	var phase_key := str(entity.get("boss_phase_id", entity.get("boss_phase", entity.get("boss_phase_name", ""))))
	return {
		"visible": active,
		"name": str(entity.get("name", "冥界首领")),
		"level": maxi(1, int(entity.get("level", 1))),
		"health": current_hp,
		"max_health": maximum_hp,
		"phase_label": phase_label if not phase_label.is_empty() else "首领遭遇",
		"phase_key": phase_key
	}


static func get_hit_profile(rank: String) -> Dictionary:
	match rank:
		"elite":
			return {"flash_radius": 0.18, "flash_scale": 2.45, "ring_scale": 3.1, "emission": 2.5, "duration": 0.28}
		"boss":
			return {"flash_radius": 0.24, "flash_scale": 3.0, "ring_scale": 3.8, "emission": 3.4, "duration": 0.36}
		_:
			return {"flash_radius": 0.14, "flash_scale": 2.0, "ring_scale": 2.6, "emission": 1.8, "duration": 0.30}



static func is_authoritative_boss(entity: Dictionary) -> bool:
	if bool(entity.get("is_boss", false)):
		return true
	for key in ["rarity", "rank", "monster_rank"]:
		var value := str(entity.get(key, "")).to_lower()
		if value in ["boss", "world_boss", "首领"]:
			return true
	return false


static func build_encounter_state(entity: Dictionary, distance: float, encounter_radius: float = 24.0) -> Dictionary:
	var boss := is_authoritative_boss(entity)
	var alive := not bool(entity.get("death_pending", false)) and int(entity.get("health", 1)) > 0
	var name := str(entity.get("name", "冥界首领"))
	var theme_hint := ""
	if name.contains("沉魂泽主"):
		theme_hint = "四周水雾翻涌，沉魂泽主已现身"
	elif name.contains("白骨将军"):
		theme_hint = "骨冢阴风骤起，白骨将军正在附近"
	elif name.contains("忘川水府妖帅"):
		theme_hint = "忘川水流异动，水府妖帅已接近"
	elif name.contains("古战魂将军"):
		theme_hint = "古战场阴火闪烁，战魂将军正在附近"
	return {
		"is_boss": boss,
		"inside": boss and alive and distance <= maxf(encounter_radius, 1.0),
		"name": name,
		"level": maxi(1, int(entity.get("level", 1))),
		"distance": maxf(distance, 0.0),
		"theme_hint": theme_hint
	}



static func get_theme_profile(entity: Dictionary) -> Dictionary:
	var name := str(entity.get("name", ""))
	if name.contains("沉魂泽主"):
		return {"id": "marsh", "title": "沉魂泽域", "subtitle": "幽蓝水雾 · 沉魂泽主", "accent": Color("#4faeb8")}
	if name.contains("白骨将军"):
		return {"id": "bone", "title": "白骨荒原", "subtitle": "枯骨寒风 · 白骨将军", "accent": Color("#c8c0aa")}
	if name.contains("忘川水府妖帅"):
		return {"id": "ferry", "title": "忘川古渡", "subtitle": "忘川水魂 · 水府妖帅", "accent": Color("#53c6b2")}
	if name.contains("古战魂将军"):
		return {"id": "battlefield", "title": "古战场", "subtitle": "赤色阴火 · 古战魂将军", "accent": Color("#d66b55")}
	return {"id": "neutral", "title": "冥界首领", "subtitle": "强大的气息正在逼近", "accent": Color("#c65d55")}



static func get_phase_profile(entity: Dictionary) -> Dictionary:
	var theme := get_theme_profile(entity)
	var raw_key := str(entity.get("boss_phase_id", entity.get("boss_phase", entity.get("boss_phase_name", "")))).strip_edges()
	var raw_label := str(entity.get("boss_phase_name", "")).strip_edges()
	var label := raw_label
	if label.is_empty() and not raw_key.is_empty():
		if raw_key.is_valid_int():
			label = "阶段 %s" % raw_key
		else:
			label = raw_key
	if label.is_empty():
		label = "首领遭遇"
	var phase_index := int(raw_key) if raw_key.is_valid_int() else 0
	var intensity := 1.0
	if phase_index >= 3:
		intensity = 1.35
	elif phase_index == 2:
		intensity = 1.2
	elif phase_index == 1:
		intensity = 1.08
	return {
		"key": raw_key,
		"label": label,
		"accent": theme.get("accent", Color("#c65d55")).lerp(Color("#fff0c2"), clampf((intensity - 1.0) * 0.45, 0.0, 0.25)),
		"intensity": intensity,
		"theme_title": theme.get("title", "冥界首领"),
		"is_defined": not raw_key.is_empty()
	}


static func build_attack_warning(entity: Dictionary, attack_style: String, attack_radius: float, windup_ms: int, targets_local_player: bool) -> Dictionary:
	var theme := get_theme_profile(entity)
	var attack_name := "冥火冲击"
	var attack_detail := "首领正在凝聚魂力"
	var shape := "target"
	match attack_style:
		"heavy_slam":
			attack_name = "镇岳重击"
			attack_detail = "地面范围攻击 · 立即离开红色预警区域"
			shape = "area"
		"frost_bolt":
			attack_name = "寒魂冰矢"
			attack_detail = "冰霜追踪攻击 · 注意走位"
		"poison_bolt":
			attack_name = "蚀骨毒弹"
			attack_detail = "毒性投射攻击 · 避免停留"
		"soul_bolt":
			attack_name = "幽魂弹"
			attack_detail = "魂力投射攻击 · 准备闪避"
		_:
			attack_name = "近身重击"
			attack_detail = "首领正在准备近身攻击"
	var boss_name := str(entity.get("name", ""))
	if boss_name.contains("沉魂泽主"):
		if attack_style == "heavy_slam":
			attack_detail = "沼泽泥水震荡 · 地面范围预警，立即离开危险区"
		elif attack_style in ["frost_bolt", "soul_bolt"]:
			attack_detail = "沉魂水雾凝成魂矢 · 注意追踪方向"
		elif attack_style == "poison_bolt":
			attack_detail = "腐沼毒液喷射 · 避免停留"
	elif boss_name.contains("白骨将军"):
		if attack_style == "heavy_slam":
			attack_detail = "骨冢震裂 · 地面范围预警，迅速撤离"
		elif attack_style == "frost_bolt":
			attack_detail = "寒骨碎片直射 · 注意横向闪避"
		elif attack_style == "poison_bolt":
			attack_detail = "腐骨瘴气投射 · 避免停留"
	elif boss_name.contains("忘川水府妖帅"):
		if attack_style == "heavy_slam":
			attack_detail = "忘川回流冲击 · 地面范围预警，远离漩涡"
		elif attack_style in ["frost_bolt", "soul_bolt"]:
			attack_detail = "水魂凝成追踪弹 · 注意移动"
		elif attack_style == "poison_bolt":
			attack_detail = "浊流毒泡投射 · 避免停留"
	elif boss_name.contains("古战魂将军"):
		if attack_style == "heavy_slam":
			attack_detail = "战阵冲击 · 地面范围预警，脱离阵心"
		elif attack_style == "frost_bolt":
			attack_detail = "阴兵寒矢齐射 · 注意横向闪避"
		elif attack_style in ["poison_bolt", "soul_bolt"]:
			attack_detail = "战魂阴火投射 · 准备闪避"
	if not targets_local_player and shape == "target":
		attack_detail += " · 当前目标并非你"
	return {
		"title": attack_name,
		"detail": attack_detail,
		"shape": shape,
		"radius": maxf(attack_radius, 0.0),
		"windup_seconds": clampf(float(windup_ms) / 1000.0, 0.1, 8.0),
		"accent": theme.get("accent", Color("#c65d55")),
		"theme_title": theme.get("title", "冥界首领"),
		"boss_theme_id": theme.get("id", "neutral")
	}


static func accumulate_boss_hit(stats: Dictionary, damage: int, critical: bool, source: String, now_msec: int) -> Dictionary:
	var result := stats.duplicate(true)
	if int(result.get("started_at_msec", 0)) <= 0:
		result["started_at_msec"] = now_msec
	var safe_damage := maxi(0, damage)
	result["damage"] = maxi(0, int(result.get("damage", 0))) + safe_damage
	result["highest_hit"] = maxi(int(result.get("highest_hit", 0)), safe_damage)
	result["hit_count"] = maxi(0, int(result.get("hit_count", 0))) + 1
	if critical:
		result["critical_hits"] = maxi(0, int(result.get("critical_hits", 0))) + 1
	var source_key := "melee_damage"
	if source == "status_effect":
		source_key = "effect_damage"
	elif source == "projectile" or source == "spell" or source == "ranged":
		source_key = "projectile_damage"
	result[source_key] = maxi(0, int(result.get(source_key, 0))) + safe_damage
	return result


static func resolve_attack_event_state(previous: Dictionary, event: Dictionary) -> Dictionary:
	var phase := str(event.get("phase", "")).strip_edges().to_lower()
	var attack_style := str(event.get("attack_style", "melee")).strip_edges()
	if phase not in ["windup", "impact", "cancelled"]:
		return {"accepted": false, "state": previous.duplicate(true), "reason": "unsupported_phase"}
	var state := previous.duplicate(true)
	var attack_id := ""
	for key in ["attack_instance_id", "attack_id", "cast_id", "action_id"]:
		var candidate := str(event.get(key, "")).strip_edges()
		if not candidate.is_empty():
			attack_id = candidate
			break
	var event_token := ""
	var emitted_id := str(event.get("event_id", "")).strip_edges()
	if not emitted_id.is_empty():
		event_token = emitted_id + ":" + phase
	var recent_tokens: Array = state.get("event_tokens", [])
	if not event_token.is_empty() and recent_tokens.has(event_token):
		return {"accepted": false, "state": state, "reason": "duplicate_event_id"}
	var event_time := 0
	for time_key in ["event_timestamp_msec", "server_timestamp_msec", "timestamp_msec", "occurred_at_msec"]:
		if event.has(time_key):
			event_time = int(event.get(time_key, 0))
			if event_time > 0:
				break
	var previous_time := int(state.get("timestamp_msec", 0))
	if event_time > 0 and previous_time > 0 and event_time < previous_time:
		return {"accepted": false, "state": state, "reason": "stale_timestamp"}
	var previous_phase := str(state.get("phase", ""))
	var previous_style := str(state.get("attack_style", ""))
	var previous_attack_id := str(state.get("attack_id", ""))
	var accepted := true
	if not attack_id.is_empty() and not previous_attack_id.is_empty() and attack_id != previous_attack_id:
		accepted = phase == "windup" or previous_phase in ["impact", "cancelled"] or (event_time > 0 and event_time > previous_time)
	elif attack_id.is_empty() and not previous_attack_id.is_empty():
		accepted = phase == "windup" and previous_phase in ["impact", "cancelled"]
	elif phase == "windup":
		accepted = previous_phase in ["", "impact", "cancelled"] or previous_style != attack_style
	elif phase == "impact":
		accepted = previous_phase == "windup" and previous_style == attack_style
		if previous_phase == "":
			accepted = true
	elif phase == "cancelled":
		accepted = previous_phase == "windup" and previous_style == attack_style
	if not accepted:
		return {"accepted": false, "state": state, "reason": "duplicate_or_out_of_order"}
	if phase == "windup" and previous_phase in ["impact", "cancelled"]:
		state["event_tokens"] = []
		recent_tokens = []
	state["phase"] = phase
	state["attack_style"] = attack_style
	state["attack_id"] = attack_id
	if event_time > 0:
		state["timestamp_msec"] = event_time
	if not event_token.is_empty():
		recent_tokens.append(event_token)
		while recent_tokens.size() > 32:
			recent_tokens.pop_front()
	state["event_tokens"] = recent_tokens
	state["accepted_count"] = maxi(0, int(state.get("accepted_count", 0))) + 1
	return {"accepted": true, "state": state, "reason": "accepted"}


static func accumulate_boss_skill_event(stats: Dictionary, attack_style: String, phase: String) -> Dictionary:
	var result := stats.duplicate(true)
	var skill_counts: Dictionary = result.get("skill_counts", {}).duplicate(true)
	var skill_key := attack_style if not attack_style.is_empty() else "melee"
	var skill: Dictionary = skill_counts.get(skill_key, {"windup": 0, "impact": 0, "cancelled": 0})
	if phase in ["windup", "impact", "cancelled"]:
		skill[phase] = maxi(0, int(skill.get(phase, 0))) + 1
		skill_counts[skill_key] = skill
	result["skill_counts"] = skill_counts
	return result


static func format_boss_skill_summary(skill_counts: Dictionary) -> String:
	var labels := {
		"heavy_slam": "镇岳重击",
		"frost_bolt": "寒魂冰矢",
		"poison_bolt": "蚀骨毒弹",
		"soul_bolt": "幽魂弹",
		"melee": "近身攻击"
	}
	var parts: Array[String] = []
	for skill_key in ["heavy_slam", "frost_bolt", "poison_bolt", "soul_bolt", "melee"]:
		if not skill_counts.has(skill_key):
			continue
		var skill: Dictionary = skill_counts[skill_key]
		var impacts := int(skill.get("impact", 0))
		var cancelled := int(skill.get("cancelled", 0))
		var windups := int(skill.get("windup", 0))
		if impacts + cancelled + windups <= 0:
			continue
		parts.append("%s：发动 %d / 命中阶段 %d / 取消 %d" % [labels.get(skill_key, skill_key), windups, impacts, cancelled])
	return "；".join(PackedStringArray(parts)) if not parts.is_empty() else "暂无技能事件记录"


static func build_settlement_stats(stats: Dictionary, settled_at_msec: int) -> Dictionary:
	var started_at := int(stats.get("started_at_msec", 0))
	var damage := maxi(0, int(stats.get("damage", 0)))
	var elapsed_seconds := float(maxi(0, settled_at_msec - started_at)) / 1000.0 if started_at > 0 else 0.0
	return {
		"damage": damage,
		"highest_hit": maxi(0, int(stats.get("highest_hit", 0))),
		"hit_count": maxi(0, int(stats.get("hit_count", 0))),
		"critical_hits": maxi(0, int(stats.get("critical_hits", 0))),
		"melee_damage": maxi(0, int(stats.get("melee_damage", 0))),
		"projectile_damage": maxi(0, int(stats.get("projectile_damage", 0))),
		"effect_damage": maxi(0, int(stats.get("effect_damage", 0))),
		"skill_summary": format_boss_skill_summary(stats.get("skill_counts", {})),
		"elapsed_seconds": elapsed_seconds,
		"dps": int(round(float(damage) / elapsed_seconds)) if elapsed_seconds > 0.0 and damage > 0 else 0,
		"has_combat_data": started_at > 0 and damage > 0
	}


static func format_combat_log(entries: Array, max_lines: int = 8) -> String:
	var lines: Array[String] = []
	var start_index := maxi(0, entries.size() - maxi(max_lines, 1))
	for index in range(start_index, entries.size()):
		var line := str(entries[index]).strip_edges()
		if not line.is_empty():
			lines.append(line)
	return "\n".join(lines) if not lines.is_empty() else "暂无首领战报"


static func get_health_state(current_hp: int, maximum_hp: int) -> Dictionary:
	if maximum_hp <= 0:
		return {"id": "unknown", "label": "状态未知"}
	var ratio := clampf(float(maxi(current_hp, 0)) / float(maximum_hp), 0.0, 1.0)
	if ratio <= 0.25:
		return {"id": "critical", "label": "生命危急"}
	if ratio <= 0.55:
		return {"id": "wounded", "label": "受到重创"}
	return {"id": "stable", "label": "状态稳定"}

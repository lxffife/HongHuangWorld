extends SceneTree

const WorldMapCatalog = preload("res://scripts/world_map_catalog.gd")
const WorldTerrainBuilder = preload("res://scripts/world_terrain_builder.gd")
const FengduOuterRoadBuilder = preload("res://scripts/fengdu_outer_road_builder.gd")
const FengduRegionEntranceBuilder = preload("res://scripts/fengdu_region_entrance_builder.gd")
const FengduBossLairBuilder = preload("res://scripts/fengdu_boss_lair_builder.gd")
const FengduMonsterEcologyCatalog = preload("res://scripts/fengdu_monster_ecology_catalog.gd")
const UnderworldVisualFactory = preload("res://scripts/underworld_visual_factory.gd")
const MonsterAnimationDriver = preload("res://scripts/monster_animation_driver.gd")
const BossCombatPresentation = preload("res://scripts/boss_combat_presentation.gd")
const BossArenaVisualBuilder = preload("res://scripts/boss_arena_visual_builder.gd")
const WorldSpawnPolicy = preload("res://scripts/world_spawn_policy.gd")
const WorldChunkStreamerScript = preload("res://scripts/world_chunk_streamer.gd")
const FengduCityBuilder = preload("res://scripts/fengdu_city_builder.gd")
const FengduNavigation = preload("res://scripts/fengdu_navigation.gd")
const FengduWorldLayout = preload("res://scripts/fengdu_world_layout.gd")
const FengduGraybox = preload("res://scripts/fengdu_graybox.gd")
const FengduIncidentAlert = preload("res://scripts/fengdu_incident_alert.gd")
const HellFloorBuilder = preload("res://scripts/underworld_hell_floor_builder.gd")
const FengduHellGateBuilder = preload("res://scripts/fengdu_hell_gate_builder.gd")
const SoulFormVisualController = preload("res://scripts/soul_form_visual_controller.gd")


func _initialize() -> void:
	call_deferred("_run_world_generation_tests")


func _run_world_generation_tests() -> void:
	_test_world_bounds_and_hell_catalog()
	_test_fengdu_spawn_policy()
	_test_soul_arrival_sites()
	_test_soul_form_visual_controller()
	_test_fengdu_outer_region_markers()
	_test_fengdu_outer_roads()
	_test_fengdu_monster_ecology()
	_test_authoritative_monster_rank_visuals()
	_test_monster_rank_animation_profiles()
	_test_animation_track_target_validation()
	_test_boss_combat_presentation()
	_test_boss_encounter_and_settlement_helpers()
	_test_boss_theme_profiles()
	_test_boss_health_state()
	_test_boss_attack_event_deduplication()
	_test_boss_skill_visual_profiles()
	_test_boss_arena_visuals()
	_test_fengdu_region_entrances()
	_test_fengdu_boss_lairs()
	_test_chunk_streaming()
	_test_fengdu_city_blockout()
	_test_fengdu_hell_gate_landmark()
	_test_fengdu_navigation()
	_test_fengdu_incident_alert()
	_test_hell_floor_blockout()
	_test_hell_floor_visual_themes()
	print("WORLD_GENERATION_TESTS_OK")
	quit(0)


func _test_fengdu_incident_alert() -> void:
	var records := [
		{"incident_id": "low", "severity": "low", "state": "investigating"},
		{"incident_id": "resolved_high", "severity": "high", "state": "resolved"}
	]
	assert(FengduIncidentAlert.resolve_alert_level(records) == "normal")
	records.append({"incident_id": "medium", "severity": "medium", "state": "queued"})
	assert(FengduIncidentAlert.resolve_alert_level(records) == "watch")
	records.append({"incident_id": "high", "severity": "high", "state": "assigned"})
	assert(FengduIncidentAlert.resolve_alert_level(records) == "lockdown")
	records[3]["state"] = "closed"
	assert(FengduIncidentAlert.resolve_alert_level(records) == "watch")
	records[2]["state"] = "resolved"
	assert(FengduIncidentAlert.resolve_alert_level(records) == "normal")
	records.append({"incident_id": "invalid", "severity": "high", "state": "cancelled"})
	assert(FengduIncidentAlert.resolve_alert_level(records) == "normal")


func _test_world_bounds_and_hell_catalog() -> void:
	var bounds := WorldMapCatalog.get_world_bounds("underworld_fengdu")
	assert(bounds == Vector4(-100.0, 100.0, -100.0, 100.0))
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(0.0, 0.0, -81.0)) == "酆都皇城")
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(22.0, 0.0, -40.0)) == "万魂鬼市")
	var fengdu_waters := WorldMapCatalog.get_water_bodies("underworld_fengdu")
	assert(fengdu_waters.size() == 1)
	assert(str(fengdu_waters[0].get("id", "")) == "forgotten_river")
	var blood_sea := WorldMapCatalog.get_underworld_atlas_node("blood_sea")
	assert(str(blood_sea.get("authority", "")) == "冥河老祖 · 阿修罗诸王")
	assert(str(blood_sea.get("distance", "")) == "极遥远的冥界远域")
	var hell_layers := WorldMapCatalog.get_eighteen_hell_layers()
	assert(hell_layers.size() == 18)
	for index in range(hell_layers.size()):
		var layer: Dictionary = hell_layers[index]
		assert(int(layer.get("floor", 0)) == index + 1)
		assert(not str(layer.get("name", "")).is_empty())
		assert(not str(layer.get("environment", "")).is_empty())
		assert(not str(layer.get("hazard", "")).is_empty())
		assert(not str(layer.get("objective", "")).is_empty())
		assert(not str(layer.get("reward_theme", "")).is_empty())


func _test_fengdu_spawn_policy() -> void:
	assert(WorldSpawnPolicy.is_fengdu_city_safe_position(Vector3(0.0, 0.0, -60.0)))
	assert(not WorldSpawnPolicy.is_fengdu_city_safe_position(Vector3(0.0, 0.0, 0.0)))
	var npc_city := WorldSpawnPolicy.audit_npc_position(Vector3(12.0, 0.0, -60.0))
	assert(bool(npc_city.get("valid_city_position", false)))
	var npc_outside := WorldSpawnPolicy.audit_npc_position(Vector3(0.0, 0.0, 20.0))
	assert(not bool(npc_outside.get("valid_city_position", true)))
	var southern := WorldSpawnPolicy.audit_monster_position(Vector3(0.0, 0.0, 30.0), "游祟", 5)
	assert(str(southern.get("region_id", "")) == "southern_wraith_marsh")
	assert(not bool(southern.get("spawn_violation", true)))
	assert(bool(southern.get("family_match", false)))
	var western := WorldSpawnPolicy.audit_monster_position(Vector3(-75.0, 0.0, -50.0), "铁骨兽", 16)
	assert(str(western.get("region_id", "")) == "western_bone_waste")
	assert(not bool(western.get("level_mismatch", true)))
	var eastern := WorldSpawnPolicy.audit_monster_position(Vector3(75.0, 0.0, -50.0), "水鬼", 22)
	assert(str(eastern.get("region_id", "")) == "eastern_forgotten_bank")
	assert(bool(eastern.get("family_match", false)))
	var battlefield := WorldSpawnPolicy.audit_monster_position(Vector3(-70.0, 0.0, 30.0), "战魂", 28)
	assert(str(battlefield.get("region_id", "")) == "ancient_battlefield")
	assert(not bool(battlefield.get("level_mismatch", true)))
	var city_monster := WorldSpawnPolicy.audit_monster_position(Vector3(0.0, 0.0, -60.0), "游祟", 5)
	assert(bool(city_monster.get("spawn_violation", false)))
	assert(WorldSpawnPolicy.get_fengdu_monster_regions().size() == 4)
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(0.0, 0.0, 20.0)) == "南郊游魂泽")
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(-70.0, 0.0, 30.0)) == "古战场遗址")
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(75.0, 0.0, -50.0)) == "东郊忘川古渡")


func _test_soul_arrival_sites() -> void:
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(48.0, 0.3, 68.0)) == "幽冥魂池")
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(-44.0, 0.3, -55.0)) == "归魂台")
	var landmarks := WorldMapCatalog.get_landmarks("underworld_fengdu")
	var landmark_ids: Array[String] = []
	for landmark in landmarks:
		landmark_ids.append(str(landmark.get("id", "")))
	assert(landmark_ids.has("nether_soul_pool"))
	assert(landmark_ids.has("soul_return_altar"))
	var terrain := WorldTerrainBuilder.build("underworld_fengdu")
	var sites := terrain.get_node_or_null("SoulArrivalSites")
	assert(sites is Node3D)
	assert(sites.get_node_or_null("NetherSoulPool") is Node3D)
	assert(sites.get_node_or_null("SoulReturnAltar") is Node3D)
	assert(sites.get_node_or_null("NetherSoulPool/SoulPoolGatheringMist") is GPUParticles3D)
	assert(sites.get_node_or_null("SoulReturnAltar/ReturnAltarRisingSouls") is GPUParticles3D)


func _test_soul_form_visual_controller() -> void:
	var humanoid := UnderworldVisualFactory.create_player_humanoid()
	root.add_child(humanoid)
	var controller := SoulFormVisualController.new()
	root.add_child(controller)
	controller.call("configure", humanoid, {
		"five_elements": {"metal": 30, "wood": 10, "water": 12, "fire": 8, "earth": 9}
	})
	var metal_color: Color = controller.call("get_element_color")
	assert(metal_color.is_equal_approx(Color("#f0d27a")))
	assert(controller.get_node_or_null("SoulMistAura") is MeshInstance3D)
	assert(controller.get_node_or_null("SoulBodyParticles") is GPUParticles3D)
	assert(controller.get_node_or_null("SoulGroundRipple") is MeshInstance3D)
	assert(controller.get_node_or_null("SoulOrbitWisp_1") is MeshInstance3D)
	assert(controller.get_node_or_null("SoulOrbitWisp_2") is MeshInstance3D)
	assert(controller.get_node_or_null("SoulOrbitWisp_3") is MeshInstance3D)
	controller.call("set_ghost_qi", 15, 100)
	assert(is_equal_approx(float(controller.call("get_ghost_qi_ratio")), 0.15))
	controller.call("set_ghost_qi", 0, 100)
	assert(is_equal_approx(float(controller.call("get_ghost_qi_ratio")), 0.0))
	controller.call("set_ghost_qi", 100, 100)
	controller.call("play_arrival_animation", "soul_pool")
	controller.call("set_element_affinities", {
		"five_elements": {"metal": 10, "wood": 42, "water": 12, "fire": 8, "earth": 9}
	})
	var wood_color: Color = controller.call("get_element_color")
	assert(wood_color.is_equal_approx(Color("#65d68b")))
	controller.call("restore_humanoid")
	controller.queue_free()
	humanoid.queue_free()


func _test_fengdu_outer_region_markers() -> void:
	var terrain := WorldTerrainBuilder.build("underworld_fengdu")
	assert(terrain.get_node_or_null("FengduOuterRoadNetwork") is Node3D)
	assert(terrain.get_node_or_null("FengduRegionEntrances") is Node3D)
	for marker_name in [
		"OuterRegion_SouthernWraithMarsh",
		"OuterRegion_WesternBoneWaste",
		"OuterRegion_EasternForgottenBank",
		"OuterRegion_AncientBattlefield"
	]:
		var marker := terrain.get_node_or_null(marker_name)
		assert(marker is Node3D)
		assert(marker.get_node_or_null("BeaconPillar") is MeshInstance3D)
		assert(marker.get_node_or_null("RegionCrystal") is MeshInstance3D)
		assert(marker.get_node_or_null("RegionTitle") is Label3D)
		assert(marker.get_node_or_null("RegionSubtitle") is Label3D)
		for child in marker.get_children():
			assert(not child is CollisionShape3D)
			assert(not child is StaticBody3D)
	var dressing_expectations := {
		"RegionDressing_SouthernWraithMarsh": ["MarshReedCluster_", "MarshPool_"],
		"RegionDressing_WesternBoneWaste": ["BonePillar_", "BrokenRib_", "BoneWasteRock_"],
		"RegionDressing_EasternForgottenBank": ["ForgottenBankStone_", "ForgottenBankMarker_", "ForgottenBankSoulLight_"],
		"RegionDressing_AncientBattlefield": ["BrokenSpear_", "BattleStandardCloth_", "BattlefieldTombstone_"]
	}
	for dressing_name in dressing_expectations:
		var dressing := terrain.get_node_or_null(dressing_name)
		assert(dressing is Node3D)
		var mesh_count := 0
		for prop in dressing.get_children():
			assert(prop is MeshInstance3D)
			assert(not prop is StaticBody3D)
			assert(not prop is CollisionShape3D)
			mesh_count += 1
		assert(mesh_count >= 8)
		for prefix in dressing_expectations[dressing_name]:
			var matching_count := 0
			for prop in dressing.get_children():
				if str(prop.name).begins_with(prefix):
					matching_count += 1
			assert(matching_count > 0)
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(0.0, 0.0, 72.0)) == "南郊游魂泽")
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(-78.0, 0.0, -58.0)) == "西郊白骨荒原")
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(78.0, 0.0, -58.0)) == "东郊忘川古渡")
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(-78.0, 0.0, 30.0)) == "古战场遗址")
	terrain.free()


func _test_fengdu_monster_ecology() -> void:
	var expected_levels := {
		"southern_wraith_marsh": Vector2i(1, 12),
		"western_bone_waste": Vector2i(10, 24),
		"eastern_forgotten_bank": Vector2i(18, 32),
		"ancient_battlefield": Vector2i(24, 40)
	}
	assert(FengduMonsterEcologyCatalog.get_all_region_ids().size() == 4)
	for region_id in expected_levels:
		var tiers := FengduMonsterEcologyCatalog.get_encounter_tiers(region_id)
		assert(tiers.size() == 3)
		var tier_ids := []
		for tier in tiers:
			tier_ids.append(str(tier.get("tier_id", "")))
			assert(int(tier.get("level_min", 0)) >= expected_levels[region_id].x)
			assert(int(tier.get("level_max", 0)) <= expected_levels[region_id].y)
			assert(int(tier.get("level_min", 0)) <= int(tier.get("level_max", 0)))
			assert(int(tier.get("suggested_count", 0)) > 0)
			assert(float(tier.get("activity_radius", 0.0)) > 0.0)
			assert(not (tier.get("families", []) as Array).is_empty())
			var min_audit := FengduMonsterEcologyCatalog.audit_level_tier(region_id, int(tier.get("level_min", 0)))
			var max_audit := FengduMonsterEcologyCatalog.audit_level_tier(region_id, int(tier.get("level_max", 0)))
			assert(bool(min_audit.get("matched", false)))
			assert(bool(max_audit.get("matched", false)))
			assert(str(min_audit.get("tier_id", "")) == str(tier.get("tier_id", "")))
			assert(str(max_audit.get("tier_id", "")) == str(tier.get("tier_id", "")))
		assert(tier_ids == ["normal", "elite", "boss"])
	assert(FengduMonsterEcologyCatalog.get_region_encounters("unknown_region").is_empty())
	var marsh_normal := FengduMonsterEcologyCatalog.audit_level_tier("southern_wraith_marsh", 4)
	assert(bool(marsh_normal.get("matched", false)))
	assert(str(marsh_normal.get("tier_id", "")) == "normal")
	assert(str(marsh_normal.get("template_name", "")) == "游魂游荡群")
	var marsh_elite := FengduMonsterEcologyCatalog.audit_level_tier("southern_wraith_marsh", 8)
	assert(str(marsh_elite.get("tier_id", "")) == "elite")
	var marsh_boss := FengduMonsterEcologyCatalog.audit_level_tier("southern_wraith_marsh", 12)
	assert(str(marsh_boss.get("tier_id", "")) == "boss")
	assert(not bool(FengduMonsterEcologyCatalog.audit_level_tier("southern_wraith_marsh", 99).get("matched", true)))
	assert(not bool(FengduMonsterEcologyCatalog.audit_level_tier("unknown_region", 1).get("matched", true)))


func _test_authoritative_monster_rank_visuals() -> void:
	assert(UnderworldVisualFactory.resolve_authoritative_rank({}) == "normal")
	assert(UnderworldVisualFactory.resolve_authoritative_rank({"level": 40}) == "normal")
	assert(UnderworldVisualFactory.resolve_authoritative_rank({"is_elite": true}) == "elite")
	assert(UnderworldVisualFactory.resolve_authoritative_rank({"is_boss": true, "is_elite": true}) == "boss")
	assert(UnderworldVisualFactory.resolve_authoritative_rank({"rarity": "elite"}) == "elite")
	assert(UnderworldVisualFactory.resolve_authoritative_rank({"monster_rank": "首领"}) == "boss")
	var visual := UnderworldVisualFactory.create_monster("游魂", 8)
	visual.set_meta("base_visual_scale", visual.scale)
	visual.set_meta("base_nameplate_y", 1.8)
	var base_scale: Vector3 = visual.scale
	UnderworldVisualFactory.apply_authoritative_rank(visual, "normal")
	assert(visual.get_node_or_null("AuthoritativeRank_Halo") == null)
	assert(visual.scale == base_scale)
	UnderworldVisualFactory.apply_authoritative_rank(visual, "elite")
	assert(visual.get_node_or_null("AuthoritativeRank_Halo") is MeshInstance3D)
	assert(visual.get_node_or_null("AuthoritativeRank_Crest") is MeshInstance3D)
	assert(visual.scale == base_scale * 1.08)
	UnderworldVisualFactory.apply_authoritative_rank(visual, "boss")
	assert(visual.scale == base_scale * 1.22)
	assert(visual.get_node_or_null("AuthoritativeRank_Horn_Left") is MeshInstance3D)
	assert(visual.get_node_or_null("AuthoritativeRank_Horn_Right") is MeshInstance3D)
	var ornament_count := 0
	for child in visual.get_children():
		if str(child.name).begins_with("AuthoritativeRank_"):
			ornament_count += 1
	assert(ornament_count == 4)
	UnderworldVisualFactory.apply_authoritative_rank(visual, "normal")
	assert(visual.scale == base_scale)
	assert(visual.get_node_or_null("AuthoritativeRank_Halo") == null)
	visual.free()




func _test_boss_health_state() -> void:
	assert(str(BossCombatPresentation.get_health_state(900, 1000).get("id", "")) == "stable")
	assert(str(BossCombatPresentation.get_health_state(500, 1000).get("id", "")) == "wounded")
	assert(str(BossCombatPresentation.get_health_state(250, 1000).get("id", "")) == "critical")
	assert(str(BossCombatPresentation.get_health_state(0, 0).get("id", "")) == "unknown")
	assert(str(BossCombatPresentation.get_health_state(-10, 1000).get("id", "")) == "critical")


func _test_boss_theme_profiles() -> void:
	var marsh := BossCombatPresentation.get_theme_profile({"name": "沉魂泽主"})
	assert(str(marsh.get("id", "")) == "marsh")
	assert(marsh.get("accent", Color.BLACK) == Color("#4faeb8"))
	var bone := BossCombatPresentation.get_theme_profile({"name": "白骨将军"})
	assert(str(bone.get("id", "")) == "bone")
	var ferry := BossCombatPresentation.get_theme_profile({"name": "忘川水府妖帅"})
	assert(str(ferry.get("id", "")) == "ferry")
	var battlefield := BossCombatPresentation.get_theme_profile({"name": "古战魂将军"})
	assert(str(battlefield.get("id", "")) == "battlefield")
	var unknown := BossCombatPresentation.get_theme_profile({"name": "未知首领"})
	assert(str(unknown.get("id", "")) == "neutral")


func _test_boss_encounter_and_settlement_helpers() -> void:
	var boss := {"name": "沉魂泽主", "level": 12, "is_boss": true, "health": 900, "max_health": 1000}
	var near_state := BossCombatPresentation.build_encounter_state(boss, 18.0, 24.0)
	assert(bool(near_state.get("inside", false)))
	assert(str(near_state.get("theme_hint", "")).contains("水雾"))
	var far_state := BossCombatPresentation.build_encounter_state(boss, 31.0, 24.0)
	assert(not bool(far_state.get("inside", true)))
	var dead_boss := boss.duplicate(true)
	dead_boss["health"] = 0
	assert(not bool(BossCombatPresentation.build_encounter_state(dead_boss, 2.0).get("inside", true)))
	var level_only := {"name": "高等级怪", "level": 99, "health": 500}
	assert(not bool(BossCombatPresentation.build_encounter_state(level_only, 2.0).get("is_boss", true)))
	assert(BossCombatPresentation.is_authoritative_boss({"monster_rank": "world_boss"}))
	assert(not BossCombatPresentation.is_authoritative_boss({"level": 100}))

func _test_boss_combat_presentation() -> void:
	var boss := {"name": "沉魂泽主", "level": 12, "is_boss": true, "health": 8200, "max_health": 10000, "boss_phase": 2}
	var visible_state := BossCombatPresentation.build_boss_bar_state(boss, true)
	assert(bool(visible_state.get("visible", false)))
	assert(str(visible_state.get("name", "")) == "沉魂泽主")
	assert(int(visible_state.get("health", 0)) == 8200)
	assert(str(visible_state.get("phase_label", "")) == "阶段 2")
	assert(str(visible_state.get("phase_key", "")) == "2")
	var named_phase := boss.duplicate(true)
	named_phase.erase("boss_phase")
	named_phase["boss_phase_name"] = "第二形态"
	var named_state := BossCombatPresentation.build_boss_bar_state(named_phase, true)
	assert(str(named_state.get("phase_label", "")) == "第二形态")
	assert(str(named_state.get("phase_key", "")) == "第二形态")
	var no_phase := boss.duplicate(true)
	no_phase.erase("boss_phase")
	no_phase.erase("boss_phase_name")
	no_phase.erase("boss_phase_id")
	assert(str(BossCombatPresentation.build_boss_bar_state(no_phase, true).get("phase_label", "")) == "首领遭遇")
	assert(str(BossCombatPresentation.build_boss_bar_state(no_phase, true).get("phase_key", "")) == "")
	assert(not bool(BossCombatPresentation.build_boss_bar_state(boss, false).get("visible", true)))
	var dead_boss := boss.duplicate(true)
	dead_boss["health"] = 0
	assert(not bool(BossCombatPresentation.build_boss_bar_state(dead_boss, true).get("visible", true)))
	var pending_boss := boss.duplicate(true)
	pending_boss["death_pending"] = true
	assert(not bool(BossCombatPresentation.build_boss_bar_state(pending_boss, true).get("visible", true)))
	var elite := {"name": "白骨精英", "level": 22, "is_elite": true, "health": 500, "max_health": 500}
	assert(not bool(BossCombatPresentation.build_boss_bar_state(elite, true).get("visible", true)))
	var level_only := {"name": "高等级怪物", "level": 99, "health": 100, "max_health": 100}
	assert(not bool(BossCombatPresentation.build_boss_bar_state(level_only, true).get("visible", true)))
	var normal_hit := BossCombatPresentation.get_hit_profile("normal")
	var elite_hit := BossCombatPresentation.get_hit_profile("elite")
	var boss_hit := BossCombatPresentation.get_hit_profile("boss")
	assert(float(elite_hit.get("emission", 0.0)) > float(normal_hit.get("emission", 0.0)))
	assert(float(boss_hit.get("flash_radius", 0.0)) > float(elite_hit.get("flash_radius", 0.0)))
	assert(float(boss_hit.get("duration", 0.0)) > float(elite_hit.get("duration", 0.0)))
	var phase_one := BossCombatPresentation.get_phase_profile(boss)
	assert(str(phase_one.get("key", "")) == "2")
	assert(str(phase_one.get("label", "")) == "阶段 2")
	assert(float(phase_one.get("intensity", 0.0)) == 1.2)
	var phase_three_boss := boss.duplicate(true)
	phase_three_boss["boss_phase"] = 3
	var phase_three := BossCombatPresentation.get_phase_profile(phase_three_boss)
	assert(float(phase_three.get("intensity", 0.0)) > float(phase_one.get("intensity", 0.0)))
	var named_phase_profile := BossCombatPresentation.get_phase_profile(named_phase)
	assert(str(named_phase_profile.get("label", "")) == "第二形态")
	assert(bool(named_phase_profile.get("is_defined", false)))
	var accumulated := BossCombatPresentation.accumulate_boss_hit({}, 800, true, "melee", 1000)
	accumulated = BossCombatPresentation.accumulate_boss_hit(accumulated, 1000, false, "projectile", 2000)
	accumulated = BossCombatPresentation.accumulate_boss_hit(accumulated, 600, false, "status_effect", 3000)
	var settlement_stats := BossCombatPresentation.build_settlement_stats(accumulated, 61000)
	assert(bool(settlement_stats.get("has_combat_data", false)))
	assert(int(settlement_stats.get("damage", 0)) == 2400)
	assert(int(settlement_stats.get("dps", 0)) == 40)
	assert(int(settlement_stats.get("highest_hit", 0)) == 1000)
	assert(int(settlement_stats.get("hit_count", 0)) == 3)
	assert(int(settlement_stats.get("critical_hits", 0)) == 1)
	assert(int(settlement_stats.get("melee_damage", 0)) == 800)
	assert(int(settlement_stats.get("projectile_damage", 0)) == 1000)
	assert(int(settlement_stats.get("effect_damage", 0)) == 600)
	var skill_stats := BossCombatPresentation.accumulate_boss_skill_event({}, "heavy_slam", "windup")
	skill_stats = BossCombatPresentation.accumulate_boss_skill_event(skill_stats, "heavy_slam", "impact")
	skill_stats = BossCombatPresentation.accumulate_boss_skill_event(skill_stats, "frost_bolt", "cancelled")
	var skill_summary := BossCombatPresentation.format_boss_skill_summary(skill_stats.get("skill_counts", {}))
	assert(skill_summary.contains("镇岳重击"))
	assert(skill_summary.contains("发动 1 / 命中阶段 1 / 取消 0"))
	assert(skill_summary.contains("寒魂冰矢"))
	var skill_settlement := BossCombatPresentation.build_settlement_stats(skill_stats, 61000)
	assert(str(skill_settlement.get("skill_summary", "")).contains("镇岳重击"))
	var no_data_stats := BossCombatPresentation.build_settlement_stats({}, 61000)
	assert(not bool(no_data_stats.get("has_combat_data", true)))
	var log_lines := ["遭遇沉魂泽主", "阶段变化：第二形态", "生命危急"]
	assert(BossCombatPresentation.format_combat_log(log_lines, 2) == "阶段变化：第二形态\n生命危急")
	assert(BossCombatPresentation.format_combat_log([], 8) == "暂无首领战报")
	var slam_warning := BossCombatPresentation.build_attack_warning(boss, "heavy_slam", 5.5, 1250, true)
	assert(str(slam_warning.get("title", "")) == "镇岳重击")
	assert(str(slam_warning.get("shape", "")) == "area")
	assert(is_equal_approx(float(slam_warning.get("radius", 0.0)), 5.5))
	assert(is_equal_approx(float(slam_warning.get("windup_seconds", 0.0)), 1.25))
	var frost_warning := BossCombatPresentation.build_attack_warning(boss, "frost_bolt", 0.0, 600, false)
	assert(str(frost_warning.get("title", "")) == "寒魂冰矢")
	assert(str(frost_warning.get("shape", "")) == "target")
	assert(str(frost_warning.get("detail", "")).contains("沉魂水雾"))
	assert(str(frost_warning.get("detail", "")).contains("当前目标并非你"))
	var bone_warning := BossCombatPresentation.build_attack_warning({"name": "白骨将军"}, "heavy_slam", 4.0, 900, true)
	assert(str(bone_warning.get("detail", "")).contains("骨冢震裂"))
	var ferry_warning := BossCombatPresentation.build_attack_warning({"name": "忘川水府妖帅"}, "heavy_slam", 4.0, 900, true)
	assert(str(ferry_warning.get("detail", "")).contains("忘川回流"))
	var battle_warning := BossCombatPresentation.build_attack_warning({"name": "古战魂将军"}, "heavy_slam", 4.0, 900, true)
	assert(str(battle_warning.get("detail", "")).contains("战阵冲击"))


func _test_monster_rank_animation_profiles() -> void:
	var normal := MonsterAnimationDriver.get_rank_profile("normal")
	var elite := MonsterAnimationDriver.get_rank_profile("elite")
	var boss := MonsterAnimationDriver.get_rank_profile("boss")
	assert(float(normal.get("attack_amplitude", 0.0)) == 1.0)
	assert(float(elite.get("attack_amplitude", 0.0)) > float(normal.get("attack_amplitude", 0.0)))
	assert(float(boss.get("attack_amplitude", 0.0)) > float(elite.get("attack_amplitude", 0.0)))
	assert(float(boss.get("stride_rate", 1.0)) < float(normal.get("stride_rate", 1.0)))
	assert(float(elite.get("hit_duration", 0.0)) > float(normal.get("hit_duration", 0.0)))
	assert(float(boss.get("hit_duration", 0.0)) > float(elite.get("hit_duration", 0.0)))
	assert(float(boss.get("death_duration", 0.0)) > float(elite.get("death_duration", 0.0)))
	assert(is_equal_approx(MonsterAnimationDriver.get_attack_clip_progress("windup", 0.0), 0.0))
	assert(is_equal_approx(MonsterAnimationDriver.get_attack_clip_progress("windup", 1.0), 0.42))
	assert(is_equal_approx(MonsterAnimationDriver.get_attack_clip_progress("impact", 0.0), 0.42))
	assert(is_equal_approx(MonsterAnimationDriver.get_attack_clip_progress("impact", 1.0), 0.76))
	assert(is_equal_approx(MonsterAnimationDriver.get_attack_clip_progress("recovery", 1.0), 1.0))
	assert(MonsterAnimationDriver.get_attack_clip_progress("cancelled", 0.5) < 0.0)
	var boss_slam_windup := MonsterAnimationDriver.get_attack_clip_progress("windup", 1.0, "heavy_slam", "boss")
	var normal_slam_windup := MonsterAnimationDriver.get_attack_clip_progress("windup", 1.0, "heavy_slam", "normal")
	var boss_spell_windup := MonsterAnimationDriver.get_attack_clip_progress("windup", 1.0, "frost_bolt", "boss")
	var normal_spell_windup := MonsterAnimationDriver.get_attack_clip_progress("windup", 1.0, "frost_bolt", "normal")
	assert(boss_slam_windup > normal_slam_windup)
	assert(normal_slam_windup > normal_spell_windup)
	assert(boss_spell_windup > normal_spell_windup)
	assert(MonsterAnimationDriver._attack_clip_score("Heavy_Slam_Attack", "heavy_slam") > MonsterAnimationDriver._attack_clip_score("Generic_Attack", "heavy_slam"))
	assert(MonsterAnimationDriver._attack_clip_score("Spell_Cast", "frost_bolt") > MonsterAnimationDriver._attack_clip_score("Generic_Attack", "frost_bolt"))
	assert(MonsterAnimationDriver._attack_clip_score("Sword_Slash", "melee") > MonsterAnimationDriver._attack_clip_score("Generic_Attack", "melee"))
	var empty_clip := Animation.new()
	empty_clip.length = 1.0
	var empty_quality := MonsterAnimationDriver.get_clip_quality(empty_clip)
	assert(not bool(empty_quality.get("usable", true)))
	assert(str(empty_quality.get("reason", "")) == "no_keyframes")
	var short_clip := Animation.new()
	short_clip.length = 0.01
	short_clip.add_track(Animation.TYPE_VALUE)
	short_clip.track_set_path(0, NodePath(".:visible"))
	short_clip.track_insert_key(0, 0.0, true)
	assert(str(MonsterAnimationDriver.get_clip_quality(short_clip).get("reason", "")) == "clip_too_short")
	var valid_clip := Animation.new()
	valid_clip.length = 1.0
	valid_clip.add_track(Animation.TYPE_VALUE)
	valid_clip.track_set_path(0, NodePath(".:visible"))
	valid_clip.track_insert_key(0, 0.0, true)
	valid_clip.track_insert_key(0, 1.0, false)
	var valid_quality := MonsterAnimationDriver.get_clip_quality(valid_clip)
	assert(bool(valid_quality.get("usable", false)))
	assert(int(valid_quality.get("keyed_track_count", 0)) == 1)
	assert(int(valid_quality.get("key_count", 0)) == 2)
	var valid_track_reports: Array = valid_quality.get("tracks", [])
	assert(valid_track_reports.size() == 1)
	var valid_track_report: Dictionary = valid_track_reports[0]
	assert(str(valid_track_report.get("path", "")) == ".:visible")
	empty_clip.free()
	short_clip.free()
	valid_clip.free()
	assert(float(elite.get("death_duration", 0.0)) > float(normal.get("death_duration", 0.0)))
	assert(float(MonsterAnimationDriver.get_rank_profile("unknown").get("attack_amplitude", 0.0)) == 1.0)


func _test_fengdu_region_entrances() -> void:
	var entrances := FengduRegionEntranceBuilder.build()
	assert(entrances.name == "FengduRegionEntrances")
	assert(entrances.get_child_count() == 4)
	var expected := {
		"Entrance_SouthernWraithMarsh": {"region": "southern_wraith_marsh", "position": Vector3(0.0, 0.0, -13.0)},
		"Entrance_WesternBoneWaste": {"region": "western_bone_waste", "position": Vector3(-55.0, 0.0, -60.0)},
		"Entrance_EasternForgottenBank": {"region": "eastern_forgotten_bank", "position": Vector3(55.0, 0.0, -60.0)},
		"Entrance_AncientBattlefield": {"region": "ancient_battlefield", "position": Vector3(-55.0, 0.0, 12.0)}
	}
	for marker_name in expected:
		var marker := entrances.get_node_or_null(marker_name)
		assert(marker is Node3D)
		assert(str(marker.get_meta("region_id", "")) == str(expected[marker_name]["region"]))
		assert(marker.position == expected[marker_name]["position"])
		assert(marker.get_node_or_null("BoundaryLintel") is MeshInstance3D)
		assert(marker.get_node_or_null("EntranceTitle") is Label3D)
		assert(marker.get_node_or_null("EntranceSubtitle") is Label3D)
		for child in marker.get_children():
			assert(child is MeshInstance3D or child is Label3D)
			assert(not child is StaticBody3D)
			assert(not child is CollisionShape3D)
	entrances.free()


func _test_fengdu_boss_lairs() -> void:
	var lairs := FengduBossLairBuilder.build()
	assert(lairs.name == "FengduBossLairLandmarks")
	var expected := {
		"BossLair_southern_marsh_boss_lair": {"region": "southern_wraith_marsh", "position": Vector3(34.0, 0.0, 88.0), "boss": "沉魂泽主", "min": 11, "max": 12},
		"BossLair_western_bone_boss_lair": {"region": "western_bone_waste", "position": Vector3(-68.0, 0.0, -88.0), "boss": "白骨将军", "min": 22, "max": 24},
		"BossLair_eastern_ferry_boss_lair": {"region": "eastern_forgotten_bank", "position": Vector3(88.0, 0.0, -88.0), "boss": "忘川水府妖帅", "min": 30, "max": 32},
		"BossLair_battlefield_boss_lair": {"region": "ancient_battlefield", "position": Vector3(-43.0, 0.0, 38.0), "boss": "古战魂将军", "min": 37, "max": 40}
	}
	assert(lairs.get_child_count() == expected.size())
	for lair_name in expected:
		var lair := lairs.get_node_or_null(lair_name)
		assert(lair is Node3D)
		assert(str(lair.get_meta("region_id", "")) == str(expected[lair_name]["region"]))
		assert(bool(lair.get_meta("visual_only", false)))
		assert(str(lair.get_meta("suggested_boss_name", "")) == str(expected[lair_name]["boss"]))
		assert(int(lair.get_meta("suggested_level_min", 0)) == int(expected[lair_name]["min"]))
		assert(int(lair.get_meta("suggested_level_max", 0)) == int(expected[lair_name]["max"]))
		assert(float(lair.get_meta("encounter_radius_m", 0.0)) == 8.0)
		assert(lair.position == expected[lair_name]["position"])
		assert(lair.get_node_or_null("BossDais") is MeshInstance3D)
		assert(lair.get_node_or_null("BossSealRing") is MeshInstance3D)
		assert(lair.get_node_or_null("BossLairTitle") is Label3D)
		assert(lair.get_node_or_null("BossLairSubtitle") is Label3D)
		var atmosphere_count := 0
		for atmosphere_node in lair.get_children():
			if str(atmosphere_node.name).begins_with("LairAtmosphere_"):
				atmosphere_count += 1
		assert(atmosphere_count >= 4)
		match lair_name:
			"BossLair_southern_marsh_boss_lair":
				assert(lair.get_node_or_null("LairAtmosphere_MarshMist_0") is MeshInstance3D)
			"BossLair_western_bone_boss_lair":
				assert(lair.get_node_or_null("LairAtmosphere_BoneSpire_0") is MeshInstance3D)
			"BossLair_eastern_ferry_boss_lair":
				assert(lair.get_node_or_null("LairAtmosphere_FerryCurrent_0") is MeshInstance3D)
			"BossLair_battlefield_boss_lair":
				assert(lair.get_node_or_null("LairAtmosphere_BattleWisp_0") is MeshInstance3D)
		assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", lair.position) == str(expected[lair_name]["region"]))
		for child in lair.get_children():
			assert(child is MeshInstance3D or child is Label3D)
			assert(not child is StaticBody3D)
			assert(not child is CollisionShape3D)
	lairs.free()
	var terrain := WorldTerrainBuilder.build("underworld_fengdu")
	assert(terrain.get_node_or_null("FengduBossLairLandmarks") is Node3D)
	terrain.free()


func _test_fengdu_outer_roads() -> void:
	var road_network := FengduOuterRoadBuilder.build()
	assert(road_network.name == "FengduOuterRoadNetwork")
	var expected_routes := {
		"OuterRoad_south_marsh": {"region": "南郊游魂泽", "end": Vector3(0.0, 0.0, 70.0)},
		"OuterRoad_west_bone": {"region": "西郊白骨荒原", "end": Vector3(-78.0, 0.0, -58.0)},
		"OuterRoad_east_ferry": {"region": "东郊忘川古渡", "end": Vector3(78.0, 0.0, -58.0)},
		"OuterRoad_southwest_battlefield": {"region": "古战场遗址", "end": Vector3(-70.0, 0.0, 30.0)}
	}
	for route_name in expected_routes:
		var route := road_network.get_node_or_null(route_name)
		assert(route is Node3D)
		assert(str(route.get_meta("destination_region", "")) == str(expected_routes[route_name]["region"]))
		assert(route.get_node_or_null("OriginWaystone") is MeshInstance3D)
		assert(route.get_node_or_null("DestinationWaystone") is MeshInstance3D)
		assert(route.get_node_or_null("DestinationWaystoneLabel") is Label3D)
		var segment_count := 0
		for child in route.get_children():
			if str(child.name).begins_with("RoadSegment_"):
				segment_count += 1
			assert(child is MeshInstance3D or child is Label3D)
			assert(not child is StaticBody3D)
			assert(not child is CollisionShape3D)
		assert(segment_count >= 2)
		var destination: Vector3 = expected_routes[route_name]["end"]
		assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", destination) == str(expected_routes[route_name]["region"]))
	assert(FengduOuterRoadBuilder.get_routes().size() == 4)
	road_network.free()


func _test_chunk_streaming() -> void:
	var host := Node3D.new()
	get_root().add_child(host)
	var streamer := Node3D.new()
	streamer.set_script(WorldChunkStreamerScript)
	streamer.call("configure", "underworld_fengdu", 48.0, 1)
	host.add_child(streamer)
	streamer.call("update_streaming", Vector3.ZERO)
	assert(int(streamer.call("get_loaded_chunk_count")) == 9)
	assert(streamer.get_node_or_null("GroundChunk_2_2") is StaticBody3D)
	streamer.call("update_streaming", Vector3(99.0, 0.0, 99.0))
	assert(int(streamer.call("get_loaded_chunk_count")) == 4)
	assert(streamer.get_node_or_null("GroundChunk_4_4") is StaticBody3D)
	host.free()


func _test_fengdu_city_blockout() -> void:
	var city := FengduCityBuilder.build()
	assert(city.get_node_or_null("District_imperial_palace") is StaticBody3D)
	assert(city.get_node_or_null("District_ghost_market") is StaticBody3D)
	assert(city.get_node_or_null("District_residential_quarter") is StaticBody3D)
	var ten_kings := city.get_node("District_ten_kings_manors")
	var king_seal_count := 0
	for child in ten_kings.get_children():
		if str(child.name).begins_with("TenKingName_"):
			king_seal_count += 1
	assert(king_seal_count == 10)
	var judge_court := city.get_node("District_judge_court")
	assert(judge_court.get_node_or_null("JudgeBench") is MeshInstance3D)
	assert(judge_court.get_node_or_null("JudgmentScroll") is MeshInstance3D)
	var ghost_registry := city.get_node("District_ghost_registry")
	var ledger_rack_count := 0
	for child in ghost_registry.get_children():
		if str(child.name).begins_with("GhostLedgerRack_"):
			ledger_rack_count += 1
	assert(ledger_rack_count == 6)
	var reincarnation_bureau := city.get_node("District_reincarnation_bureau")
	assert(reincarnation_bureau.get_node_or_null("SixPathsWheel") is MeshInstance3D)
	var six_path_count := 0
	for child in reincarnation_bureau.get_children():
		if str(child.name).begins_with("SixPathMarker_"):
			six_path_count += 1
	assert(six_path_count == 6)
	assert(city.get_node_or_null("SouthWall_-1.0") is StaticBody3D)
	assert(city.get_node_or_null("NorthWall_1.0") is StaticBody3D)
	assert(city.get_node_or_null("EastWall_-1.0") is StaticBody3D)
	assert(city.get_node_or_null("WestWall_1.0") is StaticBody3D)
	var gatehouse_names := [
		"NorthGatehouse", "SouthGatehouse", "EastGatehouse", "WestGatehouse"
	]
	for gatehouse_name in gatehouse_names:
		var gatehouse := city.get_node_or_null(gatehouse_name)
		assert(gatehouse is Node3D)
		assert(gatehouse.get_node_or_null("GateLintel") is MeshInstance3D)
		assert(gatehouse.get_node_or_null("GateInscription") is Label3D)
		assert(gatehouse.get_node_or_null("GateSoulLantern") is Node3D)
		for gate_child in gatehouse.get_children():
			assert(not (gate_child is CollisionShape3D))
	var corner_tower_names := [
		"CornerTower_NorthWest", "CornerTower_NorthEast",
		"CornerTower_SouthWest", "CornerTower_SouthEast"
	]
	for tower_name in corner_tower_names:
		var corner_tower := city.get_node_or_null(tower_name)
		assert(corner_tower is Node3D)
		for tower_child in corner_tower.get_children():
			assert(not (tower_child is CollisionShape3D))
	var north_wall := city.get_node("NorthWall_1.0")
	assert(north_wall.get_node_or_null("CollisionShape3D") is CollisionShape3D)
	var north_merlon_count := 0
	for child in north_wall.get_children():
		if str(child.name).begins_with("WallMerlon_"):
			north_merlon_count += 1
	assert(north_merlon_count >= 10)
	var north_wall_collision := north_wall.get_node("CollisionShape3D") as CollisionShape3D
	assert((north_wall_collision.shape as BoxShape3D).size == Vector3(41.0, 5.0, 1.8))
	var palace := city.get_node("District_imperial_palace")
	assert(palace.get_node_or_null("CollisionShape3D") is CollisionShape3D)
	assert(palace.get_node_or_null("DistrictLanternLeft") is Node3D)
	assert(palace.get_node_or_null("DistrictLanternRight/SoulFlame") is MeshInstance3D)
	assert(city.get_node_or_null("Road_imperial_palace_ten_kings_manors") is MeshInstance3D)
	city.free()


func _test_hell_floor_blockout() -> void:
	var floor_data := WorldMapCatalog.get_hell_floor_data(18)
	assert(not floor_data.is_empty())
	assert(str(floor_data.get("environment", "")) == "abyss")
	assert(not str(floor_data.get("objective", "")).is_empty())
	assert(WorldMapCatalog.resolve_hell_floor_number("underworld_hell_18") == 18)
	assert(WorldMapCatalog.resolve_hell_floor_number("underworld_hell_invalid") == 0)
	assert(WorldMapCatalog.resolve_hell_floor_number("underworld_hell_99") == 0)
	assert(WorldMapCatalog.resolve_region_name("underworld_hell_18", Vector3.ZERO) == "十八层地狱 · 第 18 层")
	var floor_scene := HellFloorBuilder.build(18)
	assert(str(floor_scene.get_meta("hell_floor_id", "")) == "hell_18")
	assert(floor_scene.get_node_or_null("EntrancePortal") is Node3D)
	assert(floor_scene.get_node_or_null("TrialExitPortal") is Node3D)
	assert(floor_scene.get_node_or_null("GuardianDais") is MeshInstance3D)
	assert(floor_scene.get_node_or_null("ArenaWallX_-1.0") is StaticBody3D)
	floor_scene.free()


func _test_fengdu_navigation() -> void:
	var network := FengduNavigation.build_city_network(WorldMapCatalog.get_fengdu_city_plan())
	var validation := FengduNavigation.validate_network(network)
	assert(bool(validation.get("valid", false)))
	assert(int(validation.get("node_count", 0)) == 15)
	assert(int(validation.get("edge_count", 0)) == 11)

	var open_route := FengduNavigation.find_path(network, "imperial_palace", "north_gate")
	assert(bool(open_route.get("found", false)))
	assert(open_route.get("node_ids", []).has("north_gate"))

	var closed_route := FengduNavigation.find_path(network, "imperial_palace", "north_gate", {"closed_gates": ["north_gate"]})
	assert(not bool(closed_route.get("found", false)))
	assert(str(closed_route.get("reason", "")) == "unreachable")

	var alternate_route := FengduNavigation.find_path(network, "ghost_registry", "ghost_market", {"blocked_edge_ids": ["city_road_05"]})
	assert(bool(alternate_route.get("found", false)))

	var narrow_route := FengduNavigation.find_path(network, "imperial_palace", "north_gate", {"minimum_width": 13.0})
	assert(not bool(narrow_route.get("found", false)))

	var nearest := FengduNavigation.find_nearest_node(network, Vector3(0.0, 0.0, -81.36), ["palace", "court"])
	assert(bool(nearest.get("found", false)))
	assert(str(nearest.get("node_id", "")) == "imperial_palace")

	var restricted_network: Dictionary = network.duplicate(true)
	for edge_variant in restricted_network.get("edges", []):
		var edge: Dictionary = edge_variant
		if str(edge.get("gate_id", "")) == "north_gate":
			edge["required_access"] = "north_gate_pass"
	var denied_route := FengduNavigation.find_path(restricted_network, "imperial_palace", "north_gate")
	assert(not bool(denied_route.get("found", false)))
	var permitted_route := FengduNavigation.find_path(restricted_network, "imperial_palace", "north_gate", {"access_tags": ["north_gate_pass"]})
	assert(bool(permitted_route.get("found", false)))

	var district_route := FengduNavigation.find_path_to_district(
		network, Vector3(0.0, 0.0, -81.36), "ghost_market",
		[{"id": "market_main_entry", "district_id": "ghost_market", "navigation_node_id": "ghost_market", "service": "trade"}]
	)
	assert(bool(district_route.get("found", false)))
	assert(str(district_route.get("destination_service", "")) == "trade")

	var disabled_network: Dictionary = network.duplicate(true)
	for node_variant in disabled_network.get("nodes", []):
		var node: Dictionary = node_variant
		if str(node.get("id", "")) == "imperial_palace":
			node["enabled"] = false
	var disabled_nearest := FengduNavigation.find_nearest_node(disabled_network, Vector3(0.0, 0.0, -81.36), ["palace", "court"])
	assert(str(disabled_nearest.get("node_id", "")) != "imperial_palace")

	# The playable 1.9 km graybox uses the canonical meter-scale layout graph,
	# not the separate 256 m city-plan prototype graph above.
	var playable_network: Dictionary = FengduWorldLayout.get_navigation_network()
	var playable_validation := FengduNavigation.validate_network(playable_network)
	assert(bool(playable_validation.get("valid", false)))
	var expected_gate_edges := {
		"road.gate.north": "north_heaven_gate",
		"road.gate.south": "south_ghost_gate",
		"road.gate.east": "east_mystic_gate",
		"road.gate.west": "west_dark_gate"
	}
	var gate_edge_count := 0
	for edge_variant in playable_network.get("edges", []):
		var edge: Dictionary = edge_variant
		var edge_id := str(edge.get("id", ""))
		if expected_gate_edges.has(edge_id):
			gate_edge_count += 1
			assert(str(edge.get("gate_id", "")) == str(expected_gate_edges[edge_id]))
	assert(gate_edge_count == 4)
	var playable_open_route := FengduNavigation.find_path(playable_network, "junction.center", "gate.north")
	assert(bool(playable_open_route.get("found", false)))
	var playable_closed_route := FengduNavigation.find_path(
		playable_network, "junction.center", "gate.north", {"closed_gates": ["north_heaven_gate"]}
	)
	assert(not bool(playable_closed_route.get("found", false)))
	var other_gate_route := FengduNavigation.find_path(playable_network, "junction.center", "gate.south", {"closed_gates": ["north_heaven_gate"]})
	assert(bool(other_gate_route.get("found", false)))

	# Exercise the actual large-graybox adapter: local gate state must feed its public route API.
	var gate_adapter := Node3D.new()
	gate_adapter.set_script(FengduGraybox)
	gate_adapter.call("_build_activity_registry")
	assert(bool(gate_adapter.call("set_local_gate_state", "north_heaven_gate", false)))
	var adapter_north_route: Dictionary = gate_adapter.call(
		"get_navigation_route_between_positions", Vector3.ZERO, Vector3(0.0, 0.0, 96.0)
	)
	assert(not bool(adapter_north_route.get("found", false)))
	var adapter_south_route: Dictionary = gate_adapter.call(
		"get_navigation_route_between_positions", Vector3.ZERO, Vector3(0.0, 0.0, -96.0)
	)
	assert(bool(adapter_south_route.get("found", false)))
	assert(not bool(gate_adapter.call("set_local_gate_state", "unknown_gate", false)))
	assert(not bool(gate_adapter.call("set_local_gate_policy", "unknown_gate", {"lockdown": true})))
	var visitor_identity := {"has_valid_pass": false, "faction_permitted": true, "is_official": false, "is_emergency_responder": false, "is_wanted": false, "has_gate_override": false}
	gate_adapter.set("npc_world_minutes", 2.0 * 60.0)
	var curfew_denial: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", visitor_identity)
	assert(not bool(curfew_denial.get("allowed", true)))
	assert(str(curfew_denial.get("code", "")) == "curfew_pass_required")
	var pass_identity := visitor_identity.duplicate(true)
	pass_identity["has_valid_pass"] = true
	var curfew_pass: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", pass_identity)
	assert(bool(curfew_pass.get("allowed", false)))
	pass_identity["is_wanted"] = true
	var wanted_denial: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", pass_identity)
	assert(str(wanted_denial.get("code", "")) == "wanted")
	pass_identity["is_wanted"] = false
	gate_adapter.set("npc_world_minutes", 10.0 * 60.0)
	assert(bool(gate_adapter.call("set_local_gate_policy", "north_heaven_gate", {"require_pass": true})))
	var no_pass_denial: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", visitor_identity)
	assert(str(no_pass_denial.get("code", "")) == "pass_required")
	assert(bool(gate_adapter.call("set_local_gate_state", "north_heaven_gate", false)))
	var closed_gate_denial: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", pass_identity)
	assert(str(closed_gate_denial.get("code", "")) == "gate_closed")
	var override_identity := pass_identity.duplicate(true)
	override_identity["has_gate_override"] = true
	assert(bool(gate_adapter.call("set_local_gate_policy", "north_heaven_gate", {"lockdown": true})))
	var lockdown_denial: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", override_identity)
	assert(str(lockdown_denial.get("code", "")) == "lockdown")
	override_identity["is_emergency_responder"] = true
	var emergency_access: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", override_identity)
	assert(bool(emergency_access.get("allowed", false)))
	assert(bool(gate_adapter.call("set_local_gate_policy", "north_heaven_gate", {"restrict_faction": true, "lockdown": false, "require_pass": false})))
	var faction_identity := visitor_identity.duplicate(true)
	faction_identity["faction_permitted"] = false
	var faction_denial: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", faction_identity)
	assert(str(faction_denial.get("code", "")) == "faction_restricted")
	var emergency_faction_access: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", override_identity)
	assert(bool(emergency_faction_access.get("allowed", false)))
	assert(bool(gate_adapter.call("set_local_gate_policy", "north_heaven_gate", {"restrict_faction": false, "require_pass": false})))
	assert(bool(gate_adapter.call("set_local_gate_state", "north_heaven_gate", true)))
	assert(bool(gate_adapter.call("set_local_gate_state", "south_ghost_gate", false)))
	assert(bool(gate_adapter.call("set_city_alert_level", "watch")))
	var watch_status: Dictionary = gate_adapter.call("get_city_alert_status")
	assert(str(watch_status.get("level", "")) == "watch")
	var watch_denial: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", visitor_identity)
	assert(str(watch_denial.get("code", "")) == "pass_required")
	assert(bool(gate_adapter.call("set_city_alert_level", "lockdown")))
	var lockdown_status: Dictionary = gate_adapter.call("get_city_alert_status")
	assert(int(lockdown_status.get("closed_gate_count", 0)) == 4)
	var lockdown_visitor: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", pass_identity)
	assert(str(lockdown_visitor.get("code", "")) == "lockdown")
	assert(bool(gate_adapter.call("set_city_alert_level", "watch")))
	var watch_restore_status: Dictionary = gate_adapter.call("get_city_alert_status")
	assert(int(watch_restore_status.get("closed_gate_count", 0)) == 1)
	assert(not bool(gate_adapter.call("evaluate_local_gate_access", "south_ghost_gate", pass_identity).get("allowed", true)))
	assert(bool(gate_adapter.call("set_city_alert_level", "normal")))
	var normal_status: Dictionary = gate_adapter.call("get_city_alert_status")
	assert(int(normal_status.get("closed_gate_count", 0)) == 1)
	var normal_access: Dictionary = gate_adapter.call("evaluate_local_gate_access", "north_heaven_gate", visitor_identity)
	assert(bool(normal_access.get("allowed", false)))
	assert(not bool(gate_adapter.call("set_city_alert_level", "invalid_level")))
	var gate_roster: Array = FengduWorldLayout.get_gate_guard_roster()
	assert(gate_roster.size() == 4)
	var gate_guard_points := 0
	var shift_coverage: Dictionary = {}
	for activity_point in FengduWorldLayout.get_npc_activity_points():
		if str(activity_point.get("role", "")) != "gate_guard":
			continue
		gate_guard_points += 1
		var roster_key := str(activity_point.get("gate_id", "")) + ":" + str(activity_point.get("shift_tag", ""))
		shift_coverage[roster_key] = int(shift_coverage.get(roster_key, 0)) + 1
	assert(gate_guard_points == 8)
	for gate in gate_roster:
		var gate_id := str(gate.get("gate_id", ""))
		assert(int(shift_coverage.get(gate_id + ":day", 0)) == 1)
		assert(int(shift_coverage.get(gate_id + ":night", 0)) == 1)
	assert(bool(gate_adapter.call("_is_gate_guard_shift_active", "day", 6)))
	assert(bool(gate_adapter.call("_is_gate_guard_shift_active", "day", 17)))
	assert(not bool(gate_adapter.call("_is_gate_guard_shift_active", "day", 18)))
	assert(bool(gate_adapter.call("_is_gate_guard_shift_active", "night", 18)))
	assert(bool(gate_adapter.call("_is_gate_guard_shift_active", "night", 5)))
	assert(not bool(gate_adapter.call("_is_gate_guard_shift_active", "night", 6)))
	var day_guard_root := Node3D.new()
	var day_guard := {"role": "gate_guard", "gate_id": "north_heaven_gate", "shift_tag": "day", "root": day_guard_root}
	assert(bool(gate_adapter.call("set_local_gate_state", "north_heaven_gate", true)))
	assert(bool(gate_adapter.call("_apply_gate_guard_shift", day_guard, 9)))
	assert(day_guard_root.visible)
	assert(str(day_guard.get("state", "")) == "gate_watch")
	assert(bool(gate_adapter.call("set_local_gate_state", "north_heaven_gate", false)))
	assert(bool(gate_adapter.call("_apply_gate_guard_shift", day_guard, 9)))
	assert(str(day_guard.get("state", "")) == "gate_sealed_watch")
	assert(not bool(gate_adapter.call("_apply_gate_guard_shift", day_guard, 18)))
	assert(not day_guard_root.visible)
	day_guard_root.free()
	gate_adapter.free()



func _test_animation_track_target_validation() -> void:
	var model_root := Node3D.new()
	model_root.name = "Model"
	var animation_player := AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	model_root.add_child(animation_player)
	animation_player.root_node = NodePath("..")
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	skeleton.add_bone("Root")
	skeleton.add_bone("Spine")
	model_root.add_child(skeleton)
	var valid_bone := MonsterAnimationDriver.inspect_animation_track_target(animation_player, NodePath("Skeleton3D:Spine"))
	assert(bool(valid_bone.get("target_resolved", false)))
	assert(bool(valid_bone.get("bone_binding_checked", false)))
	assert(bool(valid_bone.get("bone_binding_valid", false)))
	var missing_bone := MonsterAnimationDriver.inspect_animation_track_target(animation_player, NodePath("Skeleton3D:MissingBone"))
	assert(bool(missing_bone.get("target_resolved", false)))
	assert(not bool(missing_bone.get("bone_binding_valid", true)))
	assert(str(missing_bone.get("reason", "")) == "missing_skeleton_bone")
	var unresolved := MonsterAnimationDriver.inspect_animation_track_target(animation_player, NodePath("MissingNode:SomeBone"))
	assert(not bool(unresolved.get("target_resolved", true)))
	assert(str(unresolved.get("reason", "")) == "unresolved_node_path")
	var valid_animation := Animation.new()
	valid_animation.add_track(Animation.TYPE_POSITION_3D)
	valid_animation.track_set_path(0, NodePath("Skeleton3D:Spine"))
	valid_animation.track_insert_key(0, 0.0, Vector3.ZERO)
	var valid_quality := MonsterAnimationDriver.get_clip_quality(valid_animation, animation_player)
	assert(bool(valid_quality.get("usable", false)))
	assert(int(valid_quality.get("invalid_bone_binding_count", 0)) == 0)
	var broken_animation := Animation.new()
	broken_animation.add_track(Animation.TYPE_POSITION_3D)
	broken_animation.track_set_path(0, NodePath("Skeleton3D:MissingBone"))
	broken_animation.track_insert_key(0, 0.0, Vector3.ZERO)
	var broken_quality := MonsterAnimationDriver.get_clip_quality(broken_animation, animation_player)
	assert(not bool(broken_quality.get("usable", true)))
	assert(int(broken_quality.get("invalid_bone_binding_count", 0)) == 1)
	assert(str(broken_quality.get("reason", "")) == "invalid_skeleton_bone_binding")
	var unresolved_animation := Animation.new()
	unresolved_animation.add_track(Animation.TYPE_POSITION_3D)
	unresolved_animation.track_set_path(0, NodePath("MissingNode:SomeBone"))
	unresolved_animation.track_insert_key(0, 0.0, Vector3.ZERO)
	var unresolved_quality := MonsterAnimationDriver.get_clip_quality(unresolved_animation, animation_player)
	assert(bool(unresolved_quality.get("usable", false)))
	assert(int(unresolved_quality.get("unresolved_target_count", 0)) == 1)
	model_root.free()


func _test_boss_attack_event_deduplication() -> void:
	var state: Dictionary = {}
	var windup := {"phase": "windup", "attack_style": "heavy_slam", "attack_id": "slam-01", "event_id": "event-windup-01", "event_timestamp_msec": 1000}
	var first := BossCombatPresentation.resolve_attack_event_state(state, windup)
	assert(bool(first.get("accepted", false)))
	state = first.get("state", {})
	var duplicate_windup := BossCombatPresentation.resolve_attack_event_state(state, windup)
	assert(not bool(duplicate_windup.get("accepted", true)))
	assert(str(duplicate_windup.get("reason", "")) == "duplicate_event_id")
	var impact := {"phase": "impact", "attack_style": "heavy_slam", "attack_id": "slam-01", "event_id": "event-impact-01", "event_timestamp_msec": 1500}
	var impact_result := BossCombatPresentation.resolve_attack_event_state(state, impact)
	assert(bool(impact_result.get("accepted", false)))
	state = impact_result.get("state", {})
	assert(not bool(BossCombatPresentation.resolve_attack_event_state(state, impact).get("accepted", true)))
	var next_windup := {"phase": "windup", "attack_style": "heavy_slam", "attack_id": "slam-02", "event_id": "event-windup-02", "event_timestamp_msec": 2000}
	var next_result := BossCombatPresentation.resolve_attack_event_state(state, next_windup)
	assert(bool(next_result.get("accepted", false)))
	state = next_result.get("state", {})
	var cancelled := {"phase": "cancelled", "attack_style": "heavy_slam", "attack_id": "slam-02", "event_id": "event-cancel-02", "event_timestamp_msec": 2100}
	var cancelled_result := BossCombatPresentation.resolve_attack_event_state(state, cancelled)
	assert(bool(cancelled_result.get("accepted", false)))
	state = cancelled_result.get("state", {})
	var stale_impact := {"phase": "impact", "attack_style": "heavy_slam", "attack_id": "slam-02", "event_id": "event-late-impact-02", "event_timestamp_msec": 2050}
	assert(not bool(BossCombatPresentation.resolve_attack_event_state(state, stale_impact).get("accepted", true)))
	var fallback_state: Dictionary = {}
	var fallback_windup := BossCombatPresentation.resolve_attack_event_state(fallback_state, {"phase": "windup", "attack_style": "frost_bolt"})
	assert(bool(fallback_windup.get("accepted", false)))
	fallback_state = fallback_windup.get("state", {})
	assert(not bool(BossCombatPresentation.resolve_attack_event_state(fallback_state, {"phase": "windup", "attack_style": "frost_bolt"}).get("accepted", true)))
	var fallback_impact := BossCombatPresentation.resolve_attack_event_state(fallback_state, {"phase": "impact", "attack_style": "frost_bolt"})
	assert(bool(fallback_impact.get("accepted", false)))
	fallback_state = fallback_impact.get("state", {})
	assert(bool(BossCombatPresentation.resolve_attack_event_state(fallback_state, {"phase": "windup", "attack_style": "frost_bolt"}).get("accepted", false)))
	assert(not bool(BossCombatPresentation.resolve_attack_event_state(fallback_state, {"phase": "recovery", "attack_style": "frost_bolt"}).get("accepted", true)))


func _test_boss_skill_visual_profiles() -> void:
	var cases := [
		["marsh", "heavy_slam", "windup", "沼泽水雾脉冲"],
		["bone", "heavy_slam", "impact", "白骨裂地震颤"],
		["ferry", "frost_bolt", "windup", "忘川回流涡旋"],
		["battlefield", "heavy_slam", "impact", "战阵阴火脉冲"]
	]
	var seen_ids: Dictionary = {}
	for item in cases:
		var profile := BossArenaVisualBuilder.get_skill_visual_profile(str(item[0]), str(item[1]), str(item[2]))
		assert(str(profile.get("effect_name", "")) == str(item[3]))
		assert(not str(profile.get("id", "")).is_empty())
		seen_ids[str(profile.get("id", ""))] = true
		assert(float(profile.get("duration", 0.0)) > 0.0)
		assert(float(profile.get("end_scale", 0.0)) > 0.0)
		assert(float(profile.get("alpha", 0.0)) > 0.0 and float(profile.get("alpha", 1.0)) <= 1.0)
	assert(seen_ids.size() == cases.size())
	assert(BossArenaVisualBuilder.get_skill_visual_profile("marsh", "heavy_slam", "recovery").is_empty())


func _test_boss_arena_visuals() -> void:
	var profiles := [
		{"id": "marsh", "accent": Color("#4faeb8")},
		{"id": "bone", "accent": Color("#c8c0aa")},
		{"id": "ferry", "accent": Color("#53c6b2")},
		{"id": "battlefield", "accent": Color("#d66b55")},
		{"id": "neutral", "accent": Color("#c65d55")}
	]
	for profile in profiles:
		var aura := BossArenaVisualBuilder.build(profile)
		assert(aura.name == "BossArenaAura")
		assert(bool(aura.get_meta("visual_only", false)))
		assert(str(aura.get_meta("theme_id", "")) == str(profile["id"]))
		assert(aura.get_child_count() >= 2)
		BossArenaVisualBuilder.animate(aura, 1.25, "stable", 1.0)
		BossArenaVisualBuilder.animate(aura, 2.5, "wounded", 1.2)
		BossArenaVisualBuilder.animate(aura, 3.75, "critical", 1.35)
		assert(float(aura.get_meta("phase_intensity", 1.0)) >= 1.0)
		assert(str(aura.get_meta("visual_only", false)) == "true")
		var pending: Array[Node] = [aura]
		while not pending.is_empty():
			var current: Node = pending.pop_back()
			assert(not (current is CollisionObject3D))
			for child in current.get_children():
				pending.append(child)
		aura.free()


func _test_fengdu_hell_gate_landmark() -> void:
	var terrain := WorldTerrainBuilder.build("underworld_fengdu")
	var complex := terrain.get_node_or_null("FengduEighteenHellsGateComplex")
	assert(complex is Node3D)
	var city_hall := complex.get_node_or_null("EighteenHellsHall")
	var outer_gate := complex.get_node_or_null("EighteenHellsOuterGate")
	var route := complex.get_node_or_null("HellFlightRouteBeacons")
	var warden := complex.get_node_or_null("HellGateWardenGuide")
	var stele_gallery := complex.get_node_or_null("EighteenHellsSteleGallery")
	assert(city_hall is Node3D)
	assert(outer_gate is Node3D)
	assert(route is Node3D)
	assert(warden is Node3D)
	assert(warden.get_node_or_null("WardenCollision") is StaticBody3D)
	assert(stele_gallery is Node3D)
	assert(stele_gallery.get_child_count() == 18)
	for floor_number in range(1, 19):
		var stele := stele_gallery.get_node_or_null("HellFloorStele_%02d" % floor_number)
		assert(stele is Node3D)
		var radius := Vector2(stele.position.x, stele.position.z).length()
		assert(radius <= 24.0)
		assert(stele.get_node_or_null("SteleFloorName") is Label3D)
		assert(stele.get_node_or_null("SteleSeal") is Label3D)
		assert(stele.get_node_or_null("SteleCollision") is StaticBody3D)
	assert(city_hall.get_node_or_null("CityTeleportArray_Ring_1") is MeshInstance3D)
	assert(city_hall.get_node_or_null("CityArrayInteractionArea") is Area3D)
	assert(outer_gate.get_node_or_null("HellThresholdSeal") is MeshInstance3D)
	assert(route.get_child_count() == 3)
	assert(WorldMapCatalog.resolve_region_name("underworld_fengdu", Vector3(-72.0, 0.0, 68.0)) == "十八狱镇狱门外")
	assert(FengduHellGateBuilder.get_city_array_position().distance_to(FengduHellGateBuilder.get_outer_gate_position()) > 80.0)
	terrain.free()


func _test_hell_floor_visual_themes() -> void:
	var landmark_names := {
		4: "SinMirrorGlass_00",
		5: "SteamCage_00",
		6: "BronzePunishmentPillar_00",
		7: "BladeMountainPeak_00",
		8: "FrozenSoulSpire_00",
		9: "BoilingOilCauldron_00",
		10: "OxSoulPit",
		11: "StonePressBlock_00",
		12: "SoulMortar_00",
		13: "BloodPool_00",
		14: "WrongfulDeathHouse_00_00",
		15: "DismembermentFrame_00",
		16: "VolcanicVent_00",
		17: "WorldGrindingStone_west",
		18: "AbyssSealPlatform"
	}
	for floor_number in range(1, 19):
		var floor_root := HellFloorBuilder.build(floor_number)
		assert(floor_root is Node3D)
		assert(int(floor_root.get_meta("hell_floor_number", 0)) == floor_number)
		var atmosphere := floor_root.get_node_or_null("HellFloorAtmosphere") as WorldEnvironment
		assert(atmosphere is WorldEnvironment)
		assert(atmosphere.environment != null)
		assert(atmosphere.environment.fog_enabled)
		var profile: Dictionary = floor_root.get_meta("environment_profile", {})
		assert(int(profile.get("floor", 0)) == floor_number)
		var catalog_data := WorldMapCatalog.get_hell_floor_data(floor_number)
		assert(str(floor_root.get_meta("environment_id", "")) == str(catalog_data.get("environment", "")))
		assert(str(floor_root.get_meta("hazard_id", "")) == str(catalog_data.get("hazard", "")))
		assert(float(profile.get("fog_density", 0.0)) > 0.0)
		if landmark_names.has(floor_number):
			assert(floor_root.get_node_or_null(str(landmark_names[floor_number])) is MeshInstance3D)
		assert(floor_root.get_node_or_null("TrialArenaFloor") is StaticBody3D)
		assert(floor_root.get_node_or_null("GuardianDais") is MeshInstance3D)
		var hazard_zones := floor_root.get_node_or_null("HellHazardZoneFootprints")
		assert(hazard_zones is Node3D)
		assert(bool(hazard_zones.get_meta("visual_only", false)))
		assert(bool(hazard_zones.get_meta("server_authority_required", false)))
		var expected_hazard_visuals := HellFloorBuilder.get_hazard_zone_specs(floor_number).size()
		if floor_number == 5:
			expected_hazard_visuals += 3
			for vent_index in range(3):
				var steam_plume := hazard_zones.get_node_or_null("SteamVentVisual_%02d" % (vent_index + 1)) as MeshInstance3D
				assert(steam_plume is MeshInstance3D)
				assert(not steam_plume.visible)
				assert(bool(steam_plume.get_meta("visual_only", false)))
		if floor_number == 7:
			expected_hazard_visuals += 1
			var blade_sweep := hazard_zones.get_node_or_null("BladeSweepVisual") as MeshInstance3D
			assert(blade_sweep is MeshInstance3D)
			assert(not blade_sweep.visible)
			assert(bool(blade_sweep.get_meta("visual_only", false)))
		assert(hazard_zones.get_child_count() == expected_hazard_visuals)
		assert(hazard_zones.get_child_count() > 0)
		var pending_nodes: Array[Node] = [hazard_zones]
		while not pending_nodes.is_empty():
			var current: Node = pending_nodes.pop_back()
			assert(not (current is CollisionObject3D))
			for child in current.get_children():
				pending_nodes.append(child)
		floor_root.free()
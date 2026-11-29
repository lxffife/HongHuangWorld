extends RefCounted
## Theme-specific boss arena aura. Visual-only: no collision, damage or gameplay state.

static func build(theme: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "BossArenaAura"
	var theme_id := str(theme.get("id", "neutral"))
	var accent: Color = theme.get("accent", Color("#c65d55"))
	root.set_meta("theme_id", theme_id)
	root.set_meta("visual_only", true)
	match theme_id:
		"marsh":
			_add_rings(root, accent, [2.05, 2.65, 3.25], 0.22)
			_add_mist_columns(root, accent)
		"bone":
			_add_rings(root, accent, [2.7], 0.18)
			_add_bone_spikes(root)
		"ferry":
			_add_rings(root, accent, [2.15, 2.75, 3.35], 0.3)
		"battlefield":
			_add_rings(root, accent, [2.45, 3.15], 0.2)
			_add_battle_flames(root, accent)
		_:
			_add_rings(root, accent, [2.25, 2.95], 0.18)
	return root


static func get_skill_visual_profile(theme_id: String, attack_style: String, phase: String) -> Dictionary:
	if phase not in ["windup", "impact", "cancelled"]:
		return {}
	var accent := Color("#c65d55")
	var effect_name := "冥界魂力震荡"
	match theme_id:
		"marsh":
			accent = Color("#4faeb8")
			effect_name = "沼泽水雾脉冲"
		"bone":
			accent = Color("#c8c0aa")
			effect_name = "白骨裂地震颤"
		"ferry":
			accent = Color("#53c6b2")
			effect_name = "忘川回流涡旋"
		"battlefield":
			accent = Color("#d66b55")
			effect_name = "战阵阴火脉冲"
	var duration := 0.48 if phase == "windup" else 0.42 if phase == "impact" else 0.30
	var end_scale := 0.92 if phase == "windup" else 1.35 if phase == "impact" else 0.72
	var alpha := 0.32 if phase == "windup" else 0.62 if phase == "impact" else 0.20
	if attack_style in ["frost_bolt", "soul_bolt"]:
		end_scale *= 0.82
	elif attack_style == "poison_bolt":
		end_scale *= 0.9
	return {
		"id": "%s_%s_%s" % [theme_id, attack_style, phase],
		"theme_id": theme_id,
		"phase": phase,
		"attack_style": attack_style,
		"effect_name": effect_name,
		"accent": accent,
		"duration": duration,
		"end_scale": end_scale,
		"alpha": alpha
	}


static func play_skill_event(root: Node3D, theme_id: String, attack_style: String, phase: String, attack_radius: float = 0.0) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	var profile := get_skill_visual_profile(theme_id, attack_style, phase)
	if profile.is_empty():
		return
	var effect := Node3D.new()
	effect.name = "BossSkillEvent_" + str(profile.get("id", "unknown"))
	effect.set_meta("visual_only", true)
	effect.set_meta("skill_event_id", profile.get("id", ""))
	var accent: Color = profile.get("accent", Color("#c65d55"))
	var radius := clampf(attack_radius, 1.6, 8.0) if attack_radius > 0.0 else 2.8
	match theme_id:
		"marsh":
			_add_skill_ring(effect, "MarshPulseRing", radius, accent, 0.32, 0.12)
			_add_skill_mist(effect, accent, radius * 0.72)
		"bone":
			_add_skill_ring(effect, "BoneRiftRing", radius, accent, 0.58, 0.10)
			_add_skill_spikes(effect, accent, radius * 0.78)
		"ferry":
			_add_skill_ring(effect, "FerryOuterCurrent", radius, accent, 0.28, 0.10)
			_add_skill_ring(effect, "FerryInnerCurrent", radius * 0.68, accent, 0.42, 0.16)
		"battlefield":
			_add_skill_ring(effect, "BattleArrayRing", radius, accent, 0.45, 0.10)
			_add_skill_flare(effect, accent, radius * 0.72)
		_:
			_add_skill_ring(effect, "NeutralPulseRing", radius, accent, 0.30, 0.10)
	for child in effect.get_children():
		if child is MeshInstance3D:
			var phase_material := (child as MeshInstance3D).material_override as StandardMaterial3D
			if phase_material != null:
				var phase_color := phase_material.albedo_color
				phase_color.a = minf(phase_color.a, float(profile.get("alpha", 0.3)))
				phase_material.albedo_color = phase_color
	root.add_child(effect)
	var duration := float(profile.get("duration", 0.4))
	var start_scale := 0.22 if phase == "windup" else 0.52 if phase == "impact" else 0.38
	effect.scale = Vector3.ONE * start_scale
	var tween := effect.create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(effect, "scale", Vector3.ONE * float(profile.get("end_scale", 1.0)), duration)
	for child in effect.get_children():
		if child is MeshInstance3D:
			var material := (child as MeshInstance3D).material_override as StandardMaterial3D
			if material != null:
				tween.tween_property(material, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(Callable(effect, "queue_free"))


static func _add_skill_ring(root: Node3D, node_name: String, radius: float, accent: Color, alpha: float, y: float) -> void:
	var ring := MeshInstance3D.new()
	ring.name = node_name
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(radius - 0.075, 0.1)
	mesh.outer_radius = radius
	mesh.rings = 40
	mesh.ring_segments = 8
	ring.mesh = mesh
	ring.position.y = y
	ring.material_override = _make_material(accent, alpha, 2.0)
	root.add_child(ring)


static func _add_skill_mist(root: Node3D, accent: Color, radius: float) -> void:
	for index in range(3):
		var angle := TAU * float(index) / 3.0
		var mist := MeshInstance3D.new()
		mist.name = "MarshSkillMist_%d" % index
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.035
		mesh.bottom_radius = 0.22
		mesh.height = 1.15
		mesh.radial_segments = 7
		mist.mesh = mesh
		mist.position = Vector3(cos(angle) * radius, 0.55, sin(angle) * radius)
		mist.material_override = _make_material(accent, 0.22, 1.8)
		root.add_child(mist)


static func _add_skill_spikes(root: Node3D, accent: Color, radius: float) -> void:
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var spike := MeshInstance3D.new()
		spike.name = "BoneSkillSpike_%d" % index
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.015
		mesh.bottom_radius = 0.13
		mesh.height = 0.85
		mesh.radial_segments = 5
		spike.mesh = mesh
		spike.position = Vector3(cos(angle) * radius, 0.38, sin(angle) * radius)
		spike.rotation.z = cos(angle) * -0.25
		spike.rotation.x = sin(angle) * 0.25
		spike.material_override = _make_material(accent, 0.76, 1.3)
		root.add_child(spike)


static func _add_skill_flare(root: Node3D, accent: Color, radius: float) -> void:
	for index in range(4):
		var angle := TAU * float(index) / 4.0
		var flare := MeshInstance3D.new()
		flare.name = "BattleSkillFlare_%d" % index
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12, 0.08, radius * 0.72)
		flare.mesh = mesh
		flare.position = Vector3(cos(angle) * radius * 0.34, 0.14, sin(angle) * radius * 0.34)
		flare.rotation.y = -angle
		flare.material_override = _make_material(accent, 0.52, 2.4)
		root.add_child(flare)


static func animate(root: Node3D, elapsed: float, health_state: String, phase_intensity: float = 1.0) -> void:
	if not is_instance_valid(root):
		return
	var critical := health_state == "critical"
	var wounded := health_state == "wounded"
	var phase_boost := clampf(phase_intensity, 1.0, 1.6)
	var pulse := 1.0 + sin(elapsed * (4.2 if critical else 1.8) * phase_boost) * ((0.065 if critical else 0.025) * phase_boost)
	root.scale = Vector3.ONE * pulse
	root.rotation.y = elapsed * (0.32 if critical else 0.16) * phase_boost
	for child in root.get_children():
		if not child is MeshInstance3D:
			continue
		var mesh_node := child as MeshInstance3D
		var phase := float(abs(hash(mesh_node.name)) % 100) * 0.07
		if mesh_node.name.begins_with("MarshMistColumn_"):
			mesh_node.position.y = 0.72 + sin(elapsed * 1.3 + phase) * 0.22
			mesh_node.rotation.y = sin(elapsed * 0.7 + phase) * 0.24
		elif mesh_node.name.begins_with("BattlefieldWisp_"):
			mesh_node.position.y = 0.48 + sin(elapsed * 2.0 + phase) * 0.18
			mesh_node.scale = Vector3.ONE * (1.0 + sin(elapsed * 2.8 + phase) * 0.14)
		elif mesh_node.name.begins_with("BoneArenaSpike_"):
			mesh_node.rotation.y = sin(elapsed * 0.55 + phase) * 0.08
		var material := mesh_node.material_override as StandardMaterial3D
		if material != null:
			var base_emission := float(mesh_node.get_meta("base_emission", material.emission_energy_multiplier))
			var factor := 1.9 if critical else 1.35 if wounded else 1.0
			factor *= phase_boost
			material.emission_energy_multiplier = base_emission * factor * (1.0 + (sin(elapsed * 5.0 + phase) * 0.16 if critical else 0.0))


static func play_collapse(root: Node3D, duration: float = 0.62) -> void:
	if not is_instance_valid(root):
		return
	var tween := root.create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(root, "scale", Vector3.ONE * 0.08, duration)
	for child in root.get_children():
		if child is MeshInstance3D:
			var material := (child as MeshInstance3D).material_override as StandardMaterial3D
			if material != null:
				tween.tween_property(material, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(Callable(root, "queue_free"))


static func _add_rings(root: Node3D, accent: Color, radii: Array, alpha: float) -> void:
	for index in range(radii.size()):
		var radius := float(radii[index])
		var ring := MeshInstance3D.new()
		ring.name = "ArenaRing_%d" % index
		var mesh := TorusMesh.new()
		mesh.inner_radius = radius - 0.055
		mesh.outer_radius = radius
		mesh.rings = 36
		mesh.ring_segments = 8
		ring.mesh = mesh
		ring.position.y = 0.10 + float(index) * 0.035
		ring.material_override = _make_material(accent, alpha, 1.4 + float(index) * 0.25)
		root.add_child(ring)


static func _add_mist_columns(root: Node3D, accent: Color) -> void:
	for index in range(4):
		var angle := TAU * float(index) / 4.0
		var column := MeshInstance3D.new()
		column.name = "MarshMistColumn_%d" % index
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.10
		mesh.bottom_radius = 0.38
		mesh.height = 1.45
		mesh.radial_segments = 8
		column.mesh = mesh
		column.position = Vector3(cos(angle) * 2.45, 0.72, sin(angle) * 2.45)
		column.material_override = _make_material(accent, 0.16, 1.8)
		root.add_child(column)


static func _add_bone_spikes(root: Node3D) -> void:
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var spike := MeshInstance3D.new()
		spike.name = "BoneArenaSpike_%d" % index
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.015
		mesh.bottom_radius = 0.20
		mesh.height = 1.25 + float(index % 2) * 0.32
		mesh.radial_segments = 5
		spike.mesh = mesh
		spike.position = Vector3(cos(angle) * 2.55, mesh.height * 0.5, sin(angle) * 2.55)
		spike.rotation.z = cos(angle) * -0.22
		spike.rotation.x = sin(angle) * 0.22
		spike.material_override = _make_material(Color("#c8c0aa"), 1.0, 0.2)
		root.add_child(spike)


static func _add_battle_flames(root: Node3D, accent: Color) -> void:
	for index in range(4):
		var angle := TAU * float(index) / 4.0 + PI * 0.25
		var flame := MeshInstance3D.new()
		flame.name = "BattlefieldWisp_%d" % index
		var mesh := SphereMesh.new()
		mesh.radius = 0.26
		mesh.height = 0.72
		mesh.radial_segments = 10
		mesh.rings = 6
		flame.mesh = mesh
		flame.position = Vector3(cos(angle) * 2.7, 0.48, sin(angle) * 2.7)
		flame.material_override = _make_material(Color("#df7654"), 0.88, 2.2)
		root.add_child(flame)


static func _make_material(color: Color, alpha: float, emission: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = emission
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.set_meta("base_emission", emission)
	return material

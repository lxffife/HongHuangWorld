extends Node3D
## Client-only presentation for the underworld soul form.
## Gameplay resources and combat remain authoritative on the WorldServer.

const ELEMENT_COLORS := {
	"metal": Color("#f0d27a"),
	"wood": Color("#65d68b"),
	"water": Color("#64c9ee"),
	"fire": Color("#f07862"),
	"earth": Color("#c9a36e")
}

var _humanoid: Node3D
var _original_overrides: Dictionary = {}
var _aura: MeshInstance3D
var _particles: GPUParticles3D
var _element_color := Color("#64c9ee")
var _ghost_ratio := 1.0
var _configured := false
var _humanoid_base_scale := Vector3.ONE
var _humanoid_base_y := -0.9
var _visual_opacity_factor := 1.0
var _was_depleted := false
var _state_tween: Tween
var _visual_time := 0.0
var _soul_wisps: Array[MeshInstance3D] = []
var _soul_ripple: MeshInstance3D
var _aura_scale_factor := 1.0
var _ripple_scale_factor := 1.0


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if not _configured:
		return
	_visual_time += delta
	if is_instance_valid(_aura):
		var pulse := 1.0 + sin(_visual_time * (1.45 if _was_depleted else 2.1)) * (0.018 if _was_depleted else 0.045)
		_aura.scale = Vector3.ONE * _aura_scale_factor * pulse
		_aura.rotation.y += delta * (0.16 if _was_depleted else 0.32)
	if is_instance_valid(_soul_ripple):
		_soul_ripple.rotation.y -= delta * 0.28
		var ripple_pulse := 1.0 + sin(_visual_time * 1.7) * 0.035
		_soul_ripple.scale = Vector3(ripple_pulse * _ripple_scale_factor, 1.0, ripple_pulse * _ripple_scale_factor)
	for index in range(_soul_wisps.size()):
		var wisp := _soul_wisps[index]
		if not is_instance_valid(wisp):
			continue
		var angle := _visual_time * (0.52 + float(index) * 0.09) + TAU * float(index) / 3.0
		var orbit_radius := 0.48 + sin(_visual_time * 1.3 + float(index)) * 0.045
		wisp.position = Vector3(cos(angle) * orbit_radius, 0.48 + sin(_visual_time * 1.8 + float(index) * 2.0) * 0.22, sin(angle) * orbit_radius)
		wisp.rotation.y += delta * 0.7


func configure(humanoid: Node3D, affinities: Dictionary = {}) -> void:
	_humanoid = humanoid
	if is_instance_valid(_humanoid):
		_humanoid_base_scale = _humanoid.scale
		_humanoid_base_y = _humanoid.position.y
	_element_color = _resolve_element_color(affinities)
	_capture_and_apply_humanoid_materials()
	_build_aura()
	_build_particles()
	_build_soul_accents()
	_configured = true
	set_ghost_qi(1, 1)


func restore_humanoid() -> void:
	if not is_instance_valid(_humanoid):
		return
	var stack: Array[Node] = [_humanoid]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			var instance_id := mesh_instance.get_instance_id()
			if _original_overrides.has(instance_id):
				mesh_instance.material_override = _original_overrides[instance_id]
		for child in node.get_children():
			stack.append(child)


func get_element_color() -> Color:
	return _element_color


func get_ghost_qi_ratio() -> float:
	return _ghost_ratio


func set_ghost_qi(current: int, maximum: int) -> void:
	var safe_max := maxi(1, maximum)
	_ghost_ratio = clampf(float(maxi(0, current)) / float(safe_max), 0.0, 1.0)
	if not _configured:
		return
	var depleted_now := _ghost_ratio <= 0.001
	if depleted_now != _was_depleted:
		_was_depleted = depleted_now
		_animate_depletion_state(depleted_now)
	_apply_humanoid_opacity()
	_apply_aura_strength()
	_apply_particle_strength()


func play_arrival_animation(arrival_type: String = "soul_pool") -> void:
	if not _configured or not is_instance_valid(_humanoid):
		return
	_kill_state_tween()
	var from_scale := 0.07 if arrival_type == "soul_pool" else 0.22
	var from_y := _humanoid_base_y - (0.42 if arrival_type == "soul_pool" else 0.78)
	var duration := 2.35 if arrival_type == "soul_pool" else 2.75
	_humanoid.scale = _humanoid_base_scale * from_scale
	_humanoid.position.y = from_y
	_visual_opacity_factor = 0.08
	_apply_humanoid_opacity()
	_aura_scale_factor = 0.22
	_ripple_scale_factor = 0.18
	if is_instance_valid(_aura):
		_aura.scale = Vector3.ONE * _aura_scale_factor
	if is_instance_valid(_soul_ripple):
		_soul_ripple.scale = Vector3(_ripple_scale_factor, 1.0, _ripple_scale_factor)
	if is_instance_valid(_particles):
		_particles.emitting = true
		_particles.amount_ratio = 0.18
	_state_tween = create_tween()
	_state_tween.set_parallel(true)
	_state_tween.tween_property(_humanoid, "scale", _humanoid_base_scale, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_state_tween.tween_property(_humanoid, "position:y", _humanoid_base_y, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_state_tween.tween_method(_set_visual_opacity_factor, 0.08, 1.0, duration * 0.82)
	_state_tween.tween_method(_set_aura_scale_factor, _aura_scale_factor, 1.0, duration)
	_state_tween.tween_method(_set_ripple_scale_factor, _ripple_scale_factor, 1.0, duration * 0.78).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_state_tween.chain().tween_callback(Callable(self, "_finish_arrival_animation"))


func _finish_arrival_animation() -> void:
	_visual_opacity_factor = 1.0
	if is_instance_valid(_humanoid):
		_humanoid.scale = _humanoid_base_scale
		_humanoid.position.y = _humanoid_base_y
	_apply_humanoid_opacity()
	_apply_aura_strength()
	_apply_particle_strength()


func _animate_depletion_state(depleted: bool) -> void:
	if not is_instance_valid(_humanoid):
		return
	_kill_state_tween()
	_state_tween = create_tween()
	_state_tween.set_parallel(true)
	var target_scale := _humanoid_base_scale * (0.72 if depleted else 1.0)
	_state_tween.tween_property(_humanoid, "scale", target_scale, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_state_tween.tween_method(_set_visual_opacity_factor, _visual_opacity_factor, 0.28 if depleted else 1.0, 0.42)
	_state_tween.tween_method(_set_aura_scale_factor, _aura_scale_factor, 0.48 if depleted else 1.0, 0.42)
	_state_tween.tween_method(_set_ripple_scale_factor, _ripple_scale_factor, 0.42 if depleted else 1.0, 0.42)
	if is_instance_valid(_particles):
		_particles.emitting = true
		_particles.amount_ratio = 0.08 if depleted else 1.0


func _set_aura_scale_factor(value: float) -> void:
	_aura_scale_factor = maxf(value, 0.01)


func _set_ripple_scale_factor(value: float) -> void:
	_ripple_scale_factor = maxf(value, 0.01)


func _set_visual_opacity_factor(value: float) -> void:
	_visual_opacity_factor = clampf(value, 0.0, 1.0)
	_apply_humanoid_opacity()


func _kill_state_tween() -> void:
	if is_instance_valid(_state_tween) and _state_tween.is_running():
		_state_tween.kill()
	_state_tween = null


func set_element_affinities(affinities: Dictionary) -> void:
	var next_color := _resolve_element_color(affinities)
	if _element_color.is_equal_approx(next_color):
		return
	_element_color = next_color
	if not _configured:
		return
	# Update the existing materials in place; remote snapshots can arrive
	# frequently, so do not allocate a new material for every network update.
	_apply_humanoid_opacity()
	_apply_aura_strength()
	_apply_particle_strength()


func _resolve_element_color(affinities: Dictionary) -> Color:
	var source: Dictionary = affinities.get("five_elements", affinities.get("element_counts", affinities))
	var best_key := "water"
	var best_value := 0
	for element_key in ELEMENT_COLORS.keys():
		var value := int(source.get(element_key, source.get(str(element_key) + "_affinity", 0)))
		if value > best_value:
			best_value = value
			best_key = str(element_key)
	return ELEMENT_COLORS.get(best_key, ELEMENT_COLORS["water"])


func _capture_and_apply_humanoid_materials() -> void:
	if not is_instance_valid(_humanoid):
		return
	var stack: Array[Node] = [_humanoid]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if not _original_overrides.has(mesh_instance.get_instance_id()):
				_original_overrides[mesh_instance.get_instance_id()] = mesh_instance.material_override
			var ghost_material := StandardMaterial3D.new()
			ghost_material.albedo_color = Color(0.82, 0.91, 1.0, 0.78)
			ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			ghost_material.roughness = 0.32
			ghost_material.metallic = 0.0
			ghost_material.emission_enabled = true
			ghost_material.emission = _element_color
			ghost_material.emission_energy_multiplier = 0.45
			mesh_instance.material_override = ghost_material
		for child in node.get_children():
			stack.append(child)
	_apply_humanoid_opacity()


func _apply_humanoid_opacity() -> void:
	if not is_instance_valid(_humanoid):
		return
	var alpha := lerpf(0.035, 0.86, _ghost_ratio) * _visual_opacity_factor
	var stack: Array[Node] = [_humanoid]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var material := (node as MeshInstance3D).material_override as StandardMaterial3D
			if material != null:
				material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, alpha)
				material.emission = _element_color
				material.emission_energy_multiplier = lerpf(0.12, 0.72, _ghost_ratio)
		for child in node.get_children():
			stack.append(child)


func _build_aura() -> void:
	if is_instance_valid(_aura):
		return
	_aura = MeshInstance3D.new()
	_aura.name = "SoulMistAura"
	var mesh := SphereMesh.new()
	mesh.radius = 0.68
	mesh.height = 1.92
	mesh.radial_segments = 24
	mesh.rings = 12
	_aura.mesh = mesh
	_aura.position.y = 0.92
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, 0.10)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = _element_color
	material.emission_energy_multiplier = 0.24
	_aura.material_override = material
	add_child(_aura)


func _build_soul_accents() -> void:
	if not is_instance_valid(_soul_ripple):
		_soul_ripple = MeshInstance3D.new()
		_soul_ripple.name = "SoulGroundRipple"
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.42
		ring_mesh.outer_radius = 0.47
		ring_mesh.rings = 32
		ring_mesh.ring_segments = 8
		_soul_ripple.mesh = ring_mesh
		_soul_ripple.position.y = 0.035
		var ring_material := StandardMaterial3D.new()
		ring_material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, 0.24)
		ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_material.emission_enabled = true
		ring_material.emission = _element_color
		ring_material.emission_energy_multiplier = 0.42
		_soul_ripple.material_override = ring_material
		add_child(_soul_ripple)
	if not _soul_wisps.is_empty():
		return
	for index in range(3):
		var wisp := MeshInstance3D.new()
		wisp.name = "SoulOrbitWisp_%d" % (index + 1)
		var wisp_mesh := SphereMesh.new()
		wisp_mesh.radius = 0.055
		wisp_mesh.height = 0.11
		wisp_mesh.radial_segments = 8
		wisp_mesh.rings = 4
		wisp.mesh = wisp_mesh
		var wisp_material := StandardMaterial3D.new()
		wisp_material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, 0.78)
		wisp_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wisp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wisp_material.emission_enabled = true
		wisp_material.emission = _element_color
		wisp_material.emission_energy_multiplier = 1.15
		wisp.material_override = wisp_material
		add_child(wisp)
		_soul_wisps.append(wisp)


func _build_particles() -> void:
	if is_instance_valid(_particles):
		return
	_particles = GPUParticles3D.new()
	_particles.name = "SoulBodyParticles"
	_particles.amount = 64
	_particles.lifetime = 1.7
	_particles.explosiveness = 0.0
	_particles.randomness = 0.72
	_particles.emitting = true
	_particles.position.y = 0.92
	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_material.emission_sphere_radius = 0.48
	process_material.direction = Vector3(0.0, 1.0, 0.0)
	process_material.spread = 165.0
	process_material.initial_velocity_min = 0.08
	process_material.initial_velocity_max = 0.62
	process_material.gravity = Vector3(0.0, 0.18, 0.0)
	process_material.scale_min = 0.025
	process_material.scale_max = 0.075
	process_material.color = Color(_element_color.r, _element_color.g, _element_color.b, 0.68)
	_particles.process_material = process_material
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.035
	particle_mesh.height = 0.07
	particle_mesh.radial_segments = 6
	particle_mesh.rings = 3
	var particle_material := StandardMaterial3D.new()
	particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, 0.78)
	particle_material.emission_enabled = true
	particle_material.emission = _element_color
	particle_material.emission_energy_multiplier = 1.4
	particle_mesh.material = particle_material
	_particles.draw_pass_1 = particle_mesh
	add_child(_particles)


func _apply_aura_strength() -> void:
	if not is_instance_valid(_aura):
		return
	var material := _aura.material_override as StandardMaterial3D
	if material != null:
		material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, lerpf(0.025, 0.13, _ghost_ratio))
		material.emission = _element_color
		material.emission_energy_multiplier = lerpf(0.04, 0.32, _ghost_ratio)
	var ripple_material: StandardMaterial3D = null
	if is_instance_valid(_soul_ripple):
		ripple_material = _soul_ripple.material_override as StandardMaterial3D
	if ripple_material != null:
		ripple_material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, lerpf(0.025, 0.24, _ghost_ratio))
		ripple_material.emission = _element_color
		ripple_material.emission_energy_multiplier = lerpf(0.04, 0.48, _ghost_ratio)
	for wisp in _soul_wisps:
		if not is_instance_valid(wisp):
			continue
		var wisp_material := wisp.material_override as StandardMaterial3D
		if wisp_material != null:
			wisp_material.albedo_color = Color(_element_color.r, _element_color.g, _element_color.b, lerpf(0.04, 0.78, _ghost_ratio))
			wisp_material.emission = _element_color
			wisp_material.emission_energy_multiplier = lerpf(0.04, 1.15, _ghost_ratio)


func _apply_particle_strength() -> void:
	if not is_instance_valid(_particles):
		return
	_particles.amount_ratio = lerpf(0.06, 1.0, _ghost_ratio)
	var process_material := _particles.process_material as ParticleProcessMaterial
	if process_material != null:
		process_material.color = Color(_element_color.r, _element_color.g, _element_color.b, lerpf(0.12, 0.72, _ghost_ratio))
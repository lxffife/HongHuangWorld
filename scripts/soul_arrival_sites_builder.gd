extends RefCounted
## Small procedural landmarks for the two distinct underworld arrival flows.
## These are visual-only; authoritative spawn coordinates are assigned by the backend.

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "SoulArrivalSites"
	root.add_child(_build_soul_pool())
	root.add_child(_build_return_altar())
	return root


static func _build_soul_pool() -> Node3D:
	var root := Node3D.new()
	root.name = "NetherSoulPool"
	root.position = Vector3(48.0, 0.0, 68.0)
	_add_cylinder(root, "PoolFoundation", 7.2, 0.42, 0.20, Color("#34313f"))
	_add_cylinder(root, "SoulWater", 5.65, 0.07, 0.46, Color(0.20, 0.62, 0.78, 0.76), true)
	_add_soul_mist_particles(root, "SoulPoolGatheringMist", Color("#78d9ee"), 72, 4.8, 0.10, 0.42, 3.2)
	_add_torus(root, "PoolOuterRune", 6.0, 6.16, 0.50, Color("#74c9e6"), 1.2)
	_add_torus(root, "PoolInnerRune", 4.8, 4.91, 0.52, Color("#8cdded"), 0.9)
	for index in range(8):
		var angle := TAU * float(index) / 8.0
		var pillar := MeshInstance3D.new()
		pillar.name = "SoulPillar_%02d" % (index + 1)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.22
		mesh.bottom_radius = 0.38
		mesh.height = 2.8
		pillar.mesh = mesh
		pillar.position = Vector3(cos(angle) * 7.0, 1.4, sin(angle) * 7.0)
		pillar.material_override = _stone_material(Color("#494455"))
		root.add_child(pillar)
		var flame := MeshInstance3D.new()
		flame.name = "SoulPillarLight_%02d" % (index + 1)
		var flame_mesh := SphereMesh.new()
		flame_mesh.radius = 0.18
		flame_mesh.height = 0.42
		flame.mesh = flame_mesh
		flame.position = pillar.position + Vector3(0.0, 1.55, 0.0)
		flame.material_override = _glow_material(Color("#75d8ed"), 1.5)
		root.add_child(flame)
	_add_label(root, "SoulPoolTitle", "幽冥魂池", Vector3(0.0, 4.5, -8.2), Color("#a9e4f0"))
	return root


static func _build_return_altar() -> Node3D:
	var root := Node3D.new()
	root.name = "SoulReturnAltar"
	root.position = Vector3(-44.0, 0.0, -55.0)
	_add_cylinder(root, "AltarFoundation", 5.2, 0.55, 0.24, Color("#403a48"))
	_add_cylinder(root, "AltarUpperStep", 3.8, 0.28, 0.62, Color("#62566b"))
	_add_torus(root, "ReturnSoulSeal", 3.1, 3.24, 0.80, Color("#b89bd8"), 1.35)
	_add_torus(root, "ReturnOuterSeal", 4.35, 4.46, 0.38, Color("#82729b"), 0.72)
	var core := MeshInstance3D.new()
	core.name = "ReturnSoulBeacon"
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.42
	core_mesh.height = 0.84
	core.mesh = core_mesh
	core.position.y = 1.55
	core.material_override = _glow_material(Color("#b69be7"), 1.8)
	root.add_child(core)
	_add_soul_mist_particles(root, "ReturnAltarRisingSouls", Color("#c4a4f0"), 48, 2.25, 0.22, 0.82, 2.6)
	_add_label(root, "ReturnAltarTitle", "归魂台", Vector3(0.0, 4.1, -5.8), Color("#d6c4ed"))
	return root


static func _add_cylinder(root: Node3D, node_name: String, radius: float, height: float, y: float, color: Color, transparent: bool = false) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 48
	instance.mesh = mesh
	instance.position.y = y
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.24 if transparent else 0.88
	material.metallic = 0.12
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.emission_enabled = true
		material.emission = Color(color.r, color.g, color.b)
		material.emission_energy_multiplier = 0.35
	instance.material_override = material
	root.add_child(instance)


static func _add_torus(root: Node3D, node_name: String, inner_radius: float, outer_radius: float, y: float, color: Color, glow: float) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 48
	mesh.ring_segments = 8
	instance.mesh = mesh
	instance.position.y = y
	instance.material_override = _glow_material(color, glow)
	root.add_child(instance)


static func _add_label(root: Node3D, node_name: String, text: String, position: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = position
	label.font_size = 56
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 10
	label.outline_modulate = Color("#17131f")
	root.add_child(label)


static func _add_soul_mist_particles(root: Node3D, node_name: String, color: Color, amount: int, radius: float, min_speed: float, max_speed: float, lifetime: float) -> void:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.explosiveness = 0.0
	particles.randomness = 0.88
	particles.position.y = 0.38
	particles.emitting = true
	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_material.emission_sphere_radius = radius
	process_material.direction = Vector3(0.0, 1.0, 0.0)
	process_material.spread = 34.0
	process_material.initial_velocity_min = min_speed
	process_material.initial_velocity_max = max_speed
	process_material.gravity = Vector3(0.0, 0.16, 0.0)
	process_material.damping_min = 0.08
	process_material.damping_max = 0.22
	process_material.scale_min = 0.035
	process_material.scale_max = 0.105
	process_material.color = Color(color.r, color.g, color.b, 0.62)
	particles.process_material = process_material
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.045
	particle_mesh.height = 0.09
	particle_mesh.radial_segments = 6
	particle_mesh.rings = 3
	var particle_material := StandardMaterial3D.new()
	particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particle_material.albedo_color = Color(color.r, color.g, color.b, 0.72)
	particle_material.emission_enabled = true
	particle_material.emission = color
	particle_material.emission_energy_multiplier = 1.35
	particle_mesh.material = particle_material
	particles.draw_pass_1 = particle_mesh
	root.add_child(particles)


static func _stone_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.94
	return material


static func _glow_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
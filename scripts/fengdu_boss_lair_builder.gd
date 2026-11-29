extends RefCounted
## Client-only visual landmarks for future elite/boss encounters.
## This builder never spawns entities, collision, damage volumes or gameplay triggers.

const SITES := [
	{
		"id": "southern_marsh_boss_lair",
		"name": "沉魂泽主巢",
		"region_id": "southern_wraith_marsh",
		"position": Vector3(34.0, 0.0, 88.0),
		"color": Color("#75a9d5"),
		"subtitle": "沉魂泽主 · 首领建议 Lv.11–12",
		"boss_name": "沉魂泽主", "level_min": 11, "level_max": 12, "encounter_radius": 8.0
	},
	{
		"id": "western_bone_boss_lair",
		"name": "白骨将军冢",
		"region_id": "western_bone_waste",
		"position": Vector3(-68.0, 0.0, -88.0),
		"color": Color("#c5b99e"),
		"subtitle": "白骨将军 · 首领建议 Lv.22–24",
		"boss_name": "白骨将军", "level_min": 22, "level_max": 24, "encounter_radius": 8.0
	},
	{
		"id": "eastern_ferry_boss_lair",
		"name": "忘川水府祭坛",
		"region_id": "eastern_forgotten_bank",
		"position": Vector3(88.0, 0.0, -88.0),
		"color": Color("#6bbdc2"),
		"subtitle": "忘川水府妖帅 · 首领建议 Lv.30–32",
		"boss_name": "忘川水府妖帅", "level_min": 30, "level_max": 32, "encounter_radius": 8.0
	},
	{
		"id": "battlefield_boss_lair",
		"name": "古战魂将台",
		"region_id": "ancient_battlefield",
		"position": Vector3(-43.0, 0.0, 38.0),
		"color": Color("#bd7774"),
		"subtitle": "古战魂将军 · 首领建议 Lv.37–40",
		"boss_name": "古战魂将军", "level_min": 37, "level_max": 40, "encounter_radius": 8.0
	}
]


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "FengduBossLairLandmarks"
	for site_variant in SITES:
		var site: Dictionary = site_variant
		root.add_child(_build_site(site))
	return root


static func get_sites() -> Array:
	return SITES.duplicate(true)


static func _build_site(site: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "BossLair_" + str(site["id"])
	root.position = site["position"]
	root.set_meta("region_id", str(site["region_id"]))
	root.set_meta("boss_lair_id", str(site["id"]))
	root.set_meta("suggested_boss_name", str(site["boss_name"]))
	root.set_meta("suggested_level_min", int(site["level_min"]))
	root.set_meta("suggested_level_max", int(site["level_max"]))
	root.set_meta("encounter_radius_m", float(site["encounter_radius"]))
	root.set_meta("visual_only", true)
	var accent: Color = site["color"]
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#39343b")
	stone.roughness = 0.94
	var accent_material := StandardMaterial3D.new()
	accent_material.albedo_color = accent
	accent_material.emission_enabled = true
	accent_material.emission = accent
	accent_material.emission_energy_multiplier = 1.15
	accent_material.roughness = 0.38

	var dais := MeshInstance3D.new()
	dais.name = "BossDais"
	var dais_mesh := CylinderMesh.new()
	dais_mesh.top_radius = 4.6
	dais_mesh.bottom_radius = 5.2
	dais_mesh.height = 0.48
	dais.mesh = dais_mesh
	dais.position.y = 0.24
	dais.material_override = stone
	root.add_child(dais)

	var seal := MeshInstance3D.new()
	seal.name = "BossSealRing"
	var seal_mesh := TorusMesh.new()
	seal_mesh.inner_radius = 3.5
	seal_mesh.outer_radius = 3.78
	seal.mesh = seal_mesh
	seal.position.y = 0.56
	seal.material_override = accent_material
	root.add_child(seal)

	for index in range(4):
		var angle := TAU * float(index) / 4.0 + PI * 0.25
		var pillar := MeshInstance3D.new()
		pillar.name = "LairPillar_%d" % index
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(0.62, 2.8, 0.62)
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(cos(angle) * 5.8, 1.4, sin(angle) * 5.8)
		pillar.material_override = stone
		root.add_child(pillar)

		var crystal := MeshInstance3D.new()
		crystal.name = "LairCrystal_%d" % index
		var crystal_mesh := SphereMesh.new()
		crystal_mesh.radius = 0.38
		crystal_mesh.height = 0.82
		crystal.mesh = crystal_mesh
		crystal.position = pillar.position + Vector3(0.0, 1.75, 0.0)
		crystal.material_override = accent_material
		root.add_child(crystal)

	_add_site_atmosphere(root, str(site["id"]), accent)

	var title := Label3D.new()
	title.name = "BossLairTitle"
	title.text = str(site["name"])
	title.position.y = 5.0
	title.font_size = 34
	title.outline_size = 7
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.modulate = accent
	root.add_child(title)

	var subtitle := Label3D.new()
	subtitle.name = "BossLairSubtitle"
	subtitle.text = str(site["subtitle"])
	subtitle.position.y = 4.2
	subtitle.font_size = 19
	subtitle.outline_size = 5
	subtitle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	subtitle.modulate = Color("#e6dfe8")
	root.add_child(subtitle)
	return root



## Add lightweight, non-animated environment dressing. All pieces are visual meshes.
static func _add_site_atmosphere(root: Node3D, site_id: String, accent: Color) -> void:
	match site_id:
		"southern_marsh_boss_lair":
			_add_marsh_wisps(root, accent)
		"western_bone_boss_lair":
			_add_bone_spires(root, accent)
		"eastern_ferry_boss_lair":
			_add_ferry_mist(root, accent)
		"battlefield_boss_lair":
			_add_battlefield_will_o_wisps(root, accent)


static func _add_marsh_wisps(root: Node3D, accent: Color) -> void:
	for index in range(5):
		var angle := TAU * float(index) / 5.0
		var mist := CylinderMesh.new()
		mist.top_radius = 0.22
		mist.bottom_radius = 0.72
		mist.height = 2.8 + float(index % 2) * 0.8
		mist.radial_segments = 8
		var position := Vector3(cos(angle) * 4.2, 1.35, sin(angle) * 4.2)
		_add_atmosphere_mesh(root, "LairAtmosphere_MarshMist_%d" % index, mist, position, accent, 0.20, 0.18)


static func _add_bone_spires(root: Node3D, accent: Color) -> void:
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var spike := CylinderMesh.new()
		spike.top_radius = 0.025
		spike.bottom_radius = 0.24
		spike.height = 1.8 + float(index % 3) * 0.42
		spike.radial_segments = 5
		var position := Vector3(cos(angle) * 4.45, spike.height * 0.5, sin(angle) * 4.45)
		_add_atmosphere_mesh(root, "LairAtmosphere_BoneSpire_%d" % index, spike, position, Color("#c7bda8"), 1.0, 0.0)


static func _add_ferry_mist(root: Node3D, accent: Color) -> void:
	for index in range(3):
		var mist := TorusMesh.new()
		mist.inner_radius = 2.6 + float(index) * 0.42
		mist.outer_radius = mist.inner_radius + 0.16
		mist.rings = 24
		mist.ring_segments = 6
		var position := Vector3(0.0, 0.72 + float(index) * 0.42, 0.0)
		_add_atmosphere_mesh(root, "LairAtmosphere_FerryCurrent_%d" % index, mist, position, accent, 0.32, 0.0)


static func _add_battlefield_will_o_wisps(root: Node3D, accent: Color) -> void:
	for index in range(4):
		var angle := TAU * float(index) / 4.0 + PI * 0.25
		var flame := SphereMesh.new()
		flame.radius = 0.42
		flame.height = 1.05
		flame.radial_segments = 10
		flame.rings = 6
		var position := Vector3(cos(angle) * 4.25, 0.78, sin(angle) * 4.25)
		_add_atmosphere_mesh(root, "LairAtmosphere_BattleWisp_%d" % index, flame, position, Color("#df7654"), 1.9, 0.0)
		var ember := SphereMesh.new()
		ember.radius = 0.12
		ember.height = 0.24
		_add_atmosphere_mesh(root, "LairAtmosphere_BattleEmber_%d" % index, ember, position + Vector3(0.0, 0.62, 0.0), accent, 1.4, 0.0)


static func _add_atmosphere_mesh(root: Node3D, node_name: String, mesh: Mesh, position: Vector3, color: Color, emission: float, alpha: float) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha if alpha > 0.0 else 1.0)
	material.roughness = 0.82
	if alpha > 0.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	instance.material_override = material
	root.add_child(instance)

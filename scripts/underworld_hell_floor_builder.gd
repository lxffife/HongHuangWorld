extends RefCounted
## Procedural blockout for an individual underworld hell instance.
## Visual hazards are placeholders only; damage, objectives and guardian AI remain server-owned.

const WorldMapCatalog = preload("res://scripts/world_map_catalog.gd")

static func build(floor_number: int) -> Node3D:
	var data := WorldMapCatalog.get_hell_floor_data(floor_number)
	if data.is_empty():
		return Node3D.new()
	var root := Node3D.new()
	root.name = "HellFloor_%02d" % floor_number
	var palette := _palette(floor_number)
	_add_floor_atmosphere(root, palette, floor_number)
	_add_arena_floor(root, palette["floor"])
	_add_arena_walls(root, palette["wall"])
	_add_pillars(root, palette["pillar"])
	_add_hazard_blockout(root, floor_number, palette["hazard"])
	_add_hazard_zone_footprints(root, floor_number, palette)
	_add_floor_signature_setpiece(root, floor_number, palette)
	_add_guardian_platform(root, str(data.get("guardian", "守狱者")), palette["accent"])
	_add_portal(root, "EntrancePortal", "来路 · 返回阴司", Vector3(0.0, 0.0, 27.0), palette["accent"])
	_add_portal(root, "TrialExitPortal", "下一层入口 · 请通过试炼名册进入", Vector3(0.0, 0.0, -27.0), palette["accent"])
	_add_label(root, "FloorTitle", "第 %02d 层 · %s" % [floor_number, str(data.get("name", "地狱"))], Vector3(0.0, 15.0, 0.0), palette["accent"], 42)
	_add_label(root, "FloorObjective", "试炼目标：" + str(data.get("objective", "")), Vector3(0.0, 12.0, 0.0), Color("#d7d0c6"), 22)
	_add_label(root, "GuardianName", "守狱者：" + str(data.get("guardian", "")), Vector3(0.0, 5.0, -9.0), palette["accent"], 24)
	root.set_meta("hell_floor_number", floor_number)
	root.set_meta("hell_floor_id", str(data.get("id", "")))
	root.set_meta("trial_objective", str(data.get("objective", "")))
	root.set_meta("environment_id", str(data.get("environment", "")))
	root.set_meta("hazard_id", str(data.get("hazard", "")))
	root.set_meta("guardian_name", str(data.get("guardian", "")))
	root.set_meta("hazard_visual_only", true)
	return root


static func _palette(floor_number: int) -> Dictionary:
	var palettes := [
		{"floor": "#34313b", "wall": "#51434b", "pillar": "#78616c", "hazard": "#b67d91", "accent": "#e2b7c7"},
		{"floor": "#34303a", "wall": "#4e4358", "pillar": "#77657f", "hazard": "#bd9bd1", "accent": "#ddc3eb"},
		{"floor": "#343238", "wall": "#4a4547", "pillar": "#75645a", "hazard": "#a98c76", "accent": "#e0c6a2"},
		{"floor": "#292d3a", "wall": "#41485c", "pillar": "#66728e", "hazard": "#8ba8d6", "accent": "#c9d8f2"},
		{"floor": "#3a2d2b", "wall": "#5c4039", "pillar": "#8a5c4c", "hazard": "#d88b59", "accent": "#f0bd83"},
		{"floor": "#3b2c29", "wall": "#5d3d34", "pillar": "#8b5a44", "hazard": "#e17a4d", "accent": "#f3bd82"},
		{"floor": "#33313b", "wall": "#51495c", "pillar": "#796d8d", "hazard": "#b9a3d9", "accent": "#e0d2f5"},
		{"floor": "#283342", "wall": "#3c5269", "pillar": "#67839d", "hazard": "#81c4e6", "accent": "#d0efff"},
		{"floor": "#392b2b", "wall": "#5b3b35", "pillar": "#86584b", "hazard": "#e18c55", "accent": "#f1c18d"},
		{"floor": "#34302b", "wall": "#514b3d", "pillar": "#7c725b", "hazard": "#c4a46d", "accent": "#e6d1a3"},
		{"floor": "#343238", "wall": "#514b50", "pillar": "#766a70", "hazard": "#b7a7a0", "accent": "#e2d3c9"},
		{"floor": "#33302d", "wall": "#51483d", "pillar": "#786b56", "hazard": "#c4a46d", "accent": "#e7d4a7"},
		{"floor": "#39272f", "wall": "#5b3446", "pillar": "#865067", "hazard": "#d85b83", "accent": "#f3a9c1"},
		{"floor": "#34303a", "wall": "#51475c", "pillar": "#786d8a", "hazard": "#a98fd2", "accent": "#ded0f5"},
		{"floor": "#353036", "wall": "#59424d", "pillar": "#815d69", "hazard": "#c47a8e", "accent": "#e9b4c2"},
		{"floor": "#3a2926", "wall": "#5d3c32", "pillar": "#8a5544", "hazard": "#e87545", "accent": "#f6b17b"},
		{"floor": "#302c31", "wall": "#50474c", "pillar": "#75666c", "hazard": "#aa8d9a", "accent": "#ddc2ce"},
		{"floor": "#211d2c", "wall": "#3a2b48", "pillar": "#665078", "hazard": "#9c65d0", "accent": "#e0b8ff"}
	]
	var selected: Dictionary = palettes[clampi(floor_number - 1, 0, 17)]
	var result: Dictionary = {}
	for key in selected.keys():
		result[key] = Color(str(selected[key]))
	result["fog"] = result["wall"].darkened(0.32)
	result["ambient"] = result["floor"].lightened(0.24)
	return result


static func _add_arena_floor(root: Node3D, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "TrialArenaFloor"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(58.0, 58.0)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(58.0, 0.2, 58.0)
	collision.shape = shape
	collision.position.y = -0.1
	body.add_child(collision)
	root.add_child(body)


static func _add_arena_walls(root: Node3D, color: Color) -> void:
	for side in [-1.0, 1.0]:
		_add_wall(root, "ArenaWallX_" + str(side), Vector3(1.8, 8.0, 58.0), Vector3(side * 29.0, 4.0, 0.0), color)
		_add_wall(root, "ArenaWallZ_" + str(side), Vector3(58.0, 8.0, 1.8), Vector3(0.0, 4.0, side * 29.0), color)


static func _add_pillars(root: Node3D, color: Color) -> void:
	for x_side in [-1.0, 1.0]:
		for z_side in [-1.0, 1.0]:
			var pillar := CylinderMesh.new()
			pillar.top_radius = 0.75
			pillar.bottom_radius = 1.0
			pillar.height = 9.0
			pillar.radial_segments = 12
			var instance := MeshInstance3D.new()
			instance.name = "TrialPillar"
			instance.mesh = pillar
			instance.position = Vector3(x_side * 23.0, 4.5, z_side * 23.0)
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.86
			instance.material_override = material
			root.add_child(instance)


static func _add_hazard_blockout(root: Node3D, floor_number: int, color: Color) -> void:
	for index in range(8):
		var angle := TAU * float(index) / 8.0
		var position := Vector3(cos(angle) * 15.0, 0.8, sin(angle) * 15.0)
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "HazardMarker_%02d" % index
		if floor_number == 8:
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.75
			spike.height = 2.8
			mesh_instance.mesh = spike
		elif floor_number in [6, 9, 16, 18]:
			var flame := SphereMesh.new()
			flame.radius = 0.9
			flame.height = 1.8
			mesh_instance.mesh = flame
		else:
			var marker := BoxMesh.new()
			marker.size = Vector3(1.8, 1.2, 1.8)
			mesh_instance.mesh = marker
		mesh_instance.position = position
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.5
		mesh_instance.material_override = material
		root.add_child(mesh_instance)


## Readable danger footprints only. These meshes have no collision and never apply damage;
## the WorldServer must publish the authoritative warning/active phase before gameplay use.
static func get_hazard_zone_specs(floor_number: int) -> Array:
	match floor_number:
		1:
			return [
				{"shape": "circle", "position": Vector3(-10.0, 0.0, -3.0), "size": Vector2(5.0, 5.0), "label": "回声判词"},
				{"shape": "circle", "position": Vector3(0.0, 0.0, -10.0), "size": Vector2(5.0, 5.0), "label": "证词反噬"},
				{"shape": "circle", "position": Vector3(10.0, 0.0, -3.0), "size": Vector2(5.0, 5.0), "label": "魂灯余烬"}
			]
		2:
			return [
				{"shape": "rect", "position": Vector3(0.0, 0.0, -2.0), "size": Vector2(3.0, 26.0), "label": "断缘剪影"},
				{"shape": "rect", "position": Vector3(-7.0, 0.0, -2.0), "size": Vector2(2.0, 26.0), "label": "剪刃轨迹"},
				{"shape": "rect", "position": Vector3(7.0, 0.0, -2.0), "size": Vector2(2.0, 26.0), "label": "剪刃轨迹"}
			]
		3:
			return [{"shape": "circle", "position": Vector3(0.0, 0.0, -8.0), "size": Vector2(16.0, 16.0), "label": "铁枝倒刺"}]
		4:
			return [{"shape": "rect", "position": Vector3(0.0, 0.0, -5.0), "size": Vector2(44.0, 3.0), "label": "镜像幻象"}]
		5:
			return [
				{"shape": "circle", "position": Vector3(-12.0, 0.0, 8.0), "size": Vector2(5.0, 5.0), "label": "蒸汽喷口"},
				{"shape": "circle", "position": Vector3(0.0, 0.0, 8.0), "size": Vector2(5.0, 5.0), "label": "蒸汽喷口"},
				{"shape": "circle", "position": Vector3(12.0, 0.0, 8.0), "size": Vector2(5.0, 5.0), "label": "蒸汽喷口"}
			]
		6:
			return [{"shape": "circle", "position": Vector3(0.0, 0.0, -4.0), "size": Vector2(28.0, 28.0), "label": "铜柱灼烧区"}]
		7:
			return [
				{"shape": "rect", "position": Vector3(-9.0, 0.0, 0.0), "size": Vector2(3.5, 38.0), "label": "刀刃巡回线"},
				{"shape": "rect", "position": Vector3(0.0, 0.0, 0.0), "size": Vector2(3.5, 38.0), "label": "刀刃巡回线"},
				{"shape": "rect", "position": Vector3(9.0, 0.0, 0.0), "size": Vector2(3.5, 38.0), "label": "刀刃巡回线"}
			]
		8:
			return [{"shape": "circle", "position": Vector3(0.0, 0.0, -8.0), "size": Vector2(34.0, 34.0), "label": "寒霜风暴"}]
		9:
			return [
				{"shape": "circle", "position": Vector3(-15.0, 0.0, 0.0), "size": Vector2(6.0, 6.0), "label": "沸油喷涌"},
				{"shape": "circle", "position": Vector3(0.0, 0.0, -15.0), "size": Vector2(6.0, 6.0), "label": "沸油喷涌"},
				{"shape": "circle", "position": Vector3(15.0, 0.0, 0.0), "size": Vector2(6.0, 6.0), "label": "沸油喷涌"}
			]
		10:
			return [{"shape": "circle", "position": Vector3(0.0, 0.0, -5.0), "size": Vector2(22.0, 22.0), "label": "兽魂冲撞区"}]
		11:
			return [
				{"shape": "rect", "position": Vector3(-10.0, 0.0, -6.0), "size": Vector2(8.0, 8.0), "label": "巨石落点"},
				{"shape": "rect", "position": Vector3(0.0, 0.0, -6.0), "size": Vector2(8.0, 8.0), "label": "巨石落点"},
				{"shape": "rect", "position": Vector3(10.0, 0.0, -6.0), "size": Vector2(8.0, 8.0), "label": "巨石落点"}
			]
		12:
			return [
				{"shape": "circle", "position": Vector3(-15.0, 0.0, -5.0), "size": Vector2(10.0, 10.0), "label": "落臼范围"},
				{"shape": "circle", "position": Vector3(0.0, 0.0, -5.0), "size": Vector2(10.0, 10.0), "label": "落臼范围"},
				{"shape": "circle", "position": Vector3(15.0, 0.0, -5.0), "size": Vector2(10.0, 10.0), "label": "落臼范围"}
			]
		13:
			return [
				{"shape": "circle", "position": Vector3(-13.0, 0.0, 0.0), "size": Vector2(10.0, 10.0), "label": "血潮范围"},
				{"shape": "circle", "position": Vector3(13.0, 0.0, 0.0), "size": Vector2(10.0, 10.0), "label": "血潮范围"}
			]
		14:
			return [
				{"shape": "rect", "position": Vector3(-8.0, 0.0, 0.0), "size": Vector2(5.0, 34.0), "label": "怨念迷雾"},
				{"shape": "rect", "position": Vector3(8.0, 0.0, 0.0), "size": Vector2(5.0, 34.0), "label": "怨念迷雾"}
			]
		15:
			return [
				{"shape": "rect", "position": Vector3(-9.0, 0.0, -7.0), "size": Vector2(6.0, 8.0), "label": "锁链裂解区"},
				{"shape": "rect", "position": Vector3(0.0, 0.0, -7.0), "size": Vector2(6.0, 8.0), "label": "锁链裂解区"},
				{"shape": "rect", "position": Vector3(9.0, 0.0, -7.0), "size": Vector2(6.0, 8.0), "label": "锁链裂解区"}
			]
		16:
			return [{"shape": "rect", "position": Vector3(0.0, 0.0, 11.0), "size": Vector2(48.0, 4.0), "label": "熔岩裂隙"}]
		17:
			return [
				{"shape": "circle", "position": Vector3(-9.0, 0.0, -6.0), "size": Vector2(18.0, 18.0), "label": "西侧巨磨"},
				{"shape": "circle", "position": Vector3(9.0, 0.0, -6.0), "size": Vector2(18.0, 18.0), "label": "东侧巨磨"}
			]
		18:
			return [
				{"shape": "circle", "position": Vector3(0.0, 0.0, -7.0), "size": Vector2(20.0, 20.0), "label": "无间业火"},
				{"shape": "circle", "position": Vector3(0.0, 0.0, -7.0), "size": Vector2(34.0, 34.0), "label": "深渊封镇"}
			]
	return []


static func _add_hazard_zone_footprints(root: Node3D, floor_number: int, palette: Dictionary) -> void:
	var container := Node3D.new()
	container.name = "HellHazardZoneFootprints"
	container.set_meta("visual_only", true)
	container.set_meta("server_authority_required", true)
	container.set_meta("floor_number", floor_number)
	var specs := get_hazard_zone_specs(floor_number)
	for index in range(specs.size()):
		var spec: Dictionary = specs[index]
		var marker := MeshInstance3D.new()
		marker.name = "HazardTelegraph_%02d" % (index + 1)
		var dimensions: Vector2 = spec.get("size", Vector2(4.0, 4.0))
		if str(spec.get("shape", "circle")) == "rect":
			var box := BoxMesh.new()
			box.size = Vector3(dimensions.x, 0.055, dimensions.y)
			marker.mesh = box
		else:
			var disc := CylinderMesh.new()
			disc.top_radius = dimensions.x * 0.5
			disc.bottom_radius = dimensions.x * 0.5
			disc.height = 0.055
			disc.radial_segments = 32
			marker.mesh = disc
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(palette["hazard"].r, palette["hazard"].g, palette["hazard"].b, 0.24)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = palette["hazard"]
		material.emission_energy_multiplier = 0.35
		marker.material_override = material
		var zone_position: Vector3 = spec.get("position", Vector3.ZERO)
		marker.position = zone_position + Vector3(0.0, 0.12, 0.0)
		marker.set_meta("hazard_visual_only", true)
		marker.set_meta("hazard_label", str(spec.get("label", "危险区域")))
		container.add_child(marker)
	if floor_number == 5:
		for vent_index in range(3):
			var plume := MeshInstance3D.new()
			plume.name = "SteamVentVisual_%02d" % (vent_index + 1)
			var plume_mesh := CylinderMesh.new()
			plume_mesh.top_radius = 1.1
			plume_mesh.bottom_radius = 1.8
			plume_mesh.height = 5.0
			plume.mesh = plume_mesh
			var plume_material := StandardMaterial3D.new()
			plume_material.albedo_color = Color("#b8d7df", 0.3)
			plume_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			plume_material.emission_enabled = true
			plume_material.emission = Color("#79d9ef")
			plume_material.emission_energy_multiplier = 0.25
			plume_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			plume.material_override = plume_material
			plume.position = Vector3(-12.0 + float(vent_index) * 12.0, 2.5, 8.0)
			plume.visible = false
			plume.set_meta("visual_only", true)
			container.add_child(plume)
	if floor_number == 7:
		var sweep := MeshInstance3D.new()
		sweep.name = "BladeSweepVisual"
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(4.6, 0.32, 1.15)
		sweep.mesh = blade_mesh
		var blade_material := StandardMaterial3D.new()
		blade_material.albedo_color = Color("#c7d5df")
		blade_material.metallic = 0.82
		blade_material.roughness = 0.2
		blade_material.emission_enabled = true
		blade_material.emission = Color("#ff5c45")
		blade_material.emission_energy_multiplier = 0.8
		sweep.material_override = blade_material
		sweep.position = Vector3(-9.0, 2.2, -20.0)
		sweep.visible = false
		sweep.set_meta("visual_only", true)
		container.add_child(sweep)
	root.add_child(container)



static func _add_floor_signature_setpiece(root: Node3D, floor_number: int, palette: Dictionary) -> void:
	match floor_number:
		1:
			_build_tongue_echo_setpiece(root, palette)
		2:
			_build_severed_fate_setpiece(root, palette)
		3:
			_build_iron_tree_setpiece(root, palette)
		_:
			_build_unique_floor_landmark(root, floor_number, palette)


## Floor 1: a low-voice evidence corridor. The three tablets are visual landmarks;
## objective completion remains driven by the server trial encounter.
static func _build_tongue_echo_setpiece(root: Node3D, palette: Dictionary) -> void:
	var accent: Color = palette["accent"]
	var stone: Color = palette["pillar"]
	var evidence_names := ["罪簿封蜡", "回声石", "魂灯残灰"]
	var evidence_locations := ["西侧卷宗案台", "北侧回声石柱", "东侧魂灯台"]
	for index in range(3):
		var x := float(index - 1) * 10.0
		var z := -3.0 - float(index % 2) * 7.0
		_add_box_prop(root, "ContradictoryEvidenceStand_%02d" % (index + 1), Vector3(4.2, 1.0, 3.2), Vector3(x, 0.55, z), stone)
		_add_box_prop(root, "EvidenceTablet_%02d" % (index + 1), Vector3(2.2, 4.8, 0.65), Vector3(x, 3.4, z), accent.darkened(0.28))
		_add_box_prop(root, "EvidenceGlyph_%02d" % (index + 1), Vector3(1.1, 0.16, 0.12), Vector3(x, 4.0, z - 0.36), accent)
		_add_label(root, "EvidenceName_%02d" % (index + 1), evidence_names[index] + " · " + evidence_locations[index], Vector3(x, 6.2, z), accent, 16)
		if index == 0:
			var seal := BoxMesh.new()
			seal.size = Vector3(1.3, 0.18, 0.9)
			_add_mesh_prop(root, "EvidenceRelic_RegistrySeal", seal, Vector3(x, 1.18, z), Vector3.ZERO, accent, 0.18)
		elif index == 1:
			var echo := SphereMesh.new()
			echo.radius = 0.72
			echo.height = 1.44
			_add_mesh_prop(root, "EvidenceRelic_EchoStone", echo, Vector3(x, 1.8, z), Vector3.ZERO, accent, 0.42)
		else:
			var lantern := CylinderMesh.new()
			lantern.top_radius = 0.48
			lantern.bottom_radius = 0.62
			lantern.height = 1.3
			_add_mesh_prop(root, "EvidenceRelic_SoulLantern", lantern, Vector3(x, 1.75, z), Vector3.ZERO, accent, 0.65)
	for index in range(4):
		var z := 16.0 - float(index) * 10.0
		var arch := TorusMesh.new()
		arch.inner_radius = 3.1
		arch.outer_radius = 3.45
		arch.rings = 28
		arch.ring_segments = 8
		_add_mesh_prop(root, "EchoResonanceArch_%02d" % index, arch, Vector3(0.0, 4.0, z), Vector3(deg_to_rad(90.0), 0.0, 0.0), accent, 0.28)


## Floor 2: severed oath chains and crossed shears communicate the timing hazard.
## They are static set dressing, not a client-side damage or collision authority.
static func _build_severed_fate_setpiece(root: Node3D, palette: Dictionary) -> void:
	var metal: Color = palette["pillar"]
	var edge: Color = palette["accent"]
	_add_box_prop(root, "FateShearBlade_A", Vector3(1.2, 0.55, 25.0), Vector3(-1.0, 2.2, -2.0), edge, Vector3(0.0, deg_to_rad(-31.0), deg_to_rad(-5.0)))
	_add_box_prop(root, "FateShearBlade_B", Vector3(1.2, 0.55, 25.0), Vector3(1.0, 2.2, -2.0), edge, Vector3(0.0, deg_to_rad(31.0), deg_to_rad(5.0)))
	var hinge := SphereMesh.new()
	hinge.radius = 1.5
	hinge.height = 3.0
	_add_mesh_prop(root, "FateShearHinge", hinge, Vector3(0.0, 2.4, -2.0), Vector3.ZERO, metal, 0.12)
	for side in [-1.0, 1.0]:
		_add_box_prop(root, "ShearSafeLane_%s" % str(side), Vector3(9.0, 0.12, 30.0), Vector3(side * 19.5, 0.12, -2.0), Color("#6f9b86").darkened(0.18))
		for index in range(4):
			var chain := TorusMesh.new()
			chain.inner_radius = 0.45
			chain.outer_radius = 0.68
			chain.rings = 16
			chain.ring_segments = 6
			_add_mesh_prop(root, "SeveredOathChain_%s_%02d" % [str(side), index], chain, Vector3(side * 21.0, 3.0 + float(index) * 1.4, -13.0 + float(index) * 8.0), Vector3(deg_to_rad(90.0), 0.0, deg_to_rad(24.0 * side)), metal, 0.0)
		_add_box_prop(root, "FateAnchor_%s" % str(side), Vector3(1.6, 6.5, 1.6), Vector3(side * 23.0, 3.25, 0.0), metal)


## Floor 3: an iron-tree grove with thorned boughs and trapped soul lanterns.
static func _build_iron_tree_setpiece(root: Node3D, palette: Dictionary) -> void:
	var bark: Color = palette["pillar"]
	var thorn: Color = palette["accent"]
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.8
	trunk.bottom_radius = 2.1
	trunk.height = 16.0
	trunk.radial_segments = 12
	_add_mesh_prop(root, "IronTreeTrunk", trunk, Vector3(0.0, 8.0, -8.0), Vector3.ZERO, bark, 0.0)
	for index in range(6):
		var side := -1.0 if index % 2 == 0 else 1.0
		var branch := CylinderMesh.new()
		branch.top_radius = 0.18
		branch.bottom_radius = 0.72
		branch.height = 10.0
		branch.radial_segments = 8
		var branch_rotation := Vector3(deg_to_rad(float(index % 3) * 12.0), 0.0, deg_to_rad(side * (34.0 + float(index % 3) * 9.0)))
		_add_mesh_prop(root, "IronTreeBough_%02d" % index, branch, Vector3(side * (3.0 + float(index % 2) * 2.0), 10.0 + float(index % 3) * 1.2, -8.0), branch_rotation, bark.lightened(0.08), 0.0)
	for index in range(12):
		var angle := TAU * float(index) / 12.0
		var spike := CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.42
		spike.height = 2.6
		spike.radial_segments = 6
		var at := Vector3(cos(angle) * 7.0, 1.25, -8.0 + sin(angle) * 7.0)
		_add_mesh_prop(root, "IronTreeGroundThorn_%02d" % index, spike, at, Vector3(0.0, -angle, deg_to_rad(-12.0)), thorn, 0.18)
	for side in [-1.0, 1.0]:
		var side_id := "west" if side < 0.0 else "east"
		_add_box_prop(root, "SoulLanternPedestal_%s" % side_id, Vector3(3.8, 0.65, 3.8), Vector3(side * 12.0, 0.38, -18.0), bark.lightened(0.12))
		var rune_ring := TorusMesh.new()
		rune_ring.inner_radius = 1.05
		rune_ring.outer_radius = 1.28
		rune_ring.rings = 24
		rune_ring.ring_segments = 8
		_add_mesh_prop(root, "SoulLanternRune_%s" % side_id, rune_ring, Vector3(side * 12.0, 0.78, -18.0), Vector3(deg_to_rad(90.0), 0.0, 0.0), thorn, 0.65)
		_add_label(root, "SoulLanternName_%s" % side_id, ("西侧魂灯 · 等待队友" if side < 0.0 else "东侧魂灯 · 等待队友"), Vector3(side * 12.0, 4.2, -18.0), Color("#a9d8c7"), 15)
		var lantern := SphereMesh.new()
		lantern.radius = 0.72
		lantern.height = 1.45
		_add_mesh_prop(root, "TrappedSoulLantern_%s" % str(side), lantern, Vector3(side * 12.0, 2.2, -18.0), Vector3.ZERO, Color("#9fc7bd"), 0.8)


## Each floor receives a readable silhouette and landmark. These props are visual-only;
## the server remains authoritative for hazards, damage, trial objectives and progression.
static func _add_floor_atmosphere(root: Node3D, palette: Dictionary, floor_number: int) -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "HellFloorAtmosphere"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = palette["fog"].darkened(0.38)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = palette["ambient"]
	environment.ambient_light_energy = 0.48
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = palette["fog"]
	environment.fog_density = 0.012 + float(floor_number % 5) * 0.003
	if floor_number == 18:
		environment.fog_density = 0.032
	elif floor_number == 8 or floor_number == 13:
		environment.fog_density = 0.024
	world_environment.environment = environment
	root.add_child(world_environment)
	root.set_meta("environment_profile", {
		"floor": floor_number,
		"fog_density": environment.fog_density,
		"fog_color": palette["fog"],
		"ambient_color": palette["ambient"]
	})


static func _build_unique_floor_landmark(root: Node3D, floor_number: int, palette: Dictionary) -> void:
	var stone: Color = palette["pillar"]
	var hazard: Color = palette["hazard"]
	var accent: Color = palette["accent"]
	match floor_number:
		4: # 孽镜地狱：成列照魂镜
			for index in range(5):
				var x := float(index - 2) * 9.0
				_add_box_prop(root, "SinMirrorFrame_%02d" % index, Vector3(3.0, 8.0, 0.65), Vector3(x, 4.0, -5.0), stone)
				_add_box_prop(root, "SinMirrorGlass_%02d" % index, Vector3(2.35, 6.7, 0.12), Vector3(x, 4.0, -5.42), accent.lightened(0.12))
				_add_box_prop(root, "MirrorBase_%02d" % index, Vector3(4.0, 0.8, 2.0), Vector3(x, 0.4, -5.0), stone.darkened(0.2))
		5: # 蒸笼地狱：蒸汽刑笼与喷口
			for index in range(4):
				var x := float(index - 1) * 12.0
				_add_cylinder_prop(root, "SteamCage_%02d" % index, 2.8, 3.2, 7.0, Vector3(x, 3.5, -7.0), stone)
				_add_torus_prop(root, "SteamCageRim_%02d" % index, 2.8, 3.1, Vector3(x, 6.8, -7.0), accent)
				_add_cylinder_prop(root, "SteamVent_%02d" % index, 0.45, 0.65, 2.0, Vector3(x, 1.0, 8.0), hazard)
		6: # 铜柱地狱：炽热铜柱刑场
			for index in range(7):
				var x := float(index - 3) * 7.0
				_add_cylinder_prop(root, "BronzePunishmentPillar_%02d" % index, 1.0, 1.45, 13.0, Vector3(x, 6.5, -4.0), stone)
				_add_torus_prop(root, "BronzePillarRune_%02d" % index, 1.55, 1.78, Vector3(x, 2.0, -4.0), hazard)
		7: # 刀山地狱：交错刀峰
			for index in range(11):
				var x := float(index - 5) * 4.7
				var blade := CylinderMesh.new()
				blade.top_radius = 0.0
				blade.bottom_radius = 1.15
				blade.height = 12.0 + float(index % 3) * 3.0
				blade.radial_segments = 5
				_add_mesh_prop(root, "BladeMountainPeak_%02d" % index, blade, Vector3(x, blade.height * 0.5, -10.0 + float(index % 2) * 8.0), Vector3(0.0, 0.0, deg_to_rad(float((index % 3) - 1) * 9.0)), stone, 0.0)
		8: # 冰山地狱：冰脊与冻魂晶簇
			for index in range(9):
				var x := float(index - 4) * 5.8
				var crystal := PrismMesh.new()
				crystal.size = Vector3(3.0, 10.0 + float(index % 3) * 2.0, 3.0)
				_add_mesh_prop(root, "FrozenSoulSpire_%02d" % index, crystal, Vector3(x, crystal.size.y * 0.5, -8.0), Vector3(0.0, deg_to_rad(float(index * 17)), 0.0), accent, 0.22)
		9: # 油锅地狱：九口沸油巨锅
			for index in range(9):
				var angle := TAU * float(index) / 9.0
				var at := Vector3(cos(angle) * 15.0, 0.0, sin(angle) * 15.0)
				_add_cylinder_prop(root, "BoilingOilCauldron_%02d" % index, 2.4, 2.9, 2.2, at + Vector3(0.0, 1.1, 0.0), stone)
				_add_cylinder_prop(root, "CauldronOil_%02d" % index, 2.15, 2.15, 0.08, at + Vector3(0.0, 2.25, 0.0), hazard)
		10: # 牛坑地狱：围困兽魂的深坑与石栏
			_add_cylinder_prop(root, "OxSoulPit", 10.0, 13.0, 2.0, Vector3(0.0, -0.8, -5.0), stone)
			for index in range(12):
				var angle := TAU * float(index) / 12.0
				var at := Vector3(cos(angle) * 13.0, 1.8, sin(angle) * 13.0 - 5.0)
				_add_box_prop(root, "OxPitFence_%02d" % index, Vector3(0.7, 3.6, 1.0), at, accent, Vector3(0.0, -angle, 0.0))
		11: # 石压地狱：悬空巨石刑阵
			for index in range(5):
				var x := float(index - 2) * 10.0
				_add_box_prop(root, "StonePressBlock_%02d" % index, Vector3(7.0, 5.0, 7.0), Vector3(x, 10.0, -6.0), stone)
				_add_cylinder_prop(root, "StonePressPiston_%02d" % index, 0.45, 0.7, 5.0, Vector3(x, 14.5, -6.0), accent)
		12: # 舂臼地狱：巨型石臼
			for index in range(3):
				var x := float(index - 1) * 15.0
				_add_cylinder_prop(root, "SoulMortar_%02d" % index, 4.8, 5.4, 2.0, Vector3(x, 1.0, -5.0), stone)
				_add_cylinder_prop(root, "MortarPestle_%02d" % index, 1.2, 1.8, 8.0, Vector3(x, 6.0, -5.0), accent)
		13: # 血池地狱：环形血池与锁魂桩
			for index in range(4):
				var angle := TAU * float(index) / 4.0
				var at := Vector3(cos(angle) * 13.0, 0.0, sin(angle) * 13.0)
				_add_cylinder_prop(root, "BloodPool_%02d" % index, 5.0, 5.0, 0.08, at + Vector3(0.0, 0.06, 0.0), hazard)
				_add_cylinder_prop(root, "SoulBindingStake_%02d" % index, 0.22, 0.34, 5.5, at + Vector3(0.0, 2.75, 0.0), stone)
		14: # 枉死地狱：迷雾鬼城街巷
			for row in range(3):
				for column in range(5):
					var x := float(column - 2) * 8.0
					var z := float(row - 1) * 10.0 - 5.0
					_add_box_prop(root, "WrongfulDeathHouse_%02d_%02d" % [row, column], Vector3(5.0, 5.0 + float((row + column) % 3) * 2.0, 4.0), Vector3(x, 2.5, z), stone)
					_add_box_prop(root, "GhostCityWindow_%02d_%02d" % [row, column], Vector3(1.2, 1.6, 0.12), Vector3(x, 3.0, z - 2.08), accent)
		15: # 磔刑地狱：刑架与锁链
			for index in range(6):
				var x := float(index - 2) * 9.0
				_add_box_prop(root, "DismembermentFrame_%02d" % index, Vector3(0.65, 9.0, 0.65), Vector3(x, 4.5, -7.0), stone)
				_add_box_prop(root, "DismembermentCrossbar_%02d" % index, Vector3(5.0, 0.65, 0.65), Vector3(x, 8.0, -7.0), accent)
				for chain_index in range(3):
					_add_torus_prop(root, "PunishmentChain_%02d_%02d" % [index, chain_index], 0.42, 0.58, Vector3(x + float(chain_index - 1) * 1.3, 5.7, -7.0), hazard)
		16: # 火山地狱：熔岩裂谷与火山锥
			for index in range(5):
				var x := float(index - 2) * 11.0
				_add_cylinder_prop(root, "VolcanicVent_%02d" % index, 1.4, 4.0, 7.0, Vector3(x, 3.5, -8.0), stone)
				_add_cylinder_prop(root, "LavaVentCore_%02d" % index, 1.15, 1.15, 0.12, Vector3(x, 6.2, -8.0), hazard)
			_add_box_prop(root, "LavaRift", Vector3(48.0, 0.12, 3.2), Vector3(0.0, 0.08, 11.0), hazard)
		17: # 石磨地狱：相互咬合的巨磨
			for side in [-1.0, 1.0]:
				var side_id := "west" if side < 0.0 else "east"
				_add_cylinder_prop(root, "WorldGrindingStone_%s" % side_id, 8.0, 8.0, 2.4, Vector3(side * 9.0, 3.0, -6.0), stone)
				_add_torus_prop(root, "GrindingStoneRune_%s" % side_id, 6.4, 6.9, Vector3(side * 9.0, 4.25, -6.0), accent)
		18: # 阿鼻无间：深渊核心与封印环
			_add_cylinder_prop(root, "AbyssSealPlatform", 8.0, 11.0, 1.5, Vector3(0.0, 0.75, -7.0), stone)
			for index in range(3):
				_add_torus_prop(root, "AbyssSealRing_%02d" % index, 5.5 + float(index) * 2.0, 5.8 + float(index) * 2.0, Vector3(0.0, 3.0 + float(index) * 1.6, -7.0), accent)
			_add_cylinder_prop(root, "AbyssCore", 1.0, 2.5, 12.0, Vector3(0.0, 8.0, -7.0), hazard)


static func _add_cylinder_prop(root: Node3D, node_name: String, top_radius: float, bottom_radius: float, height: float, at: Vector3, color: Color) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height
	cylinder.radial_segments = 16
	return _add_mesh_prop(root, node_name, cylinder, at, Vector3.ZERO, color, 0.12)


static func _add_torus_prop(root: Node3D, node_name: String, inner_radius: float, outer_radius: float, at: Vector3, color: Color) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = inner_radius
	torus.outer_radius = outer_radius
	torus.rings = 24
	torus.ring_segments = 8
	return _add_mesh_prop(root, node_name, torus, at, Vector3(deg_to_rad(90.0), 0.0, 0.0), color, 0.2)


static func _add_box_prop(root: Node3D, node_name: String, dimensions: Vector3, at: Vector3, color: Color, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _add_mesh_prop(root, node_name, mesh, at, rotation, color, 0.0)


static func _add_mesh_prop(root: Node3D, node_name: String, mesh: Mesh, at: Vector3, rotation: Vector3, color: Color, emission: float) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.rotation = rotation
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	instance.material_override = material
	root.add_child(instance)
	return instance


static func _add_guardian_platform(root: Node3D, guardian_name: String, color: Color) -> void:
	var platform := MeshInstance3D.new()
	platform.name = "GuardianDais"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 4.8
	cylinder.bottom_radius = 5.5
	cylinder.height = 0.9
	cylinder.radial_segments = 32
	platform.mesh = cylinder
	platform.position = Vector3(0.0, 0.45, -9.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#4a3e4e")
	material.metallic = 0.18
	platform.material_override = material
	root.add_child(platform)
	_add_label(root, "GuardianMarker", "守狱者 · " + guardian_name, Vector3(0.0, 2.0, -9.0), color, 20)


static func _add_portal(root: Node3D, node_name: String, label_text: String, position: Vector3, color: Color) -> void:
	var portal := Node3D.new()
	portal.name = node_name
	portal.position = position
	for side in [-1.0, 1.0]:
		var post := BoxMesh.new()
		post.size = Vector3(0.65, 5.0, 0.8)
		var post_node := MeshInstance3D.new()
		post_node.mesh = post
		post_node.position = Vector3(side * 2.1, 2.5, 0.0)
		var post_material := StandardMaterial3D.new()
		post_material.albedo_color = color.darkened(0.25)
		post_node.material_override = post_material
		portal.add_child(post_node)
	var lintel := BoxMesh.new()
	lintel.size = Vector3(5.0, 0.7, 0.9)
	var lintel_node := MeshInstance3D.new()
	lintel_node.mesh = lintel
	lintel_node.position = Vector3(0.0, 5.0, 0.0)
	var lintel_material := StandardMaterial3D.new()
	lintel_material.albedo_color = color
	lintel_material.emission_enabled = true
	lintel_material.emission = color
	lintel_material.emission_energy_multiplier = 1.1
	lintel_node.material_override = lintel_material
	portal.add_child(lintel_node)
	root.add_child(portal)
	_add_label(root, node_name + "Label", label_text, position + Vector3(0.0, 6.2, 0.0), color, 18)


static func _add_wall(root: Node3D, node_name: String, dimensions: Vector3, position: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)


static func _add_label(root: Node3D, node_name: String, text_value: String, position: Vector3, color: Color, font_size: int) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text_value
	label.position = position
	label.font_size = font_size
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	root.add_child(label)

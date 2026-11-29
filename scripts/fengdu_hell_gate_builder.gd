extends RefCounted
## Fengdu landmark and approach route for the Eighteen Hells.
## Geometry is client-side scenery; travel costs and floor access remain server-authoritative.

const CITY_HALL_POSITION := Vector3(-16.0, 0.0, -34.0)
const CITY_ARRAY_POSITION := Vector3(-16.0, 0.12, -22.0)
const OUTER_GATE_POSITION := Vector3(-72.0, 0.0, 68.0)
const WorldMapCatalog = preload("res://scripts/world_map_catalog.gd")

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "FengduEighteenHellsGateComplex"
	_build_city_hall(root)
	_build_outer_gate(root)
	_build_outer_gate_guide(root)
	_build_eighteen_floor_steles(root)
	_build_flight_route(root)
	return root


static func get_city_array_position() -> Vector3:
	return CITY_ARRAY_POSITION


static func get_outer_gate_position() -> Vector3:
	return OUTER_GATE_POSITION


static func _build_city_hall(root: Node3D) -> void:
	var hall := Node3D.new()
	hall.name = "EighteenHellsHall"
	hall.position = CITY_HALL_POSITION
	root.add_child(hall)
	_add_box(hall, "HallFoundation", Vector3(22.0, 0.9, 18.0), Vector3(0.0, 0.45, 0.0), Color("#39313b"))
	_add_box(hall, "HallBase", Vector3(15.0, 5.8, 11.0), Vector3(0.0, 3.7, -1.0), Color("#51404a"))
	_add_box(hall, "HallLowerRoof", Vector3(18.0, 0.8, 14.0), Vector3(0.0, 6.9, -1.0), Color("#282632"))
	_add_box(hall, "HallUpperStorey", Vector3(10.5, 3.8, 8.0), Vector3(0.0, 9.0, -1.0), Color("#59434a"))
	_add_box(hall, "HallUpperRoof", Vector3(13.5, 0.7, 10.5), Vector3(0.0, 11.25, -1.0), Color("#302631"))
	_add_box(hall, "HallRidge", Vector3(8.5, 0.38, 0.65), Vector3(0.0, 11.8, -1.0), Color("#b18b5d"))
	for side in [-1.0, 1.0]:
		_add_box(hall, "FrontPillar_%s" % str(side), Vector3(0.95, 7.2, 0.95), Vector3(side * 6.8, 3.9, 4.2), Color("#8a674f"))
		_add_box(hall, "RearPillar_%s" % str(side), Vector3(0.95, 7.2, 0.95), Vector3(side * 6.8, 3.9, -6.0), Color("#8a674f"))
		_add_box(hall, "OuterLantern_%s" % str(side), Vector3(0.42, 3.8, 0.42), Vector3(side * 10.0, 1.9, 6.0), Color("#6c536e"))
	_add_box(hall, "HallSignboard", Vector3(5.8, 1.3, 0.28), Vector3(0.0, 8.0, 4.72), Color("#241f2d"))
	_add_label(hall, "HallTitle", "幽冥镇狱司", Vector3(0.0, 8.0, 4.92), 34, Color("#e4c58f"))
	_add_label(hall, "HallSubtitle", "十八层地狱 · 阴司刑狱总门", Vector3(0.0, 13.3, 0.0), 23, Color("#c2a8d6"))
	_add_box(hall, "FrontSteps", Vector3(9.0, 0.35, 3.6), Vector3(0.0, 0.18, 6.6), Color("#71616b"))
	_add_box(hall, "ArrayCourtyard", Vector3(16.0, 0.28, 13.0), Vector3(0.0, 0.08, 12.0), Color("#292b39"))
	_add_teleport_array(hall, Vector3(0.0, 0.28, 12.0), "CityTeleportArray")
	_add_label(hall, "ArrayLabel", "冥石引渡阵", Vector3(0.0, 2.3, 18.4), 22, Color("#91c8d5"))
	_add_label(hall, "ArrayHint", "传送至镇狱门外 · 需消耗冥石", Vector3(0.0, 1.2, 18.4), 15, Color("#d4c7b0"))
	var info := Area3D.new()
	info.name = "CityArrayInteractionArea"
	info.position = Vector3(0.0, 1.0, 12.0)
	var area_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 5.0
	area_shape.shape = sphere
	info.add_child(area_shape)
	hall.add_child(info)
	info.set_meta("interaction_id", "eighteen_hells_city_array")


static func _build_outer_gate(root: Node3D) -> void:
	var gate := Node3D.new()
	gate.name = "EighteenHellsOuterGate"
	gate.position = OUTER_GATE_POSITION
	root.add_child(gate)
	_add_box(gate, "GatePlatform", Vector3(30.0, 1.2, 22.0), Vector3(0.0, -0.1, 0.0), Color("#34303c"))
	for side in [-1.0, 1.0]:
		_add_box(gate, "GatePillar_%s" % str(side), Vector3(3.2, 17.0, 3.2), Vector3(side * 9.0, 8.5, 0.0), Color("#4a3947"))
		_add_box(gate, "GatePillarBase_%s" % str(side), Vector3(5.0, 1.5, 5.0), Vector3(side * 9.0, 0.75, 0.0), Color("#78604f"))
		_add_box(gate, "GatePillarCap_%s" % str(side), Vector3(4.5, 1.4, 4.5), Vector3(side * 9.0, 16.7, 0.0), Color("#80634f"))
	_add_box(gate, "GateLintel", Vector3(24.0, 3.0, 4.0), Vector3(0.0, 17.0, 0.0), Color("#302632"))
	_add_box(gate, "GateCrown", Vector3(27.0, 1.1, 5.0), Vector3(0.0, 19.0, 0.0), Color("#8c674e"))
	_add_label(gate, "GateTitle", "十八层地狱", Vector3(0.0, 18.0, -2.2), 42, Color("#e7c28e"))
	_add_label(gate, "GateSubtitle", "镇狱门 · 先登记，再入狱", Vector3(0.0, 14.2, -2.2), 22, Color("#d4b8ca"))
	_add_portal_ring(gate, "HellThresholdSeal", Vector3(0.0, 8.0, -1.5), 6.8, Color("#a56bd1"))
	_add_label(gate, "GateArrivalHint", "F · 查阅十八狱名册", Vector3(0.0, 22.0, 8.0), 20, Color("#e4d3b5"))
	_add_teleport_array(gate, Vector3(0.0, 0.62, 9.0), "OuterArrivalArray")


static func _build_outer_gate_guide(root: Node3D) -> void:
	var guide := Node3D.new()
	guide.name = "HellGateWardenGuide"
	guide.position = OUTER_GATE_POSITION + Vector3(12.0, 0.0, -8.0)
	root.add_child(guide)
	var guide_body := StaticBody3D.new()
	guide_body.name = "WardenCollision"
	var guide_collision := CollisionShape3D.new()
	var guide_capsule := CapsuleShape3D.new()
	guide_capsule.radius = 0.62
	guide_capsule.height = 4.2
	guide_collision.shape = guide_capsule
	guide_collision.position = Vector3(0.0, 2.05, 0.0)
	guide_body.add_child(guide_collision)
	guide.add_child(guide_body)
	_add_box(guide, "WardenRobe", Vector3(1.8, 2.5, 1.1), Vector3(0.0, 1.55, 0.0), Color("#282431"))
	_add_box(guide, "WardenChestArmor", Vector3(1.35, 0.95, 0.22), Vector3(0.0, 2.0, -0.57), Color("#725342"))
	_add_box(guide, "WardenShoulderLeft", Vector3(0.65, 0.42, 0.5), Vector3(-0.95, 2.35, 0.0), Color("#9a7650"))
	_add_box(guide, "WardenShoulderRight", Vector3(0.65, 0.42, 0.5), Vector3(0.95, 2.35, 0.0), Color("#9a7650"))
	var head := MeshInstance3D.new()
	head.name = "WardenHead"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.48
	head_mesh.height = 0.96
	head.mesh = head_mesh
	head.position = Vector3(0.0, 3.15, 0.0)
	head.material_override = _glow_material(Color("#8c7775"), 0.25)
	guide.add_child(head)
	_add_box(guide, "WardenOfficialHat", Vector3(1.25, 0.24, 0.75), Vector3(0.0, 3.72, 0.0), Color("#171923"))
	_add_box(guide, "WardenHatWingLeft", Vector3(0.75, 0.12, 0.22), Vector3(-0.92, 3.65, 0.0), Color("#8b6b4c"))
	_add_box(guide, "WardenHatWingRight", Vector3(0.75, 0.12, 0.22), Vector3(0.92, 3.65, 0.0), Color("#8b6b4c"))
	_add_box(guide, "WardenStaff", Vector3(0.16, 4.0, 0.16), Vector3(1.45, 2.0, -0.1), Color("#6f4d3b"))
	_add_sphere(guide, "WardenStaffSeal", 0.38, Vector3(1.45, 4.15, -0.1), Color("#a66bd0"))
	_add_label(guide, "WardenName", "镇狱司引路阴差", Vector3(0.0, 4.75, 0.0), 20, Color("#e4c58f"))
	_add_label(guide, "WardenHint", "F · 查阅十八狱名册", Vector3(0.0, 5.55, 0.0), 15, Color("#a9d3db"))


static func _build_eighteen_floor_steles(root: Node3D) -> void:
	var gallery := Node3D.new()
	gallery.name = "EighteenHellsSteleGallery"
	gallery.position = OUTER_GATE_POSITION
	root.add_child(gallery)
	for floor_number in range(1, 19):
		var row := 0 if floor_number <= 9 else 1
		var column := (floor_number - 1) % 9
		var x := -11.2 + float(column) * 2.8
		var z := 16.0 + float(row) * 5.0
		var stele := Node3D.new()
		stele.name = "HellFloorStele_%02d" % floor_number
		stele.position = Vector3(x, 0.0, z)
		gallery.add_child(stele)
		var stele_body := StaticBody3D.new()
		stele_body.name = "SteleCollision"
		var stele_collision := CollisionShape3D.new()
		var stele_shape := BoxShape3D.new()
		stele_shape.size = Vector3(1.8, 4.6, 0.9)
		stele_collision.shape = stele_shape
		stele_collision.position = Vector3(0.0, 2.3, 0.0)
		stele_body.add_child(stele_collision)
		stele.add_child(stele_body)
		_add_box(stele, "StelePedestal", Vector3(2.25, 0.48, 1.5), Vector3(0.0, 0.24, 0.0), Color("#514653"))
		_add_box(stele, "SteleBody", Vector3(1.55, 3.7, 0.52), Vector3(0.0, 2.25, 0.0), Color("#34313d"))
		_add_box(stele, "SteleCrown", Vector3(1.82, 0.42, 0.7), Vector3(0.0, 4.2, 0.0), Color("#75604f"))
		_add_box(stele, "SteleInscriptionPlate", Vector3(1.12, 2.7, 0.08), Vector3(0.0, 2.45, -0.3), Color("#1e202b"))
		var metadata: Dictionary = WorldMapCatalog.get_hell_floor_data(floor_number)
		var floor_name := str(metadata.get("name", "第 %02d 层" % floor_number))
		_add_label(stele, "SteleNumber", "第 %02d 层" % floor_number, Vector3(0.0, 3.45, -0.38), 16, Color("#d9b879"))
		_add_label(stele, "SteleFloorName", floor_name, Vector3(0.0, 2.55, -0.4), 13, Color("#d8c9b6"))
		_add_label(stele, "SteleSeal", "阴司封印", Vector3(0.0, 1.65, -0.4), 11, Color("#9c83b5"))
		_add_box(stele, "SteleSealRune", Vector3(0.42, 0.08, 0.08), Vector3(0.0, 0.95, -0.34), Color("#9871bd"))


static func _build_flight_route(root: Node3D) -> void:
	var route := Node3D.new()
	route.name = "HellFlightRouteBeacons"
	root.add_child(route)
	var points := [
		Vector3(-16.0, 0.5, -22.0),
		Vector3(-31.0, 3.0, 0.0),
		Vector3(-45.0, 5.0, 25.0),
		Vector3(-59.0, 4.0, 47.0),
		OUTER_GATE_POSITION + Vector3(0.0, 1.0, 10.0)
	]
	for index in range(1, points.size() - 1):
		var marker := Node3D.new()
		marker.name = "FlightBeacon_%02d" % index
		marker.position = points[index]
		route.add_child(marker)
		_add_box(marker, "BeaconSpire", Vector3(0.65, 5.0, 0.65), Vector3(0.0, 2.5, 0.0), Color("#55415e"))
		_add_sphere(marker, "BeaconLight", 0.9, Vector3(0.0, 5.4, 0.0), Color("#9c72d4"))
		_add_label(marker, "BeaconLabel", "镇狱航标 %02d" % index, Vector3(0.0, 7.0, 0.0), 14, Color("#d7c5eb"))


static func _add_teleport_array(parent: Node3D, center: Vector3, prefix: String) -> void:
	for index in range(3):
		var ring := MeshInstance3D.new()
		ring.name = "%s_Ring_%d" % [prefix, index + 1]
		var torus := TorusMesh.new()
		torus.inner_radius = 2.2 + float(index) * 1.7
		torus.outer_radius = 2.38 + float(index) * 1.7
		torus.rings = 64
		torus.ring_segments = 10
		ring.mesh = torus
		ring.position = center + Vector3(0.0, 0.15 + float(index) * 0.035, 0.0)
		ring.material_override = _glow_material(Color("#6aaacb") if index == 0 else Color("#a16bd0"), 1.1 + float(index) * 0.35)
		parent.add_child(ring)
	for index in range(12):
		var angle := TAU * float(index) / 12.0
		_add_box(parent, "%s_Rune_%02d" % [prefix, index], Vector3(0.42, 0.18, 1.05), center + Vector3(cos(angle) * 6.2, 0.22, sin(angle) * 6.2), Color("#a78b69"), Vector3(0.0, -angle, 0.0))


static func _add_portal_ring(parent: Node3D, node_name: String, center: Vector3, radius: float, tint: Color) -> void:
	var ring := MeshInstance3D.new()
	ring.name = node_name
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.28
	torus.outer_radius = radius
	torus.rings = 64
	torus.ring_segments = 10
	ring.mesh = torus
	ring.position = center
	ring.rotation.x = PI * 0.5
	ring.material_override = _glow_material(tint, 1.5)
	parent.add_child(ring)


static func _add_box(parent: Node3D, node_name: String, size: Vector3, at: Vector3, tint: Color, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.rotation = rotation
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.86
	node.material_override = material
	parent.add_child(node)
	return node


static func _add_sphere(parent: Node3D, node_name: String, radius: float, at: Vector3, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	node.mesh = mesh
	node.position = at
	node.material_override = _glow_material(tint, 1.6)
	parent.add_child(node)


static func _add_label(parent: Node3D, node_name: String, value: String, at: Vector3, size: int, tint: Color) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = value
	label.position = at
	label.font_size = size
	label.outline_size = 7
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = tint
	parent.add_child(label)


static func _glow_material(tint: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = energy
	material.roughness = 0.3
	return material

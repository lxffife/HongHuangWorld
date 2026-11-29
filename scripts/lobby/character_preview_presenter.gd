extends RefCounted
## Builds the lobby-only 3D character and equipment preview.

const VisualModelLibrary = preload("res://scripts/visual_model_library.gd")
const HumanoidAnimationDriver = preload("res://scripts/humanoid_animation_driver.gd")
## Server inventory and equipment remain authoritative; this module only renders them.

static func build(preview_root: Node3D, current_character: Dictionary, lobby_equipment: Array, lobby_preview_equipment_item: Dictionary, equipment_presenter: Script) -> void:
	if not is_instance_valid(preview_root):
		return
	for child in preview_root.get_children():
		if child is MeshInstance3D or child.name == "CharacterModel":
			child.queue_free()
	var model := Node3D.new()
	model.name = "CharacterModel"
	preview_root.add_child(model)
	var robe_color := Color("#243d59")
	var trim_color := Color("#c9a86b")
	var skin_color := Color("#d6b59a")
	var race_id := str(current_character.get("race_id", "human")).to_lower()
	var race_kind := "human"
	if race_id == "demon" or race_id.contains("yao"):
		race_kind = "demon"
		robe_color = Color("#512d3d")
		trim_color = Color("#d18a58")
		skin_color = Color("#a97870")
	elif race_id == "dragon" or race_id.contains("long"):
		race_kind = "dragon"
		robe_color = Color("#24504b")
		trim_color = Color("#d7bd72")
		skin_color = Color("#8bb8a7")
	elif race_id == "witch" or race_id.contains("wu"):
		race_kind = "witch"
		robe_color = Color("#493b2b")
		trim_color = Color("#b58b50")
		skin_color = Color("#b99579")
	elif race_id.contains("spirit") or race_id.contains("ling"):
		race_kind = "spirit"
		robe_color = Color("#344b67")
		trim_color = Color("#80c9df")
		skin_color = Color("#b8d3dc")
	var robe_material := StandardMaterial3D.new()
	robe_material.albedo_color = robe_color
	robe_material.metallic = 0.22
	robe_material.roughness = 0.42
	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = skin_color
	skin_material.roughness = 0.72
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = trim_color
	trim_material.metallic = 0.48
	trim_material.roughness = 0.3
	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = Color("#171c2b")
	var robe := MeshInstance3D.new()
	var robe_mesh := CylinderMesh.new()
	robe_mesh.top_radius = 0.28
	robe_mesh.bottom_radius = 0.48
	robe_mesh.height = 1.25
	robe.mesh = robe_mesh
	robe.position.y = 0.78
	robe.material_override = robe_material
	model.add_child(robe)
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.31
	torso_mesh.height = 0.9
	if race_kind == "witch":
		torso_mesh.radius = 0.39
		torso_mesh.height = 0.98
	elif race_kind == "dragon":
		torso_mesh.radius = 0.34
	torso.mesh = torso_mesh
	torso.position.y = 1.36
	torso.material_override = robe_material
	model.add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position.y = 2.0
	head.material_override = skin_material
	model.add_child(head)
	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.235
	hair_mesh.height = 0.25
	hair.mesh = hair_mesh
	hair.position = Vector3(0.0, 2.16, -0.025)
	hair.material_override = hair_material
	model.add_child(hair)
	if race_kind == "demon" or race_kind == "dragon":
		for side in [-1.0, 1.0]:
			var horn := MeshInstance3D.new()
			var horn_mesh := CylinderMesh.new()
			horn_mesh.top_radius = 0.015
			horn_mesh.bottom_radius = 0.105 if race_kind == "demon" else 0.085
			horn_mesh.height = 0.42 if race_kind == "demon" else 0.32
			horn.mesh = horn_mesh
			horn.position = Vector3(side * 0.16, 2.34, -0.015)
			horn.rotation.z = side * -0.32
			horn.material_override = trim_material
			model.add_child(horn)
	if race_kind == "dragon":
		for side in [-1.0, 1.0]:
			var scale_plate := MeshInstance3D.new()
			var scale_mesh := SphereMesh.new()
			scale_mesh.radius = 0.16
			scale_mesh.height = 0.09
			scale_plate.mesh = scale_mesh
			scale_plate.position = Vector3(side * 0.29, 1.55, 0.12)
			scale_plate.material_override = trim_material
			model.add_child(scale_plate)
		var tail := MeshInstance3D.new()
		var tail_mesh := CapsuleMesh.new()
		tail_mesh.radius = 0.11
		tail_mesh.height = 0.92
		tail.mesh = tail_mesh
		tail.position = Vector3(0.0, 0.42, -0.52)
		tail.rotation.x = -0.9
		tail.material_override = robe_material
		model.add_child(tail)
	if race_kind == "witch":
		for side in [-1.0, 1.0]:
			var shoulder := MeshInstance3D.new()
			var shoulder_mesh := SphereMesh.new()
			shoulder_mesh.radius = 0.25
			shoulder_mesh.height = 0.22
			shoulder.mesh = shoulder_mesh
			shoulder.position = Vector3(side * 0.34, 1.63, 0.0)
			shoulder.material_override = trim_material
			model.add_child(shoulder)
	if race_kind == "spirit":
		var spirit_aura := MeshInstance3D.new()
		var aura_mesh := TorusMesh.new()
		aura_mesh.inner_radius = 0.52
		aura_mesh.outer_radius = 0.56
		spirit_aura.mesh = aura_mesh
		spirit_aura.position.y = 1.28
		spirit_aura.rotation.x = 0.35
		spirit_aura.material_override = trim_material
		model.add_child(spirit_aura)
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.105
		arm_mesh.height = 0.78
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.39, 1.32, 0.0)
		arm.rotation.z = side * -0.18
		arm.material_override = robe_material
		model.add_child(arm)
		var cuff := MeshInstance3D.new()
		var cuff_mesh := SphereMesh.new()
		cuff_mesh.radius = 0.12
		cuff_mesh.height = 0.12
		cuff.mesh = cuff_mesh
		cuff.position = Vector3(side * 0.45, 0.98, 0.0)
		cuff.material_override = trim_material
		model.add_child(cuff)
	var sash := MeshInstance3D.new()
	var sash_mesh := TorusMesh.new()
	sash_mesh.inner_radius = 0.285
	sash_mesh.outer_radius = 0.32
	sash.mesh = sash_mesh
	sash.position.y = 1.05
	sash.rotation.x = PI / 2.0
	sash.material_override = trim_material
	model.add_child(sash)
	var platform := MeshInstance3D.new()
	var platform_mesh := CylinderMesh.new()
	platform_mesh.top_radius = 0.82
	platform_mesh.bottom_radius = 0.82
	platform_mesh.height = 0.08
	platform.name = "PreviewPlatform"
	platform.mesh = platform_mesh
	platform.position.y = 0.02
	platform.material_override = trim_material
	model.add_child(platform)

	# Use the already-imported CC0 humanoid for human characters in the lobby.
	# Keep the race-specific procedural silhouettes for other races and retain
	# the procedural body whenever the imported GLB is unavailable.
	if race_kind == "human":
		var imported_humanoid := VisualModelLibrary.instantiate_model(
			"player_humanoid",
			func() -> Node3D: return Node3D.new()
		)
		if str(imported_humanoid.get_meta("model_source", "procedural_fallback")) != "procedural_fallback":
			for base_part in model.get_children():
				if base_part != platform:
					base_part.visible = false
			imported_humanoid.name = "ImportedHumanoid"
			imported_humanoid.position = Vector3.ZERO
			model.add_child(imported_humanoid)
			HumanoidAnimationDriver.apply_state(imported_humanoid, "idle", 0.25)
		else:
			imported_humanoid.free()

	# Equipment is a visual-only lobby representation. Server inventory/equipment
	# remains authoritative; preview overrides exist only in this local lobby view.
	var preview_equipment: Array = []
	var preview_slot := str(lobby_preview_equipment_item.get("equipment_slot", lobby_preview_equipment_item.get("slot", "")))
	for equipped_variant in lobby_equipment:
		if not (equipped_variant is Dictionary):
			continue
		var equipped_slot := str(equipped_variant.get("slot", ""))
		if not lobby_preview_equipment_item.is_empty() and equipped_slot == preview_slot:
			continue
		preview_equipment.append(equipped_variant)
	if not lobby_preview_equipment_item.is_empty() and not preview_slot.is_empty():
		var preview_item := lobby_preview_equipment_item.duplicate(true)
		preview_item["slot"] = preview_slot
		preview_equipment.append(preview_item)
	for equipped_variant in preview_equipment:
		if not (equipped_variant is Dictionary):
			continue
		var equipped: Dictionary = equipped_variant
		var slot := str(equipped.get("slot", ""))
		var quality := clampi(int(equipped.get("quality", 1)), 1, 5)
		var visual_key := (str(equipped.get("icon_key", "")) + " " + str(equipped.get("name", ""))).to_lower()
		var item_material := StandardMaterial3D.new()
		item_material.albedo_color = equipment_presenter.quality_color(quality)
		item_material.metallic = 0.58
		item_material.roughness = 0.28
		match slot:
			"weapon":
				if visual_key.contains("staff") or visual_key.contains("杖"):
					var staff := MeshInstance3D.new()
					var staff_mesh := CylinderMesh.new()
					staff_mesh.top_radius = 0.035
					staff_mesh.bottom_radius = 0.055
					staff_mesh.height = 1.38
					staff.mesh = staff_mesh
					staff.position = Vector3(0.67, 1.12, 0.02)
					staff.material_override = item_material
					model.add_child(staff)
					var staff_gem := MeshInstance3D.new()
					var gem_mesh := SphereMesh.new()
					gem_mesh.radius = 0.13
					gem_mesh.height = 0.18
					staff_gem.mesh = gem_mesh
					staff_gem.position = Vector3(0.67, 1.88, 0.02)
					staff_gem.material_override = trim_material
					model.add_child(staff_gem)
				else:
					var weapon := MeshInstance3D.new()
					var blade := BoxMesh.new()
					if visual_key.contains("axe") or visual_key.contains("斧"):
						blade.size = Vector3(0.24, 0.48, 0.075)
					elif visual_key.contains("spear") or visual_key.contains("槍") or visual_key.contains("枪"):
						blade.size = Vector3(0.055, 1.22, 0.045)
					elif visual_key.contains("heavy") or visual_key.contains("重剑") or visual_key.contains("great"):
						blade.size = Vector3(0.14, 1.08, 0.065)
					else:
						blade.size = Vector3(0.075, 0.92, 0.035)
					weapon.mesh = blade
					weapon.position = Vector3(0.67, 1.18, 0.02)
					weapon.rotation.z = -0.28
					weapon.material_override = item_material
					model.add_child(weapon)
				if not (visual_key.contains("staff") or visual_key.contains("杖")):
					var guard := MeshInstance3D.new()
					var guard_mesh := BoxMesh.new()
					guard_mesh.size = Vector3(0.28, 0.055, 0.07)
					guard.mesh = guard_mesh
					guard.position = Vector3(0.67, 0.73, 0.02)
					guard.rotation.z = -0.28
					guard.material_override = trim_material
					model.add_child(guard)
			"head":
				var helm := MeshInstance3D.new()
				var helm_mesh := SphereMesh.new()
				helm_mesh.radius = 0.255
				helm_mesh.height = 0.19
				helm.mesh = helm_mesh
				helm.position.y = 2.22
				helm.material_override = item_material
				model.add_child(helm)
				if visual_key.contains("crown") or visual_key.contains("冠") or visual_key.contains("王"):
					for side in [-1.0, 1.0]:
						var crown_spike := MeshInstance3D.new()
						var spike_mesh := CylinderMesh.new()
						spike_mesh.top_radius = 0.008
						spike_mesh.bottom_radius = 0.045
						spike_mesh.height = 0.24
						crown_spike.mesh = spike_mesh
						crown_spike.position = Vector3(side * 0.14, 2.4, 0.0)
						crown_spike.rotation.z = side * -0.22
						crown_spike.material_override = trim_material
						model.add_child(crown_spike)
			"chest":
				var chest_guard := MeshInstance3D.new()
				var chest_mesh := SphereMesh.new()
				chest_mesh.radius = 0.34
				chest_mesh.height = 0.68
				chest_guard.mesh = chest_mesh
				chest_guard.position = Vector3(0.0, 1.42, 0.17)
				chest_guard.material_override = item_material
				model.add_child(chest_guard)
				if visual_key.contains("heavy") or visual_key.contains("重甲") or visual_key.contains("plate"):
					for side in [-1.0, 1.0]:
						var shoulder_plate := MeshInstance3D.new()
						var plate_mesh := BoxMesh.new()
						plate_mesh.size = Vector3(0.34, 0.2, 0.28)
						shoulder_plate.mesh = plate_mesh
						shoulder_plate.position = Vector3(side * 0.37, 1.62, 0.04)
						shoulder_plate.material_override = item_material
						model.add_child(shoulder_plate)
			"legs":
				for side in [-1.0, 1.0]:
					var leg_guard := MeshInstance3D.new()
					var leg_mesh := CapsuleMesh.new()
					leg_mesh.radius = 0.14
					leg_mesh.height = 0.62
					leg_guard.mesh = leg_mesh
					leg_guard.position = Vector3(side * 0.17, 0.39, 0.015)
					leg_guard.material_override = item_material
					model.add_child(leg_guard)
			"boots":
				for side in [-1.0, 1.0]:
					var boot := MeshInstance3D.new()
					var boot_mesh := BoxMesh.new()
					boot_mesh.size = Vector3(0.25, 0.2, 0.38)
					boot.mesh = boot_mesh
					boot.position = Vector3(side * 0.19, 0.12, 0.06)
					boot.material_override = item_material
					model.add_child(boot)
			"accessory":
				var accessory := MeshInstance3D.new()
				var accessory_mesh := TorusMesh.new()
				accessory_mesh.inner_radius = 0.37
				accessory_mesh.outer_radius = 0.405
				accessory.mesh = accessory_mesh
				accessory.position.y = 1.55
				accessory.rotation.x = 0.45
				accessory.material_override = item_material
				model.add_child(accessory)

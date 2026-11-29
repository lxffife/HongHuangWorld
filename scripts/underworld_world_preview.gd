extends "res://scripts/world_scene.gd"

## The Fengdu scene can be opened directly with F6 for local art and movement
## iteration. A real authenticated session always keeps the server snapshot.
func _ready() -> void:
	var local_preview := HHSession.access_token.is_empty() and HHSession.world_network == null
	if local_preview:
		HHSession.world_snapshot = {
			"world_id": "underworld_fengdu",
			"instance_id": "local-preview-fengdu",
			"character_id": "local-preview-character",
			"position_x": 0.0,
			"position_y": 0.15,
			"position_z": -55.0,
			"hell_floor": 0,
			"preview_mode": true
		}
	super._ready()
	if local_preview:
		# Do not let an invisible HUD/chat control retain keyboard focus and
		# swallow WASD in a directly launched F6 preview.
		get_viewport().gui_release_focus()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_instance_valid(local_player):
			local_player.position = Vector3(0.0, 0.15, -55.0)
			local_target_position = local_player.position
		_refresh_current_region(false)
		if is_instance_valid(hud_label):
			hud_label.text = "酆都冥界 · 本地开发预览"
		if is_instance_valid(progression_label):
			progression_label.text = "F6 离线飞行预览：WASD 移动 · 按住 Space 上升 · 松开 Space 自动下落 · Ctrl 快速下降 · Shift 加速。\n可从高空查看酆都城整体轮廓；正式联机不启用此测试能力。"

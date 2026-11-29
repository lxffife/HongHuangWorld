extends Node
## Keeps a world-entry loading veil alive after Startup is replaced by the world scene.
## It waits for the actual world runtime (player, terrain collision and network) rather than
## hiding as soon as the PackedScene resource has finished loading.

const MIN_VISIBLE_SECONDS := 1.0
const READY_TIMEOUT_SECONDS := 30.0

var _overlay: CanvasLayer
var _background: ColorRect
var _title: Label
var _status: Label
var _progress: ProgressBar
var _rune: Label
var _started_at := 0.0
var _finished := false
var _player_controls_locked := false


func _ready() -> void:
	_started_at = Time.get_ticks_msec() / 1000.0
	_build_overlay()
	# Yield once so the veil is rendered before the parent world performs its
	# synchronous scene setup in _ready().
	await get_tree().process_frame
	await _wait_for_world_ready()


func _exit_tree() -> void:
	_restore_player_controls()


func _process(_delta: float) -> void:
	if _finished or not is_instance_valid(_rune):
		return
	_rune.rotation += 0.018


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "WorldEntryLoadingLayer"
	_overlay.layer = 120
	add_child(_overlay)

	_background = ColorRect.new()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.color = Color(0.018, 0.025, 0.045, 0.97)
	_background.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(_background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(430.0, 230.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.045, 0.065, 0.095, 0.98)
	panel_style.border_color = Color(0.62, 0.43, 0.22, 0.95)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(16)
	panel_style.content_margin_left = 30.0
	panel_style.content_margin_right = 30.0
	panel_style.content_margin_top = 24.0
	panel_style.content_margin_bottom = 24.0
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	_rune = Label.new()
	_rune.text = "☯"
	_rune.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rune.add_theme_font_size_override("font_size", 42)
	_rune.add_theme_color_override("font_color", Color("#d5ad70"))
	content.add_child(_rune)

	_title = Label.new()
	_title.text = "正在开启洪荒世界"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 20)
	_title.add_theme_color_override("font_color", Color("#f2e5cb"))
	content.add_child(_title)

	_status = Label.new()
	_status.text = "正在初始化世界场景……"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", Color("#aebed0"))
	content.add_child(_status)

	_progress = ProgressBar.new()
	_progress.custom_minimum_size = Vector2(0.0, 14.0)
	_progress.min_value = 0.0
	_progress.max_value = 100.0
	_progress.value = 18.0
	_progress.show_percentage = true
	content.add_child(_progress)

	var footer := Label.new()
	footer.text = "正在载入地形、碰撞、角色与世界数据，请稍候"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color("#788ba3"))
	content.add_child(footer)


func _wait_for_world_ready() -> void:
	var elapsed := 0.0
	var terrain_ready := false
	var player_ready := false
	var network_ready := false
	var preview := bool(HHSession.world_snapshot.get("preview_mode", false))

	while elapsed < READY_TIMEOUT_SECONDS:
		await get_tree().process_frame
		await get_tree().physics_frame
		elapsed += maxf(get_process_delta_time(), 0.016)

		var world := get_parent()
		if not is_instance_valid(world):
			_set_stage(10.0, "正在创建世界场景……")
			continue

		var player: Variant = world.get("local_player")
		player_ready = is_instance_valid(player) and player is CharacterBody3D
		if player_ready:
			_lock_player_controls(player)

		var streamer: Variant = world.get("terrain_chunk_streamer")
		terrain_ready = _prepare_terrain(streamer, player) if player_ready else false

		var network: Variant = HHSession.world_network
		network_ready = preview or (is_instance_valid(network) and network.has_method("is_world_ready") and bool(network.call("is_world_ready")))

		if not player_ready:
			_set_stage(38.0, "正在初始化角色与出生位置……")
		elif not terrain_ready:
			_set_stage(62.0, "正在加载地形与动态碰撞……")
		elif not network_ready:
			_set_stage(82.0, "正在同步世界服务器与角色状态……")
		else:
			_set_stage(96.0, "世界已就绪，正在完成最后校验……")
			break

	if not player_ready or not terrain_ready or not network_ready:
		# A missing server connection is not a terrain-loading problem. Hand control
		# to the world's existing reconnect overlay instead of covering its retry UI
		# forever with this entry veil.
		if player_ready and terrain_ready and not network_ready:
			var world := get_parent()
			if is_instance_valid(world) and world.has_method("_show_network_overlay"):
				_title.text = "世界资源已加载"
				_set_stage(100.0, "地形与角色已就绪，正在恢复世界服务器连接……")
				world.call("_show_network_overlay", "世界资源已加载，但世界服务器尚未响应。正在等待连接恢复……")
				if world.has_method("_schedule_network_retry"):
					world.call("_schedule_network_retry")
				# The reconnect overlay now owns the input lock; do not unlock the
				# player when this loading node leaves the scene tree.
				_player_controls_locked = false
				await get_tree().create_timer(0.35).timeout
				_finish_loading()
				return

		_title.text = "世界仍在准备"
		_status.text = "角色或地形碰撞尚未就绪，正在继续等待；请勿关闭游戏。"
		_progress.value = 92.0
		while is_inside_tree():
			await get_tree().process_frame
			await get_tree().physics_frame
			var world := get_parent()
			if not is_instance_valid(world):
				continue
			var player: Variant = world.get("local_player")
			var streamer: Variant = world.get("terrain_chunk_streamer")
			var network: Variant = HHSession.world_network
			player_ready = is_instance_valid(player) and player is CharacterBody3D
			if player_ready:
				_lock_player_controls(player)
			terrain_ready = _prepare_terrain(streamer, player) if player_ready else false
			network_ready = preview or (is_instance_valid(network) and network.has_method("is_world_ready") and bool(network.call("is_world_ready")))
			if player_ready and terrain_ready and network_ready:
				break
			if player_ready and terrain_ready and not network_ready and world.has_method("_show_network_overlay"):
				world.call("_show_network_overlay", "世界资源已加载，但世界服务器尚未响应。正在等待连接恢复……")
				if world.has_method("_schedule_network_retry"):
					world.call("_schedule_network_retry")
				_player_controls_locked = false
				await get_tree().create_timer(0.35).timeout
				_finish_loading()
				return

	var visible_for := Time.get_ticks_msec() / 1000.0 - _started_at
	if visible_for < MIN_VISIBLE_SECONDS:
		await get_tree().create_timer(MIN_VISIBLE_SECONDS - visible_for).timeout
	_set_stage(100.0, "加载完成，欢迎来到洪荒")
	await get_tree().create_timer(0.25).timeout
	_restore_player_controls()
	_finish_loading()


func _prepare_terrain(streamer: Variant, player: Variant) -> bool:
	if not is_instance_valid(player):
		return false
	# Hell-trial floors replace the normal terrain root and intentionally have no
	# chunk streamer. Do this check before requiring a streamer instance.
	if not is_instance_valid(streamer):
		var dedicated_floor: Variant = get_parent().get("hell_floor_visual_root")
		return is_instance_valid(dedicated_floor) and dedicated_floor is Node3D and dedicated_floor.is_inside_tree()

	# Force the initial collision/chunk target to the authoritative spawn point
	# before gameplay input is enabled.
	if streamer.has_method("update_streaming"):
		streamer.call("update_streaming", player.global_position)
	# The current WorldChunkStreamer exposes a loaded count; older builds do not
	# expose is_terrain_ready(). Prefer the explicit readiness contract when present,
	# then fall back to the concrete chunk count so a valid world cannot wait forever.
	if streamer.has_method("is_terrain_ready"):
		return bool(streamer.call("is_terrain_ready"))
	if streamer.has_method("get_loaded_chunk_count"):
		return int(streamer.call("get_loaded_chunk_count")) > 0

	# Terrain3D may intentionally fall back to the legacy chunk streamer when
	# its extension/data validation fails. The fallback is still a valid surface.
	var fallback := streamer.get_node_or_null("LegacyChunkStreamerFallback") as Node
	if is_instance_valid(fallback):
		if fallback.has_method("update_streaming"):
			fallback.call("update_streaming", player.global_position)
		if fallback.has_method("is_terrain_ready"):
			return bool(fallback.call("is_terrain_ready"))
		return fallback.has_method("get_loaded_chunk_count") and int(fallback.call("get_loaded_chunk_count")) > 0

	# Some instanced hell-trial floors are built as a dedicated static scene and
	# intentionally have no ChunkStreamer. They are ready once their root is in-tree.
	var parent_world := get_parent()
	var hell_floor: Variant = parent_world.get("hell_floor_visual_root") if is_instance_valid(parent_world) else null
	return is_instance_valid(hell_floor) and hell_floor is Node3D and hell_floor.is_inside_tree()


func _lock_player_controls(player: Variant) -> void:
	if _player_controls_locked or not is_instance_valid(player):
		return
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	_player_controls_locked = true


func _restore_player_controls() -> void:
	if not _player_controls_locked:
		return
	var world := get_parent()
	if is_instance_valid(world):
		var player: Variant = world.get("local_player")
		if is_instance_valid(player):
			player.set_physics_process(true)
			player.set_process_unhandled_input(true)
	_player_controls_locked = false


func _set_stage(value: float, message: String) -> void:
	if is_instance_valid(_progress):
		_progress.value = maxf(_progress.value, value)
	if is_instance_valid(_status):
		_status.text = message


func _finish_loading() -> void:
	if _finished:
		return
	_finished = true
	if is_instance_valid(_background):
		var tween := create_tween()
		tween.tween_property(_background, "modulate:a", 0.0, 0.35)
		await tween.finished
	if is_instance_valid(_overlay):
		_overlay.queue_free()

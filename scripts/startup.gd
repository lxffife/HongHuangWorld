extends Control

const DEFAULT_API := "http://192.168.124.13:8787"
const HHAuthFormValidator = preload("res://scripts/login/auth_form_validator.gd")
const LOGIN_SCREEN_SCENE: PackedScene = preload("res://scenes/login/Login.tscn")
const GAME_LOBBY_SCENE: PackedScene = preload("res://scenes/lobby/GameLobby.tscn")
const HHLobbyEquipmentPresenter = preload("res://scripts/lobby/equipment_presenter.gd")
const HHSoulArchivePresenter = preload("res://scripts/lobby/soul_archive_presenter.gd")
const HHReincarnationPresenter = preload("res://scripts/lobby/reincarnation_presenter.gd")
const HHCharacterCreatePresenter = preload("res://scripts/lobby/character_create_presenter.gd")
const HHLobbyCharacterSelectPresenter = preload("res://scripts/lobby/character_select_presenter.gd")
const HHCharacterPreviewPresenter = preload("res://scripts/lobby/character_preview_presenter.gd")
const HHCharacterPreviewController = preload("res://scripts/lobby/character_preview_controller.gd")
const CLIENT_CONFIG_PATH := "user://honghuang_client.cfg"
const CLIENT_BUILD := "0.1.0"

var api_base := DEFAULT_API
var access_token := ""
var worlds: Array = []
var cultivation_races: Array = []
var current_character: Dictionary = {}
var entry_data: Dictionary = {}
var request_queue: Array[Dictionary] = []
var request_busy := false
var scene_transitioning := false
var scene_load_active := false
var scene_load_path := ""
var scene_load_elapsed := 0.0
var scene_load_last_progress := -1
const WORLD_SCENE_LOAD_TIMEOUT := 60.0
var world_network: HHWorldNetwork

var http: HTTPRequest
var login_screen: Control
var status_label: Label
var api_input: LineEdit
var username_input: LineEdit
var email_input: LineEdit
var register_overlay: ColorRect
var register_username_input: LineEdit
var register_password_input: LineEdit
var register_confirm_password_input: LineEdit
var register_submit_button: Button
var register_status_label: Label
var auth_loading_overlay: ColorRect
var auth_loading_label: Label
var auth_loading_bar: ProgressBar
var lobby_account_label: Label
var lobby_switch_account_button: Button
var lobby_exit_button: Button
var lobby_loading_overlay: ColorRect
var lobby_loading_label: Label
var lobby_loading_bar: ProgressBar
var world_connection_timer: Timer
var exit_game_dialog: ConfirmationDialog
var password_input: LineEdit
var character_input: LineEdit
var world_select: OptionButton
var race_select: OptionButton
var cultivation_preview: Label
var action_button: Button
var login_button: Button
var content_box: VBoxContainer
var character_title_label: Label
var race_label_control: Label
var world_label_control: Label
var auth_controls: Array[Control] = []
var account_label: Label
var right_info_label: Label
var right_panel_control: PanelContainer
var login_brand_controls: Array[Control] = []
var details_container: VBoxContainer
var details_toggle_button: Button
var details_expanded := false
var lobby_root: Control
var lobby_name_label: Label
var lobby_race_label: Label
var lobby_realm_label: Label
var lobby_world_label: Label
var lobby_status_label: Label
var lobby_level_label: Label
var lobby_progress_label: Label
var lobby_cultivation_label: Label
var lobby_cultivation_bar: ProgressBar
var lobby_points_label: Label
var lobby_stats_grid: GridContainer
var lobby_details_host: VBoxContainer
var lobby_body_container: BoxContainer
var lobby_tabs: TabContainer
var lobby_enter_button: Button
var lobby_preview_root: Node3D
var lobby_equipment: Array = []
var lobby_inventory: Array = []
var lobby_selected_equipment: Dictionary = {}
var lobby_preview_equipment_item: Dictionary = {}
var lobby_equipment_detail: Dictionary = {}
var lobby_equipment_panel: PanelContainer
var lobby_equipment_list: VBoxContainer
var lobby_equipment_busy := false
var lobby_equipment_status_label: Label
var reincarnation_name_input: LineEdit
var reincarnation_race_select: OptionButton
var reincarnation_race_unlock_label: Label
var reincarnation_race_options: Array = []
var reincarnation_route_select: OptionButton
var reincarnation_route_label: Label
var reincarnation_route_description: Label
var reincarnation_inheritance_label: Label
var reincarnation_routes: Array = []
var reincarnation_status_label: Label
var reincarnation_check_button: Button
var reincarnation_submit_button: Button
var reincarnation_confirm: ConfirmationDialog
var reincarnation_eligible := false
var life_history_box: VBoxContainer
var life_history_status: Label
var life_history_title: Label
var life_history_refresh_button: Button
var soul_memory_title: Label
var soul_memory_status: Label
var soul_memory_box: VBoxContainer
var soul_memory_refresh_button: Button
var soul_fate_title: Label
var soul_fate_status: Label
var soul_fate_box: VBoxContainer
var soul_fate_refresh_button: Button

func _ready() -> void:
	# The Startup scene is a full-window UI. Explicitly anchor its root to
	# the viewport so dynamically-created children do not inherit a tiny rect.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_load_client_config()
	_build_reincarnation_ui()
	_build_lobby_ui()
	world_connection_timer = Timer.new()
	world_connection_timer.one_shot = true
	world_connection_timer.wait_time = 25.0
	world_connection_timer.timeout.connect(_on_world_connection_timeout)
	add_child(world_connection_timer)
	if not HHSession.access_token.is_empty():
		api_base = HHSession.api_base
		access_token = HHSession.access_token
		api_input.text = api_base
		_show_authenticated_workspace()
		_set_status("已恢复登录会话，正在重新读取灵魂与角色数据……")
		_enqueue(HTTPClient.METHOD_GET, "/api/v1/souls/current", {}, true, "soul_check")
	else:
		_set_status("已读取本机登录配置，请登录中心服。")


func _process(delta: float) -> void:
	if not scene_load_active:
		return
	scene_load_elapsed += delta
	if scene_load_elapsed >= WORLD_SCENE_LOAD_TIMEOUT:
		_fail_world_scene_loading("场景资源加载超时，请检查客户端资源完整性后重试。")
		return
	var progress: Array = []
	var load_status := ResourceLoader.load_threaded_get_status(scene_load_path, progress)
	if not progress.is_empty():
		var percent := clampi(roundi(float(progress[0]) * 100.0), 0, 100)
		if percent != scene_load_last_progress:
			scene_load_last_progress = percent
			_set_lobby_loading("正在载入世界场景资源…… " + str(percent) + "%")
			if is_instance_valid(lobby_loading_bar):
				lobby_loading_bar.indeterminate = false
				lobby_loading_bar.value = percent
	match load_status:
		ResourceLoader.THREAD_LOAD_LOADED:
			var packed_scene := ResourceLoader.load_threaded_get(scene_load_path) as PackedScene
			scene_load_active = false
			if packed_scene == null:
				_fail_world_scene_loading("场景资源读取失败：资源不是有效的 PackedScene。")
				return
			_set_lobby_loading("资源载入完成，正在初始化世界场景……")
			var change_error := get_tree().change_scene_to_packed(packed_scene)
			if change_error != OK:
				_fail_world_scene_loading("进入游戏失败：切换世界场景失败，错误码：" + str(change_error))
		ResourceLoader.THREAD_LOAD_FAILED:
			_fail_world_scene_loading("世界场景资源加载失败，请检查资源文件或重新导入项目。")
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_fail_world_scene_loading("世界场景资源无效或路径不存在：" + scene_load_path)

func _build_ui() -> void:
	login_screen = LOGIN_SCREEN_SCENE.instantiate() as Control
	if login_screen == null:
		push_error("Failed to instantiate Login scene.")
		return
	add_child(login_screen)
	var panel := login_screen.call("build_shell") as PanelContainer
	if panel == null:
		push_error("Login scene failed to build its shell.")
		return

	var main_layout := HBoxContainer.new()
	main_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_layout.add_theme_constant_override("separation", 24)
	panel.add_child(main_layout)
	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(530, 0)
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_layout.add_child(left_scroll)
	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 13)
	left_scroll.add_child(content_box)

	account_label = Label.new()
	account_label.hide()
	account_label.add_theme_color_override("font_color", Color("#e5c78e"))
	content_box.add_child(account_label)
	var eyebrow := Label.new()
	eyebrow.text = "THE IMMORTAL REALMS  ·  ONLINE"
	eyebrow.add_theme_color_override("font_color", Color("#c6a46e"))
	eyebrow.add_theme_font_size_override("font_size", 10)
	content_box.add_child(eyebrow)
	login_brand_controls.append(eyebrow)
	var title := Label.new()
	title.text = "洪荒：诸天轮回"
	title.add_theme_color_override("font_color", Color("#f2e8d6"))
	title.add_theme_font_size_override("font_size", 34)
	content_box.add_child(title)
	login_brand_controls.append(title)
	var subtitle := Label.new()
	subtitle.text = "踏入诸天，开启你的第一世。"
	subtitle.add_theme_color_override("font_color", Color("#a9bac7"))
	subtitle.add_theme_font_size_override("font_size", 14)
	content_box.add_child(subtitle)
	login_brand_controls.append(subtitle)
	var divider := HSeparator.new()
	content_box.add_child(divider)
	login_brand_controls.append(divider)

	var section := Label.new()
	section.text = "账号登录"
	section.add_theme_color_override("font_color", Color("#e9dcc5"))
	section.add_theme_font_size_override("font_size", 17)
	content_box.add_child(section)
	login_brand_controls.append(section)
	api_input = _add_line_edit("中心服 API 地址", DEFAULT_API)
	username_input = _add_line_edit("账号", "")
	password_input = _add_line_edit("密码", "")
	password_input.secret = true
	for field in [api_input, username_input, password_input]:
		login_screen.call("style_input", field)
	auth_controls.append_array([api_input, username_input, password_input])
	var auth_button_row := HBoxContainer.new()
	auth_button_row.add_theme_constant_override("separation", 10)
	content_box.add_child(auth_button_row)
	auth_controls.append(auth_button_row)
	login_button = Button.new()
	login_button.text = "登录"
	login_button.custom_minimum_size.y = 48
	login_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	login_button.pressed.connect(_on_login_pressed)
	login_screen.call("style_button", login_button, true)
	auth_button_row.add_child(login_button)
	auth_controls.append(login_button)
	var register_button := Button.new()
	register_button.text = "注册"
	register_button.custom_minimum_size = Vector2(126, 48)
	register_button.pressed.connect(_show_register_modal)
	login_screen.call("style_button", register_button, false)
	auth_button_row.add_child(register_button)
	auth_controls.append(register_button)
	var auth_separator := HSeparator.new()
	content_box.add_child(auth_separator)
	auth_controls.append(auth_separator)

	var character_create_ui: Dictionary = HHCharacterCreatePresenter.build(
		content_box,
		login_screen,
		_on_race_selected,
		_on_create_character_pressed
	)
	character_title_label = character_create_ui["title"]
	character_input = character_create_ui["name_input"]
	race_label_control = character_create_ui["race_label"]
	race_select = character_create_ui["race_select"]
	cultivation_preview = character_create_ui["cultivation_preview"]
	world_label_control = character_create_ui["world_label"]
	world_select = character_create_ui["world_select"]
	action_button = character_create_ui["action_button"]
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.y = 38
	status_label.add_theme_color_override("font_color", Color("#9db1bf"))
	content_box.add_child(status_label)

	right_panel_control = PanelContainer.new()
	right_panel_control.custom_minimum_size = Vector2(300, 0)
	var right_style := StyleBoxFlat.new()
	right_style.bg_color = Color("#172635")
	right_style.border_color = Color("#354b5c")
	right_style.set_border_width_all(1)
	right_style.set_corner_radius_all(14)
	right_style.content_margin_left = 20
	right_style.content_margin_right = 20
	right_style.content_margin_top = 22
	right_style.content_margin_bottom = 22
	right_panel_control.add_theme_stylebox_override("panel", right_style)
	main_layout.add_child(right_panel_control)
	var right_content := VBoxContainer.new()
	right_content.add_theme_constant_override("separation", 14)
	right_panel_control.add_child(right_content)
	var seal := Label.new()
	seal.text = "☯"
	seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal.add_theme_color_override("font_color", Color("#d4b47b"))
	seal.add_theme_font_size_override("font_size", 66)
	right_content.add_child(seal)
	var right_title := Label.new()
	right_title.text = "轮 回 之 门"
	right_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_title.add_theme_color_override("font_color", Color("#e8d7b8"))
	right_title.add_theme_font_size_override("font_size", 22)
	right_content.add_child(right_title)
	var right_rule := HSeparator.new()
	right_content.add_child(right_rule)
	right_info_label = Label.new()
	right_info_label.text = "登录中心服后，这里将显示灵魂档案、角色信息与世界入口。"
	right_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_info_label.add_theme_color_override("font_color", Color("#a9bac7"))
	right_content.add_child(right_info_label)
	var footnote := Label.new()
	footnote.text = "一念入轮回 · 万界皆有缘"
	footnote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footnote.add_theme_color_override("font_color", Color("#b99b6b"))
	footnote.add_theme_font_size_override("font_size", 11)
	right_content.add_child(footnote)

	http = HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	http.request_completed.connect(_on_http_completed)
	_build_register_modal()
	_build_auth_loading_overlay()



func _build_reincarnation_ui() -> void:
	details_toggle_button = Button.new()
	details_toggle_button.text = "展开灵魂档案与转生功能"
	details_toggle_button.visible = false
	details_toggle_button.pressed.connect(_toggle_soul_details)
	content_box.add_child(details_toggle_button)
	details_container = VBoxContainer.new()
	details_container.add_theme_constant_override("separation", 10)
	content_box.add_child(details_container)
	details_container.hide()
	var reincarnation_ui: Dictionary = HHReincarnationPresenter.build(
		details_container,
		self,
		_on_reincarnation_race_selected,
		_update_reincarnation_route_description,
		_check_reincarnation_eligibility,
		_submit_reincarnation
	)
	reincarnation_status_label = reincarnation_ui["status"]
	reincarnation_name_input = reincarnation_ui["name_input"]
	reincarnation_race_select = reincarnation_ui["race_select"]
	reincarnation_race_unlock_label = reincarnation_ui["race_unlock_label"]
	reincarnation_route_select = reincarnation_ui["route_select"]
	reincarnation_route_label = reincarnation_ui["route_label"]
	reincarnation_route_description = reincarnation_ui["route_description"]
	reincarnation_inheritance_label = reincarnation_ui["inheritance_label"]
	reincarnation_check_button = reincarnation_ui["check_button"]
	reincarnation_submit_button = reincarnation_ui["submit_button"]
	reincarnation_confirm = reincarnation_ui["confirm_dialog"]
	var archive_ui: Dictionary = HHSoulArchivePresenter.build(
		details_container,
		_request_life_history,
		_request_soul_memories,
		_request_soul_fate
	)
	life_history_title = archive_ui["life_title"]
	life_history_status = archive_ui["life_status"]
	life_history_box = archive_ui["life_box"]
	life_history_refresh_button = archive_ui["life_refresh"]
	soul_memory_title = archive_ui["memory_title"]
	soul_memory_status = archive_ui["memory_status"]
	soul_memory_box = archive_ui["memory_box"]
	soul_memory_refresh_button = archive_ui["memory_refresh"]
	soul_fate_title = archive_ui["fate_title"]
	soul_fate_status = archive_ui["fate_status"]
	soul_fate_box = archive_ui["fate_box"]
	soul_fate_refresh_button = archive_ui["fate_refresh"]

func _toggle_soul_details() -> void:
	details_expanded = not details_expanded
	details_container.visible = details_expanded
	details_toggle_button.text = "收起灵魂档案与转生功能" if details_expanded else "展开灵魂档案与轮回功能"

func _show_authenticated_workspace() -> void:
	for control in auth_controls:
		control.hide()
	for control in login_brand_controls:
		control.hide()
	if is_instance_valid(right_panel_control):
		right_panel_control.hide()
	account_label.text = "当前账号  ·  " + username_input.text.strip_edges()
	account_label.show()
	if is_instance_valid(details_toggle_button):
		details_toggle_button.hide()
	if is_instance_valid(details_container):
		details_container.hide()
	details_expanded = false

func _show_login_screen() -> void:
	_hide_auth_loading()
	if is_instance_valid(register_overlay):
		register_overlay.hide()
	if is_instance_valid(login_screen):
		login_screen.show()
	for control in auth_controls:
		control.show()
	for control in login_brand_controls:
		control.show()
	if is_instance_valid(right_panel_control):
		right_panel_control.show()
	if is_instance_valid(lobby_root):
		lobby_root.hide()
	account_label.hide()
	character_title_label.hide()
	character_input.hide()
	race_label_control.hide()
	race_select.hide()
	cultivation_preview.hide()
	world_label_control.hide()
	world_select.hide()
	action_button.hide()
	if is_instance_valid(details_toggle_button):
		details_toggle_button.hide()
	if is_instance_valid(details_container):
		details_container.hide()



func _build_lobby_ui() -> void:
	lobby_root = GAME_LOBBY_SCENE.instantiate() as Control
	if lobby_root == null:
		push_error("Failed to instantiate GameLobby scene.")
		return
	lobby_root.hide()
	add_child(lobby_root)
	var layout := lobby_root.call("build_shell") as VBoxContainer
	if layout == null:
		push_error("GameLobby scene failed to build its shell.")
		return

	var header := HBoxContainer.new()
	header.custom_minimum_size.y = 42
	layout.add_child(header)
	var heading_group := VBoxContainer.new()
	heading_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_group.add_theme_constant_override("separation", 1)
	header.add_child(heading_group)
	var heading := Label.new()
	heading.text = "洪荒 · 诸天轮回"
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color("#f0dfbd"))
	heading_group.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "角色档案  /  踏入诸天之前"
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", Color("#8497b2"))
	heading_group.add_child(subtitle)
	var header_actions := HBoxContainer.new()
	header_actions.add_theme_constant_override("separation", 8)
	header.add_child(header_actions)
	lobby_account_label = Label.new()
	lobby_account_label.text = "账号："
	lobby_account_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lobby_account_label.add_theme_color_override("font_color", Color("#c5a76d"))
	header_actions.add_child(lobby_account_label)
	lobby_switch_account_button = Button.new()
	lobby_switch_account_button.text = "切换账号"
	lobby_switch_account_button.pressed.connect(_on_switch_account_pressed)
	lobby_root.call("style_button", lobby_switch_account_button, false)
	header_actions.add_child(lobby_switch_account_button)
	lobby_exit_button = Button.new()
	lobby_exit_button.text = "退出游戏"
	lobby_exit_button.pressed.connect(_on_exit_game_pressed)
	lobby_root.call("style_button", lobby_exit_button, false)
	header_actions.add_child(lobby_exit_button)
	layout.add_child(HSeparator.new())

	var body := BoxContainer.new()
	body.vertical = get_viewport_rect().size.x < 980.0
	lobby_body_container = body
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	layout.add_child(body)
	get_viewport().size_changed.connect(_on_lobby_viewport_resized)

	var preview_panel := PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(320, 0)
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_stretch_ratio = 0.92
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color("#0b1423")
	preview_style.border_color = Color("#293b55")
	preview_style.set_border_width_all(1)
	preview_style.set_corner_radius_all(10)
	preview_panel.add_theme_stylebox_override("panel", preview_style)
	body.add_child(preview_panel)
	var preview_column := VBoxContainer.new()
	preview_column.add_theme_constant_override("separation", 8)
	preview_panel.add_child(preview_column)
	var preview_title := Label.new()
	preview_title.text = "角色形象"
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title.add_theme_font_size_override("font_size", 16)
	preview_title.add_theme_color_override("font_color", Color("#d8bd83"))
	preview_column.add_child(preview_title)
	var preview_container := SubViewportContainer.new()
	preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_container.stretch = true
	preview_container.mouse_filter = Control.MOUSE_FILTER_STOP
	preview_column.add_child(preview_container)
	var preview_viewport := SubViewport.new()
	preview_viewport.size = Vector2i(560, 680)
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_viewport.transparent_bg = false
	preview_container.add_child(preview_viewport)
	lobby_preview_root = Node3D.new()
	lobby_preview_root.name = "CharacterPreview"
	lobby_preview_root.set_script(HHCharacterPreviewController)
	preview_viewport.add_child(lobby_preview_root)
	preview_container.gui_input.connect(Callable(lobby_preview_root, "handle_gui_input"))
	var preview_world := WorldEnvironment.new()
	var preview_environment := Environment.new()
	preview_environment.background_mode = Environment.BG_COLOR
	preview_environment.background_color = Color("#0b1423")
	preview_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	preview_environment.ambient_light_color = Color("#9aabc4")
	preview_environment.ambient_light_energy = 0.78
	preview_world.environment = preview_environment
	lobby_preview_root.add_child(preview_world)
	var preview_camera := Camera3D.new()
	preview_camera.name = "PreviewCamera"
	preview_camera.position = Vector3(0.0, 1.48, 4.7)
	preview_camera.look_at_from_position(preview_camera.position, Vector3(0.0, 1.12, 0.0), Vector3.UP)
	preview_camera.current = true
	lobby_preview_root.add_child(preview_camera)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-28.0, -32.0, 0.0)
	key_light.light_energy = 1.4
	lobby_preview_root.add_child(key_light)
	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-1.6, 2.2, -1.0)
	rim_light.light_color = Color("#4b9acb")
	rim_light.light_energy = 1.8
	rim_light.omni_range = 5.0
	lobby_preview_root.add_child(rim_light)
	_build_lobby_preview_model()
	var preview_hint := Label.new()
	preview_hint.text = "拖动旋转 · 滚轮缩放 · 右键复位 · 自动待机展示"
	preview_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_hint.add_theme_font_size_override("font_size", 11)
	preview_hint.add_theme_color_override("font_color", Color("#8497b2"))
	preview_column.add_child(preview_hint)

	var info_panel := PanelContainer.new()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_stretch_ratio = 1.25
	info_panel.custom_minimum_size.x = 0
	var info_style := StyleBoxFlat.new()
	info_style.bg_color = Color("#151f30")
	info_style.set_corner_radius_all(10)
	info_panel.add_theme_stylebox_override("panel", info_style)
	body.add_child(info_panel)
	lobby_tabs = TabContainer.new()
	lobby_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lobby_tabs.add_theme_constant_override("side_margin", 8)
	info_panel.add_child(lobby_tabs)

	var destiny_scroll := ScrollContainer.new()
	destiny_scroll.name = "此时命格"
	destiny_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destiny_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	destiny_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lobby_tabs.add_child(destiny_scroll)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 10)
	destiny_scroll.add_child(info)

	var soul_scroll := ScrollContainer.new()
	soul_scroll.name = "灵魂档案"
	soul_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	soul_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	soul_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lobby_tabs.add_child(soul_scroll)
	var soul_content := VBoxContainer.new()
	soul_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	soul_content.add_theme_constant_override("separation", 8)
	soul_scroll.add_child(soul_content)
	lobby_details_host = soul_content

	var attributes_scroll := ScrollContainer.new()
	attributes_scroll.name = "属性与状态"
	attributes_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attributes_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	attributes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lobby_tabs.add_child(attributes_scroll)
	var attributes_content := VBoxContainer.new()
	attributes_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attributes_content.add_theme_constant_override("separation", 10)
	attributes_scroll.add_child(attributes_content)

	var equipment_scroll_page := ScrollContainer.new()
	equipment_scroll_page.name = "装备管理"
	equipment_scroll_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_scroll_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	equipment_scroll_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lobby_tabs.add_child(equipment_scroll_page)
	var equipment_content := VBoxContainer.new()
	equipment_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_content.add_theme_constant_override("separation", 8)
	equipment_scroll_page.add_child(equipment_content)
	var section := Label.new()
	section.text = "此世命格"
	section.add_theme_color_override("font_color", Color("#c5a76d"))
	section.add_theme_font_size_override("font_size", 13)
	info.add_child(section)
	lobby_name_label = Label.new()
	lobby_name_label.text = "尚未创建角色"
	lobby_name_label.add_theme_font_size_override("font_size", 28)
	lobby_name_label.add_theme_color_override("font_color", Color("#f0dfbd"))
	info.add_child(lobby_name_label)
	lobby_race_label = Label.new()
	lobby_race_label.text = "种族：待定"
	info.add_child(lobby_race_label)
	lobby_realm_label = Label.new()
	lobby_realm_label.text = "修炼境界：待载入"
	info.add_child(lobby_realm_label)
	lobby_world_label = Label.new()
	lobby_world_label.text = "出生世界：待载入"
	lobby_world_label.add_theme_color_override("font_color", Color("#c5a76d"))
	info.add_child(lobby_world_label)
	lobby_level_label = Label.new()
	lobby_level_label.text = "等级：—"
	lobby_level_label.add_theme_color_override("font_color", Color("#e4d2ad"))
	info.add_child(lobby_level_label)
	lobby_progress_label = Label.new()
	lobby_progress_label.text = "经验：—  ·  修为：—"
	lobby_progress_label.add_theme_font_size_override("font_size", 12)
	lobby_progress_label.add_theme_color_override("font_color", Color("#9eafc5"))
	info.add_child(lobby_progress_label)
	lobby_cultivation_label = Label.new()
	lobby_cultivation_label.text = "境界修炼进度：等待载入"
	lobby_cultivation_label.add_theme_font_size_override("font_size", 12)
	lobby_cultivation_label.add_theme_color_override("font_color", Color("#c5a76d"))
	info.add_child(lobby_cultivation_label)
	lobby_cultivation_bar = ProgressBar.new()
	lobby_cultivation_bar.custom_minimum_size = Vector2(0, 14)
	lobby_cultivation_bar.min_value = 0
	lobby_cultivation_bar.max_value = 100
	lobby_cultivation_bar.value = 0
	lobby_cultivation_bar.show_percentage = false
	info.add_child(lobby_cultivation_bar)
	lobby_points_label = Label.new()
	lobby_points_label.text = "可分配属性点：—"
	lobby_points_label.add_theme_font_size_override("font_size", 12)
	lobby_points_label.add_theme_color_override("font_color", Color("#9ed6b1"))
	info.add_child(lobby_points_label)
	var stats_heading := Label.new()
	stats_heading.text = "基础属性"
	stats_heading.add_theme_color_override("font_color", Color("#c5a76d"))
	info.add_child(stats_heading)
	lobby_stats_grid = GridContainer.new()
	lobby_stats_grid.columns = 3
	lobby_stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_stats_grid.add_theme_constant_override("h_separation", 8)
	lobby_stats_grid.add_theme_constant_override("v_separation", 8)
	info.add_child(lobby_stats_grid)
	lobby_status_label = Label.new()
	lobby_status_label.text = "角色资料已准备就绪。"
	lobby_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_status_label.add_theme_color_override("font_color", Color("#aab6cc"))
	info.add_child(lobby_status_label)
	lobby_equipment_status_label = Label.new()
	lobby_equipment_status_label.text = "装备外观：正在读取……"
	lobby_equipment_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_status_label.add_theme_color_override("font_color", Color("#aab6cc"))
	info.add_child(lobby_status_label)

	# Split character identity and combat attributes into dedicated tabs.
	for control in [lobby_level_label, lobby_progress_label, lobby_cultivation_label, lobby_cultivation_bar, lobby_points_label, stats_heading, lobby_stats_grid]:
		info.remove_child(control)
		attributes_content.add_child(control)
	lobby_equipment_status_label = Label.new()
	lobby_equipment_status_label.text = "装备外观：正在读取……"
	lobby_equipment_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_equipment_status_label.add_theme_color_override("font_color", Color("#c5a76d"))
	equipment_content.add_child(lobby_equipment_status_label)

	if is_instance_valid(details_toggle_button):
		if details_toggle_button.get_parent() != null:
			details_toggle_button.get_parent().remove_child(details_toggle_button)
		soul_content.add_child(details_toggle_button)
		details_toggle_button.hide()
	if is_instance_valid(details_container):
		if details_container.get_parent() != null:
			details_container.get_parent().remove_child(details_container)
		soul_content.add_child(details_container)
		details_container.show()

	layout.add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 52
	footer.add_theme_constant_override("separation", 10)
	layout.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	lobby_enter_button = Button.new()
	lobby_enter_button.text = "进入游戏"
	lobby_enter_button.custom_minimum_size = Vector2(220, 48)
	lobby_enter_button.pressed.connect(_on_create_character_pressed)
	lobby_root.call("style_button", lobby_enter_button, true)
	footer.add_child(lobby_enter_button)

	lobby_equipment_panel = PanelContainer.new()
	lobby_equipment_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_equipment_panel.custom_minimum_size.y = 0
	equipment_content.add_child(lobby_equipment_panel)
	var equipment_scroll := ScrollContainer.new()
	equipment_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	equipment_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lobby_equipment_panel.add_child(equipment_scroll)
	lobby_equipment_list = VBoxContainer.new()
	lobby_equipment_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_scroll.add_child(lobby_equipment_list)


	_build_lobby_loading_overlay()
	exit_game_dialog = ConfirmationDialog.new()
	exit_game_dialog.title = "退出洪荒世界"
	exit_game_dialog.dialog_text = "确定退出游戏并返回桌面吗？"
	exit_game_dialog.confirmed.connect(func(): get_tree().quit())
	lobby_root.add_child(exit_game_dialog)

func _on_lobby_viewport_resized() -> void:
	if not is_instance_valid(lobby_body_container) or lobby_body_container.get_child_count() < 1:
		return
	var compact := get_viewport_rect().size.x < 980.0
	lobby_body_container.vertical = compact
	var preview_panel := lobby_body_container.get_child(0) as Control
	if is_instance_valid(preview_panel):
		preview_panel.custom_minimum_size = Vector2(0, 320) if compact else Vector2(320, 0)





func _build_lobby_preview_model() -> void:
	HHCharacterPreviewPresenter.build(
		lobby_preview_root,
		current_character,
		lobby_equipment,
		lobby_preview_equipment_item,
		HHLobbyEquipmentPresenter
	)

func _preview_lobby_equipment(item: Dictionary) -> void:
	var slot := str(item.get("equipment_slot", item.get("slot", "")))
	if slot.is_empty():
		lobby_equipment_status_label.text = "该装备缺少部位信息，无法试穿。"
		return
	lobby_preview_equipment_item = item.duplicate(true)
	lobby_preview_equipment_item["equipment_slot"] = slot
	lobby_selected_equipment = item.duplicate(true)
	_build_lobby_preview_model()
	lobby_equipment_status_label.text = "试穿预览中：" + str(item.get("name", "未知装备")) + "。仅改变大厅外观，不会穿戴或修改属性。"
	_render_lobby_equipment_manager()

func _clear_lobby_equipment_preview() -> void:
	var previewed_item_id := str(lobby_preview_equipment_item.get("item_id", ""))
	lobby_preview_equipment_item.clear()
	if not lobby_selected_equipment.is_empty() and str(lobby_selected_equipment.get("item_id", "")) == previewed_item_id:
		lobby_selected_equipment.clear()
	_build_lobby_preview_model()
	lobby_equipment_status_label.text = "已退出试穿预览，恢复当前实际穿戴外观。"
	_render_lobby_equipment_manager()

func _toggle_lobby_equipment_panel() -> void:
	if not is_instance_valid(lobby_equipment_panel):
		return
	if is_instance_valid(lobby_tabs):
		lobby_tabs.current_tab = 3
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/inventory", {}, true, "lobby_inventory")
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/equipment", {}, true, "lobby_equipment")

func _render_lobby_equipment_manager() -> void:
	if not is_instance_valid(lobby_equipment_list):
		return
	for child in lobby_equipment_list.get_children():
		child.queue_free()
	var heading_row := HBoxContainer.new()
	lobby_equipment_list.add_child(heading_row)
	var heading := Label.new()
	heading.text = "装备与背包 · 更换装备需要先退出当前世界"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_color", Color("#d8bd83"))
	heading_row.add_child(heading)
	if not lobby_preview_equipment_item.is_empty():
		var clear_preview_button := Button.new()
		clear_preview_button.text = "退出试穿"
		clear_preview_button.pressed.connect(_clear_lobby_equipment_preview)
		heading_row.add_child(clear_preview_button)
		var preview_note := Label.new()
		preview_note.text = "当前试穿：" + str(lobby_preview_equipment_item.get("name", "未知装备"))
		preview_note.add_theme_color_override("font_color", Color("#9ed6b1"))
		lobby_equipment_list.add_child(preview_note)
	var slot_names := {"weapon": "武器", "head": "头饰", "chest": "护甲", "legs": "护腿", "boots": "靴子", "accessory": "饰品"}
	var equipped_by_slot := {}
	for value in lobby_equipment:
		if value is Dictionary:
			var item: Dictionary = value
			equipped_by_slot[str(item.get("slot", ""))] = item
	var slots_grid := GridContainer.new()
	slots_grid.columns = 2
	slots_grid.add_theme_constant_override("h_separation", 8)
	slots_grid.add_theme_constant_override("v_separation", 8)
	lobby_equipment_list.add_child(slots_grid)
	for slot in ["weapon", "head", "chest", "legs", "boots", "accessory"]:
		var equipped: Dictionary = equipped_by_slot.get(slot, {})
		var slot_card := PanelContainer.new()
		slot_card.custom_minimum_size = Vector2(220, 82)
		slots_grid.add_child(slot_card)
		var card_content := VBoxContainer.new()
		card_content.add_theme_constant_override("separation", 3)
		slot_card.add_child(card_content)
		var slot_title := Label.new()
		slot_title.text = str(slot_names[slot])
		slot_title.add_theme_font_size_override("font_size", 11)
		slot_title.add_theme_color_override("font_color", Color("#9eafc5"))
		card_content.add_child(slot_title)
		var item_name := Label.new()
		item_name.text = str(equipped.get("name", "尚未装备")) + "  ·  " + HHLobbyEquipmentPresenter.quality_name(int(equipped.get("quality", 0))) if not equipped.is_empty() else "尚未装备"
		item_name.add_theme_font_size_override("font_size", 14)
		item_name.add_theme_color_override("font_color", HHLobbyEquipmentPresenter.quality_color(int(equipped.get("quality", 0))) if not equipped.is_empty() else Color("#748196"))
		item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_content.add_child(item_name)
		var detail_row := HBoxContainer.new()
		card_content.add_child(detail_row)
		var detail_label := Label.new()
		detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_label.add_theme_font_size_override("font_size", 10)
		detail_label.add_theme_color_override("font_color", Color("#9ed6b1"))
		detail_label.text = HHLobbyEquipmentPresenter.format_stat_summary(equipped.get("base_stats", {})) if not equipped.is_empty() else "等待装备"
		detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_row.add_child(detail_label)
		if not equipped.is_empty():
			var detail_button := Button.new()
			detail_button.text = "详情"
			detail_button.disabled = lobby_equipment_busy
			detail_button.pressed.connect(_show_lobby_equipment_detail.bind(equipped))
			detail_row.add_child(detail_button)
			var remove_button := Button.new()
			remove_button.text = "卸下"
			remove_button.disabled = lobby_equipment_busy
			remove_button.pressed.connect(_request_lobby_unequip.bind(slot))
			detail_row.add_child(remove_button)
	for set_line in _equipment_set_effect_lines(equipped_by_slot):
		var set_label := Label.new()
		set_label.text = set_line
		set_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		set_label.add_theme_color_override("font_color", Color("#d8bd83"))
		lobby_equipment_list.add_child(set_label)
	var divider := HSeparator.new()
	lobby_equipment_list.add_child(divider)
	var inventory_heading := Label.new()
	inventory_heading.text = "背包装备"
	lobby_equipment_list.add_child(inventory_heading)
	var found := false
	for value in lobby_inventory:
		if not (value is Dictionary):
			continue
		var item: Dictionary = value
		if str(item.get("item_type", "")) != "equipment":
			continue
		found = true
		var item_row := HBoxContainer.new()
		lobby_equipment_list.add_child(item_row)
		var item_label := Label.new()
		item_label.text = str(item.get("name", "未知装备")) + " ×" + str(item.get("quantity", 1)) + "  " + str(slot_names.get(str(item.get("equipment_slot", "")), "装备"))
		item_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_row.add_child(item_label)
		var detail_button := Button.new()
		detail_button.text = "详情"
		detail_button.disabled = lobby_equipment_busy
		detail_button.pressed.connect(_show_lobby_equipment_detail.bind(item))
		item_row.add_child(detail_button)
		var preview_button := Button.new()
		preview_button.text = "试穿" if str(item.get("item_id", "")) != str(lobby_preview_equipment_item.get("item_id", "")) else "预览中"
		preview_button.disabled = lobby_equipment_busy or str(item.get("item_id", "")) == str(lobby_preview_equipment_item.get("item_id", ""))
		preview_button.pressed.connect(_preview_lobby_equipment.bind(item))
		item_row.add_child(preview_button)
		var compare_button := Button.new()
		compare_button.text = "属性对比"
		compare_button.disabled = lobby_equipment_busy
		compare_button.pressed.connect(_select_lobby_equipment.bind(str(item.get("item_id", ""))))
		item_row.add_child(compare_button)
	if not found:
		var empty := Label.new()
		empty.text = "背包中暂无可穿戴装备。"
		lobby_equipment_list.add_child(empty)
	_render_lobby_equipment_comparison(equipped_by_slot)
	_render_lobby_equipment_detail()

func _show_lobby_equipment_detail(item: Dictionary) -> void:
	lobby_equipment_detail = item.duplicate(true)
	_render_lobby_equipment_manager()

func _render_lobby_equipment_detail() -> void:
	if lobby_equipment_detail.is_empty():
		return
	lobby_equipment_list.add_child(HSeparator.new())
	var title := Label.new()
	title.text = "装备详情"
	title.add_theme_color_override("font_color", Color("#d8bd83"))
	title.add_theme_font_size_override("font_size", 16)
	lobby_equipment_list.add_child(title)
	var item_name := Label.new()
	item_name.text = str(lobby_equipment_detail.get("name", "未知装备")) + " · " + HHLobbyEquipmentPresenter.quality_name(int(lobby_equipment_detail.get("quality", 0)))
	item_name.add_theme_color_override("font_color", HHLobbyEquipmentPresenter.quality_color(int(lobby_equipment_detail.get("quality", 0))))
	item_name.add_theme_font_size_override("font_size", 15)
	lobby_equipment_list.add_child(item_name)
	var slot_names := {"weapon": "武器", "head": "头饰", "chest": "护甲", "legs": "护腿", "boots": "靴子", "accessory": "饰品"}
	var slot := str(lobby_equipment_detail.get("slot", lobby_equipment_detail.get("equipment_slot", "")))
	var meta := Label.new()
	meta.text = "部位：" + str(slot_names.get(slot, "装备")) + "    图标标识：" + str(lobby_equipment_detail.get("icon_key", "未配置"))
	meta.add_theme_color_override("font_color", Color("#9eafc5"))
	lobby_equipment_list.add_child(meta)
	var description := Label.new()
	var description_text := str(lobby_equipment_detail.get("description", "")).strip_edges()
	description.text = description_text if not description_text.is_empty() else "暂无装备描述。"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", Color("#c2ccda"))
	lobby_equipment_list.add_child(description)
	var stats_title := Label.new()
	stats_title.text = "完整属性"
	stats_title.add_theme_color_override("font_color", Color("#d8bd83"))
	lobby_equipment_list.add_child(stats_title)
	var stats: Variant = lobby_equipment_detail.get("base_stats", {})
	if stats is Dictionary and not stats.is_empty():
		var keys: Array = stats.keys()
		keys.sort()
		for key_variant in keys:
			var key := str(key_variant)
			var value := int(stats[key_variant])
			var stat_line := Label.new()
			var prefix := "+" if value > 0 else ""
			stat_line.text = HHLobbyEquipmentPresenter.stat_display_name(key) + "：" + prefix + str(value)
			stat_line.add_theme_color_override("font_color", Color("#77c99a") if value > 0 else (Color("#e07878") if value < 0 else Color("#aeb8c8")))
			lobby_equipment_list.add_child(stat_line)
	else:
		var empty_stats := Label.new()
		empty_stats.text = "此装备没有配置数值属性。"
		empty_stats.add_theme_color_override("font_color", Color("#9eafc5"))
		lobby_equipment_list.add_child(empty_stats)
	var close_button := Button.new()
	close_button.text = "收起详情"
	close_button.pressed.connect(_clear_lobby_equipment_detail)
	lobby_equipment_list.add_child(close_button)

func _clear_lobby_equipment_detail() -> void:
	lobby_equipment_detail = {}
	_render_lobby_equipment_manager()



func _select_lobby_equipment(item_id: String) -> void:
	if lobby_equipment_busy:
		return
	lobby_selected_equipment = {}
	for value in lobby_inventory:
		if value is Dictionary and str(value.get("item_id", "")) == item_id and str(value.get("item_type", "")) == "equipment":
			lobby_selected_equipment = value.duplicate(true)
			break
	_render_lobby_equipment_manager()

func _equipment_set_effect_lines(equipped_by_slot: Dictionary) -> Array[String]:
	var set_counts: Dictionary = {}
	var set_metadata: Dictionary = {}
	for value in equipped_by_slot.values():
		if not (value is Dictionary):
			continue
		var item: Dictionary = value
		var set_id := str(item.get("set_id", ""))
		if set_id.is_empty():
			continue
		set_counts[set_id] = int(set_counts.get(set_id, 0)) + 1
		set_metadata[set_id] = item
	var result: Array[String] = []
	for set_id_variant in set_counts.keys():
		var set_id := str(set_id_variant)
		var item: Dictionary = set_metadata[set_id]
		var set_name := str(item.get("set_name", set_id))
		var piece_count := int(set_counts[set_id])
		var tiers: Dictionary = item.get("set_bonus_tiers", {}) if item.get("set_bonus_tiers", {}) is Dictionary else {}
		var tier_keys: Array[int] = []
		for tier_key in tiers.keys():
			var required_pieces := int(tier_key)
			if required_pieces > 0:
				tier_keys.append(required_pieces)
		tier_keys.sort()
		var active_parts: Array[String] = []
		for required_pieces in tier_keys:
			if piece_count < required_pieces:
				continue
			var stats: Dictionary = tiers.get(str(required_pieces), {}) if tiers.get(str(required_pieces), {}) is Dictionary else {}
			active_parts.append(str(required_pieces) + "件：" + HHLobbyEquipmentPresenter.format_stat_summary(stats))
		var next_tier := 0
		for required_pieces in tier_keys:
			if piece_count < required_pieces:
				next_tier = required_pieces
				break
		var progress_text := set_name + " · " + str(piece_count) + "件"
		if next_tier > 0:
			progress_text += " · 再需 " + str(next_tier - piece_count) + "件激活下一档"
		if active_parts.is_empty():
			result.append(progress_text + " · 尚未激活套装效果")
		else:
			result.append(progress_text + " · " + "；".join(PackedStringArray(active_parts)))
	return result

func _render_lobby_equipment_comparison(equipped_by_slot: Dictionary) -> void:
	if lobby_selected_equipment.is_empty():
		return
	var candidate := lobby_selected_equipment
	var slot := str(candidate.get("equipment_slot", ""))
	var slot_names := {"weapon": "武器", "head": "头饰", "chest": "护甲", "legs": "护腿", "boots": "靴子", "accessory": "饰品"}
	var current: Dictionary = equipped_by_slot.get(slot, {})
	lobby_equipment_list.add_child(HSeparator.new())
	var title := Label.new()
	title.text = "装备属性对比 · " + str(slot_names.get(slot, "装备"))
	title.add_theme_color_override("font_color", Color("#d8bd83"))
	lobby_equipment_list.add_child(title)
	var names := Label.new()
	names.text = "当前：" + str(current.get("name", "未装备")) + "    →    候选：" + str(candidate.get("name", "未知装备"))
	names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_equipment_list.add_child(names)
	var preview_state := Label.new()
	var is_previewing := not lobby_preview_equipment_item.is_empty() and str(lobby_preview_equipment_item.get("item_id", "")) == str(candidate.get("item_id", ""))
	preview_state.text = "3D 外观：正在试穿此装备 · 属性数据仅作比较" if is_previewing else "3D 外观：当前角色实际穿戴 · 尚未试穿候选装备"
	preview_state.add_theme_color_override("font_color", Color("#9ed6b1") if is_previewing else Color("#9eafc5"))
	lobby_equipment_list.add_child(preview_state)
	var current_stats: Dictionary = current.get("base_stats", {}) if current.get("base_stats", {}) is Dictionary else {}
	var candidate_stats: Dictionary = candidate.get("base_stats", {}) if candidate.get("base_stats", {}) is Dictionary else {}
	var stat_keys: Array = []
	for key in current_stats.keys():
		stat_keys.append(str(key))
	for key in candidate_stats.keys():
		if not stat_keys.has(str(key)):
			stat_keys.append(str(key))
	stat_keys.sort()
	if stat_keys.is_empty():
		var no_stats := Label.new()
		no_stats.text = "暂无属性数据，无法计算数值差异。"
		no_stats.add_theme_color_override("font_color", Color("#aeb8c8"))
		lobby_equipment_list.add_child(no_stats)
	else:
		for key in stat_keys:
			var old_value := int(current_stats.get(key, 0))
			var new_value := int(candidate_stats.get(key, 0))
			var delta := new_value - old_value
			var line := Label.new()
			var delta_text := "持平" if delta == 0 else ("+" + str(delta) if delta > 0 else str(delta))
			line.text = HHLobbyEquipmentPresenter.stat_display_name(key) + "： " + str(old_value) + "  →  " + str(new_value) + "    (" + delta_text + ")"
			line.add_theme_color_override("font_color", Color("#55c98a") if delta > 0 else (Color("#e07878") if delta < 0 else Color("#aeb8c8")))
			lobby_equipment_list.add_child(line)
	var current_set_lines := _equipment_set_effect_lines(equipped_by_slot)
	var after_equipment := equipped_by_slot.duplicate(true)
	after_equipment[slot] = candidate
	var preview_set_lines := _equipment_set_effect_lines(after_equipment)
	var set_heading := Label.new()
	set_heading.text = "套装效果预览"
	set_heading.add_theme_color_override("font_color", Color("#d8bd83"))
	lobby_equipment_list.add_child(set_heading)
	var set_lines := Label.new()
	set_lines.text = "当前：\n" + ("\n".join(PackedStringArray(current_set_lines)) if not current_set_lines.is_empty() else "暂无已激活套装效果") + "\n试穿后：\n" + ("\n".join(PackedStringArray(preview_set_lines)) if not preview_set_lines.is_empty() else "暂无已激活套装效果")
	set_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_lines.add_theme_color_override("font_color", Color("#9ed6b1"))
	lobby_equipment_list.add_child(set_lines)
	var actions := HBoxContainer.new()
	lobby_equipment_list.add_child(actions)
	var confirm_button := Button.new()
	confirm_button.text = "确认穿戴（将正式更换装备）"
	confirm_button.disabled = lobby_equipment_busy
	confirm_button.pressed.connect(_request_lobby_equip.bind(str(candidate.get("item_id", "")), slot))
	actions.add_child(confirm_button)
	var cancel_button := Button.new()
	cancel_button.text = "取消对比"
	cancel_button.disabled = lobby_equipment_busy
	cancel_button.pressed.connect(_clear_lobby_equipment_selection)
	actions.add_child(cancel_button)

func _clear_lobby_equipment_selection() -> void:
	lobby_selected_equipment = {}
	_render_lobby_equipment_manager()

func _request_lobby_equip(item_id: String, slot: String) -> void:
	if lobby_equipment_busy or item_id.is_empty() or slot.is_empty():
		return
	lobby_equipment_busy = true
	lobby_selected_equipment = {}
	lobby_equipment_detail = {}
	lobby_equipment_status_label.text = "正在穿戴装备……"
	_render_lobby_equipment_manager()
	_enqueue(HTTPClient.METHOD_POST, "/api/v1/characters/current/equipment/equip", {"item_id": item_id, "slot": slot}, true, "lobby_equip_action")

func _request_lobby_unequip(slot: String) -> void:
	if lobby_equipment_busy or slot.is_empty():
		return
	lobby_equipment_busy = true
	lobby_selected_equipment = {}
	lobby_equipment_detail = {}
	lobby_equipment_status_label.text = "正在卸下装备……"
	_render_lobby_equipment_manager()
	_enqueue(HTTPClient.METHOD_POST, "/api/v1/characters/current/equipment/unequip", {"slot": slot}, true, "lobby_unequip_action")





func _format_lobby_equipment_summary() -> String:
	if lobby_equipment.is_empty():
		return "装备外观：当前未穿戴装备"
	var slot_names := {"weapon": "武器", "head": "头饰", "chest": "护甲", "legs": "护腿", "boots": "靴子", "accessory": "饰品"}
	var names := PackedStringArray()
	for item_variant in lobby_equipment:
		if item_variant is Dictionary:
			var item: Dictionary = item_variant
			names.append(str(slot_names.get(str(item.get("slot", "")), "装备")) + "·" + str(item.get("name", "未知")))
	return "已穿戴：" + " / ".join(names)


func _toggle_lobby_details() -> void:
	if is_instance_valid(lobby_tabs):
		lobby_tabs.current_tab = 1

func _show_character_lobby() -> void:
	if not is_instance_valid(lobby_root):
		return
	if is_instance_valid(lobby_body_container):
		lobby_body_container.show()
	for control in auth_controls:
		control.hide()
	for control in login_brand_controls:
		control.hide()
	if is_instance_valid(right_panel_control):
		right_panel_control.hide()
	account_label.hide()
	character_title_label.hide()
	character_input.hide()
	race_label_control.hide()
	race_select.hide()
	cultivation_preview.hide()
	world_label_control.hide()
	world_select.hide()
	action_button.hide()
	details_toggle_button.hide()
	details_container.show()
	HHLobbyCharacterSelectPresenter.render_summary({
		"name": lobby_name_label,
		"race": lobby_race_label,
		"realm": lobby_realm_label,
		"world": lobby_world_label,
		"level": lobby_level_label,
		"progress": lobby_progress_label,
		"points": lobby_points_label
	}, current_character, cultivation_races, worlds, character_input.text.strip_edges())
	_build_lobby_preview_model()
	var progression_data: Dictionary = current_character.get("progression", {})
	_render_lobby_cultivation_progress(progression_data)
	lobby_points_label.text = "可分配属性点：" + str(int(progression_data.get("unspent_attribute_points", 0)))
	_render_lobby_character_stats(current_character.get("attributes", {}))
	lobby_status_label.text = "登录成功，角色资料已载入。准备好后点击「进入游戏」。"
	lobby_equipment = []
	lobby_inventory = []
	lobby_preview_equipment_item.clear()
	lobby_equipment_status_label.text = "装备外观：正在读取当前穿戴……"
	lobby_enter_button.disabled = false
	if is_instance_valid(login_screen):
		login_screen.hide()
	lobby_root.show()
	lobby_account_label.text = "账号：" + username_input.text.strip_edges()
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/equipment", {}, true, "lobby_equipment")
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/inventory", {}, true, "lobby_inventory")

func _render_lobby_cultivation_progress(progression: Dictionary) -> void:
	if not is_instance_valid(lobby_cultivation_bar) or not is_instance_valid(lobby_cultivation_label):
		return
	var cultivation := int(progression.get("cultivation", 0))
	var next_stage_value: Variant = progression.get("required_for_next_stage", null)
	var next_realm_value: Variant = progression.get("required_for_next_realm", null)
	var target := 0
	var target_name := ""
	if next_stage_value != null and int(next_stage_value) > 0:
		target = int(next_stage_value)
		target_name = "下一境界阶段"
	elif next_realm_value != null and int(next_realm_value) > 0:
		target = int(next_realm_value)
		target_name = "下一修炼境界"
	if target <= 0:
		lobby_cultivation_label.text = "境界修炼进度：当前境界已达最高阶段"
		lobby_cultivation_bar.max_value = 100
		lobby_cultivation_bar.value = 100
		return
	var ratio := clampf(float(cultivation) / float(target), 0.0, 1.0)
	lobby_cultivation_bar.max_value = 100
	lobby_cultivation_bar.value = ratio * 100.0
	var remaining := maxi(0, target - cultivation)
	lobby_cultivation_label.text = target_name + "：" + _lobby_number_text(cultivation) + " / " + _lobby_number_text(target) + "（还需 " + _lobby_number_text(remaining) + "）"

func _lobby_number_text(value: Variant) -> String:
	if value is float:
		return str(int(value))
	if value is int:
		return str(value)
	return str(value)

func _render_lobby_character_stats(raw_attributes: Variant) -> void:
	if not is_instance_valid(lobby_stats_grid):
		return
	for child in lobby_stats_grid.get_children():
		child.queue_free()
	var attributes: Dictionary = raw_attributes if raw_attributes is Dictionary else {}
	var cards := [
		{"key": "health", "label": "生命", "suffix": ""},
		{"key": "mana", "label": "灵力", "suffix": ""},
		{"key": "attack", "label": "攻击", "suffix": ""},
		{"key": "defense", "label": "防御", "suffix": ""},
		{"key": "strength", "label": "力量", "suffix": ""},
		{"key": "constitution", "label": "体质", "suffix": ""},
		{"key": "agility", "label": "敏捷", "suffix": ""},
		{"key": "spirit", "label": "灵识", "suffix": ""},
		{"key": "vitality", "label": "气血", "suffix": ""}
	]
	for card in cards:
		var key := str(card["key"])
		var value_text := "—"
		if attributes.has(key):
			value_text = _lobby_number_text(attributes[key])
		if key == "health" and attributes.has("max_health"):
			value_text += " / " + _lobby_number_text(attributes["max_health"])
		elif key == "mana" and attributes.has("max_mana"):
			value_text += " / " + _lobby_number_text(attributes["max_mana"])
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(92, 48)
		lobby_stats_grid.add_child(tile)
		var content := VBoxContainer.new()
		content.add_theme_constant_override("separation", 1)
		tile.add_child(content)
		var name_label := Label.new()
		name_label.text = str(card["label"])
		name_label.add_theme_font_size_override("font_size", 11)
		name_label.add_theme_color_override("font_color", Color("#9eafc5"))
		content.add_child(name_label)
		var value_label := Label.new()
		value_label.text = value_text
		value_label.add_theme_font_size_override("font_size", 16)
		value_label.add_theme_color_override("font_color", Color("#e7d4ae"))
		content.add_child(value_label)
		var equipment_bonus := _lobby_equipment_bonus_for(key) if key != "health" and key != "mana" else 0
		if equipment_bonus != 0:
			var bonus_label := Label.new()
			bonus_label.text = "基础 " + _lobby_number_text(attributes.get(key, 0)) + "  ·  装备 +" + _lobby_number_text(equipment_bonus)
			bonus_label.add_theme_font_size_override("font_size", 10)
			bonus_label.add_theme_color_override("font_color", Color("#77c99a"))
			content.add_child(bonus_label)
		elif key == "health" or key == "mana":
			var max_key := "max_health" if key == "health" else "max_mana"
			var max_bonus := _lobby_equipment_bonus_for(max_key)
			if max_bonus != 0:
				var bonus_label := Label.new()
				bonus_label.text = "装备上限 +" + _lobby_number_text(max_bonus)
				bonus_label.add_theme_font_size_override("font_size", 10)
				bonus_label.add_theme_color_override("font_color", Color("#77c99a"))
				content.add_child(bonus_label)

func _lobby_equipment_bonus_for(stat_key: String) -> int:
	var total := 0
	for item in lobby_equipment:
		if not (item is Dictionary):
			continue
		var stats: Variant = item.get("base_stats", {})
		if stats is Dictionary:
			total += int(stats.get(stat_key, 0))
	return total

func _request_soul_fate() -> void:
	if access_token.is_empty():
		soul_fate_status.text = "请先登录后查看因果簿。"
		return
	soul_fate_status.text = "正在读取功德、业力与因果记录……"
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/souls/current/fate", {}, true, "soul_fate")


func _request_soul_memories() -> void:
	if access_token.is_empty():
		soul_memory_status.text = "请先登录后感知前世记忆。"
		return
	soul_memory_status.text = "正在感知灵魂深处的记忆……"
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/souls/current/memories", {}, true, "soul_memories")


func _request_life_history() -> void:
	if access_token.is_empty():
		life_history_status.text = "请先登录后查看历世档案。"
		return
	life_history_status.text = "正在读取灵魂历世记录……"
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/souls/current/lives", {}, true, "life_history")


func _render_reincarnation_routes() -> void:
	_update_reincarnation_route_description(0)

func _on_reincarnation_race_selected(index: int) -> void:
	if index < 0 or index >= reincarnation_race_select.item_count:
		return
	var race_id := str(reincarnation_race_select.get_item_metadata(index))
	reincarnation_routes.clear()
	reincarnation_submit_button.disabled = true
	reincarnation_route_description.text = "中心服正在根据当前种族、境界和已开放世界匹配出生地点……"
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/reincarnation-routes?race_id=" + race_id, {}, true, "reincarnation_routes")
	if access_token.is_empty():
		reincarnation_inheritance_label.text = "登录后可读取灵魂来世资质。"
	else:
		reincarnation_inheritance_label.text = "正在计算 " + race_id + " 种族的来世继承……"
		_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/reincarnation-preview?race_id=" + race_id, {}, true, "reincarnation_preview")

func _render_reincarnation_race_options(options: Array) -> void:
	reincarnation_race_options = options
	reincarnation_race_select.clear()
	var default_index := -1
	var current_race_index := -1
	var locked_lines := PackedStringArray()
	for option_value in options:
		if not (option_value is Dictionary):
			continue
		var option: Dictionary = option_value
		var available := bool(option.get("available", false))
		var race_name := str(option.get("race_name", option.get("race_id", "未知种族")))
		var access_tier := str(option.get("access_tier", "ordinary"))
		var display_name := race_name
		if access_tier == "advanced":
			display_name = "高级 · " + display_name
		if not available:
			display_name += "（未解锁）"
		reincarnation_race_select.add_item(display_name)
		var item_index := reincarnation_race_select.item_count - 1
		reincarnation_race_select.set_item_metadata(item_index, str(option.get("race_id", "")))
		reincarnation_race_select.set_item_disabled(item_index, not available)
		if bool(option.get("is_current", false)) and available:
			current_race_index = item_index
		if available and default_index < 0:
			default_index = item_index
		if not available:
			var requirements := PackedStringArray()
			var current_realm := int(option.get("current_soul_realm_order", 0))
			var min_realm := int(option.get("min_soul_realm_order", 0))
			var current_merit := int(option.get("current_merit", 0))
			var min_merit := int(option.get("min_merit", 0))
			var absorbed := int(option.get("current_absorbed_count", 0))
			var min_absorbed := int(option.get("min_absorbed_count", 0))
			if current_realm < min_realm:
				requirements.append("魂境 " + str(current_realm) + "/" + str(min_realm))
			if current_merit < min_merit:
				requirements.append("功德 " + str(current_merit) + "/" + str(min_merit))
			if absorbed < min_absorbed:
				requirements.append("魂质吞噬 " + str(absorbed) + "/" + str(min_absorbed))
			if not bool(option.get("trial_completed", false)):
				requirements.append("完成特殊机缘试炼")
			if bool(option.get("choice_required", false)):
				requirements.append("获得自主择族机缘")
			locked_lines.append(race_name + "：" + "、".join(requirements))
	if locked_lines.is_empty():
		reincarnation_race_unlock_label.text = "首次投胎可选择符合条件的种族；此后默认沿用前世种族。只有获得自主择族机缘，才能在下一次转生时改变种族。"
	else:
		reincarnation_race_unlock_label.text = "种族选择限制与解锁条件：\n" + "\n".join(locked_lines)
	if current_race_index >= 0:
		default_index = current_race_index
	if default_index >= 0:
		reincarnation_race_select.select(default_index)
		_on_reincarnation_race_selected(default_index)
	else:
		reincarnation_route_description.text = "当前没有已解锁且配置了出生地点的种族。请继续完成冥界历练。"

func _render_reincarnation_inheritance(inheritance: Dictionary) -> void:
	var growth_name := str(inheritance.get("source_growth_name", "初生魂团"))
	var growth_stage := int(inheritance.get("source_growth_stage", 1))
	var absorbed_count := int(inheritance.get("source_absorbed_count", 0))
	var dominant := str(inheritance.get("dominant_attribute", ""))
	var attribute_names := {
		"strength": "力量", "constitution": "体质", "agility": "敏捷",
		"spirit": "灵力", "vitality": "气血"
	}
	var applied_lines := PackedStringArray()
	for key in ["strength", "constitution", "agility", "spirit", "vitality"]:
		var bonus := int(inheritance.get("applied_" + key, 0))
		applied_lines.append(str(attribute_names[key]) + " +" + str(bonus))
	var summary := "【灵魂继承预览】吞噬 " + str(absorbed_count) + " 次 · " + growth_name + "（阶段 " + str(growth_stage) + "）"
	if not dominant.is_empty():
		summary += "\n主导魂质：" + str(attribute_names.get(dominant, dominant))
	summary += "\n出生五维：" + " / ".join(applied_lines)
	summary += "\n初始属性：力 " + str(inheritance.get("initial_strength", 5))
	summary += " · 体 " + str(inheritance.get("initial_constitution", 5))
	summary += " · 敏 " + str(inheritance.get("initial_agility", 5))
	summary += " · 灵 " + str(inheritance.get("initial_spirit", 5))
	summary += " · 血 " + str(inheritance.get("initial_vitality", 5))
	summary += "\n衍生：攻击 " + str(inheritance.get("initial_attack", 10))
	summary += " · 防御 " + str(inheritance.get("initial_defense", 5))
	summary += " · 生命 " + str(inheritance.get("initial_max_health", 100))
	summary += " · 灵力 " + str(inheritance.get("initial_max_mana", 50))
	summary += " · 移速 " + str(inheritance.get("initial_movement_speed", 5.0))
	reincarnation_inheritance_label.text = summary

func _update_reincarnation_route_description(_index: int) -> void:
	if reincarnation_route_description == null:
		return
	if reincarnation_routes.is_empty():
		reincarnation_route_description.text = "当前种族暂无已开放的出生地点。出生世界由中心服按世界开放等级自动匹配。"
		reincarnation_submit_button.disabled = true
		return
	var route_value: Variant = reincarnation_routes[0]
	if not (route_value is Dictionary):
		reincarnation_route_description.text = "出生地点数据格式异常，请重新查询。"
		reincarnation_submit_button.disabled = true
		return
	var route: Dictionary = route_value
	var selected_race_id := str(reincarnation_race_select.get_item_metadata(reincarnation_race_select.selected)) if reincarnation_race_select.item_count > 0 else ""
	var danger := int(route.get("danger_level", 1))
	var danger_text := "低" if danger <= 2 else ("中" if danger <= 4 else ("高" if danger <= 7 else "极高"))
	var tags_value: Variant = route.get("resource_tags", [])
	var tags: Array = tags_value if tags_value is Array else []
	var points_value: Variant = route.get("exploration_points", [])
	var points: Array = points_value if points_value is Array else []
	var affinity_value: Variant = route.get("race_affinity", {})
	var affinity: Dictionary = affinity_value if affinity_value is Dictionary else {}
	var race_note := "暂无该种族适应性资料。"
	if affinity.has(selected_race_id) and affinity[selected_race_id] is Dictionary:
		var race_data: Dictionary = affinity[selected_race_id]
		race_note = str(race_data.get("rating", "未知")) + " · " + str(race_data.get("description", ""))
	var description_lines := PackedStringArray()
	description_lines.append("系统匹配世界：" + str(route.get("world_name", route.get("world_id", "未知世界"))))
	description_lines.append("出生区域：" + str(route.get("region_name", "未知区域")) + " · 危险等级：" + danger_text + "（" + str(danger) + "/10）")
	description_lines.append(str(route.get("description", "")))
	description_lines.append("区域概况：" + str(route.get("region_description", "")))
	description_lines.append("资源：" + (", ".join(PackedStringArray(tags)) if not tags.is_empty() else "暂无资料"))
	description_lines.append("种族适应性：" + race_note)
	description_lines.append("探索点：")
	for point_value in points:
		if point_value is Dictionary:
			description_lines.append("· " + str(point_value.get("name", "未命名探索点")) + "：" + str(point_value.get("description", "")))
	if points.is_empty():
		description_lines.append("暂无探索点资料")
	description_lines.append("以上为当前资格下的自动分配预览；最终世界与坐标由中心服在转生事务中再次校验。")
	reincarnation_route_description.text = "\n".join(description_lines)
	if reincarnation_eligible:
		reincarnation_submit_button.disabled = false

func _check_reincarnation_eligibility() -> void:
	if access_token.is_empty() or current_character.is_empty():
		reincarnation_status_label.text = "请先登录并载入当前肉身。"
		return
	reincarnation_check_button.disabled = true
	reincarnation_status_label.text = "正在向中心服查询灵魂境界与冥界试炼……"
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/souls/current/reincarnation-eligibility", {}, true, "reincarnation_eligibility")

func _submit_reincarnation() -> void:
	if not reincarnation_eligible or request_busy:
		return
	var name := reincarnation_name_input.text.strip_edges()
	if name.length() < 2 or name.length() > 24:
		reincarnation_status_label.text = "新肉身名称长度必须为 2–24 个字符。"
		return
	if reincarnation_race_select.item_count == 0:
		reincarnation_status_label.text = "种族目录为空，暂时无法创建新肉身。"
		return
	if reincarnation_routes.is_empty():
		reincarnation_status_label.text = "当前种族没有已开放的出生地点，暂时无法转生。"
		return
	var race_id := str(reincarnation_race_select.get_item_metadata(reincarnation_race_select.selected))
	reincarnation_submit_button.disabled = true
	reincarnation_check_button.disabled = true
	reincarnation_status_label.text = "正在由中心服事务创建新肉身……"
	_enqueue(HTTPClient.METHOD_POST, "/api/v1/characters/current/reincarnate", {"name": name, "race_id": race_id}, true, "reincarnate")

func _load_client_config() -> void:
	var config := ConfigFile.new()
	var error := config.load(CLIENT_CONFIG_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("无法读取本机客户端配置，将使用默认值。")
	api_input.text = str(config.get_value("connection", "api_base", DEFAULT_API))
	username_input.text = str(config.get_value("login", "username", "test_player"))
	email_input.text = str(config.get_value("login", "email", ""))
	password_input.text = str(config.get_value("login", "password", ""))
	# Create the local config on first launch. The password remains blank until
	# the user successfully logs in and explicitly saves a working credential.
	if error == ERR_FILE_NOT_FOUND:
		config.set_value("connection", "api_base", DEFAULT_API)
		config.set_value("login", "username", "test_player")
		config.set_value("login", "email", "")
		config.set_value("login", "password", "")
		var save_error := config.save(CLIENT_CONFIG_PATH)
		if save_error != OK:
			push_warning("无法创建本机客户端配置文件。")

func _save_client_config() -> void:
	var config := ConfigFile.new()
	config.set_value("connection", "api_base", api_input.text.strip_edges().trim_suffix("/"))
	config.set_value("login", "username", username_input.text.strip_edges())
	config.set_value("login", "email", email_input.text.strip_edges())
	config.set_value("login", "password", password_input.text)
	var error := config.save(CLIENT_CONFIG_PATH)
	if error != OK:
		push_warning("登录成功，但无法保存本机登录配置。")

func _add_line_edit(placeholder: String, value: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.text = value
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(field)
	return field

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
	print("[HongHuangClient] ", message)

func _enqueue(method: int, path: String, body: Dictionary = {}, authenticated := true, context := "") -> void:
	if scene_transitioning or not is_inside_tree():
		return
	request_queue.append({
		"method": method,
		"path": path,
		"body": body,
		"authenticated": authenticated,
		"context": context
	})
	_process_queue()

func _process_queue() -> void:
	# HTTPRequest belongs to Startup. Once the world scene transition begins,
	# this node may be removed while an async completion callback is unwinding.
	# Never dequeue or issue another request from a detached Startup scene.
	if scene_transitioning or not is_inside_tree():
		return
	if not is_instance_valid(http) or not http.is_inside_tree():
		request_busy = false
		return
	if request_busy or request_queue.is_empty():
		return
	request_busy = true
	var item: Dictionary = request_queue.pop_front()
	var headers := PackedStringArray(["Content-Type: application/json"])
	if item.authenticated and not access_token.is_empty():
		headers.append("Authorization: Bearer " + access_token)
	var body_text := JSON.stringify(item.body) if not item.body.is_empty() else ""
	var error := http.request(api_base + item.path, headers, item.method, body_text)
	if error != OK:
		request_busy = false
		var failed_context := str(item.context)
		if failed_context == "enter":
			_fail_world_entry("进入游戏失败：无法发起世界入口请求，错误码：" + str(error))
		elif failed_context == "login":
			_hide_auth_loading()
			login_button.disabled = false
			login_button.text = "登录"
			_set_status("登录失败：无法创建网络请求，错误码：" + str(error))
		elif failed_context == "register":
			_hide_auth_loading()
			register_submit_button.disabled = false
			register_status_label.text = "注册失败：无法创建网络请求，错误码：" + str(error)
		elif failed_context == "logout":
			_clear_local_authentication()
		else:
			_set_status("无法发起请求，错误码：" + str(error))
		_process_queue()
		return
	http.set_meta("request_context", item.context)

func _on_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if scene_transitioning or not is_inside_tree():
		return
	request_busy = false
	var context := str(http.get_meta("request_context", ""))
	var body_text := body.get_string_from_utf8()
	var response_json := JSON.new()
	var parse_error := response_json.parse(body_text)
	var parsed: Variant = response_json.data if parse_error == OK else null
	var data: Dictionary = parsed if parsed is Dictionary else {}

	if result != HTTPRequest.RESULT_SUCCESS:
		_hide_auth_loading()
		login_button.disabled = false
		login_button.text = "登录"
		if context == "register":
			register_submit_button.disabled = false
			register_status_label.text = "注册请求失败：无法连接中心服，请检查地址和网络。"
		elif context == "login":
			_set_status("登录失败：无法连接中心服，请检查服务器地址和网络。")
		elif context == "enter":
			_fail_world_entry("进入游戏失败：无法连接中心服，请检查网络后重试。")
		elif context == "logout":
			_clear_local_authentication()
		else:
			_set_status("网络请求失败，请检查中心服地址和服务状态。")
		_process_queue()
		return

	if response_code == 404 and context == "soul_check":
		_enqueue(HTTPClient.METHOD_POST, "/api/v1/souls", {
			"name": username_input.text.strip_edges(),
			"origin": "冥界·酆都"
		}, true, "soul_create")
		_process_queue()
		return

	if response_code == 404 and context == "character_check":
		current_character = {}
		_show_character_setup()
		character_title_label.text = "幽冥初生 · 建立魂体"
		character_input.editable = true
		race_label_control.hide()
		race_select.hide()
		cultivation_preview.hide()
		world_label_control.hide()
		world_select.hide()
		action_button.disabled = false
		action_button.text = "诞生于幽冥魂池"
		_set_status("灵魂档案已建立。此时尚无种族与肉身；达到冥界转生条件后，可进入转生殿选择种族，由中心服自动匹配出生世界。六道轮回是独立试炼副本，不是基础转生流程。")
		_process_queue()
		return

	if response_code < 200 or response_code >= 300:
		if context == "login" or context == "register":
			_hide_auth_loading()
			login_button.disabled = false
			login_button.text = "登录"
		if context == "register":
			register_submit_button.disabled = false
			register_status_label.text = "注册失败（HTTP " + str(response_code) + "）：" + body_text.strip_edges()
			if register_status_label.text.ends_with("："):
				register_status_label.text += "服务器未提供具体原因。"
		elif context == "login":
			_set_status("登录失败（HTTP " + str(response_code) + "）：" + body_text.strip_edges())
		elif context == "logout":
			_clear_local_authentication()
		elif context == "enter":
			_fail_world_entry("进入游戏失败（HTTP " + str(response_code) + "）：" + body_text.strip_edges())
		elif context == "soul_check" and response_code == 401:
			access_token = ""
			HHSession.access_token = ""
			_show_login_screen()
			_set_status("登录会话已过期，请重新登录后继续办理轮回。")
		elif context == "life_history":
			life_history_status.text = "历世档案读取失败（HTTP " + str(response_code) + "）：" + body_text
		elif context == "soul_memories":
			soul_memory_status.text = "前世记忆读取失败（HTTP " + str(response_code) + "）：" + body_text
		elif context == "soul_fate":
			soul_fate_status.text = "因果簿读取失败（HTTP " + str(response_code) + "）：" + body_text
		elif context == "lobby_equipment":
			lobby_equipment_status_label.text = "装备外观读取失败；暂时显示基础服饰。"
		elif context == "lobby_inventory":
			lobby_equipment_status_label.text = "背包读取失败（HTTP " + str(response_code) + "）"
		elif context == "lobby_equip_action" or context == "lobby_unequip_action":
			lobby_equipment_busy = false
			var action_error := "角色仍在世界中，请先退出世界后再更换装备。" if response_code == 409 else "装备操作失败（HTTP " + str(response_code) + "）：" + body_text
			lobby_equipment_status_label.text = action_error
			_render_lobby_equipment_manager()
		elif context == "reincarnation_races":
			reincarnation_status_label.text = "种族资格读取失败（HTTP " + str(response_code) + "）：" + body_text
			reincarnation_submit_button.disabled = true
		elif context == "reincarnation_routes":
			reincarnation_routes.clear()
			reincarnation_route_description.text = "出生地点读取失败（HTTP " + str(response_code) + "）：" + body_text
			reincarnation_submit_button.disabled = true
		elif context == "reincarnation_preview":
			reincarnation_inheritance_label.text = "来世资质预览失败（HTTP " + str(response_code) + "）：" + body_text
		elif context == "reincarnation_eligibility":
			reincarnation_check_button.disabled = false
			reincarnation_eligible = false
			reincarnation_submit_button.disabled = true
			reincarnation_status_label.text = "资格查询失败（HTTP " + str(response_code) + "）：" + body_text
		elif context == "reincarnate":
			reincarnation_check_button.disabled = false
			reincarnation_submit_button.disabled = true
			reincarnation_status_label.text = "创建新肉身失败（HTTP " + str(response_code) + "）：" + body_text + "。请重新查询资格后再试。"
		else:
			_set_status("请求失败 HTTP " + str(response_code) + "：" + body_text)
		_process_queue()
		return

	match context:
		"lobby_inventory":
			lobby_inventory = data.get("items", []) if data.get("items", []) is Array else []
			_render_lobby_equipment_manager()
		"lobby_equipment":
			lobby_equipment = data.get("items", []) if data.get("items", []) is Array else []
			_build_lobby_preview_model()
			_render_lobby_character_stats(current_character.get("attributes", {}))
			lobby_equipment_status_label.text = _format_lobby_equipment_summary()
		"lobby_equip_action", "lobby_unequip_action":
			lobby_equipment_busy = false
			lobby_preview_equipment_item.clear()
			lobby_selected_equipment = {}
			lobby_equipment_status_label.text = "装备已更新，正在刷新背包与外观……"
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/equipment", {}, true, "lobby_equipment")
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/inventory", {}, true, "lobby_inventory")
		"register":
			_hide_auth_loading()
			register_submit_button.disabled = false
			register_overlay.hide()
			username_input.text = register_username_input.text.strip_edges()
			password_input.text = ""
			register_password_input.text = ""
			register_confirm_password_input.text = ""
			register_status_label.text = "注册成功。请使用新账号登录。"
			_set_status("注册成功，请登录。")
		"login":
			_hide_auth_loading()
			access_token = str(data.get("access_token", ""))
			if access_token.is_empty():
				_set_status("登录失败：认证响应缺少 access_token。")
			else:
				login_button.disabled = false
				login_button.text = "登录"
				_save_client_config()
				_show_authenticated_workspace()
				right_info_label.text = "登录成功。正在读取灵魂档案与世界目录……"
				_set_status("登录成功，正在读取灵魂档案……")
				_enqueue(HTTPClient.METHOD_GET, "/api/v1/souls/current", {}, true, "soul_check")
		"logout":
			_clear_local_authentication()
		"soul_check":
			_set_status("灵魂档案已存在，正在检查当前魂体……")
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current", {}, true, "character_check")
		"soul_create":
			_set_status("灵魂档案创建成功，正在建立初生魂体……")
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current", {}, true, "character_check")
		"worlds":
			worlds = data.get("items", [])
			_populate_worlds()
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/cultivation/systems", {}, false, "cultivation_catalog")
		"cultivation_catalog":
			cultivation_races = data.get("races", [])
			_show_character_setup()
			_populate_cultivation_races()
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current", {}, true, "character_check")
		"character_check":
			current_character = data
			race_select.disabled = true
			character_input.text = str(data.get("name", ""))
			action_button.disabled = false
			action_button.text = "进入游戏"
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/status", {}, true, "character_status")
		"character_status":
			var status_character: Dictionary = data.get("character", {})
			var progression: Dictionary = data.get("progression", {})
			current_character["attributes"] = data.get("attributes", {})
			current_character["progression"] = progression
			if not status_character.is_empty():
				current_character["level"] = int(status_character.get("level", current_character.get("level", 1)))
				current_character["world_id"] = str(status_character.get("world_id", current_character.get("world_id", "")))
				current_character["race_id"] = str(status_character.get("race_id", current_character.get("race_id", "")))
			var tier_text := str(progression.get("power_tier_name", "未知层级"))
			var realm_text := str(progression.get("system_name", "")) + " · " + str(progression.get("realm_name", "")) + str(progression.get("realm_stage_name", ""))
			character_title_label.text = "当前角色"
			character_input.editable = false
			race_label_control.hide()
			race_select.hide()
			cultivation_preview.hide()
			world_label_control.hide()
			world_select.hide()
			current_character["progression"] = progression
			_set_status("角色：" + character_input.text + "  ·  " + realm_text + "  ·  " + tier_text + "\n准备就绪，可以进入世界。")
			_show_reincarnation_controls()
			_show_character_lobby()
		"life_history":
			HHSoulArchivePresenter.render_life_history(life_history_box, life_history_status, data.get("items", []))
		"soul_memories":
			HHSoulArchivePresenter.render_memories(soul_memory_box, soul_memory_status, data.get("items", []))
		"soul_fate":
			HHSoulArchivePresenter.render_fate(soul_fate_box, soul_fate_status, data)
		"reincarnation_races":
			_render_reincarnation_race_options(data.get("races", []))
		"reincarnation_routes":
			reincarnation_routes = data.get("routes", [])
			_render_reincarnation_routes()
		"reincarnation_preview":
			var inheritance: Variant = data.get("inheritance", {})
			if inheritance is Dictionary:
				_render_reincarnation_inheritance(inheritance)
		"reincarnation_eligibility":
			reincarnation_check_button.disabled = false
			reincarnation_eligible = bool(data.get("eligible", false))
			var reasons: Array = data.get("reasons", [])
			var realm_name := str(data.get("current_realm_name", "未知"))
			var required_name := str(data.get("required_realm_name", "聚灵境"))
			var trial_done := bool(data.get("trial_completed", false))
			if reincarnation_eligible:
				reincarnation_status_label.text = "转生资格已满足。灵魂境界：" + realm_name + "；引魂试炼：已完成。选择新肉身名称与种族后确认即可。"
				reincarnation_submit_button.disabled = reincarnation_routes.is_empty()
			else:
				reincarnation_status_label.text = "暂不具备转生资格。当前境界：" + realm_name + "；要求：" + required_name + "；引魂试炼：" + ("已完成" if trial_done else "未完成") + "。\n待完成：" + ", ".join(PackedStringArray(reasons))
				reincarnation_submit_button.disabled = true
		"reincarnate":
			_show_lobby_loading("转生完成，正在申请新世界入口……")
			current_character = data
			reincarnation_eligible = false
			reincarnation_status_label.text = "新肉身创建成功，前世肉身已归档。系统分配世界：" + str(data.get("birth_world_name", data.get("world_id", "未知世界"))) + "；出生区域：" + str(data.get("birth_region_name", "未记录")) + "（" + str(data.get("birth_route_name", "未记录")) + "）。此世因果命格：" + str(data.get("fate_aspect", "因果未定")) + "；特性：" + str(data.get("fate_trait_name", "因果未定")) + "（" + str(data.get("fate_trait_description", "")) + "）（功德 " + str(data.get("fate_merit", 0)) + "，业力 " + str(data.get("fate_karma", 0)) + "）。正在申请新出生世界入口……"
			_enqueue(HTTPClient.METHOD_POST, "/api/v1/worlds/enter", {}, true, "enter")
		"character_create":
			current_character = data
			_set_status("角色创建成功，正在载入角色大厅……")
			_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/status", {}, true, "character_status")
		"enter":
			_set_lobby_loading("入口票据已签发，正在连接世界服务器……")
			entry_data = data
			_start_world_connection(
				str(data.get("host", "")),
				int(data.get("udp_port", 0)),
				str(data.get("ticket", ""))
			)
	_process_queue()

func _on_login_pressed() -> void:
	api_base = api_input.text.strip_edges().trim_suffix("/")
	var validation_error := HHAuthFormValidator.validate_login(api_base, username_input.text, password_input.text)
	if not validation_error.is_empty():
		_set_status(validation_error)
		return
	if request_busy:
		return
	access_token = ""
	current_character = {}
	worlds.clear()
	login_button.disabled = true
	login_button.text = "正在登录…"
	_show_auth_loading("正在验证账号与密码……")
	_set_status("正在登录中心服……")
	_enqueue(HTTPClient.METHOD_POST, "/api/v1/auth/login", {
		"username": username_input.text.strip_edges(),
		"password": password_input.text
	}, false, "login")

func _show_reincarnation_controls() -> void:
	for control in [reincarnation_status_label, reincarnation_name_input, reincarnation_race_select, reincarnation_race_unlock_label, reincarnation_route_label, reincarnation_route_select, reincarnation_route_description, reincarnation_inheritance_label, reincarnation_check_button, reincarnation_submit_button, life_history_title, life_history_status, life_history_box, life_history_refresh_button, soul_memory_title, soul_memory_status, soul_memory_box, soul_memory_refresh_button, soul_fate_title, soul_fate_status, soul_fate_box, soul_fate_refresh_button]:
		control.show()
	reincarnation_route_select.hide()
	details_toggle_button.show()
	reincarnation_name_input.text = ""
	reincarnation_eligible = false
	reincarnation_submit_button.disabled = true
	reincarnation_check_button.disabled = false
	reincarnation_race_select.clear()
	reincarnation_race_unlock_label.text = "正在读取普通种族与高级种族的解锁条件……"
	reincarnation_routes.clear()
	reincarnation_route_description.text = "等待中心服自动匹配出生世界。"
	_enqueue(HTTPClient.METHOD_GET, "/api/v1/characters/current/reincarnation-races", {}, true, "reincarnation_races")
	_request_life_history()
	_request_soul_memories()
	_request_soul_fate()

func _show_character_setup() -> void:
	if is_instance_valid(login_screen):
		login_screen.show()
	if is_instance_valid(lobby_root):
		lobby_root.hide()
	right_info_label.text = "你将先以无族籍的初生魂体降临幽冥。世界时代与投胎时间由中心服统一管理，玩家不能自行选择。"
	character_title_label.text = "幽冥初生 · 建立魂体"
	character_title_label.show()
	character_input.show()
	race_label_control.hide()
	race_select.hide()
	cultivation_preview.hide()
	world_label_control.hide()
	world_select.hide()
	action_button.text = "诞生于幽冥魂池"
	action_button.show()

func _populate_worlds() -> void:
	world_select.clear()
	for world in worlds:
		if not (world is Dictionary):
			continue
		var world_id := str(world.get("id", ""))
		# P0 currently deploys one authoritative instance; do not offer worlds
		# that have no matching live WorldServer yet.
		if world_id != "qingyun_human":
			continue
		world_select.add_item(str(world.get("name", world_id)))
		world_select.set_item_metadata(world_select.item_count - 1, world_id)
	if world_select.item_count > 0:
		world_select.select(0)
	else:
		_set_status("当前没有已部署的可进入世界服务器，请先启动青云人界 WorldServer 并确认心跳成功。")

func _populate_cultivation_races() -> void:
	race_select.clear()
	for race in cultivation_races:
		if race is Dictionary:
			race_select.add_item(str(race.get("race_name", race.get("race_id", "未知种族"))))
			race_select.set_item_metadata(race_select.item_count - 1, str(race.get("race_id", "")))
	if race_select.item_count > 0:
		var default_index := 0
		for index in range(race_select.item_count):
			if str(race_select.get_item_metadata(index)) == "human":
				default_index = index
				break
		race_select.select(default_index)
		_on_race_selected(default_index)
	else:
		cultivation_preview.text = "无法读取种族修炼体系目录，请检查中心服数据库迁移。"

func _on_race_selected(index: int) -> void:
	if index < 0 or index >= race_select.item_count:
		return
	var selected_race_id := str(race_select.get_item_metadata(index))
	for race in cultivation_races:
		if race is Dictionary and str(race.get("race_id", "")) == selected_race_id:
			var realm_path := ""
			for realm in race.get("realms", []):
				if realm is Dictionary:
					if not realm_path.is_empty():
						realm_path += " → "
					realm_path += str(realm.get("name", ""))
			cultivation_preview.text = str(race.get("system_name", "")) + "\n修炼境界：" + realm_path + "\n实力层级仅供跨种族比较，不代表战斗力完全相等。"
			return

func _on_create_character_pressed() -> void:
	if access_token.is_empty():
		_set_status("请先登录。")
		return
	if not current_character.is_empty():
		_show_lobby_loading("正在向中心服申请世界入口……")
		lobby_enter_button.disabled = true
		_enqueue(HTTPClient.METHOD_POST, "/api/v1/worlds/enter", {}, true, "enter")
		return
	var name := character_input.text.strip_edges()
	var name_error := HHAuthFormValidator.validate_character_name(name)
	if not name_error.is_empty():
		_set_status(name_error)
		return
	# The server chooses the shared world, spawn site and current world time.
	# The client submits only a display name; race and birth era are not selectable.
	_enqueue(HTTPClient.METHOD_POST, "/api/v1/characters/first-life", {
		"name": name
	}, true, "character_create")

func _start_world_connection(host: String, port: int, ticket: String) -> void:
	if host.is_empty() or port < 1 or ticket.is_empty():
		_fail_world_entry("进入游戏失败：中心服返回的世界入口信息不完整。")
		return
	if world_network != null and is_instance_valid(world_network):
		world_network.close()
		world_network.queue_free()
	world_network = HHWorldNetwork.new()
	add_child(world_network)
	world_network.welcomed.connect(_on_world_welcomed)
	world_network.rejected.connect(_on_world_rejected)
	world_network.connection_error.connect(_on_world_connection_error)
	world_network.disconnected.connect(_on_world_disconnected)
	if is_instance_valid(world_connection_timer):
		world_connection_timer.start()
	_set_lobby_loading("正在连接世界服务器 " + host + ":" + str(port) + "……")
	_set_status("正在连接世界服务器 " + host + ":" + str(port) + "……")
	var error := world_network.connect_with_ticket(host, port, ticket)
	if error != OK:
		_fail_world_entry("进入游戏失败：世界网络连接初始化失败，错误码：" + str(error))

func _on_world_welcomed(snapshot: Dictionary) -> void:
	# The entry ticket is issued for a specific world. The world server snapshot
	# is authoritative; never fall back to a character's birth world here.
	var expected_world_id := str(entry_data.get("world_id", "")).strip_edges()
	var world_id := str(snapshot.get("world_id", "")).strip_edges()
	var character_id := str(snapshot.get("character_id", "")).strip_edges()
	var instance_id := str(snapshot.get("instance_id", "")).strip_edges()
	if expected_world_id.is_empty():
		_fail_world_entry("进入游戏失败：中心服入口票据缺少目标世界 ID，已拒绝载入。")
		push_error("World entry response is missing world_id.")
		return
	if world_id.is_empty() or character_id.is_empty() or instance_id.is_empty():
		_fail_world_entry("进入游戏失败：世界服务器欢迎数据不完整（角色、世界或实例 ID 缺失）。")
		push_error("ServerWelcome is missing character_id, world_id or instance_id.")
		return
	if world_id != expected_world_id:
		_fail_world_entry("进入游戏失败：世界入口校验失败，已阻止进入错误世界。票据目标「" + expected_world_id + "」，实际返回「" + world_id + "」。")
		push_error("World entry mismatch: ticket world_id=" + expected_world_id + ", ServerWelcome world_id=" + world_id)
		return
	var target_scene := _world_scene_path(world_id)
	if target_scene.is_empty():
		_fail_world_entry("进入游戏失败：世界「" + world_id + "」尚未配置客户端场景。")
		push_error("Unsupported world scene for world_id: " + world_id)
		return

	if is_instance_valid(world_connection_timer):
		world_connection_timer.stop()
	_set_lobby_loading("世界验证成功，正在载入场景……")
	# Stop the Startup HTTP queue before replacing this scene. In particular,
	# _on_http_completed() must not start a queued request after Startup leaves
	# the tree and its HTTPRequest becomes unconfigured.
	scene_transitioning = true
	request_queue.clear()
	request_busy = false
	if is_instance_valid(http) and http.is_inside_tree():
		http.cancel_request()
	HHSession.api_base = api_base
	HHSession.access_token = access_token
	_set_status("世界服务器验证成功，正在载入「" + _world_display_name(world_id) + "」……")
	HHSession.world_snapshot = snapshot
	if world_network != null and is_instance_valid(world_network):
		remove_child(world_network)
		HHSession.add_child(world_network)
		HHSession.world_network = world_network
	scene_load_path = target_scene
	scene_load_elapsed = 0.0
	scene_load_last_progress = -1
	_set_lobby_loading("正在后台载入世界场景资源……")
	if is_instance_valid(lobby_loading_bar):
		lobby_loading_bar.indeterminate = false
		lobby_loading_bar.value = 0.0
	var load_error := ResourceLoader.load_threaded_request(target_scene, "PackedScene", true)
	if load_error != OK:
		_fail_world_scene_loading("进入游戏失败：无法启动场景后台加载，错误码：" + str(load_error))
		return
	scene_load_active = true


func _world_scene_path(world_id: String) -> String:
	match world_id:
		"qingyun_human":
			return "res://scenes/realms/qingyun/main/World.tscn"
		"underworld_fengdu":
			return "res://scenes/realms/underworld/main/World.tscn"
		_:
			return ""

func _world_display_name(world_id: String) -> String:
	match world_id:
		"qingyun_human":
			return "青云人界"
		"underworld_fengdu":
			return "冥界·酆都"
		_:
			return world_id


func _on_register_pressed() -> void:
	api_base = api_input.text.strip_edges().trim_suffix("/")
	var username := register_username_input.text.strip_edges()
	var password := register_password_input.text
	if password != register_confirm_password_input.text:
		register_status_label.text = "两次输入的密码不一致。"
		return
	var validation_error := HHAuthFormValidator.validate_registration(api_base, username, email_input.text, password)
	if not validation_error.is_empty():
		register_status_label.text = validation_error
		return
	if request_busy:
		return
	register_submit_button.disabled = true
	register_status_label.text = "正在创建账号，请稍候……"
	_show_auth_loading("正在创建账号……")
	_set_status("正在注册账号……")
	_enqueue(HTTPClient.METHOD_POST, "/api/v1/auth/register", {
		"username": username,
		"email": email_input.text.strip_edges(),
		"password": password
	}, false, "register")


func _build_register_modal() -> void:
	register_overlay = ColorRect.new()
	register_overlay.color = Color(0.015, 0.025, 0.04, 0.86)
	register_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	register_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	register_overlay.hide()
	login_screen.add_child(register_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	register_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(430, 0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#152333")
	panel_style.border_color = Color("#b18d58")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(16)
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 11)
	panel.add_child(form)
	var title := Label.new()
	title.text = "创建洪荒账号"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("#f0dfbd"))
	form.add_child(title)
	var hint := Label.new()
	hint.text = "注册后即可登录。账号 3–32 位，密码 12–72 位。"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color("#9eafc5"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(hint)
	register_username_input = _make_register_field("账号（3–32 位字母、数字或下划线）")
	email_input = _make_register_field("邮箱（可选）")
	register_password_input = _make_register_field("密码（12–72 位）", true)
	register_confirm_password_input = _make_register_field("确认密码", true)
	for field in [register_username_input, email_input, register_password_input, register_confirm_password_input]:
		form.add_child(field)
	register_status_label = Label.new()
	register_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	register_status_label.add_theme_color_override("font_color", Color("#e3b38d"))
	register_status_label.custom_minimum_size.y = 28
	form.add_child(register_status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	form.add_child(buttons)
	var cancel := Button.new()
	cancel.text = "取消"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): register_overlay.hide())
	login_screen.call("style_button", cancel, false)
	buttons.add_child(cancel)
	register_submit_button = Button.new()
	register_submit_button.text = "立即注册"
	register_submit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	register_submit_button.pressed.connect(_on_register_pressed)
	login_screen.call("style_button", register_submit_button, true)
	buttons.add_child(register_submit_button)


func _make_register_field(placeholder: String, secret: bool = false) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.secret = secret
	login_screen.call("style_input", field)
	return field


func _show_register_modal() -> void:
	if request_busy:
		return
	register_username_input.text = username_input.text.strip_edges()
	register_status_label.text = "请填写账号信息。"
	register_overlay.show()
	register_username_input.grab_focus()


func _build_auth_loading_overlay() -> void:
	auth_loading_overlay = ColorRect.new()
	auth_loading_overlay.color = Color(0.015, 0.025, 0.04, 0.62)
	auth_loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	auth_loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	auth_loading_overlay.hide()
	login_screen.add_child(auth_loading_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	auth_loading_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 130)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#182838")
	style.border_color = Color("#9c7947")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	auth_loading_label = Label.new()
	auth_loading_label.text = "正在验证……"
	auth_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auth_loading_label.add_theme_color_override("font_color", Color("#f0dfbd"))
	content.add_child(auth_loading_label)
	auth_loading_bar = ProgressBar.new()
	auth_loading_bar.custom_minimum_size.y = 12
	auth_loading_bar.indeterminate = true
	auth_loading_bar.show_percentage = false
	content.add_child(auth_loading_bar)


func _show_auth_loading(message: String) -> void:
	if not is_instance_valid(auth_loading_overlay):
		return
	auth_loading_label.text = message
	auth_loading_overlay.show()
	var center := auth_loading_overlay.get_child(0)
	if center.get_child_count() > 0:
		var panel := center.get_child(0) as Control
		panel.modulate.a = 0.0
		panel.scale = Vector2(0.96, 0.96)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(panel, "modulate:a", 1.0, 0.18)
		tween.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hide_auth_loading() -> void:
	if is_instance_valid(auth_loading_overlay):
		auth_loading_overlay.hide()


func _build_lobby_loading_overlay() -> void:
	lobby_loading_overlay = ColorRect.new()
	lobby_loading_overlay.color = Color(0.015, 0.025, 0.04, 0.78)
	lobby_loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby_loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	lobby_loading_overlay.z_index = 80
	lobby_loading_overlay.hide()
	lobby_root.add_child(lobby_loading_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby_loading_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 160)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#152333")
	style.border_color = Color("#b18d58")
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)
	lobby_loading_label = Label.new()
	lobby_loading_label.text = "正在准备进入洪荒……"
	lobby_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_loading_label.add_theme_color_override("font_color", Color("#f0dfbd"))
	content.add_child(lobby_loading_label)
	lobby_loading_bar = ProgressBar.new()
	lobby_loading_bar.custom_minimum_size.y = 14
	lobby_loading_bar.indeterminate = true
	lobby_loading_bar.show_percentage = false
	content.add_child(lobby_loading_bar)
	var hint := Label.new()
	hint.text = "正在与中心服和世界服务器建立安全连接，请稍候"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("#9eafc5"))
	content.add_child(hint)


func _show_lobby_loading(message: String) -> void:
	if not is_instance_valid(lobby_loading_overlay):
		return
	lobby_loading_label.text = message
	lobby_loading_overlay.show()
	var center := lobby_loading_overlay.get_child(0)
	if center.get_child_count() > 0:
		var panel := center.get_child(0) as Control
		panel.modulate.a = 0.0
		panel.scale = Vector2(0.96, 0.96)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(panel, "modulate:a", 1.0, 0.2)
		tween.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_lobby_loading(message: String) -> void:
	if is_instance_valid(lobby_loading_label):
		lobby_loading_label.text = message


func _hide_lobby_loading() -> void:
	if is_instance_valid(lobby_loading_overlay):
		lobby_loading_overlay.hide()
	if is_instance_valid(lobby_enter_button):
		lobby_enter_button.disabled = false


func _fail_world_entry(message: String) -> void:
	scene_transitioning = false
	scene_load_active = false
	if is_instance_valid(world_connection_timer):
		world_connection_timer.stop()
	if world_network != null and is_instance_valid(world_network):
		if HHSession.world_network == world_network:
			HHSession.world_network = null
		world_network.close()
		world_network.queue_free()
		world_network = null
	_hide_lobby_loading()
	_set_status(message)
	if is_instance_valid(lobby_status_label):
		lobby_status_label.text = message


func _fail_world_scene_loading(message: String) -> void:
	var failed_path := scene_load_path
	scene_load_active = false
	scene_load_path = ""
	_fail_world_entry(message)
	if not failed_path.is_empty():
		push_error("World scene load failed: " + failed_path + " — " + message)


func _on_world_rejected(reason: String) -> void:
	_fail_world_entry("进入游戏失败：" + reason)


func _on_world_connection_error(message: String) -> void:
	_fail_world_entry("进入游戏失败：" + message)


func _on_world_disconnected() -> void:
	if scene_load_active:
		_fail_world_scene_loading("进入游戏失败：场景加载期间与世界服务器的连接断开。")
	elif not scene_transitioning and is_instance_valid(lobby_root) and lobby_root.visible:
		_fail_world_entry("进入游戏失败：与世界服务器的连接已断开，请重试。")


func _on_world_connection_timeout() -> void:
	_fail_world_entry("进入游戏超时：世界服务器在 25 秒内没有完成验证，请检查服务器状态后重试。")


func _on_exit_game_pressed() -> void:
	if is_instance_valid(exit_game_dialog):
		exit_game_dialog.popup_centered()


func _on_switch_account_pressed() -> void:
	if request_busy:
		return
	lobby_switch_account_button.disabled = true
	_enqueue(HTTPClient.METHOD_POST, "/api/v1/auth/logout", {}, true, "logout")


func _clear_local_authentication() -> void:
	access_token = ""
	HHSession.access_token = ""
	HHSession.api_base = api_base
	current_character.clear()
	entry_data.clear()
	worlds.clear()
	if is_instance_valid(lobby_switch_account_button):
		lobby_switch_account_button.disabled = false
	_show_login_screen()
	_set_status("已退出当前账号。")



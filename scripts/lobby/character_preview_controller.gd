extends Node3D
## Owns interaction, camera zoom and idle motion for the lobby's isolated 3D preview.

const MIN_CAMERA_DISTANCE := 3.1
const MAX_CAMERA_DISTANCE := 6.8
const CAMERA_ZOOM_STEP := 0.45
const AUTO_ROTATION_SPEED := 0.18
const DRAG_ROTATION_SPEED := 0.012

var _dragging := false
var _last_mouse_position := Vector2.ZERO
var _camera: Camera3D
var _camera_distance := 4.7
var _idle_time := 0.0
var _preview_model: Node3D


func _ready() -> void:
	_camera = get_node_or_null("PreviewCamera") as Camera3D
	_preview_model = get_node_or_null("CharacterModel") as Node3D
	_update_camera_distance()


func handle_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			_last_mouse_position = event.position
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			rotation.y = 0.0
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_camera_distance = maxf(MIN_CAMERA_DISTANCE, _camera_distance - CAMERA_ZOOM_STEP)
			_update_camera_distance()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_camera_distance = minf(MAX_CAMERA_DISTANCE, _camera_distance + CAMERA_ZOOM_STEP)
			_update_camera_distance()
	elif event is InputEventMouseMotion and _dragging:
		var mouse_delta: Vector2 = event.position - _last_mouse_position
		rotation.y += mouse_delta.x * DRAG_ROTATION_SPEED
		_last_mouse_position = event.position


func _process(delta: float) -> void:
	var preview_container := get_parent().get_parent() as Control
	if preview_container == null or not preview_container.is_visible_in_tree():
		return
	_idle_time += delta
	if not _dragging:
		rotation.y += delta * AUTO_ROTATION_SPEED
	if not is_instance_valid(_preview_model):
		_preview_model = get_node_or_null("CharacterModel") as Node3D
	if is_instance_valid(_preview_model):
		# Subtle floating motion keeps the preview alive even when the selected
		# imported GLB has no compatible idle clip.
		_preview_model.position.y = sin(_idle_time * 1.4) * 0.018
		# A restrained breathing sway also animates the procedural fallback model.
		_preview_model.rotation.z = sin(_idle_time * 1.1) * 0.009
		_preview_model.rotation.x = sin(_idle_time * 0.8) * 0.006


func _update_camera_distance() -> void:
	if not is_instance_valid(_camera):
		_camera = get_node_or_null("PreviewCamera") as Camera3D
	if not is_instance_valid(_camera):
		return
	_camera.position.z = _camera_distance
	_camera.look_at(Vector3(0.0, 1.12, 0.0), Vector3.UP)

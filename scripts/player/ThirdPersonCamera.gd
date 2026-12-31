extends Node3D
## Third-person orbit camera using SpringArm3D collision avoidance.
## Driven by mobile touch drag (TouchLookArea) and supports desktop mouse look.

@export var spring_arm_path: NodePath = NodePath("SpringArm3D")
@export var camera_path: NodePath = NodePath("SpringArm3D/Camera3D")
@export var default_pitch_deg: float = -18.0
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = 32.0
@export var default_distance: float = 4.6
@export var look_smoothing: float = 18.0

var _target_yaw: float = 0.0
var _target_pitch: float = 0.0
var _current_pitch: float = 0.0

@onready var spring_arm: SpringArm3D = get_node_or_null(spring_arm_path)
@onready var camera: Camera3D = get_node_or_null(camera_path)


func _ready() -> void:
	_target_yaw = rotation.y
	_target_pitch = deg_to_rad(default_pitch_deg)
	_current_pitch = _target_pitch

	if spring_arm != null:
		spring_arm.spring_length = default_distance
		spring_arm.rotation.x = _current_pitch
		var parent_body := get_parent() as CollisionObject3D
		if parent_body != null:
			spring_arm.add_excluded_object(parent_body.get_rid())

	if camera != null:
		camera.current = true


func _process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(look_smoothing * delta, 0.0, 1.0))
	_current_pitch = lerpf(_current_pitch, _target_pitch, clampf(look_smoothing * delta, 0.0, 1.0))
	if spring_arm != null:
		spring_arm.rotation.x = _current_pitch


func apply_look_delta(relative_pixels: Vector2) -> void:
	var sens: float = 0.0055
	var invert_y: bool = false
	if GameSettings != null:
		sens = GameSettings.look_sensitivity
		invert_y = GameSettings.invert_y

	var y_sign: float = 1.0 if invert_y else -1.0
	_target_yaw -= relative_pixels.x * sens
	_target_pitch = clampf(
		_target_pitch + relative_pixels.y * sens * y_sign,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)


func reset_camera(yaw_rad: float = 0.0) -> void:
	_target_yaw = yaw_rad
	_target_pitch = deg_to_rad(default_pitch_deg)

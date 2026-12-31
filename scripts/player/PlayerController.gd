extends CharacterBody3D
## Third-person player controller for Project Freedom (Stage 1).
## Supports touch joystick, keyboard testing, sprint, jump with coyote time,
## smooth turning, procedural limb animation hook, and forward interaction raycast.

signal interact_target_changed(prompt_text: String)
signal interaction_message(message: String)
signal state_changed(state_name: String)

enum MoveState { IDLE, WALK, RUN, JUMP, FALL }

@export_group("Movement")
@export var walk_speed: float = 4.6
@export var run_speed: float = 8.4
@export var ground_acceleration: float = 16.0
@export var ground_deceleration: float = 18.0
@export var air_acceleration: float = 5.5
@export var turn_speed: float = 11.0
@export var jump_velocity: float = 6.2
@export var gravity_multiplier: float = 1.65

@export_group("Jump Feel")
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_group("Node References")
@export var visuals_path: NodePath = NodePath("Visuals")
@export var camera_pivot_path: NodePath = NodePath("CameraPivot")
@export var interact_ray_path: NodePath = NodePath("Visuals/InteractRay")

var _gravity: float = 9.8
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _touch_move_input: Vector2 = Vector2.ZERO
var _touch_sprint_active: bool = false
var _spawn_transform: Transform3D
var _current_state: MoveState = MoveState.IDLE
var _current_interactable: Node = null
var _last_prompt: String = ""
var _in_vehicle: bool = false
var _active_vehicle: Node = null
var _step_timer: float = 0.0

@onready var visuals: Node3D = get_node_or_null(visuals_path)
@onready var camera_pivot: Node3D = get_node_or_null(camera_pivot_path)
@onready var interact_ray: RayCast3D = get_node_or_null(interact_ray_path)
@onready var col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D")


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_spawn_transform = global_transform
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(46.0)
	add_to_group("player")
	if GameState != null:
		GameState.active_player = self
	if interact_ray != null:
		interact_ray.add_exception(self)


func set_in_vehicle(in_veh: bool, vehicle_node: Node) -> void:
	_in_vehicle = in_veh
	_active_vehicle = vehicle_node
	visible = not in_veh
	if col_shape != null:
		col_shape.disabled = in_veh
	if in_veh:
		velocity = Vector3.ZERO
	else:
		if camera_pivot != null and camera_pivot.has_method("reset_camera"):
			var cam: Camera3D = camera_pivot.get_node_or_null("SpringArm3D/Camera3D") as Camera3D
			if cam != null:
				cam.current = true


func _physics_process(delta: float) -> void:
	if _in_vehicle:
		if _active_vehicle is Node3D:
			global_position = (_active_vehicle as Node3D).global_position
		return

	_update_timers(delta)
	_handle_keyboard_actions()

	var input_vec: Vector2 = _get_combined_move_input()
	var wants_sprint: bool = _touch_sprint_active or Input.is_action_pressed("sprint")
	var has_move_input: bool = input_vec.length() > 0.08
	var target_speed: float = (run_speed if wants_sprint else walk_speed) * input_vec.length()

	var move_dir: Vector3 = _compute_camera_relative_direction(input_vec)

	# Horizontal velocity
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var target_horiz_vel: Vector3 = move_dir * target_speed
	var accel: float
	if is_on_floor():
		accel = ground_acceleration if has_move_input else ground_deceleration
	else:
		accel = air_acceleration

	horiz_vel = horiz_vel.move_toward(target_horiz_vel, accel * delta)
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	# Gravity
	if not is_on_floor():
		velocity.y -= _gravity * gravity_multiplier * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	# Jump with coyote time & jump buffering
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		if AudioManager != null:
			AudioManager.play_jump()

	move_and_slide()

	# Smoothly turn character mesh toward direction of travel (character faces -Z)
	if has_move_input and visuals != null and move_dir.length_squared() > 0.001:
		var target_yaw: float = atan2(-move_dir.x, -move_dir.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_yaw, turn_speed * delta)

	# Safety recovery if player somehow drops below the world
	if global_position.y < -15.0:
		reset_to_spawn()

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 1.2:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.27 if wants_sprint else 0.40
			if AudioManager != null:
				AudioManager.play_step()
	else:
		_step_timer = 0.12

	_update_state(horiz_speed, wants_sprint)
	_update_visual_animation(delta, horiz_speed, wants_sprint)
	_update_interactable_check()


func set_touch_move_input(vec: Vector2) -> void:
	_touch_move_input = vec.limit_length(1.0)


func set_touch_sprint(active: bool) -> void:
	_touch_sprint_active = active


func trigger_jump() -> void:
	if _in_vehicle:
		return
	_jump_buffer_timer = jump_buffer_time


func trigger_interact() -> void:
	if _in_vehicle:
		return
	if _current_interactable != null and _current_interactable.has_method("interact"):
		var msg: Variant = _current_interactable.interact(self)
		if msg is String and not msg.is_empty():
			interaction_message.emit(msg)
	else:
		interaction_message.emit("Nothing to interact with here. Walk closer to a vehicle, shop, or NPC.")


func reset_to_spawn() -> void:
	if _in_vehicle and _active_vehicle != null and _active_vehicle.has_method("exit_vehicle"):
		_active_vehicle.exit_vehicle()
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	interaction_message.emit("Returned to Rajkamal Chowk spawn.")


func get_state_name() -> String:
	match _current_state:
		MoveState.IDLE:
			return "IDLE"
		MoveState.WALK:
			return "WALK"
		MoveState.RUN:
			return "RUN"
		MoveState.JUMP:
			return "JUMP"
		MoveState.FALL:
			return "FALL"
		_:
			return "IDLE"


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _handle_keyboard_actions() -> void:
	if Input.is_action_just_pressed("jump"):
		trigger_jump()
	if Input.is_action_just_pressed("interact"):
		trigger_interact()


func _get_combined_move_input() -> Vector2:
	var kb: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _touch_move_input.length_squared() >= kb.length_squared():
		return _touch_move_input
	return kb


func _compute_camera_relative_direction(input_vec: Vector2) -> Vector3:
	if input_vec.length_squared() < 0.0001:
		return Vector3.ZERO

	var cam_yaw: float = 0.0
	if camera_pivot != null:
		cam_yaw = camera_pivot.global_rotation.y

	var basis_yaw := Basis(Vector3.UP, cam_yaw)
	var forward: Vector3 = -basis_yaw.z
	var right: Vector3 = basis_yaw.x
	var dir: Vector3 = right * input_vec.x + forward * (-input_vec.y)
	dir.y = 0.0
	return dir.normalized()


func _update_state(horiz_speed: float, wants_sprint: bool) -> void:
	var new_state: MoveState
	if not is_on_floor():
		new_state = MoveState.JUMP if velocity.y > 0.1 else MoveState.FALL
	elif horiz_speed < 0.2:
		new_state = MoveState.IDLE
	elif wants_sprint and horiz_speed > walk_speed * 0.9:
		new_state = MoveState.RUN
	else:
		new_state = MoveState.WALK

	if new_state != _current_state:
		_current_state = new_state
		state_changed.emit(get_state_name())


func _update_visual_animation(delta: float, horiz_speed: float, wants_sprint: bool) -> void:
	if visuals == null:
		return
	if visuals.has_method("update_procedural_animation"):
		visuals.update_procedural_animation(delta, horiz_speed, is_on_floor(), wants_sprint, velocity.y)


func _update_interactable_check() -> void:
	var found: Node = null
	var prompt: String = ""

	if interact_ray != null and interact_ray.is_colliding():
		var collider: Object = interact_ray.get_collider()
		if collider is Node:
			var candidate: Node = collider as Node
			if candidate.is_in_group("interactable"):
				found = candidate
			elif candidate.get_parent() != null and candidate.get_parent().is_in_group("interactable"):
				found = candidate.get_parent()

	if found == null:
		var best_dist: float = 3.8
		for v in get_tree().get_nodes_in_group("vehicle"):
			if v is Node3D and not bool(v.get("is_driven")):
				var d: float = (v as Node3D).global_position.distance_to(global_position)
				if d < best_dist:
					best_dist = d
					found = v

	if found != null:
		if found.has_method("get_interact_prompt"):
			prompt = str(found.get_interact_prompt())
		else:
			prompt = "Interact"

	_current_interactable = found
	if prompt != _last_prompt:
		_last_prompt = prompt
		interact_target_changed.emit(prompt)

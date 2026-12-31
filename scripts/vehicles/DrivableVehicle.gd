extends CharacterBody3D
## Flip-proof arcade-sim drivable vehicle controller for Android touchscreens.
## Supports cars & motorcycles, steering, braking, reverse, horn, damage visuals, headlights & chase camera.

@export var vehicle_kind: String = "hatchback"
@export var display_name: String = "Hatchback"
@export var body_color: Color = Color(0.92, 0.93, 0.95)

@export var max_speed: float = 22.0
@export var reverse_speed: float = 8.5
@export var accel_rate: float = 11.0
@export var brake_rate: float = 19.0
@export var drag_rate: float = 4.2
@export var steer_rate: float = 2.15

var is_driven: bool = false
var current_speed: float = 0.0  # signed forward speed (m/s)
var health: float = 100.0

var _throttle_input: float = 0.0
var _brake_input: float = 0.0
var _steer_input: float = 0.0
var _base_color: Color
var _gravity: float = 9.8
var _is_bike: bool = false

var _chassis: Node3D
var _wheels: Array[Node3D] = []
var _body_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _tail_mat: StandardMaterial3D
var _cam_pivot: Node3D
var _chase_cam: Camera3D
var _driver_ref: Node = null
var _headlights_on: bool = false


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_base_color = body_color
	add_to_group("vehicle")
	add_to_group("interactable")
	collision_layer = 5  # Solid world + interactable
	collision_mask = 1
	floor_snap_length = 0.35

	_apply_specs_by_kind()
	_build_collider_and_visuals()
	_build_chase_camera()


func _apply_specs_by_kind() -> void:
	match vehicle_kind:
		"hatchback":
			display_name = "City Hatchback"
			max_speed = 21.0
			accel_rate = 10.5
			steer_rate = 2.2
		"sedan":
			display_name = "Family Sedan"
			max_speed = 24.5
			accel_rate = 11.8
			steer_rate = 2.0
		"suv":
			display_name = "Urban SUV"
			max_speed = 23.0
			accel_rate = 11.2
			steer_rate = 1.9
		"sports":
			display_name = "Sports Coupe"
			max_speed = 32.0
			accel_rate = 16.5
			steer_rate = 2.35
		"motorcycle":
			display_name = "Street Bike"
			max_speed = 28.0
			accel_rate = 15.0
			steer_rate = 2.7
		"scooter":
			display_name = "City Scooter"
			max_speed = 18.0
			accel_rate = 11.0
			steer_rate = 2.85


func _build_collider_and_visuals() -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	if vehicle_kind == "motorcycle" or vehicle_kind == "scooter":
		box.size = Vector3(0.65, 1.15, 1.85)
		cs.position = Vector3(0.0, 0.58, 0.0)
	elif vehicle_kind == "suv":
		box.size = Vector3(1.98, 1.65, 4.45)
		cs.position = Vector3(0.0, 0.85, 0.0)
	else:
		box.size = Vector3(1.85, 1.35, 3.95)
		cs.position = Vector3(0.0, 0.68, 0.0)
	cs.shape = box
	add_child(cs)

	var built: Dictionary = VehicleModels.build_vehicle_visuals(vehicle_kind, body_color)
	_chassis = built["root"]
	_wheels = built["wheels"]
	_body_mat = built["body_mat"]
	_head_mat = built["head_mat"]
	_tail_mat = built["tail_mat"]
	_is_bike = built["is_bike"]
	add_child(_chassis)


func _build_chase_camera() -> void:
	_cam_pivot = Node3D.new()
	_cam_pivot.name = "VehicleCamPivot"
	_cam_pivot.position = Vector3(0.0, 2.05 if not _is_bike else 1.65, 0.0)
	add_child(_cam_pivot)

	var arm := SpringArm3D.new()
	arm.collision_mask = 1
	arm.spring_length = 7.4 if not _is_bike else 5.2
	arm.margin = 0.25
	arm.rotation.x = deg_to_rad(-16.0)
	arm.add_excluded_object(get_rid())
	_cam_pivot.add_child(arm)

	_chase_cam = Camera3D.new()
	_chase_cam.fov = 72.0
	_chase_cam.near = 0.1
	_chase_cam.far = 290.0
	arm.add_child(_chase_cam)


func get_interact_prompt() -> String:
	return "Drive " + display_name


func interact(player: Node) -> String:
	if is_driven:
		return ""
	enter_vehicle(player)
	return "Driving %s! Use left arrows to steer, right buttons for GAS/BRK." % display_name


func enter_vehicle(player: Node) -> void:
	is_driven = true
	_driver_ref = player
	if player.has_method("set_in_vehicle"):
		player.set_in_vehicle(true, self)
	if _chase_cam != null:
		_chase_cam.current = true
	if GameState != null:
		GameState.set_current_vehicle(self)


func exit_vehicle() -> void:
	if not is_driven:
		return
	is_driven = false
	_throttle_input = 0.0
	_brake_input = 0.0
	_steer_input = 0.0
	if AudioManager != null:
		AudioManager.update_engine(false, 0.0, _is_bike)
	if _driver_ref != null:
		var exit_offset: Vector3 = global_transform.basis.x * (-2.15 if not _is_bike else -1.45) + Vector3(0.0, 0.35, 0.0)
		if _driver_ref is Node3D:
			(_driver_ref as Node3D).global_position = global_position + exit_offset
		if _driver_ref.has_method("set_in_vehicle"):
			_driver_ref.set_in_vehicle(false, null)
		_driver_ref = null
	if GameState != null:
		GameState.set_current_vehicle(null)


func set_drive_controls(throttle: float, brake: float, steer: float) -> void:
	_throttle_input = clampf(throttle, 0.0, 1.0)
	_brake_input = clampf(brake, 0.0, 1.0)
	_steer_input = clampf(steer, -1.0, 1.0)


func honk() -> void:
	if AudioManager != null:
		AudioManager.play_horn(_is_bike)


func repair_full() -> void:
	health = 100.0
	if _body_mat != null:
		_body_mat.albedo_color = _base_color
		_body_mat.roughness = 0.28


func set_headlights(enabled: bool) -> void:
	_headlights_on = enabled
	if _head_mat != null:
		_head_mat.emission_energy_multiplier = 3.2 if enabled else 0.25


func get_speed_kmh() -> int:
	return int(round(absf(current_speed) * 3.6))


func _physics_process(delta: float) -> void:
	var th: float = _throttle_input
	var br: float = _brake_input
	var st: float = _steer_input

	if is_driven:
		# Also support keyboard testing seamlessly
		if Input.is_action_pressed("move_forward"):
			th = 1.0
		if Input.is_action_pressed("move_back"):
			br = 1.0
		if Input.is_action_pressed("move_left"):
			st = -1.0
		elif Input.is_action_pressed("move_right"):
			st = 1.0
	else:
		th = 0.0
		br = 0.35
		st = 0.0

	var health_scale: float = lerpf(0.55, 1.0, health / 100.0)
	var top_spd: float = max_speed * health_scale

	if th > 0.01:
		current_speed = move_toward(current_speed, top_spd * th, accel_rate * delta)
	elif br > 0.01:
		if current_speed > 0.4:
			current_speed = move_toward(current_speed, 0.0, brake_rate * delta)
		else:
			current_speed = move_toward(current_speed, -reverse_speed * br, accel_rate * 0.75 * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, drag_rate * delta)

	# Steering scales with movement speed
	if absf(current_speed) > 0.25:
		var dir_sign: float = 1.0 if current_speed >= 0.0 else -1.0
		var speed_factor: float = clampf(absf(current_speed) / 8.0, 0.35, 1.0)
		rotation.y -= st * steer_rate * speed_factor * dir_sign * delta

	var fwd: Vector3 = -global_transform.basis.z
	var prev_speed: float = absf(current_speed)
	velocity.x = fwd.x * current_speed
	velocity.z = fwd.z * current_speed

	if not is_on_floor():
		velocity.y -= _gravity * 1.8 * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	move_and_slide()

	# Detect solid collisions & apply minor visual damage
	if is_driven and get_slide_collision_count() > 0:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			if absf(col.get_normal().y) < 0.55 and prev_speed > 9.0:
				var dmg: float = clampf((prev_speed - 8.0) * 1.4, 2.0, 14.0)
				health = maxf(15.0, health - dmg)
				current_speed *= 0.35
				if AudioManager != null:
					AudioManager.play_crash()
				if _body_mat != null:
					var wear: float = 1.0 - (health / 100.0)
					_body_mat.albedo_color = _base_color.lerp(Color(0.24, 0.22, 0.20), wear * 0.55)
					_body_mat.roughness = lerpf(0.28, 0.78, wear)
				break

	# Visual wheel spin & body lean
	for w in _wheels:
		w.rotation.x -= current_speed * delta * 2.4
	if _chassis != null:
		var target_roll: float = st * (0.24 if _is_bike else 0.055) * clampf(absf(current_speed) / 14.0, 0.0, 1.0)
		var target_pitch: float = (br * 0.035 - th * 0.03)
		_chassis.rotation.z = lerpf(_chassis.rotation.z, target_roll, 7.0 * delta)
		_chassis.rotation.x = lerpf(_chassis.rotation.x, target_pitch, 7.0 * delta)

	if _tail_mat != null:
		_tail_mat.emission_energy_multiplier = 3.2 if br > 0.1 else (1.0 if _headlights_on else 0.25)

	if is_driven and AudioManager != null:
		AudioManager.update_engine(true, current_speed / maxf(max_speed, 1.0), _is_bike)

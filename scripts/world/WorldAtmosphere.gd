extends Node3D
## Dynamic Day/Night Cycle & Rain Weather System (Compatibility renderer friendly).
## Drives sun angle, sky palette, fog, wet roads, streetlights, vehicle headlights, and rain particles.

@export var sun_path: NodePath
@export var world_env_path: NodePath
@export var city_world_path: NodePath

var time_of_day: float = 14.0  # 0..24 hours (starts warm afternoon)
var auto_cycle_hours_per_sec: float = 0.032  # ~12 min full day
var is_night: bool = false

var _sun: DirectionalLight3D
var _world_env: WorldEnvironment
var _city_world: Node
var _rain_particles: CPUParticles3D
var _last_rain: bool = false
var _apply_timer: float = 0.0


func _ready() -> void:
	_sun = get_node_or_null(sun_path) as DirectionalLight3D
	_world_env = get_node_or_null(world_env_path) as WorldEnvironment
	_city_world = get_node_or_null(city_world_path)
	_build_rain_particles()
	if GameSettings != null and GameSettings.has_signal("atmosphere_changed"):
		GameSettings.atmosphere_changed.connect(_force_apply)
	_force_apply()


func _process(delta: float) -> void:
	if GameSettings != null:
		match GameSettings.time_mode:
			GameSettings.TimeMode.AUTO:
				time_of_day = fmod(time_of_day + delta * auto_cycle_hours_per_sec, 24.0)
			GameSettings.TimeMode.MORNING:
				time_of_day = 9.2
			GameSettings.TimeMode.SUNSET:
				time_of_day = 17.85
			GameSettings.TimeMode.NIGHT:
				time_of_day = 22.0

	# Keep rain box centered on player or active vehicle
	if _rain_particles != null and GameState != null and GameState.active_player != null:
		var target_pos: Vector3 = GameState.active_player.global_position
		if GameState.current_vehicle is Node3D:
			target_pos = (GameState.current_vehicle as Node3D).global_position
		_rain_particles.global_position = target_pos + Vector3(0.0, 12.0, 0.0)

	_apply_timer += delta
	if _apply_timer >= 0.12:
		_apply_timer = 0.0
		_apply_atmosphere()


func get_time_string() -> String:
	var h: int = int(time_of_day)
	var m: int = int((time_of_day - float(h)) * 60.0)
	return "%02d:%02d" % [h, m]


func _force_apply() -> void:
	_apply_atmosphere()


func _build_rain_particles() -> void:
	_rain_particles = CPUParticles3D.new()
	_rain_particles.name = "RainParticles"
	_rain_particles.amount = 180
	_rain_particles.lifetime = 0.9
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(22.0, 1.0, 22.0)
	_rain_particles.direction = Vector3(0.12, -1.0, 0.05)
	_rain_particles.spread = 4.0
	_rain_particles.initial_velocity_min = 18.0
	_rain_particles.initial_velocity_max = 22.0
	_rain_particles.gravity = Vector3.ZERO
	_rain_particles.emitting = false

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.85, 0.035)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.84, 0.96, 0.52)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	_rain_particles.mesh = mesh
	add_child(_rain_particles)


func _apply_atmosphere() -> void:
	var rain: bool = GameSettings.rain_enabled if GameSettings != null else false
	var t: float = time_of_day

	# Compute sun elevation factor (0=night, 1=noon)
	var sun_phase: float = sin(((t - 6.0) / 12.0) * PI)
	var day_f: float = clampf((sun_phase + 0.15) / 1.15, 0.0, 1.0)
	var night_f: float = 1.0 - day_f
	is_night = night_f > 0.55

	# Sunset golden factor around dawn/dusk
	var sunset_f: float = clampf(1.0 - absf(sun_phase) * 3.2, 0.0, 1.0)

	if _sun != null:
		var pitch_deg: float = lerpf(-12.0, -72.0, maxf(sun_phase, 0.0))
		if sun_phase <= 0.0:
			pitch_deg = -38.0  # moonlight angle
		var yaw_deg: float = lerpf(-65.0, 65.0, clampf((t - 6.0) / 12.0, 0.0, 1.0))
		_sun.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)

		var base_col: Color = Color(0.28, 0.36, 0.58).lerp(Color(1.0, 0.94, 0.84), day_f)
		base_col = base_col.lerp(Color(1.0, 0.58, 0.30), sunset_f * 0.72)
		if rain:
			base_col = base_col.lerp(Color(0.62, 0.68, 0.76), 0.55)
		_sun.light_color = base_col
		_sun.light_energy = lerpf(0.32, 1.28, day_f) * (0.58 if rain else 1.0)

	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		var sky := env.sky
		if sky != null and sky.sky_material is ProceduralSkyMaterial:
			var psm := sky.sky_material as ProceduralSkyMaterial
			var top_col: Color = Color(0.03, 0.05, 0.12).lerp(Color(0.24, 0.49, 0.78), day_f)
			top_col = top_col.lerp(Color(0.28, 0.24, 0.44), sunset_f * 0.5)
			var hor_col: Color = Color(0.08, 0.11, 0.20).lerp(Color(0.84, 0.79, 0.69), day_f)
			hor_col = hor_col.lerp(Color(0.95, 0.54, 0.28), sunset_f * 0.75)
			if rain:
				top_col = top_col.lerp(Color(0.26, 0.31, 0.38), 0.68)
				hor_col = hor_col.lerp(Color(0.46, 0.50, 0.55), 0.68)
			psm.sky_top_color = top_col
			psm.sky_horizon_color = hor_col
			psm.ground_horizon_color = hor_col.darkened(0.18)

		env.ambient_light_energy = lerpf(0.35, 0.88, day_f) * (0.85 if rain else 1.0)
		env.fog_density = (0.0095 if rain else lerpf(0.007, 0.0046, day_f))
		env.fog_light_color = Color(0.14, 0.17, 0.24).lerp(Color(0.82, 0.78, 0.70), day_f)

	if _city_world != null:
		if _city_world.has_method("set_night_factor"):
			_city_world.set_night_factor(night_f)
		if rain != _last_rain and _city_world.has_method("set_rain_wetness"):
			_city_world.set_rain_wetness(rain)

	if _rain_particles != null:
		_rain_particles.emitting = rain
	if AudioManager != null:
		AudioManager.set_rain(rain)

	# Toggle headlights on all vehicles
	for v in get_tree().get_nodes_in_group("vehicle"):
		if v.has_method("set_headlights"):
			v.set_headlights(is_night or rain)

	_last_rain = rain

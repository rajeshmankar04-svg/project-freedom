extends Node3D
## Manages the 6-mission Amravati campaign, glowing 3D objective beacon,
## 5 hidden discovery landmarks, and the fleet of drivable parked vehicles.

const VEHICLE_SCRIPT = preload("res://scripts/vehicles/DrivableVehicle.gd")

var _missions := [
	{
		"title": "Welcome to Amravati",
		"desc": "Walk north to Rajkamal Chowk center.",
		"pos": Vector3(0.0, 0.2, 8.5),
		"radius": 6.5,
		"reward": 150,
		"require_vehicle": false,
	},
	{
		"title": "Chai Break on Market St",
		"desc": "Visit Vidarbha Chai (east of Chowk).",
		"pos": Vector3(22.5, 0.2, -7.2),
		"radius": 6.0,
		"reward": 200,
		"require_vehicle": false,
	},
	{
		"title": "First Ride",
		"desc": "Enter a vehicle (tap USE) and cruise Badnera Rd.",
		"pos": Vector3(0.0, 0.2, 42.0),
		"radius": 10.0,
		"reward": 300,
		"require_vehicle": true,
	},
	{
		"title": "College Express",
		"desc": "Deliver parcel north to Vidarbha College.",
		"pos": Vector3(0.0, 0.2, -88.0),
		"radius": 11.0,
		"reward": 450,
		"require_vehicle": false,
	},
	{
		"title": "Maltekdi Scenic Run",
		"desc": "Climb the East ramp to Maltekdi Viewpoint!",
		"pos": Vector3(102.0, 4.1, -32.0),
		"radius": 12.0,
		"reward": 600,
		"require_vehicle": false,
	},
	{
		"title": "Ambadevi Heritage Tour",
		"desc": "Visit the Ambadevi Precinct courtyard (SE).",
		"pos": Vector3(53.0, 0.2, 36.0),
		"radius": 11.0,
		"reward": 750,
		"require_vehicle": false,
	},
]

var _hidden_landmarks := [
	["Shanti Udyan Park", Vector3(24.0, 0.2, 23.0), 10.0, 100],
	["Bus Station", Vector3(-48.0, 0.2, 24.0), 12.0, 100],
	["Gulmohar Apartments", Vector3(-22.0, 0.2, -16.0), 10.0, 100],
	["Countryside Farm", Vector3(-96.0, 0.2, 50.0), 14.0, 120],
	["Amravati Bazaar", Vector3(49.5, 0.2, -10.0), 9.0, 100],
]

var _mission_idx: int = 0
var _beacon: Node3D
var _beacon_ring: MeshInstance3D
var _pulse_time: float = 0.0
var _summoned_vehicle: Node = null


func _ready() -> void:
	_build_beacon()
	_spawn_parked_fleet()
	if GameState != null:
		_mission_idx = clampi(GameState.completed_missions, 0, _missions.size())
		if GameState.has_signal("spawn_vehicle_requested"):
			GameState.spawn_vehicle_requested.connect(_on_spawn_vehicle_requested)
	_activate_current_mission()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _beacon != null and _beacon.visible:
		_beacon.rotation.y += delta * 1.4
		var sc: float = 1.0 + sin(_pulse_time * 3.8) * 0.14
		if _beacon_ring != null:
			_beacon_ring.scale = Vector3(sc, 1.0, sc)

	var actor_pos: Vector3 = _get_player_position()
	_check_mission_progress(actor_pos)
	_check_hidden_landmarks(actor_pos)


func _get_player_position() -> Vector3:
	if GameState != null:
		if GameState.current_vehicle is Node3D:
			return (GameState.current_vehicle as Node3D).global_position
		if GameState.active_player != null:
			return GameState.active_player.global_position
	return Vector3.ZERO


func _check_mission_progress(pos: Vector3) -> void:
	if _mission_idx >= _missions.size():
		return
	var m: Dictionary = _missions[_mission_idx]
	var target: Vector3 = m["pos"]
	var rad: float = m["radius"]
	var flat_dist: float = Vector2(pos.x - target.x, pos.z - target.z).length()
	if flat_dist <= rad:
		if bool(m["require_vehicle"]) and (GameState == null or GameState.current_vehicle == null):
			return
		var title: String = m["title"]
		var reward: int = m["reward"]
		_mission_idx += 1
		if AudioManager != null:
			AudioManager.play_chime()
		if GameState != null:
			GameState.completed_missions = _mission_idx
			GameState.add_money(reward)
			GameState.mission_completed.emit(title, reward)
			GameState.notify("Mission Complete: %s! +₹%d" % [title, reward], 4.2)
		_activate_current_mission()


func _check_hidden_landmarks(pos: Vector3) -> void:
	if GameState == null:
		return
	for lm in _hidden_landmarks:
		var l_name: String = lm[0]
		if GameState.discovered_landmarks.has(l_name):
			continue
		var target: Vector3 = lm[1]
		var rad: float = lm[2]
		if Vector2(pos.x - target.x, pos.z - target.z).length() <= rad:
			if AudioManager != null:
				AudioManager.play_chime()
			GameState.register_landmark(l_name, int(lm[3]))


func _activate_current_mission() -> void:
	if _mission_idx >= _missions.size():
		if _beacon != null:
			_beacon.visible = false
		if GameState != null:
			GameState.mission_title = "Free Roam Complete!"
			GameState.mission_desc = "All 6 missions done! Explore Amravati & discover landmarks."
			GameState.mission_has_target = false
			GameState.mission_changed.emit(GameState.mission_title, GameState.mission_desc, Vector3.ZERO, false)
		return

	var m: Dictionary = _missions[_mission_idx]
	var target: Vector3 = m["pos"]
	if _beacon != null:
		_beacon.global_position = target
		_beacon.visible = true
	if GameState != null:
		GameState.mission_title = "%d/%d: %s" % [_mission_idx + 1, _missions.size(), m["title"]]
		GameState.mission_desc = m["desc"]
		GameState.mission_target_pos = target
		GameState.mission_has_target = true
		GameState.mission_changed.emit(GameState.mission_title, GameState.mission_desc, target, true)


func _build_beacon() -> void:
	_beacon = Node3D.new()
	_beacon.name = "MissionBeacon"
	add_child(_beacon)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.78, 0.16, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.14)
	mat.emission_energy_multiplier = 2.0

	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.6
	pm.bottom_radius = 2.1
	pm.height = 18.0
	pm.radial_segments = 16
	pillar.mesh = pm
	pillar.material_override = mat
	pillar.position = Vector3(0.0, 9.0, 0.0)
	_beacon.add_child(pillar)

	_beacon_ring = MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 3.2
	rm.bottom_radius = 3.2
	rm.height = 0.25
	rm.radial_segments = 20
	_beacon_ring.mesh = rm
	_beacon_ring.material_override = mat
	_beacon_ring.position = Vector3(0.0, 0.18, 0.0)
	_beacon.add_child(_beacon_ring)


func _spawn_parked_fleet() -> void:
	var fleet := [
		["hatchback", Color(0.94, 0.95, 0.97), Vector3(3.6, 0.25, 25.0), 0.0],
		["motorcycle", Color(0.14, 0.16, 0.20), Vector3(-3.6, 0.25, 22.0), 0.0],
		["scooter", Color(0.42, 0.80, 0.74), Vector3(17.5, 0.25, -7.0), PI * 0.5],
		["sedan", Color(0.76, 0.79, 0.84), Vector3(-16.0, 0.25, -7.8), -PI * 0.5],
		["suv", Color(0.92, 0.44, 0.14), Vector3(-20.0, 0.25, 16.0), PI * 0.15],
		["sports", Color(0.84, 0.14, 0.16), Vector3(4.0, 0.25, -82.0), PI],
	]
	for i in range(fleet.size()):
		var f: Array = fleet[i]
		_create_vehicle(f[0], f[1], f[2], f[3], "Parked_%s_%d" % [f[0], i])


func _create_vehicle(kind: String, col: Color, pos: Vector3, yaw: float, node_name: String) -> Node:
	var v := CharacterBody3D.new()
	v.name = node_name
	v.set_script(VEHICLE_SCRIPT)
	v.set("vehicle_kind", kind)
	v.set("body_color", col)
	v.position = pos
	v.rotation.y = yaw
	add_child(v)
	return v


func _on_spawn_vehicle_requested(kind: String) -> void:
	if _summoned_vehicle != null and is_instance_valid(_summoned_vehicle):
		if GameState != null and GameState.current_vehicle == _summoned_vehicle:
			_summoned_vehicle.exit_vehicle()
		_summoned_vehicle.queue_free()

	var color_map := {
		"hatchback": Color(0.92, 0.94, 0.97),
		"sedan": Color(0.74, 0.78, 0.84),
		"suv": Color(0.94, 0.46, 0.14),
		"sports": Color(0.86, 0.12, 0.16),
		"motorcycle": Color(0.14, 0.16, 0.20),
		"scooter": Color(0.40, 0.82, 0.76),
	}
	var base_pos: Vector3 = _get_player_position()
	var col: Color = color_map.get(kind, Color(0.9, 0.9, 0.9))
	_summoned_vehicle = _create_vehicle(kind, col, base_pos + Vector3(3.4, 0.35, 0.0), 0.0, "Summoned_" + kind)
	if GameState != null:
		GameState.notify("Delivered %s beside you! Tap USE to drive." % kind.capitalize(), 3.2)

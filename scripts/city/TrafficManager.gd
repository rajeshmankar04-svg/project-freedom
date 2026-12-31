extends Node3D
## Lightweight living-city AI traffic manager.
## Drives auto-rickshaws, hatchbacks, sedans & a city bus along the ring highway and central axes,
## stopping at Rajkamal Chowk red lights and yielding to the player.

var _agents: Array[Dictionary] = []
var _city_world: Node = null


func _ready() -> void:
	_city_world = get_tree().get_first_node_in_group("city_world")
	_spawn_traffic()


func _spawn_traffic() -> void:
	var ring_cw := [
		Vector3(-73.0, 0.0, -73.0),
		Vector3(73.0, 0.0, -73.0),
		Vector3(73.0, 0.0, 73.0),
		Vector3(-73.0, 0.0, 73.0),
	]
	var ring_ccw := [
		Vector3(-79.0, 0.0, 79.0),
		Vector3(79.0, 0.0, 79.0),
		Vector3(79.0, 0.0, -79.0),
		Vector3(-79.0, 0.0, -79.0),
	]
	var ns_loop := [
		Vector3(3.0, 0.0, 68.0),
		Vector3(3.0, 0.0, -68.0),
		Vector3(-3.0, 0.0, -68.0),
		Vector3(-3.0, 0.0, 68.0),
	]
	var ew_loop := [
		Vector3(-68.0, 0.0, 2.5),
		Vector3(68.0, 0.0, 2.5),
		Vector3(68.0, 0.0, -2.5),
		Vector3(-68.0, 0.0, -2.5),
	]

	_add_agent("auto", Color(0.95, 0.78, 0.12), ring_cw, 0, 9.0, false)
	_add_agent("hatchback", Color(0.86, 0.88, 0.92), ring_cw, 2, 11.5, false)
	_add_agent("sedan", Color(0.24, 0.44, 0.72), ring_ccw, 0, 12.5, false)
	_add_agent("bus", Color(0.76, 0.14, 0.14), ring_ccw, 2, 8.5, false)
	_add_agent("auto", Color(0.95, 0.78, 0.12), ns_loop, 0, 8.2, true)
	_add_agent("hatchback", Color(0.82, 0.30, 0.24), ew_loop, 1, 9.6, true)


func _add_agent(kind: String, col: Color, path: Array, start_idx: int, speed: float, obey_chowk: bool) -> void:
	var n := Node3D.new()
	n.name = "Traffic_%s_%d" % [kind, _agents.size()]
	var built: Dictionary = VehicleModels.build_vehicle_visuals(kind, col)
	n.add_child(built["root"])
	n.position = path[start_idx]
	add_child(n)
	_agents.append({
		"node": n,
		"wheels": built["wheels"],
		"head_mat": built["head_mat"],
		"path": path,
		"idx": (start_idx + 1) % path.size(),
		"speed": speed,
		"obey_chowk": obey_chowk,
		"is_ns": path == [] or absf((path[1] - path[0]).z) > absf((path[1] - path[0]).x),
	})


func _physics_process(delta: float) -> void:
	var focus_pos: Vector3 = Vector3.ZERO
	if GameState != null and GameState.active_player != null:
		focus_pos = GameState.active_player.global_position
		if GameState.current_vehicle is Node3D:
			focus_pos = (GameState.current_vehicle as Node3D).global_position

	var ns_sig: int = _city_world.get_ns_signal_state() if _city_world != null and _city_world.has_method("get_ns_signal_state") else 0
	var ew_sig: int = _city_world.get_ew_signal_state() if _city_world != null and _city_world.has_method("get_ew_signal_state") else 0

	for a in _agents:
		var node: Node3D = a["node"]
		var path: Array = a["path"]
		var target: Vector3 = path[a["idx"]]
		var to_target: Vector3 = target - node.position
		to_target.y = 0.0
		var dist: float = to_target.length()
		var dir: Vector3 = to_target.normalized() if dist > 0.01 else Vector3.FORWARD

		var stopped: bool = false
		# Obey Rajkamal Chowk red signal when approaching the intersection
		if a["obey_chowk"] and node.position.length() > 7.5 and node.position.length() < 15.5:
			var toward_center: bool = dir.dot(-node.position.normalized()) > 0.6
			if toward_center:
				var axis_ns: bool = absf(dir.z) > absf(dir.x)
				if (axis_ns and ns_sig == 2) or (not axis_ns and ew_sig == 2):
					stopped = true

		# Yield gently if player/vehicle is right ahead
		var to_player: Vector3 = focus_pos - node.position
		to_player.y = 0.0
		if to_player.length() < 7.0 and to_player.normalized().dot(dir) > 0.72:
			stopped = true

		if not stopped:
			var spd: float = a["speed"]
			node.position += dir * spd * delta
			node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)
			for w in a["wheels"]:
				(w as Node3D).rotation.x -= spd * delta * 2.2
			if dist < 2.4:
				a["idx"] = (int(a["idx"]) + 1) % path.size()

		# Lightweight distance visibility culling for mobile GPUs
		node.visible = node.position.distance_to(focus_pos) < 135.0

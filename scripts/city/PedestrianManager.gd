extends Node3D
## Living city pedestrians & interactable shopkeepers with distance culling for Android.

const INTERACTABLE_SCRIPT = preload("res://scripts/world/InteractableProp.gd")
const HUMAN_VIS_SCRIPT = preload("res://scripts/player/PlaceholderHumanVisuals.gd")

var _walkers: Array[Dictionary] = []


func _ready() -> void:
	_spawn_shopkeepers()
	_spawn_pedestrians()


func _spawn_shopkeepers() -> void:
	var npcs := [
		["Chaiwala", Vector3(22.5, 0.12, -10.8), 0.0, "Talk to Chaiwala", "Namaste! Try the masala chai or grab a ride to Maltekdi Viewpoint!"],
		["KiranaOwner", Vector3(14.5, 0.12, -10.8), 0.0, "Talk to Shopkeeper", "Business is booming near Rajkamal Chowk today. Watch the traffic signals!"],
		["FuelAttendant", Vector3(-20.2, 0.12, 23.0), PI * 0.5, "Talk to Attendant", "Need a quick tune-up? Tap the red dispenser to repair & refuel for ₹50!"],
		["ChowkGuide", Vector3(3.8, 0.12, 14.0), PI * 0.1, "Talk to Guide", "Amravati tip: open the Mini-Map to see all 7 districts and your mission marker."],
	]
	for n in npcs:
		var holder := Node3D.new()
		holder.name = "NPC_" + n[0]
		holder.position = n[1]
		holder.rotation.y = n[2]
		add_child(holder)

		var vis := Node3D.new()
		vis.set_script(HUMAN_VIS_SCRIPT)
		holder.add_child(vis)

		var hit := StaticBody3D.new()
		hit.set_script(INTERACTABLE_SCRIPT)
		hit.set("prompt_text", n[3])
		hit.set("response_message", n[4])
		hit.collision_layer = 4
		hit.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.45
		cap.height = 1.8
		cs.shape = cap
		cs.position = Vector3(0.0, 0.9, 0.0)
		hit.add_child(cs)
		holder.add_child(hit)


func _spawn_pedestrians() -> void:
	var routes := [
		[Vector3(10.0, 0.12, -7.8), Vector3(52.0, 0.12, -7.8)],
		[Vector3(48.0, 0.12, -8.5), Vector3(12.0, 0.12, -8.5)],
		[Vector3(-10.0, 0.12, -7.8), Vector3(-52.0, 0.12, -7.8)],
		[Vector3(-7.8, 0.12, 10.0), Vector3(-7.8, 0.12, 54.0)],
		[Vector3(7.8, 0.12, 10.0), Vector3(7.8, 0.12, 52.0)],
		[Vector3(14.0, 0.12, 23.0), Vector3(36.0, 0.12, 23.0)],
		[Vector3(24.0, 0.12, 11.0), Vector3(24.0, 0.12, 35.0)],
		[Vector3(-24.0, 0.12, -92.0), Vector3(24.0, 0.12, -92.0)],
		[Vector3(-8.2, 0.12, -12.0), Vector3(-8.2, 0.12, -52.0)],
		[Vector3(8.2, 0.12, -12.0), Vector3(8.2, 0.12, -52.0)],
	]
	for i in range(routes.size()):
		var pts: Array = routes[i]
		var p := Node3D.new()
		p.name = "Pedestrian_%d" % i
		p.position = pts[0]
		add_child(p)
		var vis := Node3D.new()
		vis.set_script(HUMAN_VIS_SCRIPT)
		p.add_child(vis)
		_walkers.append({
			"node": p,
			"vis": vis,
			"a": pts[0],
			"b": pts[1],
			"to_b": true,
			"speed": randf_range(1.4, 2.2),
		})


func _process(delta: float) -> void:
	var focus: Vector3 = Vector3.ZERO
	if GameState != null and GameState.active_player != null:
		focus = GameState.active_player.global_position
		if GameState.current_vehicle is Node3D:
			focus = (GameState.current_vehicle as Node3D).global_position

	for w in _walkers:
		var node: Node3D = w["node"]
		var vis: Node3D = w["vis"]
		var d_cam: float = node.position.distance_to(focus)
		node.visible = d_cam < 85.0
		if not node.visible:
			continue

		var target: Vector3 = w["b"] if w["to_b"] else w["a"]
		var diff: Vector3 = target - node.position
		diff.y = 0.0
		if diff.length() < 0.8:
			w["to_b"] = not w["to_b"]
			continue
		var dir: Vector3 = diff.normalized()
		var spd: float = w["speed"]
		node.position += dir * spd * delta
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)
		if vis.has_method("update_procedural_animation"):
			vis.update_procedural_animation(delta, spd, true, false, 0.0)

@tool
extends Node3D
## Stage 1 placeholder human visual rig (faces -Z).
## Designed to be replaced cleanly in Stage 3 with a rigged .glb character model
## using AnimationPlayer / AnimationTree without touching PlayerController.gd.

var _anim_phase: float = 0.0
var _built: bool = false

var _body_root: Node3D
var _head_pivot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D


func _ready() -> void:
	_build_placeholder_character()


func update_procedural_animation(delta: float, horiz_speed: float, on_floor: bool, is_running: bool, vertical_vel: float) -> void:
	if not _built:
		return

	if not on_floor:
		var air_pose: float = clampf(vertical_vel * 0.08, -0.45, 0.45)
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.35 + air_pose, 10.0 * delta)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, -0.25 - air_pose, 10.0 * delta)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, -0.5, 10.0 * delta)
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.4, 10.0 * delta)
		_body_root.position.y = lerpf(_body_root.position.y, 0.04, 10.0 * delta)
		return

	if horiz_speed > 0.25:
		var freq: float = 11.5 if is_running else 7.8
		var amp: float = 0.72 if is_running else 0.45
		_anim_phase += delta * freq * clampf(horiz_speed / 4.6, 0.45, 1.55)

		var swing: float = sin(_anim_phase) * amp
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
		_left_arm.rotation.x = -swing * 0.85
		_right_arm.rotation.x = swing * 0.85
		_body_root.position.y = absf(cos(_anim_phase)) * (0.06 if is_running else 0.03)
		_body_root.rotation.x = lerpf(_body_root.rotation.x, -0.09 if is_running else -0.03, 10.0 * delta)
	else:
		_anim_phase += delta * 2.1
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, 12.0 * delta)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, 12.0 * delta)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, sin(_anim_phase) * 0.025, 8.0 * delta)
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, -sin(_anim_phase) * 0.025, 8.0 * delta)
		_body_root.position.y = lerpf(_body_root.position.y, sin(_anim_phase) * 0.012, 8.0 * delta)
		_body_root.rotation.x = lerpf(_body_root.rotation.x, 0.0, 10.0 * delta)


func _build_placeholder_character() -> void:
	var old_rig: Node = get_node_or_null("PlaceholderRig")
	if old_rig != null:
		remove_child(old_rig)
		old_rig.queue_free()

	var rig := Node3D.new()
	rig.name = "PlaceholderRig"
	add_child(rig)

	# Materials (warm Indian skin tone, casual cotton shirt, dark denim, sneakers)
	var mat_skin := _make_mat(Color(0.68, 0.47, 0.34), 0.72, 0.0)
	var mat_hair := _make_mat(Color(0.09, 0.08, 0.07), 0.85, 0.0)
	var mat_shirt := _make_mat(Color(0.14, 0.44, 0.58), 0.82, 0.0)
	var mat_collar := _make_mat(Color(0.88, 0.86, 0.82), 0.85, 0.0)
	var mat_jeans := _make_mat(Color(0.14, 0.19, 0.30), 0.90, 0.0)
	var mat_shoe := _make_mat(Color(0.20, 0.18, 0.17), 0.65, 0.05)
	var mat_sole := _make_mat(Color(0.85, 0.85, 0.83), 0.8, 0.0)
	var mat_eye := _make_mat(Color(0.06, 0.06, 0.06), 0.25, 0.0)

	# Soft ground contact shadow disc (helps depth perception on Low graphics)
	var shadow_mesh := MeshInstance3D.new()
	shadow_mesh.name = "ContactShadow"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.34
	disc.bottom_radius = 0.34
	disc.height = 0.01
	disc.radial_segments = 16
	shadow_mesh.mesh = disc
	var mat_shadow := StandardMaterial3D.new()
	mat_shadow.albedo_color = Color(0.02, 0.02, 0.03, 0.34)
	mat_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mesh.material_override = mat_shadow
	shadow_mesh.position = Vector3(0.0, 0.02, 0.0)
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(shadow_mesh)

	_body_root = Node3D.new()
	_body_root.name = "BodyRoot"
	rig.add_child(_body_root)

	# Pelvis / waist
	_add_box(_body_root, "Pelvis", Vector3(0.32, 0.16, 0.20), Vector3(0.0, 0.86, 0.0), mat_jeans)

	# Torso (shirt)
	_add_box(_body_root, "Torso", Vector3(0.36, 0.46, 0.22), Vector3(0.0, 1.15, 0.0), mat_shirt)
	_add_box(_body_root, "Collar", Vector3(0.18, 0.06, 0.18), Vector3(0.0, 1.39, 0.0), mat_collar)
	# Subtle front chest pocket so facing direction (-Z) is unmistakable
	_add_box(_body_root, "Pocket", Vector3(0.08, 0.09, 0.02), Vector3(-0.08, 1.22, -0.115), mat_collar)

	# Neck & Head (facing -Z)
	_add_cyl(_body_root, "Neck", 0.055, 0.055, 0.10, Vector3(0.0, 1.44, 0.0), mat_skin)

	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 1.56, 0.0)
	_body_root.add_child(_head_pivot)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.125
	head_mesh.height = 0.25
	head_mesh.radial_segments = 16
	head_mesh.rings = 10
	head.mesh = head_mesh
	head.material_override = mat_skin
	_head_pivot.add_child(head)

	# Hair cap
	_add_box(_head_pivot, "HairTop", Vector3(0.24, 0.10, 0.23), Vector3(0.0, 0.08, 0.015), mat_hair)
	_add_box(_head_pivot, "HairBack", Vector3(0.23, 0.16, 0.12), Vector3(0.0, 0.01, 0.075), mat_hair)
	# Eyes & nose on -Z face
	_add_box(_head_pivot, "EyeL", Vector3(0.028, 0.022, 0.015), Vector3(-0.045, 0.015, -0.118), mat_eye)
	_add_box(_head_pivot, "EyeR", Vector3(0.028, 0.022, 0.015), Vector3(0.045, 0.015, -0.118), mat_eye)
	_add_box(_head_pivot, "Nose", Vector3(0.026, 0.04, 0.03), Vector3(0.0, -0.015, -0.126), mat_skin)

	# Arms (pivoted at shoulders)
	_left_arm = _create_arm("LeftArm", Vector3(-0.245, 1.33, 0.0), mat_shirt, mat_skin)
	_right_arm = _create_arm("RightArm", Vector3(0.245, 1.33, 0.0), mat_shirt, mat_skin)
	_body_root.add_child(_left_arm)
	_body_root.add_child(_right_arm)

	# Legs (pivoted at hips)
	_left_leg = _create_leg("LeftLeg", Vector3(-0.095, 0.80, 0.0), mat_jeans, mat_shoe, mat_sole)
	_right_leg = _create_leg("RightLeg", Vector3(0.095, 0.80, 0.0), mat_jeans, mat_shoe, mat_sole)
	_body_root.add_child(_left_leg)
	_body_root.add_child(_right_leg)

	_built = true


func _create_arm(node_name: String, shoulder_pos: Vector3, mat_sleeve: Material, mat_skin: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = shoulder_pos
	_add_box(pivot, "Sleeve", Vector3(0.11, 0.24, 0.11), Vector3(0.0, -0.12, 0.0), mat_sleeve)
	_add_box(pivot, "Forearm", Vector3(0.088, 0.26, 0.088), Vector3(0.0, -0.35, 0.0), mat_skin)
	_add_box(pivot, "Hand", Vector3(0.08, 0.09, 0.06), Vector3(0.0, -0.50, 0.0), mat_skin)
	return pivot


func _create_leg(node_name: String, hip_pos: Vector3, mat_jeans: Material, mat_shoe: Material, mat_sole: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = hip_pos
	_add_box(pivot, "LegUpper", Vector3(0.135, 0.38, 0.14), Vector3(0.0, -0.19, 0.0), mat_jeans)
	_add_box(pivot, "LegLower", Vector3(0.12, 0.34, 0.125), Vector3(0.0, -0.53, 0.0), mat_jeans)
	_add_box(pivot, "Shoe", Vector3(0.125, 0.085, 0.22), Vector3(0.0, -0.74, -0.04), mat_shoe)
	_add_box(pivot, "Sole", Vector3(0.13, 0.025, 0.228), Vector3(0.0, -0.785, -0.04), mat_sole)
	return pivot


func _add_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node, node_name: String, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = h
	mesh.radial_segments = 12
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

class_name VehicleModels
extends RefCounted
## Procedural PBR 3D vehicle mesh builders for original Indian vehicles.
## All models face -Z (Godot forward).


static func build_vehicle_visuals(kind: String, body_color: Color) -> Dictionary:
	var root := Node3D.new()
	root.name = "ChassisVisual"

	var mat_body := _mat(body_color, 0.28, 0.35)
	var mat_dark := _mat(Color(0.11, 0.12, 0.14), 0.72, 0.20)
	var mat_glass := _mat(Color(0.18, 0.28, 0.38), 0.12, 0.45)
	var mat_chrome := _mat(Color(0.82, 0.84, 0.86), 0.22, 0.82)
	var mat_tire := _mat(Color(0.09, 0.09, 0.10), 0.88, 0.0)
	var mat_head := _emissive_mat(Color(1.0, 0.96, 0.82), Color(1.0, 0.94, 0.74), 0.25)
	var mat_tail := _emissive_mat(Color(0.75, 0.12, 0.10), Color(1.0, 0.15, 0.12), 0.25)

	var wheels: Array[Node3D] = []
	var is_bike: bool = (kind == "motorcycle" or kind == "scooter")

	match kind:
		"hatchback":
			_box(root, "Lower", Vector3(1.76, 0.62, 3.65), Vector3(0.0, 0.62, 0.0), mat_body)
			_box(root, "Cabin", Vector3(1.56, 0.62, 2.05), Vector3(0.0, 1.18, 0.24), mat_body)
			_box(root, "Glass", Vector3(1.58, 0.46, 1.85), Vector3(0.0, 1.18, 0.22), mat_glass)
			_box(root, "Grille", Vector3(1.10, 0.22, 0.08), Vector3(0.0, 0.56, -1.84), mat_dark)
			_add_lights(root, 0.62, 0.62, -1.83, 1.83, mat_head, mat_tail)
			wheels = _add_four_wheels(root, 0.86, 1.18, 0.34, 0.24, mat_tire, mat_chrome)
		"sedan":
			_box(root, "Lower", Vector3(1.82, 0.58, 4.35), Vector3(0.0, 0.60, 0.0), mat_body)
			_box(root, "Cabin", Vector3(1.62, 0.56, 2.15), Vector3(0.0, 1.12, 0.08), mat_body)
			_box(root, "Glass", Vector3(1.64, 0.42, 1.92), Vector3(0.0, 1.12, 0.08), mat_glass)
			_box(root, "Grille", Vector3(1.18, 0.22, 0.08), Vector3(0.0, 0.56, -2.18), mat_chrome)
			_add_lights(root, 0.66, 0.62, -2.18, 2.18, mat_head, mat_tail)
			wheels = _add_four_wheels(root, 0.90, 1.38, 0.34, 0.24, mat_tire, mat_chrome)
		"suv":
			_box(root, "Lower", Vector3(1.98, 0.78, 4.55), Vector3(0.0, 0.80, 0.0), mat_body)
			_box(root, "Cabin", Vector3(1.82, 0.76, 3.00), Vector3(0.0, 1.50, 0.26), mat_body)
			_box(root, "Glass", Vector3(1.84, 0.52, 2.68), Vector3(0.0, 1.50, 0.26), mat_glass)
			_box(root, "RoofRailL", Vector3(0.08, 0.09, 2.4), Vector3(-0.75, 1.93, 0.26), mat_dark)
			_box(root, "RoofRailR", Vector3(0.08, 0.09, 2.4), Vector3(0.75, 1.93, 0.26), mat_dark)
			_box(root, "BumperF", Vector3(2.02, 0.24, 0.18), Vector3(0.0, 0.48, -2.26), mat_dark)
			_add_lights(root, 0.72, 0.82, -2.28, 2.28, mat_head, mat_tail)
			wheels = _add_four_wheels(root, 0.98, 1.46, 0.42, 0.28, mat_tire, mat_chrome)
		"sports":
			_box(root, "Lower", Vector3(1.92, 0.48, 4.42), Vector3(0.0, 0.52, 0.0), mat_body)
			_box(root, "Cabin", Vector3(1.58, 0.44, 1.78), Vector3(0.0, 0.94, 0.15), mat_body)
			_box(root, "Glass", Vector3(1.60, 0.34, 1.56), Vector3(0.0, 0.94, 0.12), mat_glass)
			_box(root, "SpoilerWing", Vector3(1.78, 0.07, 0.32), Vector3(0.0, 1.02, 2.02), mat_dark)
			_box(root, "SpoilerL", Vector3(0.08, 0.28, 0.18), Vector3(-0.62, 0.88, 2.02), mat_dark)
			_box(root, "SpoilerR", Vector3(0.08, 0.28, 0.18), Vector3(0.62, 0.88, 2.02), mat_dark)
			_add_lights(root, 0.70, 0.54, -2.22, 2.22, mat_head, mat_tail)
			wheels = _add_four_wheels(root, 0.96, 1.42, 0.35, 0.28, mat_tire, mat_chrome)
		"auto":
			# Classic Indian 3-wheeler auto-rickshaw (green lower, yellow roof canopy)
			var mat_yellow := _mat(Color(0.95, 0.78, 0.10), 0.35, 0.15)
			var mat_green := _mat(Color(0.08, 0.46, 0.24), 0.35, 0.18)
			_box(root, "Lower", Vector3(1.36, 0.65, 2.48), Vector3(0.0, 0.58, 0.0), mat_green)
			_box(root, "Canopy", Vector3(1.32, 0.82, 2.02), Vector3(0.0, 1.28, 0.15), mat_yellow)
			_box(root, "Windshield", Vector3(1.16, 0.52, 0.08), Vector3(0.0, 1.18, -0.88), mat_glass)
			_add_lights(root, 0.0, 0.58, -1.26, 1.26, mat_head, mat_tail)
			wheels.append(_add_wheel(root, "WF", Vector3(0.0, 0.25, -1.04), 0.25, 0.18, mat_tire, mat_chrome))
			wheels.append(_add_wheel(root, "WRL", Vector3(-0.68, 0.25, 0.88), 0.25, 0.18, mat_tire, mat_chrome))
			wheels.append(_add_wheel(root, "WRR", Vector3(0.68, 0.25, 0.88), 0.25, 0.18, mat_tire, mat_chrome))
		"bus":
			var mat_stripe := _mat(Color(0.94, 0.94, 0.92), 0.42, 0.15)
			_box(root, "Body", Vector3(2.45, 2.35, 8.2), Vector3(0.0, 1.62, 0.0), mat_body)
			_box(root, "Stripe", Vector3(2.50, 0.52, 8.25), Vector3(0.0, 1.65, 0.0), mat_stripe)
			_box(root, "Glass", Vector3(2.49, 0.72, 7.6), Vector3(0.0, 2.22, 0.0), mat_glass)
			_add_lights(root, 0.92, 0.86, -4.12, 4.12, mat_head, mat_tail)
			wheels = _add_four_wheels(root, 1.22, 2.85, 0.46, 0.30, mat_tire, mat_chrome)
		"motorcycle":
			_box(root, "Frame", Vector3(0.26, 0.42, 1.62), Vector3(0.0, 0.62, 0.0), mat_dark)
			_box(root, "FuelTank", Vector3(0.36, 0.28, 0.68), Vector3(0.0, 0.92, -0.26), mat_body)
			_box(root, "Seat", Vector3(0.30, 0.14, 0.78), Vector3(0.0, 0.82, 0.38), mat_dark)
			_box(root, "Handlebar", Vector3(0.84, 0.07, 0.08), Vector3(0.0, 1.08, -0.62), mat_chrome)
			_box(root, "Fork", Vector3(0.20, 0.66, 0.12), Vector3(0.0, 0.68, -0.74), mat_chrome)
			_box(root, "Exhaust", Vector3(0.10, 0.10, 0.92), Vector3(0.20, 0.40, 0.52), mat_chrome)
			_add_lights(root, 0.0, 0.96, -0.76, 0.92, mat_head, mat_tail)
			wheels.append(_add_wheel(root, "WF", Vector3(0.0, 0.33, -0.82), 0.33, 0.12, mat_tire, mat_chrome))
			wheels.append(_add_wheel(root, "WR", Vector3(0.0, 0.33, 0.78), 0.33, 0.14, mat_tire, mat_chrome))
		"scooter":
			_box(root, "Floor", Vector3(0.46, 0.14, 0.95), Vector3(0.0, 0.38, -0.02), mat_dark)
			_box(root, "FrontApron", Vector3(0.48, 0.68, 0.28), Vector3(0.0, 0.72, -0.58), mat_body)
			_box(root, "RearBody", Vector3(0.50, 0.44, 0.92), Vector3(0.0, 0.62, 0.42), mat_body)
			_box(root, "Seat", Vector3(0.38, 0.14, 0.74), Vector3(0.0, 0.88, 0.36), mat_dark)
			_box(root, "Handlebar", Vector3(0.72, 0.08, 0.10), Vector3(0.0, 1.06, -0.56), mat_body)
			_add_lights(root, 0.0, 1.02, -0.68, 0.88, mat_head, mat_tail)
			wheels.append(_add_wheel(root, "WF", Vector3(0.0, 0.24, -0.68), 0.24, 0.12, mat_tire, mat_chrome))
			wheels.append(_add_wheel(root, "WR", Vector3(0.0, 0.24, 0.64), 0.24, 0.12, mat_tire, mat_chrome))
		_:
			_box(root, "Fallback", Vector3(1.8, 1.0, 3.6), Vector3(0.0, 0.7, 0.0), mat_body)

	return {
		"root": root,
		"wheels": wheels,
		"body_mat": mat_body,
		"head_mat": mat_head,
		"tail_mat": mat_tail,
		"is_bike": is_bike,
	}


static func _add_four_wheels(parent: Node, x: float, z: float, radius: float, width: float, mat_tire: Material, mat_rim: Material) -> Array[Node3D]:
	return [
		_add_wheel(parent, "WFL", Vector3(-x, radius, -z), radius, width, mat_tire, mat_rim),
		_add_wheel(parent, "WFR", Vector3(x, radius, -z), radius, width, mat_tire, mat_rim),
		_add_wheel(parent, "WRL", Vector3(-x, radius, z), radius, width, mat_tire, mat_rim),
		_add_wheel(parent, "WRR", Vector3(x, radius, z), radius, width, mat_tire, mat_rim),
	]


static func _add_wheel(parent: Node, w_name: String, pos: Vector3, radius: float, width: float, mat_tire: Material, mat_rim: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = w_name
	pivot.position = pos
	parent.add_child(pivot)

	var tire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = width
	cm.radial_segments = 12
	tire.mesh = cm
	tire.rotation.z = PI * 0.5
	tire.material_override = mat_tire
	pivot.add_child(tire)

	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = radius * 0.52
	hm.bottom_radius = radius * 0.52
	hm.height = width + 0.02
	hm.radial_segments = 10
	hub.mesh = hm
	hub.rotation.z = PI * 0.5
	hub.material_override = mat_rim
	pivot.add_child(hub)
	return pivot


static func _add_lights(parent: Node, x_off: float, y: float, z_front: float, z_back: float, mat_head: Material, mat_tail: Material) -> void:
	if x_off <= 0.01:
		_box(parent, "Headlight", Vector3(0.24, 0.16, 0.08), Vector3(0.0, y, z_front), mat_head)
		_box(parent, "Taillight", Vector3(0.24, 0.12, 0.08), Vector3(0.0, y - 0.06, z_back), mat_tail)
	else:
		_box(parent, "HeadL", Vector3(0.32, 0.16, 0.08), Vector3(-x_off, y, z_front), mat_head)
		_box(parent, "HeadR", Vector3(0.32, 0.16, 0.08), Vector3(x_off, y, z_front), mat_head)
		_box(parent, "TailL", Vector3(0.34, 0.14, 0.08), Vector3(-x_off, y, z_back), mat_tail)
		_box(parent, "TailR", Vector3(0.34, 0.14, 0.08), Vector3(x_off, y, z_back), mat_tail)


static func _box(parent: Node, b_name: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = b_name
	var mesh := BoxMesh.new()
	mesh.size = sz
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _emissive_mat(albedo: Color, emission_col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = emission_col
	m.emission_energy_multiplier = energy
	return m

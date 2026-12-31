@tool
extends Node3D
## Procedural Stage 1 Amravati-inspired city block prototype.
## Builds an authentic Indian intersection (inspired by Rajkamal Chowk / Badnera Road / Maltekdi)
## using shared PBR StandardMaterial3D instances and fast primitive colliders for Android.

const INTERACTABLE_SCRIPT = preload("res://scripts/world/InteractableProp.gd")

const WORLD_HALF_SIZE: float = 64.0
const ROAD_WIDTH_NS: float = 12.0   # Badnera / Main North-South Road
const ROAD_WIDTH_EW: float = 10.0   # Rajkamal Cross Street
const SIDEWALK_WIDTH: float = 2.6
const SIDEWALK_HEIGHT: float = 0.12

var _mats: Dictionary = {}
var _root: Node3D
var _signal_bulbs: Array[Dictionary] = []
var _signal_timer: float = 0.0
var _signal_phase: int = 0  # 0 = NS Green, 1 = NS Amber, 2 = EW Green, 3 = EW Amber


func _ready() -> void:
	_build_city_block()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _signal_bulbs.is_empty():
		return
	_signal_timer += delta
	var duration: float = 6.0 if (_signal_phase == 0 or _signal_phase == 2) else 2.0
	if _signal_timer >= duration:
		_signal_timer = 0.0
		_signal_phase = (_signal_phase + 1) % 4
		_update_traffic_signals()


func _build_city_block() -> void:
	var old_node: Node = get_node_or_null("GeneratedCity")
	if old_node != null:
		remove_child(old_node)
		old_node.queue_free()

	_signal_bulbs.clear()
	_init_materials()

	_root = Node3D.new()
	_root.name = "GeneratedCity"
	add_child(_root)

	_build_ground_and_roads()
	_build_crosswalks_and_sidewalks()
	_build_central_chowk_island()
	_build_ne_market_shops()
	_build_nw_residential_apartments()
	_build_se_garden_park()
	_build_sw_petrol_and_bus_stop()
	_build_streetlights_and_signals()
	_build_trees()
	_build_signage_and_barricades()
	_build_distant_hills()
	_update_traffic_signals()


func _init_materials() -> void:
	_mats.clear()
	_mats["ground_dust"] = _mat(Color(0.56, 0.50, 0.41), 0.96, 0.0)
	_mats["asphalt"] = _mat(Color(0.18, 0.19, 0.20), 0.88, 0.0)
	_mats["road_paint"] = _mat(Color(0.88, 0.85, 0.76), 0.78, 0.0)
	_mats["sidewalk"] = _mat(Color(0.66, 0.63, 0.58), 0.90, 0.0)
	_mats["curb_black"] = _mat(Color(0.14, 0.14, 0.15), 0.85, 0.0)
	_mats["curb_white"] = _mat(Color(0.90, 0.89, 0.85), 0.82, 0.0)
	_mats["grass"] = _mat(Color(0.28, 0.48, 0.22), 0.95, 0.0)
	_mats["park_path"] = _mat(Color(0.76, 0.67, 0.55), 0.90, 0.0)

	# Building stucco & accents (authentic Vidarbha palette)
	_mats["wall_cream"] = _mat(Color(0.88, 0.83, 0.73), 0.86, 0.0)
	_mats["wall_ochre"] = _mat(Color(0.84, 0.68, 0.44), 0.88, 0.0)
	_mats["wall_terracotta"] = _mat(Color(0.76, 0.42, 0.31), 0.87, 0.0)
	_mats["wall_mint"] = _mat(Color(0.70, 0.80, 0.74), 0.86, 0.0)
	_mats["wall_peach"] = _mat(Color(0.86, 0.72, 0.62), 0.86, 0.0)
	_mats["wall_sandstone"] = _mat(Color(0.78, 0.66, 0.50), 0.89, 0.0)
	_mats["concrete"] = _mat(Color(0.58, 0.57, 0.54), 0.92, 0.0)
	_mats["saffron"] = _mat(Color(0.92, 0.46, 0.14), 0.72, 0.0)

	# Shutters, awnings, metal, glass
	_mats["shutter_blue"] = _mat(Color(0.18, 0.32, 0.48), 0.52, 0.45)
	_mats["shutter_grey"] = _mat(Color(0.36, 0.39, 0.41), 0.55, 0.40)
	_mats["awning_red"] = _mat(Color(0.72, 0.18, 0.17), 0.78, 0.0)
	_mats["awning_green"] = _mat(Color(0.16, 0.50, 0.28), 0.78, 0.0)
	_mats["awning_blue"] = _mat(Color(0.16, 0.38, 0.66), 0.76, 0.0)
	_mats["metal_dark"] = _mat(Color(0.17, 0.19, 0.21), 0.45, 0.65)
	_mats["water_tank"] = _mat(Color(0.12, 0.13, 0.15), 0.48, 0.10)
	_mats["window_glass"] = _mat(Color(0.22, 0.34, 0.42), 0.16, 0.35)
	_mats["shop_glow"] = _emissive_mat(Color(1.0, 0.86, 0.60), Color(0.95, 0.76, 0.42), 0.75)
	_mats["lamp_glow"] = _emissive_mat(Color(1.0, 0.90, 0.68), Color(1.0, 0.85, 0.52), 1.6)
	_mats["fuel_red"] = _mat(Color(0.80, 0.16, 0.16), 0.42, 0.25)
	_mats["fuel_white"] = _mat(Color(0.92, 0.92, 0.90), 0.46, 0.15)
	_mats["yellow_bar"] = _mat(Color(0.92, 0.74, 0.16), 0.55, 0.1)

	# Trees & distant hills
	_mats["bark"] = _mat(Color(0.32, 0.23, 0.16), 0.95, 0.0)
	_mats["leaf_neem"] = _mat(Color(0.22, 0.42, 0.18), 0.90, 0.0)
	_mats["leaf_dark"] = _mat(Color(0.16, 0.33, 0.14), 0.92, 0.0)
	_mats["leaf_gulmohar"] = _mat(Color(0.84, 0.27, 0.14), 0.85, 0.0)
	_mats["hill_distant"] = _mat(Color(0.45, 0.50, 0.44), 0.98, 0.0)
	_mats["wood_crate"] = _mat(Color(0.55, 0.39, 0.24), 0.90, 0.0)


func _build_ground_and_roads() -> void:
	var group := Node3D.new()
	group.name = "GroundAndRoads"
	_root.add_child(group)

	# Base terrain ground plane (solid box for reliable collision)
	_add_static_box(group, "BaseGround", Vector3(140.0, 1.0, 140.0), Vector3(0.0, -0.5, 0.0), _mats["ground_dust"])

	# North-South main road (Badnera Rd / Rajkamal axis)
	_add_visual_box(group, "RoadNS", Vector3(ROAD_WIDTH_NS, 0.02, 128.0), Vector3(0.0, 0.01, 0.0), _mats["asphalt"])
	# East-West cross road
	_add_visual_box(group, "RoadEW", Vector3(128.0, 0.02, ROAD_WIDTH_EW), Vector3(0.0, 0.012, 0.0), _mats["asphalt"])

	# Dashed white center lines on NS road
	for z in range(-58, 60, 6):
		if abs(z) < 10:
			continue
		_add_visual_box(group, "DashNS_%d" % z, Vector3(0.22, 0.025, 2.8), Vector3(0.0, 0.018, float(z)), _mats["road_paint"])

	# Dashed white center lines on EW road
	for x in range(-58, 60, 6):
		if abs(x) < 11:
			continue
		_add_visual_box(group, "DashEW_%d" % x, Vector3(2.8, 0.025, 0.22), Vector3(float(x), 0.018, 0.0), _mats["road_paint"])


func _build_crosswalks_and_sidewalks() -> void:
	var group := Node3D.new()
	group.name = "SidewalksAndCrosswalks"
	_root.add_child(group)

	# Zebra crossings around the intersection
	for i in range(-4, 5):
		var offset: float = float(i) * 1.15
		_add_visual_box(group, "ZebraN_%d" % i, Vector3(0.55, 0.026, 2.6), Vector3(offset, 0.02, -9.2), _mats["road_paint"])
		_add_visual_box(group, "ZebraS_%d" % i, Vector3(0.55, 0.026, 2.6), Vector3(offset, 0.02, 9.2), _mats["road_paint"])
	for i in range(-3, 4):
		var offset_z: float = float(i) * 1.18
		_add_visual_box(group, "ZebraW_%d" % i, Vector3(2.6, 0.026, 0.55), Vector3(-10.2, 0.02, offset_z), _mats["road_paint"])
		_add_visual_box(group, "ZebraE_%d" % i, Vector3(2.6, 0.026, 0.55), Vector3(10.2, 0.02, offset_z), _mats["road_paint"])

	# Four quadrant sidewalks/pads (raised slightly with clean ramps at crossing edges)
	var half_ns: float = ROAD_WIDTH_NS * 0.5
	var half_ew: float = ROAD_WIDTH_EW * 0.5
	var pad_w: float = 52.0
	var pad_d: float = 52.0

	var quadrants := [
		["NE", Vector3(half_ns + pad_w * 0.5, SIDEWALK_HEIGHT * 0.5, -(half_ew + pad_d * 0.5))],
		["NW", Vector3(-(half_ns + pad_w * 0.5), SIDEWALK_HEIGHT * 0.5, -(half_ew + pad_d * 0.5))],
		["SE", Vector3(half_ns + pad_w * 0.5, SIDEWALK_HEIGHT * 0.5, half_ew + pad_d * 0.5)],
		["SW", Vector3(-(half_ns + pad_w * 0.5), SIDEWALK_HEIGHT * 0.5, half_ew + pad_d * 0.5)],
	]
	for q in quadrants:
		var q_name: String = q[0]
		var q_pos: Vector3 = q[1]
		_add_static_box(group, "QuadrantPad_" + q_name, Vector3(pad_w, SIDEWALK_HEIGHT, pad_d), q_pos, _mats["sidewalk"])

	# Invisible sloped curb ramps along road edges so walking onto footpaths never snags
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			# Ramp facing NS road (sloped along X)
			var rx_pos := Vector3(sx * (half_ns - 0.16), 0.0, sz * (half_ew + pad_d * 0.5))
			var ramp_ns := _add_invisible_wall(group, "RampNS_%d_%d" % [int(sx), int(sz)], Vector3(0.45, 0.08, pad_d), rx_pos)
			ramp_ns.rotation.z = sx * deg_to_rad(22.0)
			# Ramp facing EW road (sloped along Z)
			var rz_pos := Vector3(sx * (half_ns + pad_w * 0.5), 0.0, sz * (half_ew - 0.16))
			var ramp_ew := _add_invisible_wall(group, "RampEW_%d_%d" % [int(sx), int(sz)], Vector3(pad_w, 0.08, 0.45), rz_pos)
			ramp_ew.rotation.x = -sz * deg_to_rad(22.0)

	# Black/white curb striping along intersection corners
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for k in range(10):
				var mat_c: Material = _mats["curb_black"] if k % 2 == 0 else _mats["curb_white"]
				var z_pos: float = sz * (half_ew + 1.0 + float(k) * 2.0)
				_add_visual_box(group, "CurbNS_%d_%d_%d" % [int(sx), int(sz), k], Vector3(0.26, SIDEWALK_HEIGHT + 0.02, 2.0), Vector3(sx * (half_ns + 0.05), SIDEWALK_HEIGHT * 0.5, z_pos), mat_c)
				var x_pos: float = sx * (half_ns + 1.0 + float(k) * 2.0)
				_add_visual_box(group, "CurbEW_%d_%d_%d" % [int(sx), int(sz), k], Vector3(2.0, SIDEWALK_HEIGHT + 0.02, 0.26), Vector3(x_pos, SIDEWALK_HEIGHT * 0.5, sz * (half_ew + 0.05)), mat_c)


func _build_central_chowk_island() -> void:
	var group := Node3D.new()
	group.name = "RajkamalChowkIsland"
	_root.add_child(group)

	# Raised circular rotary island at (0, 0, 0)
	_add_static_cylinder(group, "IslandBase", 2.9, 3.05, 0.22, Vector3(0.0, 0.11, 0.0), _mats["curb_white"])
	_add_visual_cylinder(group, "IslandGrass", 2.55, 2.55, 0.25, Vector3(0.0, 0.125, 0.0), _mats["grass"])
	_add_visual_cylinder(group, "IslandRimBand", 3.07, 3.09, 0.09, Vector3(0.0, 0.07, 0.0), _mats["curb_black"])

	# Small heritage pedestal + saffron finial
	_add_static_box(group, "Pedestal", Vector3(1.1, 0.9, 1.1), Vector3(0.0, 0.65, 0.0), _mats["wall_sandstone"])
	_add_visual_box(group, "PedestalCap", Vector3(1.3, 0.14, 1.3), Vector3(0.0, 1.15, 0.0), _mats["saffron"])

	# Chowk signboard (facing South toward player spawn + North)
	_add_label_3d(group, "ChowkLabelS", "RAJKAMAL CHOWK\nAMRAVATI", Vector3(0.0, 2.05, 0.62), Vector3.ZERO, 42, Color(1.0, 0.96, 0.88))
	_add_label_3d(group, "ChowkLabelN", "RAJKAMAL CHOWK\nAMRAVATI", Vector3(0.0, 2.05, -0.62), Vector3(0.0, PI, 0.0), 42, Color(1.0, 0.96, 0.88))

	# Sign pole + interactive info plaque on the south edge of the island
	_add_visual_cylinder(group, "ChowkPole", 0.06, 0.06, 2.4, Vector3(0.0, 1.4, 0.0), _mats["metal_dark"])
	_add_interactable_box(
		group,
		"ChowkInfoPlaque",
		Vector3(0.85, 0.65, 0.15),
		Vector3(0.0, 1.05, 2.2),
		_mats["saffron"],
		"Read Chowk Board",
		"Rajkamal Chowk Prototype: inspired by the heart of Amravati, Maharashtra. Stage 2 expands this into full city districts!"
	)


func _build_ne_market_shops() -> void:
	var group := Node3D.new()
	group.name = "NE_MarketShops"
	_root.add_child(group)

	# Row of 4 Indian two-story commercial shop buildings facing South (-EW road) and West (NS road)
	var shops := [
		["AmbadeviKirana", Vector3(13.5, SIDEWALK_HEIGHT, -14.5), Vector3(7.2, 6.8, 8.2), _mats["wall_cream"], _mats["awning_green"], _mats["shutter_blue"], "AMBADEVI KIRANA", true],
		["VidarbhaChai", Vector3(21.0, SIDEWALK_HEIGHT, -14.5), Vector3(7.0, 6.4, 8.2), _mats["wall_ochre"], _mats["saffron"], _mats["shop_glow"], "VIDARBHA CHAI", false],
		["ShreeMedical", Vector3(28.5, SIDEWALK_HEIGHT, -14.5), Vector3(7.2, 7.2, 8.2), _mats["wall_mint"], _mats["awning_blue"], _mats["shutter_grey"], "SHREE MEDICAL", true],
		["OmElectronics", Vector3(36.0, SIDEWALK_HEIGHT, -14.5), Vector3(7.2, 6.8, 8.2), _mats["wall_peach"], _mats["awning_red"], _mats["shutter_blue"], "OM ELECTRONICS", true],
	]

	for s in shops:
		var b_name: String = s[0]
		var base_pos: Vector3 = s[1]
		var size: Vector3 = s[2]
		var wall_mat: Material = s[3]
		var awning_mat: Material = s[4]
		var shutter_mat: Material = s[5]
		var label_text: String = s[6]
		var shutter_closed: bool = s[7]

		var b_pos: Vector3 = base_pos + Vector3(0.0, size.y * 0.5, 0.0)
		_add_static_box(group, b_name, size, b_pos, wall_mat)

		# Rooftop parapet rim
		_add_visual_box(group, b_name + "_Parapet", Vector3(size.x + 0.25, 0.55, size.z + 0.25), base_pos + Vector3(0.0, size.y + 0.25, 0.0), _mats["concrete"])
		# Black rooftop water tank (classic Indian skyline silhouette)
		_add_visual_cylinder(group, b_name + "_Tank", 0.65, 0.65, 1.25, base_pos + Vector3(1.2, size.y + 0.9, -1.0), _mats["water_tank"])

		# Ground-floor shop shutter / glowing open storefront facing South (+Z)
		var front_z: float = base_pos.z + size.z * 0.5 + 0.06
		_add_visual_box(group, b_name + "_Shutter", Vector3(4.2, 2.7, 0.14), Vector3(base_pos.x, base_pos.y + 1.35, front_z), shutter_mat)
		# Slanted fabric awning over storefront
		var awning := _add_visual_box(group, b_name + "_Awning", Vector3(5.6, 0.12, 1.65), Vector3(base_pos.x, base_pos.y + 2.95, front_z + 0.72), awning_mat)
		awning.rotation.x = deg_to_rad(14.0)

		# Signboard fascia & Label3D
		_add_visual_box(group, b_name + "_Board", Vector3(5.8, 0.85, 0.18), Vector3(base_pos.x, base_pos.y + 3.62, front_z + 0.08), _mats["metal_dark"])
		_add_label_3d(group, b_name + "_Sign", label_text, Vector3(base_pos.x, base_pos.y + 3.62, front_z + 0.20), Vector3.ZERO, 30, Color(1.0, 0.94, 0.72))

		# First-floor windows + sunshade chajja
		for wx in [-1.8, 1.8]:
			_add_visual_box(group, "%s_Win_%d" % [b_name, int(wx)], Vector3(1.25, 1.15, 0.12), Vector3(base_pos.x + wx, base_pos.y + 5.15, front_z), _mats["window_glass"])
			_add_visual_box(group, "%s_Chajja_%d" % [b_name, int(wx)], Vector3(1.65, 0.10, 0.55), Vector3(base_pos.x + wx, base_pos.y + 5.75, front_z + 0.25), _mats["concrete"])

		# Interactive counter on Vidarbha Chai Stall
		if not shutter_closed:
			_add_interactable_box(
				group,
				"ChaiCounter",
				Vector3(2.8, 0.95, 0.85),
				Vector3(base_pos.x, base_pos.y + 0.475, front_z + 1.15),
				_mats["wood_crate"],
				"Order Masala Chai",
				"Vidarbha Chai Stall: Hot cutting chai is ₹10! Missions & money arrive in Stage 6."
			)
			# Small wooden bench
			_add_static_box(group, "ChaiBench", Vector3(1.8, 0.48, 0.52), Vector3(base_pos.x + 2.6, base_pos.y + 0.24, front_z + 1.6), _mats["wood_crate"])
		else:
			# Side display crates
			_add_static_box(group, b_name + "_Crate", Vector3(0.9, 0.6, 0.65), Vector3(base_pos.x - 2.3, base_pos.y + 0.3, front_z + 0.55), _mats["wood_crate"])

	# Side-facing corner block along NS road heading North
	_add_static_box(group, "NorthCornerArcade", Vector3(8.5, 9.6, 14.0), Vector3(13.8, SIDEWALK_HEIGHT + 4.8, -28.0), _mats["wall_terracotta"])
	_add_visual_box(group, "NorthCornerParapet", Vector3(8.8, 0.6, 14.3), Vector3(13.8, SIDEWALK_HEIGHT + 9.8, -28.0), _mats["wall_cream"])
	_add_visual_cylinder(group, "NorthCornerTank", 0.75, 0.75, 1.4, Vector3(15.0, SIDEWALK_HEIGHT + 10.6, -26.0), _mats["water_tank"])


func _build_nw_residential_apartments() -> void:
	var group := Node3D.new()
	group.name = "NW_Residential"
	_root.add_child(group)

	# Compound wall & main entry gate
	_add_static_box(group, "CompoundWallE", Vector3(0.35, 1.35, 22.0), Vector3(-9.5, SIDEWALK_HEIGHT + 0.675, -22.5), _mats["wall_sandstone"])
	_add_static_box(group, "CompoundWallS", Vector3(15.0, 1.35, 0.35), Vector3(-24.5, SIDEWALK_HEIGHT + 0.675, -11.5), _mats["wall_sandstone"])
	_add_static_box(group, "GatePillarL", Vector3(0.7, 2.2, 0.7), Vector3(-16.5, SIDEWALK_HEIGHT + 1.1, -11.5), _mats["wall_cream"])
	_add_static_box(group, "GatePillarR", Vector3(0.7, 2.2, 0.7), Vector3(-12.2, SIDEWALK_HEIGHT + 1.1, -11.5), _mats["wall_cream"])
	_add_label_3d(group, "AptGateLabel", "GULMOHAR\nAPARTMENTS", Vector3(-14.35, SIDEWALK_HEIGHT + 2.55, -11.2), Vector3.ZERO, 24, Color(0.95, 0.90, 0.78))

	# 3-story Indian apartment building
	var apt_pos := Vector3(-21.0, SIDEWALK_HEIGHT, -22.0)
	_add_static_box(group, "ApartmentMain", Vector3(16.0, 11.2, 11.5), apt_pos + Vector3(0.0, 5.6, 0.0), _mats["wall_peach"])
	_add_visual_box(group, "ApartmentRoofEdge", Vector3(16.5, 0.75, 12.0), apt_pos + Vector3(0.0, 11.55, 0.0), _mats["wall_cream"])

	# Balconies + railings on floors 1 and 2 facing South (+Z)
	for floor_idx in [1, 2]:
		var fy: float = SIDEWALK_HEIGHT + float(floor_idx) * 3.55
		for bx in [-4.8, 0.0, 4.8]:
			_add_visual_box(group, "BalSlab_%d_%d" % [floor_idx, int(bx)], Vector3(3.4, 0.18, 1.35), Vector3(apt_pos.x + bx, fy, apt_pos.z + 6.35), _mats["concrete"])
			_add_visual_box(group, "BalRail_%d_%d" % [floor_idx, int(bx)], Vector3(3.4, 0.95, 0.12), Vector3(apt_pos.x + bx, fy + 0.55, apt_pos.z + 6.95), _mats["wall_terracotta"])
			_add_visual_box(group, "BalDoor_%d_%d" % [floor_idx, int(bx)], Vector3(1.5, 2.1, 0.12), Vector3(apt_pos.x + bx, fy + 1.15, apt_pos.z + 5.78), _mats["window_glass"])

	# Two black Sintex-style tanks on roof
	_add_visual_cylinder(group, "AptTank1", 0.8, 0.8, 1.5, apt_pos + Vector3(-3.0, 12.5, -1.5), _mats["water_tank"])
	_add_visual_cylinder(group, "AptTank2", 0.8, 0.8, 1.5, apt_pos + Vector3(-1.0, 12.5, -1.5), _mats["water_tank"])

	# Adjacent smaller Indian house (mint green)
	_add_static_box(group, "RowHouse1", Vector3(10.0, 6.2, 10.0), Vector3(-36.5, SIDEWALK_HEIGHT + 3.1, -21.0), _mats["wall_mint"])
	_add_visual_box(group, "RowHouseRoof", Vector3(10.5, 0.45, 10.5), Vector3(-36.5, SIDEWALK_HEIGHT + 6.35, -21.0), _mats["wall_terracotta"])


func _build_se_garden_park() -> void:
	var group := Node3D.new()
	group.name = "SE_ShantiUdyanPark"
	_root.add_child(group)

	# Lush grass lawn inspired by Maltekdi / neighborhood gardens
	_add_visual_box(group, "ParkLawn", Vector3(30.0, 0.04, 30.0), Vector3(24.0, SIDEWALK_HEIGHT + 0.02, 23.0), _mats["grass"])
	# Cross-shaped walking footpath
	_add_visual_box(group, "ParkPathEW", Vector3(30.0, 0.055, 3.0), Vector3(24.0, SIDEWALK_HEIGHT + 0.028, 23.0), _mats["park_path"])
	_add_visual_box(group, "ParkPathNS", Vector3(3.0, 0.055, 30.0), Vector3(24.0, SIDEWALK_HEIGHT + 0.028, 23.0), _mats["park_path"])

	# Low perimeter garden walls leaving an open entrance at the West/North-West corner
	_add_static_box(group, "ParkWallS", Vector3(30.0, 0.9, 0.35), Vector3(24.0, SIDEWALK_HEIGHT + 0.45, 38.0), _mats["wall_sandstone"])
	_add_static_box(group, "ParkWallE", Vector3(0.35, 0.9, 30.0), Vector3(39.0, SIDEWALK_HEIGHT + 0.45, 23.0), _mats["wall_sandstone"])
	_add_static_box(group, "ParkWallN1", Vector3(10.0, 0.9, 0.35), Vector3(34.0, SIDEWALK_HEIGHT + 0.45, 8.0), _mats["wall_sandstone"])
	_add_static_box(group, "ParkWallW1", Vector3(0.35, 0.9, 14.0), Vector3(9.0, SIDEWALK_HEIGHT + 0.45, 31.0), _mats["wall_sandstone"])

	# Tasteful sandstone & saffron entrance arch ("SHANTI UDYAN")
	_add_static_box(group, "ArchPillarL", Vector3(0.75, 3.4, 0.75), Vector3(9.0, SIDEWALK_HEIGHT + 1.7, 15.0), _mats["wall_cream"])
	_add_static_box(group, "ArchPillarR", Vector3(0.75, 3.4, 0.75), Vector3(9.0, SIDEWALK_HEIGHT + 1.7, 20.5), _mats["wall_cream"])
	_add_static_box(group, "ArchBeam", Vector3(0.9, 0.9, 6.6), Vector3(9.0, SIDEWALK_HEIGHT + 3.65, 17.75), _mats["saffron"])
	_add_label_3d(group, "ParkArchSign", "SHANTI UDYAN", Vector3(8.5, SIDEWALK_HEIGHT + 3.65, 17.75), Vector3(0.0, -PI * 0.5, 0.0), 34, Color(1.0, 0.97, 0.90))

	# Concrete park benches
	_add_static_box(group, "Bench1", Vector3(2.2, 0.52, 0.65), Vector3(18.0, SIDEWALK_HEIGHT + 0.26, 20.5), _mats["concrete"])
	_add_static_box(group, "Bench2", Vector3(2.2, 0.52, 0.65), Vector3(29.0, SIDEWALK_HEIGHT + 0.26, 25.5), _mats["concrete"])

	# Small central ornamental pavilion pad
	_add_static_cylinder(group, "GazeboPad", 3.2, 3.3, 0.25, Vector3(24.0, SIDEWALK_HEIGHT + 0.125, 23.0), _mats["wall_sandstone"])
	for ang_deg in [45, 135, 225, 315]:
		var rad: float = deg_to_rad(float(ang_deg))
		_add_static_cylinder(group, "GazeboCol_%d" % ang_deg, 0.18, 0.2, 3.0, Vector3(24.0 + cos(rad) * 2.4, SIDEWALK_HEIGHT + 1.75, 23.0 + sin(rad) * 2.4), _mats["wall_cream"])
	_add_visual_cylinder(group, "GazeboRoof", 0.2, 3.7, 1.35, Vector3(24.0, SIDEWALK_HEIGHT + 3.9, 23.0), _mats["wall_terracotta"])


func _build_sw_petrol_and_bus_stop() -> void:
	var group := Node3D.new()
	group.name = "SW_PetrolAndBusStop"
	_root.add_child(group)

	# Roadside bus stop shelter facing East onto NS main road
	var bus_pos := Vector3(-8.4, SIDEWALK_HEIGHT, 18.5)
	_add_static_box(group, "BusBack", Vector3(0.18, 2.5, 5.2), bus_pos + Vector3(-1.1, 1.25, 0.0), _mats["metal_dark"])
	_add_visual_box(group, "BusRoof", Vector3(2.7, 0.16, 5.8), bus_pos + Vector3(0.0, 2.55, 0.0), _mats["awning_blue"])
	_add_static_box(group, "BusBench", Vector3(0.55, 0.48, 3.8), bus_pos + Vector3(-0.6, 0.24, 0.0), _mats["concrete"])
	_add_label_3d(group, "BusSign", "CITY BUS STOP", Vector3(bus_pos.x + 1.38, bus_pos.y + 2.55, bus_pos.z), Vector3(0.0, PI * 0.5, 0.0), 26, Color(1.0, 1.0, 1.0))

	# Mini Indian petrol pump station behind the plaza
	var pump_center := Vector3(-22.5, SIDEWALK_HEIGHT, 24.0)
	_add_visual_box(group, "PumpForecourt", Vector3(18.0, 0.04, 16.0), pump_center + Vector3(0.0, 0.02, 0.0), _mats["concrete"])
	# Red/white canopy
	_add_visual_box(group, "PumpCanopyTop", Vector3(13.5, 0.85, 9.0), pump_center + Vector3(0.0, 5.2, 0.0), _mats["fuel_red"])
	_add_visual_box(group, "PumpCanopyTrim", Vector3(13.7, 0.35, 9.2), pump_center + Vector3(0.0, 4.7, 0.0), _mats["fuel_white"])
	_add_label_3d(group, "PumpLabel", "BHARAT FUEL • PETROL / DIESEL", Vector3(pump_center.x, pump_center.y + 5.2, pump_center.z - 4.65), Vector3(0.0, PI, 0.0), 28, Color(1.0, 0.98, 0.92))
	_add_label_3d(group, "PumpLabelE", "BHARAT FUEL", Vector3(pump_center.x + 6.9, pump_center.y + 5.2, pump_center.z), Vector3(0.0, PI * 0.5, 0.0), 32, Color(1.0, 0.98, 0.92))

	# 4 canopy pillars + 2 fuel dispenser islands
	for px in [-5.0, 5.0]:
		for pz in [-3.0, 3.0]:
			_add_static_cylinder(group, "PumpPillar_%d_%d" % [int(px), int(pz)], 0.24, 0.26, 4.7, pump_center + Vector3(px, 2.35, pz), _mats["fuel_white"])
	for ix in [-2.6, 2.6]:
		_add_static_box(group, "FuelIsland_%d" % int(ix), Vector3(1.1, 1.55, 3.2), pump_center + Vector3(ix, 0.775, 0.0), _mats["fuel_red"])
		_add_visual_box(group, "FuelScreen_%d" % int(ix), Vector3(0.9, 0.45, 0.65), pump_center + Vector3(ix, 1.2, 0.0), _mats["fuel_white"])

	# Small station office building
	_add_static_box(group, "PumpOffice", Vector3(11.0, 3.6, 5.0), pump_center + Vector3(0.0, 1.8, 9.0), _mats["wall_cream"])
	_add_visual_box(group, "PumpOfficeWindow", Vector3(4.5, 1.2, 0.14), pump_center + Vector3(0.0, 1.8, 6.45), _mats["window_glass"])


func _build_streetlights_and_signals() -> void:
	var group := Node3D.new()
	group.name = "StreetlightsAndSignals"
	_root.add_child(group)

	# Streetlights lined along Badnera/Main NS Road
	var lamp_z_list := [-42.0, -24.0, 24.0, 42.0]
	for z in lamp_z_list:
		_add_streetlight(group, Vector3(-7.0, SIDEWALK_HEIGHT, z), 0.0)
		_add_streetlight(group, Vector3(7.0, SIDEWALK_HEIGHT, z), PI)

	# Two traffic signal poles at diagonal corners of Rajkamal Chowk
	_add_traffic_signal(group, "Signal_SW", Vector3(-6.9, SIDEWALK_HEIGHT, 6.8), 0.0, true)
	_add_traffic_signal(group, "Signal_NE", Vector3(6.9, SIDEWALK_HEIGHT, -6.8), PI * 0.5, false)


func _add_streetlight(parent: Node, pos: Vector3, yaw: float) -> void:
	var pole := Node3D.new()
	pole.position = pos
	pole.rotation.y = yaw
	parent.add_child(pole)

	_add_static_cylinder(pole, "Pole", 0.08, 0.11, 6.2, Vector3(0.0, 3.1, 0.0), _mats["metal_dark"])
	_add_visual_box(pole, "Arm", Vector3(1.8, 0.10, 0.10), Vector3(0.85, 6.05, 0.0), _mats["metal_dark"])
	_add_visual_box(pole, "LampHead", Vector3(0.65, 0.12, 0.28), Vector3(1.65, 5.95, 0.0), _mats["lamp_glow"])


func _add_traffic_signal(parent: Node, node_name: String, pos: Vector3, yaw: float, is_ns_axis: bool) -> void:
	var sig := Node3D.new()
	sig.name = node_name
	sig.position = pos
	sig.rotation.y = yaw
	parent.add_child(sig)

	_add_static_cylinder(sig, "Post", 0.09, 0.12, 4.6, Vector3(0.0, 2.3, 0.0), _mats["metal_dark"])
	_add_visual_box(sig, "Box", Vector3(0.42, 1.15, 0.34), Vector3(0.0, 4.2, 0.0), _mats["curb_black"])

	var red_mat := _emissive_mat(Color(0.25, 0.06, 0.06), Color(1.0, 0.12, 0.10), 0.1)
	var amber_mat := _emissive_mat(Color(0.25, 0.18, 0.04), Color(1.0, 0.72, 0.12), 0.1)
	var green_mat := _emissive_mat(Color(0.06, 0.22, 0.09), Color(0.14, 1.0, 0.35), 0.1)

	var offsets := [Vector3(0.0, 4.53, 0.18), Vector3(0.0, 4.2, 0.18), Vector3(0.0, 3.87, 0.18)]
	var mats_arr := [red_mat, amber_mat, green_mat]
	for i in range(3):
		var disc := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		sm.radial_segments = 10
		sm.rings = 6
		disc.mesh = sm
		disc.material_override = mats_arr[i]
		disc.position = offsets[i]
		sig.add_child(disc)

	_signal_bulbs.append({
		"is_ns": is_ns_axis,
		"red": red_mat,
		"amber": amber_mat,
		"green": green_mat,
	})


func _update_traffic_signals() -> void:
	for entry in _signal_bulbs:
		var is_ns: bool = entry["is_ns"]
		var r: StandardMaterial3D = entry["red"]
		var a: StandardMaterial3D = entry["amber"]
		var g: StandardMaterial3D = entry["green"]

		r.emission_energy_multiplier = 0.15
		a.emission_energy_multiplier = 0.15
		g.emission_energy_multiplier = 0.15

		if is_ns:
			match _signal_phase:
				0: g.emission_energy_multiplier = 2.6
				1: a.emission_energy_multiplier = 2.6
				_: r.emission_energy_multiplier = 2.6
		else:
			match _signal_phase:
				2: g.emission_energy_multiplier = 2.6
				3: a.emission_energy_multiplier = 2.6
				_: r.emission_energy_multiplier = 2.6


func _build_trees() -> void:
	var group := Node3D.new()
	group.name = "NeemAndGulmoharTrees"
	_root.add_child(group)

	# Mix of Neem (deep green) and Gulmohar (vibrant red-orange blossoms) typical of Amravati
	var tree_spots := [
		[Vector3(14.5, SIDEWALK_HEIGHT, 14.5), false, 1.15],
		[Vector3(31.0, SIDEWALK_HEIGHT, 14.5), true, 1.2],
		[Vector3(15.0, SIDEWALK_HEIGHT, 31.5), false, 1.05],
		[Vector3(32.5, SIDEWALK_HEIGHT, 32.0), false, 1.25],
		[Vector3(-12.5, SIDEWALK_HEIGHT, 34.0), true, 1.15],
		[Vector3(-11.5, SIDEWALK_HEIGHT, -34.0), false, 1.1],
		[Vector3(9.5, SIDEWALK_HEIGHT, -42.0), true, 1.0],
		[Vector3(-9.5, SIDEWALK_HEIGHT, 44.0), false, 1.1],
	]

	for i in range(tree_spots.size()):
		var pos: Vector3 = tree_spots[i][0]
		var is_gulmohar: bool = tree_spots[i][1]
		var sc: float = tree_spots[i][2]
		_add_tree(group, "Tree_%d" % i, pos, is_gulmohar, sc)


func _add_tree(parent: Node, node_name: String, base_pos: Vector3, is_gulmohar: bool, scale_f: float) -> void:
	var t := Node3D.new()
	t.name = node_name
	t.position = base_pos
	t.scale = Vector3.ONE * scale_f
	parent.add_child(t)

	_add_static_cylinder(t, "Trunk", 0.18, 0.28, 3.0, Vector3(0.0, 1.5, 0.0), _mats["bark"])
	var main_leaf: Material = _mats["leaf_gulmohar"] if is_gulmohar else _mats["leaf_neem"]
	var alt_leaf: Material = _mats["leaf_neem"] if is_gulmohar else _mats["leaf_dark"]

	_add_sphere(t, "CanopyMain", 1.85, Vector3(0.0, 3.85, 0.0), main_leaf)
	_add_sphere(t, "CanopySide1", 1.35, Vector3(1.15, 3.45, 0.55), alt_leaf)
	_add_sphere(t, "CanopySide2", 1.25, Vector3(-1.05, 3.55, -0.45), main_leaf)


func _build_signage_and_barricades() -> void:
	var group := Node3D.new()
	group.name = "DirectionSignsAndBarricades"
	_root.add_child(group)

	# Helpful Indian direction signboard near player spawn
	var sign_pos := Vector3(5.8, SIDEWALK_HEIGHT, 16.0)
	_add_static_cylinder(group, "DirPost", 0.06, 0.06, 2.7, sign_pos + Vector3(0.0, 1.35, 0.0), _mats["metal_dark"])
	_add_interactable_box(
		group,
		"DirectionBoard",
		Vector3(2.3, 0.95, 0.12),
		sign_pos + Vector3(0.0, 2.35, 0.0),
		_mats["awning_green"],
		"Check Directions",
		"← Rajapeth  |  ↑ Rajkamal Chowk / Maltekdi  |  → Badnera Road"
	)
	_add_label_3d(group, "DirBoardText", "↑ MALTEKDI\n← RAJAPETH   BADNERA RD →", sign_pos + Vector3(0.0, 2.35, 0.10), Vector3.ZERO, 19, Color(1.0, 1.0, 1.0))

	# Road-end safety barricades keeping player inside the Stage 1 playable block
	var ends := [
		["EndN", Vector3(0.0, 0.65, -56.0), Vector3(ROAD_WIDTH_NS + 6.0, 1.3, 1.0)],
		["EndS", Vector3(0.0, 0.65, 56.0), Vector3(ROAD_WIDTH_NS + 6.0, 1.3, 1.0)],
		["EndE", Vector3(56.0, 0.65, 0.0), Vector3(1.0, 1.3, ROAD_WIDTH_EW + 6.0)],
		["EndW", Vector3(-56.0, 0.65, 0.0), Vector3(1.0, 1.3, ROAD_WIDTH_EW + 6.0)],
	]
	for e in ends:
		_add_static_box(group, e[0], e[2], e[1], _mats["yellow_bar"])

	# Invisible boundary perimeter walls at +/-56m so player stays inside the city block
	var wall_h: float = 4.0
	_add_invisible_wall(group, "BoundN", Vector3(120.0, wall_h, 1.0), Vector3(0.0, wall_h * 0.5, -57.0))
	_add_invisible_wall(group, "BoundS", Vector3(120.0, wall_h, 1.0), Vector3(0.0, wall_h * 0.5, 57.0))
	_add_invisible_wall(group, "BoundE", Vector3(1.0, wall_h, 120.0), Vector3(57.0, wall_h * 0.5, 0.0))
	_add_invisible_wall(group, "BoundW", Vector3(1.0, wall_h, 120.0), Vector3(-57.0, wall_h * 0.5, 0.0))


func _build_distant_hills() -> void:
	# Subtle distant ridge silhouettes inspired by Maltekdi hills around Amravati
	var group := Node3D.new()
	group.name = "DistantMaltekdiHills"
	_root.add_child(group)

	var hills := [
		[Vector3(25.0, -3.0, -110.0), Vector3(95.0, 22.0, 32.0)],
		[Vector3(-65.0, -4.0, -105.0), Vector3(85.0, 17.0, 30.0)],
		[Vector3(105.0, -4.0, -25.0), Vector3(36.0, 18.0, 90.0)],
	]
	for i in range(hills.size()):
		var h_mesh := MeshInstance3D.new()
		h_mesh.name = "Hill_%d" % i
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 14
		sm.rings = 8
		h_mesh.mesh = sm
		h_mesh.scale = hills[i][1]
		h_mesh.position = hills[i][0]
		h_mesh.material_override = _mats["hill_distant"]
		h_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(h_mesh)


# --- Geometry helpers ---

func _add_visual_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_static_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	return body


func _add_interactable_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, mat: Material, prompt: String, response: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.set_script(INTERACTABLE_SCRIPT)
	body.set("prompt_text", prompt)
	body.set("response_message", response)
	body.position = pos
	body.collision_layer = 5  # Layer 1 (solid world) + Layer 3 (interactable)
	body.collision_mask = 0
	parent.add_child(body)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	return body


func _add_invisible_wall(parent: Node, node_name: String, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	return body


func _add_visual_cylinder(parent: Node, node_name: String, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = h
	mesh.radial_segments = 14
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_static_cylinder(parent: Node, node_name: String, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)

	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = h
	mesh.radial_segments = 14
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = maxf(top_r, bot_r)
	shape.height = h
	cs.shape = shape
	body.add_child(cs)
	return body


func _add_sphere(parent: Node, node_name: String, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.75
	mesh.radial_segments = 10
	mesh.rings = 6
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_label_3d(parent: Node, node_name: String, text: String, pos: Vector3, rot: Vector3, font_size: int, color: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.name = node_name
	lbl.text = text
	lbl.position = pos
	lbl.rotation = rot
	lbl.font_size = font_size
	lbl.modulate = color
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.08, 0.08, 0.08, 0.9)
	lbl.pixel_size = 0.012
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(lbl)
	return lbl


func _mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	return m


func _emissive_mat(albedo: Color, emission_color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = emission_color
	m.emission_energy_multiplier = energy
	return m

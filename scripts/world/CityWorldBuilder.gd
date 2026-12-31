@tool
extends Node3D
## Full 7-District Amravati-inspired Open World Builder for Project Freedom.
## Interconnected 260m x 260m map with central Rajkamal Chowk, Outer Ring Highway,
## Market Street, Rajapeth Residential, Shanti Udyan & Heritage Temple Precinct,
## Bharat Fuel & Bus Station, Vidarbha College, Agricultural Countryside & Maltekdi Viewpoint.

const INTERACTABLE_SCRIPT = preload("res://scripts/world/InteractableProp.gd")

const WORLD_HALF: float = 128.0
const RING_COORD: float = 76.0
const ROAD_W_NS: float = 12.0
const ROAD_W_EW: float = 10.0
const RING_W: float = 12.0
const SIDEWALK_H: float = 0.12

var _mats: Dictionary = {}
var _root: Node3D
var _signal_bulbs: Array[Dictionary] = []
var _signal_timer: float = 0.0
var _signal_phase: int = 0  # 0=NS green, 1=NS amber, 2=EW green, 3=EW amber

var lamp_materials: Array[StandardMaterial3D] = []
var road_materials: Array[StandardMaterial3D] = []
var window_materials: Array[StandardMaterial3D] = []

const LANDMARK_POINTS := {
	"Rajkamal Chowk": Vector3(0.0, 0.2, 0.0),
	"Market Street": Vector3(24.0, 0.2, -16.0),
	"Gulmohar Apartments": Vector3(-24.0, 0.2, -22.0),
	"Shanti Udyan Park": Vector3(28.0, 0.2, 26.0),
	"Ambadevi Precinct": Vector3(52.0, 0.2, 46.0),
	"Bharat Fuel": Vector3(-28.0, 0.2, 28.0),
	"Bus Station": Vector3(-48.0, 0.2, 20.0),
	"Vidarbha College": Vector3(0.0, 0.2, -98.0),
	"Countryside Farm": Vector3(-98.0, 0.2, 52.0),
	"Maltekdi Viewpoint": Vector3(102.0, 4.2, -32.0),
}


func _ready() -> void:
	add_to_group("city_world")
	_build_world()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _signal_bulbs.is_empty():
		return
	_signal_timer += delta
	var dur: float = 7.0 if (_signal_phase == 0 or _signal_phase == 2) else 2.2
	if _signal_timer >= dur:
		_signal_timer = 0.0
		_signal_phase = (_signal_phase + 1) % 4
		_update_traffic_signals()


func get_ns_signal_state() -> int:
	# 0=green, 1=amber, 2=red
	if _signal_phase == 0:
		return 0
	if _signal_phase == 1:
		return 1
	return 2


func get_ew_signal_state() -> int:
	if _signal_phase == 2:
		return 0
	if _signal_phase == 3:
		return 1
	return 2


func set_night_factor(night_0_to_1: float) -> void:
	var lamp_e: float = lerpf(0.8, 3.4, night_0_to_1)
	var win_e: float = lerpf(0.05, 1.35, night_0_to_1)
	for m in lamp_materials:
		m.emission_energy_multiplier = lamp_e
	for m in window_materials:
		m.emission_enabled = night_0_to_1 > 0.2
		m.emission_energy_multiplier = win_e


func set_rain_wetness(wet: bool) -> void:
	var r: float = 0.20 if wet else 0.88
	var spec: float = 0.85 if wet else 0.35
	for m in road_materials:
		m.roughness = r
		m.metallic = 0.18 if wet else 0.0
		m.metallic_specular = spec


func get_district_name(p: Vector3) -> String:
	if p.length() < 12.0:
		return "Rajkamal Chowk"
	if p.x > 84.0 and p.z < 10.0:
		return "Maltekdi Hills"
	if p.z < -82.0:
		return "Vidarbha College"
	if absf(p.x) > 84.0 or absf(p.z) > 84.0:
		return "Countryside"
	if p.x > 6.0 and p.z < -6.0:
		return "Market District"
	if p.x < -6.0 and p.z < -6.0:
		return "Rajapeth Residential"
	if p.x > 6.0 and p.z > 6.0:
		if p.x > 39.0 and p.z > 32.0:
			return "Ambadevi Precinct"
		return "Shanti Udyan"
	if p.x < -6.0 and p.z > 6.0:
		return "Badnera Rd Plaza"
	if absf(p.x) > 68.0 or absf(p.z) > 68.0:
		return "Ring Highway"
	return "Badnera Road"


func _build_world() -> void:
	var old_node: Node = get_node_or_null("GeneratedWorld")
	if old_node != null:
		remove_child(old_node)
		old_node.queue_free()

	_signal_bulbs.clear()
	lamp_materials.clear()
	road_materials.clear()
	window_materials.clear()
	_init_materials()

	_root = Node3D.new()
	_root.name = "GeneratedWorld"
	add_child(_root)

	_build_ground_and_road_grid()
	_build_sidewalk_pads()
	_build_central_chowk()
	_build_market_district()
	_build_residential_district()
	_build_park_and_temple_district()
	_build_transport_and_fuel_district()
	_build_educational_district()
	_build_countryside_and_highway_props()
	_build_maltekdi_viewpoint()
	_build_streetlights_and_signals()
	_build_trees()
	_build_world_boundaries()
	_update_traffic_signals()


func _init_materials() -> void:
	_mats.clear()
	_mats["ground_earth"] = _mat(Color(0.55, 0.49, 0.39), 0.96, 0.0)
	_mats["asphalt"] = _mat(Color(0.18, 0.19, 0.21), 0.88, 0.0)
	road_materials.append(_mats["asphalt"])
	_mats["road_paint"] = _mat(Color(0.90, 0.87, 0.78), 0.78, 0.0)
	_mats["sidewalk"] = _mat(Color(0.67, 0.64, 0.59), 0.90, 0.0)
	_mats["curb_black"] = _mat(Color(0.14, 0.14, 0.15), 0.86, 0.0)
	_mats["curb_white"] = _mat(Color(0.91, 0.90, 0.86), 0.82, 0.0)
	_mats["grass"] = _mat(Color(0.28, 0.50, 0.22), 0.95, 0.0)
	_mats["crop_gold"] = _mat(Color(0.68, 0.60, 0.22), 0.96, 0.0)
	_mats["crop_green"] = _mat(Color(0.24, 0.44, 0.17), 0.96, 0.0)
	_mats["park_path"] = _mat(Color(0.76, 0.67, 0.55), 0.90, 0.0)

	# Authentic Vidarbha architectural palette
	_mats["wall_cream"] = _mat(Color(0.89, 0.84, 0.74), 0.86, 0.0)
	_mats["wall_ochre"] = _mat(Color(0.85, 0.69, 0.44), 0.88, 0.0)
	_mats["wall_terracotta"] = _mat(Color(0.76, 0.41, 0.30), 0.87, 0.0)
	_mats["wall_mint"] = _mat(Color(0.70, 0.81, 0.74), 0.86, 0.0)
	_mats["wall_peach"] = _mat(Color(0.86, 0.72, 0.62), 0.86, 0.0)
	_mats["wall_sky"] = _mat(Color(0.68, 0.78, 0.86), 0.86, 0.0)
	_mats["wall_sandstone"] = _mat(Color(0.79, 0.65, 0.48), 0.88, 0.0)
	_mats["concrete"] = _mat(Color(0.58, 0.57, 0.54), 0.92, 0.0)
	_mats["saffron"] = _mat(Color(0.93, 0.46, 0.14), 0.70, 0.0)
	_mats["shutter_blue"] = _mat(Color(0.18, 0.32, 0.48), 0.50, 0.45)
	_mats["shutter_grey"] = _mat(Color(0.36, 0.39, 0.41), 0.54, 0.40)
	_mats["awning_red"] = _mat(Color(0.73, 0.18, 0.17), 0.78, 0.0)
	_mats["awning_green"] = _mat(Color(0.16, 0.50, 0.28), 0.78, 0.0)
	_mats["awning_blue"] = _mat(Color(0.16, 0.38, 0.66), 0.76, 0.0)
	_mats["metal_dark"] = _mat(Color(0.17, 0.19, 0.21), 0.45, 0.65)
	_mats["water_tank"] = _mat(Color(0.12, 0.13, 0.15), 0.48, 0.10)
	_mats["fuel_red"] = _mat(Color(0.82, 0.16, 0.16), 0.42, 0.22)
	_mats["fuel_white"] = _mat(Color(0.93, 0.93, 0.91), 0.46, 0.12)
	_mats["yellow_bar"] = _mat(Color(0.92, 0.74, 0.16), 0.55, 0.10)
	_mats["wood"] = _mat(Color(0.52, 0.36, 0.22), 0.90, 0.0)
	_mats["bark"] = _mat(Color(0.32, 0.23, 0.16), 0.95, 0.0)
	_mats["leaf_neem"] = _mat(Color(0.22, 0.43, 0.18), 0.90, 0.0)
	_mats["leaf_dark"] = _mat(Color(0.16, 0.33, 0.14), 0.92, 0.0)
	_mats["leaf_gulmohar"] = _mat(Color(0.84, 0.27, 0.14), 0.85, 0.0)
	_mats["hill_rock"] = _mat(Color(0.42, 0.47, 0.38), 0.96, 0.0)
	_mats["bus_red"] = _mat(Color(0.76, 0.14, 0.14), 0.42, 0.2)

	var win_mat := _mat(Color(0.22, 0.34, 0.44), 0.18, 0.30)
	win_mat.emission = Color(1.0, 0.84, 0.52)
	win_mat.emission_enabled = false
	_mats["window_glass"] = win_mat
	window_materials.append(win_mat)

	var shop_glow := _emissive_mat(Color(1.0, 0.86, 0.60), Color(0.98, 0.78, 0.42), 0.85)
	_mats["shop_glow"] = shop_glow
	lamp_materials.append(shop_glow)

	var lamp_glow := _emissive_mat(Color(1.0, 0.92, 0.72), Color(1.0, 0.84, 0.46), 1.4)
	_mats["lamp_glow"] = lamp_glow
	lamp_materials.append(lamp_glow)


func _build_ground_and_road_grid() -> void:
	var g := Node3D.new()
	g.name = "GroundAndRoads"
	_root.add_child(g)

	# Full terrain slab (280 x 280m)
	_add_static_box(g, "BaseGround", Vector3(280.0, 1.0, 280.0), Vector3(0.0, -0.5, 0.0), _mats["ground_earth"])

	# Central North-South (Badnera Rd) & East-West (Rajkamal Rd)
	_add_visual_box(g, "RoadNS_Main", Vector3(ROAD_W_NS, 0.02, 232.0), Vector3(0.0, 0.01, 0.0), _mats["asphalt"])
	_add_visual_box(g, "RoadEW_Main", Vector3(232.0, 0.02, ROAD_W_EW), Vector3(0.0, 0.012, 0.0), _mats["asphalt"])

	# Outer Ring Highway square at +/-76m
	var span: float = RING_COORD * 2.0 + RING_W
	_add_visual_box(g, "RingN", Vector3(span, 0.02, RING_W), Vector3(0.0, 0.014, -RING_COORD), _mats["asphalt"])
	_add_visual_box(g, "RingS", Vector3(span, 0.02, RING_W), Vector3(0.0, 0.014, RING_COORD), _mats["asphalt"])
	_add_visual_box(g, "RingE", Vector3(RING_W, 0.02, span), Vector3(RING_COORD, 0.014, 0.0), _mats["asphalt"])
	_add_visual_box(g, "RingW", Vector3(RING_W, 0.02, span), Vector3(-RING_COORD, 0.014, 0.0), _mats["asphalt"])

	# Lane markings on central axes
	for z in range(-106, 108, 8):
		if abs(z) < 10 or abs(abs(z) - 76) < 8:
			continue
		_add_visual_box(g, "DashNS_%d" % z, Vector3(0.22, 0.026, 3.4), Vector3(0.0, 0.02, float(z)), _mats["road_paint"])
	for x in range(-106, 108, 8):
		if abs(x) < 10 or abs(abs(x) - 76) < 8:
			continue
		_add_visual_box(g, "DashEW_%d" % x, Vector3(3.4, 0.026, 0.22), Vector3(float(x), 0.02, 0.0), _mats["road_paint"])

	# Highway ring lane markings
	for c in range(-64, 66, 10):
		if abs(c) < 10:
			continue
		_add_visual_box(g, "DashRN_%d" % c, Vector3(3.8, 0.026, 0.22), Vector3(float(c), 0.022, -RING_COORD), _mats["road_paint"])
		_add_visual_box(g, "DashRS_%d" % c, Vector3(3.8, 0.026, 0.22), Vector3(float(c), 0.022, RING_COORD), _mats["road_paint"])
		_add_visual_box(g, "DashRE_%d" % c, Vector3(0.22, 0.026, 3.8), Vector3(RING_COORD, 0.022, float(c)), _mats["road_paint"])
		_add_visual_box(g, "DashRW_%d" % c, Vector3(0.22, 0.026, 3.8), Vector3(-RING_COORD, 0.022, float(c)), _mats["road_paint"])

	# Zebra crossings around central chowk
	for i in range(-4, 5):
		var o: float = float(i) * 1.15
		_add_visual_box(g, "ZebraN_%d" % i, Vector3(0.55, 0.028, 2.5), Vector3(o, 0.02, -8.8), _mats["road_paint"])
		_add_visual_box(g, "ZebraS_%d" % i, Vector3(0.55, 0.028, 2.5), Vector3(o, 0.02, 8.8), _mats["road_paint"])
	for i in range(-3, 4):
		var oz: float = float(i) * 1.18
		_add_visual_box(g, "ZebraW_%d" % i, Vector3(2.5, 0.028, 0.55), Vector3(-9.8, 0.02, oz), _mats["road_paint"])
		_add_visual_box(g, "ZebraE_%d" % i, Vector3(2.5, 0.028, 0.55), Vector3(9.8, 0.02, oz), _mats["road_paint"])


func _build_sidewalk_pads() -> void:
	var g := Node3D.new()
	g.name = "SidewalkPads"
	_root.add_child(g)

	# 4 inner district blocks framed neatly between central roads (+/-6 NS, +/-5 EW) and ring road (+/-70)
	var inner_w_x: float = 64.0
	var inner_w_z: float = 65.0
	var quads := [
		["NE", Vector3(38.0, SIDEWALK_H * 0.5, -37.5)],
		["NW", Vector3(-38.0, SIDEWALK_H * 0.5, -37.5)],
		["SE", Vector3(38.0, SIDEWALK_H * 0.5, 37.5)],
		["SW", Vector3(-38.0, SIDEWALK_H * 0.5, 37.5)],
	]
	for q in quads:
		_add_static_box(g, "BlockPad_" + q[0], Vector3(inner_w_x, SIDEWALK_H, inner_w_z), q[1], _mats["sidewalk"])

	# Gentle sloped curb ramps along inner road edges so player and vehicles glide smoothly onto sidewalks
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var r_ns := _add_invisible_wall(g, "RampNS_%d_%d" % [int(sx), int(sz)], Vector3(0.45, 0.08, inner_w_z), Vector3(sx * 5.84, 0.0, sz * 37.5))
			r_ns.rotation.z = sx * deg_to_rad(22.0)
			var r_ew := _add_invisible_wall(g, "RampEW_%d_%d" % [int(sx), int(sz)], Vector3(inner_w_x, 0.08, 0.45), Vector3(sx * 38.0, 0.0, sz * 4.84))
			r_ew.rotation.x = -sz * deg_to_rad(22.0)

	# Curb striping near Rajkamal Chowk
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for k in range(8):
				var mc: Material = _mats["curb_black"] if k % 2 == 0 else _mats["curb_white"]
				_add_visual_box(g, "CurbNS_%d_%d_%d" % [int(sx), int(sz), k], Vector3(0.24, SIDEWALK_H + 0.02, 2.0), Vector3(sx * 6.05, SIDEWALK_H * 0.5, sz * (6.2 + float(k) * 2.0)), mc)
				_add_visual_box(g, "CurbEW_%d_%d_%d" % [int(sx), int(sz), k], Vector3(2.0, SIDEWALK_H + 0.02, 0.24), Vector3(sx * (7.2 + float(k) * 2.0), SIDEWALK_H * 0.5, sz * 5.05), mc)


func _build_central_chowk() -> void:
	var g := Node3D.new()
	g.name = "RajkamalChowk"
	_root.add_child(g)

	_add_static_cylinder(g, "IslandBase", 2.9, 3.05, 0.22, Vector3(0.0, 0.11, 0.0), _mats["curb_white"])
	_add_visual_cylinder(g, "IslandGrass", 2.55, 2.55, 0.25, Vector3(0.0, 0.125, 0.0), _mats["grass"])
	_add_visual_cylinder(g, "IslandRim", 3.07, 3.09, 0.09, Vector3(0.0, 0.07, 0.0), _mats["curb_black"])

	_add_static_box(g, "Pedestal", Vector3(1.2, 1.0, 1.2), Vector3(0.0, 0.7, 0.0), _mats["wall_sandstone"])
	_add_visual_box(g, "PedestalCap", Vector3(1.4, 0.14, 1.4), Vector3(0.0, 1.24, 0.0), _mats["saffron"])
	_add_visual_cylinder(g, "ChowkPole", 0.06, 0.06, 2.6, Vector3(0.0, 1.5, 0.0), _mats["metal_dark"])
	_add_visual_box(g, "FinialLamp", Vector3(0.45, 0.35, 0.45), Vector3(0.0, 2.85, 0.0), _mats["lamp_glow"])

	_add_label_3d(g, "ChowkLabelS", "RAJKAMAL CHOWK\nAMRAVATI", Vector3(0.0, 2.1, 0.65), Vector3.ZERO, 40, Color(1.0, 0.96, 0.88))
	_add_label_3d(g, "ChowkLabelN", "RAJKAMAL CHOWK\nAMRAVATI", Vector3(0.0, 2.1, -0.65), Vector3(0.0, PI, 0.0), 40, Color(1.0, 0.96, 0.88))

	_add_interactable_box(
		g,
		"ChowkGuidePlaque",
		Vector3(0.9, 0.7, 0.16),
		Vector3(0.0, 1.0, 2.3),
		_mats["saffron"],
		"Read City Guide",
		"Welcome to Amravati! Explore 7 districts, drive vehicles, visit Vidarbha Chai, Bharat Fuel, Ambadevi Precinct & Maltekdi Viewpoint."
	)


func _build_market_district() -> void:
	var g := Node3D.new()
	g.name = "District_Market"
	_root.add_child(g)

	var shops := [
		["AmbadeviKirana", Vector3(14.5, SIDEWALK_H, -15.0), Vector3(7.4, 7.0, 8.4), _mats["wall_cream"], _mats["awning_green"], _mats["shutter_blue"], "AMBADEVI KIRANA", false],
		["VidarbhaChai", Vector3(22.5, SIDEWALK_H, -15.0), Vector3(7.2, 6.4, 8.4), _mats["wall_ochre"], _mats["saffron"], _mats["shop_glow"], "VIDARBHA CHAI", false],
		["ShreeMedical", Vector3(30.5, SIDEWALK_H, -15.0), Vector3(7.4, 7.4, 8.4), _mats["wall_mint"], _mats["awning_blue"], _mats["shutter_grey"], "SHREE MEDICAL", true],
		["OmElectronics", Vector3(38.5, SIDEWALK_H, -15.0), Vector3(7.4, 6.8, 8.4), _mats["wall_peach"], _mats["awning_red"], _mats["shutter_blue"], "OM ELECTRONICS", true],
		["AmravatiBazaar", Vector3(49.5, SIDEWALK_H, -16.0), Vector3(12.0, 8.6, 10.5), _mats["wall_terracotta"], _mats["saffron"], _mats["shop_glow"], "AMRAVATI BAZAAR", false],
	]
	for s in shops:
		_build_shop_building(g, s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7])

	# Interactive counters
	_add_interactable_box(
		g, "ChaiCounter", Vector3(3.0, 0.96, 0.85), Vector3(22.5, SIDEWALK_H + 0.48, -9.5),
		_mats["wood"], "Masala Chai (₹10)", "Fresh hot masala chai at Vidarbha Chai! Feeling refreshed!"
	)
	_add_interactable_box(
		g, "KiranaCounter", Vector3(2.4, 0.92, 0.80), Vector3(14.5, SIDEWALK_H + 0.46, -9.5),
		_mats["wood"], "Pick Up Parcel", "Ambadevi Kirana parcel ready for delivery! Head north to Vidarbha College."
	)

	# Second row of market apartments behind main street
	_add_static_box(g, "MarketComplexN1", Vector3(15.0, 10.4, 11.0), Vector3(18.0, SIDEWALK_H + 5.2, -35.0), _mats["wall_cream"])
	_add_visual_box(g, "MarketComplexPar1", Vector3(15.4, 0.65, 11.4), Vector3(18.0, SIDEWALK_H + 10.6, -35.0), _mats["wall_terracotta"])
	_add_visual_cylinder(g, "MktTank1", 0.75, 0.75, 1.4, Vector3(15.0, SIDEWALK_H + 11.5, -35.0), _mats["water_tank"])
	_add_static_box(g, "MarketComplexN2", Vector3(18.0, 9.2, 12.0), Vector3(44.0, SIDEWALK_H + 4.6, -38.0), _mats["wall_sky"])
	_add_static_box(g, "MarketArcadeW", Vector3(11.0, 8.8, 16.0), Vector3(16.0, SIDEWALK_H + 4.4, -55.0), _mats["wall_ochre"])
	_add_static_box(g, "MarketDepotE", Vector3(16.0, 7.2, 14.0), Vector3(52.0, SIDEWALK_H + 3.6, -54.0), _mats["wall_sandstone"])


func _build_shop_building(parent: Node, b_name: String, base_pos: Vector3, size: Vector3, wall_mat: Material, awning_mat: Material, shutter_mat: Material, label_text: String, closed: bool) -> void:
	_add_static_box(parent, b_name, size, base_pos + Vector3(0.0, size.y * 0.5, 0.0), wall_mat)
	_add_visual_box(parent, b_name + "_Par", Vector3(size.x + 0.25, 0.55, size.z + 0.25), base_pos + Vector3(0.0, size.y + 0.25, 0.0), _mats["concrete"])
	var tank := _add_visual_cylinder(parent, b_name + "_Tank", 0.62, 0.62, 1.2, base_pos + Vector3(1.1, size.y + 0.9, -1.0), _mats["water_tank"])
	tank.visibility_range_end = 110.0

	var fz: float = base_pos.z + size.z * 0.5 + 0.06
	_add_visual_box(parent, b_name + "_Shut", Vector3(size.x * 0.6, 2.7, 0.14), Vector3(base_pos.x, base_pos.y + 1.35, fz), shutter_mat)
	var awning := _add_visual_box(parent, b_name + "_Awn", Vector3(size.x * 0.78, 0.12, 1.65), Vector3(base_pos.x, base_pos.y + 2.95, fz + 0.72), awning_mat)
	awning.rotation.x = deg_to_rad(14.0)
	_add_visual_box(parent, b_name + "_Brd", Vector3(size.x * 0.82, 0.85, 0.18), Vector3(base_pos.x, base_pos.y + 3.62, fz + 0.08), _mats["metal_dark"])
	_add_label_3d(parent, b_name + "_Lbl", label_text, Vector3(base_pos.x, base_pos.y + 3.62, fz + 0.20), Vector3.ZERO, 28, Color(1.0, 0.94, 0.72))

	for wx in [-size.x * 0.26, size.x * 0.26]:
		var win := _add_visual_box(parent, "%s_W_%d" % [b_name, int(wx * 10)], Vector3(1.25, 1.15, 0.12), Vector3(base_pos.x + wx, base_pos.y + 5.15, fz), _mats["window_glass"])
		win.visibility_range_end = 120.0
		_add_visual_box(parent, "%s_C_%d" % [b_name, int(wx * 10)], Vector3(1.65, 0.10, 0.55), Vector3(base_pos.x + wx, base_pos.y + 5.75, fz + 0.25), _mats["concrete"])

	if closed:
		_add_static_box(parent, b_name + "_Crate", Vector3(0.9, 0.6, 0.65), Vector3(base_pos.x - size.x * 0.34, base_pos.y + 0.3, fz + 0.55), _mats["wood"])


func _build_residential_district() -> void:
	var g := Node3D.new()
	g.name = "District_RajapethResidential"
	_root.add_child(g)

	# Compound wall & Gulmohar Apartments
	_add_static_box(g, "WallE", Vector3(0.35, 1.35, 22.0), Vector3(-9.5, SIDEWALK_H + 0.675, -22.5), _mats["wall_sandstone"])
	_add_static_box(g, "WallS", Vector3(14.0, 1.35, 0.35), Vector3(-25.0, SIDEWALK_H + 0.675, -11.5), _mats["wall_sandstone"])
	_add_label_3d(g, "AptLbl", "GULMOHAR\nAPARTMENTS", Vector3(-14.5, SIDEWALK_H + 2.55, -11.2), Vector3.ZERO, 24, Color(0.96, 0.90, 0.78))

	_build_apartment(g, "GulmoharApt", Vector3(-22.0, SIDEWALK_H, -22.0), Vector3(16.0, 11.4, 11.5), _mats["wall_peach"])
	_build_apartment(g, "RajapethHeights", Vector3(-48.0, SIDEWALK_H, -24.0), Vector3(15.0, 14.5, 12.0), _mats["wall_sky"])

	# Neighborhood row houses
	var houses := [
		["House1", Vector3(-20.0, SIDEWALK_H, -48.0), Vector3(11.0, 6.2, 10.0), _mats["wall_mint"], _mats["wall_terracotta"]],
		["House2", Vector3(-36.0, SIDEWALK_H, -48.0), Vector3(11.0, 6.8, 10.0), _mats["wall_cream"], _mats["awning_blue"]],
		["House3", Vector3(-52.0, SIDEWALK_H, -48.0), Vector3(11.0, 6.0, 10.0), _mats["wall_ochre"], _mats["wall_terracotta"]],
	]
	for h in houses:
		var pos: Vector3 = h[1]
		var sz: Vector3 = h[2]
		_add_static_box(g, h[0], sz, pos + Vector3(0.0, sz.y * 0.5, 0.0), h[3])
		_add_visual_box(g, h[0] + "_Roof", Vector3(sz.x + 0.4, 0.42, sz.z + 0.4), pos + Vector3(0.0, sz.y + 0.2, 0.0), h[4])
		_add_visual_box(g, h[0] + "_Door", Vector3(1.3, 2.2, 0.14), pos + Vector3(0.0, 1.1, sz.z * 0.5 + 0.05), _mats["wood"])
		_add_visual_box(g, h[0] + "_Win", Vector3(1.5, 1.2, 0.14), pos + Vector3(2.8, 2.1, sz.z * 0.5 + 0.05), _mats["window_glass"])


func _build_apartment(parent: Node, node_name: String, base_pos: Vector3, sz: Vector3, wall_mat: Material) -> void:
	_add_static_box(parent, node_name, sz, base_pos + Vector3(0.0, sz.y * 0.5, 0.0), wall_mat)
	_add_visual_box(parent, node_name + "_Edge", Vector3(sz.x + 0.5, 0.72, sz.z + 0.5), base_pos + Vector3(0.0, sz.y + 0.3, 0.0), _mats["wall_cream"])
	var floors: int = int(sz.y / 3.5)
	for fi in range(1, floors):
		var fy: float = base_pos.y + float(fi) * 3.45
		for bx in [-sz.x * 0.3, 0.0, sz.x * 0.3]:
			_add_visual_box(parent, "%s_BS_%d_%d" % [node_name, fi, int(bx)], Vector3(3.2, 0.18, 1.3), Vector3(base_pos.x + bx, fy, base_pos.z + sz.z * 0.5 + 0.62), _mats["concrete"])
			_add_visual_box(parent, "%s_BR_%d_%d" % [node_name, fi, int(bx)], Vector3(3.2, 0.92, 0.12), Vector3(base_pos.x + bx, fy + 0.52, base_pos.z + sz.z * 0.5 + 1.22), _mats["wall_terracotta"])
			_add_visual_box(parent, "%s_BD_%d_%d" % [node_name, fi, int(bx)], Vector3(1.4, 2.0, 0.12), Vector3(base_pos.x + bx, fy + 1.1, base_pos.z + sz.z * 0.5 + 0.05), _mats["window_glass"])
	_add_visual_cylinder(parent, node_name + "_T1", 0.78, 0.78, 1.4, base_pos + Vector3(-2.5, sz.y + 1.0, -1.0), _mats["water_tank"])
	_add_visual_cylinder(parent, node_name + "_T2", 0.78, 0.78, 1.4, base_pos + Vector3(-0.6, sz.y + 1.0, -1.0), _mats["water_tank"])


func _build_park_and_temple_district() -> void:
	var g := Node3D.new()
	g.name = "District_ParkAndTemple"
	_root.add_child(g)

	# Shanti Udyan Park
	_add_visual_box(g, "ParkLawn", Vector3(30.0, 0.04, 30.0), Vector3(24.0, SIDEWALK_H + 0.02, 23.0), _mats["grass"])
	_add_visual_box(g, "ParkPathEW", Vector3(30.0, 0.055, 3.0), Vector3(24.0, SIDEWALK_H + 0.028, 23.0), _mats["park_path"])
	_add_visual_box(g, "ParkPathNS", Vector3(3.0, 0.055, 30.0), Vector3(24.0, SIDEWALK_H + 0.028, 23.0), _mats["park_path"])
	_add_static_box(g, "ParkWallS", Vector3(30.0, 0.9, 0.35), Vector3(24.0, SIDEWALK_H + 0.45, 38.0), _mats["wall_sandstone"])
	_add_static_box(g, "ParkWallE", Vector3(0.35, 0.9, 30.0), Vector3(39.0, SIDEWALK_H + 0.45, 23.0), _mats["wall_sandstone"])
	_add_static_box(g, "ArchL", Vector3(0.75, 3.4, 0.75), Vector3(9.0, SIDEWALK_H + 1.7, 15.0), _mats["wall_cream"])
	_add_static_box(g, "ArchR", Vector3(0.75, 3.4, 0.75), Vector3(9.0, SIDEWALK_H + 1.7, 20.5), _mats["wall_cream"])
	_add_static_box(g, "ArchTop", Vector3(0.9, 0.9, 6.6), Vector3(9.0, SIDEWALK_H + 3.65, 17.75), _mats["saffron"])
	_add_label_3d(g, "ParkLbl", "SHANTI UDYAN", Vector3(8.5, SIDEWALK_H + 3.65, 17.75), Vector3(0.0, -PI * 0.5, 0.0), 32, Color(1.0, 0.97, 0.90))

	_add_static_box(g, "Bench1", Vector3(2.2, 0.52, 0.65), Vector3(18.0, SIDEWALK_H + 0.26, 20.5), _mats["concrete"])
	_add_static_box(g, "Bench2", Vector3(2.2, 0.52, 0.65), Vector3(29.0, SIDEWALK_H + 0.26, 25.5), _mats["concrete"])

	_add_static_cylinder(g, "GazeboPad", 3.2, 3.3, 0.25, Vector3(24.0, SIDEWALK_H + 0.125, 23.0), _mats["wall_sandstone"])
	for ang_deg in [45, 135, 225, 315]:
		var rad: float = deg_to_rad(float(ang_deg))
		_add_static_cylinder(g, "GazCol_%d" % ang_deg, 0.18, 0.2, 3.0, Vector3(24.0 + cos(rad) * 2.4, SIDEWALK_H + 1.75, 23.0 + sin(rad) * 2.4), _mats["wall_cream"])
	_add_visual_cylinder(g, "GazeboRoof", 0.2, 3.7, 1.35, Vector3(24.0, SIDEWALK_H + 3.9, 23.0), _mats["wall_terracotta"])

	# Original heritage temple precinct inspired by Ambadevi Temple surroundings (SE corner)
	var tc := Vector3(53.0, SIDEWALK_H, 50.0)
	_add_visual_box(g, "TempleCourtyard", Vector3(24.0, 0.06, 24.0), tc + Vector3(0.0, 0.03, 0.0), _mats["park_path"])
	_add_static_box(g, "TempleWallN", Vector3(18.0, 1.6, 0.4), tc + Vector3(0.0, 0.8, -11.8), _mats["wall_cream"])
	_add_static_box(g, "TemplePlinth", Vector3(11.0, 1.2, 11.0), tc + Vector3(0.0, 0.6, 0.0), _mats["wall_sandstone"])
	_add_static_box(g, "TempleSanctum", Vector3(8.0, 5.2, 8.0), tc + Vector3(0.0, 3.8, 0.0), _mats["wall_cream"])
	_add_visual_box(g, "TempleTrim", Vector3(8.4, 0.45, 8.4), tc + Vector3(0.0, 6.4, 0.0), _mats["saffron"])
	# Stepped shikhara spire
	_add_visual_box(g, "Shikhara1", Vector3(6.2, 2.2, 6.2), tc + Vector3(0.0, 7.6, 0.0), _mats["wall_sandstone"])
	_add_visual_box(g, "Shikhara2", Vector3(4.2, 2.2, 4.2), tc + Vector3(0.0, 9.8, 0.0), _mats["saffron"])
	_add_visual_box(g, "Shikhara3", Vector3(2.4, 1.8, 2.4), tc + Vector3(0.0, 11.8, 0.0), _mats["wall_cream"])
	_add_visual_cylinder(g, "Kalash", 0.08, 0.45, 1.3, tc + Vector3(0.0, 13.3, 0.0), _mats["yellow_bar"])
	_add_label_3d(g, "TempleLbl", "AMBADEVI PRECINCT", tc + Vector3(0.0, 5.2, -4.18), Vector3(0.0, PI, 0.0), 28, Color(1.0, 0.96, 0.85))
	_add_interactable_box(
		g, "TempleBellPlaque", Vector3(1.1, 0.9, 0.25), tc + Vector3(0.0, 1.5, -6.2),
		_mats["saffron"], "Visit Precinct", "Peaceful Ambadevi-inspired heritage courtyard. A jewel of Amravati!"
	)


func _build_transport_and_fuel_district() -> void:
	var g := Node3D.new()
	g.name = "District_TransportFuel"
	_root.add_child(g)

	# Roadside bus stop shelter
	var bs := Vector3(-8.4, SIDEWALK_H, 18.5)
	_add_static_box(g, "BusBack", Vector3(0.18, 2.5, 5.2), bs + Vector3(-1.1, 1.25, 0.0), _mats["metal_dark"])
	_add_visual_box(g, "BusRoof", Vector3(2.7, 0.16, 5.8), bs + Vector3(0.0, 2.55, 0.0), _mats["awning_blue"])
	_add_static_box(g, "BusBench", Vector3(0.55, 0.48, 3.8), bs + Vector3(-0.6, 0.24, 0.0), _mats["concrete"])
	_add_label_3d(g, "BusStopLbl", "CITY BUS STOP", bs + Vector3(1.38, 2.55, 0.0), Vector3(0.0, PI * 0.5, 0.0), 24, Color.WHITE)

	# Bharat Fuel station (interactable refuel & repair!)
	var pc := Vector3(-24.0, SIDEWALK_H, 24.0)
	_add_visual_box(g, "PumpPad", Vector3(19.0, 0.04, 16.0), pc + Vector3(0.0, 0.02, 0.0), _mats["concrete"])
	_add_visual_box(g, "PumpCanopy", Vector3(14.0, 0.85, 9.2), pc + Vector3(0.0, 5.2, 0.0), _mats["fuel_red"])
	_add_visual_box(g, "PumpTrim", Vector3(14.2, 0.35, 9.4), pc + Vector3(0.0, 4.7, 0.0), _mats["fuel_white"])
	_add_label_3d(g, "PumpLbl", "BHARAT FUEL • PETROL / REPAIR", pc + Vector3(0.0, 5.2, -4.75), Vector3(0.0, PI, 0.0), 26, Color(1.0, 0.98, 0.92))
	for px in [-5.2, 5.2]:
		for pz in [-3.1, 3.1]:
			_add_static_cylinder(g, "PumpP_%d_%d" % [int(px), int(pz)], 0.24, 0.26, 4.7, pc + Vector3(px, 2.35, pz), _mats["fuel_white"])
	for ix in [-2.6, 2.6]:
		_add_interactable_box(
			g, "FuelDispenser_%d" % int(ix), Vector3(1.2, 1.55, 3.2), pc + Vector3(ix, 0.775, 0.0),
			_mats["fuel_red"], "Refuel / Repair (₹50)", "Vehicle serviced & refueled at Bharat Fuel!"
		)
	_add_static_box(g, "PumpOffice", Vector3(11.0, 3.6, 5.0), pc + Vector3(0.0, 1.8, 9.0), _mats["wall_cream"])

	# Bus station depot & parked red ST-inspired city bus (SW outer quadrant)
	var bdep := Vector3(-50.0, SIDEWALK_H, 28.0)
	_add_static_box(g, "BusDepotHall", Vector3(18.0, 5.2, 10.0), bdep + Vector3(0.0, 2.6, 12.0), _mats["wall_cream"])
	_add_visual_box(g, "BusDepotBayRoof", Vector3(20.0, 0.28, 11.0), bdep + Vector3(0.0, 4.6, 0.0), _mats["awning_red"])
	_add_label_3d(g, "BusDepotLbl", "AMRAVATI BUS STATION", bdep + Vector3(0.0, 5.4, -5.6), Vector3(0.0, PI, 0.0), 30, Color(1.0, 0.96, 0.88))
	# Static decorative parked bus
	_add_static_box(g, "ParkedBusBody", Vector3(2.5, 2.5, 9.2), bdep + Vector3(-5.0, 1.65, -1.0), _mats["bus_red"])
	_add_visual_box(g, "ParkedBusStripe", Vector3(2.56, 0.65, 9.26), bdep + Vector3(-5.0, 1.9, -1.0), _mats["fuel_white"])
	_add_visual_box(g, "ParkedBusWind", Vector3(2.2, 0.85, 0.14), bdep + Vector3(-5.0, 2.2, -5.62), _mats["window_glass"])

	# Industrial workshop warehouse
	_add_static_box(g, "WorkshopShed", Vector3(22.0, 6.4, 13.0), Vector3(-48.0, SIDEWALK_H + 3.2, 56.0), _mats["shutter_grey"])
	_add_visual_box(g, "WorkshopRoof", Vector3(23.0, 0.4, 13.8), Vector3(-48.0, SIDEWALK_H + 6.5, 56.0), _mats["awning_blue"])


func _build_educational_district() -> void:
	var g := Node3D.new()
	g.name = "District_Educational"
	_root.add_child(g)

	var cc := Vector3(0.0, 0.0, -100.0)
	_add_visual_box(g, "CampusLawn", Vector3(84.0, 0.05, 32.0), cc + Vector3(0.0, 0.025, 0.0), _mats["grass"])
	_add_static_box(g, "CollegeMain", Vector3(38.0, 9.4, 12.0), cc + Vector3(0.0, 4.7, -8.0), _mats["wall_cream"])
	_add_visual_box(g, "CollegeBand", Vector3(38.6, 0.8, 12.6), cc + Vector3(0.0, 9.6, -8.0), _mats["wall_terracotta"])
	_add_label_3d(g, "CollegeLbl", "VIDARBHA COLLEGE • AMRAVATI", cc + Vector3(0.0, 6.8, -1.8), Vector3.ZERO, 38, Color(1.0, 0.96, 0.84))
	for wx in range(-14, 16, 7):
		_add_visual_box(g, "ColWin1_%d" % wx, Vector3(3.4, 1.5, 0.14), cc + Vector3(float(wx), 3.0, -1.94), _mats["window_glass"])
		_add_visual_box(g, "ColWin2_%d" % wx, Vector3(3.4, 1.5, 0.14), cc + Vector3(float(wx), 6.2, -1.94), _mats["window_glass"])

	# Flagpole & interactable campus gate board
	_add_static_cylinder(g, "FlagPole", 0.07, 0.1, 8.0, cc + Vector3(-24.0, 4.0, 6.0), _mats["fuel_white"])
	_add_interactable_box(
		g, "CollegeBoard", Vector3(1.6, 1.1, 0.22), cc + Vector3(10.0, 1.0, 11.0),
		_mats["awning_green"], "Campus Notice", "Vidarbha College of Arts & Science — Educational District."
	)


func _build_countryside_and_highway_props() -> void:
	var g := Node3D.new()
	g.name = "District_Countryside"
	_root.add_child(g)

	# Agricultural crop fields along South and West outer edges
	var fields := [
		[Vector3(-42.0, 0.03, 102.0), Vector3(56.0, 0.06, 26.0), _mats["crop_green"]],
		[Vector3(38.0, 0.03, 102.0), Vector3(58.0, 0.06, 26.0), _mats["crop_gold"]],
		[Vector3(-102.0, 0.03, -24.0), Vector3(28.0, 0.06, 52.0), _mats["crop_green"]],
		[Vector3(-102.0, 0.03, 44.0), Vector3(28.0, 0.06, 48.0), _mats["crop_gold"]],
	]
	for i in range(fields.size()):
		_add_visual_box(g, "FarmField_%d" % i, fields[i][1], fields[i][0], fields[i][2])

	# Village farmhouse & huts (SW outer)
	_add_static_box(g, "Farmhouse", Vector3(10.0, 4.4, 8.0), Vector3(-100.0, 2.2, 56.0), _mats["wall_ochre"])
	_add_visual_box(g, "FarmRoof", Vector3(11.0, 0.5, 9.0), Vector3(-100.0, 4.65, 56.0), _mats["wall_terracotta"])
	_add_static_box(g, "VillageHut", Vector3(7.0, 3.6, 6.0), Vector3(-98.0, 1.8, 38.0), _mats["wall_cream"])
	_add_visual_box(g, "HutRoof", Vector3(7.8, 0.45, 6.8), Vector3(-98.0, 3.85, 38.0), _mats["crop_gold"])

	# Highway mileposts
	for m in [-60.0, -30.0, 30.0, 60.0]:
		_add_static_box(g, "MileN_%d" % int(m), Vector3(0.45, 1.0, 0.25), Vector3(m, 0.5, -83.5), _mats["yellow_bar"])
		_add_static_box(g, "MileS_%d" % int(m), Vector3(0.45, 1.0, 0.25), Vector3(m, 0.5, 83.5), _mats["yellow_bar"])


func _build_maltekdi_viewpoint() -> void:
	var g := Node3D.new()
	g.name = "District_MaltekdiHills"
	_root.add_child(g)

	# Drive-up gentle ramp road leading up to the Maltekdi overlook platform
	var ramp := _add_static_box(g, "MaltekdiRamp", Vector3(14.0, 1.2, 30.0), Vector3(102.0, 1.4, -3.0), _mats["asphalt"])
	ramp.rotation.x = deg_to_rad(8.0)

	# Raised hilltop viewpoint deck overlooking Amravati
	_add_static_box(g, "MaltekdiDeck", Vector3(26.0, 4.0, 32.0), Vector3(102.0, 2.0, -32.0), _mats["hill_rock"])
	_add_visual_box(g, "ViewPaving", Vector3(24.0, 0.12, 30.0), Vector3(102.0, 4.06, -32.0), _mats["sidewalk"])
	_add_static_box(g, "ViewRailW", Vector3(0.4, 1.0, 28.0), Vector3(90.2, 4.5, -32.0), _mats["saffron"])
	_add_label_3d(g, "ViewLbl", "MALTEKDI VIEWPOINT", Vector3(94.0, 6.2, -32.0), Vector3(0.0, -PI * 0.5, 0.0), 36, Color(1.0, 0.96, 0.84))
	_add_interactable_box(
		g, "ViewSign", Vector3(1.2, 1.0, 0.25), Vector3(94.0, 4.8, -26.0),
		_mats["awning_green"], "Enjoy View", "Panoramic view of Project Freedom's Amravati skyline & Vidarbha hills!"
	)

	# Distant dramatic mountain silhouettes around horizon
	var peaks := [
		[Vector3(145.0, -6.0, -90.0), Vector3(88.0, 38.0, 75.0)],
		[Vector3(150.0, -6.0, 60.0), Vector3(72.0, 26.0, 88.0)],
		[Vector3(-45.0, -6.0, -165.0), Vector3(130.0, 30.0, 56.0)],
		[Vector3(65.0, -6.0, -165.0), Vector3(120.0, 36.0, 56.0)],
	]
	for i in range(peaks.size()):
		var hm := MeshInstance3D.new()
		hm.name = "HorizonHill_%d" % i
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 14
		sm.rings = 8
		hm.mesh = sm
		hm.scale = peaks[i][1]
		hm.position = peaks[i][0]
		hm.material_override = _mats["hill_rock"]
		hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(hm)


func _build_streetlights_and_signals() -> void:
	var g := Node3D.new()
	g.name = "StreetlightsAndSignals"
	_root.add_child(g)

	for z in [-52.0, -28.0, 28.0, 52.0]:
		_add_streetlight(g, Vector3(-7.0, SIDEWALK_H, z), 0.0)
		_add_streetlight(g, Vector3(7.0, SIDEWALK_H, z), PI)
	for x in [-52.0, -28.0, 28.0, 52.0]:
		_add_streetlight(g, Vector3(x, SIDEWALK_H, -6.0), PI * 0.5)
		_add_streetlight(g, Vector3(x, SIDEWALK_H, 6.0), -PI * 0.5)

	_add_traffic_signal(g, "Signal_SW", Vector3(-6.9, SIDEWALK_H, 6.8), 0.0, true)
	_add_traffic_signal(g, "Signal_NE", Vector3(6.9, SIDEWALK_H, -6.8), PI * 0.5, false)


func _add_streetlight(parent: Node, pos: Vector3, yaw: float) -> void:
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = yaw
	parent.add_child(p)
	_add_static_cylinder(p, "Pole", 0.08, 0.11, 6.2, Vector3(0.0, 3.1, 0.0), _mats["metal_dark"])
	var arm := _add_visual_box(p, "Arm", Vector3(1.8, 0.10, 0.10), Vector3(0.85, 6.05, 0.0), _mats["metal_dark"])
	arm.visibility_range_end = 135.0
	var lamp := _add_visual_box(p, "Lamp", Vector3(0.68, 0.14, 0.30), Vector3(1.65, 5.95, 0.0), _mats["lamp_glow"])
	lamp.visibility_range_end = 150.0


func _add_traffic_signal(parent: Node, node_name: String, pos: Vector3, yaw: float, is_ns_axis: bool) -> void:
	var sig := Node3D.new()
	sig.name = node_name
	sig.position = pos
	sig.rotation.y = yaw
	parent.add_child(sig)

	_add_static_cylinder(sig, "Post", 0.09, 0.12, 4.6, Vector3(0.0, 2.3, 0.0), _mats["metal_dark"])
	_add_visual_box(sig, "Box", Vector3(0.42, 1.15, 0.34), Vector3(0.0, 4.2, 0.0), _mats["curb_black"])

	var red_mat := _emissive_mat(Color(0.25, 0.06, 0.06), Color(1.0, 0.12, 0.10), 0.15)
	var amber_mat := _emissive_mat(Color(0.25, 0.18, 0.04), Color(1.0, 0.72, 0.12), 0.15)
	var green_mat := _emissive_mat(Color(0.06, 0.22, 0.09), Color(0.14, 1.0, 0.35), 0.15)
	var offsets := [Vector3(0.0, 4.53, 0.18), Vector3(0.0, 4.2, 0.18), Vector3(0.0, 3.87, 0.18)]
	var arr := [red_mat, amber_mat, green_mat]
	for i in range(3):
		var d := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		sm.radial_segments = 8
		sm.rings = 6
		d.mesh = sm
		d.material_override = arr[i]
		d.position = offsets[i]
		sig.add_child(d)
	_signal_bulbs.append({"is_ns": is_ns_axis, "red": red_mat, "amber": amber_mat, "green": green_mat})


func _update_traffic_signals() -> void:
	for e in _signal_bulbs:
		var is_ns: bool = e["is_ns"]
		var r: StandardMaterial3D = e["red"]
		var a: StandardMaterial3D = e["amber"]
		var g: StandardMaterial3D = e["green"]
		r.emission_energy_multiplier = 0.15
		a.emission_energy_multiplier = 0.15
		g.emission_energy_multiplier = 0.15
		if is_ns:
			match _signal_phase:
				0: g.emission_energy_multiplier = 2.8
				1: a.emission_energy_multiplier = 2.8
				_: r.emission_energy_multiplier = 2.8
		else:
			match _signal_phase:
				2: g.emission_energy_multiplier = 2.8
				3: a.emission_energy_multiplier = 2.8
				_: r.emission_energy_multiplier = 2.8


func _build_trees() -> void:
	var g := Node3D.new()
	g.name = "Trees"
	_root.add_child(g)

	var spots := [
		[Vector3(14.5, SIDEWALK_H, 14.5), false, 1.15],
		[Vector3(31.0, SIDEWALK_H, 14.5), true, 1.2],
		[Vector3(15.0, SIDEWALK_H, 32.0), false, 1.05],
		[Vector3(33.0, SIDEWALK_H, 32.0), false, 1.25],
		[Vector3(46.0, SIDEWALK_H, 24.0), true, 1.18],
		[Vector3(-12.5, SIDEWALK_H, 36.0), true, 1.12],
		[Vector3(-11.5, SIDEWALK_H, -36.0), false, 1.1],
		[Vector3(-34.0, SIDEWALK_H, -34.0), true, 1.15],
		[Vector3(12.0, SIDEWALK_H, -48.0), true, 1.08],
		[Vector3(-34.0, SIDEWALK_H, -96.0), false, 1.2],
		[Vector3(34.0, SIDEWALK_H, -96.0), true, 1.15],
		[Vector3(96.0, 4.0, -42.0), true, 1.05],
		[Vector3(-88.0, 0.0, 24.0), false, 1.2],
		[Vector3(16.0, 0.0, 92.0), false, 1.15],
	]
	for i in range(spots.size()):
		_add_tree(g, "Tree_%d" % i, spots[i][0], spots[i][1], spots[i][2])


func _add_tree(parent: Node, node_name: String, base_pos: Vector3, is_gulmohar: bool, sc: float) -> void:
	var t := Node3D.new()
	t.name = node_name
	t.position = base_pos
	t.scale = Vector3.ONE * sc
	parent.add_child(t)
	_add_static_cylinder(t, "Trunk", 0.18, 0.28, 3.0, Vector3(0.0, 1.5, 0.0), _mats["bark"])
	var m1: Material = _mats["leaf_gulmohar"] if is_gulmohar else _mats["leaf_neem"]
	var m2: Material = _mats["leaf_neem"] if is_gulmohar else _mats["leaf_dark"]
	_add_sphere(t, "C1", 1.85, Vector3(0.0, 3.85, 0.0), m1)
	_add_sphere(t, "C2", 1.32, Vector3(1.1, 3.45, 0.5), m2)
	_add_sphere(t, "C3", 1.22, Vector3(-1.0, 3.55, -0.4), m1)


func _build_world_boundaries() -> void:
	var g := Node3D.new()
	g.name = "WorldBoundaries"
	_root.add_child(g)

	var h: float = 6.0
	_add_invisible_wall(g, "BN", Vector3(260.0, h, 2.0), Vector3(0.0, h * 0.5, -WORLD_HALF))
	_add_invisible_wall(g, "BS", Vector3(260.0, h, 2.0), Vector3(0.0, h * 0.5, WORLD_HALF))
	_add_invisible_wall(g, "BE", Vector3(2.0, h, 260.0), Vector3(WORLD_HALF, h * 0.5, 0.0))
	_add_invisible_wall(g, "BW", Vector3(2.0, h, 260.0), Vector3(-WORLD_HALF, h * 0.5, 0.0))


# --- Helpers ---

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
	body.collision_layer = 5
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
	mesh.radial_segments = 12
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
	mesh.radial_segments = 12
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
	lbl.outline_size = 5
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

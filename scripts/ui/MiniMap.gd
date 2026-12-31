extends Control
## Procedural live Mini-Map & Full-Screen District Map drawn via _draw().
## Tap the compact radar to toggle the full Amravati district map overlay.

signal map_toggled

@export var full_mode: bool = false
@export var world_half_extent: float = 128.0

var _refresh_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("hud_button")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		map_toggled.emit()
	elif event is InputEventScreenTouch and event.pressed:
		map_toggled.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_timer += delta
	if _refresh_timer >= (0.2 if full_mode else 0.08):
		_refresh_timer = 0.0
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = w * 0.5
	var cy: float = h * 0.5
	var map_span: float = minf(w, h) * 0.92
	var scale_f: float = map_span / (world_half_extent * 2.0)

	# Dark map background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.11, 0.16, 0.88), true)

	# District zones
	var zones := [
		[Rect2(8, -68, 60, 58), Color(0.82, 0.56, 0.24, 0.42), "Market"],
		[Rect2(-68, -68, 60, 58), Color(0.76, 0.60, 0.54, 0.42), "Rajapeth"],
		[Rect2(8, 8, 60, 60), Color(0.28, 0.56, 0.26, 0.44), "Park/Temple"],
		[Rect2(-68, 8, 60, 60), Color(0.42, 0.50, 0.62, 0.42), "Fuel/Bus"],
		[Rect2(-44, -118, 88, 34), Color(0.28, 0.60, 0.66, 0.42), "College"],
		[Rect2(88, -50, 32, 38), Color(0.46, 0.52, 0.34, 0.52), "Maltekdi"],
		[Rect2(-120, 88, 240, 32), Color(0.46, 0.58, 0.24, 0.38), "Farms"],
	]
	for z in zones:
		var r: Rect2 = z[0]
		var col: Color = z[1]
		var sr := Rect2(
			cx + r.position.x * scale_f,
			cy + r.position.y * scale_f,
			r.size.x * scale_f,
			r.size.y * scale_f
		)
		draw_rect(sr, col, true)
		if full_mode:
			var font: Font = ThemeDB.fallback_font
			draw_string(font, sr.position + Vector2(6, 16), z[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.9))

	# Roads (central cross + ring highway)
	var road_col := Color(0.28, 0.31, 0.35, 1.0)
	draw_line(Vector2(cx, cy - 116 * scale_f), Vector2(cx, cy + 116 * scale_f), road_col, maxf(3.0, 11.0 * scale_f))
	draw_line(Vector2(cx - 116 * scale_f, cy), Vector2(cx + 116 * scale_f, cy), road_col, maxf(3.0, 10.0 * scale_f))
	var rr: float = 76.0 * scale_f
	draw_rect(Rect2(cx - rr, cy - rr, rr * 2.0, rr * 2.0), road_col, false, maxf(3.0, 10.0 * scale_f))
	draw_circle(Vector2(cx, cy), maxf(3.0, 5.5 * scale_f), Color(0.95, 0.62, 0.24, 0.95))

	# Parked vehicles (cyan dots)
	for v in get_tree().get_nodes_in_group("vehicle"):
		if v is Node3D:
			var vp: Vector3 = (v as Node3D).global_position
			var p2 := Vector2(cx + vp.x * scale_f, cy + vp.z * scale_f)
			draw_circle(p2, 3.0 if full_mode else 2.2, Color(0.32, 0.88, 1.0, 0.95))

	# Mission objective marker (pulsing gold ring)
	if GameState != null and GameState.mission_has_target:
		var mp: Vector3 = GameState.mission_target_pos
		var m2 := Vector2(cx + mp.x * scale_f, cy + mp.z * scale_f)
		draw_circle(m2, 6.5 if full_mode else 4.8, Color(1.0, 0.82, 0.16, 0.95))
		draw_arc(m2, 10.0 if full_mode else 7.2, 0.0, TAU, 16, Color(1.0, 0.94, 0.56, 0.9), 2.0)

	# Player position & heading arrow
	if GameState != null:
		var focus_node: Node3D = GameState.active_player
		if GameState.current_vehicle is Node3D:
			focus_node = GameState.current_vehicle as Node3D
		if focus_node != null:
			var pp: Vector3 = focus_node.global_position
			var fwd: Vector3 = -focus_node.global_transform.basis.z
			var ang: float = atan2(fwd.z, fwd.x)
			var p2 := Vector2(cx + pp.x * scale_f, cy + pp.z * scale_f)
			var dir := Vector2(cos(ang), sin(ang))
			var side := Vector2(-dir.y, dir.x)
			var r_sz: float = 8.0 if full_mode else 5.8
			var pts := PackedVector2Array([
				p2 + dir * r_sz,
				p2 - dir * r_sz * 0.7 + side * r_sz * 0.65,
				p2 - dir * r_sz * 0.7 - side * r_sz * 0.65,
			])
			draw_colored_polygon(pts, Color(1.0, 1.0, 1.0, 1.0))

	# Crisp border frame
	draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.95, 0.58, 0.20, 0.88), false, 2.0)

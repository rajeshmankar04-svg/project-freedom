extends Control
## Multi-touch floating/anchored virtual joystick drawn procedurally via _draw().
## Outputs standard Godot input vector: Up=(0,-1), Down=(0,1), Left=(-1,0), Right=(1,0).

signal direction_changed(vec: Vector2)

@export var max_radius: float = 72.0
@export var deadzone: float = 0.12
@export var knob_radius: float = 29.0
@export var fixed_mode: bool = false

var output: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _base_center: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _active: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reset_visual_center()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_reset_visual_center()
		queue_redraw()


func _reset_visual_center() -> void:
	_base_center = size * 0.5
	_knob_offset = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if get_tree().paused or not visible:
		if _active:
			_release_touch()
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		if touch.pressed:
			if _touch_index == -1 and Rect2(Vector2.ZERO, size).has_point(local_pos):
				_touch_index = touch.index
				_active = true
				if fixed_mode:
					_base_center = size * 0.5
				else:
					_base_center = Vector2(
						clampf(local_pos.x, max_radius * 0.85, maxf(size.x - max_radius * 0.85, max_radius * 0.85)),
						clampf(local_pos.y, max_radius * 0.85, maxf(size.y - max_radius * 0.85, max_radius * 0.85))
					)
				_update_stick(local_pos)
		elif touch.index == _touch_index:
			_release_touch()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * drag.position
			_update_stick(local_pos)


func _update_stick(local_pos: Vector2) -> void:
	var delta_vec: Vector2 = local_pos - _base_center
	var dist: float = delta_vec.length()
	if dist > max_radius:
		delta_vec = delta_vec / dist * max_radius
	_knob_offset = delta_vec

	var normalized: Vector2 = delta_vec / max_radius
	if normalized.length() < deadzone:
		output = Vector2.ZERO
	else:
		var scaled_len: float = inverse_lerp(deadzone, 1.0, clampf(normalized.length(), 0.0, 1.0))
		output = normalized.normalized() * scaled_len

	direction_changed.emit(output)
	queue_redraw()


func _release_touch() -> void:
	_touch_index = -1
	_active = false
	_reset_visual_center()
	output = Vector2.ZERO
	direction_changed.emit(output)
	queue_redraw()


func _draw() -> void:
	var ring_alpha: float = 0.55 if _active else 0.30
	var fill_alpha: float = 0.16 if _active else 0.09
	var knob_alpha: float = 0.85 if _active else 0.48

	draw_circle(_base_center, max_radius, Color(0.08, 0.11, 0.16, fill_alpha))
	draw_arc(_base_center, max_radius, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, ring_alpha), 2.5, true)
	# Subtle directional pips
	var pip_col := Color(1.0, 1.0, 1.0, ring_alpha * 0.6)
	draw_circle(_base_center + Vector2(0.0, -max_radius + 11.0), 3.0, pip_col)
	draw_circle(_base_center + Vector2(0.0, max_radius - 11.0), 3.0, pip_col)
	draw_circle(_base_center + Vector2(-max_radius + 11.0, 0.0), 3.0, pip_col)
	draw_circle(_base_center + Vector2(max_radius - 11.0, 0.0), 3.0, pip_col)

	var knob_pos: Vector2 = _base_center + _knob_offset
	var knob_color := Color(1.0, 0.62, 0.24, knob_alpha) if _active else Color(0.95, 0.96, 0.98, knob_alpha)
	draw_circle(knob_pos, knob_radius, knob_color)
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, knob_alpha), 2.0, true)

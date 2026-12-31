extends Control
## Multi-touch circular action button for mobile HUD (Jump, Run toggle, Interact).
## Tracks its own touch index so players can move, turn the camera, and tap actions simultaneously.

signal pressed
signal released
signal toggled(active: bool)

@export var button_text: String = "JUMP"
@export var toggle_mode: bool = false
@export var base_color: Color = Color(0.10, 0.14, 0.22, 0.62)
@export var active_color: Color = Color(0.95, 0.52, 0.14, 0.86)
@export var highlight_color: Color = Color(0.16, 0.68, 0.44, 0.85)
@export var ring_color: Color = Color(1.0, 1.0, 1.0, 0.68)

var is_toggled: bool = false
var is_highlighted: bool = false

var _touch_index: int = -1
var _is_pressed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("hud_button")


func set_label(new_text: String) -> void:
	button_text = new_text
	queue_redraw()


func set_highlighted(enabled: bool) -> void:
	if is_highlighted != enabled:
		is_highlighted = enabled
		queue_redraw()


func set_toggled_state(active: bool) -> void:
	is_toggled = active
	queue_redraw()


func _input(event: InputEvent) -> void:
	if get_tree().paused or not visible:
		if _is_pressed:
			_is_pressed = false
			_touch_index = -1
			queue_redraw()
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.5
		var inside: bool = local_pos.distance_to(center) <= radius * 1.15

		if touch.pressed:
			if _touch_index == -1 and inside:
				_touch_index = touch.index
				_is_pressed = true
				if toggle_mode:
					is_toggled = not is_toggled
					toggled.emit(is_toggled)
				else:
					pressed.emit()
				queue_redraw()
		elif touch.index == _touch_index:
			_touch_index = -1
			_is_pressed = false
			released.emit()
			queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 3.0

	var fill: Color = base_color
	if _is_pressed or is_toggled:
		fill = active_color
	elif is_highlighted:
		fill = highlight_color

	var draw_r: float = radius * (0.92 if _is_pressed else 1.0)
	draw_circle(center, draw_r, fill)
	draw_arc(center, draw_r, 0.0, TAU, 36, ring_color, 2.5, true)

	var font: Font = ThemeDB.fallback_font
	var font_size: int = maxi(14, int(radius * 0.34))
	var text_size: Vector2 = font.get_string_size(button_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var text_pos := Vector2(center.x - text_size.x * 0.5, center.y + font_size * 0.36)
	draw_string(font, text_pos, button_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 1.0, 1.0, 0.96))

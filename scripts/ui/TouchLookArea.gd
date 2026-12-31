extends Control
## Multi-touch camera drag zone covering the right portion of the screen.
## Automatically ignores touches that start on any Control in group "hud_button".

signal look_dragged(relative_pixels: Vector2)

var _touch_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if get_tree().paused or not visible:
		_touch_index = -1
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _touch_index == -1 and _point_inside_me(touch.position) and not _point_hits_hud_button(touch.position):
				_touch_index = touch.index
		elif touch.index == _touch_index:
			_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			look_dragged.emit(drag.relative)


func _point_inside_me(screen_pos: Vector2) -> bool:
	return get_global_rect().has_point(screen_pos)


func _point_hits_hud_button(screen_pos: Vector2) -> bool:
	var buttons: Array[Node] = get_tree().get_nodes_in_group("hud_button")
	for node in buttons:
		var ctrl := node as Control
		if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(screen_pos):
			return true
	return false

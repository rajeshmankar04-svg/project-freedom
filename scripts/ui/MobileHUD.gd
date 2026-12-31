extends CanvasLayer
## Full Project Freedom Mobile HUD:
## On-foot controls, auto-swapping vehicle controls, live Mini-Map + Full Map,
## mission tracker, money counter, speedometer, toast messages, and Settings/Garage menu.

@export var player_path: NodePath
@export var camera_pivot_path: NodePath
@export var sun_path: NodePath
@export var world_env_path: NodePath

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var touch_look: Control = $TouchLookArea
@onready var on_foot_controls: Control = $SafeMargin/OnFootControls
@onready var joystick: Control = $SafeMargin/OnFootControls/VirtualJoystick
@onready var jump_btn: Control = $SafeMargin/OnFootControls/ActionCluster/JumpButton
@onready var sprint_btn: Control = $SafeMargin/OnFootControls/ActionCluster/SprintButton
@onready var interact_btn: Control = $SafeMargin/OnFootControls/ActionCluster/InteractButton

@onready var vehicle_controls: Control = $SafeMargin/VehicleControls
@onready var steer_left_btn: Control = $SafeMargin/VehicleControls/SteerCluster/SteerLeftBtn
@onready var steer_right_btn: Control = $SafeMargin/VehicleControls/SteerCluster/SteerRightBtn
@onready var gas_btn: Control = $SafeMargin/VehicleControls/PedalCluster/GasBtn
@onready var brake_btn: Control = $SafeMargin/VehicleControls/PedalCluster/BrakeBtn
@onready var horn_btn: Control = $SafeMargin/VehicleControls/PedalCluster/HornBtn
@onready var exit_btn: Control = $SafeMargin/VehicleControls/PedalCluster/ExitBtn
@onready var speed_label: Label = $SafeMargin/VehicleControls/SpeedBox/SpeedLabel
@onready var hp_bar: ProgressBar = $SafeMargin/VehicleControls/SpeedBox/HpBar

@onready var mini_map: Control = $SafeMargin/TopBar/MiniMap
@onready var status_label: Label = $SafeMargin/TopBar/InfoBox/StatusLabel
@onready var money_label: Label = $SafeMargin/TopBar/InfoBox/MoneyLabel
@onready var fps_label: Label = $SafeMargin/TopBar/InfoBox/FpsLabel
@onready var mission_title_lbl: Label = $SafeMargin/TopBar/MissionBox/MissionTitle
@onready var mission_desc_lbl: Label = $SafeMargin/TopBar/MissionBox/MissionDesc
@onready var pause_btn: Button = $SafeMargin/TopBar/PauseButton
@onready var prompt_label: Label = $SafeMargin/PromptLabel
@onready var toast_panel: PanelContainer = $SafeMargin/ToastPanel
@onready var toast_label: Label = $SafeMargin/ToastPanel/ToastLabel

@onready var map_overlay: ColorRect = $FullMapOverlay
@onready var close_map_btn: Button = $FullMapOverlay/Center/MapCard/VBox/CloseMapBtn

@onready var pause_overlay: ColorRect = $PauseOverlay
@onready var resume_btn: Button = $PauseOverlay/Center/Scroll/Card/VBox/ResumeButton
@onready var reset_btn: Button = $PauseOverlay/Center/Scroll/Card/VBox/ResetButton
@onready var quality_option: OptionButton = $PauseOverlay/Center/Scroll/Card/VBox/QualityRow/QualityOption
@onready var time_option: OptionButton = $PauseOverlay/Center/Scroll/Card/VBox/TimeRow/TimeOption
@onready var rain_check: CheckButton = $PauseOverlay/Center/Scroll/Card/VBox/RainCheck
@onready var sens_slider: HSlider = $PauseOverlay/Center/Scroll/Card/VBox/SensRow/SensSlider
@onready var vol_slider: HSlider = $PauseOverlay/Center/Scroll/Card/VBox/VolRow/VolSlider
@onready var invert_check: CheckButton = $PauseOverlay/Center/Scroll/Card/VBox/InvertYCheck
@onready var garage_grid: GridContainer = $PauseOverlay/Center/Scroll/Card/VBox/GarageGrid

var _player: Node = null
var _camera_pivot: Node = null
var _sun: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _city_world: Node = null
var _atmosphere: Node = null
var _active_vehicle: Node = null

var _steer_l: bool = false
var _steer_r: bool = false
var _gas_on: bool = false
var _brk_on: bool = false
var _toast_timer: float = 0.0
var _hud_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_safe_area_padding()
	_setup_settings_ui()
	_connect_signals()

	vehicle_controls.visible = false
	toast_panel.visible = false
	prompt_label.visible = false
	pause_overlay.visible = false
	map_overlay.visible = false
	pause_btn.add_to_group("hud_button")


func bind_full_scene(player: Node, camera_pivot: Node, sun: DirectionalLight3D, world_env: WorldEnvironment, city_world: Node, atmosphere: Node) -> void:
	_player = player
	_camera_pivot = camera_pivot
	_sun = sun
	_world_env = world_env
	_city_world = city_world
	_atmosphere = atmosphere
	_connect_player_signals()
	if GameSettings != null:
		GameSettings.apply_to_scene_lighting(_sun, _world_env)
	_refresh_money()
	_refresh_mission_text()


func show_toast(message: String, duration: float = 3.2) -> void:
	toast_label.text = message
	toast_panel.visible = true
	_toast_timer = duration


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false

	# Continuously feed vehicle controls while driving
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and not get_tree().paused:
		var steer: float = (1.0 if _steer_r else 0.0) - (1.0 if _steer_l else 0.0)
		var th: float = 1.0 if _gas_on else 0.0
		var br: float = 1.0 if _brk_on else 0.0
		if _active_vehicle.has_method("set_drive_controls"):
			_active_vehicle.set_drive_controls(th, br, steer)
		if _active_vehicle.has_method("get_speed_kmh"):
			speed_label.text = "%d KM/H" % _active_vehicle.get_speed_kmh()
		hp_bar.value = float(_active_vehicle.get("health"))

	_hud_timer += delta
	if _hud_timer >= 0.25:
		_hud_timer = 0.0
		_refresh_hud_info()


func _connect_signals() -> void:
	joystick.direction_changed.connect(_on_joystick_direction)
	touch_look.look_dragged.connect(_on_touch_look_dragged)
	jump_btn.pressed.connect(_on_jump_pressed)
	sprint_btn.toggled.connect(_on_sprint_toggled)
	interact_btn.pressed.connect(_on_interact_pressed)

	steer_left_btn.pressed.connect(func() -> void: _steer_l = true)
	steer_left_btn.released.connect(func() -> void: _steer_l = false)
	steer_right_btn.pressed.connect(func() -> void: _steer_r = true)
	steer_right_btn.released.connect(func() -> void: _steer_r = false)
	gas_btn.pressed.connect(func() -> void: _gas_on = true)
	gas_btn.released.connect(func() -> void: _gas_on = false)
	brake_btn.pressed.connect(func() -> void: _brk_on = true)
	brake_btn.released.connect(func() -> void: _brk_on = false)
	horn_btn.pressed.connect(_on_horn_pressed)
	exit_btn.pressed.connect(_on_exit_vehicle_pressed)

	mini_map.map_toggled.connect(_open_full_map)
	close_map_btn.pressed.connect(_close_full_map)

	pause_btn.pressed.connect(_open_pause_menu)
	resume_btn.pressed.connect(_close_pause_menu)
	reset_btn.pressed.connect(_on_reset_pressed)
	quality_option.item_selected.connect(_on_quality_selected)
	time_option.item_selected.connect(_on_time_selected)
	rain_check.toggled.connect(_on_rain_toggled)
	sens_slider.value_changed.connect(_on_sens_changed)
	vol_slider.value_changed.connect(_on_vol_changed)
	invert_check.toggled.connect(_on_invert_toggled)

	for btn_child in garage_grid.get_children():
		var b := btn_child as Button
		if b != null:
			var kind: String = b.name.to_lower()
			b.pressed.connect(func() -> void: _on_spawn_vehicle_btn(kind))

	if GameState != null:
		GameState.money_changed.connect(func(_m: int) -> void: _refresh_money())
		GameState.mission_changed.connect(func(_t: String, _d: String, _p: Vector3, _h: bool) -> void: _refresh_mission_text())
		GameState.toast_requested.connect(show_toast)
		GameState.player_vehicle_changed.connect(_on_vehicle_changed)


func _connect_player_signals() -> void:
	if _player == null:
		return
	if _player.has_signal("interact_target_changed") and not _player.interact_target_changed.is_connected(_on_interact_target_changed):
		_player.interact_target_changed.connect(_on_interact_target_changed)
	if _player.has_signal("interaction_message") and not _player.interaction_message.is_connected(show_toast):
		_player.interaction_message.connect(show_toast)


func _setup_settings_ui() -> void:
	quality_option.clear()
	quality_option.add_item("Low (30 FPS / Smooth)", 0)
	quality_option.add_item("Medium (Balanced)", 1)
	quality_option.add_item("High (Sharp Shadows)", 2)

	time_option.clear()
	time_option.add_item("Auto Day/Night Cycle", 0)
	time_option.add_item("Morning (09:15)", 1)
	time_option.add_item("Golden Sunset (17:50)", 2)
	time_option.add_item("Night (22:00)", 3)

	if GameSettings != null:
		quality_option.select(GameSettings.graphics_quality)
		time_option.select(GameSettings.time_mode)
		rain_check.button_pressed = GameSettings.rain_enabled
		sens_slider.value = GameSettings.look_sensitivity * 1000.0
		vol_slider.value = GameSettings.master_volume * 100.0
		invert_check.button_pressed = GameSettings.invert_y


func _apply_safe_area_padding() -> void:
	var pad_l: int = 16
	var pad_r: int = 16
	var pad_t: int = 12
	var pad_b: int = 14
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var ws: Vector2i = DisplayServer.window_get_size()
		if ws.x > 0 and ws.y > 0 and safe.size.x > 0:
			pad_l = maxi(pad_l, int(float(safe.position.x) * 0.55))
			pad_t = maxi(pad_t, int(float(safe.position.y) * 0.55))
			pad_r = maxi(pad_r, int(float(ws.x - (safe.position.x + safe.size.x)) * 0.55))
			pad_b = maxi(pad_b, int(float(ws.y - (safe.position.y + safe.size.y)) * 0.55))
	safe_margin.add_theme_constant_override("margin_left", pad_l)
	safe_margin.add_theme_constant_override("margin_right", pad_r)
	safe_margin.add_theme_constant_override("margin_top", pad_t)
	safe_margin.add_theme_constant_override("margin_bottom", pad_b)


func _refresh_money() -> void:
	if GameState != null:
		money_label.text = "₹%d  •  Landmarks: %d/5" % [GameState.money, GameState.discovered_landmarks.size()]


func _refresh_mission_text() -> void:
	if GameState == null:
		return
	mission_title_lbl.text = GameState.mission_title
	mission_desc_lbl.text = GameState.mission_desc


func _refresh_hud_info() -> void:
	var fps: int = Engine.get_frames_per_second()
	var q_txt: String = GameSettings.get_quality_label() if GameSettings != null else "Medium"
	var t_txt: String = _atmosphere.get_time_string() if _atmosphere != null and _atmosphere.has_method("get_time_string") else "14:00"
	fps_label.text = "%s  |  FPS: %d (%s)" % [t_txt, fps, q_txt]

	var focus: Node3D = _active_vehicle as Node3D if _active_vehicle is Node3D else _player as Node3D
	if focus != null:
		var pos: Vector3 = focus.global_position
		var dist_name: String = _city_world.get_district_name(pos) if _city_world != null and _city_world.has_method("get_district_name") else "Amravati"
		status_label.text = dist_name
		if GameState != null and GameState.mission_has_target:
			var dist_m: int = int(Vector2(pos.x - GameState.mission_target_pos.x, pos.z - GameState.mission_target_pos.z).length())
			mission_desc_lbl.text = "%s (%dm)" % [GameState.mission_desc, dist_m]


func _on_vehicle_changed(vehicle: Node) -> void:
	_active_vehicle = vehicle
	var driving: bool = (vehicle != null)
	on_foot_controls.visible = not driving
	vehicle_controls.visible = driving
	touch_look.visible = not driving
	prompt_label.visible = false
	_steer_l = false
	_steer_r = false
	_gas_on = false
	_brk_on = false
	if AudioManager != null:
		AudioManager.play_click()


func _on_joystick_direction(vec: Vector2) -> void:
	if _player != null and _player.has_method("set_touch_move_input"):
		_player.set_touch_move_input(vec)


func _on_touch_look_dragged(rel: Vector2) -> void:
	if _camera_pivot != null and _camera_pivot.has_method("apply_look_delta"):
		_camera_pivot.apply_look_delta(rel)


func _on_jump_pressed() -> void:
	if _player != null and _player.has_method("trigger_jump"):
		_player.trigger_jump()


func _on_sprint_toggled(active: bool) -> void:
	if _player != null and _player.has_method("set_touch_sprint"):
		_player.set_touch_sprint(active)
	if sprint_btn.has_method("set_label"):
		sprint_btn.set_label("RUN*" if active else "RUN")


func _on_interact_pressed() -> void:
	if _player != null and _player.has_method("trigger_interact"):
		_player.trigger_interact()


func _on_interact_target_changed(prompt: String) -> void:
	if _active_vehicle != null:
		prompt_label.visible = false
		return
	var has_t: bool = not prompt.is_empty()
	prompt_label.visible = has_t
	prompt_label.text = "[USE] " + prompt if has_t else ""
	if interact_btn.has_method("set_highlighted"):
		interact_btn.set_highlighted(has_t)


func _on_horn_pressed() -> void:
	if _active_vehicle != null and _active_vehicle.has_method("honk"):
		_active_vehicle.honk()


func _on_exit_vehicle_pressed() -> void:
	if _active_vehicle != null and _active_vehicle.has_method("exit_vehicle"):
		_active_vehicle.exit_vehicle()


func _open_full_map() -> void:
	if get_tree().paused:
		return
	map_overlay.visible = true
	get_tree().paused = true


func _close_full_map() -> void:
	map_overlay.visible = false
	get_tree().paused = false


func _open_pause_menu() -> void:
	if AudioManager != null:
		AudioManager.play_click()
	get_tree().paused = true
	pause_overlay.visible = true
	on_foot_controls.visible = false
	vehicle_controls.visible = false
	touch_look.visible = false


func _close_pause_menu() -> void:
	pause_overlay.visible = false
	var driving: bool = (_active_vehicle != null)
	on_foot_controls.visible = not driving
	vehicle_controls.visible = driving
	touch_look.visible = not driving
	get_tree().paused = false


func _on_spawn_vehicle_btn(kind: String) -> void:
	_close_pause_menu()
	if GameState != null:
		GameState.request_spawn_vehicle(kind)


func _on_reset_pressed() -> void:
	_close_pause_menu()
	if _player != null and _player.has_method("reset_to_spawn"):
		_player.reset_to_spawn()
	if _camera_pivot != null and _camera_pivot.has_method("reset_camera"):
		_camera_pivot.reset_camera(0.0)


func _on_quality_selected(index: int) -> void:
	if GameSettings != null:
		GameSettings.set_graphics_quality(index)
		GameSettings.apply_to_scene_lighting(_sun, _world_env)
		show_toast("Graphics set to " + GameSettings.get_quality_label(), 2.2)


func _on_time_selected(index: int) -> void:
	if GameSettings != null:
		GameSettings.set_time_mode(index)


func _on_rain_toggled(enabled: bool) -> void:
	if GameSettings != null:
		GameSettings.set_rain_enabled(enabled)


func _on_sens_changed(value: float) -> void:
	if GameSettings != null:
		GameSettings.set_look_sensitivity(value / 1000.0)


func _on_vol_changed(value: float) -> void:
	if GameSettings != null:
		GameSettings.set_master_volume(value / 100.0)


func _on_invert_toggled(enabled: bool) -> void:
	if GameSettings != null:
		GameSettings.set_invert_y(enabled)

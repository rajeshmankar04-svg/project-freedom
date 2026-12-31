extends Node
## Autoload singleton storing runtime settings for Project Freedom.
## Supports Low / Medium / High graphics presets tuned for Android Compatibility renderer.

signal settings_changed
signal graphics_quality_changed(quality_level: int)
signal atmosphere_changed

enum GraphicsQuality { LOW = 0, MEDIUM = 1, HIGH = 2 }
enum TimeMode { AUTO = 0, MORNING = 1, SUNSET = 2, NIGHT = 3 }

const SAVE_PATH: String = "user://project_freedom_settings.cfg"

var graphics_quality: int = GraphicsQuality.MEDIUM
var time_mode: int = TimeMode.AUTO
var rain_enabled: bool = false
var look_sensitivity: float = 0.0055
var invert_y: bool = false
var master_volume: float = 0.85
var show_debug_hud: bool = true


func _ready() -> void:
	load_settings()
	apply_graphics_settings()


func set_time_mode(mode: int) -> void:
	time_mode = clampi(mode, TimeMode.AUTO, TimeMode.NIGHT)
	save_settings()
	atmosphere_changed.emit()


func set_rain_enabled(enabled: bool) -> void:
	rain_enabled = enabled
	save_settings()
	atmosphere_changed.emit()


func set_graphics_quality(level: int) -> void:
	graphics_quality = clampi(level, GraphicsQuality.LOW, GraphicsQuality.HIGH)
	apply_graphics_settings()
	save_settings()
	graphics_quality_changed.emit(graphics_quality)
	settings_changed.emit()


func set_look_sensitivity(value: float) -> void:
	look_sensitivity = clampf(value, 0.0015, 0.015)
	save_settings()
	settings_changed.emit()


func set_invert_y(enabled: bool) -> void:
	invert_y = enabled
	save_settings()
	settings_changed.emit()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	var bus_idx: int = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, master_volume <= 0.001)
		if master_volume > 0.001:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(master_volume))
	save_settings()
	settings_changed.emit()


func get_quality_label() -> String:
	match graphics_quality:
		GraphicsQuality.LOW:
			return "Low"
		GraphicsQuality.MEDIUM:
			return "Medium"
		GraphicsQuality.HIGH:
			return "High"
		_:
			return "Medium"


func apply_graphics_settings() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return

	match graphics_quality:
		GraphicsQuality.LOW:
			vp.scaling_3d_scale = 0.72
			vp.msaa_3d = Viewport.MSAA_DISABLED
			Engine.max_fps = 30
		GraphicsQuality.MEDIUM:
			vp.scaling_3d_scale = 0.88
			vp.msaa_3d = Viewport.MSAA_DISABLED
			Engine.max_fps = 60
		GraphicsQuality.HIGH:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			Engine.max_fps = 60


func apply_to_scene_lighting(sun: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	if sun != null:
		match graphics_quality:
			GraphicsQuality.LOW:
				sun.shadow_enabled = false
			GraphicsQuality.MEDIUM:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				sun.directional_shadow_max_distance = 50.0
			GraphicsQuality.HIGH:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				sun.directional_shadow_max_distance = 85.0

	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		env.fog_enabled = (graphics_quality != GraphicsQuality.LOW)
		env.glow_enabled = (graphics_quality == GraphicsQuality.HIGH)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", graphics_quality)
	cfg.set_value("atmosphere", "time_mode", time_mode)
	cfg.set_value("atmosphere", "rain_enabled", rain_enabled)
	cfg.set_value("controls", "look_sensitivity", look_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("debug", "show_debug_hud", show_debug_hud)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	graphics_quality = int(cfg.get_value("graphics", "quality", GraphicsQuality.MEDIUM))
	time_mode = int(cfg.get_value("atmosphere", "time_mode", TimeMode.AUTO))
	rain_enabled = bool(cfg.get_value("atmosphere", "rain_enabled", false))
	look_sensitivity = float(cfg.get_value("controls", "look_sensitivity", 0.0055))
	invert_y = bool(cfg.get_value("controls", "invert_y", false))
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	show_debug_hud = bool(cfg.get_value("debug", "show_debug_hud", true))

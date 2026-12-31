extends Node3D
## Root scene controller wiring the 7-district Amravati world, atmosphere,
## AI traffic, pedestrians, missions, vehicles, player, and mobile HUD.

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var city_world: Node3D = $CityBlockPrototype
@onready var atmosphere: Node3D = $WorldAtmosphere
@onready var player: CharacterBody3D = $Player
@onready var camera_pivot: Node3D = $Player/CameraPivot
@onready var mobile_hud: CanvasLayer = $MobileHUD


func _ready() -> void:
	if mobile_hud != null and mobile_hud.has_method("bind_full_scene"):
		mobile_hud.bind_full_scene(player, camera_pivot, sun_light, world_env, city_world, atmosphere)
	if mobile_hud != null and mobile_hud.has_method("show_toast"):
		mobile_hud.show_toast("Welcome to Amravati! Walk to the golden beacon or tap USE near a vehicle.", 4.6)

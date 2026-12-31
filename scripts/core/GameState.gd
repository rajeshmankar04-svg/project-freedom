extends Node
## Autoload singleton storing persistent game progression, economy, missions, and vehicle selection.

signal money_changed(new_amount: int)
signal mission_changed(title: String, description: String, target_pos: Vector3, has_target: bool)
signal mission_completed(title: String, reward: int)
signal landmark_discovered(name: String, reward: int)
signal toast_requested(message: String, duration: float)
signal player_vehicle_changed(vehicle: Node)
signal spawn_vehicle_requested(kind: String)

const SAVE_PATH: String = "user://project_freedom_save.cfg"

var money: int = 250
var completed_missions: int = 0
var discovered_landmarks: Array[String] = []
var current_vehicle: Node = null
var active_player: Node3D = null
var mission_target_pos: Vector3 = Vector3.ZERO
var mission_has_target: bool = false
var mission_title: String = ""
var mission_desc: String = ""


func _ready() -> void:
	load_progress()


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	money_changed.emit(money)
	save_progress()


func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	save_progress()
	return true


func notify(message: String, duration: float = 3.2) -> void:
	toast_requested.emit(message, duration)


func register_landmark(lm_name: String, reward: int = 100) -> bool:
	if discovered_landmarks.has(lm_name):
		return false
	discovered_landmarks.append(lm_name)
	add_money(reward)
	landmark_discovered.emit(lm_name, reward)
	notify("Discovered %s! +₹%d" % [lm_name, reward], 3.8)
	save_progress()
	return true


func set_current_vehicle(v: Node) -> void:
	current_vehicle = v
	player_vehicle_changed.emit(v)


func request_spawn_vehicle(kind: String) -> void:
	spawn_vehicle_requested.emit(kind)


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "money", money)
	cfg.set_value("player", "completed_missions", completed_missions)
	cfg.set_value("player", "discovered_landmarks", discovered_landmarks)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	money = int(cfg.get_value("player", "money", 250))
	completed_missions = int(cfg.get_value("player", "completed_missions", 0))
	var raw: Variant = cfg.get_value("player", "discovered_landmarks", [])
	discovered_landmarks.clear()
	if raw is Array:
		for item in raw:
			discovered_landmarks.append(str(item))


func reset_progress() -> void:
	money = 250
	completed_missions = 0
	discovered_landmarks.clear()
	money_changed.emit(money)
	save_progress()

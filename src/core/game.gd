extends Node
## Estado de la sesion y cambio de escenas. Las escenas leen `race_config` y no se conocen entre si.

const MODES := {"race": "Carrera contra IA", "quick": "Carrera rápida", "time_trial": "Contrarreloj", "free": "Modo libre"}
const DIFFICULTIES := ["Fácil", "Media", "Difícil"]
const TIMES := {"day": "Día", "sunset": "Atardecer", "night": "Noche"}
const WEATHERS := {"clear": "Despejado", "cloudy": "Nublado", "rain": "Lluvia", "fog": "Niebla"}

var race_config := {
	"mode": "race", "track": "coastal_highway", "car": "", "laps": 3, "difficulty": 1, "rivals": 5, "time": "sunset", "weather": "clear",
}
var _loading := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var last: Dictionary = SaveSystem.data.last_race
	for k: String in last:
		if race_config.has(k):
			race_config[k] = last[k]
	for k in ["laps", "difficulty", "rivals"]:
		race_config[k] = int(race_config[k])
	var car: String = SaveSystem.data.garage.selected
	race_config.car = car if VehicleRegistry.has(car) else VehicleRegistry.ids()[0]
	if not TrackRegistry.has(race_config.track) or TrackRegistry.info(race_config.track).get("city", false):
		race_config.track = TrackRegistry.ids()[0]


func select_car(id: String) -> void:
	race_config.car = id
	SaveSystem.data.garage.selected = id
	SaveSystem.touch()


func remember_config() -> void:
	SaveSystem.data.last_race = race_config.duplicate()
	SaveSystem.touch()


## Arma una carrera al azar con el auto elegido.
func quick_config() -> void:
	race_config.mode = "quick"
	race_config.track = Array(TrackRegistry.ids()).pick_random()
	race_config.time = TrackRegistry.info(race_config.track).get("time", "day")
	race_config.weather = ["clear", "clear", "cloudy", "rain"].pick_random()
	race_config.laps = 2
	race_config.rivals = 5


func start_race() -> void:
	if Life.race_return.is_empty():
		remember_config()
	change_scene("res://scenes/race.tscn")


func go_menu() -> void:
	change_scene("res://scenes/menu.tscn")


func change_scene(path: String) -> void:
	if _loading:
		return
	_loading = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	var veil := LoadingVeil.new()
	get_tree().root.add_child(veil)
	await veil.cover(path.contains("race"))
	SaveSystem.save_now()
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	var scene := get_tree().current_scene
	# Las escenas pesadas avisan cuando estan listas para mostrarse.
	if scene.has_signal(&"ready_to_show") and not scene.get("is_ready_to_show"):
		await scene.ready_to_show
	_loading = false
	await veil.reveal()


static func format_time(t: float) -> String:
	if t <= 0.0 or not is_finite(t):
		return "--:--.---"
	var ms := int(round(t * 1000.0))
	return "%d:%02d.%03d" % [ms / 60000, (ms / 1000) % 60, ms % 1000]

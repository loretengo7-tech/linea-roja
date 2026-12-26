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


## Boton o gesto "atras" de Android: cierra lo que este abierto; en el juego abre la pausa y en el menu principal sale.
func _exit_tree() -> void: Warm.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _loading:
		go_back()


const CLOSERS := ["Cerrar", "Volver", "Cancelar", "Listo", "Seguir", "Salir", "Continuar"]
func go_back() -> void:
	if press_closer():
		return
	if get_tree().current_scene.scene_file_path.ends_with("menu.tscn"):
		SaveSystem.save_now()
		await Warm.finish(get_tree())
		get_tree().quit()
		return
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ESCAPE
		e.keycode = KEY_ESCAPE
		e.pressed = down
		Input.parse_input_event(e)


## Aprieta el boton de cerrar de lo que este mas arriba en la pantalla.
func press_closer() -> bool:
	var top: BaseButton = null
	var layer := -1000
	for n: Node in get_tree().root.find_children("*", "Button", true, false):
		var b := n as Button
		if b.text in CLOSERS and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
			var c := b.get_canvas_layer_node()
			var l := c.layer if c else 0
			if l >= layer:
				layer = l
				top = b
	if top and not (top.text == "Continuar" and get_tree().current_scene.scene_file_path.ends_with("menu.tscn")):
		top.pressed.emit()
		return true
	return false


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
	if path.contains("open_world"):      # lee lo que falte sin trabar la imagen; despues el mundo se arma
		Warm.begin()
		while Warm.busy():
			veil.progress(0.5 * Warm.pump(4))
			await get_tree().process_frame
	elif not path.contains("apertura"):      # despues de la apertura viene el mundo: lo ya leido sirve
		Warm.drop()
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	var scene := get_tree().current_scene
	if scene.has_signal(&"loading"):
		scene.connect(&"loading", func(p: float, _w: String) -> void: veil.progress(0.5 + 0.5 * p))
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

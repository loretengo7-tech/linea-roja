class_name Warm
extends RefCounted
## Adelanta la carga del mundo mientras se esta en el menu: lee de a poco texturas, mallas y sonidos, y arma la autopista en otro hilo.
## Si se entra enseguida, el mundo espera lo que falte; si se va a una carrera, se suelta todo.

const LIST := "res://data/precarga.json"      ## lo que usa el mundo (lo escribe tests/dev/precarga.tscn)
const AT_ONCE := 2

static var via: Expressway
static var _task := -1
static var _todo: Array = []
static var _now: Array = []
static var _keep: Array = []
static var _on := false


## Una vez que el menu ya se ve.
static func begin() -> void:
	if _on:
		return
	_on = true
	CityPlan.ensure()
	ViaPlan.ensure()
	Terrain.ensure()
	_todo = []
	if FileAccess.file_exists(LIST):
		_todo = JSON.parse_string(FileAccess.get_file_as_string(LIST))
		_todo.reverse()
	if via == null and _task < 0:
		_task = WorkerThreadPool.add_task(_make_via, false, "autopista")


static func _make_via() -> void:
	var v := Expressway.new()
	v.prepare()
	via = v


## Llamar en cada cuadro del menu o de la pantalla de carga. Devuelve cuanto va, de 0 a 1.
static func pump(at_once := AT_ONCE) -> float:
	if not _on:
		return 1.0
	for p: String in _now.duplicate():
		match ResourceLoader.load_threaded_get_status(p):
			ResourceLoader.THREAD_LOAD_LOADED:
				_keep.append(ResourceLoader.load_threaded_get(p))
				_now.erase(p)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS: pass
			_: _now.erase(p)
	while _now.size() < at_once and not _todo.is_empty():
		var p: String = _todo.pop_back()
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			_now.append(p)
	return _keep.size() / maxf(float(_keep.size() + _now.size() + _todo.size()), 1.0)


static func busy() -> bool: return not _now.is_empty() or not _todo.is_empty()


## La autopista ya armada (la espera sin frenar el dibujo). Null si no se habia adelantado.
static func take_via(tree: SceneTree) -> Expressway:
	if _task >= 0:
		while not WorkerThreadPool.is_task_completed(_task):
			await tree.process_frame
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	var v := via
	via = null
	return v


## El mundo ya tiene sus propias referencias, o se fue a otra parte del juego.
static func drop() -> void:
	for p: String in _now:
		ResourceLoader.load_threaded_get(p)
	_now = []
	_todo = []
	_keep = []
	_on = false


## Al cerrar el juego.
static func clear() -> void:
	drop()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if via:
		via.free()
		via = null

class_name Warm
extends RefCounted
## Adelanta la carga del mundo mientras se esta en el menu: lee de a poco texturas, mallas y sonidos, y arma la autopista en otro hilo.
## Si se entra enseguida, el mundo espera lo que falte; si se va a una carrera, se suelta todo.

const LIST := "res://data/precarga.json"      ## lo que usa el mundo (lo escribe tests/dev/precarga.tscn)
const AT_ONCE := 2
## Lo que pide la autopista: se lee antes de largar su hilo, para que no quede leyendo si se sale enseguida.
const FIRST := ["res://shaders/via.gdshader", "res://assets/textures/asphalt_albedo.png", "res://assets/textures/asphalt_nh.png", "res://assets/textures/noise.png",
	"res://assets/textures/grass_albedo.png", "res://assets/fonts/noto-sans-jp-rotulos.otf"]

static var via: Expressway
static var stop := false          ## se esta cerrando el juego: el hilo de la autopista corta antes de pedir otro archivo
static var _task := -1
static var _sent := false
static var _todo: Array = []
static var _now: Array = []
static var _keep: Array = []
static var _on := false


## Una vez que el menu ya se ve.
static func begin() -> void:
	if _on:
		return
	_on = true
	stop = false
	_sent = via != null or _task >= 0
	CityPlan.ensure()
	ViaPlan.ensure()
	Terrain.ensure()
	_todo = []
	if FileAccess.file_exists(LIST):
		_todo = JSON.parse_string(FileAccess.get_file_as_string(LIST))
		_todo.reverse()
	for p: String in FIRST:
		_todo.erase(p)
	_todo.append_array(FIRST)


static func _make_via() -> void:
	if stop:
		return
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
	if not _sent and not stop and _keep.size() >= FIRST.size():
		_sent = true
		_task = WorkerThreadPool.add_task(_make_via, false, "autopista")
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


## Antes de salir: espera al otro hilo sin trabar la pantalla.
static func finish(tree: SceneTree) -> void:
	stop = true
	while _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		await tree.process_frame


## Espera a un hilo que arma mallas. Si el hilo le pide algo a los servidores lo atiende este: esperarlo sin atenderlos traba el juego.
static func esperar(t: int) -> void:
	while not WorkerThreadPool.is_task_completed(t):
		RenderingServer.free_rid(RenderingServer.mesh_create())
		OS.delay_usec(300)
	WorkerThreadPool.wait_for_task_completion(t)


static func esperar_grupo(g: int) -> void:
	while not WorkerThreadPool.is_group_task_completed(g):
		RenderingServer.free_rid(RenderingServer.mesh_create())
		OS.delay_usec(300)
	WorkerThreadPool.wait_for_group_task_completion(g)


## Al cerrar el juego. El hilo le pide colisiones y mallas a los servidores, que atiende este: hay que atenderlos mientras se espera.
static func clear() -> void:
	stop = true
	drop()
	if _task >= 0:
		while not WorkerThreadPool.is_task_completed(_task):
			PhysicsServer3D.free_rid(PhysicsServer3D.sphere_shape_create())
			RenderingServer.free_rid(RenderingServer.mesh_create())
			OS.delay_msec(1)
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if via:
		via.free()
		via = null

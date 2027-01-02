extends Node
## Actualizaciones sin reinstalar: busca la ultima version en las Releases del repositorio (privado), la baja por partes, comprueba la
## firma y la deja lista para el proximo arranque (la carga boot.gd). Tambien se la puede pasar al otro telefono por Wi-Fi.
##
## La clave de lectura la pega el jugador en Ajustes y queda solo en su telefono: nunca va en el repositorio ni en el juego.
## Las funciones @rpc de este archivo no pueden cambiar de nombre ni de forma: son las que hablan entre versiones distintas.

signal changed
signal offered(version: String)      ## el otro telefono tiene una version mas nueva

enum S {IDLE, CHECKING, FOUND, DOWNLOADING, VERIFYING, READY, LATEST, ERROR}
const DIR := "user://actualizacion"
const KEY_FILE := DIR + "/clave.dat"
const PUBLIC := "res://data/firma_publica.pem"
const INFO := "res://data/version.json"
const REPO := "loretengo7-tech/linea-roja"
const CHUNK := 4 * 1024 * 1024
const MAX_BYTES := 2000 * 1024 * 1024      # GitHub no acepta archivos de mas de 2048. La 2.1.6 y las de antes rechazan lo que pase de 1500
const PIECE := 48 * 1024             ## tramo por Wi-Fi
const WINDOW := 12

var api := "https://api.github.com"      ## las pruebas lo cambian por un servidor local
var step := S.IDLE
var info := {}                       ## version encontrada: {v, n, base, bytes, sha, notas, pck}
var error := ""
var progress := 0.0
var peers := {}                      ## par -> {v, n, base}
var source := ""                     ## "red" | "wifi"
var _part_url := ""
var _real_url := ""
var _have := 0
var _run := 0
var _from := 0                       ## par que me la esta pasando
var _wait := 0.0
var _task := -1
var _sha := ""
var _quiet := false             # la busqueda del arranque sin clave no muestra errores
var _seen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(func(id: int) -> void: _i_have.rpc_id(id, version(), number(), base(), packed()))
	multiplayer.peer_disconnected.connect(func(id: int) -> void:
		peers.erase(id)
		if id == _from:
			_from = 0
			_fail("Se cortó la conexión con el otro teléfono"))


# ---------------------------------------------------------------- que version tengo

static func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if d is Dictionary else {}


## El menu se mostro: si a los pocos segundos todo sigue en pie, la version queda como buena. Tambien busca si hay una nueva.
func menu_ok() -> void:
	if _seen:
		return
	_seen = true
	if step == S.IDLE:
		_quiet = token() == ""      # sin clave (el GitHub puede ser publico o no): si no se puede, no molesta
		check()
	await get_tree().create_timer(5.0).timeout
	Boot.confirm()


func version() -> String: return String(_json(INFO).get("v", ProjectSettings.get_setting("application/config/version", "?")))
func number() -> int: return int(_json(INFO).get("n", 0))
func base() -> int: return Boot.base


## Actualizacion que esta en uso y se puede pasar a otro telefono.
func packed() -> bool: return not OS.has_feature("akai_pc") and Boot.state.has("pck") and Boot.state.get("ok", false)
func waiting() -> Dictionary:
	var d := _json(DIR + "/estado.json")
	return d if d.has("pck") and int(d.get("n", 0)) != int(Boot.state.get("n", -1)) else {}


# ---------------------------------------------------------------- clave de lectura

func _pass() -> String: return "akai" + OS.get_unique_id()


func token() -> String:
	if not FileAccess.file_exists(KEY_FILE):
		return ""
	var f := FileAccess.open_encrypted_with_pass(KEY_FILE, FileAccess.READ, _pass())
	return f.get_as_text() if f else ""


## Guarda la clave (o la borra si viene vacia). Devuelve "" si tiene buena forma.
func set_token(t: String) -> String:
	t = t.strip_edges()
	if t == "":
		if FileAccess.file_exists(KEY_FILE):
			DirAccess.remove_absolute(KEY_FILE)
		changed.emit()
		return ""
	if not RegEx.create_from_string("^[A-Za-z0-9_]{20,255}$").search(t):
		return "Esa clave no tiene el formato esperado"
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open_encrypted_with_pass(KEY_FILE, FileAccess.WRITE, _pass())
	if f == null:
		return "No se pudo guardar"
	f.store_string(t)
	f.close()
	changed.emit()
	return ""


# ---------------------------------------------------------------- pedidos

func _set_step(s: S) -> void:
	step = s
	changed.emit()


func _fail(e: String) -> void:
	_run += 1
	error = e
	_set_step(S.ERROR)


func busy() -> bool: return step in [S.CHECKING, S.DOWNLOADING, S.VERIFYING]
func stop() -> void:
	_run += 1
	_from = 0
	_set_step(S.FOUND if info.size() else S.IDLE)


## [codigo, cabeceras, cuerpo]. La clave solo viaja al servidor de la API: al seguir la redireccion no se manda.
func _get_url(url: String, accept: String, auth := true, extra := PackedStringArray()) -> Array:
	var h := HTTPRequest.new()
	h.timeout = 45.0
	h.max_redirects = 0
	h.use_threads = true
	add_child(h)
	var head := PackedStringArray(["User-Agent: AkaiYoru", "Accept: " + accept]) + extra
	if auth and url.begins_with(api + "/") and token() != "":
		head.append("Authorization: Bearer " + token())
	var r: Array = [0, PackedStringArray(), PackedByteArray()]
	if h.request(url, head) == OK:
		var x: Array = await h.request_completed
		r = [x[1] if x[0] in [HTTPRequest.RESULT_SUCCESS, HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED] else 0, x[2], x[3]]
	h.queue_free()
	return r


static func _header(h: PackedStringArray, k: String) -> String:
	for l in h:
		if l.to_lower().begins_with(k + ":"):
			return l.substr(k.length() + 1).strip_edges()
	return ""


## Direccion final de un archivo de la Release.
func _resolve(url: String) -> String:
	var r: Array = await _get_url(url, "application/octet-stream", true, PackedStringArray(["Range: bytes=0-0"]))
	if r[0] in [301, 302, 303, 307, 308]:
		return _header(r[1], "location")
	return url if r[0] in [200, 206] else ""


func _small(url: String) -> PackedByteArray:
	var u: String = await _resolve(url)
	if u == "":
		return PackedByteArray()
	var r: Array = await _get_url(u, "application/octet-stream", u == url)
	return r[2] if r[0] == 200 else PackedByteArray()


## Busca la ultima version publicada.
func check() -> void:
	if busy():
		return
	_run += 1
	var run := _run
	var quiet := _quiet
	_quiet = false
	source = "red"
	error = ""
	_set_step(S.CHECKING)
	var r: Array = await _get_url("%s/repos/%s/releases/latest" % [api, REPO], "application/vnd.github+json")
	if run != _run:
		return
	if r[0] == 404:                    # sin permiso, o todavia no se publico ninguna
		var x: Array = await _get_url("%s/repos/%s" % [api, REPO], "application/vnd.github+json")
		if run != _run:
			return
		if x[0] == 200:
			_set_step(S.LATEST)
			return
	if r[0] != 200 and quiet:
		_set_step(S.IDLE)
		return
	if r[0] in [401, 404] and token() == "":
		_fail("Falta la clave de lectura")
		return
	if r[0] != 200:
		_fail({0: "No hay conexión a internet", 401: "La clave venció o no es correcta", 403: "GitHub no aceptó la clave", 404: "La clave no tiene permiso para ver el juego"}.get(r[0], "GitHub respondió %d" % r[0]))
		return
	if base() > 900:      # «Akai Yoru Prueba» (ios.yml le pone 9 adelante a la base): las actualizaciones son de la otra app
		_fail("Esta es la app de prueba y no se actualiza desde acá. Abrí «Akai Yoru», o instalá la prueba nueva")
		return
	var d: Variant = JSON.parse_string((r[2] as PackedByteArray).get_string_from_utf8())
	var files := {}
	if d is Dictionary and d.get("assets") is Array:
		for a: Variant in d.assets:
			if a is Dictionary and a.get("name") is String and a.get("url") is String and String(a.url).begins_with(api + "/"):
				files[a.name] = a.url
	var man := "manifiesto-pc" if OS.has_feature("akai_pc") else "manifiesto"      # las texturas de PC van en otro formato: paquete aparte
	if not files.has(man + ".json") or not files.has(man + ".firma"):
		_fail("La última versión publicada no trae actualización")
		return
	var m: PackedByteArray = await _small(files[man + ".json"])
	var s: PackedByteArray = await _small(files[man + ".firma"])
	if run != _run:
		return
	if m.is_empty() or s.is_empty():
		_fail("Se cortó la conexión con GitHub: esperá un rato y tocá Buscar de nuevo")
		return
	var i := read_manifest(m, s)
	if i.is_empty():
		_fail("La actualización no tiene la firma del juego: no se instala")
		return
	_part_url = files.get(i.pck, "")
	_judge(i)


## Manifiesto firmado -> datos, o {} si la firma o los datos no sirven.
static func read_manifest(m: PackedByteArray, s: PackedByteArray) -> Dictionary:
	var k := CryptoKey.new()
	if m.is_empty() or m.size() > 65536 or s.is_empty() or k.load_from_string(FileAccess.get_file_as_string(PUBLIC), true) != OK:
		return {}
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(m)
	if not Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), s, k):
		return {}
	var d: Variant = JSON.parse_string(m.get_string_from_utf8())
	if not d is Dictionary or not d.get("v") is String or not d.get("pck") is String or not d.get("sha") is String or not d.get("motor") is String:
		return {}
	if not RegEx.create_from_string("^[A-Za-z0-9._-]+\\.pck$").search(d.pck) or String(d.sha).length() != 64 or int(d.get("bytes", 0)) < 1 or int(d.bytes) > MAX_BYTES:
		return {}
	d["n"] = int(d.get("n", 0))
	d["base"] = int(d.get("base", 0))
	d["bytes"] = int(d.bytes)
	d["_m"] = Marshalls.raw_to_base64(m)
	d["_s"] = Marshalls.raw_to_base64(s)
	return d


func _judge(i: Dictionary) -> void:
	info = {}
	var g := Engine.get_version_info()
	if i.n <= number() or i.n == int(waiting().get("n", -1)):
		_set_step(S.READY if i.n == int(waiting().get("n", -1)) else S.LATEST)
	elif i.base != base() or i.motor != "%d.%d.%d" % [g.major, g.minor, g.patch]:
		_fail("La versión %s cambia cosas de fondo: esta vez hay que instalar la app nueva" % i.v)
	else:
		info = i
		_set_step(S.FOUND)


# ---------------------------------------------------------------- bajar de internet

func _part() -> String: return "%s/%s.part" % [DIR, String(info.sha).left(16)]


## Lo que ya habia bajado de esta misma version: se sigue desde ahi.
func _resume() -> int:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension() == "part" and DIR + "/" + f != _part():
			DirAccess.remove_absolute(DIR + "/" + f)
	var f := FileAccess.open(_part(), FileAccess.READ) if FileAccess.file_exists(_part()) else null
	var n := f.get_length() if f else 0
	if n > int(info.bytes):
		f.close()
		DirAccess.remove_absolute(_part())
		n = 0
	return n


func _append(b: PackedByteArray) -> bool:
	var f := FileAccess.open(_part(), FileAccess.READ_WRITE if FileAccess.file_exists(_part()) else FileAccess.WRITE)
	if f == null:
		return false
	f.seek_end()
	f.store_buffer(b)
	var ok := f.get_error() == OK
	f.close()
	if ok:
		_have += b.size()
		progress = float(_have) / float(info.bytes)
	return ok


func download() -> void:
	if step != S.FOUND or source != "red" or _part_url == "":
		return
	_run += 1
	var run := _run
	_have = _resume()
	progress = float(_have) / float(info.bytes)
	_set_step(S.DOWNLOADING)
	var bad := 0
	_real_url = ""
	while _have < int(info.bytes):
		if _real_url == "":
			_real_url = await _resolve(_part_url)
		var to := mini(_have + CHUNK, int(info.bytes)) - 1
		var r: Array = await _get_url(_real_url, "application/octet-stream", _real_url == _part_url, PackedStringArray(["Range: bytes=%d-%d" % [_have, to]])) if _real_url != "" else [0, PackedStringArray(), PackedByteArray()]
		if run != _run:
			return
		var b: PackedByteArray = r[2]
		if r[0] == 206 and b.size() == to - _have + 1:
			if not _append(b):
				_fail("No hay lugar en el teléfono")
				return
			bad = 0
			changed.emit()
			continue
		bad += 1
		_real_url = ""                     # la direccion vence a los pocos minutos: se pide otra
		if bad >= 4:
			_fail("Se cortó la descarga. Lo bajado queda guardado: tocá Bajar para seguir.")
			return
		await get_tree().create_timer(1.0 * bad).timeout
		if run != _run:
			return
	_verify()


# ---------------------------------------------------------------- comprobar e instalar

static func sha_of(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		h.update(f.get_buffer(1 << 20))
	return h.finish().hex_encode()


func _verify() -> void:
	_from = 0
	_set_step(S.VERIFYING)
	var p := _part()
	_task = WorkerThreadPool.add_task(func() -> void: _sha = sha_of(p))


func _process(dt: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_install()
	if _from != 0:
		_wait += dt
		if _wait > 4.0:
			_wait = 0.0
			_want.rpc_id(_from, String(info.sha), _have)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


func _install() -> void:
	if step != S.VERIFYING or info.is_empty():
		return
	if _sha != String(info.sha).to_lower():
		DirAccess.remove_absolute(_part())
		_fail("El archivo llegó dañado. Probá bajarlo de nuevo.")
		return
	var name_ := "akai-%d-%d.pck" % [info.base, info.n]
	var old := _json(DIR + "/estado.json")
	if DirAccess.rename_absolute(_part(), DIR + "/" + name_) != OK:
		_fail("No se pudo guardar la actualización")
		return
	var using := Boot.state.duplicate()          # la que anda ahora queda de respaldo
	using.erase("prev")
	var d := {"v": info.v, "n": info.n, "base": info.base, "pck": name_, "bytes": info.bytes, "sha": info.sha, "tries": 0, "ok": false, "m": info._m, "s": info._s, "prev": using}
	if old.has("pck") and old.pck != name_ and old.pck != using.get("pck", ""):
		DirAccess.remove_absolute(DIR + "/" + String(old.pck).get_file())
	Boot._write(d)
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension() == "pck" and f != name_ and f != using.get("pck", ""):
			DirAccess.remove_absolute(DIR + "/" + f)
	info = {}
	_set_step(S.READY)


## Vuelve a la version que trajo la app instalada.
func remove() -> void:
	Boot._wipe()
	info = {}
	_set_step(S.IDLE)


# ---------------------------------------------------------------- por Wi-Fi, de un telefono al otro (nombres y parametros fijos)

@rpc("any_peer", "reliable")
func _i_have(v: String, n: int, b: int, can: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	can = can and not OS.has_feature("akai_pc")      # entre la PC y un telefono no sirve el mismo paquete
	peers[id] = {"v": v.left(24), "n": n, "base": b, "can": can}
	changed.emit()
	if can and n > number() and b == base() and n != int(waiting().get("n", -1)):
		offered.emit(v.left(24))


## Par que tiene una version mas nueva que la mia (0 si ninguno).
func better() -> int:
	for id: int in peers:
		if peers[id].can and peers[id].n > number() and peers[id].base == base() and peers[id].n != int(waiting().get("n", -1)):
			return id
	return 0


func ask_wifi() -> void:
	var id := better()
	if id == 0 or busy():
		return
	source = "wifi"
	error = ""
	_from = id
	_wait = 0.0
	info = {}
	_set_step(S.CHECKING)
	_send_info.rpc_id(id)


@rpc("any_peer", "reliable")
func _send_info() -> void:
	if packed() and Boot.state.has("m"):
		_info.rpc_id(multiplayer.get_remote_sender_id(), String(Boot.state.m), String(Boot.state.s))


@rpc("any_peer", "reliable")
func _info(m: String, s: String) -> void:
	if multiplayer.get_remote_sender_id() != _from or step != S.CHECKING or m.length() > 90000 or s.length() > 4096:
		return
	var i := read_manifest(Marshalls.base64_to_raw(m), Marshalls.base64_to_raw(s))
	if i.is_empty():
		_from = 0
		_fail("La actualización no tiene la firma del juego: no se instala")
		return
	_judge(i)
	if step != S.FOUND:
		_from = 0
		return
	_have = _resume()
	progress = float(_have) / float(info.bytes)
	_wait = 0.0
	_set_step(S.DOWNLOADING)
	if _have == int(info.bytes):
		_verify()
	else:
		_want.rpc_id(_from, String(info.sha), _have)


@rpc("any_peer", "reliable")
func _want(sha: String, from: int) -> void:
	if not packed() or sha != String(Boot.state.get("sha", "")) or from < 0 or from >= int(Boot.state.bytes):
		return
	var f := FileAccess.open(DIR + "/" + String(Boot.state.pck), FileAccess.READ)
	if f == null:
		return
	f.seek(from)
	var id := multiplayer.get_remote_sender_id()
	for i in WINDOW:
		var b := f.get_buffer(PIECE)
		if b.is_empty():
			break
		_piece.rpc_id(id, from, b, i == WINDOW - 1)
		from += b.size()


@rpc("any_peer", "reliable")
func _piece(from: int, b: PackedByteArray, last: bool) -> void:
	if multiplayer.get_remote_sender_id() != _from or step != S.DOWNLOADING or from != _have or b.is_empty() or _have + b.size() > int(info.bytes):
		return
	_wait = 0.0
	if not _append(b):
		_from = 0
		_fail("No hay lugar en el teléfono")
		return
	if _have == int(info.bytes):
		_verify()
	elif last:
		changed.emit()
		_want.rpc_id(_from, String(info.sha), _have)

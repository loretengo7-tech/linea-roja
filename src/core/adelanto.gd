class_name Adelanto
extends RefCounted
## Lee archivos en otro hilo antes de que hagan falta: `listo` los pide y dice si ya estan. Leidos en el momento frenaban un cuadro entero.

static var _pide: Dictionary = {}      ## archivo -> true mientras se lee
static var _ya: Dictionary = {}        ## leidos y todavia sin usar: quien los usa se los queda y despues se sueltan


static func listo(l: Array) -> bool:
	var todo := true
	for f: String in l:
		if _ya.has(f):
			continue
		if not _pide.has(f):
			if ResourceLoader.has_cached(f):
				continue
			if ResourceLoader.load_threaded_request(f, "", false, ResourceLoader.CACHE_MODE_REUSE) == OK: _pide[f] = true
			todo = false
			continue
		if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			todo = false
			continue
		_ya[f] = ResourceLoader.load_threaded_get(f)
		_pide.erase(f)
	return todo


## Lo leido ya esta en uso: no hace falta retenerlo aca.
static func suelta(l: Array) -> void:
	for f: String in l:
		_ya.erase(f)


## Al salir del mundo: lo que se pide y no se retira queda en memoria para siempre.
static func limpia() -> void:
	for f: String in _pide:
		ResourceLoader.load_threaded_get(f)
	_pide.clear()
	_ya.clear()

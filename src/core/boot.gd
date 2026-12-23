extends Node
## Arranque: carga la actualizacion bajada (un .pck en user://) antes que cualquier otra parte del juego.
## Va primero en la lista de autoloads y NO puede nombrar otras clases del proyecto: si lo hiciera, quedarian cargadas en su version vieja.
## Este archivo es lo unico que una actualizacion no puede cambiar (el resto, la descarga incluida, esta en updater.gd): mantenerlo minimo.
##
## Red de seguridad: cada arranque suma un intento y el menu lo confirma cuando llego a mostrarse bien. Si una actualizacion nueva
## falla dos veces seguidas (o una que ya andaba, cuatro), se vuelve sola a la anterior o a la version instalada.

const DIR := "user://actualizacion"
const STATE := DIR + "/estado.json"

var state := {}                  ## lo que esta en uso: {v, n, base, pck, bytes, sha, tries, ok, prev}
var failed := ""                 ## version que se descarto en este arranque
var base := 0                    ## numero de la version instalada de verdad (la app)


func _init() -> void:
	base = int(ProjectSettings.get_setting("akai/base", 0))
	var d := _read()
	if d.is_empty():
		return
	if int(d.get("base", -1)) != base:        # se instalo la app nueva: lo bajado era para la anterior
		_wipe()
		return
	while not d.is_empty():
		var limit := 4 if d.get("ok", false) else 2
		var path := DIR + "/" + String(d.get("pck", "")).get_file()
		if int(d.get("tries", 0)) < limit and _fits(path, int(d.get("bytes", 0))):
			d["tries"] = int(d.get("tries", 0)) + 1
			_write(d)
			if ProjectSettings.load_resource_pack(path, true):
				state = d
				return
		failed = String(d.get("v", "?"))
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		var p: Variant = d.get("prev", {})
		d = p if p is Dictionary else {}
		d["tries"] = 0
		if not d.has("pck"):
			d = {}
	_write({})


func _fits(path: String, bytes: int) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	return f != null and bytes > 0 and f.get_length() == bytes


func _read() -> Dictionary:
	if not FileAccess.file_exists(STATE):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(STATE))
	return d if d is Dictionary and d.has("pck") else {}


func _write(d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(STATE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(STATE + ".tmp", STATE)


func _wipe() -> void:
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension() in ["pck", "part"]:
			DirAccess.remove_absolute(DIR + "/" + f)
	_write({})


## El menu llego a mostrarse y anda: la actualizacion queda como buena.
func confirm() -> void:
	var d := _read()
	if d.is_empty() or state.is_empty() or d.get("pck") != state.get("pck"):
		return
	if int(d.get("tries", 0)) == 0 and d.get("ok", false):
		return
	d["tries"] = 0
	d["ok"] = true
	state = d
	_write(d)

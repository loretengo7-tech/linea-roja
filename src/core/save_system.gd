extends Node
## Guardado local (sin servidores). Un unico JSON en user:// con ajustes, garaje, records y estadisticas.

const PATH := "user://linea_roja.json"

const DEFAULTS := {
	"settings": {
		"quality": -1, "fps": 60, "fullscreen": true, "vsync": true, "mouse_sens": 1.0, "dynamic_resolution": true, "render_scale": 0.0, "motion_blur": true, "mirrors": true, "mov_cabeza": true, "ao": true, "power_cut": true, "menos_destellos": false, "tifones": 1, "bloom": true, "show_fps": false, "learned_drop": 0, "learned_ver": "",
		"steering": "buttons", "sensitivity": 1.0, "tilt_deadzone": 0.03, "steer_assist": true, "traction_control": true, "abs": true,
		"auto_accelerate": false, "haptics": true, "camera": 0, "units": "kmh", "swap_sides": false,
		"vol_master": 1.0, "vol_engine": 0.85, "vol_fx": 0.9, "vol_ambient": 0.8, "vol_music": 0.55, "music_race": true, "music_menu": true, "menu_song": 0, "music_story": true, "radio": 1,
		"nitro_recharge": 1.0, "time_scale": 20.0, "needs_speed": 1.0, "fuel_use": 6.0, "traffic": 1, "fines": false, "police": true, "npc_crashes": true, "pvp": false, "look_sens": 1.0, "invert_look": false, "touch_scale": 1.0, "touch_alpha": 0.75, "vol_voice": 0.8, "minimap": true, "diag": false, "anime": true, "mundo_real": true,
	},
	"garage": {"selected": "", "cars": {}},
	"last_race": {},
	"records": {},
	"stats": {"races": 0, "wins": 0, "podiums": 0, "distance": 0.0, "time": 0.0, "top_speed": 0.0, "best_drift": 0.0, "nitro_time": 0.0, "crashes": 0},
}

signal setting_changed(key: String, value: Variant)

var data: Dictionary = {}
var path := PATH
var _dirty := false


func _ready() -> void:
	load_all()


func load_all() -> void:
	data = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		_merge(data, parsed)
		# Antes "Alto" venia de fabrica: quien no lo cambio pasa a la calidad automatica (una sola vez)
		if not (parsed as Dictionary).has("auto_quality") and int(data.settings.quality) == 2:
			data.settings.quality = -1
	data["auto_quality"] = true


## Mezcla lo guardado sobre los valores por defecto: una version nueva puede sumar claves sin romper partidas viejas.
func _merge(base: Dictionary, extra: Dictionary) -> void:
	for k: String in extra:
		if base.get(k) is Dictionary and extra[k] is Dictionary:
			_merge(base[k], extra[k])
		else:
			base[k] = extra[k]


func save_now() -> void:
	_dirty = false
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("No se pudo guardar: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


## Agrupa los guardados: mover un deslizador no escribe el disco en cada paso.
func touch() -> void:
	if _dirty:
		return
	_dirty = true
	await get_tree().create_timer(0.4).timeout
	if _dirty:
		save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _dirty:
			save_now()


func setting(key: String) -> Variant:
	return data.settings.get(key, DEFAULTS.settings.get(key))


func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	setting_changed.emit(key, value)
	touch()


func car_custom(id: String) -> Dictionary:
	return data.garage.cars.get(id, {})


func set_car_custom(id: String, custom: Dictionary) -> void:
	data.garage.cars[id] = custom
	touch()


func record_key(track: String, reverse_or_laps: String = "lap") -> String:
	return "%s/%s" % [track, reverse_or_laps]


## Devuelve true si es una marca nueva.
func submit_best_lap(track: String, car: String, time: float) -> bool:
	var k := record_key(track)
	var old: Dictionary = data.records.get(k, {})
	if old.is_empty() or time < float(old.time):
		data.records[k] = {"time": time, "car": car}
		touch()
		return true
	return false


func best_lap(track: String) -> float:
	return float(data.records.get(record_key(track), {}).get("time", 0.0))


func add_stat(key: String, amount: float) -> void:
	data.stats[key] = float(data.stats.get(key, 0.0)) + amount


func max_stat(key: String, value: float) -> void:
	data.stats[key] = maxf(float(data.stats.get(key, 0.0)), value)

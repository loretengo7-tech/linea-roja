extends Node
## Estilo grafico: anime (de fabrica) o realista. Va segundo en los autoloads, antes de que algo precargue un sombreador:
## en anime, cada shaders/x.gdshader se reemplaza por su variante shaders/anime/x.gdshader (tools/estilo/variantes.py).
## Cambiar en Ajustes reescribe el codigo de los mismos sombreadores, asi los materiales no se enteran.

signal cambio

const DIR := "res://shaders/anime/"
const LISTA := ["city_facade", "city_facade_cut", "city_facade_far", "city_facade_lite", "city_ground", "city_ground_lite", "city_ground_ssr", "shib_facade", "shib_facade_cut", "shib_facade_far", "shib_facade_lite", "shib_ground", "shib_ground_lite", "shib_ground_ssr", "shib_front", "shib_replica", "hito", "via", "tunnel", "facade", "ground", "road", "road_ssr", "terrain", "pais", "pais_ruta", "pais_casa", "concrete", "curb", "interior", "shib_people", "hero", "person", "person_hair", "kid", "crowd", "fur", "shib_signal", "traffic_signal", "shib_umbrella", "photo", "photo_cut", "goods", "surface", "carpaint", "car_part", "car_driver", "carbon", "pack_car", "pack_traffic", "traffic_car", "foliage", "sky", "post", "water", "pool"]

## Los que siguen siendo anime en el estilo mixto (mundo realista, gente anime).
const GENTE := ["shib_people", "hero", "person", "person_hair", "kid", "crowd", "fur", "shib_umbrella", "car_driver"]

var anime := true                 ## la gente
var mundo := true                 ## calles, casas, plantas, cielo y luz
var arboles := false              ## arboles de fotos (assets/real)
var _vivos: Array[Shader] = []


func _init() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://linea_roja.json")) if FileAccess.file_exists("user://linea_roja.json") else null
	if d is Dictionary and d.get("settings") is Dictionary:
		anime = bool(d.settings.get("anime", true))
	if OS.has_environment("ESTILO"):
		anime = OS.get_environment("ESTILO") != "realista"
		mundo = OS.get_environment("ESTILO") in ["anime", "medio"]
		arboles = OS.get_environment("ESTILO") != "anime"
	else:
		mundo = anime
		arboles = false      # todavia pesan demasiado de lejos para un celular
	if anime:
		for n: String in LISTA if mundo else GENTE:
			var s: Shader = load(DIR + n + ".gdshader")
			s.take_over_path("res://shaders/" + n + ".gdshader")
			_vivos.append(s)


func poner(a: bool) -> void:
	if a == anime:
		return
	anime = a
	mundo = a
	arboles = false
	_vivos.clear()
	for n: String in LISTA:
		var base := "res://shaders/" + n + ".gdshader"
		var s: Shader = load(base)
		s.code = FileAccess.get_file_as_string(DIR + n + ".gdshader" if a else base)
		_vivos.append(s)
	cambio.emit()

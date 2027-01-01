extends Node
## Estilo grafico: mundo real con gente anime (de fabrica), todo anime o todo realista. Va segundo en los autoloads, antes de que algo precargue un sombreador:
## en anime, cada shaders/x.gdshader se reemplaza por su variante shaders/anime/x.gdshader (tools/estilo/variantes.py).
## Lo que se elige en Ajustes se aplica al volver a abrir el juego.

signal cambio

const DIR := "res://shaders/anime/"
const LISTA := ["city_facade", "city_facade_cut", "city_facade_far", "city_facade_lite", "city_ground", "city_ground_lite", "city_ground_ssr", "shib_facade", "shib_facade_cut", "shib_facade_far", "shib_facade_lite", "shib_ground", "shib_ground_lite", "shib_ground_ssr", "shib_front", "shib_replica", "hito", "via", "tunnel", "facade", "ground", "road", "road_ssr", "terrain", "pais", "pais_ruta", "pais_casa", "edificio", "estacion", "concrete", "curb", "interior", "shib_people", "hero", "person", "person_hair", "kid", "crowd", "fur", "shib_signal", "traffic_signal", "shib_umbrella", "photo", "photo_cut", "goods", "relieve", "surface", "carpaint", "car_part", "car_driver", "carbon", "pack_car", "pack_traffic", "traffic_car", "foliage", "sky", "post", "water", "pool"]

## Los que siguen siendo anime en el estilo mixto (mundo realista, gente anime).
const GENTE := ["shib_people", "hero", "person", "person_hair", "kid", "crowd", "fur", "shib_umbrella", "car_driver"]

## Variables de los sombreadores agregadas despues de la 2.1.2, con su valor de arranque: igual que en project.godot (lo comprueba tests/viento_test).
const GLOBALES := {
	"quien": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO], "pisa_agua": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	"brisa": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0],
	"hunde": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	"luna": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 1, 0, 0)],
	"oleada": [RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2(0, 0.22)],
	"mundo_real": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0], "espejo_y": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, -100000.0],
	"sombra_nubes": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0], "viento": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.2], "helada": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0], "riada": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0], "vela": [RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2.ONE],
	"aire": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0.932, -0.362, 0, 0)], "sin_luz": [RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2.ZERO],
}

var anime := true                 ## la gente
var mundo := false                ## calles, casas, plantas, cielo y luz
var arboles := true               ## arboles de fotos (assets/real)
var _vivos: Array[Shader] = []


func _init() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://linea_roja.json")) if FileAccess.file_exists("user://linea_roja.json") else null
	if d is Dictionary and d.get("settings") is Dictionary:
		anime = bool(d.settings.get("anime", true))
		mundo = anime and not bool(d.settings.get("mundo_real", true))
		arboles = not mundo
	# En Android el mundo arranca pintado: con el real (2.1.3 y 2.1.4) aparecio un cierre que con el pintado no pasaba. Solo hasta que se elija otro en Ajustes
	if OS.get_name() == "Android" and not (d is Dictionary and d.get("settings") is Dictionary and d.settings.get("mundo_elegido", false)):
		mundo = anime
		arboles = not mundo
	Centinela.leer(String(ProjectSettings.get_setting("application/config/version", "")))
	if Centinela.caidas >= 2:      # el telefono cerro el juego dos veces: vuelve el mundo pintado, que pide mucho menos
		anime = true
		mundo = true
		arboles = false
	if OS.has_environment("ESTILO"):
		anime = OS.get_environment("ESTILO") != "realista"
		mundo = OS.get_environment("ESTILO") in ["anime", "medio"]
		arboles = OS.get_environment("ESTILO") != "anime"
	# Las apps instaladas antes de que existiera una variable no la traen en su project.godot (la actualizacion no lo cambia): se agrega aca
	for n: String in GLOBALES:
		if not ProjectSettings.has_setting("shader_globals/" + n):
			RenderingServer.global_shader_parameter_add(n, GLOBALES[n][0], GLOBALES[n][1])
	RenderingServer.global_shader_parameter_set("mundo_real", float(not mundo))
	# Se cargan todos aca, en cualquier estilo: si uno se carga por primera vez en un hilo que arma muebles mientras el principal lo espera, el juego se traba.
	for n: String in LISTA:
		var pintado := anime and (mundo or n in GENTE)
		var s: Shader = load((DIR if pintado else "res://shaders/") + n + ".gdshader")
		if pintado:
			s.take_over_path("res://shaders/" + n + ".gdshader")
		_vivos.append(s)
	for n: String in ["arbol_real", "arbol_lejos", "bosque", "pueblo", "pueblo_tex"]:
		_vivos.append(load("res://shaders/" + n + ".gdshader"))


## Interiores de los locales que se ven desde la calle (tools/vitrinas.gd), con la gente y los colores del estilo puesto.
func vitrinas() -> String:
	return "res://assets/textures/vitrinas_%s.webp" % ("realista" if not anime else "anime" if mundo else "mixto")


## La apertura, el final y el menu se pintaron con la luz del estilo anime: la conservan mientras estan en pantalla (+1 al entrar, -1 al salir).
var _pintadas := 0
func pintada(d: int) -> void:
	_pintadas += d
	RenderingServer.global_shader_parameter_set("mundo_real", float(not mundo and _pintadas == 0))


## Solo para las pruebas: reescribir un sombreador mientras otros hilos preparan sus programas puede trabar el juego para siempre (visto en la
## computadora con el mundo abierto). Por eso Ajustes guarda el estilo y se aplica al abrir el juego de nuevo.
## a: gente anime. m: mundo pintado (por defecto, igual que la gente). Lo ya construido cambia al volver a entrar al mundo.
func poner(a: bool, m := a) -> void:
	if a == anime and m == mundo:
		return
	anime = a
	mundo = m
	arboles = not m
	pintada(0)
	Models.olvidar()
	_vivos.clear()
	for n: String in LISTA:
		var base := "res://shaders/" + n + ".gdshader"
		var s: Shader = load(base)
		s.code = FileAccess.get_file_as_string(DIR + n + ".gdshader" if (a if n in GENTE else m) else base)
		_vivos.append(s)
	cambio.emit()

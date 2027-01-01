class_name Radio
extends Node
## La radio del vehiculo: cuatro emisoras con musica libre. Siguen al aire aunque nadie las escuche: al cambiar y volver, el tema va por otra parte.
## Suena con alguien al volante y el motor prendido; baja cuando alguien habla y calla con la musica de la historia.

const DIR := "res://assets/audio/"
## nombre, dial, temas: [archivo, segundos, titulo, autor]
const EMISORAS := [
	["Lluvia FM", "76.4", [["radio/lofi_1", 150.0, "Japanese Lofi HipHop", "pickentcode"], ["radio/lofi_2", 134.5, "Shinsei", "obscure music"], ["radio/lofi_5", 168.7, "A cup of tea", "TAD"], ["radio/lofi_6", 98.8, "Rainy Forest", "TAD"]]],
	["Neón FM", "80.1", [["radio/neon_1", 203.6, "Midnight Drive", "congusbongus"], ["radio/neon_4", 199.3, "Chillwave Nightdrive", "Bogart VGM"], ["radio/neon_3", 143.4, "Synth Wave", "Pro Sensory"], ["radio/neon_5", 210.1, "Maximum Overdrive", "Bogart VGM"]]],
	["Radio Sakura", "83.5", [["radio/sakura_1", 62.2, "Sakura (Variation)", "WuxiaScrub"], ["music_menu_2", 268.2, "Arukas Bloom", "TAD"], ["radio/sakura_2", 190.0, "Kamogawa Nightbreak", "Ruskerdax"], ["music_menu_3", 160.0, "Hot Springs Town", "Kistol"], ["music_menu_4", 106.8, "Shinrin-Yoku", "Varon Kein"]]],
	["Asfalto FM", "88.0", [["radio/asfalto_1", 144.4, "Midnight Cruiser", "Zane Little Music"], ["radio/asfalto_2", 201.5, "Funkorama", "Kevin MacLeod"], ["radio/asfalto_4", 79.7, "Hyper Ultra Racing", "cynicmusic"]]],
]
const DB := -5.0

var fleet: Fleet               ## de quien es el vehiculo; lo pone Fleet al subirse
var tema := -1                 ## el que esta sonando
var _p := AudioStreamPlayer.new()
var _t := 0.0
var _pide := ""


func _ready() -> void:
	_p.bus = "Music"
	_p.volume_db = -60.0
	add_child(_p)


static func puesta() -> int: return clampi(int(SaveSystem.setting("radio")), 0, EMISORAS.size())


## Lo que esta al aire ahora en la emisora `e` (1 a 4): [tema, segundo por el que va].
static func al_aire(e: int, ahora := -1.0) -> Array:
	var l: Array = EMISORAS[e - 1][2]
	var total := 0.0
	for x: Array in l: total += x[1]
	var t := fposmod((Time.get_unix_time_from_system() if ahora < 0.0 else ahora) + e * 97.0, total)
	for i in l.size():
		if t < l[i][1]: return [i, t]
		t -= l[i][1]
	return [0, 0.0]


## Pasa a la emisora siguiente; despues de la ultima se apaga. Devuelve [titulo, detalle] para avisar.
func siguiente() -> Array:
	var e := (puesta() + 1) % (EMISORAS.size() + 1)
	SaveSystem.set_setting("radio", e)
	_corta()
	_t = 0.0
	if e == 0: return ["Radio apagada", ""]
	var x: Array = EMISORAS[e - 1][2][al_aire(e)[0]]
	return ["%s  %s" % [EMISORAS[e - 1][0], EMISORAS[e - 1][1]], "%s, de %s" % [x[2], x[3]]]


func sonando() -> bool: return _p.playing


func _quiere() -> bool: return puesta() > 0 and is_instance_valid(fleet) and fleet.is_inside_tree() and fleet.driving != null and fleet.engine_on


func _corta() -> void:
	_p.stop()
	_p.stream = null
	_p.volume_db = -60.0
	_pide = ""
	tema = -1


func _process(dt: float) -> void:
	var va := _quiere()
	if _p.playing:
		var callada: bool = not va or AudioManager.con_musica()
		_p.volume_db = move_toward(_p.volume_db, -60.0 if callada else DB - 11.0 if AudioManager.hablando() else DB, dt * (70.0 if callada else 30.0 if _p.volume_db > -25.0 else 90.0))
		if not va and _p.volume_db <= -59.0: _corta()
	_t -= dt
	if _t > 0.0 or not va: return
	_t = 0.2
	var q := al_aire(puesta())
	if tema != q[0] and _pide == "":      # el archivo se trae en otro hilo: cambiar de tema no frena el juego
		_pide = DIR + EMISORAS[puesta() - 1][2][q[0]][0] + ".ogg"
		if ResourceLoader.load_threaded_request(_pide) != OK: _pide = ""; return
	if _pide == "" or ResourceLoader.load_threaded_get_status(_pide) != ResourceLoader.THREAD_LOAD_LOADED: return
	_p.stream = ResourceLoader.load_threaded_get(_pide)
	_p.volume_db = -40.0
	_p.play(minf(q[1], _p.stream.get_length() - 0.5))
	tema = q[0]
	_pide = ""

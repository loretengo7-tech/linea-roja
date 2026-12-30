class_name CampoSonoro
extends Node3D
## Bichos y pajaros que se oyen alrededor, cada uno desde su lugar: segun la estacion, la hora, el tiempo y si es campo, pueblo o ciudad.
## Con lluvia fuerte se callan; despues de llover cantan las ranas y gotean los aleros.

const VOCES := 5
## sonido: [estaciones (0 invierno, 1 primavera, 2 verano, 3 otoño), desde, hasta, campo, pueblo, ciudad, volumen, altura, alcance, tono +-]
const QUIEN := {
	"cigarra_0": [[2], 6.5, 18.0, 1.0, 1.0, 0.5, -13.0, 5.0, 60.0, 0.05],
	"cigarra_1": [[2], 7.0, 17.5, 1.0, 0.9, 0.35, -10.0, 5.0, 65.0, 0.04],
	"higurashi": [[2, 3], 17.0, 19.6, 1.0, 0.8, 0.12, -9.0, 6.0, 75.0, 0.05],
	"grillo_0": [[3], 18.5, 5.0, 1.0, 0.9, 0.3, -14.0, 0.2, 34.0, 0.03],
	"grillo_1": [[2, 3], 19.0, 5.0, 1.0, 1.0, 0.45, -15.0, 0.2, 32.0, 0.06],
	"ranas": [[1, 2], 18.8, 5.5, 1.0, 0.5, 0.0, -11.0, 0.1, 70.0, 0.08],
	"uguisu": [[1], 5.5, 16.0, 0.8, 0.45, 0.06, -9.0, 6.0, 80.0, 0.04],
	"milano": [[0, 1, 2, 3], 8.0, 16.5, 0.35, 0.18, 0.0, -10.0, 34.0, 140.0, 0.05],
}
const SEGUIDOS := ["cigarra_0", "ranas"]      ## suenan sin parar un buen rato; los demas cantan y callan

var _v: Array[AudioStreamPlayer3D] = []
var _hasta: PackedFloat32Array = []
var _t := 2.0
var _reloj := 0.0
var _aire := AudioStreamPlayer.new()
var _soplido := 0.0


func _init() -> void:
	name = "CampoSonoro"


func _ready() -> void:
	_aire.bus = "Outside"
	add_child(_aire)
	for i in VOCES:
		var a := AudioStreamPlayer3D.new()
		a.bus = "Outside"
		a.unit_size = 9.0
		a.attenuation_filter_cutoff_hz = 9000.0
		add_child(a)
		_v.append(a)
		_hasta.append(0.0)


## Que puede sonar ahora: [[nombre, peso]...]. Aparte, para poder probarlo.
static func puede(estacion: int, hora: float, campo: float, pueblo: float, ciudad: float, lluvia: float, mojado: float, frio: float) -> Array:
	var r: Array = []
	if lluvia > 0.3: return r
	for k: String in QUIEN:
		var q: Array = QUIEN[k]
		var ahora: bool = hora >= q[1] and hora < q[2] if q[1] < q[2] else hora >= q[1] or hora < q[2]
		var ranas_ya: bool = k == "ranas" and mojado > 0.4 and estacion != 0
		if not (estacion in q[0]) and not ranas_ya or not ahora and not ranas_ya or frio > 0.3 and k != "milano": continue
		var p: float = q[3] * campo + q[4] * pueblo + q[5] * ciudad
		if p > 0.01: r.append([k, p])
	return r


## `lugar`: 0 campo, 1 pueblo, 2 ciudad.
func tick(dt: float, oido: Vector3, afuera: bool, lugar: int, estacion: int, hora: float, lluvia: float, mojado: float, frio: float) -> void:
	_reloj += dt
	_silba(dt, oido, afuera, lugar)
	for i in VOCES:
		if _v[i].playing and (_reloj > _hasta[i] or not afuera or lluvia > 0.45 or _v[i].global_position.distance_to(oido) > _v[i].max_distance + 10.0):
			_v[i].volume_db -= dt * 22.0
			if _v[i].volume_db < -50.0: _v[i].stop()
	_t -= dt
	if _t > 0.0 or not afuera: return
	_t = randf_range(1.2, 4.5)
	var libre := -1
	for i in VOCES:
		if not _v[i].playing: libre = i
	if libre < 0: return
	if lluvia < 0.1 and mojado > 0.35 and lugar > 0 and randf() < 0.5:      # todavia gotean los aleros
		_canta(libre, "gota", oido, 3.0 + randf() * 5.0, 0.2, -8.0, 18.0, 0.25)
		_t = randf_range(0.25, 1.1)
		return
	var l := puede(estacion, hora, float(lugar == 0), float(lugar == 1), float(lugar == 2), lluvia, mojado, frio)
	if l.is_empty(): return
	var e: Array = l[randi() % l.size()]
	if randf() > float(e[1]): return
	var q: Array = QUIEN[e[0]]
	if e[0] in SEGUIDOS and _v.any(func(a: AudioStreamPlayer3D) -> bool: return a.playing and a.has_meta("q") and a.get_meta("q") == e[0]): return
	_canta(libre, e[0], oido, randf_range(9.0, 26.0), q[7], q[6], q[8], q[9])


## El viento se oye crecer con cada rafaga, la misma que dobla los arboles. Con brisa, nada.
func _silba(dt: float, oido: Vector3, afuera: bool, lugar: int) -> void:
	var k := smoothstep(0.16, 1.1, Viento.soplo(oido)) * (1.0 if lugar == 0 else 0.75) * (1.0 if afuera else 0.18)
	_soplido = lerpf(_soplido, k, 1.0 - exp(-dt * 1.6))
	if _soplido > 0.015 and not _aire.playing:
		_aire.stream = AudioManager.sound("wind", true)
		if _aire.stream: _aire.play()
	elif _soplido < 0.008 and _aire.playing: _aire.stop()
	_aire.volume_db = linear_to_db(maxf(_soplido, 0.0001)) - 10.0
	_aire.pitch_scale = 0.62 + 0.30 * _soplido


func _canta(i: int, q: String, oido: Vector3, lejos: float, alto: float, db: float, alcance: float, tono: float) -> void:
	var a := _v[i]
	var s := AudioManager.sound(q, q in SEGUIDOS)
	if s == null: return
	var g := randf() * TAU
	a.global_position = oido + Vector3(cos(g) * lejos, alto, sin(g) * lejos)
	a.stream = s
	a.volume_db = db + randf_range(-3.0, 1.0)
	a.pitch_scale = 1.0 + randf_range(-tono, tono)
	a.max_distance = alcance
	a.set_meta("q", q)
	a.play()
	_hasta[i] = _reloj + (randf_range(18.0, 45.0) if q in SEGUIDOS else s.get_length() + 0.2)

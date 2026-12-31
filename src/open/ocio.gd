class_name Ocio
extends RefCounted
## Lo que hace la gente cuando no hace nada: tirita y se frota las manos con frio, se abanica con calor, se hace sombra con la mano si el sol pega,
## se sacude el agua al llegar a un reparo, estornuda, bosteza de noche, mira el reloj o se estira.

const ESPERA := 9.0                 ## segundos quieto hasta el primer gesto
## Como esta el dia: lo pone el mundo (open_world).
static var dia := {"hora": 12.0, "estacion": 1, "llueve": 0.0, "sol": 1.0, "nieve": 0.0, "adentro": false}

var _quieto := 0.0
var _hasta := 0.0
var _prox := ESPERA
var _mojaba := false
var _rng := RandomNumberGenerator.new()


## [[gesto, segundos, peso]...] para ese momento. `mojado`: cuanta agua lleva la ropa.
static func lista(e: Dictionary, mojado := 0.0) -> Array:
	var frio: float = maxf(maxf(1.0 if e.estacion == 0 else 0.35 if e.estacion == 3 and (e.hora < 8.0 or e.hora > 19.0) else 0.0, e.nieve), mojado * 0.8) * (0.25 if e.adentro else 1.0)
	var calor: float = float(e.estacion == 2) * float(e.hora > 9.0 and e.hora < 19.0) * (1.0 - e.llueve) * (0.3 if e.adentro else 1.0)
	var r := [["idle2", 5.0, 1.0], ["mira_muneca", 3.4, 0.7], ["stretch", 4.0, 0.7]]
	if frio > 0.2: r.append_array([["frio", 4.8, 2.2 * frio], ["frota_manos", 4.0, 2.2 * frio], ["estornuda", 2.3, 0.9 * frio]])
	if calor > 0.2: r.append_array([["abanica", 4.8, 2.0 * calor], ["seca_frente", 3.4, 1.6 * calor]])
	if e.sol > 0.6 and not e.adentro and e.hora > 7.5 and e.hora < 17.5: r.append(["tapa_sol", 4.2, 1.4])
	if e.hora > 22.0 or e.hora < 7.0: r.append(["yawn", 3.0, 1.6])
	if e.estacion == 1: r.append(["estornuda", 2.3, 0.7])      # el polen de los cedros
	if e.llueve < 0.1 and not e.adentro: r.append(["mira_cielo", 5.0, 0.8])
	return r


static func elige(rng: RandomNumberGenerator, mojado := 0.0) -> Array:
	var l := lista(dia, mojado)
	var t := 0.0
	for g: Array in l: t += g[2]
	t *= rng.randf()
	for g: Array in l:
		t -= g[2]
		if t <= 0.0: return g
	return l[0]


## Para los demas: `base` casi siempre y, cada tanto, un gesto. Cada persona tiene su propio reloj.
static func rato(h: Human, base: String, t: float) -> String:
	if GraphicsSettings.level < 1: return base
	var s: int = h.get_instance_id() % 997
	var u := t + s * 0.37
	var v := int(u / 17.0)
	if h.get_meta("ocio_v", -1) != v:
		var az := RandomNumberGenerator.new()
		az.seed = hash([s, v])
		h.set_meta("ocio_v", v)
		h.set_meta("ocio", elige(az) if az.randf() < 0.55 else [base, 0.0, 0.0])
	var g: Array = h.get_meta("ocio")
	return g[0] if fmod(u, 17.0) < g[1] else base


## Quien juega. `libre`: esta de pie, sin nada en las manos ni ninguna accion o charla en curso.
func tick(dt: float, w: Walker, libre: bool, mojado: float) -> void:
	var cae: bool = dia.llueve > 0.15 and not dia.adentro
	if not libre or w.speed > 0.08:
		_quieto = 0.0
		_prox = ESPERA
		w.ocio = ""
		if cae: _mojaba = true
		return
	_quieto += dt
	if _mojaba and not cae and mojado > 0.35 and _quieto > 0.5:      # llego al reparo
		_mojaba = false
		_pon(w, ["sacude_agua", 2.4])
	elif w.ocio != "" and _quieto > _hasta:
		w.ocio = ""
		_prox = _quieto + _rng.randf_range(7.0, 16.0)
	elif w.ocio == "" and _quieto > _prox: _pon(w, elige(_rng, mojado))


func _pon(w: Walker, g: Array) -> void:
	w.ocio = g[0]
	_hasta = _quieto + g[1]

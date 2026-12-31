class_name Eco
extends RefCounted
## Como suena el lugar donde esta el oido: tira unos rayos y mide si hay techo y a que distancia quedan las paredes.
## Un tunel o un anden cubierto retumban; una pieza con alfombra, apenas; un callejon devuelve un poco; a cielo abierto, nada.

const LEJOS := 20.0
var mojado := 0.0              ## cuanto eco, 0 a 1
var tam := 0.5                 ## 0 pieza, 1 nave enorme
var _quiere := 0.0
var _t := 0.0


## [cuanto eco, tamaño] de un lugar: `alto` del techo (INF si no hay) y las distancias a las paredes (INF donde no hay).
static func lugar(alto: float, paredes: Array, casa := false) -> Array:
	var hay := 0
	var suma := 0.0
	for d: float in paredes:
		if d < LEJOS:
			hay += 1
			suma += d
	var cerrado := float(hay) / maxf(paredes.size(), 1.0)
	var ancho := suma / hay if hay else LEJOS
	if not is_finite(alto): return [0.06 * smoothstep(0.5, 1.0, cerrado) * smoothstep(9.0, 2.5, ancho), 0.35]
	var grande := clampf((ancho + minf(alto, 12.0)) / 22.0, 0.0, 1.0)
	return [lerpf(0.04, 0.30, grande) * (0.35 + 0.65 * cerrado) * (0.4 if casa else 1.0), lerpf(0.25, 0.85, grande)]


func tick(dt: float, w: World3D, p: Vector3, tunel: bool, casa: bool) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		var r := [0.30, 0.68] if tunel else _mide(w, p, casa)
		_quiere = r[0]
		tam = lerpf(tam, r[1], 0.6)
	mojado = move_toward(mojado, _quiere, dt * 0.35)
	AudioManager.set_eco(mojado, tam, casa)


func _mide(w: World3D, p: Vector3, casa: bool) -> Array:
	var s := w.direct_space_state
	var d := func(v: Vector3) -> float:
		var h := s.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + v, 1))
		return INF if h.is_empty() else p.distance_to(h.position)
	var alto: float = d.call(Vector3.UP * 16.0)
	var l: Array = []
	for i in 4: l.append(d.call(Vector3(LEJOS, 0, 0).rotated(Vector3.UP, 0.4 + i * PI * 0.5)))
	return lugar(alto, l, casa)

class_name CabezaConductor
extends RefCounted
## La cabeza de quien maneja, para la vista interior: un peso sobre un cuello. Se va para adelante al frenar, para atras al acelerar,
## para afuera en la curva y rebota con los pozos y el tipo de piso. Los ojos compensan casi todo el giro, como los de cualquiera.

const TOPE := Vector3(0.050, 0.032, 0.070)      ## hasta donde se corre (costado, alto, fondo), en metros
const RIGIDEZ := Vector3(150.0, 420.0, 130.0)
const FRENO := Vector3(15.0, 19.0, 15.0)
const CUELLO := Vector3(0, -0.10, 0.085)        ## de los ojos al punto donde gira la cabeza
## Aspereza del piso: cuanto sacude (m/s2 a 70 km/h) y cada cuantos metros.
const PISO := {"asphalt": [0.55, 3.1], "curb": [6.0, 0.55], "sidewalk": [1.7, 0.62], "stone": [2.6, 0.45], "dirt": [4.2, 1.5], "grass": [4.6, 1.8], "sand": [3.0, 2.6], "snow": [2.2, 2.4]}

var corre := Vector3.ZERO      ## donde esta la cabeza respecto del asiento, en el marco del auto
var tiembla := 0.0             ## cuanto sacude el piso ahora, 0 a 1: tambien lo siente el volante
var _v := Vector3.ZERO
var _antes := Vector3.INF
var _a := Vector3.ZERO
var _metros := 0.0
var _t := 0.0


func suelta() -> void:
	corre = Vector3.ZERO
	_v = Vector3.ZERO
	_a = Vector3.ZERO
	_antes = Vector3.INF


func anda(dt: float, marco: Basis, vel: Vector3, piso: String, toca: bool) -> void:
	if dt <= 0.0: return
	_t += dt
	var a := (vel - _antes) / dt if _antes.is_finite() else Vector3.ZERO
	_antes = vel
	if a.length() > 90.0: a = a.normalized() * 90.0 if a.length() < 400.0 else Vector3.ZERO      # un choque sacude; si lo movieron de lugar, no
	_a = _a.lerp(marco.inverse() * a, 1.0 - exp(-dt * 22.0))
	var rapido := vel.length()
	_metros = fmod(_metros + rapido * dt, 10000.0)
	var d: Array = PISO.get(piso, PISO.asphalt)
	var fuerza: float = d[0] * smoothstep(0.5, 20.0, rapido) * (1.0 + rapido / 60.0) if toca else 0.0
	tiembla = lerpf(tiembla, clampf(fuerza / 6.0, 0.0, 1.0), 1.0 - exp(-dt * 8.0))
	var x: float = _metros / d[1]
	var pozos := Vector3(_ruido(x * 0.7 + 40.0) * 0.45, _ruido(x) + 0.5 * _ruido(x * 2.3 + 9.0), _ruido(x * 0.5 + 80.0) * 0.25) * fuerza
	var resto := dt
	while resto > 0.0:
		var h := minf(resto, 0.012)
		resto -= h
		_v += (-_a * Vector3(0.9, 1.0, 0.9) + pozos * 3.0 - corre * RIGIDEZ - _v * FRENO) * h
		corre += _v * h
	for e in 3:
		var tope: float = TOPE[e]
		if absf(corre[e]) > tope:
			corre[e] = signf(corre[e]) * tope
			_v[e] *= 0.3


## Adonde van los ojos: lo que se corre la cabeza, el cuello que gira con la mirada y la respiracion.
func ojos(mirada: Basis) -> Vector3:
	return corre + (mirada * -CUELLO + CUELLO) + Vector3(0, sin(_t * 1.6) * 0.0014, 0)


## Lo que se ladea y cabecea. Poco: la vista se queda en la calle.
func ladeo() -> Vector3:
	return Vector3(corre.z * 0.35 + corre.y * 0.25, 0, -corre.x * 0.75)


static func _ruido(x: float) -> float:
	var i := floorf(x)
	var f := x - i
	var a := fposmod(sin(i * 127.1) * 43758.5453, 1.0)
	var b := fposmod(sin((i + 1.0) * 127.1) * 43758.5453, 1.0)
	return lerpf(a, b, f * f * (3.0 - 2.0 * f)) * 2.0 - 1.0

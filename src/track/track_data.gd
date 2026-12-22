class_name TrackData
extends Resource
## Geometria muestreada del circuito (cada STEP metros). La usan IA, vueltas, camaras, minimapa y clima.

const STEP := 4.0

@export var id: String
@export var length: float
@export var count: int
@export var pos: PackedVector3Array
@export var right: PackedVector3Array
@export var up: PackedVector3Array
@export var half_width: PackedFloat32Array
## Ancho transitable fuera del asfalto, izquierda / derecha, hasta la barrera.
@export var shoulder_l: PackedFloat32Array
@export var shoulder_r: PackedFloat32Array
## Linea de carrera: desplazamiento lateral (+ derecha) y curvatura con signo (+ derecha).
@export var line: PackedFloat32Array
@export var curvature: PackedFloat32Array
## 0 normal, 1 tunel, 2 puente.
@export var kind: PackedByteArray
@export var checkpoints: PackedFloat32Array
@export var shoulder_surface: String = "grass"
@export var lamp_spacing: float = 0.0
@export var pit_side: float = 1.0


func wrap_index(i: int) -> int:
	return posmod(i, count)


func forward(i: int) -> Vector3:
	return (pos[wrap_index(i + 1)] - pos[wrap_index(i)]).normalized()


## Muestra mas cercana a `p` buscando alrededor de `hint` (o en todo el circuito si hint < 0).
func nearest(p: Vector3, hint: int = -1, window: int = 12) -> int:
	var best := 0
	var bd := INF
	if hint < 0:
		for i in count:
			var d := pos[i].distance_squared_to(p)
			if d < bd:
				bd = d
				best = i
		return best
	for k in range(-window, window + 1):
		var i := posmod(hint + k, count)
		var d := pos[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best


## Coordenadas de pista: x = distancia recorrida, y = lateral (+ derecha), z = altura sobre el asfalto.
func project(p: Vector3, i: int) -> Vector3:
	var f := forward(i)
	var d := p - pos[i]
	return Vector3(fposmod(i * STEP + d.dot(f), length), d.dot(right[i]), d.dot(up[i]))


func sample(s: float, lateral: float = 0.0) -> Vector3:
	var t := fposmod(s, length) / STEP
	var i := int(t) % count
	var j := (i + 1) % count
	var u := t - floorf(t)
	return pos[i].lerp(pos[j], u) + right[i].lerp(right[j], u) * lateral


func sample_f(arr: PackedFloat32Array, s: float) -> float:
	var t := fposmod(s, length) / STEP
	var i := int(t) % count
	return lerpf(arr[i], arr[(i + 1) % count], t - floorf(t))


func transform_at(s: float, lateral: float = 0.0, height: float = 0.0) -> Transform3D:
	var i := int(fposmod(s, length) / STEP) % count
	var f := forward(i)
	var u := up[i]
	var r := f.cross(u).normalized()
	return Transform3D(Basis(r, r.cross(f).normalized(), -f), sample(s, lateral) + u * height)


## Tipo de superficie en un punto lateral: asfalto, piano o borde del circuito.
func surface(i: int, lateral: float) -> String:
	var over := absf(lateral) - half_width[i]
	if over <= 0.0:
		return "asphalt"
	if over < 1.1:
		return "curb"
	return "asphalt" if kind[i] != 0 else shoulder_surface

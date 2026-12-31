class_name Paradores
extends RefCounted
## Los paradores de ruta: donde estan (tools/pais/paradores.gd los eligio) y el terreno emparejado abajo de cada uno. El edificio es Parador.

const ANCHO := 27.0              ## media playa, a lo largo de la ruta
const FONDO := 34.0
static var lista: Array = []
static var _b: Dictionary = {}   ## indice del parador por baldosas de 64 m


## Lo llama Pais al leer el mapa, antes de que se arme el terreno.
static func leer() -> void:
	var t: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pais/paradores.json"))
	lista = t if t is Array else []
	_b.clear()
	for i in lista.size():
		var s: Dictionary = lista[i]
		s["l"] = FONDO
		s["a"] = ANCHO
		s["caminos"] = []
		s["hitos"] = [["parador", 0, 0, -s.f[0], -s.f[1], 0, 0, []]]
		var c := Vector2(s.o[0], s.o[2])
		for z in range(floori((c.y - 64.0) / 64.0), floori((c.y + 64.0) / 64.0) + 1):
			for x in range(floori((c.x - 64.0) / 64.0), floori((c.x + 64.0) / 64.0) + 1): _b[Vector2i(x, z)] = i
		var f := Vector2(s.f[0], s.f[1])
		for u in range(-24, 25, 12):      # nada de arboles ni casas ahi
			for v: float in [8.0, 18.0, 28.0]: Pais._ocupa(c + Vector2(f.y, -f.x) * u + f * v, 13.0)


static func es(s: Dictionary) -> bool: return s.hitos[0][0] == "parador"


## Marco: x a lo largo de la ruta, z hacia la calzada. El origen, en su borde.
static func marco(s: Dictionary) -> Transform3D:
	var z := Vector3(-float(s.f[0]), 0, -float(s.f[1])).normalized()
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(s.o[0], s.o[1], s.o[2]))


## Suelo `h` ya emparejado: la playa va a la altura de la ruta y alrededor se funde con el campo.
static func aplana(x: float, z: float, h: float) -> float:
	var i: int = _b.get(Vector2i(floori(x / 64.0), floori(z / 64.0)), -1)
	if i < 0: return h
	var s: Dictionary = lista[i]
	var d := Vector2(x - s.o[0], z - s.o[2])
	var f := Vector2(s.f[0], s.f[1])
	var v := d.dot(f)
	if v <= 0.0: return h
	var u := d.dot(Vector2(-f.y, f.x))
	var lejos := Vector2(maxf(absf(u) - ANCHO - 2.0, 0.0), maxf(v - FONDO - 2.0, 0.0)).length()
	return lerpf(h, float(s.o[1]) + float(s.s) * u - 0.30, (1.0 - smoothstep(0.0, 18.0, lejos)) * smoothstep(0.0, 4.0, v))


## Si el punto cae en la playa o en sus entradas: ahi no van postes, barandas ni paradas.
static func frente(x: float, z: float, margen := 2.0) -> bool:
	var i: int = _b.get(Vector2i(floori(x / 64.0), floori(z / 64.0)), -1)
	if i < 0: return false
	var s: Dictionary = lista[i]
	var d := Vector2(x - s.o[0], z - s.o[2])
	var f := Vector2(s.f[0], s.f[1])
	return absf(d.dot(Vector2(-f.y, f.x))) < ANCHO + margen and d.dot(f) > -1.0 and d.dot(f) < FONDO + margen

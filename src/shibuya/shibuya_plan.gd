class_name ShibuyaPlan
extends RefCounted
## Datos del barrio: relieve, calles, senderos, locales, viviendas. Coordenadas locales en metros (x = este, z = sur) y ORIGIN en el mundo.

const ORIGIN := Vector3(6000, 0, 0)

static var data: Dictionary = {}
static var _h := PackedFloat32Array()
static var _r := {}


static func ensure() -> void:
	if not data.is_empty():
		return
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/shibuya/plano.json"))
	_r = data.relief
	_h = PackedFloat32Array(_r.h)


static func here(p: Vector3) -> bool: return p.x > 3000.0


## Altura de la calzada en un punto del mundo.
static func height(x: float, z: float) -> float:
	var gx := clampf((x - ORIGIN.x - float(_r.x)) / float(_r.g), 0.0, float(_r.nx) - 1.001)
	var gz := clampf((-(z - ORIGIN.z) - float(_r.n)) / float(_r.g), 0.0, float(_r.ny) - 1.001)
	var i := int(gx)
	var j := int(gz)
	var u := gx - i
	var v := gz - j
	var w := int(_r.nx)
	return lerpf(lerpf(_h[j * w + i], _h[j * w + i + 1], u), lerpf(_h[(j + 1) * w + i], _h[(j + 1) * w + i + 1], u), v)


static func at(x: float, z: float, dy := 0.0) -> Vector3:
	var p := ORIGIN + Vector3(x, 0, z)
	p.y = height(p.x, p.z) + dy
	return p


static func cell(p: Vector3) -> Vector2i:
	var c: Array = data.cells
	return Vector2i(floori((p.x - ORIGIN.x - float(c[2])) / float(c[4])), floori((ORIGIN.z - p.z - float(c[3])) / float(c[4])))

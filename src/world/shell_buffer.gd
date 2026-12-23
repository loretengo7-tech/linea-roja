class_name ShellBuffer
extends RefCounted
## Geometria de paredes, pisos y techos: un solo material para toda la casa. Cada vertice lleva el material (UV.x),
## si la trama gira (UV.y), si es interior (UV2.x) y la distancia a los cuatro bordes de su cara (CUSTOM0).

const MAT := {"paint": 0, "oak": 1, "walnut": 2, "herringbone": 3, "calacatta": 4, "marquina": 5, "stoneware": 6, "metro": 7, "terrazzo": 8, "concrete": 9, "brick": 10, "carpet": 11,
	"tatami": 12, "slats": 13, "mosaic": 14, "damask": 15, "ledger": 16, "grain": 17, "weave": 18, "hide": 19, "siding": 20, "stucco": 21, "shingle": 22, "patterned": 23}
const FAR := Vector4(9, 9, 9, 9)

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var e := PackedFloat32Array()
var idx := PackedInt32Array()
var room := 1.0


## Cuadrilatero a-b-c-d antihorario visto de frente. `edge`: distancia de la cara a sus bordes (izquierda, derecha, abajo, arriba);
## 9 = ese borde no es una esquina entrante. `ext` agranda la cara para medir (cuando es parte de una pared mas larga).
func face(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, mat: int, col: Color, ea := FAR, eb := FAR, ec := FAR, ed := FAR, turn := false) -> void:
	var nr := (b - a).cross(d - a).normalized()
	var i := v.size()
	v.append_array([a, b, cc, d])
	for k in 4:
		n.append(nr)
		c.append(col)
		uv.append(Vector2(mat, 1.0 if turn else 0.0))
		uv2.append(Vector2(room, 0))
	for q: Vector4 in [ea, eb, ec, ed]:
		e.append_array([q.x, q.y, q.z, q.w])
	idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])


## Cara vertical entre dos puntos del piso (normal a la derecha de a->b mirando desde arriba), recortada en u y altura.
## `run`: [largo total, esquina a la izquierda, esquina a la derecha, altura total].
func wall(a: Vector3, d: Vector3, u0: float, u1: float, y0: float, y1: float, mat: int, col: Color, run: Array) -> void:
	if u1 - u0 < 0.005 or y1 - y0 < 0.005:
		return
	var p := func(u: float, y: float) -> Vector3: return a + d * u + Vector3(0, y, 0)
	var q := func(u: float, y: float) -> Vector4: return Vector4(u if run[1] else 9.0, float(run[0]) - u if run[2] else 9.0, y if run.size() < 5 or run[4] else 9.0, float(run[3]) - y)
	face(p.call(u0, y0), p.call(u1, y0), p.call(u1, y1), p.call(u0, y1), mat, col, q.call(u0, y0), q.call(u1, y0), q.call(u1, y1), q.call(u0, y1))


func box(xf: Transform3D, s: Vector3, mat: int, col: Color, bottom := false, turn := false) -> void:
	var h := s * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3(x * h.x, y * h.y, z * h.z)
	face(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), mat, col, FAR, FAR, FAR, FAR, turn)
	face(p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), mat, col, FAR, FAR, FAR, FAR, turn)
	face(p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), mat, col, FAR, FAR, FAR, FAR, turn)
	face(p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), mat, col, FAR, FAR, FAR, FAR, turn)
	face(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), mat, col, FAR, FAR, FAR, FAR, turn)
	if bottom:
		face(p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, -1, 1), p.call(-1, -1, 1), mat, col, FAR, FAR, FAR, FAR, turn)


func tri(a: Vector3, b: Vector3, cc: Vector3, mat: int, col: Color) -> void:
	var nr := (b - a).cross(cc - a).normalized()
	var i := v.size()
	v.append_array([a, b, cc])
	for k in 3:
		n.append(nr)
		c.append(col)
		uv.append(Vector2(mat, 0))
		uv2.append(Vector2(room, 0))
		e.append_array([9.0, 9.0, 9.0, 9.0])
	idx.append_array([i, i + 2, i + 1])


func add_to(am: ArrayMesh, m: Material) -> void:
	if idx.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = e
	a[Mesh.ARRAY_INDEX] = idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	am.surface_set_material(am.get_surface_count() - 1, m)

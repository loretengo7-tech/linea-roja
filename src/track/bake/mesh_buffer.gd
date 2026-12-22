class_name MeshBuffer
extends RefCounted
## Acumulador de geometria: una superficie por material.

var v := PackedVector3Array()
var n := PackedVector3Array()
var t := PackedFloat32Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()


func vert(p: Vector3, nrm: Vector3, u: Vector2, col := Color.WHITE, u2 := Vector2.ZERO, tangent := Vector3.RIGHT) -> int:
	v.append(p)
	n.append(nrm)
	uv.append(u)
	uv2.append(u2)
	c.append(col)
	t.append_array([tangent.x, tangent.y, tangent.z, 1.0])
	return v.size() - 1


## Cuadrilatero antihorario visto desde afuera (Godot usa frente horario).
func quad(a: int, b: int, cc: int, d: int) -> void:
	idx.append_array([a, cc, b, a, d, cc])


func quad_pts(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, size: Vector2 = Vector2.ONE, col := Color.WHITE, uv_off := Vector2.ZERO) -> void:
	var nr := (b - a).cross(d - a).normalized()
	var tg := (b - a).normalized()
	var i := vert(a, nr, uv_off + Vector2(0, size.y), col, Vector2.ZERO, tg)
	vert(b, nr, uv_off + size, col, Vector2.ZERO, tg)
	vert(cc, nr, uv_off + Vector2(size.x, 0), col, Vector2.ZERO, tg)
	vert(d, nr, uv_off, col, Vector2.ZERO, tg)
	quad(i, i + 1, i + 2, i + 3)


## Caja orientada. UV en metros.
func box(xf: Transform3D, s: Vector3, col := Color.WHITE, bottom := false) -> void:
	var h := s * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3(x * h.x, y * h.y, z * h.z)
	quad_pts(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), Vector2(s.x, s.y), col)
	quad_pts(p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), Vector2(s.x, s.y), col)
	quad_pts(p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), Vector2(s.z, s.y), col)
	quad_pts(p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), Vector2(s.z, s.y), col)
	quad_pts(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), Vector2(s.x, s.z), col)
	if bottom:
		quad_pts(p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, -1, 1), p.call(-1, -1, 1), Vector2(s.x, s.z), col)


func empty() -> bool:
	return idx.is_empty()


func arrays() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	return a


func faces() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in idx:
		out.append(v[i])
	return out

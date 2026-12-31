class_name Balizas
extends RefCounted
## Luces rojas en lo alto de edificios de 60 m o mas y de antenas, para los aviones. Puntos de barrio en assets/calle/balizas.json (tools/calle/balizas.gd).
## Se prenden de noche y laten despacio, todas a la vez en cada edificio.

static var _todas: Dictionary = {}


static func de(id: String) -> Array:
	if _todas.is_empty():
		_todas = JSON.parse_string(FileAccess.get_file_as_string("res://assets/calle/balizas.json"))
	return _todas.get(id, []).map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2]))


## Un solo dibujo con todas. Null si no hay ninguna.
static func nodo(l: Array) -> MeshInstance3D:
	if l.is_empty(): return null
	var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array()
	for p: Vector3 in l:
		var fase := fposmod(snappedf(p.y, 1.0) * 0.37, 1.0)
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(p); c.append(Color(1, 0.05, 0.03)); uv.append(Vector2(fase, 3.0)); uv2.append(e)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/luz_avion.gdshader")
	m.surface_set_material(0, s)
	var n := MeshInstance3D.new()
	n.name = "Balizas"
	n.mesh = m
	n.extra_cull_margin = 8.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return n

class_name Goteo
extends MultiMeshInstance3D
## El agua que tiran los aires acondicionados en verano: una gota que cuelga de la manguera y la mancha que deja en el piso.
## Gotean los mismos que tienen el ventilador en marcha (el sorteo es el de shaders/pueblo.gdshader). Un solo dibujo por barrio.

static var _malla: ArrayMesh
static var _mat: ShaderMaterial


static func malla() -> ArrayMesh:
	if _malla: return _malla
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/goteo.gdshader")
	_mat.set_shader_parameter("ruido", load("res://assets/textures/noise.png"))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:      # la mancha, del aparato a la calle
		v.append(Vector3(0.36 + (q.x - 0.5) * 0.9, 0.012, 0.10 + q.y * 1.25))
		n.append(Vector3.UP)
		u.append(q)
		c.append(Color(0, 0, 0))
	ix.append_array([0, 1, 2, 0, 2, 3])
	for k in 6:      # la gota: dos piramides
		var a := k * TAU / 6.0
		var p := Vector3(cos(a), 0, sin(a)) * 0.007
		v.append(p)
		n.append(p.normalized())
		u.append(Vector2.ZERO)
		c.append(Color(1, 0, 0))
	for y: float in [0.013, -0.008]:
		v.append(Vector3(0, y, 0))
		n.append(Vector3(0, signf(y), 0))
		u.append(Vector2.ZERO)
		c.append(Color(1, 0, 0))
	for k in 6: ix.append_array([4 + k, 4 + (k + 1) % 6, 10, 4 + k, 4 + (k + 1) % 6, 11])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_TEX_UV] = u
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_INDEX] = ix
	_malla = ArrayMesh.new()
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	_malla.surface_set_material(0, _mat)
	return _malla


func poner(d: Dictionary) -> void:
	name = "Goteo"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var l: Array = d.get("roji", []).filter(func(v: Array) -> bool: return v[0] == "aire" and float(v[4]) < 0.05)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla()
	mm.instance_count = l.size()
	for i in l.size():
		var at := ShibuyaPlan.at(float(l[i][1]), float(l[i][2]), 0.14)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(cos(l[i][3]), sin(l[i][3]))), at))
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), 0, 0, 0))
	multimesh = mm
	visible = false


## Solo en verano.
func hora(estacion: int, k: float) -> void:
	visible = estacion == 2 and multimesh.instance_count > 0
	if _mat: _mat.set_shader_parameter("prendidos", k)

class_name Hierba
extends Node3D
## Pasto de verdad cerca de la camara, en el campo: casilleros de 8 m que se siembran de a uno por cuadro y se reciclan. No crece en rutas, sendas, agua,
## arena, nieve, piedra ni barrio.

const LADO := 8.0
const ANILLO := [0, 2, 3, 4]           ## casilleros hacia cada lado, por calidad
const MATAS := [0, 90, 190, 300]       ## por casillero

var _c: Dictionary = {}                ## casillero -> MultiMeshInstance3D
var _libres: Array[MultiMeshInstance3D] = []
var _m := ShaderMaterial.new()
var _malla: Array[ArrayMesh] = []
var _nivel := -1


func _init() -> void:
	name = "Hierba"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_m.shader = load("res://shaders/hierba.gdshader")
	_m.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	_m.set_shader_parameter("grass_tex", load("res://assets/textures/grass_albedo.png"))


static func _mata(hojas: int, tramos: int) -> ArrayMesh:
	var az := RandomNumberGenerator.new()
	az.seed = 5
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for i in hojas:
		var a := i * 2.4 + az.randf() * 0.7
		var pie := Vector3(cos(a), 0, sin(a)) * az.randf_range(0.02, 0.34)
		var lado := Vector3(-sin(a), 0, cos(a)) * az.randf_range(0.007, 0.013) * (1.0 if hojas > 5 else 1.6)
		var alto := az.randf_range(0.10, 0.26)
		var sale := Vector3(cos(a), 0, sin(a)) * az.randf_range(0.04, 0.16)
		var k := v.size()
		for t in tramos:
			var f := float(t) / tramos
			for s: float in [-1.0, 1.0]:
				v.append(pie + Vector3.UP * (alto * f - (0.05 if t == 0 else 0.0)) + sale * f * f + lado * s * (1.0 - 0.45 * f))
				n.append(Vector3(cos(a), 0, sin(a)) + lado * s * 30.0)
				c.append(Color(f, 0, 0))
		v.append(pie + Vector3.UP * alto + sale)
		n.append(Vector3(cos(a), 0, sin(a)))
		c.append(Color(1, 0, 0))
		for t in tramos - 1:
			var q := k + t * 2
			ix.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
		ix.append_array([v.size() - 3, v.size() - 2, v.size() - 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Quien pasa por el pasto, a pie y en auto (lugar y radio; radio 0 = nadie).
func pisa(a: Vector4, b: Vector4) -> void: _m.set_shader_parameter("pisa", [a, b])
func rocio(k: float) -> void: _m.set_shader_parameter("rocio", k)


## Llamar en cada cuadro. `todo`: siembra lo que falte de una vez (capturas y llegadas).
func tick(at: Vector3, hay: bool, todo := false) -> void:
	var q := clampi(GraphicsSettings.look, 0, 3)
	visible = hay and q > 0
	if not visible:
		return
	if q != _nivel:
		for k: Vector2i in _c:
			_c[k].queue_free()
		for l in _libres:
			l.queue_free()
		_c.clear()
		_libres.clear()
		_nivel = q
		_malla = [_mata(4, 1) if q == 1 else _mata(10, 2)]
		_m.set_shader_parameter("radio", (ANILLO[q] + 0.35) * LADO)
	_m.set_shader_parameter("anime", 1.0 if Estilo.mundo else 0.0)
	var r: int = ANILLO[q]
	var c := Vector2i(floori((at.x - Pais.x0) / LADO), floori((at.z - Pais.z0) / LADO))
	for k: Vector2i in _c.keys():
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > r:
			_libres.append(_c[k])
			_c[k].visible = false
			_c.erase(k)
	for d in r + 1:      # de adentro hacia afuera
		for j in range(-d, d + 1):
			for i in range(-d, d + 1):
				if maxi(absi(i), absi(j)) == d and not _c.has(c + Vector2i(i, j)):
					_sembrar(c + Vector2i(i, j), MATAS[q])
					if not todo:
						return


func _sembrar(k: Vector2i, cuantas: int) -> void:
	var o := Vector3(Pais.x0 + k.x * LADO, 0, Pais.z0 + k.y * LADO)
	var n: MultiMeshInstance3D
	if _libres.is_empty():
		n = MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.use_custom_data = true
		n.multimesh.mesh = _malla[0]
		n.multimesh.instance_count = cuantas
		n.material_override = _m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.layers = ReflejoAgua.CAPA      # no se dibuja otra vez en el reflejo del agua
		add_child(n)
	else:
		n = _libres.pop_back()
	_c[k] = n
	n.position = o
	var h := PackedFloat32Array()      # los mismos puntos que la malla del suelo, cada 4 m
	for j in 3:
		for i in 3:
			h.append(Pais.height(o.x + i * 4.0, o.z + j * 4.0))
	var me := o + Vector3(4, 0, 4)
	var b := Pais.bioma(me.x, me.z)
	var ruta := Pais.ruta(me.x, me.z).x < 16.0
	var agua := Pais.hay_agua(me.x, me.z) or Pais.orilla(me.x, me.z) or Pais.mojado(me.x, me.z) > 0.0
	var pr := clampf(1.05 - b.r * 0.75, 0.0, 1.0) * clampf(1.4 - b.b * 3.0, 0.0, 1.0)
	var puestas := 0
	if b.a < 0.3 and b.g < 0.42 and pr > 0.05 and not Pais.en_duna(me.x, me.z) and not Pais.en_neon(me.x, me.z) and Pais.placa(me.x, me.z, 6.0) == null:
		var az := RandomNumberGenerator.new()
		az.seed = hash(k)
		for i in cuantas:
			var x := az.randf() * LADO
			var z := az.randf() * LADO
			var g := az.randf()
			var s := az.randf_range(0.7, 1.35)
			var seca := az.randf()
			if az.randf() > pr or ruta and Pais.ruta(o.x + x, o.z + z).x < 7.4 or not Pais.libre(o.x + x, o.z + z, 2.0) or agua and not Pais.seco(o.x + x, o.z + z, 0.5):
				continue
			var u := x / 4.0
			var v := z / 4.0
			var a := mini(int(u), 1)
			var e := mini(int(v), 1)
			u -= a
			v -= e
			var w := e * 3 + a
			var y := lerpf(lerpf(h[w], h[w + 1], u), lerpf(h[w + 3], h[w + 4], u), v)
			var dx := h[w + 1] - h[w]
			var dz := h[w + 3] - h[w]
			if dx * dx + dz * dz > 11.0:      # ladera empinada: es roca
				continue
			var up := Vector3(-dx, 8.0, -dz).normalized()
			var ba := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, g * TAU).scaled(Vector3(s, s * lerpf(0.75, 1.25, az.randf()), s))
			n.multimesh.set_instance_transform(puestas, Transform3D(ba, Vector3(x, y - 0.03, z)))
			n.multimesh.set_instance_custom_data(puestas, Color(g, 1.0 if seca > 0.93 else 0.0, 0, 0))
			puestas += 1
	n.multimesh.visible_instance_count = puestas
	n.custom_aabb = AABB(Vector3(-1, h[0] - 12.0, -1), Vector3(LADO + 2, 24.0, LADO + 2))
	n.visible = puestas > 0

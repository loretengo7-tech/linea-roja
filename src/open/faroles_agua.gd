class_name FarolesAgua
extends Node3D
## Noche de los faroles: farolitos de papel con una vela que bajan flotando por el agua de un barrio. Un solo dibujo para todos.

const N := 46

var _p := PackedVector3Array()      ## lugar de cada uno, sobre el agua
var _mm: MultiMesh
var _halo: MultiMesh
var _va := Vector3.RIGHT            ## hacia donde corre
var _t := 0.0


## `o` es donde esta parada la gente y `hacia` apunta al agua. Si ahi no hay agua, no queda nada.
static func crear(w: Ward, o: Vector3, hacia: Vector3) -> FarolesAgua:
	var n := FarolesAgua.new()
	n.name = "FarolesAgua"
	n._va = Vector3(-hacia.z, 0, hacia.x) * 0.32
	var polis: Array = []
	for a: Array in w.data.get("agua", []):
		var q := PackedVector2Array()
		var per := 0.0
		var area := 0.0
		for i in a.size():
			var u := Vector2(a[i][0], a[i][1])
			var v := Vector2(a[(i + 1) % a.size()][0], a[(i + 1) % a.size()][1])
			q.append(u)
			per += u.distance_to(v)
			area += u.cross(v) * 0.5
		polis.append([q, clampf(absf(area) / maxf(per, 1.0) * 0.32, 0.75, 2.8)])
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var lado := Vector3(-hacia.z, 0, hacia.x)
	for i in N * 6:
		if n._p.size() >= N:
			break
		var lejos := 3.2 if i == 0 else lerpf(4.0, 46.0, pow(r.randf(), 1.5))
		var p := o + hacia * lejos + lado * (0.0 if i == 0 else r.randf_range(-0.75, 0.75) * (lejos + 5.0))
		var c := Vector2(p.x - w.origin.x, p.z - w.origin.z)
		for q: Array in polis:
			if Geometry2D.is_point_in_polygon(c, q[0]):
				p.y = w.height(p.x, p.z) - float(q[1]) + 0.02
				n._p.append(p)
				break
	return n


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	var b := MeshBuffer.new()
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(0.36, 0.05, 0.36), Color(0.30, 0.18, 0.10), true)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(Transform3D(Basis.IDENTITY, Vector3(0.135 * x, 0.21, 0.135 * z)), Vector3(0.02, 0.36, 0.02), Color(0.34, 0.20, 0.12), true)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.20, 0)), Vector3(0.25, 0.31, 0.25), Color(1.0, 0.80, 0.46), true)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.25, 1.2, 1.1)
	am.surface_set_material(0, m)
	_mm = _dibujo(am)
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	q.material = _brillo()
	_halo = _dibujo(q)
	_process(0.0)


func _dibujo(m: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = _p.size()
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 40.0
	add_child(n)
	return mm


func _brillo() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.56, 0.20, 0.55)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 64
	g.height = 64
	m.albedo_texture = g
	return m


func _process(dt: float) -> void:
	_t += dt
	for i in _p.size():
		var a := i * 2.4
		var p := _p[i] + _va * minf(_t, 60.0) * (0.7 + 0.3 * sin(a)) + Vector3.UP * 0.025 * sin(_t * 1.3 + a)
		var x := Transform3D(Basis(Vector3.UP, a + sin(_t * 0.3 + a) * 0.4) * Basis(Vector3.RIGHT, 0.05 * sin(_t * 1.1 + a)), p)
		_mm.set_instance_transform(i, x)
		_halo.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.22))

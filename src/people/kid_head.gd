class_name KidHead
extends Node3D
## Cabeza de nene modelada a mano (forma, orejas y peinado calculados) que se monta sobre el esqueleto comun.
## Todo es de este proyecto: no usa rostros de adultos achicados.

const HAIRS := ["Corto despeinado", "Flequillo", "Melena", "Dos colitas", "Rodetes", "Colita alta"]
const R := Vector3(0.150, 0.158, 0.150)
static var _meshes := {}
static var _mats := {}
var _face: ShaderMaterial
var _t := 2.0


static func make(l: Dictionary, size: float) -> KidHead:
	var h := KidHead.new()
	var skin: Color = Look.SKINS[clampi(int(l.get("skin", 1)), 0, Look.SKINS.size() - 1)]
	var hair: Color = Look.HAIRS[clampi(int(l.get("hair", 1)), 0, Look.HAIRS.size() - 1)]
	var iris: Color = Look.EYES[clampi(int(l.get("eyes", 0)), 0, Look.EYES.size() - 1)]
	var style := clampi(int(l.get("hair_style", 0)), 0, HAIRS.size() - 1)
	h._face = _mat(skin, hair, iris, false)
	h._add(_head(), h._face)
	h._add(_hair(style), _mat(skin, hair, iris, true))
	h.scale = Vector3.ONE * size
	h.set_process(DisplayServer.get_name() != "headless")
	return h


static func _mat(skin: Color, hair: Color, iris: Color, is_hair: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kid.gdshader")
	m.set_shader_parameter("face", preload("res://assets/people/kid_face.png"))
	m.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
	m.set_shader_parameter("tint", Vector3(hair.r, hair.g, hair.b))
	m.set_shader_parameter("iris", Vector3(iris.r, iris.g, iris.b))
	m.set_shader_parameter("half_size", R)
	m.set_shader_parameter("hair", is_hair)
	return m


func _add(mesh: Mesh, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.layers = 2
	add_child(mi)


## Parpadeo.
func _process(dt: float) -> void:
	_t -= dt
	if _t < 0.0:
		_t = randf_range(2.2, 5.0)
	_face.set_shader_parameter("blink", 1.0 if _t < 0.12 or eyes_closed else 0.0)


var eyes_closed := false


## Superficie de la cabeza en una direccion.
static func _skull(d: Vector3) -> Vector3:
	var p := d * R
	if d.y < 0.0:
		var k := pow(-d.y, 1.5)
		p.x *= 1.0 - 0.27 * k
		p.z = p.z * (1.0 - 0.24 * k) + 0.030 * k
	p.y *= 1.0 if d.y < 0.0 else 0.96
	p.z -= 0.010 * maxf(0.0, d.z) * (1.0 - absf(d.y))                                          # cara un poco plana
	for s in [-1.0, 1.0]:
		p += d * 0.010 * exp(-(d - Vector3(0.58 * s, -0.42, 0.70)).length_squared() * 7.0)      # cachetes
	p += Vector3(0, 0.001, 0.011) * exp(-(d - Vector3(0, -0.20, 0.98)).length_squared() * 170.0)  # nariz
	return p


static func _grid(st: SurfaceTool, n: int, m: int, f: Callable, flip := false) -> void:
	var base: int = st.get_meta("n", 0)
	for j in m + 1:
		for i in n:
			var e: Array = f.call(float(i) / n, float(j) / m)
			st.set_color(Color(e[1], e[1], e[1]))
			st.add_vertex(e[0])
	for j in m:
		for i in n:
			var a := base + j * n + i
			var b := base + j * n + (i + 1) % n
			for q: int in ([a, b, a + n, b, b + n, a + n] if not flip else [a, a + n, b, b, a + n, b + n]):
				st.add_index(q)
	st.set_meta("n", base + (m + 1) * n)


static func _dir(u: float, e: float) -> Vector3:
	var a := u * TAU
	return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))


static func _head() -> Mesh:
	if not _meshes.has("head"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_grid(st, 40, 26, func(u: float, v: float) -> Array: return [_skull(_dir(u, lerpf(PI * 0.4999, -PI * 0.4999, v))), 1.0])
		for s in [-1.0, 1.0]:                                                                  # orejas y cuello
			_grid(st, 10, 7, func(u: float, v: float) -> Array: return [Vector3(0.146 * s, -0.022, -0.006) + _dir(u, lerpf(PI * 0.4999, -PI * 0.4999, v)) * Vector3(0.013, 0.031, 0.020), 1.0])
		_grid(st, 12, 2, func(u: float, v: float) -> Array: return [Vector3(sin(u * TAU) * 0.052, lerpf(-0.10, -0.26, v), cos(u * TAU) * 0.052 - 0.018), 1.0])
		st.generate_normals()
		_meshes["head"] = st.commit()
	return _meshes["head"]


## Hasta donde baja el pelo en cada direccion (0 frente, 0.5 nuca), en angulo de elevacion.
static func _line(style: int, u: float) -> float:
	var a := absf(wrapf(u, -0.5, 0.5)) * 2.0                                                  # 0 frente, 1 nuca
	var zig := absf(fposmod(u * 11.0 + 0.25, 1.0) - 0.5) * 2.0
	var front: float = [0.52, 0.30, 0.34, 0.44, 0.36, 0.60][style]
	var side: float = [0.05, -0.05, -0.55, 0.02, 0.02, 0.04][style]
	var back: float = [-0.55, -0.60, -0.75, -0.45, -0.45, -0.40][style]
	var e := lerpf(front, side, smoothstep(0.30, 0.46, a))
	e = lerpf(e, back, smoothstep(0.52, 0.72, a))
	return e + (zig - 0.5) * (0.26 if a < 0.42 else 0.16) * (1.3 if style == 0 else 0.8)


static func _hair(style: int) -> Mesh:
	var key := "h%d" % style
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rough: float = [0.017, 0.007, 0.006, 0.005, 0.005, 0.006][style]
	_grid(st, 66, 18, func(u: float, v: float) -> Array:
		var end := _line(style, u)
		var e := lerpf(PI * 0.4999, end, minf(v / 0.92, 1.0))
		var d := _dir(u, e)
		var lock := absf(fposmod(u * 11.0 + 0.25, 1.0) - 0.5) * 2.0                          # mechones
		var out := 0.012 + rough * (1.0 - lock) * smoothstep(0.1, 0.8, v) + 0.012 * sin(minf(v, 1.0) * PI * 0.85)
		if style == 0:
			out += 0.016 * maxf(0.0, sin(u * TAU * 7.0 + v * 6.0)) * smoothstep(0.1, 0.4, v) * (1.0 - smoothstep(0.7, 0.95, v))
		if v > 0.92:
			out = -0.004
		var p := _skull(d) + d * out
		if style == 2 and e < 0.0:                                                             # melena: cae derecha hasta los hombros
			var k := smoothstep(0.0, -0.55, e)
			p.x = lerpf(p.x, signf(p.x) * maxf(absf(p.x), R.x * 1.02) if absf(d.x) > 0.5 else p.x * 1.12, k)
			p.y -= 0.055 * k
		return [p, 0.35 + 0.65 * (1.0 - lock) + 0.1 * v])
	var ball := func(c: Vector3, r: Vector3) -> void:
		_grid(st, 12, 9, func(u: float, v: float) -> Array: return [c + _dir(u, lerpf(PI * 0.4999, -PI * 0.4999, v)) * r, 0.5 + 0.5 * absf(sin(u * PI * 6.0))])
	match style:
		3, 5:
			for s: float in ([-1.0, 1.0] if style == 3 else [0.0]):                             # colitas: gota que cae
				var o := Vector3(0.158 * s, 0.050, -0.045) if style == 3 else Vector3(0, 0.125, -0.115)
				_grid(st, 12, 12, func(u: float, v: float) -> Array:
					var w := sin(pow(v, 0.55) * PI) * 0.040 + 0.002
					var c := o + Vector3(s * (0.060 * sin(v * 2.6)), -0.20 * v * v - 0.01 * v + (0.05 * sin(v * 3.0) if s == 0.0 else 0.03 * sin(v * 3.0)), -0.085 * sin(v * 2.0) if s == 0.0 else -0.015 * v)
					return [c + Vector3(sin(u * TAU) * w, 0, cos(u * TAU) * w), 0.5 + 0.5 * absf(sin(u * PI * 4.0))])
				ball.call(o, Vector3(0.022, 0.022, 0.022))
		4:
			for s: float in [-1.0, 1.0]:
				ball.call(Vector3(0.090 * s, 0.150, -0.030), Vector3(0.048, 0.046, 0.048))
	st.generate_normals()
	_meshes[key] = st.commit()
	return _meshes[key]

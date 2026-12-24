class_name ShibDiorama
extends Node3D
## Maqueta de trenes de los locales de modelismo: mesa con lomas, un pueblito, un tunel y una formacion que da vueltas de verdad.

const TOP_Y := 0.86
const CARS := 5
const GAP := 0.155

var size := Vector2(2.4, 1.3)
var speed := 0.32
var boost := 0.0
var _u := 0.0
var _curve := Curve3D.new()
var _cars: Array[MeshInstance3D] = []


static func make(sz: Vector2, body: StaticBody3D, at: Transform3D) -> ShibDiorama:
	var n := ShibDiorama.new()
	n.size = sz
	n.transform = at
	n._build()
	Models.box_shape(body, Vector3(sz.x, 1.0, sz.y), at * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	return n


func _build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := MeshBuffer.new()
	var wood := MeshBuffer.new()
	var metal := MeshBuffer.new()
	var emit := MeshBuffer.new()
	var bx := func(b: MeshBuffer, p: Vector3, s: Vector3, c: Color, yaw := 0.0) -> void:
		b.box(Transform3D(Basis(Vector3.UP, yaw), p), s, c.srgb_to_linear(), true)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	bx.call(wood, Vector3(0, TOP_Y - 0.06, 0), Vector3(size.x, 0.12, size.y), Color("5a3a24"))
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		bx.call(wood, Vector3(q.x * (hx - 0.08), TOP_Y * 0.5 - 0.06, q.y * (hz - 0.08)), Vector3(0.09, TOP_Y - 0.1, 0.09), Color("3c2616"))
	bx.call(m, Vector3(0, TOP_Y + 0.005, 0), Vector3(size.x - 0.06, 0.02, size.y - 0.06), Color("4f7a3a"))
	# recorrido: ovalo con una panza hacia el centro
	var ax := hx - 0.16
	var az := hz - 0.14
	for i in 25:
		var a := TAU * i / 24.0
		var k := 1.0 - 0.34 * maxf(0.0, cos(a * 1.0)) * exp(-pow(sin(a) * 1.6, 2.0))
		var p := Vector3(signf(sin(a)) * pow(absf(sin(a)), 0.62) * ax, TOP_Y + 0.022, -signf(cos(a)) * pow(absf(cos(a)), 0.62) * az * k)
		_curve.add_point(p)
	for i in _curve.point_count:
		var o := _curve.get_point_position(posmod(i - 1, 24))
		var q := _curve.get_point_position((i + 1) % 24)
		_curve.set_point_in(i, (o - q) / 6.0)
		_curve.set_point_out(i, (q - o) / 6.0)
	_curve.bake_interval = 0.03
	var l := _curve.get_baked_length()
	var n := int(l / 0.03)
	for i in n:
		var t := _curve.sample_baked_with_rotation((i + 0.5) * l / n)
		m.box(Transform3D(t.basis, t.origin - Vector3.UP * 0.004), Vector3(0.10, 0.008, 0.034), Color("8a8478").srgb_to_linear())
		if i % 2 == 0:
			wood.box(Transform3D(t.basis, t.origin + Vector3.UP * 0.003), Vector3(0.062, 0.006, 0.012), Color("4a3222").srgb_to_linear())
		for s: float in [-0.018, 0.018]:
			metal.box(Transform3D(t.basis, t.origin + t.basis.x * s + Vector3.UP * 0.009), Vector3(0.004, 0.007, 0.034), Color(0.6, 0.6, 0.62))
	# lomas con tunel, pueblito, rio y estacion
	var g := RandomNumberGenerator.new()
	g.seed = 7
	for i in 5:
		bx.call(m, Vector3(ax * 0.98 - 0.02, TOP_Y + 0.05 + i * 0.045, -0.02), Vector3(0.40 - i * 0.055, 0.06, 0.62 - i * 0.09), Color("5a8a40").lerp(Color("8a7a5a"), i * 0.2), 0.12 * i)
	for z: float in [-0.31, 0.31]:
		bx.call(m, Vector3(ax * 0.98 - 0.02, TOP_Y + 0.055, z), Vector3(0.16, 0.10, 0.02), Color("6a6a70"))
		bx.call(m, Vector3(ax * 0.98 - 0.02, TOP_Y + 0.05, z * 1.02), Vector3(0.09, 0.075, 0.02), Color("0a0a0c"))
	bx.call(metal, Vector3(-hx * 0.45, TOP_Y + 0.018, 0.04), Vector3(0.12, 0.006, size.y * 0.42), Color("3a80b0"), 0.3)
	for i in 26:
		var p := Vector3(g.randf_range(-hx + 0.35, hx * 0.55), 0, g.randf_range(-hz * 0.42, hz * 0.48))
		if _curve.get_closest_point(p + Vector3.UP * TOP_Y).distance_to(p + Vector3.UP * TOP_Y) < 0.12:
			continue
		if i % 3 == 2:
			for k in 3:
				bx.call(m, p + Vector3(0, TOP_Y + 0.05 + k * 0.03, 0), Vector3(0.07 - k * 0.02, 0.035, 0.07 - k * 0.02), Color("2f6a30") if i % 2 else Color("e890b0"), k * 0.6)
			continue
		var h := g.randf_range(0.05, 0.24)
		var w := g.randf_range(0.06, 0.10)
		var c: Color = [Color("d8d0c0"), Color("a0503a"), Color("5a6a80"), Color("e8c890"), Color("7a7a80")][i % 5]
		bx.call(m, p + Vector3(0, TOP_Y + h * 0.5, 0), Vector3(w, h, w * 0.9), c)
		bx.call(m, p + Vector3(0, TOP_Y + h + 0.004, 0), Vector3(w + 0.012, 0.01, w * 0.9 + 0.012), c.darkened(0.45))
		for f in int(h / 0.03):
			bx.call(emit, p + Vector3(0, TOP_Y + 0.02 + f * 0.03, 0), Vector3(w + 0.003, 0.008, w * 0.6), Color(1.0, 0.82, 0.5))
	bx.call(m, Vector3(0, TOP_Y + 0.035, az + 0.055), Vector3(0.62, 0.035, 0.05), Color("b8b4aa"))
	bx.call(m, Vector3(0, TOP_Y + 0.13, az + 0.055), Vector3(0.60, 0.012, 0.07), Color("a02818"))
	for s: float in [-0.25, 0.0, 0.25]:
		bx.call(metal, Vector3(s, TOP_Y + 0.09, az + 0.07), Vector3(0.008, 0.08, 0.008), Color(0.3, 0.3, 0.32))
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): m, WorldMaterials.get_role("wood"): wood, WorldMaterials.get_role("metal"): metal, WorldMaterials.get_role("emit"): emit})
	mi.layers = 1 << 7
	add_child(mi)
	for i in CARS:
		var b := MeshBuffer.new()
		var e := MeshBuffer.new()
		var head := i == 0 or i == CARS - 1
		bx.call(b, Vector3(0, 0.036, 0), Vector3(0.040, 0.044, GAP - 0.012), Color("e8ecf0"))
		bx.call(b, Vector3(0, 0.024, 0), Vector3(0.0412, 0.010, GAP - 0.012), Color("30a050"))
		bx.call(b, Vector3(0, 0.060, 0), Vector3(0.030, 0.006, GAP - 0.03), Color("7a7e84"))
		bx.call(e, Vector3(0, 0.043, 0), Vector3(0.0415, 0.012, GAP - 0.035), Color(1.0, 0.9, 0.66))
		if head:
			bx.call(e, Vector3(0, 0.026, -(GAP - 0.012) * 0.5 if i == 0 else (GAP - 0.012) * 0.5), Vector3(0.030, 0.006, 0.003), Color(1.0, 0.95, 0.8) if i == 0 else Color(1.0, 0.1, 0.05))
		var c := MeshInstance3D.new()
		c.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): b, WorldMaterials.get_role("emit"): e})
		c.layers = 1 << 7
		add_child(c)
		_cars.append(c)


func _process(dt: float) -> void:
	boost = maxf(0.0, boost - dt)
	var l := _curve.get_baked_length()
	_u = fposmod(_u + dt * speed * (2.6 if boost > 0.0 else 1.0), l)
	for i in _cars.size():
		_cars[i].transform = _curve.sample_baked_with_rotation(fposmod(_u - i * GAP, l))

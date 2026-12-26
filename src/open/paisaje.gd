class_name Paisaje
extends Node3D
## Lo que se ve por la ventanilla del shinkansen: arrozales, casas y postes que pasan, montes y el Fuji al fondo. Una malla por tramo, sin luces propias.

const TRAMO := 260.0
const N := 4
var speed := 78.0
var _moving: Array[Node3D] = []


static func _c(h: String) -> Color: return Color(h).srgb_to_linear()


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 88
	var far := MeshBuffer.new()
	far.box(Transform3D(Basis.IDENTITY, Vector3(0, -3.6, 0)), Vector3(3000, 0.4, 2600), _c("5f8f3e"), true)
	_ridge(far, r, -1.0, 640.0, 70.0, _c("3f7350"))
	_ridge(far, r, -1.0, 900.0, 130.0, _c("5c86a0"))
	_ridge(far, r, 1.0, 520.0, 90.0, _c("3f7350"))
	_fuji(far)
	_put(far, self)
	for i in N:
		var b := MeshBuffer.new()
		_tramo(b, r)
		var n := Node3D.new()
		n.position.z = (i - N * 0.5) * TRAMO
		add_child(n)
		_put(b, n)
		_moving.append(n)


func _put(b: MeshBuffer, to: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): b})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	to.add_child(m)


## El Fuji, a la izquierda del tren: la montaña de verdad, con las alturas oficiales (assets/pais/fuji.bin: alto, nieve y roca en 64 x 64).
func _fuji(b: MeshBuffer) -> void:
	const K := 64
	var d := FileAccess.get_file_as_bytes("res://assets/pais/fuji.bin")
	if d.size() < K * K * 3:
		return
	var p := func(i: int, j: int) -> Vector3: return Vector3(-1500.0 + i * 1500.0 / (K - 1), -4.0 + d[(j * K + i) * 3] / 255.0 * 330.0, -1000.0 + j * 1500.0 / (K - 1))
	for j in K - 1:
		for i in K - 1:
			var k := (j * K + i) * 3
			if maxi(maxi(d[k], d[k + 3]), maxi(d[k + K * 3], d[k + K * 3 + 3])) < 2:
				continue
			var n := (d[k + 1] + d[k + 4] + d[k + K * 3 + 1] + d[k + K * 3 + 4]) / 1020.0
			var r := (d[k + 2] + d[k + 5] + d[k + K * 3 + 2] + d[k + K * 3 + 5]) / 1020.0
			var c := _c("55799a").lerp(_c("7a7288"), smoothstep(0.3, 0.7, r)).lerp(_c("f2f6ff"), smoothstep(0.3, 0.6, n))
			b.quad_pts(p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j), p.call(i, j), Vector2.ONE, c)


func _ridge(b: MeshBuffer, r: RandomNumberGenerator, s: float, x: float, h: float, c: Color) -> void:
	var y0 := h * 0.5
	for i in 40:
		var y1 := h * r.randf_range(0.35, 1.0)
		var z0 := -1300.0 + i * 65.0
		b.quad_pts(Vector3(x * s, -4, z0), Vector3(x * s, -4, z0 + 65.0), Vector3((x + 60.0) * s, y1, z0 + 65.0), Vector3((x + 60.0) * s, y0, z0), Vector2.ONE, c)
		y0 = y1


func _tramo(b: MeshBuffer, r: RandomNumberGenerator) -> void:
	for s: float in [-1.0, 1.0]:
		var z := 0.0
		while z < TRAMO:      # arrozales, cada uno de su verde
			var d := r.randf_range(26.0, 48.0)
			var x := 10.0
			while x < 330.0:
				var w := r.randf_range(34.0, 70.0)
				var c: Color = [_c("86b04a"), _c("a4bd52"), _c("6e9f45"), _c("c3b45a"), _c("7fb0b8")][r.randi() % 5]
				b.box(Transform3D(Basis.IDENTITY, Vector3((x + w * 0.5) * s, -3.36, z + d * 0.5)), Vector3(w - 2.0, 0.12, d - 2.0), c, true)
				x += w
			z += d
		for i in 13:      # casas de teja
			var p := Vector3(r.randf_range(24.0, 210.0) * s, -3.3, r.randf_range(0.0, TRAMO))
			var w := r.randf_range(7.0, 11.0)
			var d := r.randf_range(6.0, 9.0)
			var h := r.randf_range(3.0, 5.6)
			var y := Basis(Vector3.UP, r.randf_range(-0.3, 0.3))
			b.box(Transform3D(y, p + Vector3.UP * h * 0.5), Vector3(w, h, d), [_c("efe6d2"), _c("8a5f40"), _c("e4ddd0")][r.randi() % 3], true)
			var t: Color = [_c("3b4657"), _c("5a6473"), _c("7a4038")][r.randi() % 3]
			var e := [Vector3(-w * 0.5 - 0.7, h - 0.2, -d * 0.5 - 0.8), Vector3(w * 0.5 + 0.7, h - 0.2, -d * 0.5 - 0.8), Vector3(w * 0.5 + 0.7, h - 0.2, d * 0.5 + 0.8), Vector3(-w * 0.5 - 0.7, h - 0.2, d * 0.5 + 0.8), Vector3(-w * 0.5 - 0.4, h + 2.3, 0), Vector3(w * 0.5 + 0.4, h + 2.3, 0)].map(func(v: Vector3) -> Vector3: return p + y * v)
			b.quad_pts(e[1], e[0], e[4], e[5], Vector2.ONE, t)
			b.quad_pts(e[3], e[2], e[5], e[4], Vector2.ONE, t)
		for i in 34:      # arboles
			var p := Vector3(r.randf_range(16.0, 300.0) * s, -3.4, r.randf_range(0.0, TRAMO))
			var h := r.randf_range(3.5, 8.0)
			b.box(Transform3D(Basis.IDENTITY, p + Vector3.UP * h * 0.25), Vector3(0.4, h * 0.5, 0.4), _c("4b3626"), true)
			var c: Color = [_c("3f7d3c"), _c("5a9a48"), _c("e79ab4"), _c("2f6b45")][r.randi() % 4]
			for q in 3:
				b.box(Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), q * 1.1 + i), p + Vector3(0, h * (0.5 + q * 0.18), 0)), Vector3.ONE * h * (0.52 - q * 0.10), c.lightened(q * 0.06), true)
		for i in 5:      # postes de la via
			b.box(Transform3D(Basis.IDENTITY, Vector3(4.6 * s, 0.6, i * TRAMO / 5.0)), Vector3(0.22, 8.4, 0.22), _c("9aa0a8"), true)
		b.box(Transform3D(Basis.IDENTITY, Vector3(5.2 * s, -1.3, TRAMO * 0.5)), Vector3(0.18, 1.0, TRAMO), _c("c9c5ba"), true)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, -2.2, TRAMO * 0.5)), Vector3(10.6, 2.0, TRAMO), _c("a9a59a"), true)


func _process(dt: float) -> void:
	for n in _moving:
		n.position.z = fposmod(n.position.z + speed * dt + N * TRAMO * 0.5, N * TRAMO) - N * TRAMO * 0.5

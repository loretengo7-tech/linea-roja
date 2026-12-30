class_name JapanMarks
extends ShibMarks
## Lo propio de cada ciudad y pueblo de Japon, en su lugar real: pagodas, torres, puertas, santuarios, noria, puentes, vias con trenes y tranvias,
## teleferico, faroles y sauces a la orilla del agua, carpas en los canales y nieve que cae. Los datos vienen de tools/shibuya/hitos.py.

const RED2 := "c23a20"
const DARK := "2c211b"
const GREEN := "2f6b52"
const CREAM := "efe4cc"
const FAR := {"pagoda": 0.0, "pagoda_oscura": 0.0, "pagoda_chica": 700.0, "torre_tv": 0.0, "torre_faro": 0.0, "noria": 0.0, "noria_oval": 0.0, "ovalo": 0.0, "barco": 0.0, "domo": 700.0}

var _moves: Array = []           ## [nodo, tipo, datos]
var _t := 0.0
var _cars: Array = []            ## vias: {pts, len, mm, n, tipo, body}
var _snow: GPUParticles3D
var _gates: Array = []           ## pasos a nivel: [lugar, barreras, luces]


static func list(w: Ward) -> Array: return w.info.get("hitos", [])


func setup(w: Ward, air: Pausa = null) -> void:
	ward = w
	name = "Monumentos"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for h: Array in list(w):
		if air and air.corto(): await air.sigue
		_one(h)
	_shore()
	_koi()
	var pas := Paseo.crear(ward)
	if pas:
		add_child(pas)
	for v: Array in w.info.get("vias", []):
		if air and air.corto(): await air.sigue
		_way(v)
	if float(w.info.get("nieve", 0.0)) > 0.0:
		_snowfall(float(w.info.nieve))


func _frame(h: Array) -> Transform3D:
	var f := Vector3(h[3], 0, h[4]).normalized()
	var p := ward.at(h[1], h[2], 0.12)
	if float(h[5]) > 0.0:      # colgado de una fachada o sobre un techo: desde el pie del edificio
		p = ward.at(float(h[1]) + f.x * 1.5, float(h[2]) + f.z * 1.5, 0.0)
		p.x = ward.origin.x + float(h[1])
		p.z = ward.origin.z + float(h[2])
	return Transform3D(Basis(Vector3.UP.cross(f), Vector3.UP, f), p)


func _one(h: Array) -> void:
	var id: String = h[0]
	if not has_method("_" + id):
		return
	var t := _frame(h)
	if not (h[7] as Array).is_empty():      # sigue una linea del mapa: puentes, escaleras, cable
		t = Transform3D(Basis.IDENTITY, ward.at(h[7][0][0], h[7][0][1]))
	_b = MeshBuffer.new()
	_solid = []
	_here = t
	_h = h
	call("_" + id)
	_place(t, float(FAR.get(id, 420.0)))


var _here: Transform3D
var _h: Array


## Lo armado en `_b` pasa a ser una malla con su colision.
func _place(t: Transform3D, far: float, parent: Node3D = self) -> MeshInstance3D:
	var n: MeshInstance3D
	if not _b.empty():
		n = MeshInstance3D.new()
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _b.arrays())
		am.surface_set_material(0, material())
		n.mesh = am
		n.transform = t
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.visibility_range_end = far
		parent.add_child(n)
	if not _solid.is_empty():
		var body := StaticBody3D.new()
		body.transform = t
		for s: Array in _solid:
			var c := CollisionShape3D.new()
			c.shape = BoxShape3D.new()
			c.shape.size = s[1]
			c.transform = s[0]
			body.add_child(c)
		add_child(body)
	_b = MeshBuffer.new()
	_solid = []
	return n


## Una parte que se mueve aparte del monumento.
func _part(at: Transform3D, far := 420.0) -> MeshInstance3D:
	var keep := _solid
	_solid = []
	var n := _place(_here * at, far)
	_solid = keep
	return n


func _words(s: String, at: Vector3, size: float, c := "1c1210", yaw := 0.0) -> void:
	var l := Label3D.new()
	l.font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = size / 96.0
	l.modulate = Color(c)
	l.transform = _here * Transform3D(Basis(Vector3.UP, yaw), at)
	l.double_sided = false
	l.visibility_range_end = 160.0
	add_child(l)
	Barre.letra(l, s)


# --------------------------------------------------------------- templos y santuarios

func _tiers(n: int, w0: float, step: float, h: float, wall: Color, post: Color, roof: Color, lift := 0.55) -> void:
	var y := 0.9
	_both(Vector3(0, 0, 0), Vector3(w0 + 3.4, 1.8, w0 + 3.4), col(STONE, 5))
	for i in n:
		var w := w0 - step * i
		var hh := h if i == 0 else h * 0.72
		_box(Vector3(0, y + hh * 0.5, 0), Vector3(w, hh, w), wall)
		if i == 0:
			_wall(Vector3(0, y + hh * 0.5, 0), Vector3(w, hh, w))
		for f in 4:
			var bx := Basis(Vector3.UP, f * PI * 0.5)
			for k in 4:
				var p := bx * Vector3((k / 3.0 - 0.5) * w, y + hh * 0.5, w * 0.5 + 0.03)
				_box(p, Vector3(0.26, hh, 0.26), post)
			for q: float in [0.12, 0.88]:
				_box(bx * Vector3(0, y + hh * q, w * 0.5 + 0.05), Vector3(w + 0.2, 0.24, 0.16), post, f * PI * 0.5)
			_box(bx * Vector3(0, y + hh * 0.48, w * 0.5 + 0.06), Vector3(w * 0.28, hh * 0.62, 0.1), col("5a4030", 4), f * PI * 0.5)
			if i > 0:      # baranda del balcon
				_box(bx * Vector3(0, y + 0.62, w * 0.5 + 0.62), Vector3(w + 1.3, 0.1, 0.1), post, f * PI * 0.5)
				_box(bx * Vector3(0, y + 0.12, w * 0.5 + 0.36), Vector3(w + 1.3, 0.12, 0.62), post, f * PI * 0.5)
		var ew := w + h * 0.95
		_skirt(ew, ew, w - step + 0.1 if i < n - 1 else 0.7, w - step + 0.1 if i < n - 1 else 0.7, y + hh - 0.05, h * (0.34 if i < n - 1 else 0.62), lift, roof, side_of(post))
		y += hh + h * (0.34 if i < n - 1 else 0.62)
	# Remate de bronce: mastil con nueve anillos
	var br := col("6f7a5c", 7)
	_tube(Vector3(0, y - 0.3, 0), Vector3(0, y + h * 1.5, 0), 0.12, 0.06, br, 6)
	for i in 9:
		_tube(Vector3(0, y + 0.5 + i * h * 0.13, 0), Vector3(0, y + 0.6 + i * h * 0.13, 0), 0.62 - i * 0.03, 0.62 - i * 0.03, br, 10, true)


static func side_of(c: Color) -> String: return RED2 if c.r > 0.5 else WOOD


func _pagoda() -> void:      ## Chureito: roja, cinco pisos, 19,5 m
	_tiers(5, 5.2, 0.42, 2.7, col(CREAM, 1), col(RED2, 1), col("5b6a72", 2))


func _pagoda_oscura() -> void:      ## Yasaka: madera oscura, 46 m
	_tiers(5, 8.6, 0.62, 6.1, col("d8cbb0", 1), col(DARK, 4), col(TILE, 2), 0.9)


func _pagoda_chica() -> void:
	_tiers(3, 5.4, 0.5, 3.6, col(CREAM, 1), col("6a4530", 4), col(TILE, 2), 0.7)


func _hall(w: float, d: float, h: float, base: float, roof: Color, wall: Color, post: Color, rise: float) -> void:
	_both(Vector3(0, base * 0.5 - 0.5, 0), Vector3(w + 3.0, base + 1.0, d + 3.0), col(STONE, 5))
	_stairs(minf(w * 0.5, 5.0), base, d * 0.5 + 1.5, base * 1.6)
	_both(Vector3(0, base + h * 0.5, -d * 0.12), Vector3(w * 0.92, h, d * 0.7), wall)
	var n := maxi(3, int(w / 2.4))
	for i in n + 1:
		var x := (float(i) / n - 0.5) * w
		_box(Vector3(x, base + h * 0.5, d * 0.5 - 0.4), Vector3(0.28, h, 0.28), post)
		_wall(Vector3(x, base + h * 0.5, d * 0.5 - 0.4), Vector3(0.3, h, 0.3))
		_box(Vector3(x, base + h * 0.5, d * 0.23 + 0.05), Vector3(0.22, h, 0.16), post)
		if i < n:
			_lattice(x + 0.2, x + w / n - 0.2, base + 0.2, base + h * 0.78, d * 0.23 + 0.04, false)
	for q: float in [0.86, 0.99]:
		_box(Vector3(0, base + h * q, d * 0.5 - 0.4), Vector3(w + 0.6, 0.24, 0.3), post)
	_roof(w + 4.0, d + 4.0, base + h, rise, 0.55, roof, Vector3.ZERO, 1.6, side_of(post))


func _santuario() -> void:      ## santuario de barrio: salon de madera con techo de cobre, soga y caja de ofrendas
	_hall(8.4, 6.6, 3.0, 0.9, col(COPPER, 2), col("c9b18a", 4), col("7a4a2e", 4), 3.0)
	_altar(Vector3(0, 0.9, 2.4), 1.7)
	_tube(Vector3(-2.3, 3.45, 3.1), Vector3(2.3, 3.45, 3.1), 0.17, 0.17, col("d8c07a", 1), 8)
	for i in 4:
		_box(Vector3(-1.5 + i, 3.0, 3.1), Vector3(0.22, 0.6, 0.03), col("f6f2e6", 1))
	for s: float in [-1.0, 1.0]:
		_stone_lamp(Vector3(3.4 * s, 0, 7.2))
		_komainu(Vector3(2.4 * s, 0, 6.0), s)


func _stone_lamp(p: Vector3) -> void:
	_box(p + Vector3(0, 0.1, 0), Vector3(0.8, 0.5, 0.8), col(STONE, 5))
	_tube(p + Vector3(0, 0.3, 0), p + Vector3(0, 1.3, 0), 0.18, 0.15, col(STONE, 5), 8)
	_box(p + Vector3(0, 1.4, 0), Vector3(0.64, 0.18, 0.64), col(STONE, 5))
	_box(p + Vector3(0, 1.68, 0), Vector3(0.40, 0.40, 0.40), col("ffc070", 3))
	_tube(p + Vector3(0, 1.88, 0), p + Vector3(0, 2.24, 0), 0.58, 0.12, col(STONE, 5), 6, true)
	_wall(p + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.6))


func _komainu(p: Vector3, s: float) -> void:      ## perro guardian de piedra, sentado
	_box(p + Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 1.0), col(STONE, 5))
	_wall(p + Vector3(0, 0.8, 0), Vector3(0.7, 1.6, 1.0))
	var g := col("a3a198", 1)
	_beam(p + Vector3(0, 0.95, -0.3), p + Vector3(0, 1.45, 0.1), 0.42, g)
	_box(p + Vector3(-0.06 * s, 1.62, 0.2), Vector3(0.44, 0.42, 0.46), g, -0.4 * s)
	_box(p + Vector3(-0.10 * s, 1.55, 0.46), Vector3(0.26, 0.2, 0.2), g, -0.4 * s)
	for q: float in [-0.13, 0.13]:
		_beam(p + Vector3(q, 0.9, 0.34), p + Vector3(q, 1.35, 0.22), 0.13, g)


func _templo_chico() -> void:
	_hall(13.0, 11.0, 3.8, 1.0, col(TILE, 2), col(WHITE, 1), col("5a3b28", 4), 5.0)
	_altar(Vector3(0, 1.0, 4.3), 2.2)
	for s: float in [-1.0, 1.0]:
		_stone_lamp(Vector3(5.0 * s, 0, 9.4))


func _templo_chino() -> void:      ## Kuan Ti Miao / Ma Zhu Miao: columnas rojas, tejas amarillas y aleros muy levantados
	_hall(12.0, 9.0, 4.4, 1.4, col("d99a22", 2), col("b8301c", 1), col("e0361c", 1), 3.6)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(3.6 * s, 1.4, 4.6), Vector3(3.6 * s, 5.8, 4.6), 0.34, 0.34, col("2f7d5c", 1), 12)
		for i in 9:      # el dragon enroscado
			var a := i * 0.75
			_tube(Vector3(3.6 * s + cos(a) * 0.42, 1.8 + i * 0.42, 4.6 + sin(a) * 0.42), Vector3(3.6 * s + cos(a + 0.75) * 0.42, 2.22 + i * 0.42, 4.6 + sin(a + 0.75) * 0.42), 0.13, 0.13, col(GOLD, 7), 6)
		_lantern(Vector3(2.0 * s, 3.9, 5.0), 0.42, 0.9)
		_beam(Vector3(2.0 * s, 10.4, 0), Vector3(5.2 * s, 11.4, 0), 0.5, col("2f7d5c", 1))
	_altar(Vector3(0, 1.4, 3.4), 2.0)


func _toriis() -> void:      ## el tunel de toriis rojos
	for i in 22:
		var z := -i * 1.25
		var y := ward.height((_here * Vector3(0, 0, z)).x, (_here * Vector3(0, 0, z)).z) - _here.origin.y + 0.1
		var o := Vector3(0, y, z)
		for s: float in [-1.0, 1.0]:
			_tube(o + Vector3(1.35 * s, -0.4, 0), o + Vector3(1.25 * s, 3.0, 0), 0.13, 0.12, col("dc4a22", 1), 8)
			_tube(o + Vector3(1.35 * s, -0.4, 0), o + Vector3(1.34 * s, 0.3, 0), 0.17, 0.17, col("1c1816", 1), 8)
			_wall(o + Vector3(1.32 * s, 1.4, 0), Vector3(0.25, 3.2, 0.25))
		_box(o + Vector3(0, 2.55, 0), Vector3(3.2, 0.17, 0.14), col("dc4a22", 1))
		_box(o + Vector3(0, 3.08, 0), Vector3(3.7, 0.2, 0.24), col("dc4a22", 1))
		_box(o + Vector3(0, 3.22, 0), Vector3(3.9, 0.1, 0.32), col("1c1816", 1))


# --------------------------------------------------------------- torres, norias y edificios

func _lattice_tower(levels: Array, c: Color, sides := 4) -> void:
	for i in levels.size() - 1:
		var y0: float = levels[i][0]
		var y1: float = levels[i + 1][0]
		var r0: float = levels[i][1]
		var r1: float = levels[i + 1][1]
		for f in sides:
			var u := Basis(Vector3.UP, TAU * f / sides + PI * 0.25)
			var v := Basis(Vector3.UP, TAU * (f + 1) / sides + PI * 0.25)
			var a := u * Vector3(0, y0, r0)
			var b := u * Vector3(0, y1, r1)
			var th := lerpf(1.5, 0.4, minf(y0 / 160.0, 1.0)) * (1.0 if sides == 4 else 0.55)
			_beam(a, b, th, c)
			_beam(b, v * Vector3(0, y1, r1), th * 0.55, c)
			_beam(a, v * Vector3(0, y1, r1), th * 0.4, c)
			_beam(v * Vector3(0, y0, r0), b, th * 0.4, c)
			if i == 0:
				_wall((a + b) * 0.5, Vector3(th + 1.0, y1 - y0, th + 1.0))


func _torre_tv() -> void:      ## torre de television de acero (Nagoya 180 m, Sapporo 147 m)
	var big := ward.id == "nagoya"
	var k := 1.0 if big else 0.82
	var c := col("c9d0d2", 6) if big else col("c8341e", 6)
	_lattice_tower([[0.0, 18.0], [14.0, 15.0], [28.0, 12.4], [44.0, 10.0], [60.0, 7.9], [76.0, 6.2], [90.0, 5.2]].map(func(q: Array) -> Array: return [q[0] * k, q[1] * k]), c)
	_box(Vector3(0, 30.0 * k, 0), Vector3(19.0, 5.0, 19.0) * k, col("dfe3e2", 8))
	_box(Vector3(0, 94.0 * k, 0), Vector3(15.0, 8.0, 15.0) * k, col("dfe3e2", 8))
	_box(Vector3(0, 99.0 * k, 0), Vector3(16.5, 1.0, 16.5) * k, c)
	_lattice_tower([[99.0, 5.0], [112.0, 3.4], [126.0, 2.2], [142.0, 1.2]].map(func(q: Array) -> Array: return [q[0] * k, q[1] * k]), c)
	_tube(Vector3(0, 140.0, 0) * k, Vector3(0, 180.0, 0) * k, 0.7, 0.2, col("e8e6de", 6), 8)
	_both(Vector3(0, 2.6, 0), Vector3(12.0, 5.2, 12.0), col("cfd4d4", 8))
	for f in 4:      # el reloj electronico de cada cara
		var bx := Basis(Vector3.UP, f * PI * 0.5)
		_box(bx * Vector3(0, 62.0 * k, 8.4 * k), Vector3(9.0, 4.2, 0.5) if f % 2 == 0 else Vector3(0.5, 4.2, 9.0), col("141414", 1))
		var l := Label3D.new()
		l.text = "19:30"
		l.font_size = 96
		l.pixel_size = 3.4 / 96.0
		l.modulate = Color("ffb347")
		l.transform = _here * Transform3D(bx, bx * Vector3(0, 62.0 * k, 8.4 * k + 0.3))
		l.double_sided = false
		l.visibility_range_end = 500.0
		add_child(l)
		_moves.append([l, "reloj", 0])


func _torre_faro() -> void:      ## Marine Tower: 106 m, diez lados
	var c := col("d8dde0", 6)
	_lattice_tower([[12.0, 7.0], [28.0, 5.6], [44.0, 4.5], [60.0, 3.7], [76.0, 3.2], [88.0, 3.2]], c, 10)
	_both(Vector3(0, 6.0, 0), Vector3(22.0, 12.0, 22.0), col("dcdfe0", 8))
	_tube(Vector3(0, 88.0, 0), Vector3(0, 91.0, 0), 4.0, 6.4, c, 10)
	_tube(Vector3(0, 91.0, 0), Vector3(0, 98.0, 0), 6.4, 6.4, col("dfe6ea", 8), 10)
	_tube(Vector3(0, 98.0, 0), Vector3(0, 100.0, 0), 6.8, 3.0, c, 10, true)
	_tube(Vector3(0, 100.0, 0), Vector3(0, 106.0, 0), 1.3, 0.3, col("ff5a3a", 3), 8)


func _wheel(r: float, n: int, c: Color, oval := 1.0) -> void:
	var rim: Array[Vector3] = []
	for i in 28:
		var a := TAU * i / 28.0
		rim.append(Vector3(sin(a) * r, cos(a) * r * oval, 0))
	for i in 28:
		for z: float in [-0.9, 0.9]:
			_beam(rim[i] + Vector3(0, 0, z), rim[(i + 1) % 28] + Vector3(0, 0, z), 0.26, c)
		if i % 2 == 0:
			_beam(rim[i] + Vector3(0, 0, -0.9), Vector3(0, 0, -0.9), 0.12, c)
			_beam(rim[i] + Vector3(0, 0, 0.9), Vector3(0, 0, 0.9), 0.12, c)
			_box(rim[i] * 0.985, Vector3(0.3, 0.3, 2.0), col("ffe9a8", 3))
	_moves.append([_part(Transform3D(Basis.IDENTITY, _hub), 0.0), "gira" if oval == 1.0 else "", 0.05])
	for i in n:
		var g: Color = [col("e0403a", 1), col("f0b83a", 1), col("3f8fd0", 1), col("57b06a", 1)][i % 4]
		_box(Vector3(0, -1.3, 0), Vector3(1.7, 1.7, 1.6), g)
		_box(Vector3(0, -1.05, 0), Vector3(1.74, 0.8, 1.64), col("bfe0ee", 3))
		_moves.append([_part(Transform3D(Basis.IDENTITY, _hub), 500.0), "cabina", [_here * Transform3D(Basis.IDENTITY, _hub), TAU * i / n, r, oval]])


var _hub := Vector3.ZERO


func _noria() -> void:      ## noria sobre el techo o pegada a la fachada
	var top := float(_h[5])
	var hung := float(_h[6]) > 0.0
	_hub = Vector3(0, top + (6.0 if hung else 24.0), 4.0 if hung else 0.0)
	if hung:
		_hub.y = maxf(top * 0.62, 24.0)
	for s: float in [-1.0, 1.0]:
		if not hung:
			_beam(Vector3(9.0 * s, top, 2.6), _hub + Vector3(0, 0, 1.8), 0.7, col("d9dde0", 6))
			_beam(Vector3(9.0 * s, top, -2.6), _hub + Vector3(0, 0, -1.8), 0.7, col("d9dde0", 6))
	_beam(_hub + Vector3(0, 0, -4.0 if hung else -2.4), _hub + Vector3(0, 0, 2.0), 1.2, col("d9dde0", 6))
	var keep := _b
	_b = MeshBuffer.new()
	_wheel(20.0, 16, col("e8eaf0", 6))
	_b = keep


func _noria_oval() -> void:      ## la noria alargada de la orilla de Dotonbori
	var top := maxf(float(_h[5]), 30.0)
	_hub = Vector3(0, top + 4.0, 2.4)
	_box(Vector3(0, top * 0.5 + 6.0, 0.4), Vector3(17.0, top + 14.0, 0.7), col("f2c21c", 11))
	_box(Vector3(0, 9.0, 1.0), Vector3(10.0, 4.6, 0.5), col("1c1816", 1))
	_words("道頓堀", Vector3(0, 9.0, 1.35), 2.6, "ffd23a")
	_box(_hub + Vector3(0, 7.0, -1.2), Vector3(4.6, 4.6, 0.5), col("e0361c", 11))
	_words("福", _hub + Vector3(0, 7.0, -0.9), 3.6, "fff3d8")
	var keep := _b
	_b = MeshBuffer.new()
	_wheel(7.6, 12, col("f6d64a", 6), 2.5)
	_b = keep


func _ovalo() -> void:      ## Oasis 21: el ovalo de vidrio con agua, a catorce metros
	var ra := 53.0
	var rb := 18.0
	var y := 14.0
	var base := _b.v.size()
	for i in 49:
		var a := TAU * i / 48.0
		var p := Vector3(cos(a) * ra, y, sin(a) * rb)
		_b.vert(p, Vector3.UP, Vector2(p.x, p.z), col("9fd8e8", 1))
		_b.vert(Vector3(p.x * 0.86, y + 0.5, p.z * 0.8), Vector3.UP, Vector2(p.x, p.z), col("9fd8e8", 1))
	for i in 48:
		_b.quad(base + i * 2, base + i * 2 + 1, base + i * 2 + 3, base + i * 2 + 2)
	var m := _b.vert(Vector3(0, y + 0.7, 0), Vector3.UP, Vector2.ZERO, col("5cc4e4", 3))
	var f := _b.v.size()
	for i in 49:
		var a := TAU * i / 48.0
		_b.vert(Vector3(cos(a) * ra * 0.86, y + 0.52, sin(a) * rb * 0.8), Vector3.UP, Vector2.ZERO, col("5cc4e4", 3))
	for i in 48:
		_b.idx.append_array([m, f + i + 1, f + i])
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		_beam(Vector3(cos(a) * ra, y - 0.3, sin(a) * rb), Vector3(cos(b) * ra, y - 0.3, sin(b) * rb), 1.0, col("e9eef0", 6))
	for x: float in [-34.0, -12.0, 12.0, 34.0]:
		for s: float in [-1.0, 1.0]:
			_tube(Vector3(x, -0.4, 7.0 * s), Vector3(x * 1.16, y - 0.5, 12.0 * s), 0.55, 0.40, col("dfe4e6", 6), 10)
			_wall(Vector3(x, 2.0, 7.0 * s), Vector3(1.2, 5.0, 1.2))
	for s: float in [-1.0, 1.0]:      # locales bajo el techo
		_both(Vector3(24.0 * s, 1.9, 0), Vector3(16.0, 3.8, 7.0), col("e6e2da", 8))
	_words("銀河広場 · Óvalo de la Galaxia", Vector3(0, 11.4, 17.0), 1.6, "eafcff")


func _domo() -> void:      ## el Domo de la Paz de Hiroshima, tal como quedo. Con respeto: solo se mira y se deja una grulla
	var br := col("a08a74", 5)
	var dk := col("6b6259", 5)
	var cut := [7.4, 9.0, 6.0, 8.2, 5.0, 9.6, 7.0, 4.2]
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var x := (5.0 + i * 1.9) * s
			var h: float = cut[(i * 3 + int(s + 1.0)) % 8]
			_box(Vector3(x, h * 0.5, 5.0), Vector3(1.0, h, 0.5), br)
			_box(Vector3(x, h * 0.34, -5.0), Vector3(1.0, h * 0.68, 0.5), br)
			_box(Vector3(x + 0.9 * s, 0.6, 5.0), Vector3(0.9, 1.2, 0.5), br)
			_box(Vector3(x + 0.9 * s, minf(h, 6.2) - 0.4, 5.0), Vector3(0.9, 0.8, 0.5), br)
		_box(Vector3(15.6 * s, 3.0, 0), Vector3(0.5, 6.0, 10.4), br)
	_wall(Vector3(0, 4.0, 0), Vector3(32.0, 8.0, 11.0))
	for i in 12:      # el cilindro con el domo de hierro
		var a := TAU * i / 12.0
		var r := 4.8
		_box(Vector3(sin(a) * r, 9.0, cos(a) * r), Vector3(0.9, 18.0, 0.5), br, a)
		_box(Vector3(sin(a + 0.26) * r, 17.2, cos(a + 0.26) * r), Vector3(1.6, 1.2, 0.5), br, a + 0.26)
		_box(Vector3(sin(a + 0.26) * r, 10.4, cos(a + 0.26) * r), Vector3(1.6, 1.4, 0.5), br, a + 0.26)
		_box(Vector3(sin(a + 0.26) * r, 4.2, cos(a + 0.26) * r), Vector3(1.6, 1.4, 0.5), br, a + 0.26)
		var last := Vector3(sin(a) * r, 18.0, cos(a) * r)
		for k in range(1, 6):
			var e := k / 5.0 * PI * 0.5
			var q := Vector3(sin(a) * r * cos(e), 18.0 + sin(e) * 5.6, cos(a) * r * cos(e))
			_beam(last, q, 0.16, dk)
			if k < 5:
				var b := a + TAU / 12.0
				_beam(q, Vector3(sin(b) * r * cos(e), q.y, cos(b) * r * cos(e)), 0.11, dk)
			last = q


func _arco() -> void:      ## el cenotafio: arco de piedra con forma de casa antigua
	var c := col("bdbbb2", 5)
	_both(Vector3(0, 0.2, 0), Vector3(7.0, 0.4, 9.0), col(STONE, 5))
	var base := _b.v.size()
	for i in 13:
		var a := (i / 12.0 - 0.5) * 2.0
		var p := Vector3(a * 2.4, 0.4 + 3.3 * (1.0 - pow(absf(a), 2.6)), 0)
		var n := Vector3(a, 0.6, 0).normalized()
		_b.vert(p + Vector3(0, 0, 2.6 + 0.5 * (1.0 - absf(a))), n, Vector2(i * 0.6, 0), c)
		_b.vert(p + Vector3(0, 0, -2.6 - 0.5 * (1.0 - absf(a))), n, Vector2(i * 0.6, 5), c)
	for i in 12:
		_b.quad(base + i * 2, base + i * 2 + 1, base + i * 2 + 3, base + i * 2 + 2)
	_box(Vector3(0, 0.75, 0), Vector3(1.8, 0.7, 1.0), col("3b3a38", 5))
	for s: float in [-1.0, 1.0]:
		_wall(Vector3(2.2 * s, 1.4, 0), Vector3(0.5, 2.6, 5.4))
	for i in 7:
		_box(Vector3(-1.5 + i * 0.5, 0.62, 3.6), Vector3(0.3, 0.45, 0.3), [col("f4f0e6", 1), col("f0c84a", 1), col("e88aa0", 1)][i % 3])


func _llama() -> void:      ## la Llama de la Paz
	_both(Vector3(0, 0.3, 0), Vector3(9.0, 0.6, 5.0), col("bdbbb2", 5))
	for s: float in [-1.0, 1.0]:
		_beam(Vector3(0.6 * s, 0.6, 0), Vector3(2.6 * s, 2.6, 0), 1.3, col("c9c7be", 5), 0.5)
	_wall(Vector3(0, 1.5, 0), Vector3(4.4, 2.0, 1.6))
	_tube(Vector3(0, 1.0, 0), Vector3(0, 2.1, 0), 0.5, 0.7, col("55524c", 5), 10, true)
	var keep := _b
	_b = MeshBuffer.new()
	_tube(Vector3.ZERO, Vector3(0, 0.7, 0), 0.36, 0.42, col("ff9a2e", 3), 8)
	_tube(Vector3(0, 0.7, 0), Vector3(0, 1.8, 0), 0.42, 0.02, col("ffb84a", 3), 8)
	_moves.append([_part(Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 0))), "llama", 0])
	_b = keep


func _barco() -> void:      ## el transatlantico amarrado frente al parque
	var l := float(_h[6]) * 0.5
	var w := 9.5
	var base := _b.v.size()
	var y0 := -3.0
	for i in 21:
		var t := i / 10.0 - 1.0
		var k := w * pow(maxf(1.0 - pow(absf(t), 3.2 if t < 0.0 else 2.2), 0.0), 0.7)
		var top := 8.0 + 2.6 * pow(absf(t), 3.0)
		for s: float in [-1.0, 1.0]:
			_b.vert(Vector3(k * 0.7 * s, y0, t * l), Vector3(s, 0, 0), Vector2(t * l, 0), col("8a2418", 1))
			_b.vert(Vector3(k * 0.9 * s, 0.4, t * l), Vector3(s, 0, 0), Vector2(t * l, 0), col("1b1c20", 1))
			_b.vert(Vector3(k * s, top, t * l), Vector3(s, 0, 0), Vector2(t * l, 0), col("1b1c20", 1))
	for i in 20:
		for s in 2:
			for q in 2:
				var a := base + i * 6 + s * 3 + q
				_b.quad(a, a + 1, a + 7, a + 6)
		var d := base + i * 6
		_b.quad_pts(_b.v[d + 2], _b.v[d + 8], _b.v[d + 11], _b.v[d + 5], Vector2(8, 8), col("b98d5e", 4))
	_wall(Vector3(0, 3.0, 0), Vector3(w * 1.8, 12.0, l * 1.7))
	for q: Array in [[0.0, 9.6, 13.0, 84.0], [2.0, 12.4, 11.0, 66.0], [10.0, 15.0, 9.0, 34.0]]:
		_box(Vector3(0, q[1], q[0]), Vector3(q[2], 2.8, q[3]), col("f1efe8", 9))
	_tube(Vector3(0, 16.0, -4.0), Vector3(0, 24.0, -5.0), 2.6, 2.4, col("1b1c20", 1), 16)
	_tube(Vector3(0, 18.6, -4.3), Vector3(0, 21.0, -4.6), 2.66, 2.6, col("e9e6dc", 1), 16)
	_tube(Vector3(0, 19.3, -4.4), Vector3(0, 20.2, -4.5), 2.72, 2.7, col("c8341e", 1), 16)
	for z: float in [-0.62, 0.66]:
		_tube(Vector3(0, 9.0, z * l), Vector3(0, 32.0, z * l), 0.5, 0.25, col("d9a86a", 1), 8)
		for i in 10:      # guirnalda de luces
			var a := Vector3(0, 32.0, z * l).lerp(Vector3(0, 11.0, signf(z) * l * 0.98), i / 9.0)
			_box(a, Vector3(0.3, 0.3, 0.3), col("ffe6a0", 3))


func _locomotora() -> void:      ## locomotora de vapor exhibida
	var k := col("1a1a1c", 1)
	_box(Vector3(0, -0.05, 0), Vector3(22.0, 0.3, 3.4), col("8a857a", 5))
	for s: float in [-0.53, 0.53]:
		_box(Vector3(0, 0.18, s), Vector3(22.0, 0.14, 0.08), col("7a5a40", 7))
	_tube(Vector3(-4.5, 2.35, 0), Vector3(5.6, 2.35, 0), 0.92, 0.92, k, 18, true)
	_tube(Vector3(5.6, 2.35, 0), Vector3(5.75, 2.35, 0), 0.70, 0.60, col("2c2c30", 1), 18, true)
	_tube(Vector3(4.7, 3.1, 0), Vector3(4.7, 3.95, 0), 0.28, 0.34, k, 12, true)
	_tube(Vector3(1.6, 3.1, 0), Vector3(1.6, 3.6, 0), 0.5, 0.42, k, 12, true)
	_box(Vector3(-5.6, 2.6, 0), Vector3(2.4, 2.9, 2.7), k)
	_box(Vector3(-5.6, 3.3, 1.36), Vector3(1.0, 0.8, 0.05), col("9fc2d0", 1))
	_box(Vector3(-9.2, 2.0, 0), Vector3(4.2, 2.0, 2.6), k)
	_box(Vector3(0.6, 1.25, 0), Vector3(12.6, 0.3, 2.3), k)
	for s: float in [-1.0, 1.0]:
		for x: float in [-2.6, -1.1, 0.4, 1.9]:
			_tube(Vector3(x, 0.95, 0.60 * s), Vector3(x, 0.95, 0.74 * s), 0.70, 0.70, col("3a3a3e", 1), 18, true)
		for x: float in [4.4, -4.6, -8.0, -9.0, -10.4]:
			_tube(Vector3(x, 0.6, 0.60 * s), Vector3(x, 0.6, 0.72 * s), 0.42, 0.42, col("3a3a3e", 1), 14, true)
		_beam(Vector3(-2.6, 0.95, 0.82 * s), Vector3(4.6, 1.05, 0.82 * s), 0.13, col("b9bcc0", 7))
		_box(Vector3(4.8, 1.15, 1.0 * s), Vector3(1.4, 0.8, 0.6), k)
	_box(Vector3(5.8, 3.4, 0), Vector3(0.3, 0.4, 0.4), col("fff0c0", 3))
	_box(Vector3(5.85, 2.35, 0), Vector3(0.05, 0.3, 1.0), col("b8322a", 1))
	_wall(Vector3(-2.6, 2.0, 0), Vector3(17.0, 4.0, 2.7))


func _reloj() -> void:      ## reloj de vapor
	_both(Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 1.6), col("6f5a48", 5))
	_tube(Vector3(0, 1.2, 0), Vector3(0, 4.0, 0), 0.34, 0.28, col("8a6a3a", 7), 12)
	_box(Vector3(0, 4.7, 0), Vector3(1.3, 1.5, 1.3), col("8a6a3a", 7))
	for f in 4:
		var bx := Basis(Vector3.UP, f * PI * 0.5)
		_tube(bx * Vector3(0, 4.7, 0.6), bx * Vector3(0, 4.7, 0.68), 0.52, 0.52, col("fff3d0", 3), 18, true)
		_beam(bx * Vector3(0, 4.7, 0.72), bx * Vector3(0, 5.08, 0.72), 0.05, col("1a1a1a", 1))
		_beam(bx * Vector3(0, 4.7, 0.72), bx * Vector3(0.26, 4.6, 0.72), 0.06, col("1a1a1a", 1))
	_tube(Vector3(0, 5.45, 0), Vector3(0, 6.1, 0), 0.8, 0.1, col("4d7a68", 1), 4, true)


# --------------------------------------------------------------- carteles de Dotonbori y Susukino

static func _art(id: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://assets/lugares/%s.webp" % id)
	return m


func _panel(id: String, at: Vector3, s: Vector2) -> void:
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = s
	q.material_override = _art(id)
	q.transform = _here * Transform3D(Basis.IDENTITY, at)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	_moves.append([q, "neon", 0])
	_box(at + Vector3(0, 0, -0.35), Vector3(s.x + 0.8, s.y + 0.8, 0.6), col("26262a", 1))
	for x: float in [-1.0, 1.0]:
		_box(at + Vector3((s.x * 0.5 + 0.3) * x, 0, 0.05), Vector3(0.18, s.y + 0.8, 0.2), col("ffe9b0", 3))


func _corredor() -> void:
	var h := maxf(float(_h[5]), 14.0)
	_panel("corredor", Vector3(0, maxf(h * 0.5 + 3.0, 14.0), 0.8), Vector2(12.0, 18.0))
	for x: float in [-4.0, 4.0]:
		_box(Vector3(x, 4.0, 0.3), Vector3(0.4, 8.0, 0.4), col("3a3a3e", 1))


func _neon() -> void:
	var w := clampf(float(_h[6]) * 0.7, 9.0, 18.0)
	_panel("susukino", Vector3(0, maxf(float(_h[5]) * 0.6, 16.0), 0.8), Vector2(w, w * 0.75))


func _cangrejo() -> void:      ## el cangrejo gigante que mueve las patas
	var y := 7.4
	_box(Vector3(0, y, 0.25), Vector3(9.4, 5.4, 0.3), col("f3e8cf", 11))
	_words("かに道場", Vector3(0, y - 2.1, 0.44), 1.1, "c22a18")
	var c := col("e0402a", 11)
	_tube(Vector3(0, y + 0.3, 0.4), Vector3(0, y + 0.3, 1.2), 1.7, 1.1, c, 16, true)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(0.5 * s, y + 1.3, 1.0), Vector3(0.6 * s, y + 2.0, 1.3), 0.11, 0.11, c, 6)
		_tube(Vector3(0.6 * s, y + 1.95, 1.3), Vector3(0.6 * s, y + 2.25, 1.35), 0.2, 0.2, col("16161a", 1), 8, true)
	var keep := _b
	for s: float in [-1.0, 1.0]:
		for i in 5:
			_b = MeshBuffer.new()
			var up := 0.9 - i * 0.45
			var a := Vector3(1.6 * s, up * 0.6, 0)
			_tube(Vector3.ZERO, a, 0.26, 0.2, c, 8)
			_tube(a, a + Vector3(1.2 * s, up - 0.7 if i else 1.2, 0), 0.2, 0.08 if i else 0.3, c, 8)
			if i == 0:      # la pinza
				for q: float in [-0.25, 0.25]:
					_tube(a + Vector3(1.2 * s, 1.2, 0), a + Vector3((1.4 + q) * s, 2.3, 0), 0.34, 0.06, c, 8)
			_moves.append([_part(Transform3D(Basis.IDENTITY, Vector3(1.3 * s, y + 0.4 + up * 0.8, 0.9)), 260.0), "pata", [s, i]])
	_b = keep


func _pulpo() -> void:      ## el pulpo del puesto de takoyaki
	var y := 6.6
	var c := col("d8402c", 11)
	_box(Vector3(0, y - 1.6, 0.3), Vector3(7.0, 1.5, 0.3), col("1f1a18", 1))
	_words("たこ焼き", Vector3(0, y - 1.6, 0.5), 1.2, "ffd23a")
	_tube(Vector3(0, y, 1.0), Vector3(0, y + 1.0, 1.0), 1.0, 1.5, c, 14)
	_tube(Vector3(0, y + 1.0, 1.0), Vector3(0, y + 2.4, 1.0), 1.5, 1.3, c, 14)
	_tube(Vector3(0, y + 2.4, 1.0), Vector3(0, y + 3.2, 1.0), 1.3, 0.4, c, 14, true)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(0.5 * s, y + 1.4, 2.2), Vector3(0.5 * s, y + 1.4, 2.46), 0.34, 0.34, col("ffffff", 1), 10, true)
		_tube(Vector3(0.46 * s, y + 1.36, 2.46), Vector3(0.46 * s, y + 1.36, 2.52), 0.16, 0.16, col("101010", 1), 8, true)
	_tube(Vector3(0, y + 0.8, 2.2), Vector3(0, y + 0.75, 2.75), 0.24, 0.3, c, 8)
	_tube(Vector3(-1.7, y + 2.2, 1.0), Vector3(1.7, y + 2.6, 1.0), 1.36, 1.36, col("f4f0e8", 11), 14)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a) * 1.1, y - 0.1, 1.0 + sin(a) * 0.7)
		_tube(p, p + Vector3(cos(a) * 1.3, -0.5, sin(a) * 0.3 + 0.2), 0.32, 0.2, c, 6)
		_tube(p + Vector3(cos(a) * 1.3, -0.5, sin(a) * 0.3 + 0.2), p + Vector3(cos(a) * 1.7, 0.2, sin(a) * 0.3 + 0.3), 0.2, 0.06, c, 6)


func _fugu() -> void:      ## farol con forma de pez globo
	var y := 7.0
	_beam(Vector3(0, y + 2.4, 0), Vector3(0, y + 2.4, 2.4), 0.2, col("3a3a3e", 1))
	var prof := [0.5, 1.1, 1.5, 1.62, 1.5, 1.1, 0.4]
	for i in 6:
		_tube(Vector3(-1.8 + i * 0.62, y, 2.2), Vector3(-1.18 + i * 0.62, y, 2.2), prof[i], prof[i + 1], col("f6ead0" if i % 2 else "e8c98a", 10), 14)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(1.4, y + 0.6, 2.2 + 0.9 * s), Vector3(1.5, y + 0.62, 2.2 + 1.15 * s), 0.26, 0.24, col("141414", 1), 8, true)
		_beam(Vector3(-0.2, y, 2.2 + 1.5 * s), Vector3(-0.9, y + 0.5, 2.2 + 2.1 * s), 0.12, col("d9a24a", 1), 0.8)
	_beam(Vector3(-1.8, y, 2.2), Vector3(-2.8, y + 0.2, 2.2), 0.14, col("d9a24a", 1), 1.4)


func _paifang() -> void:      ## puerta del barrio chino: cuatro columnas y tres techos
	var red := col("cc2a1a", 1)
	for x: float in [-6.4, -3.8, 3.8, 6.4]:
		_tube(Vector3(x, -0.4, 0), Vector3(x, 9.0 if absf(x) < 5.0 else 6.6, 0), 0.36, 0.34, red, 12)
		_box(Vector3(x, 0.4, 0), Vector3(1.0, 1.0, 1.0), col("d8d2c4", 5))
		_wall(Vector3(x, 3.0, 0), Vector3(1.0, 6.6, 1.0))
	for q: Array in [[0.0, 6.2, 7.6, 0.7, "2a6fa8"], [0.0, 7.6, 7.6, 1.5, "1f8a68"], [-5.1, 5.4, 2.6, 0.9, "2a6fa8"], [5.1, 5.4, 2.6, 0.9, "2a6fa8"]]:
		_box(Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.44), col(q[4], 1))
		_box(Vector3(q[0], float(q[1]) + float(q[3]) * 0.5, 0), Vector3(q[2], 0.14, 0.6), col(GOLD, 7))
		_box(Vector3(q[0], float(q[1]) - float(q[3]) * 0.5, 0), Vector3(q[2], 0.14, 0.6), col(GOLD, 7))
	for z: float in [-0.3, 0.3]:
		_box(Vector3(0, 7.6, z), Vector3(3.6, 1.3, 0.14), col("16213a", 1))
	_words("中華街", Vector3(0, 7.6, 0.4), 1.05, "ffd76a")
	_words("中華街", Vector3(0, 7.6, -0.4), 1.05, "ffd76a", PI)
	_roof(11.0, 3.6, 8.9, 1.7, 1.0, col("d99a22", 2), Vector3.ZERO, 1.0)
	for s: float in [-1.0, 1.0]:
		_roof(4.6, 2.8, 6.4, 1.2, 0.7, col("d99a22", 2), Vector3(5.6 * s, 0, 0), 0.8)
		_lantern(Vector3(2.4 * s, 4.7, 0), 0.40, 0.9)


# --------------------------------------------------------------- sobre las lineas del mapa

func _line() -> PackedVector3Array:
	var o := PackedVector3Array()
	for q: Array in _h[7]:
		o.append(ward.at(q[0], q[1], 0.02) - _here.origin)
	return o


func _posts(pts: PackedVector3Array, off: float, gap: float, f: Callable) -> void:
	for i in pts.size() - 1:
		var d := pts[i + 1] - pts[i]
		var l := d.length()
		var n := maxi(1, roundi(l / gap))
		var r := Vector3(-d.z, 0, d.x).normalized() * off
		for k in n:
			f.call(pts[i] + d * (float(k) / n) + r, pts[i] + d * (float(k + 1) / n) + r)


func _puente_rojo() -> void:      ## Nakabashi: barandas rojas con remates negros
	var red := col("c8301c", 1)
	var w := 5.0
	for s: float in [-1.0, 1.0]:
		_posts(_line(), w * s, 2.2, func(a: Vector3, b: Vector3) -> void:
			_box(a + Vector3(0, 0.75, 0), Vector3(0.24, 1.6, 0.24), red)
			_box(a + Vector3(0, 1.62, 0), Vector3(0.3, 0.2, 0.3), col("1c1816", 1))
			for y: float in [0.4, 0.85, 1.3]:
				_beam(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.14, red)
			_solid.append([Transform3D(Basis.looking_at((b - a).normalized() + Vector3(0.0001, 0, 0)), (a + b) * 0.5 + Vector3.UP * 0.7), Vector3(0.24, 1.5, a.distance_to(b))]))


func _colgante() -> void:      ## el puente colgante de Shirakawa
	var pts := _line()
	var a := pts[0]
	var b := pts[pts.size() - 1]
	var d := (b - a).normalized()
	var r := Vector3(-d.z, 0, d.x).normalized()
	for s: float in [-1.0, 1.0]:
		var o := r * 1.5 * s
		for e: Vector3 in [a, b]:
			_box(e + o + Vector3(0, 3.0, 0), Vector3(0.6, 7.0, 0.6), col("a8a49a", 5))
			_wall(e + o + Vector3(0, 3.0, 0), Vector3(0.6, 7.0, 0.6))
		var last := a + o + Vector3.UP * 6.4
		for i in range(1, 25):
			var k := i / 24.0
			var g := a.lerp(b, k) + o
			var q := g + Vector3.UP * (1.3 + 5.1 * pow(absf(k * 2.0 - 1.0), 2.0))
			_beam(last, q, 0.1, col("5a5c60", 1))
			_beam(g, q, 0.04, col("5a5c60", 1))
			_beam(a.lerp(b, (i - 1) / 24.0) + o + Vector3.UP, g + Vector3.UP, 0.06, col("5a5c60", 1))
			last = q
		_solid.append([Transform3D(Basis.looking_at(d), (a + b) * 0.5 + o + Vector3.UP * 0.7), Vector3(0.1, 1.5, a.distance_to(b))])


func _baranda() -> void:      ## las barandas rojas de la escalera del santuario Suga
	var red := col("d8402c", 1)
	for s: float in [-1.45, 0.0, 1.45]:
		_posts(_line(), s, 1.8, func(a: Vector3, b: Vector3) -> void:
			_tube(a, a + Vector3.UP * 0.95, 0.04, 0.04, red, 6)
			for y: float in [0.5, 0.95]:
				_tube(a + Vector3.UP * y, b + Vector3.UP * y, 0.035, 0.035, red, 6))


## Terraza para mirar la vista: tablas, baranda, escalera por atras, banco y telescopio. El frente (z) mira al paisaje.
func _mirador() -> void:
	var dk := _alto_mirador(ward)
	var wood := col("8a7260", 1)
	var dark := col("5a3a26", 1)
	for x: float in [-4.6, 0.0, 4.6]:
		for z: float in [-2.6, 2.6]:
			_box(Vector3(x, dk * 0.5 - 2.5, z), Vector3(0.3, dk + 5.0, 0.3), dark)
	_box(Vector3(0, dk - 0.1, 0), Vector3(10.0, 0.2, 6.0), wood)
	_solid.append([Transform3D(Basis.IDENTITY, Vector3(0, dk - 0.15, 0)), Vector3(10.0, 0.3, 6.0)])
	var rail := func(p: Vector3, q: Vector3) -> void:
		var l := p.distance_to(q)
		var n := maxi(1, roundi(l / 1.2))
		for i in n + 1:
			_box(p.lerp(q, float(i) / n) + Vector3(0, 0.52, 0), Vector3(0.1, 1.04, 0.1), dark)
		for y: float in [0.45, 1.05]:
			_beam(p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.09, wood)
		_solid.append([Transform3D(Basis.looking_at((q - p).normalized()), (p + q) * 0.5 + Vector3.UP * 0.6), Vector3(0.12, 1.2, l)])
	var y := Vector3(0, dk, 0)
	rail.call(y + Vector3(-4.9, 0, 2.9), y + Vector3(4.9, 0, 2.9))
	for s: float in [-1.0, 1.0]:
		rail.call(y + Vector3(4.9 * s, 0, 2.9), y + Vector3(4.9 * s, 0, -2.9))
		rail.call(y + Vector3(4.9 * s, 0, -2.9), y + Vector3(1.3 * s, 0, -2.9))
	# escalera hacia atras, hasta el suelo de verdad
	var up := 0.0
	var run := 1.2
	while run < 14.0:
		var q := _here * Vector3(0, 0, -3.0 - run)
		up = q.y - _here.origin.y + ward.at(q.x - ward.origin.x, q.z - ward.origin.z, 0.0).y - q.y
		if absf(dk - up) <= run / 1.6:
			break
		run += 0.4
	var n := maxi(2, ceili(absf(dk - up) / 0.18))
	for i in n:
		var k := (i + 0.5) / n
		_box(Vector3(0, lerpf(dk, up, k) - 0.1, -3.0 - run * k), Vector3(2.4, 0.16, run / n + 0.06), wood)
	var e := Vector3(0, up, -3.0 - run)
	var o := Vector3(0, dk, -3.0)
	_solid.append([Transform3D(Basis.looking_at((e - o).normalized()), (o + e) * 0.5 + Vector3.DOWN * 0.12), Vector3(2.4, 0.2, o.distance_to(e) + 0.2)])
	# banco y telescopio
	_box(y + Vector3(-2.6, 0.42, -1.2), Vector3(2.4, 0.1, 0.5), col("c8412c", 1))
	for x: float in [-3.5, -1.7]:
		_box(y + Vector3(x, 0.2, -1.2), Vector3(0.12, 0.4, 0.4), dark)
	_tube(y + Vector3(2.4, 0, 2.2), y + Vector3(2.4, 1.15, 2.2), 0.07, 0.05, col("d8dade", 1), 8)
	_tube(y + Vector3(2.4, 1.28, 1.9), y + Vector3(2.4, 1.34, 2.55), 0.11, 0.15, col("2f6fb0", 1), 10)


static func _alto_mirador(w: Ward) -> float: return 4.6 if w.id == "suwa" else 2.9


func _cable() -> void:      ## teleferico: cable de estacion a estacion y dos cabinas
	var pts := _line()
	var a := pts[0] + Vector3.UP * 7.0
	var b := pts[pts.size() - 1] + Vector3.UP * 7.0
	for s: float in [-1.0, 1.0]:
		var r := Vector3(-(b - a).z, 0, (b - a).x).normalized() * 2.4 * s
		var last := a + r
		for i in range(1, 13):
			var k := i / 12.0
			var q := a.lerp(b, k) + r + Vector3.DOWN * sin(k * PI) * 4.0
			_beam(last, q, 0.08, col("3a3c40", 1))
			last = q
		var keep := _b
		_b = MeshBuffer.new()
		_box(Vector3(0, -3.0, 0), Vector3(2.4, 2.2, 3.4), col("d8402c" if s > 0.0 else "2f7fc0", 1))
		_box(Vector3(0, -2.7, 0), Vector3(2.46, 1.0, 3.46), col("bfe0ee", 3))
		_beam(Vector3(0, -1.9, 0), Vector3(0, 0, 0), 0.14, col("3a3c40", 1))
		var n := _place(_here, 700.0)
		_moves.append([n, "cable", [_here.origin + a + r, _here.origin + b + r, 0.0 if s > 0.0 else 0.5]])
		_b = keep
	for e: Vector3 in [pts[0], pts[pts.size() - 1]]:
		_box(e + Vector3(0, 8.6, 0), Vector3(9.0, 0.4, 9.0), col("5b6a72", 1), 0.0)
		for x: float in [-4.0, 4.0]:
			for z: float in [-4.0, 4.0]:
				_box(e + Vector3(x, 4.2, z), Vector3(0.4, 8.6, 0.4), col("d9dde0", 1))
				_wall(e + Vector3(x, 2.0, z), Vector3(0.4, 4.2, 0.4))


# --------------------------------------------------------------- orillas

static var _shore_mesh := {}


static func shore(id: String) -> Mesh:
	if id == "sauce" and Estilo.arboles and Models._real(id) != null:
		return Models._real(id)
	if not _shore_mesh.has(id):
		var o := JapanMarks.new()
		o._b = MeshBuffer.new()
		o.call("_orilla_" + id if o.has_method("_orilla_" + id) else "_orilla_gas")
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o._b.arrays())
		am.surface_set_material(0, material())
		_shore_mesh[id] = am
		o.free()
	return _shore_mesh[id]


func _orilla_gas() -> void:      ## farol de gas
	var k := col("1e2422", 1)
	_tube(Vector3.ZERO, Vector3(0, 0.6, 0), 0.16, 0.10, k, 8)
	_tube(Vector3(0, 0.6, 0), Vector3(0, 2.7, 0), 0.06, 0.05, k, 8)
	_box(Vector3(0, 2.5, 0), Vector3(0.7, 0.05, 0.05), k)
	_tube(Vector3(0, 2.7, 0), Vector3(0, 3.2, 0), 0.13, 0.21, col("ffc66a", 3), 6)
	_tube(Vector3(0, 3.2, 0), Vector3(0, 3.45, 0), 0.28, 0.04, k, 6, true)


func _orilla_bonbori() -> void:      ## faroles de papel en fila
	_tube(Vector3.ZERO, Vector3(0, 2.9, 0), 0.05, 0.05, col("2c211b", 4), 6)
	_box(Vector3(0, 2.85, 0), Vector3(1.6, 0.06, 0.06), col("2c211b", 4))
	_lantern_small(Vector3(-0.55, 2.0, 0), "e0301c")
	_lantern_small(Vector3(0.55, 2.0, 0), "f4e8d0")


func _orilla_toro_mar() -> void:      ## faroles de piedra a la orilla del mar
	_stone_lamp(Vector3.ZERO)


func _lantern_small(at: Vector3, c: String) -> void:
	for q: Array in [[0.0, 0.62, 0.2, 1.0], [0.2, 1.0, 0.5, 1.0], [0.5, 1.0, 0.7, 0.62]]:
		_tube(at + Vector3.UP * float(q[0]), at + Vector3.UP * float(q[2]), 0.22 * float(q[1]), 0.22 * float(q[3]), col(c, 10), 9)


func _orilla_sauce() -> void:      ## sauce lloron
	_tube(Vector3(0, -0.2, 0), Vector3(0.12, 1.8, 0.05), 0.20, 0.15, col("5a4634", 4), 8)
	_tube(Vector3(0.12, 1.8, 0.05), Vector3(0, 3.5, 0), 0.15, 0.08, col("5a4634", 4), 8)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 46:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var top := Vector3(0, 3.3 + r.randf() * 0.9, 0) + d * r.randf_range(0.25, 1.2)
		var c := col(["7fae3e", "94c04a", "6b9c38"][i % 3], 1)
		var p := top
		var w := Vector3(-d.z, 0, d.x) * 0.16
		for k in 4:
			var q := p + d * (0.38 - k * 0.11) + Vector3.DOWN * (0.22 + k * 0.24)
			_b.quad_pts(p - w, p + w, q + w, q - w, Vector2.ONE, c)
			p = q


func _shore() -> void:
	var by := {}
	for q: Array in ward.info.get("orilla", []):
		if not by.has(q[4]):
			by[q[4]] = [] as Array[Transform3D]
		by[q[4]].append(Transform3D(Basis(Vector3.UP, atan2(q[2], q[3]) + PI * 0.5), ward.at(q[0], q[1], 0.06)))
	for k: String in by:
		var cells := {}      # por manzanas: asi lo que no se ve no se dibuja
		for t: Transform3D in by[k]:
			var c := Vector2i(floori(t.origin.x / 90.0), floori(t.origin.z / 90.0))
			if not cells.has(c):
				cells[c] = [] as Array[Transform3D]
			cells[c].append(t)
		for c: Vector2i in cells:
			var n := Models.multi(shore(k), cells[c])
			n.visibility_range_end = 190.0 if k != "sauce" else 260.0
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == "sauce" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
		var body := StaticBody3D.new()
		for t: Transform3D in by[k]:
			var s := CollisionShape3D.new()
			s.shape = _pole()
			s.position = t.origin + Vector3.UP * 1.2
			body.add_child(s)
		add_child(body)


static var _pole_shape: CylinderShape3D
static func _pole() -> CylinderShape3D:
	if _pole_shape == null:
		_pole_shape = CylinderShape3D.new()
		_pole_shape.radius = 0.16
		_pole_shape.height = 2.4
	return _pole_shape


## Carpas de colores en los canales: van y vienen por el agua.
var _fish: MultiMesh
var _fish_way: Array = []

func _koi() -> void:
	for l: Array in ward.info.get("koi", []):
		var pts := PackedVector3Array()
		for q: Array in l:
			pts.append(ward.at(q[0], q[1], -0.42))
		var len := StreetGraph.length(pts)
		for i in mini(int(len / 2.6), 40):
			if _fish_way.size() < 160:
				_fish_way.append([pts, len, i * 2.6, 0.25 + fposmod(i * 0.37, 0.4), fposmod(i * 0.61, 1.0)])
	if _fish_way.is_empty():
		return
	_b = MeshBuffer.new()
	var c := col("ffffff", 1)
	_tube(Vector3(0, 0, -0.26), Vector3(0, 0, 0.02), 0.02, 0.075, c, 6)
	_tube(Vector3(0, 0, 0.02), Vector3(0, 0, 0.24), 0.075, 0.03, c, 6)
	_b.quad_pts(Vector3(-0.09, 0, -0.42), Vector3(0.09, 0, -0.42), Vector3(0.02, 0, -0.24), Vector3(-0.02, 0, -0.24), Vector2.ONE, c)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _b.arrays())
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.4
	am.surface_set_material(0, m)
	_fish = MultiMesh.new()
	_fish.transform_format = MultiMesh.TRANSFORM_3D
	_fish.use_colors = true
	_fish.mesh = am
	_fish.instance_count = _fish_way.size()
	var tone := [Color("ff7a2e"), Color("fff4e6"), Color("e8401e"), Color("ffc23a"), Color("3a3a44")]
	for i in _fish_way.size():
		_fish.set_instance_color(i, tone[i * 7 % 5])
	var n := MultiMeshInstance3D.new()
	n.multimesh = _fish
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(ward.origin + Vector3(-480, -40, -420), Vector3(960, 200, 840))
	add_child(n)


static func _along(pts: PackedVector3Array, d: float) -> Transform3D:
	var i := 0
	while i < pts.size() - 2 and d > pts[i].distance_to(pts[i + 1]):
		d -= pts[i].distance_to(pts[i + 1])
		i += 1
	var u := pts[i + 1] - pts[i]
	return Transform3D(Basis.looking_at(-(u.normalized() + Vector3(0.00001, 0, 0)), Vector3.UP), pts[i] + u * clampf(d / maxf(u.length(), 0.001), 0.0, 1.0))


# --------------------------------------------------------------- vias a nivel

func _way(v: Array) -> void:
	var tram: bool = v[0] == "tranvia"
	var pts := PackedVector3Array()
	var raw: Array = v[1]
	for i in raw.size() - 1:
		var a := Vector2(raw[i][0], raw[i][1])
		var b := Vector2(raw[i + 1][0], raw[i + 1][1])
		var n := maxi(1, int(a.distance_to(b) / 8.0))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			pts.append(ward.at(p.x, p.y))
	pts.append(ward.at(raw[-1][0], raw[-1][1]))
	for vuelta in 6:      # la via no copia cada pozo del terreno
		for i in range(1, pts.size() - 1):
			pts[i].y = maxf(pts[i].y, (pts[i - 1].y + pts[i + 1].y) * 0.5)
	_b = MeshBuffer.new()
	_here = Transform3D(Basis.IDENTITY, pts[0])
	var part := 0
	for i in pts.size() - 1:
		var a := pts[i] - pts[0]
		var b := pts[i + 1] - pts[0]
		var d := (b - a).normalized()
		var r := Vector3(-d.z, 0, d.x).normalized()
		var road := tram or ward.surface(Vector3(pts[i].x, 0, pts[i].z)) == "asphalt" or ward.surface(Vector3(pts[i + 1].x, 0, pts[i + 1].z)) == "asphalt"
		var up := 0.035 if road else 0.30
		if not road:      # balasto con durmientes
			var c := col("8c857a", 1)
			_b.quad_pts(a - r * 1.5 + Vector3.UP * 0.2, a + r * 1.5 + Vector3.UP * 0.2, b + r * 1.5 + Vector3.UP * 0.2, b - r * 1.5 + Vector3.UP * 0.2, Vector2(3, 8), c)
			for s: float in [-1.0, 1.0]:
				var e := [a + r * 1.5 * s + Vector3.UP * 0.2, b + r * 1.5 * s + Vector3.UP * 0.2, b + r * 2.1 * s + Vector3.DOWN * 0.1, a + r * 2.1 * s + Vector3.DOWN * 0.1]
				_b.quad_pts(e[0], e[1], e[2], e[3], Vector2(8, 1), c)
			var n := int(a.distance_to(b) / 1.3)
			for k in n:
				_b.box(Transform3D(Basis.looking_at(d), a.lerp(b, (k + 0.5) / n) + Vector3.UP * 0.22), Vector3(2.0, 0.1, 0.24), col("5c4a3a", 4))
		for s: float in [-0.55, 0.55]:
			_beam(a + r * s + Vector3.UP * up, b + r * s + Vector3.UP * up, 0.08, col("9a9da2" if tram else "7d6a5a", 7), 0.07)
		if i % 4 == 0 and not (road and not tram):      # postes de la linea electrica
			var o := a + r * (2.6 if not tram else 0.0)
			if not tram:
				_tube(o, o + Vector3.UP * 6.4, 0.10, 0.08, col("8f959a", 1), 6)
				_beam(o + Vector3.UP * 6.0, a + Vector3.UP * 6.0, 0.07, col("8f959a", 1))
		_beam(a + Vector3.UP * 5.6, b + Vector3.UP * 5.6, 0.03, col("2a2c30", 1))
		if i - part >= 24 or i == pts.size() - 2:
			_place(_here, 330.0)
			part = i
	var de: String = ward.info.get("tren", ward.id)
	var cars := 2 if de in ["furukawa", "suwa", "kinosaki", "kamakura", "fuji"] else (1 if tram else 4)
	var len := StreetGraph.length(pts)
	if len > 150.0:
		var mm := Models.multi(car_mesh("tranvia" if tram else "tren", de), Skyway._ident(cars))
		mm.custom_aabb = AABB(ward.origin + Vector3(-520, -60, -460), Vector3(1040, 260, 920))
		mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(mm)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		var sh := CollisionShape3D.new()
		sh.shape = BoxShape3D.new()
		sh.shape.size = Vector3(2.5, 3.0, CAR)
		sh.position.y = 1.9
		body.add_child(sh)
		add_child(body)
		_cars.append({"pts": pts, "len": len, "mm": mm.multimesh, "n": cars, "tram": tram, "body": body, "off": _cars.size() * 23.0})
	if not tram:
		_crossings(pts)


const CAR := 13.0
static var _car_mesh := {}


## Tren local de dos puertas o tranvia: colores propios de cada lugar.
static func car_mesh(k: String, place: String) -> Mesh:
	var tone: String = {"kamakura": "2f7a4c", "fuji": "3a78c0", "furukawa": "f0ece0", "suwa": "e8ecee", "kinosaki": "c84a2a", "onomichi": "e8c23a", "sapporo": "2f8a5a", "hiroshima": "efe6cf"}.get(place, "e6e8ea")
	var band: String = {"kamakura": "f0e2b0", "furukawa": "e07a2a", "suwa": "3a7ac0", "hiroshima": "2f7a4c", "sapporo": "f2f2ee", "fuji": "f4f4f0"}.get(place, "c8402a")
	if _car_mesh.has(k + place):
		return _car_mesh[k + place]
	var o := JapanMarks.new()
	o._b = MeshBuffer.new()
	var c := col(tone, 1)
	var l := CAR - 0.5
	o._box(Vector3(0, 1.45, 0), Vector3(2.5, 1.1, l), c)
	o._box(Vector3(0, 2.35, 0), Vector3(2.46, 0.8, l - 0.1), col("20303c", 1))
	o._box(Vector3(0, 2.95, 0), Vector3(2.5, 0.45, l), c)
	o._box(Vector3(0, 3.28, 0), Vector3(2.1, 0.24, l - 0.6), col("9aa0a4", 1))
	o._box(Vector3(0, 1.72, 0), Vector3(2.54, 0.22, l + 0.04), col(band, 1))
	o._box(Vector3(0, 0.62, 0), Vector3(2.0, 0.6, l - 1.6), col("2a2c30", 1))
	for s: float in [-1.0, 1.0]:
		for i in 6:
			o._box(Vector3(1.24 * s, 2.35, -l * 0.5 + 1.1 + i * (l - 2.2) / 5.0), Vector3(0.06, 0.8, 0.28), c)
		for z: float in [-0.27, 0.27]:
			o._box(Vector3(1.26 * s, 1.95, z * l), Vector3(0.05, 1.9, 1.3), col("c9ced2", 1))
			o._box(Vector3(1.285 * s, 2.3, z * l), Vector3(0.03, 0.8, 0.9), col("ffe9b8", 3))
		for z: float in [-0.36, 0.36]:
			for q: float in [-0.7, 0.7]:
				o._tube(Vector3(0.62 * s, 0.42, z * l + q), Vector3(0.74 * s, 0.42, z * l + q), 0.36, 0.36, col("4a4c50", 1), 12, true)
		o._box(Vector3(0, 2.3, s * (l * 0.5 + 0.01)), Vector3(2.1, 0.9, 0.06), col("18242e", 1))
		for x: float in [-0.8, 0.8]:
			o._box(Vector3(x, 1.35, s * (l * 0.5 + 0.03)), Vector3(0.3, 0.2, 0.06), col("fff2cc", 3))
		o._box(Vector3(0, 2.98, s * (l * 0.5 + 0.03)), Vector3(1.0, 0.24, 0.06), col("ffb54a", 3))
	o._beam(Vector3(0, 3.4, -0.6), Vector3(0, 4.4, 0.1), 0.06, col("5a5c60", 1))
	o._beam(Vector3(0, 4.4, 0.1), Vector3(0, 5.5, -0.5), 0.06, col("5a5c60", 1))
	o._box(Vector3(0, 5.5, -0.5), Vector3(1.4, 0.06, 0.12), col("5a5c60", 1))
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o._b.arrays())
	am.surface_set_material(0, material())
	_car_mesh[k + place] = am
	o.free()
	return am


## Pasos a nivel: donde la via corta una calle, postes amarillos y negros, luces y barreras que bajan.
func _crossings(pts: PackedVector3Array) -> void:
	var last := Vector3.INF
	for e: Dictionary in ward.lanes():
		var q: PackedVector3Array = e.pts
		for i in q.size() - 1:
			for k in pts.size() - 1:
				if absf(pts[k].x - q[i].x) > 40.0 or absf(pts[k].z - q[i].z) > 40.0:
					continue
				var x: Variant = Geometry2D.segment_intersects_segment(Vector2(q[i].x, q[i].z), Vector2(q[i + 1].x, q[i + 1].z), Vector2(pts[k].x, pts[k].z), Vector2(pts[k + 1].x, pts[k + 1].z))
				if x == null:
					continue
				var p := Vector3(x.x, ward.height(x.x, x.y), x.y)
				if p.distance_to(last) < 14.0 or _gates.any(func(g: Array) -> bool: return (g[0] as Vector3).distance_to(p) < 14.0):
					continue
				last = p
				_gate_at(p, (q[i + 1] - q[i]).normalized(), float(e.w))


func _gate_at(p: Vector3, d: Vector3, w: float) -> void:
	var bars: Array = []
	var lights: Array = []
	for s: float in [-1.0, 1.0]:
		var f := Vector3(d.x, 0, d.z).normalized() * s
		var t := Transform3D(Basis(Vector3.UP.cross(f), Vector3.UP, f), p + f * 4.4)
		_here = t
		_b = MeshBuffer.new()
		_solid = []
		var x := w * 0.5 + 0.5
		for i in 8:
			_tube(Vector3(x, i * 0.42, 0), Vector3(x, i * 0.42 + 0.42, 0), 0.07, 0.07, col("f0c21c" if i % 2 else "1c1c1e", 1), 8)
		for a: float in [-0.7, 0.7]:
			_beam(Vector3(x - 0.45, 3.4 - 0.32 * signf(a), 0.05), Vector3(x + 0.45, 3.4 + 0.32 * signf(a), 0.05), 0.05, col("f0c21c", 1), 0.18)
		_box(Vector3(x, 2.55, 0.04), Vector3(1.0, 0.3, 0.1), col("1c1c1e", 1))
		_box(Vector3(x, 0.8, 0), Vector3(0.4, 0.7, 0.4), col("f0c21c", 1))
		_wall(Vector3(x, 1.4, 0), Vector3(0.4, 2.8, 0.4))
		_place(t, 200.0)
		for q: float in [-0.32, 0.32]:
			_tube(Vector3(0, 0, 0), Vector3(0, 0, 0.12), 0.13, 0.13, col("ff2a1a", 3), 10, true)
			lights.append(_part(Transform3D(Basis.IDENTITY, Vector3(x + q, 2.55, 0.06)), 200.0))
		for i in 7:
			_box(Vector3(-(i + 0.5) * (w + 0.4) / 7.0, 0, 0), Vector3((w + 0.4) / 7.0, 0.09, 0.09), col("f0c21c" if i % 2 else "1c1c1e", 1))
		bars.append([_part(Transform3D(Basis.IDENTITY, Vector3(x, 0.95, 0.2)), 200.0), t * Transform3D(Basis.IDENTITY, Vector3(x, 0.95, 0.2))])
	var ding := AudioStreamPlayer3D.new()
	ding.bus = "Ambient"
	ding.stream = AudioManager.sound("bell")
	ding.position = p + Vector3.UP * 2.5
	ding.max_distance = 70.0
	ding.volume_db = -8.0
	add_child(ding)
	add_to_group("pasos_a_nivel")
	_gates.append([p, bars, lights, ding, 0.0])


## Los pasos con la barrera baja, como obstaculo para el transito: [lugar, medio ancho, medio largo].
func blocked(o: Array) -> void:
	if not is_visible_in_tree():
		return
	for g: Array in _gates:
		if g[4] > 0.3:
			o.append([g[0], 2.5, 3.6, true])


# --------------------------------------------------------------- nieve

func _snowfall(k: float) -> void:
	_snow = GPUParticles3D.new()
	_snow.amount = int(420 * k)
	_snow.lifetime = 7.0
	_snow.preprocess = 7.0
	_snow.visibility_aabb = AABB(Vector3(-26, -16, -26), Vector3(52, 32, 52))
	_snow.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(24, 1, 24)
	m.gravity = Vector3(0, -0.15, 0)
	m.direction = Vector3(0.2, -1, 0.1)
	m.spread = 14.0
	m.initial_velocity_min = 1.4
	m.initial_velocity_max = 2.4
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.turbulence_enabled = false
	_snow.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.055)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_color = Color(1, 1, 1, 0.85)
	s.albedo_texture = _dot()
	q.material = s
	_snow.draw_pass_1 = q
	add_child(_snow)


static func _dot() -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.width = 32
	g.height = 32
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return g


# --------------------------------------------------------------- movimiento

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else ward.origin
	if _snow:
		_snow.global_position = eye + Vector3(0, 11, 0)
		_snow.emitting = eye.distance_to(ward.origin) < 700.0
	for m: Array in _moves:
		var n: Node3D = m[0]
		match m[1]:
			"gira": n.rotate_object_local(Vector3.FORWARD, dt * float(m[2]))
			"cabina":
				var a: float = m[2][1] + _t * 0.05
				n.global_transform = (m[2][0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(sin(a) * float(m[2][2]), cos(a) * float(m[2][2]) * float(m[2][3]), 0))
			"pata": n.rotation.z = sin(_t * 1.6 + float(m[2][1]) * 0.7) * 0.13 * float(m[2][0])
			"llama": n.scale = Vector3(1.0 + sin(_t * 9.0) * 0.08, 1.0 + sin(_t * 13.0) * 0.14 + sin(_t * 7.0) * 0.1, 1.0 + cos(_t * 11.0) * 0.08)
			"cable":
				var u := 0.5 - 0.5 * cos((_t / 70.0 + float(m[2][2])) * TAU)
				n.global_position = (m[2][0] as Vector3).lerp(m[2][1], u) + Vector3.DOWN * sin(u * PI) * 4.0
			"reloj":
				var h := int(Life.hour())
				if h != int(m[2]):
					m[2] = h
					(n as Label3D).text = "%02d:00" % h
	if _fish and Engine.get_process_frames() % 2 == 0:
		for i in _fish_way.size():
			var f: Array = _fish_way[i]
			var len: float = f[1]
			var s := fposmod(float(f[2]) + _t * float(f[3]), len * 2.0)
			var back := s > len
			var x := _along(f[0], len * 2.0 - s if back else s)
			if back:
				x.basis = x.basis.rotated(Vector3.UP, PI)
			x.origin += x.basis.x * (float(f[4]) - 0.5) * 1.1
			x.basis = x.basis.rotated(Vector3.UP, sin(_t * 5.0 + i) * 0.16)
			_fish.set_instance_transform(i, x)
	_trains()


var _near_train := {}

func _trains() -> void:
	for k in _cars.size():
		var c: Dictionary = _cars[k]
		var v := 6.5 if c.tram else 13.0
		var trip: float = c.len / v + (16.0 if c.tram else 38.0)
		var n: int = c.n
		var lap := fposmod(_t + float(c.off), trip * 2.0)
		var back := lap > trip
		var u := fmod(lap, trip) * v
		for i in n:
			var d: float = u - i * CAR
			var at: float = c.len - d if back else d
			var x := Transform3D(Basis.IDENTITY, Vector3(0, -400, 0))
			if at > 0.0 and at < c.len:
				x = _along(c.pts, at)
				x.origin.y += 0.03 if c.tram else 0.28
			(c.mm as MultiMesh).set_instance_transform(i, x)
			if i == 0:
				(c.body as Node3D).global_transform = x
				_near_train[k] = x.origin
	for g: Array in _gates:
		var near := INF
		for k: int in _near_train:
			if not _cars[k].tram:
				near = minf(near, (_near_train[k] as Vector3).distance_to(g[0]))
		var want := 1.0 if near < 95.0 else 0.0
		g[4] = move_toward(g[4], want, get_process_delta_time() * 0.45)
		for b: Array in g[1]:
			(b[0] as Node3D).global_transform = (b[1] as Transform3D) * Transform3D(Basis(Vector3.BACK, -(1.0 - float(g[4])) * 1.35), Vector3.ZERO)
		var on := want > 0.0
		for i in g[2].size():
			(g[2][i] as Node3D).visible = on and (int(_t * 2.4) + i) % 2 == 0
		if on and not (g[3] as AudioStreamPlayer3D).playing and g[3].stream:
			g[3].play()


# --------------------------------------------------------------- para usar

static func fx_frame(w: Ward, h: Array) -> Transform3D:
	var f := Vector3(h[3], 0, h[4]).normalized()
	return Transform3D(Basis(Vector3.UP.cross(f), Vector3.UP, f), w.at(h[1], h[2], 0.12))


## Puntos para usar en los lugares de Japon, con el mismo formato que ShibMarks.spots.
static func spots_of(w: Ward) -> Array:
	var o := []
	for h: Array in list(w):
		var t := fx_frame(w, h)
		if NatureMarks.PUNTOS.has(h[0]) and not w is SitioWard:
			o.append_array(NatureMarks.puntos_de(h[0], t))
		match h[0]:
			"santuario", "templo_chico", "templo_chino", "myojin", "templo":
				var z: float = {"santuario": 3.6, "templo_chico": 5.6, "templo_chino": 5.2, "myojin": 11.6, "templo": 23.2}[h[0]]
				var y: float = {"santuario": 1.4, "templo_chico": 1.6, "templo_chino": 1.9, "myojin": 2.2, "templo": 3.4}[h[0]]
				o.append([t * Vector3(0, y, z), "Rezar en el altar (¥150)", "shrine", {}, 2.6])
				o.append([t * Vector3(3.0, y, z), "Comprar un amuleto (¥900)", "amulet", {"k": h[0]}, 1.8])
			"campana": o.append([t * Vector3(0, 2.0, 2.6), "Tocar la campana (¥300)", "bell", {}, 2.4])
			"torii", "toriis", "paifang": o.append([t * Vector3(0, 1.2, 0), "Foto en la puerta", "mark_photo", {"n": "la puerta"}, 2.8])
			"pagoda", "pagoda_oscura", "pagoda_chica": o.append([t * Vector3(0, 1.2, 9.0), "Foto con la pagoda", "mark_photo", {"n": "la pagoda"}, 3.0])
			"corredor", "cangrejo", "pulpo", "noria_oval", "neon": o.append([t * Vector3(0, 1.2, 6.0), "Foto con el cartel", "mark_photo", {"n": "el cartel gigante"}, 3.0])
			"arco", "domo": o.append([t * Vector3(0, 1.2, 8.0), "Dejar una grulla de papel", "crane", {}, 3.0])
			"locomotora": o.append([t * Vector3(0, 1.2, 3.0), "Foto con la locomotora", "mark_photo", {"n": "la locomotora"}, 3.0])
			"mirador":
				var dk := _alto_mirador(w)
				o.append([t * Vector3(2.4, dk + 1.2, 1.4), "Mirar por el telescopio", "scope", {"yaw": t.basis.get_euler().y}, 1.6])
				o.append([t * Vector3(-0.6, dk + 1.2, 1.6), "Foto con la vista", "mark_photo", {"n": {"fuji": "la pagoda y el Fuji", "suwa": "el lago"}.get(w.id, "la vista")}, 1.8])
			"baranda": o.append([w.at(h[7][0][0], h[7][0][1], 1.2), "Foto en la escalera del encuentro", "mark_photo", {"n": "la escalera de la película"}, 3.4])
			"puente_rojo": o.append([w.at(h[7][0][0], h[7][0][1], 1.2), "Foto en el puente rojo", "mark_photo", {"n": "el puente rojo"}, 3.4])
	return o


## Donde no van arboles ni postes.
static func covers(w: Ward, at: Vector3) -> bool:
	for h: Array in list(w):
		var r: float = {"templo": 24.0, "myojin": 17.0, "ovalo": 40.0, "torre_tv": 17.0, "torre_faro": 14.0, "domo": 17.0, "paifang": 7.5, "santuario": 8.5, "templo_chico": 11.0, "templo_chino": 9.5, "puerta_chica": 9.0, "campana": 5.0, "torii": 5.0, "locomotora": 12.0, "arco": 6.0, "llama": 6.0, "mirador": 9.0, "santuario_mar": 34.0, "torii_mar": 9.0, "kimonos": 9.0, "molino": 9.0, "carpas_camping": 5.0, "cartel_parque": 3.0, "puerta": 16.0}.get(h[0], 0.0)
		if h[0].begins_with("pagoda"):
			r = 8.0
		if NatureMarks.SENDAS.has(h[0]) and NatureMarks.en_senda(h[0], Vector2(at.x - w.origin.x, at.z - w.origin.z)):
			return true
		if r > 0.0 and Vector2(at.x - w.origin.x - float(h[1]), at.z - w.origin.z - float(h[2])).length_squared() < r * r:
			return true
	return false

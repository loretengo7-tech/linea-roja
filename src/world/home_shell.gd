class_name HomeShell
extends RefCounted
## Levanta una vivienda a partir de su plano por celdas: muros, pisos, cielorrasos, aberturas, escaleras, barandas, techo y fachada.
## `outside` queda siempre en el mundo; `inside` se arma al acercarse y se descarta al alejarse.

const T := HomeGrid.T
const WHITE := Color.WHITE

var it: Interior
var g: HomeGrid
var st: Dictionary
var own: Dictionary = {}


var _pitched := false


func _init(i: Interior, grid: HomeGrid, style: String, colors: Dictionary) -> void:
	it = i
	g = grid
	st = HomeStyles.get_style(style).duplicate()
	st["id"] = style
	own = colors
	g.prepare()


static func lin(s: String) -> Color: return Color(s).srgb_to_linear()
static func mat(s: String) -> int: return ShellBuffer.MAT.get(s, 0)


# ---------------------------------------------------------------- por fuera

func outside() -> void:
	physics()
	attach_outside(outside_data())


## Fachada, techo y vidrios (sin tocar la escena: puede correr en otro hilo).
func outside_data() -> Array:
	var b := ShellBuffer.new()
	b.room = 0.0
	var gl := MeshBuffer.new()
	var em := MeshBuffer.new()
	var ext: Array = st.out.duplicate()
	for k in mini(4, g.spec.get("out", []).size()):
		ext[k] = g.spec.out[k]
	if own.get("out") is Array:
		for k in mini(4, own.out.size()):
			ext[k] = own.out[k]
	var wm := mat(ext[0])
	var wc := lin(ext[1])
	var trim := lin(st.frame)
	var plaster: Array = st.get("plaster", []) if not own.get("out") is Array and not g.flat else []
	if not plaster.is_empty() and g.spec.has("plaster"):
		plaster = g.spec.plaster
	var is_out := func(l: int, x: int, z: int) -> bool: return g.cell(l, x, z) in [HomeGrid.OUT, HomeGrid.TERR] and (not g.flat or g.cell(l, x, z) == HomeGrid.TERR)
	_pitched = not g.flat and _roof_kind() != "flat"
	for l in g.levels():
		var y := g.floor_y(l)
		for r: Dictionary in g.runs(l, is_out):
			var c := g.cut(r, g.h)
			var n := HomeGrid.normal(r.o)
			var a: Vector3 = r.a + n * T * 0.5
			var up := 0.04 if _under_gable(l, r.a + r.d * 0.5 - n * 0.5) else HomeGrid.SLAB      # mas alto asoma por encima de las tejas
			var run := [float(r.len), r.left, r.right, 99.0, l == 0]
			for q: Array in c[0]:
				var lo: float = q[2] + y
				var hi: float = q[3] + y
				if q[2] <= 0.0:
					lo -= 0.32 if l == 0 else HomeGrid.SLAB
				if q[3] >= g.h - 0.001:
					hi += up
				if plaster.is_empty():
					b.wall(a, r.d, q[0], q[1], lo, hi, wm, wc, run)
					continue
				var cut := y + 1.02 if l == 0 else -99.0      # zocalo de tablas y revoque claro arriba
				if lo < cut:
					b.wall(a, r.d, q[0], q[1], lo, minf(cut, hi), wm, wc, run)
				if hi > cut:
					b.wall(a, r.d, q[0], q[1], maxf(cut, lo), hi, mat(plaster[0]), lin(plaster[1]), run)
			if not plaster.is_empty():      # vigas a la vista
				for q: Array in c[0]:
					if q[2] <= 0.0 and q[3] >= g.h - 0.01:
						b.box(Transform3D(_basis(r.d), a + n * 0.02 + r.d * (float(q[0]) + 0.05) + Vector3(0, y + g.h * 0.5, 0)), Vector3(0.1, g.h, 0.05), mat("siding"), trim)
						b.box(Transform3D(_basis(r.d), a + n * 0.02 + r.d * (float(q[1]) - 0.05) + Vector3(0, y + g.h * 0.5, 0)), Vector3(0.1, g.h, 0.05), mat("siding"), trim)
				b.box(Transform3D(_basis(r.d), a + n * 0.02 + r.d * float(r.len) * 0.5 + Vector3(0, y + g.h - 0.02, 0)), Vector3(float(r.len), 0.12, 0.05), mat("siding"), trim)
			for q: Array in c[1]:
				_window(b, gl, r, q, y, n, trim)
	_terraces(b, gl)
	if not g.flat:
		_roof(b, em, [plaster[0], plaster[1], ext[2], ext[3]] if not plaster.is_empty() else ext)
		if g.spec.get("lattice", false):
			_pent(b, ext)
		_front_step(b)
	else:
		_flat_front(b, gl, trim)
	return [b, gl, em]


func attach_outside(d: Array) -> void:
	_mesh("Fachada", [[d[0], WorldMaterials.get_role("shell")], [d[2], WorldMaterials.get_role("emit", Color(st.led) if st.led != "" else Color("ffd9a0"))]], it, 1)
	it.windows = _mesh("Vidrios", [[d[1], WorldMaterials.get_role("glassdark")]], it, 1)


## Departamento: marcos y vidrios sobre la fachada del edificio (el muro de afuera es el del edificio).
func _flat_front(b: ShellBuffer, gl: MeshBuffer, trim: Color) -> void:
	for r: Dictionary in g.runs(0, func(l: int, x: int, z: int) -> bool: return g.cell(l, x, z) == HomeGrid.OUT):
		_flat_run(b, gl, r, trim)
	for r: Dictionary in g.runs(1, func(l: int, x: int, z: int) -> bool: return g.levels() > 1 and g.cell(l, x, z) == HomeGrid.OUT):
		_flat_run(b, gl, r, trim)


func _flat_run(b: ShellBuffer, gl: MeshBuffer, r: Dictionary, trim: Color) -> void:
	var y := g.floor_y(r.l)
	for q: Array in g.cut(r, g.h)[1]:
		if q[4] != "front":
			_window(b, gl, r, q, y, HomeGrid.normal(r.o), trim)


## Marco y vidrio de una abertura exterior.
func _window(b: ShellBuffer, gl: MeshBuffer, r: Dictionary, q: Array, y: float, n: Vector3, trim: Color) -> void:
	var kind: String = q[4]
	if not kind in ["win", "high", "glass", "patio", "pass"]:
		if kind in ["front", "door", "garage"]:
			_frame(b, r, q, y, trim, T + 0.05)
		return
	_frame(b, r, q, y, trim, T + 0.03)
	var d: Vector3 = r.d
	var w: float = q[1] - q[0]
	var slide := Vector2(-1, -1)
	if kind == "patio":
		var k := minf(w, 2.0)
		slide = Vector2((q[0] + q[1] - k) * 0.5, (q[0] + q[1] + k) * 0.5)
	var parts := maxi(1, roundi(w / (1.4 if kind != "glass" else 1.9)))
	for i in parts:
		var a: float = q[0] + w * i / parts
		var c: float = q[0] + w * (i + 1) / parts
		if kind == "patio":
			for s: Array in [[q[0], slide.x], [slide.y, q[1]]]:
				if i == 0 and s[1] - s[0] > 0.05:
					_pane(gl, r, s[0], s[1], y + q[2], y + q[3])
			if i == 0:
				for x: float in [slide.x, slide.y]:
					if absf(x - q[0]) > 0.1 and absf(x - q[1]) > 0.1:
						_bar(b, r, x, y + q[2], y + q[3], trim)
			continue
		_pane(gl, r, a, c, y + q[2], y + q[3])
		if i > 0:
			_bar(b, r, a, y + q[2], y + q[3], trim)
	if kind == "win" and r.o == 2 and g.spec.get("lattice", false):      # celosia de listones hacia la calle
		for i in roundi(w / 0.11):
			b.box(Transform3D(_basis(d), r.a + d * (q[0] + 0.055 + i * 0.11) + n * 0.13 + Vector3(0, y + (q[2] + q[3]) * 0.5, 0)), Vector3(0.035, q[3] - q[2] + 0.1, 0.035), mat("siding"), lin(st.frame))
	if kind == "win":      # alfeizar
		b.box(Transform3D(_basis(d), r.a + d * (q[0] + q[1]) * 0.5 + Vector3(0, y + q[2] - 0.02, 0)), Vector3(w + 0.16, 0.05, T + 0.14), mat("paint"), trim, true)


func _basis(d: Vector3) -> Basis: return Basis(d, Vector3.UP, d.cross(Vector3.UP))


func _frame(b: ShellBuffer, r: Dictionary, q: Array, y: float, c: Color, th: float) -> void:
	var d: Vector3 = r.d
	var bs := _basis(d)
	var f := 0.055
	for u: float in [q[0] + f * 0.5, q[1] - f * 0.5]:
		b.box(Transform3D(bs, r.a + d * u + Vector3(0, y + (q[2] + q[3]) * 0.5, 0)), Vector3(f, q[3] - q[2], th), mat("paint"), c)
	b.box(Transform3D(bs, r.a + d * (q[0] + q[1]) * 0.5 + Vector3(0, y + q[3] - f * 0.5, 0)), Vector3(q[1] - q[0], f, th), mat("paint"), c, true)
	if q[2] > 0.0:
		b.box(Transform3D(bs, r.a + d * (q[0] + q[1]) * 0.5 + Vector3(0, y + q[2] + f * 0.5, 0)), Vector3(q[1] - q[0], f, th), mat("paint"), c)


func _bar(b: ShellBuffer, r: Dictionary, u: float, y0: float, y1: float, c: Color) -> void:
	b.box(Transform3D(_basis(r.d), r.a + r.d * u + Vector3(0, (y0 + y1) * 0.5, 0)), Vector3(0.05, y1 - y0, 0.07), mat("paint"), c)


func _pane(gl: MeshBuffer, r: Dictionary, u0: float, u1: float, y0: float, y1: float) -> void:
	var a: Vector3 = r.a + r.d * u0
	var b: Vector3 = r.a + r.d * u1
	gl.quad_pts(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), Vector2(u1 - u0, y1 - y0))


## Deck, balcones y terrazas transitables.
func _terraces(b: ShellBuffer, gl: MeshBuffer) -> void:
	var deck := mat("oak") if st.id in ["nordic", "coastal", "neon", "japandi"] else mat("walnut") if st.id in ["cabin", "industrial"] else mat("stoneware")
	if g.spec.has("deck"):
		deck = mat(g.spec.deck)
	var fascia := lin(st.frame)
	for l in g.levels():
		var y := g.floor_y(l) - 0.03
		var th := HomeGrid.SLAB + 0.02 if l > 0 or g.flat else 0.32
		for z in g.nz:
			for x in g.nx:
				if g.cell(l, x, z) != HomeGrid.TERR:
					continue
				var p := g.at(x, z)
				b.face(p + Vector3(0, y, 1), p + Vector3(1, y, 1), p + Vector3(1, y, 0), p + Vector3(0, y, 0), deck, WHITE)
				if l > 0 or g.flat:
					b.face(p + Vector3(0, y - th, 0), p + Vector3(1, y - th, 0), p + Vector3(1, y - th, 1), p + Vector3(0, y - th, 1), mat("stucco"), Color(0.5, 0.5, 0.5))
				for o in 4:
					var nb: Vector2i = Vector2i(x, z) + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][o]
					if g.cell(l, nb.x, nb.y) != HomeGrid.OUT:
						continue
					var a: Vector3 = p + [Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 0)][o]
					var c: Vector3 = p + [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)][o]
					b.face(a + Vector3(0, y - th, 0), c + Vector3(0, y - th, 0), c + Vector3(0, y, 0), a + Vector3(0, y, 0), mat("stucco"), fascia)
		_rails(b, gl, l, true)


## Barandas de vidrio: en terrazas altas (`out`) o alrededor del hueco de la escalera.
func _rails(b: ShellBuffer, gl: MeshBuffer, l: int, out: bool) -> void:
	var c := lin(st.frame)
	for ax in 2:
		for i in g.nz + 1 if ax == 0 else g.nx + 1:
			var from := -1
			for j in (g.nx if ax == 0 else g.nz) + 1:
				var x := j if ax == 0 else i
				var z := i if ax == 0 else j
				var on := j < (g.nx if ax == 0 else g.nz) and g.edge(l, ax, x, z) == "rail"
				if on:
					var void_ := g.cell(l, x, z) == HomeGrid.VOID or g.cell(l, x - int(ax == 1), z - int(ax == 0)) == HomeGrid.VOID
					on = void_ != out
				if on and from < 0:
					from = j
				elif not on and from >= 0:
					var a := g.at(from, i, g.floor_y(l)) if ax == 0 else g.at(i, from, g.floor_y(l))
					var e := g.at(j, i, g.floor_y(l)) if ax == 0 else g.at(i, j, g.floor_y(l))
					var d := (e - a).normalized()
					gl.quad_pts(a + Vector3(0, 0.06, 0), e + Vector3(0, 0.06, 0), e + Vector3(0, 0.98, 0), a + Vector3(0, 0.98, 0), Vector2(a.distance_to(e), 0.9))
					b.box(Transform3D(_basis(d), (a + e) * 0.5 + Vector3(0, 1.0, 0)), Vector3(a.distance_to(e) + 0.05, 0.045, 0.06), mat("paint"), c, true)
					for k in maxi(2, int(a.distance_to(e) / 2.0) + 1):
						b.box(Transform3D(_basis(d), a.lerp(e, float(k) / (maxi(2, int(a.distance_to(e) / 2.0) + 1) - 1)) + Vector3(0, 0.5, 0)), Vector3(0.04, 1.0, 0.04), mat("paint"), c)
					from = -1


func _covered(l: int, x: int, z: int) -> bool: return g.cell(l, x, z) >= 0 or g.cell(l, x, z) == HomeGrid.VOID


func _roof_kind() -> String:
	var kind: String = own.get("roof", g.spec.get("roof", "flat"))
	if kind != "flat":      # con una planta muy recortada el techo a dos aguas quedaria en el aire
		var full := Rect2i()
		var n := 0
		for r: Dictionary in g.rooms:
			if r.l == g.levels() - 1:
				full = r.rect if full.size == Vector2i.ZERO else full.merge(r.rect)
				n += r.cells.size()
		if n < full.get_area() * 0.72:
			kind = "flat"
	return kind


## Hay un techo a dos aguas justo encima de esa celda.
func _under_gable(l: int, p: Vector3) -> bool:
	if not own.has("roof"):
		for e: Array in g.spec.get("gables", []):
			if int(e[0]) == l and Rect2(float(e[1]), float(e[2]), float(e[3]), float(e[4])).has_point(Vector2(p.x - g.x0, p.z - g.z0)):
				return true
	return l == g.levels() - 1 and _pitched


func _roof(b: ShellBuffer, em: MeshBuffer, ext: Array) -> void:
	var rm := mat(ext[2])
	var rc := lin(ext[3])
	var kind := _roof_kind()
	var wings: Array = g.spec.get("gables", []) if not own.has("roof") else []      # techos a dos aguas por cuerpo: [piso, x, z, ancho, fondo, pendiente]
	for e: Array in wings:
		_gable(b, Rect2i(int(e[1]), int(e[2]), int(e[3]), int(e[4])), g.floor_y(int(e[0])) + g.h, rm, rc, ext, false, float(e[5]))
	for l in g.levels():
		var y := g.floor_y(l) + g.step
		var top := func(x: int, z: int) -> bool:
			return _covered(l, x, z) and not _covered(l + 1, x, z) and g.cell(l + 1, x, z) != HomeGrid.TERR and not wings.any(func(e: Array) -> bool: return int(e[0]) == l and Rect2i(int(e[1]), int(e[2]), int(e[3]), int(e[4])).has_point(Vector2i(x, z)))
		if kind != "flat" and l == g.levels() - 1:
			var box := Rect2i()
			for r: Dictionary in g.rooms:
				if r.l == l:
					box = r.rect if box.size == Vector2i.ZERO else box.merge(r.rect)
			_gable(b, box, y - HomeGrid.SLAB, rm, rc, ext, kind == "gable_z")
			continue
		for z in g.nz:
			for x in g.nx:
				if not top.call(x, z):
					continue
				var p := g.at(x, z)
				b.face(p + Vector3(0, y, 1), p + Vector3(1, y, 1), p + Vector3(1, y, 0), p + Vector3(0, y, 0), mat("concrete"), rc.lerp(Color(0.4, 0.4, 0.4), 0.5))
				for o in 4:
					var nb: Vector2i = Vector2i(x, z) + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][o]
					if top.call(nb.x, nb.y) or _covered(l + 1, nb.x, nb.y):
						continue
					# Alero con cenefa
					var n: Vector3 = -HomeGrid.normal(o)
					var d: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][o]
					var cen := p + Vector3(0.5, 0, 0.5) + n * 0.78
					b.box(Transform3D(_basis(d), cen + Vector3(0, y + 0.02, 0)), Vector3(1.0, 0.34, 0.62), mat("paint"), rc, true)
					for s in [-1, 1]:      # esquinas del alero
						var side: Vector2i = Vector2i(roundi(d.x), roundi(d.z)) * int(s)
						if not top.call(x + side.x, z + side.y) and not _covered(l + 1, x + side.x, z + side.y):
							b.box(Transform3D(_basis(d), cen + d * s * 0.78 + Vector3(0, y + 0.02, 0)), Vector3(0.62, 0.34, 0.62), mat("paint"), rc, true)
					if st.led != "" and o in [0, 2]:
						em.box(Transform3D(_basis(d), p + Vector3(0.5, y - 0.16, 0.5) + n * 1.02), Vector3(1.0, 0.03, 0.03), Color.WHITE)


## Techo a dos aguas sobre el rectangulo del piso alto. `turn`: la cumbrera corre en z.
func _gable(b: ShellBuffer, r: Rect2i, y: float, rm: int, rc: Color, ext: Array, turn: bool, pitch := 0.0) -> void:
	var o := g.at(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5, y)
	var bs := Basis(Vector3.UP, PI * 0.5) if turn else Basis.IDENTITY
	var w: float = (r.size.y if turn else r.size.x) * 0.5
	var d: float = (r.size.x if turn else r.size.y) * 0.5
	var rise := d * (pitch if pitch > 0.0 else float(g.spec.get("pitch", 0.62)))
	var ov := 0.55
	var k := rise / d
	var p := func(x: float, yy: float, z: float) -> Vector3: return o + bs * Vector3(x, yy, z)
	var th := 0.16
	for s in [-1.0, 1.0]:
		var e0: Vector3 = p.call(-(w + ov) * s, -ov * k + th, (d + ov) * s)
		var e1: Vector3 = p.call((w + ov) * s, -ov * k + th, (d + ov) * s)
		var t1: Vector3 = p.call((w + ov) * s, rise + th, 0)
		var t0: Vector3 = p.call(-(w + ov) * s, rise + th, 0)
		b.face(e0, e1, t1, t0, rm, rc)
		var q := Vector3(0, -th, 0)
		b.face(e1 + q, e0 + q, t0 + q, t1 + q, mat("siding"), lin(st.frame))
		b.face(e0 + q, e1 + q, e1, e0, mat("paint"), lin(st.frame))
		b.face(e1 + q, t1 + q, t1, e1, mat("paint"), lin(st.frame))
		b.face(t0 + q, e0 + q, e0, t0, mat("paint"), lin(st.frame))
		# Timpano
		var x: float = (w + T * 0.5) * s
		b.tri(p.call(x, 0, d * s), p.call(x, 0, -d * s), p.call(x, rise, 0), mat(ext[0]), lin(ext[1]))
	if g.spec.get("chimney", false):
		var c: Vector3 = p.call(w * 0.5, rise * 0.8, d * 0.35)
		b.box(Transform3D(bs, c), Vector3(0.8, 2.2, 0.8), mat("brick"), WHITE)
		b.box(Transform3D(bs, c + Vector3(0, 1.12, 0)), Vector3(1.0, 0.12, 1.0), mat("concrete"), Color(0.5, 0.5, 0.5))


## Alero corrido de tejas sobre la planta baja, del lado de la calle.
func _pent(b: ShellBuffer, ext: Array) -> void:
	for r: Dictionary in g.runs(0, func(l: int, x: int, z: int) -> bool: return g.cell(l, x, z) == HomeGrid.OUT):
		if r.o != 2 or r.a.z > g.z0 + 0.5:
			continue
		var n := HomeGrid.normal(r.o)
		var a: Vector3 = r.a - r.d * 0.35 + Vector3(0, g.h + 0.42, 0)
		var c: Vector3 = r.a + r.d * (float(r.len) + 0.35) + Vector3(0, g.h + 0.42, 0)
		var q := n * 1.05 + Vector3(0, -0.46, 0)
		var th := Vector3(0, -0.09, 0)
		b.face(a + q, c + q, c, a, mat(ext[2]), lin(ext[3]))
		b.face(c + q, a + q, a, c, mat(ext[2]), lin(ext[3]))
		b.face(c + q + th, a + q + th, a + th, c + th, mat("siding"), lin(st.frame))
		b.box(Transform3D(_basis(r.d), (a + c) * 0.5 + q + th * 0.5), Vector3((c - a).length(), 0.1, 0.05), mat("paint"), lin(st.frame), true)


func _front_step(b: ShellBuffer) -> void:
	for r: Dictionary in g.runs(0, func(l: int, x: int, z: int) -> bool: return g.cell(l, x, z) == HomeGrid.OUT):
		for q: Array in g.cut(r, g.h)[1]:
			var n := HomeGrid.normal(r.o)
			var p: Vector3 = r.a + r.d * (q[0] + q[1]) * 0.5
			var w: float = q[1] - q[0]
			if q[4] in ["front", "patio", "door"]:
				b.box(Transform3D(_basis(r.d), p + n * 0.75 + Vector3(0, -0.09, 0)), Vector3(w + 0.8, 0.18, 1.5), mat("stoneware"), Color(0.75, 0.75, 0.75))
			elif q[4] == "garage":
				b.box(Transform3D(_basis(r.d), p + n * 4.0 + Vector3(0, -0.13, 0)), Vector3(w + 0.5, 0.24, 8.0), mat("concrete"), Color(0.8, 0.8, 0.8))
			if q[4] == "front" and r.o == 2 and not g.spec.get("no_porch", false):      # alero y luz de entrada
				b.box(Transform3D(_basis(r.d), p + n * 0.75 + Vector3(0, 2.42, 0)), Vector3(w + 1.0, 0.1, 1.5), mat("paint"), lin(st.frame), true)


# ---------------------------------------------------------------- fisica

## Colisiones de la vivienda, en pasos cortos para poder repartirlos en varios cuadros.
func physics() -> Array:
	var o := []
	for l in g.levels():
		o.append(_floor_shapes.bind(l))
		for ax in 2:
			o.append(_line_shapes.bind(l, ax))
	o.append(_extra_shapes)
	return o


func _floor_shapes(l: int) -> void:
	var bd := it.body
	var y := g.floor_y(l)
	var th := HomeGrid.SLAB if l > 0 else 0.34
	for r: Rect2i in _rects(func(x: int, z: int) -> bool: return g.cell(l, x, z) >= 0 or g.cell(l, x, z) == HomeGrid.TERR):
		Models.box_shape(bd, Vector3(r.size.x, th, r.size.y), Transform3D(Basis.IDENTITY, g.at(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5, y - th * 0.5)))
	for r: Rect2i in _rects(func(x: int, z: int) -> bool: return _covered(l, x, z) and g.cell(l + 1, x, z) == HomeGrid.OUT):
		Models.box_shape(bd, Vector3(r.size.x, 0.2, r.size.y), Transform3D(Basis.IDENTITY, g.at(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5, y + g.h + 0.12)))


## Muros por linea, sin importar que ambientes separan.
func _line_shapes(l: int, ax: int) -> void:
	var bd := it.body
	var y := g.floor_y(l)
	for i in g.nz + 1 if ax == 0 else g.nx + 1:
		var run := {}
		for j in (g.nx if ax == 0 else g.nz) + 1:
			var x := j if ax == 0 else i
			var z := i if ax == 0 else j
			var e := g.edge(l, ax, x, z) if j < (g.nx if ax == 0 else g.nz) else ""
			if e == "rail" and j < (g.nx if ax == 0 else g.nz):
				Models.box_shape(bd, Vector3(1, 1.15, 0.08) if ax == 0 else Vector3(0.08, 1.15, 1), Transform3D(Basis.IDENTITY, g.at(x + (0.5 if ax == 0 else 0.0), z + (0.5 if ax == 1 else 0.0), y + 0.575)))
			if not HomeGrid.solid(e):
				if not run.is_empty():
					_wall_shapes(run, y)
					run = {}
				continue
			if run.is_empty():
				run = {"a": g.at(x, z), "d": Vector3.RIGHT if ax == 0 else Vector3.BACK, "len": 0, "holes": []}
			if e != "wall":
				var id := g.edge_id(l, ax, x, z)
				if not run.holes.is_empty() and run.holes[-1][3] == id:
					run.holes[-1][1] += 1.0
				else:
					run.holes.append([float(run.len), run.len + 1.0, e, id])
			run.len += 1


func _extra_shapes() -> void:
	var bd := it.body
	for s: Array in g.spec.get("stairs", []):
		_stair_shapes(s)
	if g.flat:
		var w: float = maxf(g.nx, 7.0)
		var d: float = g.z0 + g.nz
		for q: Array in [[Vector3(0, -0.15, d + 1.35), Vector3(w, 0.3, 2.6)], [Vector3(0, g.h * 0.5, d + 2.7), Vector3(w, g.h, 0.2)], [Vector3(-w * 0.5 - 0.1, g.h * 0.5, d + 1.3), Vector3(0.2, g.h, 2.7)], [Vector3(w * 0.5 + 0.1, g.h * 0.5, d + 1.3), Vector3(0.2, g.h, 2.7)]]:
			Models.box_shape(it.body, q[1], Transform3D(Basis.IDENTITY, q[0]))
		it.things.append({"local": Vector3(0, 1.0, d + 1.9), "text": "Tomar el ascensor", "act": "leave", "data": {}, "r": 1.6})
		return
	for r: Dictionary in g.runs(0, func(l: int, x: int, z: int) -> bool: return g.cell(l, x, z) == HomeGrid.OUT):
		for q: Array in g.cut(r, g.h)[1]:
			if q[4] in ["front", "patio", "door"]:
				Models.box_shape(bd, Vector3(q[1] - q[0] + 0.8, 0.18, 1.5), Transform3D(_basis(r.d), r.a + r.d * (q[0] + q[1]) * 0.5 + HomeGrid.normal(r.o) * 0.75 + Vector3(0, -0.09, 0)))


## Cubre las celdas pedidas con la menor cantidad razonable de rectangulos.
func _rects(want: Callable) -> Array[Rect2i]:
	var o: Array[Rect2i] = []
	var seen := {}
	for z in g.nz:
		for x in g.nx:
			if seen.has(Vector2i(x, z)) or not want.call(x, z):
				continue
			var w := 1
			while x + w < g.nx and want.call(x + w, z) and not seen.has(Vector2i(x + w, z)):
				w += 1
			var d := 1
			while z + d < g.nz:
				var ok := true
				for k in w:
					if not want.call(x + k, z + d) or seen.has(Vector2i(x + k, z + d)):
						ok = false
						break
				if not ok:
					break
				d += 1
			for i in d:
				for k in w:
					seen[Vector2i(x + k, z + i)] = true
			o.append(Rect2i(x, z, w, d))
	return o


func _wall_shapes(run: Dictionary, y: float) -> void:
	var c := g.cut(run, g.h)
	var bs := _basis(run.d)
	for q: Array in c[0]:
		if q[1] - q[0] > 0.02 and q[3] - q[2] > 0.02:
			Models.box_shape(it.body, Vector3(q[1] - q[0], q[3] - q[2], T), Transform3D(bs, run.a + run.d * (q[0] + q[1]) * 0.5 + Vector3(0, y + (q[2] + q[3]) * 0.5, 0)))
	for q: Array in c[1]:
		var w: float = q[1] - q[0]
		var mid: Vector3 = run.a + run.d * (q[0] + q[1]) * 0.5 + Vector3(0, y, 0)
		match q[4]:
			"win", "glass", "high", "pass":
				Models.box_shape(it.body, Vector3(w, q[3] - q[2], 0.06), Transform3D(bs, mid + Vector3(0, (q[2] + q[3]) * 0.5, 0)))
			"patio":
				var k := minf(w, 2.0)
				if w - k > 0.05:
					for s in [-1, 1]:
						Models.box_shape(it.body, Vector3((w - k) * 0.5, q[3], 0.06), Transform3D(bs, mid + run.d * s * (w + k) * 0.25 + Vector3(0, q[3] * 0.5, 0)))
				it._slide(mid, run.d, k, q[3])
			"shoji": it._slide(mid, run.d, w, q[3], "paper")
			"front": it._door(run.a + run.d * q[0] + Vector3(0, y, 0), run.d, w, "front")
			"garage": it._tilt(mid, run.d, w, q[3])


func _stair_shapes(s: Array) -> void:
	var f := _flight(s)
	var rise := g.step
	var ln := Vector2(f.run, rise).length()
	var w: float = f.w
	Models.box_shape(it.body, Vector3(w, 0.2, ln), Transform3D(f.bs * Basis(Vector3.RIGHT, atan2(rise, f.run)), f.base + f.bs * Vector3(0, rise * 0.5 - 0.1 / cos(atan2(rise, f.run)), -float(f.run) * 0.5)))
	for k in 3:      # el costado macizo no se puede atravesar
		var u0: float = f.run * (k + 1.0) / 4.0
		Models.box_shape(it.body, Vector3(w, rise * (k + 1.0) / 4.0 - 0.16, f.run / 4.0), Transform3D(f.bs, f.base + f.bs * Vector3(0, (rise * (k + 1.0) / 4.0 - 0.16) * 0.5, -(u0 + float(f.run) / 8.0))))


## Tramo recto: base al pie, avanza hacia -z local.
func _flight(s: Array) -> Dictionary:
	var r := HomeGrid.stair_rect(s)
	var y := g.floor_y(int(s[0]))
	var c := g.at(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5, y)
	var yaw: float = {"n": 0.0, "w": PI * 0.5, "s": PI, "e": -PI * 0.5}[String(s[3])]
	var bs := Basis(Vector3.UP, yaw)
	return {"bs": bs, "run": float(s[4]), "w": float(s[5]) - 0.02, "base": c + bs * Vector3(0, 0, float(s[4]) * 0.5)}


# ---------------------------------------------------------------- por dentro

## Geometria de todos los ambientes (sin tocar la escena).
func inside_data() -> Dictionary:
	var bufs: Array = []
	for i in g.rooms.size():
		bufs.append([ShellBuffer.new(), MeshBuffer.new(), MeshBuffer.new()])
	for i in g.rooms.size():
		_room(i, bufs[i])
	for s: Array in g.spec.get("stairs", []):
		_stairs(s, bufs)
	for l in range(1, g.levels()):
		for i in g.rooms.size():
			if g.rooms[i].l == l:
				_rails(bufs[i][0], bufs[i][1], l, false)
				break
	return {"bufs": bufs, "doors": _doors(bufs), "hall": _corridor() if g.flat else []}


func attach_doors(root: Node3D, d: Dictionary) -> void:
	for e: Array in d.doors:
		it._door(e[0], e[1], e[2], "door", root)
	if g.flat:
		_mesh("Palier", [[d.hall[0], WorldMaterials.get_role("shell")], [d.hall[1], WorldMaterials.get_role("metal")], [d.hall[2], WorldMaterials.get_role("emit")]], root, 1 << 7)


func attach_room(root: Node3D, d: Dictionary, i: int) -> void:
	var u: Array = d.bufs[i]
	_mesh("Ambiente%d" % i, [[u[0], WorldMaterials.get_role("shell")], [u[1], WorldMaterials.get_role("glass")], [u[2], WorldMaterials.get_role("emit", Color(st.led) if st.led != "" else Color("ffd9a0"))]], root, layer(g.rooms[i].group))


## Cada grupo de ambientes sin muros entre medio tiene su capa: la lampara de un cuarto no ilumina el de al lado.
static func layer(group: int) -> int: return 1 << (8 + group % 12)


func _room(i: int, buf: Array) -> void:
	var r: Dictionary = g.rooms[i]
	var b: ShellBuffer = buf[0]
	var f := HomeStyles.finish(st.id, r, own)
	r["finish"] = f
	var y := g.floor_y(r.l)
	var fm := mat(f.floor)
	var fc := lin(f.carpet) if f.floor == "carpet" else lin(f.get("ftint", "ffffff"))
	var cm := mat(st.get("ceil_mat", "paint"))
	var cc := lin(st.ceil)
	var trim := lin(st.trim)
	var along: bool = (r.rect as Rect2i).size.y > (r.rect as Rect2i).size.x      # tablas a lo largo del ambiente
	for c: Vector2i in r.cells:
		var p := g.at(c.x, c.y)
		var w := func(o: int) -> bool: return HomeGrid.solid(g.edge(r.l, 0 if o % 2 == 0 else 1, c.x + int(o == 1), c.y + int(o == 2)))
		var e := [w.call(0), w.call(1), w.call(2), w.call(3)]
		var q := func(u: float, v: float) -> Vector4: return Vector4(v if e[0] else 9.0, 1.0 - u if e[1] else 9.0, 1.0 - v if e[2] else 9.0, u if e[3] else 9.0)
		b.face(p + Vector3(0, y, 1), p + Vector3(1, y, 1), p + Vector3(1, y, 0), p + Vector3(0, y, 0), fm, fc, q.call(0.0, 1.0), q.call(1.0, 1.0), q.call(1.0, 0.0), q.call(0.0, 0.0), along)
		var ch := y + g.h
		if g.cell(r.l + 1, c.x, c.y) == HomeGrid.VOID:
			ch = g.floor_y(r.l + 1) + g.h
			# Canto de la losa alrededor del hueco
			for o in 4:
				var nb: Vector2i = c + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][o]
				if g.cell(r.l + 1, nb.x, nb.y) != HomeGrid.VOID and not HomeGrid.solid(g.edge(r.l + 1, 0 if o % 2 == 0 else 1, c.x + int(o == 1), c.y + int(o == 2))):
					var a: Vector3 = p + [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)][o]
					b.wall(a, [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD][o], 0.0, 1.0, y + g.h, y + g.step, mat("paint"), trim, [1.0, false, false, 99.0, false])
		b.face(p + Vector3(0, ch, 0), p + Vector3(1, ch, 0), p + Vector3(1, ch, 1), p + Vector3(0, ch, 1), cm, cc, q.call(0.0, 0.0), q.call(1.0, 0.0), q.call(1.0, 1.0), q.call(0.0, 1.0), along)
	_walls(r, r.runs, b, buf[2], f, y, trim, true)
	# Paredes que siguen hacia arriba en los huecos de doble altura
	var above: int = int(r.l) + 1
	if above < g.levels():
		var rr := g.runs(above, func(l: int, x: int, z: int) -> bool: return g.cell(l, x, z) == HomeGrid.VOID and g.cell(r.l, x, z) == i)
		if not rr.is_empty():
			_walls(r, rr, b, buf[2], f, g.floor_y(above), trim, false)


func _walls(r: Dictionary, rs: Array, b: ShellBuffer, em: MeshBuffer, f: Dictionary, y: float, trim: Color, base: bool) -> void:
	var side: int = int(f.get("side", -1))
	if side < 0:
		side = r.side
	for q: Dictionary in rs:
		var m := mat(f.wall)
		var col := lin(f.tint)
		if f.acc is Array and q.o == side:
			m = mat(f.acc[0])
			col = lin(f.acc[1])
		var cutted := g.cut(q, g.h)
		var n := HomeGrid.normal(q.o)
		var a: Vector3 = q.a + n * T * 0.5 + Vector3(0, y, 0)
		var run := [float(q.len), q.left, q.right, g.h, base]
		for s: Array in cutted[0]:
			var lo: float = s[2] if base or s[2] > 0.0 else -HomeGrid.SLAB
			b.wall(a, q.d, s[0], s[1], lo, s[3], m, col, run)
			if base and s[2] <= 0.0 and s[1] - s[0] > 0.05 and r.k != "bath":
				_strip(b, a, q.d, n, s[0], s[1], 0.0, 0.085, 0.014, trim)
			if s[3] >= g.h - 0.001 and st.crown and r.k != "bath":
				_strip(b, a, q.d, n, s[0], s[1], g.h - 0.10, g.h, 0.05, trim, true)
				_strip(b, a, q.d, n, s[0], s[1], g.h - 0.16, g.h - 0.10, 0.025, trim, true)
		if st.led != "" and q.o == side and r.k in ["living", "bed", "lounge", "game", "dining"] and float(q.len) > 2.0:
			em.box(Transform3D(_basis(q.d), a + q.d * float(q.len) * 0.5 + n * 0.05 + Vector3(0, g.h - 0.04, 0)), Vector3(float(q.len) - 0.3, 0.025, 0.04), Color.WHITE, true)
		# Mochetas de las aberturas y marcos interiores
		for s: Array in cutted[1]:
			if s[4] in ["gap", "arch"]:
				_jamb(b, q, s, y, m, col)


func _strip(b: ShellBuffer, a: Vector3, d: Vector3, n: Vector3, u0: float, u1: float, y0: float, y1: float, th: float, c: Color, down := false) -> void:
	var p := func(u: float, yy: float, t: float) -> Vector3: return a + d * u + n * t + Vector3(0, yy, 0)
	b.face(p.call(u0, y0, th), p.call(u1, y0, th), p.call(u1, y1, th), p.call(u0, y1, th), 0, c)
	if down:
		b.face(p.call(u0, y0, 0.0), p.call(u1, y0, 0.0), p.call(u1, y0, th), p.call(u0, y0, th), 0, c)
	else:
		b.face(p.call(u0, y1, th), p.call(u1, y1, th), p.call(u1, y1, 0.0), p.call(u0, y1, 0.0), 0, c)


## Espesor del muro visto en un paso sin puerta (media cara por ambiente).
func _jamb(b: ShellBuffer, q: Dictionary, s: Array, y: float, m: int, col: Color) -> void:
	var n := HomeGrid.normal(q.o)
	var a: Vector3 = q.a + Vector3(0, y, 0)
	var e := T * 0.5
	var p := func(u: float, yy: float, t: float) -> Vector3: return a + q.d * u + n * t + Vector3(0, yy, 0)
	b.face(p.call(s[0], 0, e), p.call(s[0], 0, 0), p.call(s[0], s[3], 0), p.call(s[0], s[3], e), m, col)
	b.face(p.call(s[1], 0, 0), p.call(s[1], 0, e), p.call(s[1], s[3], e), p.call(s[1], s[3], 0), m, col)
	b.face(p.call(s[0], s[3], 0), p.call(s[1], s[3], 0), p.call(s[1], s[3], e), p.call(s[0], s[3], e), m, col)


func _doors(bufs: Array) -> Array:
	var out := []
	var trim := lin(st.trim)
	var seen := {}
	for i in g.rooms.size():
		var y := g.floor_y(g.rooms[i].l)
		for q: Dictionary in g.rooms[i].runs:
			for s: Array in g.cut(q, g.h)[1]:
				if seen.has(s[5]):
					continue
				seen[s[5]] = true
				if s[4] in ["door", "double"]:
					_frame(bufs[i][0], q, s, y, trim, T + 0.05)
					out.append([q.a + q.d * (s[0] + 0.04) + Vector3(0, y, 0), q.d, s[1] - s[0] - 0.08])
				elif s[4] in ["shoji", "pass"]:
					_frame(bufs[i][0], q, s, y, lin(st.frame), T + 0.03)
	return out


func _stairs(s: Array, bufs: Array) -> void:
	var f := _flight(s)
	var r := HomeGrid.stair_rect(s)
	var i := g.cell(int(s[0]), r.position.x, r.position.y)
	if i < 0:
		return
	var b: ShellBuffer = bufs[i][0]
	var n := 17
	var run: float = f.run
	var rise := g.step
	var tread := mat({"calacatta": "calacatta", "concrete": "walnut", "marquina": "marquina"}.get(g.rooms[i].finish.floor, "oak" if g.rooms[i].finish.floor != "walnut" else "walnut"))
	var c := lin(st.trim)
	for k in n:
		var h1 := rise * (k + 1.0) / n
		var z := -run * (k + 0.5) / n
		b.box(Transform3D(f.bs, f.base + f.bs * Vector3(0, h1 * 0.5 - 0.02, z)), Vector3(f.w - 0.06, h1 - 0.04, run / n + 0.002), mat("paint"), c)
		b.box(Transform3D(f.bs, f.base + f.bs * Vector3(0, h1 - 0.02, z + 0.012)), Vector3(f.w, 0.04, run / n + 0.03), tread, WHITE, true, true)
	# Pasamanos del lado abierto
	var side := 1.0
	var probe: Vector3 = f.base + f.bs * Vector3(float(f.w) * 0.5 + 0.4, 0.5, -run * 0.5)
	if g.room_at(probe) != i:
		side = -1.0
	var x: float = side * (float(f.w) * 0.5 - 0.04)
	var gl: MeshBuffer = bufs[i][1]
	var p := func(yy: float, z: float) -> Vector3: return f.base + f.bs * Vector3(x, yy, z)
	gl.quad_pts(p.call(0.1, 0.0), p.call(rise + 0.1, -run), p.call(rise + 0.95, -run), p.call(0.95, 0.0))
	var ang := atan2(rise, run)
	b.box(Transform3D(f.bs * Basis(Vector3.RIGHT, ang), f.base + f.bs * Vector3(x, rise * 0.5 + 0.97, -run * 0.5)), Vector3(0.05, 0.045, Vector2(run, rise).length()), mat("grain"), lin(st.frame), true)


## Palier del edificio con ascensor, detras de la puerta.
func _corridor() -> Array:
	var b := ShellBuffer.new()
	var cr := MeshBuffer.new()
	var em := MeshBuffer.new()
	var w: float = maxf(g.nx, 7.0)
	var d: float = g.z0 + g.nz
	var h := g.h
	var z0 := d + T * 0.5
	var z1 := d + 2.6
	var x := w * 0.5
	var c := lin("8d8172")
	var fl := func(px: float, pz: float) -> Vector4: return Vector4(px + x, x - px, pz - z0, z1 - pz)
	b.face(Vector3(-x, 0, z1), Vector3(x, 0, z1), Vector3(x, 0, z0), Vector3(-x, 0, z0), mat("carpet"), lin("6b4a4c"), fl.call(-x, z1), fl.call(x, z1), fl.call(x, z0), fl.call(-x, z0))
	b.face(Vector3(-x, h, z0), Vector3(x, h, z0), Vector3(x, h, z1), Vector3(-x, h, z1), 0, lin("e8e2d6"), fl.call(-x, z0), fl.call(x, z0), fl.call(x, z1), fl.call(-x, z1))
	b.wall(Vector3(x, 0, z1), Vector3.LEFT, 0, w, 0, h, mat("damask"), c, [w, true, true, h])
	b.wall(Vector3(-x, 0, z1), Vector3.FORWARD, 0, z1 - z0, 0, h, mat("damask"), c, [z1 - z0, true, true, h])
	b.wall(Vector3(x, 0, z0), Vector3.BACK, 0, z1 - z0, 0, h, mat("damask"), c, [z1 - z0, true, true, h])
	for q: Array in _back_wall(w):
		b.wall(Vector3(-x, 0, z0), Vector3.RIGHT, q[0], q[1], q[2], q[3], mat("damask"), c, [w, true, true, h])
	for s in [-1, 1]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, z1 - 0.01)), Vector3(w, 0.12, 0.03), 0, lin("3a2c22"))
	Interior.lift_mesh(cr, em, Vector3(0, 0, z1 - 0.06), PI)
	for s in [-1, 1]:
		em.box(Transform3D(Basis.IDENTITY, Vector3(s * w * 0.28, h - 0.02, d + 1.3)), Vector3(0.9, 0.04, 0.12), Color(1.0, 0.8, 0.55) * 0.8, true)
	return [b, cr, em]


func _back_wall(w: float) -> Array:
	var o := []
	var u := 0.0
	var off := w * 0.5 + g.x0
	for q: Dictionary in g.runs(0, func(_l: int, x: int, z: int) -> bool: return z == g.nz and x >= 0 and x < g.nx):
		if q.o == 0:
			for s: Array in g.cut(q, g.h)[1]:
				var a: float = off + q.a.x - g.x0 + s[0]
				var b: float = off + q.a.x - g.x0 + s[1]
				o.append([u, a, 0.0, g.h])
				o.append([a, b, s[3], g.h])
				u = b
	o.append([u, w, 0.0, g.h])
	return o


func _mesh(n: String, parts: Array, root: Node3D, lay: int) -> MeshInstance3D:
	var am := ArrayMesh.new()
	for p: Array in parts:
		if p[0] is ShellBuffer:
			p[0].add_to(am, p[1])
		elif not (p[0] as MeshBuffer).empty():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p[0].arrays())
			am.surface_set_material(am.get_surface_count() - 1, p[1])
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = am
	mi.layers = lay
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if n == "Fachada" or n.begins_with("Ambiente") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

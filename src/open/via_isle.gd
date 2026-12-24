class_name ViaIsle
extends Node3D
## Isla artificial en medio de la bahia: rotonda, parador con cinco locales, playa de encuentro de autos, parque y torre mirador.

const VENUES := [   ## tipo, tema, nombre, japones, color, x del frente
	["ramen", "llamas", "Ramen del Puente", "橋の拉麺", "ff5a2a", 1732.0], ["convenience", "konbini", "Umi Mart", "海マート", "2ab0ff", 1748.0], ["zakka", "zakka", "Recuerdos Umihoshi", "土産 海星", "ffd23a", 1764.0],
	["cafe", "kissa", "Café Mirador", "展望カフェ", "ff9a5a", 1780.0], ["gacha", "gacha", "Gacha Bahía", "湾ガチャ", "ff4ac0", 1796.0],
	# Hoshimi-cho: ademas, z del frente, ancho y fondo
	["ramen", "luna", "Ramen Tsukimi", "月見らーめん", "ffb03a", 1756.5, 853.2, 9.0, 10.4], ["dulces", "dagashi", "Dagashi Hoshi", "星の駄菓子", "ff7a5a", 1767.5, 853.2, 9.0, 10.4],
	["libros", "libros", "Librería Tsukiyo", "月夜書店", "6ab0ff", 1778.5, 853.2, 9.0, 10.4], ["sento", "sento", "Sento Yukemuri", "湯けむり湯", "5ad0e8", 1789.5, 853.2, 9.0, 10.4]]
const FRONT_Z := 572.0
const W := 12.0
const D := 15.0
const Y := ViaPlan.IY
const POLES := [[1716, 590], [1756, 590], [1796, 590], [1716, 640], [1756, 640], [1800, 634], [1870, 622], [1824, 716], [1716, 706], [1752, 706], [1788, 730], [1716, 748], [1752, 752], [1716, 788], [1756, 790], [1800, 786], [1850, 770], [1900, 630], [1945, 670], [1900, 712], [1980, 648], [1980, 694], [2040, 628], [2040, 712], [2095, 650], [2095, 692], [1880, 568], [1930, 560], [1890, 786], [1940, 780]]
const STOP := Vector3(1772, Y + 0.3, 576.5)      ## vereda del parador: donde deja el taxi
const TOWER := Vector3(2112, Y, 670)

var via: Expressway
var town: ViaTown
var lamps := PackedVector3Array()
var _front: Dictionary = {}
var _fronts: MultiMesh
var _lift: Array = []


## Los locales del parador se suman a los del mundo como cualquier otro.
static func register(venues: Dictionary) -> void:
	for i in VENUES.size():
		var e: Array = VENUES[i]
		var f := Vector3(e[5], Y, e[6] if e.size() > 6 else FRONT_Z)
		var w: float = e[7] if e.size() > 6 else W
		var dp: float = e[8] if e.size() > 6 else D
		var raw := {"tipo": e[0], "tema": e[1], "nombre": e[2], "jp": e[3], "color": e[4], "cel": i, "x": f.x, "y": f.y, "z": f.z, "ox": 0.0, "oz": 1.0, "w": w, "d": dp}
		var id := "is_%d" % i
		venues[id] = {"id": id, "type": ShibuyaPlan.TYPE.get(e[1], e[0]), "name": e[2], "block": Vector2i(-99, -99), "building": -1, "side": 2, "yaw": atan2(0.0, -1.0), "front": f, "w": w, "d": dp, "h": 4.4, "center": f - Vector3(0, 0, dp * 0.5), "out": f + Vector3(0, 0, 1.8), "zone": "isla", "raw": raw}


static func light_at(p: Vector3) -> float:
	var e := 0.0
	for q: Array in POLES:
		var d := Vector2(p.x - q[0], p.z - q[1]).length_squared()
		if d < 3600.0:
			e += 9.0 / pow(d + 81.0, 1.5) * 150.0
	return clampf(e * 0.32, 0.0, 1.0)


func _v(b: MeshBuffer, p: Vector3, k: int, g := 0.0, h := 0.0) -> int: return b.vert(p, Vector3.UP, Vector2(p.x, p.z), Expressway._c(k, g, h, light_at(p)))


func _quad(b: MeshBuffer, x0: float, z0: float, x1: float, z1: float, y: float, k: int, g := 0.0, h := 0.0) -> void:
	var i := _v(b, Vector3(x0, y, z1), k, g, h)
	_v(b, Vector3(x1, y, z1), k, g, h)
	_v(b, Vector3(x1, y, z0), k, g, h)
	_v(b, Vector3(x0, y, z0), k, g, h)
	b.quad(i, i + 1, i + 2, i + 3)


## Losa elevada (vereda, jardin) partida cada 8 m para que la luz de los faroles se note.
func _slab(b: MeshBuffer, r: Rect2, k: int, solid: MeshBuffer) -> void:
	var y := Y + 0.13
	var nx := maxi(1, roundi(r.size.x / 8.0))
	var nz := maxi(1, roundi(r.size.y / 8.0))
	for j in nz:
		for i in nx:
			_quad(b, r.position.x + r.size.x * i / nx, r.position.y + r.size.y * j / nz, r.position.x + r.size.x * (i + 1) / nx, r.position.y + r.size.y * (j + 1) / nz, y, k)
	var c := r.get_center()
	solid.box(Transform3D(Basis.IDENTITY, Vector3(c.x, Y, c.y)), Vector3(r.size.x, 0.26, r.size.y))
	b.box(Transform3D(Basis.IDENTITY, Vector3(c.x, Y, c.y)), Vector3(r.size.x + 0.3, 0.25, r.size.y + 0.3), Expressway._c(10, 0, 0, light_at(Vector3(c.x, 0, c.y))))


static func _hole(x: float, z: float) -> bool:
	var p := Vector3(x, Y, z)
	for w: String in ViaPlan.ARMS:
		for way: String in ["_in", "_out"]:
			if not ViaPlan.roads.has(w + way):
				continue
			var r: Dictionary = ViaPlan.roads[w + way]
			for i in range(8, 37):      # hasta 180 m desde la rotonda, donde la calzada va por debajo del piso
				var k: int = i if way == "_in" else r.pts.size() - 1 - i
				var q: Vector3 = r.pts[k]
				if q.y > Y - 0.015:
					continue
				var f := Expressway._dir(r.pts, k)
				var v := p - q
				if absf(v.dot(f)) < 3.2 and absf(v.dot(Vector3(-f.z, 0, f.x))) < ViaPlan.TUBE + 0.75:
					return true
	return false


func build() -> void:
	name = "Isla"
	var g := MeshBuffer.new()
	var ground := MeshBuffer.new()
	var solid := MeshBuffer.new()
	var r := ViaPlan.ISLE
	var nx := int(r.size.x / 8.0)
	var nz := int(r.size.y / 8.0)
	for j in nz:
		for i in nx:
			var x := r.position.x + i * r.size.x / nx
			var z := r.position.y + j * r.size.y / nz
			var sx := r.size.x / nx
			var sz := r.size.y / nz
			var near := x > 1920.0 and x < 2110.0
			var any := false
			if near:
				for a in 9:
					any = any or _hole(x + sx * 0.5 * (a % 3), z + sz * 0.5 * (a / 3))
			if not any:
				_quad(g, x, z, x + sx, z + sz, Y - 0.03, 6)
				_quad(ground, x, z, x + sx, z + sz, Y - 0.03, 6)
				continue
			for a in 8:
				for c in 8:
					var x1 := x + sx * a / 8.0
					var z1 := z + sz * c / 8.0
					if not _hole(x1 + sx / 16.0, z1 + sz / 16.0):
						_quad(g, x1, z1, x1 + sx / 8.0, z1 + sz / 8.0, Y - 0.03, 6)
						_quad(ground, x1, z1, x1 + sx / 8.0, z1 + sz / 8.0, Y - 0.03, 6)
	# Murallon
	for e: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(ViaTown.O.x + 7.0, r.end.y)], [Vector2(ViaTown.O.x - 7.0, r.end.y), Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), Vector2(r.position.x, 680.0)], [Vector2(r.position.x, 660.0), r.position]]:
		var a := Vector3(e[0].x, Y, e[0].y)
		var b := Vector3(e[1].x, Y, e[1].y)
		var l := a.distance_to(b)
		for q: MeshBuffer in [g, solid]:
			via._wall(q, a, b, -6.4, 0.95, 0.0, l, Expressway._c(10, 0, 0, 0.12), false)
			via._wall(q, a, b, -0.2, 0.95, 0.0, l, Expressway._c(10, 0, 0, 0.3), true)
		var n := (b - a).normalized()
		g.quad_pts(a + Vector3.UP * 0.95, b + Vector3.UP * 0.95, b + Vector3.UP * 0.95 + Vector3(-n.z, 0, n.x) * -0.5, a + Vector3.UP * 0.95 + Vector3(-n.z, 0, n.x) * -0.5, Vector2(l, 0.5), Expressway._c(10, 0, 0, 0.3))
	var bw := Vector3(r.position.x, Y, 670)
	via._wall(g, bw + Vector3(0, 0, 10), bw - Vector3(0, 0, 10), -6.4, -1.6, 0, 20, Expressway._c(10, 0, 0, 0.12), false)
	# Veredas, jardines y el centro de la rotonda
	for q: Array in [[Rect2(1700, 572, 126, 9), 8], [Rect2(1700, 540, 126, 32), 8], [Rect2(1700, 612, 118, 3), 8], [Rect2(1846, 545, 50, 60), 9], [Rect2(1700, 684, 116, 3), 8], [Rect2(1830, 745, 90, 50), 9], [Rect2(2085, 625, 60, 90), 8], [Rect2(1952, 654.5, 34, 5), 9], [Rect2(1952, 680.5, 34, 5), 9], [Rect2(2050, 600, 30, 45), 9], [Rect2(2050, 695, 30, 45), 9]]:
		_slab(g, q[0], q[1], solid)
	var hub := ViaPlan.HUB
	for e: Array in [[17.4, 9], [17.9, 10]]:
		var c := _v(g, hub + Vector3.UP * (0.18 if e[1] == 9 else 0.13), e[1])
		for k in 33:
			_v(g, hub + Vector3(cos(TAU * k / 32.0) * e[0], 0.18 if e[1] == 9 else 0.13, sin(TAU * k / 32.0) * e[0]), e[1])
		for k in 32:
			g.idx.append_array([c, c + 1 + k, c + 2 + k])
	for k in 32:
		var a := hub + Vector3(cos(TAU * k / 32.0), 0, sin(TAU * k / 32.0)) * 17.9
		var b := hub + Vector3(cos(TAU * (k + 1) / 32.0), 0, sin(TAU * (k + 1) / 32.0)) * 17.9
		via._wall(g, a, b, -0.05, 0.13, 0, 3.5, Expressway._c(2, 0.5, 1.0, 0.8), true)
		via._wall(solid, a, b, -0.1, 0.5, 0, 3.5, Color.WHITE, true)
	_paint(g)
	via._put(g, 1100.0, self, false)
	via._solid(ground.faces())
	via._solid(solid.faces())
	_building()
	_tower()
	_poles()
	_life()
	if not Warm.stop:
		town = ViaTown.new()
		add_child(town)
		town.build(via)
		lamps.append_array(town.lamps)


## Cocheras, borde de la rotonda y flechas.
func _paint(b: MeshBuffer) -> void:
	var y := Y + 0.0
	for row: Array in [[1704.0, 1814.0, 584.0, 5.2], [1704.0, 1814.0, 606.4, 5.2], [1704.0, 1814.0, 616.0, 5.2], [1704.0, 1812.0, 640.0, 5.2], [1704.0, 1812.0, 692.0, 5.2], [1704.0, 1812.0, 720.0, 5.2], [1704.0, 1812.0, 725.4, 5.2], [1704.0, 1812.0, 752.0, 5.2], [1704.0, 1812.0, 757.4, 5.2], [1704.0, 1812.0, 790.0, 5.2]]:
		var x: float = row[0]
		while x <= row[1]:
			_quad(b, x - 0.06, row[2], x + 0.06, row[2] + row[3], y, 7)
			x += 2.8
	for k in 48:
		var a := TAU * k / 48.0
		var d := Vector3(cos(a), 0, sin(a))
		var t := Vector3(-d.z, 0, d.x)
		var c := ViaPlan.HUB + d * 24.0
		if k % 2 == 0:
			b.quad_pts(c - t * 0.8 + d * 0.07, c + t * 0.8 + d * 0.07, c + t * 0.8 - d * 0.07, c - t * 0.8 - d * 0.07, Vector2(1.6, 0.14), Expressway._c(7, 0, 0, 0.7))


func _building() -> void:
	var b := MeshBuffer.new()
	var g := MeshBuffer.new()
	var s := MeshBuffer.new()
	var x0 := 1722.0
	var x1 := 1806.0
	var z1 := FRONT_Z
	var z0 := FRONT_Z - 20.0
	var m := (x0 + x1) * 0.5
	var up := Vector3.UP
	var lit := Expressway._c(10, 0, 0, 0.75)
	# Pilares entre locales, dintel, paredes ciegas y cubierta
	for i in 6:
		var x := x0 + 4.0 * 0.5 + i * 16.0
		x = 1724.0 + i * 16.0
		if i == 5:
			x = 1804.0
		for q: MeshBuffer in [b, s]:
			q.box(Transform3D(Basis.IDENTITY, Vector3(x, Y + 2.3, z1 - 7.5)), Vector3(4.0, 4.6, 15.0), lit)
	for q: MeshBuffer in [b, s]:
		q.box(Transform3D(Basis.IDENTITY, Vector3(m, Y + 4.85, z1 - 9.7)), Vector3(x1 - x0, 0.6, 20.6), lit, true)
		q.box(Transform3D(Basis.IDENTITY, Vector3(m, Y + 4.8, z0 + 0.2)), Vector3(x1 - x0, 9.6, 0.4), lit)
		q.box(Transform3D(Basis.IDENTITY, Vector3(x0 + 0.2, Y + 4.8, z0 + 10)), Vector3(0.4, 9.6, 20.0), lit)
		q.box(Transform3D(Basis.IDENTITY, Vector3(x1 - 0.2, Y + 4.8, z0 + 10)), Vector3(0.4, 9.6, 20.0), lit)
	via._wall(g, Vector3(x0, Y, z1 - 5.0), Vector3(x1, Y, z1 - 5.0), 5.1, 9.2, 0, x1 - x0, Expressway._c(11), false)
	s.box(Transform3D(Basis.IDENTITY, Vector3(m, Y + 7.2, z1 - 5.0)), Vector3(x1 - x0, 4.2, 0.3))
	b.box(Transform3D(Basis.IDENTITY, Vector3(m, Y + 9.45, z1 - 11.0)), Vector3(x1 - x0 + 2.0, 0.5, 20.0), Expressway._c(12), true)
	# Terraza mirador con baranda y rampa por el oeste
	b.box(Transform3D(Basis.IDENTITY, Vector3(m, Y + 5.65, z1 + 0.45)), Vector3(x1 - x0, 1.0, 0.12), Expressway._c(4))
	s.box(Transform3D(Basis.IDENTITY, Vector3(m, Y + 6.0, z1 + 0.45)), Vector3(x1 - x0, 2.0, 0.12))
	for q: MeshBuffer in [b, s]:
		var t := Transform3D(Basis(Vector3.BACK, atan2(5.0, 21.4)), Vector3(1711.2, Y + 2.62, z1 - 2.2))
		q.box(t, Vector3(22.0, 0.3, 4.4), lit, true)
		q.box(Transform3D(t.basis, t.origin + Vector3(0, 0.7, 2.2)), Vector3(22.0, 1.1, 0.12), Expressway._c(4))
		q.box(Transform3D(t.basis, t.origin + Vector3(0, 0.7, -2.2)), Vector3(22.0, 1.1, 0.12), Expressway._c(4))
	for k in [0, 1]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(m, Y + 5.2 + k * 4.55, z1 + 0.62 - k * 1.6)), Vector3(x1 - x0 + k * 2.0, 0.14, 0.08), Expressway._c(5, 0.55 if k else 0.08, float(k)))
	via._put(b, 900.0, self, false, true)
	via._put(g, 900.0, self, false)
	via._solid(s.faces())
	via._sign("海星パーキング  ·  Parador Umihoshi", Vector3(m, Y + 11.0, z1 - 1.6), Basis.IDENTITY, 1.7, Vector2(34, 2.4))
	# Frentes de los locales: los mismos que en los barrios
	var xf: Array = []
	var col: Array = []
	var cus: Array = []
	var body := StaticBody3D.new()
	add_child(body)
	for i in VENUES.size():
		var v: Dictionary = CityPlan.venues["is_%d" % i]
		var t := Transform3D(Basis(Vector3(v.w, 0, 0), Vector3.UP * 4.5, Vector3.BACK), v.front - Vector3(0, 0, 0.12))
		var c := Models.box_shape(body, Vector3(v.w, 4.5, 0.2), Transform3D(Basis.IDENTITY, t.origin + up * 2.25))
		_front[v.id] = [i, t, c]
		xf.append(t)
		col.append(Color(String(v.raw.color)).srgb_to_linear())
		cus.append(Color(ShibKit.sight(v), 1.0, float(i * 37 % 100) / 100.0, 0.0))
		via._sign("%s\n%s" % [v.raw.jp, v.name], v.front + (Vector3(0, 5.1, 0.72) if v.d == D else Vector3(0, 4.05, 1.05)), Basis.IDENTITY, 0.62 if v.d == D else 0.5)
	if Warm.stop:
		return
	var n := Models.multi(ShibKit.front_mesh(), xf, col, cus)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 500.0
	_fronts = n.multimesh
	add_child(n)
	on_hour()


func has(id: String) -> bool: return _front.has(id)


func set_front(id: String, on: bool) -> void:
	var e: Array = _front[id]
	(e[2] as CollisionShape3D).set_deferred("disabled", not on)
	_fronts.set_instance_transform(e[0], e[1] if on else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), (e[1] as Transform3D).origin - Vector3.UP * 60.0))


func on_hour() -> void:
	var h := Life.hour() if Life.active else 21.0
	for i in VENUES.size():
		var c := _fronts.get_instance_custom_data(i)
		c.g = float(CityPlan.is_open(CityPlan.venues["is_%d" % i].type, h))
		_fronts.set_instance_custom_data(i, c)


## Torre del viento: velas blancas que de noche cambian de color; abajo, el mirador.
func _tower() -> void:
	var b := MeshBuffer.new()
	var s := MeshBuffer.new()
	for k in 3:
		var a := TAU * k / 3.0
		for j in 11:
			var w := 9.0 * (1.0 - j / 11.5) + 1.0
			var y := 3.0 + j * 4.2
			var d := Vector3(cos(a + j * 0.10), 0, sin(a + j * 0.10))
			b.box(Transform3D(Basis(Vector3.UP, -a - j * 0.10), TOWER + d * w * 0.5 + Vector3.UP * y), Vector3(w, 4.3, 0.7), Expressway._c(4), true)
			b.box(Transform3D(Basis(Vector3.UP, -a - j * 0.10), TOWER + d * (w + 0.1) + Vector3.UP * y), Vector3(0.18, 4.2, 0.3), Expressway._c(5, 0.55, 1.0), true)
	for q: MeshBuffer in [b, s]:
		q.box(Transform3D(Basis.IDENTITY, TOWER + Vector3.UP * 0.7), Vector3(9, 1.4, 9), Expressway._c(10, 0, 0, 0.6))
	b.box(Transform3D(Basis.IDENTITY, TOWER + Vector3.UP * 52.0), Vector3(0.3, 8, 0.3), Expressway._c(4))
	b.box(Transform3D(Basis.IDENTITY, TOWER + Vector3.UP * 56.3), Vector3(0.8, 0.8, 0.8), Expressway._c(5, 0.0))
	via._put(b, 0.0, self, false)
	via._solid(s.faces())


func _poles() -> void:
	var post := MeshBuffer.new()
	post.box(Transform3D(Basis.IDENTITY, Vector3(0, 4.5, 0)), Vector3(0.18, 9.0, 0.18), Expressway._c(4))
	for s: float in [-1.0, 1.0]:
		post.box(Transform3D(Basis.IDENTITY, Vector3(s * 0.9, 8.95, 0)), Vector3(1.7, 0.10, 0.26), Expressway._c(4))
		post.box(Transform3D(Basis.IDENTITY, Vector3(s * 1.2, 8.88, 0)), Vector3(0.95, 0.05, 0.24), Expressway._c(5, 0.1), true)
	var xf: Array = []
	var body := StaticBody3D.new()
	add_child(body)
	for q: Array in POLES:
		var p := Vector3(q[0], Y, q[1])
		if _hole(p.x, p.z):
			continue
		xf.append(Transform3D(Basis.IDENTITY, p))
		lamps.append(p + Vector3.UP * 8.8)
		Models.box_shape(body, Vector3(0.3, 4, 0.3), Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.0))
	var n := Models.multi(Models.mesh_from({via.mat: post}), xf)
	n.visibility_range_end = 900.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	# Arboles y palmeras
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var by := {"palm_a": [], "broad_a": []}
	for r: Array in [[Rect2(1850, 549, 42, 52), 9, "broad_a"], [Rect2(1834, 749, 82, 42), 13, "broad_a"], [Rect2(2053, 604, 24, 38), 5, "palm_a"], [Rect2(2053, 699, 24, 38), 5, "palm_a"], [Rect2(2089, 629, 52, 12), 4, "palm_a"], [Rect2(2089, 700, 52, 12), 4, "palm_a"], [Rect2(1842, 662, 16, 16), 3, "palm_a"]]:
		for i in r[1]:
			var a: Rect2 = r[0]
			var p := Vector3(a.position.x + rng.randf() * a.size.x, Y + 0.1, a.position.y + rng.randf() * a.size.y)
			by[r[2]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.75, 1.1)), p))
	for k: String in by:
		if Warm.stop:
			return
		var t := Models.multi(Models.tree(k)[0], by[k])
		t.visibility_range_end = 320.0
		add_child(t)
		var far := Models.multi(Models.tree(k)[1], by[k])
		far.visibility_range_begin = 320.0
		far.visibility_range_end = 900.0
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(far)


## Autos estacionados: los del parador y los tuneados del encuentro nocturno.
var _meet: Array = []
func _life() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var by := {}
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var ids := ["aurora_sedan", "nimbo_hatch", "kodiak_suv", "centella_coupe", "aurora_wagon", "volta_ev", "nido_van", "brisa_hatch"]
	for e: Array in [[584.0, 9, 0.0], [616.0, 8, PI], [720.0, 12, 0.0], [725.4, 12, PI], [752.0, 9, 0.0]]:
		var used := {}
		for i in e[1]:
			var k := rng.randi() % 38
			if used.has(k) or used.has(k - 1) and rng.randf() < 0.4:
				continue
			used[k] = true
			var id: String = ids[rng.randi() % ids.size()] if e[0] < 700.0 or rng.randf() < 0.35 else "centella_coupe"
			id = TrafficKit.comun(id)
			var i2 := TrafficKit.info(id)
			var xf := Transform3D(Basis(Vector3.UP, e[2]), Vector3(1705.4 + k * 2.8, Y, e[0] + 2.6))
			if not by.has(id):
				by[id] = [[], []]
			by[id][0].append(xf)
			by[id][1].append(TrafficKit.paint(rng.randi()))
			Models.box_shape(body, Vector3(i2.W, float(i2.H), i2.L), Transform3D(xf.basis, xf.origin + Vector3.UP * float(i2.H) * 0.5))
	for id: String in by:
		if Warm.stop:
			return
		var n := Models.multi(TrafficKit.mesh(id), by[id][0], by[id][1])
		n.visibility_range_end = 260.0
		add_child(n)


func fixtures(w: OpenWorld) -> void:
	if w == null:
		return
	town.fixtures(w)
	w.add_fixture(Vector3(1764, Y + 6.2, FRONT_Z - 1.2), "Contemplar la bahía", "view", {}, 6.0)
	w.add_fixture(TOWER + Vector3(-7.0, 1.0, 0), "Contemplar la bahía", "view", {}, 7.0)
	for i in 4:
		w.add_fixture(Vector3(1740 + i * 16, Y + 1.1, FRONT_Z + 0.9), ShibActs.VEND[i % ShibActs.VEND.size()][0], "vend_jp", {"k": i % ShibActs.VEND.size()}, 1.3)
	w.add_fixture(Vector3(1760, Y + 1.0, 738), "Encuentro de autos", "meet", {}, 16.0)
	var vend: Array = []
	for i in 4:
		vend.append(Transform3D(Basis(Vector3.UP, 0.0), Vector3(1740 + i * 16, Y + 0.13, FRONT_Z + 0.35)))
	var n := Models.multi(Models.furn("jp_expendedora1"), vend)
	n.visibility_range_end = 120.0
	add_child(n)

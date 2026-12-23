class_name ShibKit
extends RefCounted
## Piezas propias del barrio que se arman por codigo: semaforos japoneses, cables, via elevada, tren y frentes de los locales.

static var _cache: Dictionary = {}


static func _shader(id: String) -> ShaderMaterial:
	if not _cache.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % id)
		_cache[id] = m
	return _cache[id]


static func signal_material() -> ShaderMaterial: return _shader("shib_signal")


static func _done(b: MeshBuffer, m: Material) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	am.surface_set_material(0, m)
	return am


# --------------------------------------------------------------- semaforos

const ARM_Y := 5.55

## Cabezal horizontal de tres luces (verde del lado del cordon). Marco: los autos avanzan hacia -Z y el poste queda a su izquierda.
static func signal_mesh(wide: bool) -> ArrayMesh:
	var key := "sig%d" % int(wide)
	if _cache.has(key):
		return _cache[key]
	var b := MeshBuffer.new()
	var bx := func(c: Vector3, s: Vector3, k: int) -> void: b.box(Transform3D(Basis.IDENTITY, c), s, SignalKit._c(k), true)
	SignalKit._tube(b, Vector3.ZERO, Vector3(0, ARM_Y + 0.5, 0), 0.11, 0.085, 0)
	SignalKit._tube(b, Vector3.ZERO, Vector3(0, 0.28, 0), 0.17, 0.13, 0)
	var heads: Array = [4.1, 7.5] if wide else [3.6]
	var tip: float = heads[-1] + 0.7
	SignalKit._tube(b, Vector3(0, ARM_Y + 0.25, 0), Vector3(tip, ARM_Y + 0.42, 0), 0.06, 0.04, 0)
	SignalKit._tube(b, Vector3(0, ARM_Y - 0.75, 0), Vector3(1.7, ARM_Y + 0.27, 0), 0.03, 0.03, 0, 5)
	for x: float in heads:
		bx.call(Vector3(x, ARM_Y + 0.2, 0), Vector3(0.07, 0.34, 0.10), 0)
		bx.call(Vector3(x, ARM_Y, 0.03), Vector3(1.24, 0.42, 0.13), 1)
		for q in 3:
			var c := Vector3(x + (q - 1) * 0.38, ARM_Y, 0.10)
			SignalKit._face(b, c, Vector3.BACK, Vector2(0.32, 0.32), 4 - q)
			bx.call(c + Vector3(0, 0.175, 0.10), Vector3(0.34, 0.018, 0.21), 1)      # visera
	_cache[key] = _done(b, signal_material())
	return _cache[key]


## Poste de peatones: figura roja y verde y barra con el tiempo que queda.
static func walk_mesh() -> ArrayMesh:
	if _cache.has("walk"):
		return _cache.walk
	var b := MeshBuffer.new()
	var bx := func(c: Vector3, s: Vector3, k: int) -> void: b.box(Transform3D(Basis.IDENTITY, c), s, SignalKit._c(k), true)
	SignalKit._tube(b, Vector3.ZERO, Vector3(0, 3.1, 0), 0.055, 0.05, 0)
	bx.call(Vector3(0, 2.68, 0.13), Vector3(0.40, 0.86, 0.15), 1)
	SignalKit._face(b, Vector3(0.03, 2.88, 0.208), Vector3.BACK, Vector2(0.30, 0.34), 5)
	SignalKit._face(b, Vector3(0.03, 2.48, 0.208), Vector3.BACK, Vector2(0.30, 0.34), 6)
	SignalKit._face(b, Vector3(-0.16, 2.68, 0.208), Vector3.BACK, Vector2(0.045, 0.74), 7)
	bx.call(Vector3(0, 1.05, 0.09), Vector3(0.15, 0.24, 0.09), 1)
	_cache["walk"] = _done(b, signal_material())
	return _cache.walk


# --------------------------------------------------------------- cables

static func wires(poles: PackedVector3Array, pairs: Array) -> ArrayMesh:
	var b := MeshBuffer.new()
	for w: Array in pairs:
		var a := poles[int(w[0])]
		var z := poles[int(w[1])]
		var l := a.distance_to(z)
		var side := Vector3(z.z - a.z, 0, a.x - z.x).normalized()
		for e: Array in [[8.9, 0.45, 0.022], [8.9, -0.45, 0.022], [7.7, 0.12, 0.03]]:
			var pa := a + Vector3(0, e[0], 0) + side * float(e[1])
			var pz := z + Vector3(0, e[0], 0) + side * float(e[1])
			var n := maxi(4, int(l / 5.0))
			var first := b.v.size()
			for i in n + 1:
				var t := float(i) / n
				var q := pa.lerp(pz, t) - Vector3(0, l * float(e[2]) * 4.0 * t * (1.0 - t), 0)
				var dir := (pz - pa - Vector3(0, l * float(e[2]) * 4.0 * (1.0 - 2.0 * t), 0)).normalized()
				b.vert(q, dir, Vector2.ZERO, Color.WHITE, Vector2(-1, 0))
				b.vert(q, dir, Vector2.ZERO, Color.WHITE, Vector2(1, 0))
			for i in n:
				var o := first + i * 2
				b.quad(o, o + 1, o + 3, o + 2)
	return _done(b, _shader("shib_wire"))


# --------------------------------------------------------------- tren

const TRACK := [[130.0, 78.0, 7.1], [60.0, 71.5, 7.1], [0.0, 70.0, 7.1], [-60.0, 70.3, 7.0], [-140.0, 74.0, 6.6], [-220.0, 79.5, 6.4], [-290.0, 83.6, 6.3], [-360.0, 88.0, 6.4], [-430.0, 93.0, 6.8], [-520.0, 99.0, 7.0], [-900.0, 124.0, 7.0]]

## Eje de la via (local): curva suave por los puntos medidos, cada diez metros de sur a norte.
static func track() -> PackedVector3Array:
	if _cache.has("track"):
		return _cache.track
	var c := Curve3D.new()
	for i in TRACK.size():
		var p := Vector3(TRACK[i][1], TRACK[i][2], TRACK[i][0])
		var a: Array = TRACK[maxi(i - 1, 0)]
		var z: Array = TRACK[mini(i + 1, TRACK.size() - 1)]
		var t := (Vector3(z[1], z[2], z[0]) - Vector3(a[1], a[2], a[0])).normalized()
		var la := absf(float(TRACK[i][0]) - float(a[0])) * 0.33
		var lz := absf(float(TRACK[i][0]) - float(z[0])) * 0.33
		c.add_point(p, -t * la, t * lz)
	c.bake_interval = 10.0
	_cache["track"] = c.tessellate_even_length(6, 10.0)
	return _cache.track


## Losa con balasto, rieles, parapetos y columnas de catenaria sobre el viaducto. De `z0` hacia el norte.
static func viaduct(z0: float, z1: float) -> ArrayMesh:
	var pts := track()
	var con := MeshBuffer.new()
	var steel := MeshBuffer.new()
	var u := 0.0
	var last := Vector3.INF
	var prev: Array = []
	for i in range(1, pts.size() - 1):
		var p := pts[i]
		if p.z > z0 or p.z < z1:
			continue
		var f := (pts[i + 1] - pts[i - 1])
		f.y = 0
		f = f.normalized()
		var r := Vector3(-f.z, 0, f.x)
		if last != Vector3.INF:
			u += p.distance_to(last)
		last = p
		# Corte: parapeto, balasto, parapeto; por fuera baja hasta el tablero real
		var cut := []
		for q: Array in [[-5.1, -4.6], [-5.1, 0.75], [-4.85, 0.75], [-4.85, -0.35], [4.85, -0.35], [4.85, 0.75], [5.1, 0.75], [5.1, -4.6]]:
			cut.append(p + r * float(q[0]) + Vector3(0, q[1], 0))
		if not prev.is_empty():
			for k in cut.size() - 1:
				var tone := 0.17 if k == 3 else 0.42
				con.quad_pts(prev[1][k], prev[1][k + 1], cut[k + 1], cut[k], Vector2(prev[1][k].distance_to(prev[1][k + 1]), 10.0), Color(tone, tone, tone * 1.02))
			for x: float in [-3.0, -1.55, 1.55, 3.0]:
				var a: Vector3 = prev[0] + prev[2] * x + Vector3(0, -0.22, 0)
				var z: Vector3 = p + r * x + Vector3(0, -0.22, 0)
				steel.box(Transform3D(Basis.looking_at((z - a).normalized()), (a + z) * 0.5), Vector3(0.07, 0.16, a.distance_to(z)), Color(0.35, 0.33, 0.31))
		if i % 4 == 0:
			var up := Vector3.UP
			for s in [-1.0, 1.0]:
				steel.box(Transform3D(Basis(r, up, -f), p + r * 4.7 * s + up * 3.3), Vector3(0.22, 7.2, 0.22), Color(0.22, 0.24, 0.25))
			steel.box(Transform3D(Basis(r, up, -f), p + up * 6.4), Vector3(9.4, 0.3, 0.18), Color(0.22, 0.24, 0.25))
		prev = [p, cut, r]
	return Models.mesh_from({WorldMaterials.get_role("matte"): con, WorldMaterials.get_role("metal"): steel})


const CAR_L := 20.0
const CARS := 8

## Un coche: puntas = tiene cabina adelante (-Z).
static func train_car(head: bool) -> ArrayMesh:
	var key := "car%d" % int(head)
	if _cache.has(key):
		return _cache[key]
	var b := MeshBuffer.new()
	var hw := 1.45
	var hl := CAR_L * 0.5 - 0.25
	var c := func(k: int) -> Color: return SignalKit._c(k)
	var side := func(s: float, z0: float, z1: float, y0: float, y1: float, k: int, out := 0.0) -> void:
		var x := s * (hw + out)
		var a := Vector3(x, y0, z0)
		var d := Vector3(x, y0, z1)
		if s > 0.0:
			var w := a
			a = d
			d = w
		var up := Vector3(0, y1 - y0, 0)
		var n := Vector3(s, 0, 0)
		var i := b.vert(a, n, Vector2(a.z + 20.0, y0), c.call(k))
		b.vert(d, n, Vector2(d.z + 20.0, y0), c.call(k))
		b.vert(d + up, n, Vector2(d.z + 20.0, y1), c.call(k))
		b.vert(a + up, n, Vector2(a.z + 20.0, y1), c.call(k))
		b.quad(i, i + 1, i + 2, i + 3)
	for s: float in [-1.0, 1.0]:
		side.call(s, -hl, hl, 0.35, 3.05, 0)
		for d in 4:
			var z := -7.2 + d * 4.8
			side.call(s, z - 0.65, z + 0.65, 1.15, 2.4, 2, 0.012)
			for q: float in [-0.65, 0.0, 0.65]:
				side.call(s, z + q - 0.02, z + q + 0.02, 0.45, 2.5, 3, 0.02)
			if d < 3:
				side.call(s, z + 1.1, z + 3.7, 1.25, 2.4, 1, 0.012)
	var bx := func(o: Vector3, sz: Vector3, k: int) -> void: b.box(Transform3D(Basis.IDENTITY, o), sz, c.call(k), true)
	bx.call(Vector3(0, 3.13, 0), Vector3(2.7, 0.2, hl * 2.0), 3)
	bx.call(Vector3(0, 3.3, 3.0), Vector3(1.7, 0.3, 3.4), 3)
	bx.call(Vector3(0, 3.3, -4.0), Vector3(1.7, 0.3, 3.4), 3)
	for z: float in [-6.6, 6.6]:
		bx.call(Vector3(0, 0.15, z), Vector3(2.3, 0.6, 3.0), 3)
	bx.call(Vector3(0, 0.22, 0), Vector3(2.4, 0.5, 7.0), 3)
	b.quad_pts(Vector3(-hw, 0.35, hl), Vector3(hw, 0.35, hl), Vector3(hw, 3.05, hl), Vector3(-hw, 3.05, hl), Vector2.ONE, c.call(3))
	b.quad_pts(Vector3(hw, 0.35, -hl), Vector3(-hw, 0.35, -hl), Vector3(-hw, 3.05, -hl), Vector3(hw, 3.05, -hl), Vector2.ONE, c.call(0 if head else 3))
	if head:
		var z := -hl - 0.01
		b.quad_pts(Vector3(1.25, 1.35, z), Vector3(-1.25, 1.35, z), Vector3(-1.25, 2.6, z), Vector3(1.25, 2.6, z), Vector2(2.5, 1.0), c.call(1))
		for x: float in [-1.0, 1.0]:
			SignalKit._face(b, Vector3(x, 0.85, z - 0.01), Vector3.FORWARD, Vector2(0.3, 0.2), 4)
		b.quad_pts(Vector3(0.6, 2.68, z - 0.01), Vector3(-0.6, 2.68, z - 0.01), Vector3(-0.6, 2.95, z - 0.01), Vector3(0.6, 2.95, z - 0.01), Vector2.ONE, c.call(5))
	_cache[key] = _done(b, _shader("shib_train"))
	return _cache[key]


# --------------------------------------------------------------- frentes

const SIGHT := {"convenience": 0, "supermarket": 0, "cienyen": 0, "zakka": 13, "donki": 0, "cafe": 1, "clothes": 2, "discos": 4, "libros": 4, "manga": 4, "mangacafe": 4, "pharmacy": 5, "ramen": 6, "izakaya": 6, "electronics": 7, "arcade": 7,
	"dulces": 8, "flores": 9, "barber": 10, "anime": 12, "gacha": 12, "restaurant": 14, "fastfood": 14, "sushi": 14, "bar": 14, "realty": 15, "bank": 15, "lobby": 15, "hotel": 15, "koban": 15, "furniture": 13, "petshop": 12, "gym": 10}
const SIGHT_T := {"zapatillas": 3, "gal": 11, "urbano": 11, "kawaii": 11, "cosplay": 11, "kimono": 2, "panaderia": 8, "donas": 8, "joyas": 13, "lentes": 13, "cosmetica": 5, "libros": 4, "manga": 4, "pachinko": 7, "vr": 7, "cine": 7, "karaoke": 7, "club": 7, "livehouse": 7, "barra": 14}


static func sight(v: Dictionary) -> float:
	return float(SIGHT_T.get(v.get("raw", {}).get("tema", ""), SIGHT.get(v.type, 2)))


static func front_mesh() -> ArrayMesh:
	if _cache.has("front"):
		return _cache.front
	var b := MeshBuffer.new()
	b.quad_pts(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0))
	var m := _shader("shib_front")
	m.set_shader_parameter("shop_tex", load("res://assets/textures/vidrieras.webp"))
	_cache["front"] = _done(b, m)
	return _cache.front

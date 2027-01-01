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

static func wires(poles: PackedVector3Array, pairs: Array, bajadas: Array = [], base := Vector3.INF) -> ArrayMesh:
	var b := MeshBuffer.new()
	for w: Array in bajadas:      # del poste a la casa: dos cables flojos desde alturas distintas
		var a := poles[int(w[0])]
		var z := Vector3(w[1], w[2], w[3])
		_cable(b, a + Vector3(0, 7.55, 0), z, 0.05)
		if base.is_finite(): Cables.anota(a + base + Vector3(0, 7.55, 0), z + base, 0.05, 7.55)
		_cable(b, a + Vector3(0, 6.35, 0), z - Vector3(0, 0.35, 0), 0.07)
	for w: Array in pairs:
		var a := poles[int(w[0])]
		var z := poles[int(w[1])]
		var side := Vector3(z.z - a.z, 0, a.x - z.x).normalized()
		for e: Array in [[8.9, 0.45, 0.022], [8.9, -0.45, 0.022], [8.35, 0.7, 0.026], [8.35, -0.7, 0.024], [7.7, 0.12, 0.03], [6.9, -0.14, 0.034], [6.2, 0.16, 0.030]]:
			_cable(b, a + Vector3(0, e[0], 0) + side * float(e[1]), z + Vector3(0, e[0], 0) + side * float(e[1]), float(e[2]))
			if base.is_finite() and e[0] != 8.35: Cables.anota(a + base + Vector3(0, e[0], 0) + side * float(e[1]), z + base + Vector3(0, e[0], 0) + side * float(e[1]), float(e[2]), e[0])
	return _done(b, _shader("shib_wire"))


## Un cable colgado entre dos puntos; `cae` = cuanto se hunde en el medio por metro de largo.
static func _cable(b: MeshBuffer, pa: Vector3, pz: Vector3, cae: float) -> void:
	var l := pa.distance_to(pz)
	var n := maxi(4, int(l / 5.0))
	var first := b.v.size()
	for i in n + 1:
		var t := float(i) / n
		var q := pa.lerp(pz, t) - Vector3(0, l * cae * 4.0 * t * (1.0 - t), 0)
		var dir := (pz - pa - Vector3(0, l * cae * 4.0 * (1.0 - 2.0 * t), 0)).normalized()
		b.vert(q, dir, Vector2(t, l), Color.WHITE, Vector2(-1, 0))
		b.vert(q, dir, Vector2(t, l), Color.WHITE, Vector2(1, 0))
	for i in n:
		var o := first + i * 2
		b.quad(o, o + 1, o + 3, o + 2)


# --------------------------------------------------------------- tren

## Eje de una via (local): curva suave por los puntos medidos [z, x, altura del riel], cada diez metros.
static func track(p: Array) -> PackedVector3Array:
	var c := Curve3D.new()
	var at := func(i: int) -> Vector3: return Vector3(p[i][1], p[i][2], p[i][0])
	for i in p.size():
		var a: Vector3 = at.call(maxi(i - 1, 0))
		var o: Vector3 = at.call(i)
		var z: Vector3 = at.call(mini(i + 1, p.size() - 1))
		var t := (z - a).normalized()
		c.add_point(o, -t * o.distance_to(a) * 0.33, t * o.distance_to(z) * 0.33)
	c.bake_interval = 10.0
	return c.tessellate_even_length(6, 10.0)


## Losa con balasto, rieles, parapetos y columnas de catenaria sobre el viaducto, del punto `from` al `to`. `deep`: cuanto baja el costado; `stop`: puntos (del x al y) y lado del anden, que va sin columnas;
## con `slab` se cierra por abajo, para donde no hay un tablero real.
static func viaduct(pts: PackedVector3Array, from: int, to: int, deep := 4.6, slab := false, stop := Vector3.ZERO, hierro := PackedByteArray()) -> ArrayMesh:
	var con := MeshBuffer.new()
	var steel := MeshBuffer.new()
	var u := 0.0
	var last := Vector3.INF
	var prev: Array = []
	var side: Array = [[-5.1, -deep], [-5.1, 0.75], [-4.85, 0.75], [-4.85, -0.35], [4.85, -0.35], [4.85, 0.75], [5.1, 0.75], [5.1, -deep]]
	if slab:
		side.append([-5.1, -deep])
	for i in range(maxi(from, 1), mini(to + 1, pts.size() - 1)):
		var p := pts[i]
		var f := (pts[i + 1] - pts[i - 1])
		f.y = 0
		f = f.normalized()
		var r := Vector3(-f.z, 0, f.x)
		if last != Vector3.INF:
			u += p.distance_to(last)
		last = p
		# Corte: parapeto, balasto, parapeto; por fuera baja hasta el tablero real
		var cut := []
		for q: Array in side:
			cut.append(p + r * float(q[0]) + Vector3(0, q[1], 0))
		if not prev.is_empty():
			var verde := hierro.size() > i and hierro[i] == 1
			for k in cut.size() - 1:
				var tone := 0.10 if k == 3 else 0.24
				var tint := Color(tone, tone, tone * 1.02)
				if verde and k != 3:
					tint = Color(0.055, 0.21, 0.13)
				(steel if verde else con).quad_pts(prev[1][k], prev[1][k + 1], cut[k + 1], cut[k], Vector2(prev[1][k].distance_to(prev[1][k + 1]), 10.0), tint)
			if verde:      # puente de vigas de hierro remachado, como el que cruza la avenida de Akihabara
				for s: float in [-1.0, 1.0]:
					for m in 6:
						var c: Vector3 = (prev[0] as Vector3).lerp(p, (m + 0.5) / 6.0) + r * 5.2 * s
						steel.box(Transform3D(Basis(r, Vector3.UP, -f), c + Vector3(0, (0.75 - deep) * 0.5, 0)), Vector3(0.2, deep + 0.75, 0.16), Color(0.075, 0.27, 0.17))
					for y: float in [0.7, -deep + 0.1]:
						var a: Vector3 = prev[0] + prev[2] * 5.25 * s + Vector3(0, y, 0)
						var z: Vector3 = p + r * 5.25 * s + Vector3(0, y, 0)
						steel.box(Transform3D(Basis.looking_at((z - a).normalized()), (a + z) * 0.5), Vector3(0.42, 0.2, a.distance_to(z)), Color(0.085, 0.3, 0.19))
			for x: float in [-3.0, -1.55, 1.55, 3.0]:
				var a: Vector3 = prev[0] + prev[2] * x + Vector3(0, -0.22, 0)
				var z: Vector3 = p + r * x + Vector3(0, -0.22, 0)
				steel.box(Transform3D(Basis.looking_at((z - a).normalized()), (a + z) * 0.5), Vector3(0.07, 0.16, a.distance_to(z)), Color(0.35, 0.33, 0.31))
		if i % 4 == 0:
			var up := Vector3.UP
			for s in [-1.0, 1.0]:
				if s == stop.z and i >= stop.x and i <= stop.y:      # ahi esta el anden
					continue
				steel.box(Transform3D(Basis(r, up, -f), p + r * 4.7 * s + up * 3.3), Vector3(0.22, 7.2, 0.22), Color(0.22, 0.24, 0.25))
			steel.box(Transform3D(Basis(r, up, -f), p + up * 6.4), Vector3(9.4, 0.3, 0.18), Color(0.22, 0.24, 0.25))
		prev = [p, cut, r]
	return Models.mesh_from({WorldMaterials.get_role("matte"): con, WorldMaterials.get_role("metal"): steel})


const CAR_L := 20.0            ## largo de un coche del tren (Models.train)
const CARS := 5


# --------------------------------------------------------------- frentes

const SIGHT := {"convenience": 0, "supermarket": 30, "cienyen": 24, "zakka": 15, "donki": 30, "cafe": 2, "clothes": 6, "discos": 12, "libros": 12, "manga": 4, "mangacafe": 4, "pharmacy": 5, "ramen": 1, "izakaya": 7, "electronics": 19, "arcade": 23,
	"dulces": 8, "flores": 3, "barber": 9, "anime": 4, "gacha": 17, "restaurant": 31, "fastfood": 16, "sushi": 10, "bar": 28, "realty": 22, "bank": 22, "lobby": 22, "hotel": 22, "koban": 22, "furniture": 25, "petshop": 18, "gym": 9, "purikura": 23}
const SIGHT_T := {"zapatillas": 13, "gal": 6, "urbano": 6, "kawaii": 6, "cosplay": 6, "kimono": 27, "panaderia": 8, "donas": 8, "wagashi": 14, "dagashi": 14, "sake": 24, "manos": 25, "recuerdos": 15, "matcha": 20, "helados": 29, "taiyaki": 29, "crepes": 29,
	"tempura": 21, "karaage": 21, "curry": 26, "gyudon": 26, "soba": 16, "udon": 16, "okonomi": 31, "takoyaki": 31, "taberna": 28, "yokocho": 28, "figuras": 11, "monstruos": 11, "cartas": 11, "joyas": 19, "lentes": 19, "camara": 19, "cosmetica": 5, "libros": 12, "manga": 4,
	"pachinko": 23, "vr": 23, "garras": 23, "ritmo": 23, "cine": 23, "karaoke": 28, "club": 28, "livehouse": 28, "depachika": 30, "chuka": 1}


static func sight(v: Dictionary) -> float:
	return float(SIGHT_T.get(v.get("raw", {}).get("tema", ""), SIGHT.get(v.type, 2)))


static func front_mesh() -> ArrayMesh:
	if _cache.has("front"):
		return _cache.front
	var b := MeshBuffer.new()
	b.quad_pts(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0))
	var m := _shader("shib_front")
	m.set_shader_parameter("shop_tex", load(Estilo.vitrinas()))
	_cache["front"] = _done(b, m)
	return _cache.front

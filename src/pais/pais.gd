class_name Pais
extends RefCounted
## El relieve del pais que une todas las ciudades y pueblos: Japon a escala, con sus sierras, costas y rutas (tools/pais/hornear.py).
## Solo datos y cuentas, sin nodos: sirve desde cualquier hilo. Norte = -z.

const DIR := "res://assets/pais/"
const MAR := -1.6
const NEON := Rect2(-2560, -2048, 5120, 4608)      ## el mar y la isla de Ciudad Neon: ahi mandan Outskirts y la autopista
const ANCHO := 4.6                                ## medio ancho de la calzada
const PASO := 16.0

static var nx := 0
static var nz := 0
static var x0 := 0.0
static var z0 := 0.0
static var alto: PackedByteArray
static var bio: PackedByteArray
static var niv: PackedByteArray
static var placas: Dictionary = {}                ## lugar -> {id, r: Rect2, n, s, o, e: alturas del borde cada 8 m, ciudad}
static var datos: Dictionary = {}                 ## pais.json, sin los puntos
static var pts: PackedVector3Array                ## puntos de todas las rutas
static var sig: PackedByteArray                   ## 1 = el punto se une con el siguiente
static var pte: PackedByteArray                   ## 1 = va sobre un puente
static var med: PackedFloat32Array                ## medio ancho de la calzada en cada punto (al salir de un lugar, el de su calle)
static var ver: PackedFloat32Array                ## ancho de la vereda, que se va afinando hasta la ruta
static var ciu: PackedFloat32Array                ## 1 = pintada como la calle de la que sale, 0 = ruta
static var via: PackedFloat32Array                ## ancho que tenia esa calle en el lugar: de ahi salen sus carriles
static var pin: PackedFloat32Array                ## 0 = sin rayas (en los cruces)
static var cruces: Dictionary = {}                ## nodo donde se juntan tres o mas -> puntos de sus brazos
static var largo: PackedFloat32Array              ## metros desde el comienzo de su tramo
static var tramos: Array = []                     ## {a, b, n, i0, i1}
static var nodos: Array = []                      ## [x, y, z, "lugar/salida"]
static var _pc: Dictionary = {}                   ## placas por baldosas de 512 m
static var _rc: Dictionary = {}                   ## segmentos de ruta por baldosas de 32 m
static var sitios: Array = []                    ## lugares famosos sueltos (tools/pais/sitios.py)
static var _sc: Dictionary = {}                   ## lo que ocupan, por baldosas de 32 m: Vector3(x, z, radio)
static var _flores: Array = []                    ## [x, z, radio, tipo]
static var ar: PackedFloat32Array                 ## arroyos y rios (tools/pais/arroyos.py): x, z, nivel del agua, ancho, un punto cada 7 m
static var ar_sig: PackedByteArray                ## 1 = el punto sigue en el siguiente
static var pantanos: Array = []                   ## [x, z, radio, nivel, semilla]
static var _ac: Dictionary = {}                   ## arroyos por baldosas de 32 m
static var _pa: Dictionary = {}                   ## pantanos por baldosas de 32 m
static var _ondas: FastNoiseLite
static var _ok := false
const ASOMA := 3.0
const ASOMA_M := 60.0
static var _asoma: Dictionary = {}                ## lugar -> que terreno de afuera ocupan sus edificios, un bit cada ASOMA metros (tools/pais/asomados.gd)
static var _lock := Mutex.new()


static func ensure() -> void:
	if _ok:
		return
	_lock.lock()
	if not _ok:
		_leer()
		_ok = true
	_lock.unlock()


static func _leer() -> void:
	alto = FileAccess.get_file_as_bytes(DIR + "alto.bin")
	bio = FileAccess.get_file_as_bytes(DIR + "bioma.bin")
	niv = FileAccess.get_file_as_bytes(DIR + "nivel.bin")
	datos = JSON.parse_string(FileAccess.get_file_as_string(DIR + "pais.json"))
	if FileAccess.file_exists(DIR + "asomados.bin"):
		_asoma = FileAccess.open(DIR + "asomados.bin", FileAccess.READ).get_var()
	nx = int(datos.nx)
	nz = int(datos.nz)
	x0 = datos.x
	z0 = datos.z
	for k: String in datos.lugares:
		var l: Dictionary = datos.lugares[k]
		var r := Rect2(l.rect[0], l.rect[1], l.rect[2] - l.rect[0], l.rect[3] - l.rect[1])
		var p := {"id": k, "r": r, "ciudad": l.ciudad > 0}
		for s: String in l.lados:
			var hs := PackedFloat32Array(l.lados[s][0])
			var ag := PackedFloat32Array()      # nivel del agua del lugar en ese punto del borde (INF = tierra)
			ag.resize(hs.size())
			ag.fill(INF)
			for i in hs.size():
				if l.lados[s][1][i] != null:
					ag[i] = l.lados[s][1][i]
					hs[i] = minf(hs[i], ag[i] - 1.4)      # el lago o el mar sigue afuera: el suelo no sube a la altura de la calle
			p[s] = hs
			p["agua_" + s] = ag
		placas[k] = p
		var g := r.grow(60.0)
		for j in range(floori(g.position.y / 512.0), floori(g.end.y / 512.0) + 1):
			for i in range(floori(g.position.x / 512.0), floori(g.end.x / 512.0) + 1):
				if not _pc.has(Vector2i(i, j)):
					_pc[Vector2i(i, j)] = []
				_pc[Vector2i(i, j)].append(p)
	nodos = datos.nodos
	for t: Dictionary in datos.tramos:
		var i0 := pts.size()
		var n: int = t.p.size() / 3
		var u := 0.0
		for i in n:
			var q := Vector3(t.p[i * 3], t.p[i * 3 + 1], t.p[i * 3 + 2])
			if i > 0:
				u += q.distance_to(pts[pts.size() - 1])
			pts.append(q)
			largo.append(u)
			sig.append(1 if i < n - 1 else 0)
			pte.append(1 if t.ag[i] == "1" else 0)
			med.append(t.h[i] if t.has("h") else ANCHO)
			ver.append(t.v[i] if t.has("v") else 0.0)
			ciu.append(t.c[i] if t.has("c") else 0.0)
			pin.append(1.0)
			via.append(0.0 if not t.has("c") or t.c[i] <= 0.0 else 2.0 * float(t.h[0] if t.c[0] > 0.9 and (i < n / 2 or t.c[-1] < 0.9) else t.h[-1]))
		tramos.append({"a": int(t.a), "b": int(t.b), "n": t.n, "i0": i0, "i1": i0 + n - 1})
	_cruces()
	_leer_sitios()
	Paradores.leer()
	_leer_arroyos()
	_grafo()
	_ok = true
	_tunel = boca("boca")
	datos.erase("tramos")
	datos.erase("lugares")
	for i in pts.size():
		if sig[i] == 0:
			continue
		var a := pts[i].min(pts[i + 1])
		var b := pts[i].max(pts[i + 1])
		var m := 26.0 + maxf(med[i], med[i + 1]) + maxf(ver[i], ver[i + 1]) - ANCHO
		for j in range(floori((a.z - m) / 32.0), floori((b.z + m) / 32.0) + 1):
			for k in range(floori((a.x - m) / 32.0), floori((b.x + m) / 32.0) + 1):
				var c := Vector2i(k, j)
				if not _rc.has(c):
					_rc[c] = PackedInt32Array()
				_rc[c].append(i)


## Donde se juntan tres rutas o mas no hay rayas y las esquinas van recortadas.
static func _cruces() -> void:
	var l := {}
	for t: Dictionary in tramos:
		for q: Array in [[t.a, t.i0, 1], [t.b, t.i1, -1]]:
			if not l.has(q[0]):
				l[q[0]] = []
			l[q[0]].append([int(q[1]), int(q[2]), t])
	for n: int in l:
		if l[n].size() < 3:
			continue
		cruces[n] = l[n]
		for q: Array in l[n]:
			var i: int = q[0]
			while i >= q[2].i0 and i <= q[2].i1 and pts[i].distance_to(pts[q[0]]) < 11.0:
				pin[i] = 0.0
				i += q[1]


# ---------------------------------------------------------------- arroyos y pantanos

static func _leer_arroyos() -> void:
	if not FileAccess.file_exists(DIR + "arroyos.bin"):
		return
	var b := FileAccess.get_file_as_bytes(DIR + "arroyos.bin")
	var n := b.decode_u32(0)
	var c: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	ar = b.slice(4 + n).to_float32_array()
	ar_sig.resize(ar.size() / 4)
	ar_sig.fill(1)
	for a: Array in c.arroyos:
		ar_sig[int(a[0]) + int(a[1]) - 1] = 0
	for i: float in c.puentes:      # donde un rio corta la ruta, la ruta va sobre un puente
		pte[int(i)] = 1
	pantanos = c.pantanos
	_ondas = FastNoiseLite.new()
	_ondas.frequency = 0.055
	_ondas.fractal_octaves = 2
	for i in ar_sig.size():
		if ar_sig[i] == 1:
			var m := 22.0 + ar[i * 4 + 3] * 0.5
			for j in range(floori((minf(ar[i * 4 + 1], ar[i * 4 + 5]) - m) / 32.0), floori((maxf(ar[i * 4 + 1], ar[i * 4 + 5]) + m) / 32.0) + 1):
				for k in range(floori((minf(ar[i * 4], ar[i * 4 + 4]) - m) / 32.0), floori((maxf(ar[i * 4], ar[i * 4 + 4]) + m) / 32.0) + 1):
					if not _ac.has(Vector2i(k, j)):
						_ac[Vector2i(k, j)] = PackedInt32Array()
					_ac[Vector2i(k, j)].append(i)
	for i in pantanos.size():
		var q: Array = pantanos[i]
		var m: float = q[2] + 24.0
		for j in range(floori((q[1] - m) / 32.0), floori((q[1] + m) / 32.0) + 1):
			for k in range(floori((q[0] - m) / 32.0), floori((q[0] + m) / 32.0) + 1):
				_pa[Vector2i(k, j)] = i


## Arroyo mas cercano: x = metros hasta el medio (INF si no hay a menos de ~22 m), y = nivel del agua, z = ancho, w = punto.
static func arroyo(x: float, z: float) -> Vector4:
	var o := Vector4(INF, 0, 0, -1)
	var l: Variant = _ac.get(Vector2i(floori(x / 32.0), floori(z / 32.0)))
	if l == null:
		return o
	var mejor := INF
	for i: int in l:
		var a := i * 4
		var dx := ar[a + 4] - ar[a]
		var dz := ar[a + 5] - ar[a + 1]
		var t := clampf(((x - ar[a]) * dx + (z - ar[a + 1]) * dz) / maxf(dx * dx + dz * dz, 0.01), 0.0, 1.0)
		var d := Vector2(x - ar[a] - dx * t, z - ar[a + 1] - dz * t).length()
		var w := lerpf(ar[a + 3], ar[a + 7], t)
		if d - w * 0.5 < mejor:
			mejor = d - w * 0.5
			o = Vector4(d, lerpf(ar[a + 2], ar[a + 6], t), w, i)
	return o


## Pantano o laguna: x = metros hasta la orilla (negativo adentro, INF si no hay), y = nivel del agua, z = cual.
static func pantano(x: float, z: float) -> Vector3:
	var i: int = _pa.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), -1)
	if i < 0:
		return Vector3(INF, 0, -1)
	var q: Array = pantanos[i]
	var v := Vector2(x - q[0], z - q[1])
	var a := v.angle()
	var s: float = q[4]
	return Vector3(v.length() - float(q[2]) * (0.80 + 0.12 * sin(a * 2.0 + s) + 0.08 * sin(a * 5.0 + s * 2.3)), q[3], i)


## Metros de agua dulce sobre el suelo en ese punto (0 en seco): para chapotear, no para nadar.
static func mojado(x: float, z: float) -> float:
	var a := arroyo(x, z)
	var o := 0.0
	if a.x < a.z * 0.5 + 2.5 and ruta(x, z).x > 9.0:
		o = a.y - height(x, z)
	var p := pantano(x, z)
	if p.x < 3.0:
		o = maxf(o, p.y - height(x, z))
	return maxf(o, 0.0)


## Falso adentro o en la orilla de un arroyo o un pantano.
static func seco(x: float, z: float, m := 3.0) -> bool:
	var a := arroyo(x, z)
	return a.x > a.z * 0.5 + m and pantano(x, z).x > m


## Suelo `h` con el cauce y las lagunas ya cavados. `r`: metros hasta la ruta, que nunca se toca.
static func _cavar(x: float, z: float, h: float, r: float) -> float:
	var p := pantano(x, z)
	if p.x < 20.0:
		var n := _ondas.get_noise_2d(x, z)
		var isla := smoothstep(0.08, 0.46, n)
		var fondo := p.y + lerpf(-0.55 + n * 0.25, 0.22, isla)
		var barranca := lerpf(maxf(h, p.y + 0.35), h, smoothstep(6.0, 20.0, p.x))
		h = lerpf(h, lerpf(fondo, barranca, smoothstep(-9.0, 5.0, p.x)), smoothstep(7.0, 13.0, r))
	var a := arroyo(x, z)
	if a.x < a.z * 0.5 + 14.0:
		var k := smoothstep(8.0, 12.5, r) * smoothstep(MAR + 0.1, MAR + 1.0, h) * (smoothstep(-6.0, 5.0, p.x) if p.x < 5.0 else 1.0)      # ni en la playa ni adentro de una laguna
		if k > 0.0:
			var m := a.z * 0.5
			var d := a.x + 0.45 * sin(x * 0.71 + z * 0.43) + 0.35 * sin(z * 0.93 - x * 0.37)
			var fondo := a.y + lerpf(-0.45 if a.z < 6.0 else -0.8, 0.38, smoothstep(m * 0.4, m + 1.6, d))
			var barranca := lerpf(maxf(h, a.y + 0.38), h, smoothstep(m + 7.0, m + 14.0, d))
			h = lerpf(h, lerpf(fondo, barranca, smoothstep(m + 1.2, m + 8.0, d)), k)
	return h


# ---------------------------------------------------------------- lugares

static func _leer_sitios() -> void:
	sitios = datos.get("sitios", [])
	for s: Dictionary in sitios:
		if s.hitos[0][0] == "aeropuerto":
			_aire.append(PackedFloat32Array([s.o[0], s.o[2], s.f[0], s.f[1]]))
		for c: Dictionary in s.caminos:
			var l := PackedVector2Array()
			for i in range(0, c.p.size(), 2):
				l.append(Vector2(s.o[0] + c.p[i], s.o[2] + c.p[i + 1]))
			var ancho: float = c.w
			for i in l.size() - 1:
				var n := maxi(1, ceili(l[i].distance_to(l[i + 1]) / 3.0))
				for k in n + 1:
					_ocupa(l[i].lerp(l[i + 1], float(k) / n), ancho * 0.5 + 3.2)
		for h: Array in s.hitos:
			var at := Vector2(s.o[0] + float(h[1]), s.o[2] + float(h[2]))
			if float(h[6]) > 0.0:
				_ocupa(at, float(h[6]) + 3.0)
			match h[0]:
				"flores_azules", "lavanda":
					_flores.append([at.x, at.y, float(h[7][0]) + 10.0, 0 if h[0] == "flores_azules" else 1])
					_ocupa(at, float(h[7][0]) + 6.0)
				"estacionar":
					for k in range(-5, 6):
						_ocupa(at + Vector2(float(h[4]), -float(h[3])) * k * 4.4, 9.0)
				"banco", "cartel_sitio", "sombrillas", "puesto_helado", "gatos", "galletas", "altar_agua", "zorros": _ocupa(at, 6.0)
				"glicina_domo": _ocupa(at, 13.0)
				"cascada_grande": _ocupa(at - Vector2(s.f[0], s.f[1]) * 22.0, 34.0)
				"ruinas": _ocupa(at, 46.0)
				"onsen_monos": _ocupa(at, 13.0)
				"muralla": _ocupa(at, float(h[7][0]) * 1.3 if h[7].size() > 0 and not h[7][0] is Array else 80.0)
		if s.id == "tottori":
			_flores.append([s.o[0] + s.f[0] * s.l * 0.5, s.o[2] + s.f[1] * s.l * 0.5, 210.0, 2])


static func _ocupa(q: Vector2, r: float) -> void:
	for j in range(floori((q.y - r) / 32.0), floori((q.y + r) / 32.0) + 1):
		for i in range(floori((q.x - r) / 32.0), floori((q.x + r) / 32.0) + 1):
			var c := Vector2i(i, j)
			if not _sc.has(c):
				_sc[c] = PackedVector3Array()
			_sc[c].append(Vector3(q.x, q.y, r))


## Dentro del predio de un aeropuerto: ni arboles ni casas.
static var _aire: Array[PackedFloat32Array] = []
static func en_aire(x: float, z: float) -> bool:
	for a in _aire:
		var dx := x - a[0]
		var dz := z - a[1]
		var v := dx * a[2] + dz * a[3]
		if v > 2.0 and v < 282.0 and absf(dz * a[2] - dx * a[3]) < 338.0:
			return true
	return false


## Falso donde hay un camino o un edificio de un lugar famoso: ahi no van arboles. `menos`: cuanto se achica ese margen (pasto).
static func libre(x: float, z: float, menos := 0.0) -> bool:
	if en_aire(x, z):
		return false
	var l: Variant = _sc.get(Vector2i(floori(x / 32.0), floori(z / 32.0)))
	if l == null:
		return true
	for q: Vector3 in l:
		if (x - q.x) * (x - q.x) + (z - q.y) * (z - q.y) < (q.z - menos) * (q.z - menos):
			return false
	return true


static func en_duna(x: float, z: float) -> bool:
	for f: Array in _flores:
		if f[3] == 2 and Vector2(x - f[0], z - f[1]).length_squared() < f[2] * f[2]:
			return true
	return false


## Color de los campos de flores y las dunas: x azul, y lavanda; arena aparte.
static func pinta(x: float, z: float) -> Vector3:
	var o := Vector3.ZERO
	for f: Array in _flores:
		var d := Vector2(x - f[0], z - f[1]).length()
		if d < f[2]:
			o[f[3]] = maxf(o[f[3]], smoothstep(f[2], float(f[2]) - 14.0, d))
	return o


static func pinta_cerca(r: Rect2) -> bool:
	for f: Array in _flores:
		if r.grow(f[2]).has_point(Vector2(f[0], f[1])):
			return true
	return false


## El sitio famoso donde se esta parado, o {}.
static func sitio_en(p: Vector3, m := 40.0) -> Dictionary:
	for s: Dictionary in sitios:
		var d := Vector2(p.x - s.o[0], p.z - s.o[2])
		var u := d.dot(Vector2(s.f[0], s.f[1]))
		var v := absf(d.dot(Vector2(-s.f[1], s.f[0])))
		if u > -m and u < float(s.l) + m and v < float(s.a) + m * 0.5:
			return s
	return {}


static func en_neon(x: float, z: float) -> bool: return NEON.has_point(Vector2(x, z))


## Lugar (ciudad o pueblo) que ocupa ese punto; null si es campo abierto. `m` agranda el borde.
static func placa(x: float, z: float, m := 0.0) -> Variant:
	for p: Dictionary in _pc.get(Vector2i(floori(x / 512.0), floori(z / 512.0)), []):
		if p.r.grow(m).has_point(Vector2(x, z)):
			return p
	return null


## Si ahi hay un edificio de un lugar que sobresale de su borde.
static func asoma(x: float, z: float) -> bool:
	for p: Dictionary in _pc.get(Vector2i(floori(x / 512.0), floori(z / 512.0)), []):
		var r: Rect2 = p.r
		if _asoma.has(p.id) and r.grow(ASOMA_M - 1.0).has_point(Vector2(x, z)):
			var i := int((z - r.position.y + ASOMA_M) / ASOMA) * asoma_ancho(r) + int((x - r.position.x + ASOMA_M) / ASOMA)
			if _asoma[p.id][i >> 3] & (1 << (i & 7)):
				return true
	return false


static func asoma_ancho(r: Rect2) -> int: return ceili((r.size.x + 2.0 * ASOMA_M) / ASOMA)


## Metros hasta el borde de un lugar (0 adentro).
static func lejos(p: Dictionary, x: float, z: float) -> float:
	var r: Rect2 = p.r
	return Vector2(maxf(maxf(r.position.x - x, x - r.end.x), 0.0), maxf(maxf(r.position.y - z, z - r.end.y), 0.0)).length()


## El lugar mas cercano, mirando un poco hacia donde se va: [lugar, metros].
static func cercano(p: Vector3, hacia := Vector3.ZERO) -> Array:
	var best := ["", INF]
	var bd := INF
	for k: String in placas:
		var d := lejos(placas[k], p.x, p.z)
		var e := d if d > 1500.0 else lejos(placas[k], p.x + hacia.x, p.z + hacia.z) * 0.6 + d * 0.4
		if e < bd:
			bd = e
			best = [k, d]
	return best


## Altura exacta del borde de un lugar en el punto mas cercano a (x, z).
static func borde(p: Dictionary, x: float, z: float) -> float:
	var r: Rect2 = p.r
	var cx := clampf(x, r.position.x, r.end.x)
	var cz := clampf(z, r.position.y, r.end.y)
	var h: PackedFloat32Array
	var u := 0.0
	var nz := z - r.position.y if z - r.position.y < r.end.y - z else z - r.end.y      # contra el lado mas cercano, tambien apenas adentro
	var nx := x - r.position.x if x - r.position.x < r.end.x - x else x - r.end.x
	var adentro := x == cx and z == cz
	if absf(nz) <= absf(nx) if adentro else absf(z - cz) >= absf(x - cx):
		h = p.n if nz == z - r.position.y else p.s
		u = (cx - r.position.x) / 8.0
	else:
		h = p.o if nx == x - r.position.x else p.e
		u = (cz - r.position.y) / 8.0
	var i := clampi(int(u), 0, h.size() - 2)
	return lerpf(h[i], h[i + 1], clampf(u - i, 0.0, 1.0))


## Bocas de la autopista de Ciudad Neon: [punto, rumbo hacia adentro del pais, medio ancho, tramo, 0 si el tramo nace ahi o 1 si termina].
static func boca(id: String) -> Array:
	ensure()
	for i in nodos.size():
		if nodos[i][3] != id + "/" + id:
			continue
		var best := []
		for s: Array in _sale[i]:
			var f: Vector3 = (s[3] * Vector3(1, 0, 1)).normalized()
			if best.is_empty() or f.z < best[1].z:
				best = [Vector3(nodos[i][0], nodos[i][1], nodos[i][2]), f, ANCHO, s[0], 0 if tramos[s[0]].a == i else 1]
		return best
	return []


static var _tunel: Array = []
## Suelo que hay que sacar para que pase el tunel que sale de la ladera.
static func en_tunel(x: float, y: float, z: float) -> bool:
	if absf(x - _tunel[0].x) > 90.0 or absf(z - _tunel[0].z) > 90.0:
		return false
	var v: Vector3 = Vector3(x, y, z) - _tunel[0]
	var u := v.dot(_tunel[1])
	var s := absf(v.dot(Vector3(-_tunel[1].z, 0, _tunel[1].x)))
	return u < 0.5 and u > -80.0 and s < 9.0 + maxf(0.0, -u - 20.0) * 0.12 and v.y > u * 0.085 - 2.0 and v.y < u * 0.075 + 8.0


# ---------------------------------------------------------------- relieve

static func _h(i: int, j: int) -> float:
	return (alto.decode_u16((clampi(j, 0, nz - 1) * nx + clampi(i, 0, nx - 1)) * 2) & 0xFFFE) / 95.0 - 100.0


## La grilla de 16 m, suavizada (B-spline de segundo grado): sin facetas ni quiebres.
static func grilla(x: float, z: float) -> float:
	var u := (x - x0) / PASO + 0.5
	var v := (z - z0) / PASO + 0.5
	var i := floori(u)
	var j := floori(v)
	u -= i
	v -= j
	var a0 := 0.5 * (1.0 - u) * (1.0 - u)
	var a2 := 0.5 * u * u
	var a1 := 1.0 - a0 - a2
	if i > 1 and j > 1 and i < nx - 2 and j < nz - 2:
		var k := ((j - 1) * nx + i - 1) * 2
		var w := nx * 2
		var r0 := alto.decode_u16(k) * a0 + alto.decode_u16(k + 2) * a1 + alto.decode_u16(k + 4) * a2
		var r1 := alto.decode_u16(k + w) * a0 + alto.decode_u16(k + w + 2) * a1 + alto.decode_u16(k + w + 4) * a2
		var r2 := alto.decode_u16(k + w * 2) * a0 + alto.decode_u16(k + w * 2 + 2) * a1 + alto.decode_u16(k + w * 2 + 4) * a2
		return (r0 * 0.5 * (1.0 - v) * (1.0 - v) + r1 * (0.5 + v - v * v) + r2 * 0.5 * v * v) / 95.0 - 100.0
	return _h(i, j)


static func hay_agua(x: float, z: float) -> bool:
	var i := roundi((x - x0) / PASO)
	var j := roundi((z - z0) / PASO)
	if i < 0 or j < 0 or i >= nx or j >= nz or alto.decode_u16((j * nx + i) * 2) & 1 == 1:
		return true
	for p: Dictionary in _pc.get(Vector2i(floori(x / 512.0), floori(z / 512.0)), []):      # pegado al agua de un lugar: la grilla de 16 m no llega
		var d := lejos(p, x, z)
		if d > 0.0 and d < 12.0 and agua_borde(p, x, z) < INF:
			return true
	return false


## Hay agua a menos de unos 20 m.
static func orilla(x: float, z: float) -> bool:
	return hay_agua(x + 18.0, z) or hay_agua(x - 18.0, z) or hay_agua(x, z + 18.0) or hay_agua(x, z - 18.0)


static func nivel(x: float, z: float) -> float:
	var w := (nx + 1) / 2
	var u := (x - x0) / 32.0
	var v := (z - z0) / 32.0
	var i := floori(u)
	var j := floori(v)
	if i < 0 or j < 0 or i >= w - 1 or j >= (nz + 1) / 2 - 1:
		return MAR
	u -= i
	v -= j
	var k := (j * w + i) * 2
	var y := lerpf(lerpf(niv.decode_s16(k), niv.decode_s16(k + 2), u), lerpf(niv.decode_s16(k + w * 2), niv.decode_s16(k + w * 2 + 2), u), v) / 50.0
	for p: Dictionary in _pc.get(Vector2i(floori(x / 512.0), floori(z / 512.0)), []):      # pegado a un lugar con agua, el mismo nivel que adentro
		var b := agua_borde(p, x, z)
		if b < INF:
			var d := lejos(p, x, z)
			return b - 0.05 if d == 0.0 else lerpf(b, y, smoothstep(16.0, 40.0, d))
	return y


## Bosque, cultivo, edificado y nieve (0 a 1).
static func bioma(x: float, z: float) -> Color:
	var w := (nx + 1) / 2
	var u := clampf((x - x0) / 32.0, 0.0, w - 1.01)
	var v := clampf((z - z0) / 32.0, 0.0, (nz + 1) / 2 - 1.01)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := (j * w + i) * 4
	var l := k + w * 4
	var a := (1.0 - u) * (1.0 - v) / 255.0
	var b := u * (1.0 - v) / 255.0
	var c := (1.0 - u) * v / 255.0
	var d := u * v / 255.0
	return Color(bio[k] * a + bio[k + 4] * b + bio[l] * c + bio[l + 4] * d, bio[k + 1] * a + bio[k + 5] * b + bio[l + 1] * c + bio[l + 5] * d,
		bio[k + 2] * a + bio[k + 6] * b + bio[l + 2] * c + bio[l + 6] * d, bio[k + 3] * a + bio[k + 7] * b + bio[l + 3] * c + bio[l + 7] * d)


## Relieve sin rutas, empalmado al ras con el borde de cada lugar.
static func raw(x: float, z: float) -> float:
	var h := grilla(x, z)
	for p: Dictionary in _pc.get(Vector2i(floori(x / 512.0), floori(z / 512.0)), []):
		var d := lejos(p, x, z)
		if d < 48.0 and d > 0.0 or d == 0.0 and not (p.r as Rect2).grow(-0.05).has_point(Vector2(x, z)):
			h = lerpf(borde(p, x, z), h, smoothstep(0.0, 48.0, d))
		elif d == 0.0:
			var w := agua_borde(p, x, z)
			if w < INF:
				h = minf(h, w - 1.4)
	return h


## Nivel del agua de un lugar en su borde, si (x, z) esta a menos de 40 m de una parte con agua. INF si no.
static func agua_borde(p: Dictionary, x: float, z: float) -> float:
	var r: Rect2 = p.r
	var ds := [absf(z - r.position.y), absf(z - r.end.y), absf(x - r.position.x), absf(x - r.end.x)]
	var o := INF
	var cerca := 40.0
	for k in 4:
		if ds[k] < cerca:
			var h: PackedFloat32Array = p[["agua_n", "agua_s", "agua_o", "agua_e"][k]]
			var u := (x - r.position.x if k < 2 else z - r.position.y) / 8.0
			if u > -5.0 and u < h.size() + 4.0:
				var w := h[clampi(roundi(u), 0, h.size() - 1)]
				if w < INF:
					o = w
					cerca = ds[k]
	return o


## Ruta mas cercana: x = metros hasta el eje (INF si no hay a menos de ~26 m), y = altura de la calzada, z = segmento, w = avance (0 a 1).
static func ruta(x: float, z: float) -> Vector4:
	var o := Vector4(INF, 0, -1, 0)
	var p := Vector2(x, z)
	for i: int in _rc.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), PackedInt32Array()):
		var a := pts[i]
		var ab := Vector2(pts[i + 1].x - a.x, pts[i + 1].z - a.z)
		var t := clampf((p - Vector2(a.x, a.z)).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)
		var d := maxf(p.distance_to(Vector2(a.x, a.z) + ab * t) - lerpf(med[i] + ver[i], med[i + 1] + ver[i + 1], t) + ANCHO, 0.0)      # como si todas midieran lo mismo
		d = maxf(d - 2.6 * (1.0 - lerpf(pin[i], pin[i + 1], t)), 0.0)      # la esquina recortada de los cruces
		if d < o.x:
			o = Vector4(d, lerpf(a.y, pts[i + 1].y, t), i, t)
	return o


## Cuanto se inclina la calzada en el punto (x, z) a la altura `k` de la ruta: al llegar a un lugar toma la caida de la calle con la que empalma.
static func peralte(k: int, t: float, x: float, z: float) -> float:
	var c := pts[k].lerp(pts[k + 1], t)
	for p: Dictionary in _pc.get(Vector2i(floori(x / 512.0), floori(z / 512.0)), []):
		var d := lejos(p, x, z)
		if d < 20.0:
			return (borde(p, x, z) - borde(p, c.x, c.z)) * (1.0 - smoothstep(0.0, 20.0, d))
	return 0.0


## Altura del suelo (debajo de la calzada queda unos centimetros mas abajo). `paso`: separacion de los puntos de la malla que la usa.
static func height(x: float, z: float, paso := 4.0) -> float:
	var h := raw(x, z)
	var r := ruta(x, z)
	if r.x < 26.0:
		var ancho := 26.0
		for p: Dictionary in _pc.get(Vector2i(floori(x / 512.0), floori(z / 512.0)), []):      # junto a un lugar manda el borde del lugar
			var d := lejos(p, x, z)
			if d < 40.0:
				ancho = minf(ancho, lerpf(8.5 + paso * 0.5, 26.0, d / 40.0))
		var bajo := lerpf(r.y + (peralte(int(r.z), r.w, x, z) if ancho < 26.0 else 0.0) - 0.22 - maxf(paso - 4.0, 0.0) * 0.05, h, smoothstep(ANCHO + 0.8 + minf(paso, 9.0) * 0.5, ancho, r.x))
		h = bajo if pte[int(r.z)] == 0 else minf(h, bajo)      # bajo un puente el suelo queda donde esta, pero nunca lo tapa
	h = Paradores.aplana(x, z, h)
	var c := Vector2i(floori(x / 32.0), floori(z / 32.0))
	if _ac.has(c) or _pa.has(c):
		h = _cavar(x, z, h, r.x if r.x < 26.0 and pte[int(r.z)] == 0 else 99.0)
	return h


## Por donde se pisa: la calzada (tambien la de los puentes) o el suelo.
static func suelo(x: float, z: float) -> float:
	var r := ruta(x, z)
	if r.x < ANCHO + 0.3:
		var i := int(r.z)
		var v := lerpf(ver[i], ver[i + 1], r.w)
		return r.y + peralte(i, r.w, x, z) + (0.14 if v > 0.3 and r.x > ANCHO - v else 0.0)
	return height(x, z)


static func agua_en(x: float, z: float) -> float:
	if hay_agua(x, z):
		return nivel(x, z)
	var a := arroyo(x, z)
	if a.x < a.z * 0.5 + 2.5:
		return a.y
	var p := pantano(x, z)
	return p.y if p.x < 3.0 else -1000.0


static func superficie(p: Vector3) -> String:
	var r := ruta(p.x, p.z)
	if r.x < ANCHO + 0.2:
		return "sidewalk" if ver[int(r.z)] > 0.3 and r.x > ANCHO - ver[int(r.z)] else "asphalt"
	if r.x > 9.0 and arroyo(p.x, p.z).x < arroyo(p.x, p.z).z * 0.5 + 3.0:
		return "gravel"
	return "sand" if height(p.x, p.z) < nivel(p.x, p.z) + 1.4 and hay_agua(p.x + 24.0, p.z) else "dirt" if r.x < ANCHO + 2.0 else "grass"


static func rumbo(i: int) -> Vector3:
	var a := pts[i - 1] if i > 0 and sig[i - 1] == 1 else pts[i]
	var b := pts[i + 1] if sig[i] == 1 else pts[i]
	return (b - a).normalized()


static func nombre(p: Vector3) -> String:
	var st := sitio_en(p, 12.0)
	if not st.is_empty():
		return st.n
	var best := ""
	var bd := 90.0
	for j in range(-2, 3):
		for i in range(-2, 3):
			var c: PackedInt32Array = _rc.get(Vector2i(floori(p.x / 32.0) + i, floori(p.z / 32.0) + j), PackedInt32Array())
			for k in c:
				var d := Vector2(pts[k].x - p.x, pts[k].z - p.z).length()
				if d < bd:
					bd = d
					best = tramo_de(k).n
	return best


static func tramo_de(i: int) -> Dictionary: return tramos[indice_de(i)]


static func indice_de(i: int) -> int:
	var a := 0
	var b := tramos.size() - 1
	while a < b:
		var m := (a + b) / 2
		if i > tramos[m].i1:
			a = m + 1
		else:
			b = m
	return a


# ---------------------------------------------------------------- que hay hacia cada lado

static var _dist: Dictionary = {}                 ## lugar -> metros por ruta desde cada nodo
static var _sale: Array = []                      ## por nodo: [tramo, otro nodo, metros, rumbo de salida]
static var nombres: Dictionary = {}               ## lugar -> [nombre, japones]


static func _grafo() -> void:
	nombres = {"shibuya": ["Shibuya", "渋谷"], "akihabara": ["Akihabara", "秋葉原"], "tokio": ["Tokio", "東京"], "muelle": ["Ciudad Neón", "ネオン"], "boca": ["Ciudad Neón", "ネオン"]}
	for l: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/lugares/indice.json")):
		nombres[l.id] = [l.name, l.jp]
	for i in nodos.size():
		_sale.append([])
	for i in tramos.size():
		var t: Dictionary = tramos[i]
		var m := largo[t.i1]
		var k0 := mini(int(t.i0) + 3, int(t.i1))
		var k1 := maxi(int(t.i1) - 3, int(t.i0))
		_sale[t.a].append([i, t.b, m, (pts[k0] - pts[t.i0]).normalized()])
		_sale[t.b].append([i, t.a, m, (pts[k1] - pts[t.i1]).normalized()])
	for k: String in nombres:
		var d := PackedFloat32Array()
		d.resize(nodos.size())
		d.fill(INF)
		var cola := []
		for i in nodos.size():
			if String(nodos[i][3]).get_slice("/", 0) == k:
				d[i] = 0.0
				cola.append(i)
		if cola.is_empty():
			continue
		while not cola.is_empty():
			var i: int = cola.pop_front()
			for s: Array in _sale[i]:
				if d[i] + s[2] < d[s[1]]:
					d[s[1]] = d[i] + s[2]
					cola.append(s[1])
		_dist[k] = d


## Los tres carteles de un cruce para quien llega con ese rumbo por un tramo: [flecha, nombre, japones, kilometros].
static func destinos(n: int, rumbo_: Vector3, por: int) -> Array:
	var o := []
	var aca := String(nodos[n][3]).get_slice("/", 0)
	if aca != "":
		return [["↑", nombres[aca][0], nombres[aca][1], "0,1"]]
	for s: Array in _sale[n]:
		if s[0] == por:
			continue
		var a := Vector2(rumbo_.x, rumbo_.z).angle_to(Vector2(s[3].x, s[3].z))
		var best := ""
		var bd := INF
		for k: String in _dist:
			var d: float = s[2] + _dist[k][s[1]]
			if d < bd and d <= _dist[k][n] + 1.0:
				bd = d
				best = k
		if best != "":
			o.append(["↑" if absf(a) < 0.6 else "→" if a > 0.0 else "←", nombres[best][0], nombres[best][1], ("%.1f" % (bd / 1000.0)).replace(".", ","), a])
	o.sort_custom(func(p: Array, q: Array) -> bool: return p[4] < q[4])
	return o.slice(0, 3)

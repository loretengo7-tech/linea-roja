class_name ShibGraph
extends StreetGraph
## Calles y sendas de un barrio de Tokio: carriles por la izquierda, fases de los semaforos (con cruce peatonal total) y red de veredas.

const AMBER := 1.6
## Ciclo comun y el del gran cruce: [duracion, [inicio, verde] de cada fase de autos, [inicio, largo] de los peatones]
const PLAN := [40.0, [0.0, 10.0], [13.0, 9.0], [25.0, 13.5]]
const PLAN_A := [66.0, [0.0, 15.0], [18.5, 10.5], [31.5, 33.0]]
const STEP := 2.0
var ward: Ward
var edges: Array = []                ## de plano.json
var arms: Dictionary = {}            ## nodo -> [[tramo, sentido de llegada, rumbo], ...]
var phase: Dictionary = {}           ## tramo * 2 + punta -> fase 0 o 1
var lit: Dictionary = {}             ## nodos con semaforo
var ped := PackedVector2Array()
var _walk := PackedByteArray()        ## '1' si el punto esta sobre la vereda y no en un callejon
var ways: Array = []                 ## por punto: PackedInt32Array [vecino, senda, ...]
var hub := PackedFloat32Array()      ## metros hasta el gran cruce
var busy: Dictionary = {}            ## cruce sin semaforo -> cuantos estan cruzando
var claim: Dictionary = {}           ## cruce sin semaforo -> instante en que lo tomo un auto
var _paths: Dictionary = {}
var _bends: Dictionary = {}


static var _made: Dictionary = {}
## El grafo de cada barrio se arma una sola vez: lo usan el barrio y el GPS desde cualquier lado.
static func of(w: Ward) -> ShibGraph:
	if not _made.has(w.id):
		_made[w.id] = PaisGrafo.new(w) if w is PaisWard else ShibGraph.new(w)
	return _made[w.id]


func _init(w: Ward = null) -> void:
	ward = w if w else ShibuyaPlan.cur
	super()


func _build() -> void:
	ward.build_streets()
	var d: Dictionary = ward.data
	edges = d.edges
	for i in edges.size():
		var e: Dictionary = edges[i]
		for s in 2:
			var n: int = e.b if s == 0 else e.a
			var q: Array = e.p
			var k: int = q.size() - 1
			var near: Array = q[k] if s == 0 else q[0]
			var back: Array = q[maxi(k - 12, 0)] if s == 0 else q[mini(12, k)]
			if not arms.has(n):
				arms[n] = []
			arms[n].append([i, s, atan2(float(near[1]) - float(back[1]), float(near[0]) - float(back[0]))])
	for g: Array in d.signals:
		lit[int(g[3])] = true
	for n: int in arms:
		_phases(n)
	# Ruta para el GPS: un punto cada ocho metros por el eje de cada calle
	for i in d.nodes.size():
		var q: Array = d.nodes[i]
		astar.add_point(i, ward.at(q[0], q[1]))
	for i in ward.streets.size():
		var s: Dictionary = ward.streets[i]
		var last: int = s.a
		var k := 1
		for j in range(4, s.pts.size() - 3, 4):
			var id := 1000 + i * 200 + k
			k += 1
			astar.add_point(id, s.pts[j])
			astar.connect_points(last, id)
			last = id
		astar.connect_points(last, s.b)
	var f: Array = d.ped
	ped.resize(f.size() / 2)
	ways.resize(ped.size())
	for i in ped.size():
		ped[i] = Vector2(f[i * 2], f[i * 2 + 1])
		ways[i] = PackedInt32Array()
	_walk = String(d.pedw).to_ascii_buffer()
	var g: Array = d.pede
	for i in range(0, g.size(), 3):
		ways[int(g[i])].append_array([int(g[i + 1]), int(g[i + 2])])
		ways[int(g[i + 1])].append_array([int(g[i]), int(g[i + 2])])
	if Playa.hay(ward.id): Playa.sendas(self)
	# Distancia al gran cruce por las veredas: la multitud tiende a ir hacia el
	hub.resize(ped.size())
	hub.fill(1e6)
	var open: Array = []
	for i in ped.size():
		for k in range(1, ways[i].size(), 2):
			if ways[i][k] >= 0 and ways[i][k] < 6 and hub[i] > 0.0:
				hub[i] = 0.0
				open.append(i)
	while not open.is_empty():
		var nx: Array = []
		for i: int in open:
			for k in range(0, ways[i].size(), 2):
				var j: int = ways[i][k]
				var h := hub[i] + ped[i].distance_to(ped[j])
				if h < hub[j] - 0.01:
					hub[j] = h
					nx.append(j)
		open = nx


## Reparte las llegadas de un cruce en dos fases segun el eje de cada calle.
func _phases(n: int) -> void:
	var l: Array = arms[n].filter(func(a: Array) -> bool: return edges[a[0]].main)
	if l.size() < 2:
		l = arms[n]
	# La pareja mas alineada va junta; el resto, en la otra fase
	var best := [-1, -1, -INF]
	for i in l.size():
		for j in range(i + 1, l.size()):
			var c := -cos(l[i][2] - l[j][2])
			if c > best[2]:
				best = [i, j, c]
	for i in l.size():
		var ax := absf(cos(l[i][2] - l[best[0]][2])) if best[0] >= 0 else 1.0
		phase[_group(l[i][0], l[i][1])] = 0 if i == best[0] or i == best[1] or ax > 0.85 else 1


static func _group(e: int, s: int) -> int: return e * 2 + (1 if s == 0 else 0)


func plan(n: int) -> Array: return PLAN_A if n == 0 else PLAN
func _off(n: int) -> float: return 0.0 if n == 0 else fposmod(n * 7.0, 40.0)


## Estado para el que llega por el tramo `e` en el sentido `s`: 0 rojo, 1 amarillo, 2 verde.
func signal_of(n: int, e: int, s: int, t: float) -> int:
	if not lit.has(n):
		return 2
	var p := plan(n)
	var a: Array = p[1 + phase.get(_group(e, s), 1)]
	var u := fposmod(t + _off(n) - a[0], p[0])
	return 2 if u < a[1] else 1 if u < a[1] + AMBER else 0


## Segundos que le quedan al cruce peatonal de un nodo; negativo si esta cerrado (y cuanto falta para que abra).
func walk_left(n: int, t: float) -> float:
	var p := plan(n)
	var u := fposmod(t + _off(n) - p[3][0], p[0])
	return p[3][1] - u if u < p[3][1] else u - p[0]


## Datos para el shader de un poste: ciclo, desfase, verde y comienzo del paso de peatones respecto del verde.
func lamp(n: int, g: int) -> Color:
	var p := plan(n)
	var a: Array = p[1 + phase.get(g, 1)]
	return Color(p[0], fposmod(_off(n) - a[0], p[0]), a[1], fposmod(p[3][0] - a[0], p[0]))


# --------------------------------------------------------------- carriles

func lanes(e: int) -> int: return int(edges[e].lanes)


## Recorrido de un carril entre las dos lineas de detencion. `s` = 0 va de a hacia b. Se circula por la izquierda.
func path(e: int, s: int, k: int) -> Dictionary:
	var key := e * 16 + s * 8 + k
	if _paths.has(key):
		return _paths[key]
	var d: Dictionary = edges[e]
	var q: Array = d.p
	var n := q.size()
	var i0 := int(float(d.ini) / STEP)
	var i1 := n - 1 - int(float(d.fin) / STEP)
	if i1 - i0 < 3:
		i0 = maxi(0, mini(i0, n - 5))
		i1 = mini(n - 1, i0 + 4)
	var off := float(d.get("med", 0.0)) + (k + 0.5) * float(d.lw)      # `med`: la autopista ocupa el medio y se circula por las calzadas laterales
	var pts := PackedVector3Array()
	for i in range(i0, i1 + 1):
		var a: Array = q[maxi(i - 2, 0)]
		var b: Array = q[mini(i + 2, n - 1)]
		var f := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).normalized() * (1.0 if s == 0 else -1.0)
		pts.append(ward.at(float(q[i][0]) + f.y * off, float(q[i][1]) - f.x * off))
	if s == 1:
		pts.reverse()
	_paths[key] = _even(pts)
	return _paths[key]


## Curva que une el final de un carril con el comienzo de otro.
func bend(a: Dictionary, b: Dictionary, key: int) -> Dictionary:
	if _bends.has(key):
		return _bends[key]
	var p0: Vector3 = a.pts[a.pts.size() - 1]
	var p3: Vector3 = b.pts[0]
	var d0: Vector3 = (p0 - a.pts[a.pts.size() - 2]).normalized()
	var d1: Vector3 = (b.pts[1] - p3).normalized()
	var l := p0.distance_to(p3)
	var pts := PackedVector3Array()
	var n := maxi(3, int(l / 1.5))
	for i in n + 1:
		var q := p0.bezier_interpolate(p0 + d0 * l * 0.42, p3 - d1 * l * 0.42, p3, i / float(n))
		pts.append(ward.at(q.x - ward.origin.x, q.z - ward.origin.z))
	_bends[key] = _even(pts)
	return _bends[key]


## Reparte los puntos a distancias iguales.
static func _even(p: PackedVector3Array) -> Dictionary:
	var l := StreetGraph.length(p)
	var n := maxi(2, int(l / STEP))
	var out := PackedVector3Array()
	var i := 0
	var at := 0.0
	for k in n + 1:
		var want := l * k / n
		while i < p.size() - 2 and at + p[i].distance_to(p[i + 1]) < want:
			at += p[i].distance_to(p[i + 1])
			i += 1
		out.append(p[i].lerp(p[i + 1], clampf((want - at) / maxf(p[i].distance_to(p[i + 1]), 0.001), 0.0, 1.0)))
	return {"pts": out, "len": l}


static func along(p: Dictionary, u: float) -> Transform3D:
	var n: int = p.pts.size() - 1
	var f := clampf(u / maxf(p.len, 0.01), 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	var a: Vector3 = p.pts[i]
	var b: Vector3 = p.pts[i + 1]
	var d := b - a
	# El rumbo se promedia con el tramo vecino: sin escalones al doblar
	var w := f - i - 0.5
	var j := clampi(i + (1 if w > 0.0 else -1), 0, n - 1)
	d = d.normalized().lerp((p.pts[j + 1] - p.pts[j] as Vector3).normalized(), absf(w))
	return Transform3D(Basis.looking_at(d.normalized(), Vector3.UP) if d.length_squared() > 0.0001 else Basis.IDENTITY, a.lerp(b, f - i))


# --------------------------------------------------------------- GPS

func near_edges(_p: Vector3, _r: float) -> Array: return []


func _snap(p: Vector3) -> Array:
	var s := ward.nearest_street(p)
	var id := astar.get_closest_point(s[1])
	return [id, id, s[1]]


var _meta := Vector3.INF
var _meta_snap: Array = []
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := _snap(from)
	if _meta != to:      # el destino casi nunca cambia entre una vuelta y la otra
		_meta = to
		_meta_snap = _snap(to)
	var b := _meta_snap
	var out := PackedVector3Array([from, a[2]])
	var m := astar.get_point_path(a[0], b[0])
	# Saca los puntos que obligarian a retroceder al salir y al llegar
	if m.size() > 1 and a[2].distance_to(m[1]) < m[0].distance_to(m[1]):
		m.remove_at(0)
	if m.size() > 1 and b[2].distance_to(m[m.size() - 2]) < m[m.size() - 1].distance_to(m[m.size() - 2]):
		m.remove_at(m.size() - 1)
	out.append_array(m)
	out.append(b[2])
	out.append(to)
	return out


# --------------------------------------------------------------- veredas

func loc(p: Vector3) -> Vector2: return ShibuyaPlan.loc(p)
func spot(i: int) -> Vector3:
	return ward.at(ped[i].x, ped[i].y, 0.14 if _walk[i] == 49 else 0.0)


func nearest_ped(p: Vector3) -> int:
	var q := Vector2(p.x - ward.origin.x, p.z - ward.origin.z)
	var best := 0
	var bd := INF
	for i in ped.size():
		var d := ped[i].distance_squared_to(q)
		if d < bd:
			bd = d
			best = i
	return best


## Siguiente punto para alguien que viene de `prev`: [vecino, senda]. Prefiere seguir derecho y, a veces, ir hacia el cruce.
func wander(i: int, prev: int, rng: RandomNumberGenerator, pull: float) -> Array:
	var w: PackedInt32Array = ways[i]
	if w.is_empty():
		return [i, -1]
	var f := (ped[i] - ped[prev]).normalized() if prev >= 0 and prev != i else Vector2.ZERO
	var best := [w[0], w[1]]
	var bs := -INF
	for k in range(0, w.size(), 2):
		var j := w[k]
		var d := (ped[j] - ped[i]).normalized()
		var s := rng.randf() * 1.1 + d.dot(f) * 1.0
		if w[k + 1] >= 0:
			s += 0.9
		if pull > 0.0 and hub[j] < hub[i]:
			s += pull
		if j == prev:
			s -= 2.0
		if s > bs:
			bs = s
			best = [j, w[k + 1]]
	return best


## Camino a pie entre dos puntos de la vereda: [[punto, senda], ...]; vacio si no hay o queda lejos.
func walk_way(a: int, b: int) -> Array:
	var prev := {a: [-1, -1]}
	var q := [a]
	var k := 0
	while k < q.size() and k < 2500 and not prev.has(b):
		var i: int = q[k]
		k += 1
		var w: PackedInt32Array = ways[i]
		for e in range(0, w.size(), 2):
			if not prev.has(w[e]):
				prev[w[e]] = [i, w[e + 1]]
				q.append(w[e])
	var o := []
	if prev.has(b):
		while b != a:
			o.append([b, prev[b][1]])
			b = prev[b][0]
	o.reverse()
	return o


func cross_node(c: int) -> int: return int(ward.data.cross[c][5])


## Si se puede empezar a cruzar esa senda: segundos disponibles, o menos de cero.
func may_cross(c: int, t: float) -> float:
	var n := cross_node(c)
	return walk_left(n, t) if lit.has(n) else 20.0 if t - claim.get(n, -9.0) > 1.2 else -0.5

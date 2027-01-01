class_name ShibTraffic
extends Traffic
## Transito de Shibuya: mismos autos y mismo comportamiento que en la ciudad, sobre calles curvas y por la izquierda.

var graph: ShibGraph
var _weight := PackedFloat32Array()


func setup(w: Node3D) -> void:
	super(w)
	if graph == null:
		graph = w.streets
	streets = graph


func target_count() -> int:
	if not enabled:
		return 0
	var h := Life.hour()
	var k := 0.45 if h < 5.5 else 1.0 if h < 23.0 else 0.75
	return int([9, 16, 24, 30][GraphicsSettings.level] * [0.0, 1.0, 1.5][clampi(int(SaveSystem.setting("traffic")), 0, 2)] * k * density)


func _somewhere(p: Vector3) -> Dictionary:
	for q in 12:
		var e := _rng.randi() % graph.edges.size()
		var d: Dictionary = graph.edges[e]
		if not d.main or d.w < 7.5:
			continue
		var s := _rng.randi() % 2
		var lane := _rng.randi() % graph.lanes(e)
		var a := graph.path(e, s, lane)
		var u := _rng.randf() * float(a.len)
		var at := ShibGraph.along(a, u).origin
		if at.distance_to(p) > 205.0:
			continue
		var c := _make(Vector2i.ZERO, Vector2i.ZERO, u)
		if c.len > 9.0 and d.w < 11.0:
			continue
		c["e"] = e
		c["s"] = s
		c["k"] = lane
		c["p0"] = a
		_plan(c)
		return c
	return {}


func _pick_next(_a: Vector2i, b: Vector2i) -> Vector2i: return b


## Decide por donde sigue al llegar al proximo cruce.
func _plan(c: Dictionary) -> void:
	var d: Dictionary = graph.edges[c.e]
	var n: int = d.b if c.s == 0 else d.a
	c["at"] = n
	c["p1"] = {}
	var o: Array = []
	var f := ShibGraph.along(c.p0, c.p0.len - 1.0).basis.z * -1.0
	for a: Array in graph.arms[n]:
		if a[0] == c.e or not graph.edges[a[0]].main or graph.edges[a[0]].w < 7.5 or c.len > 9.0 and graph.edges[a[0]].w < 11.0:
			continue
		var out := 1 - int(a[1])                   # de llegada a salida
		var lane := mini(c.k, graph.lanes(a[0]) - 1)
		var q := graph.path(a[0], out, lane)
		var g := ShibGraph.along(q, 1.0).basis.z * -1.0
		var turn := f.dot(g)
		if turn < -0.75:
			continue
		o.append([_rng.randf() + (0.75 if turn > 0.8 else 0.0), a[0], out, lane, q, turn, signf(f.cross(g).y)])
	if o.is_empty():
		return
	o.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var b: Array = o[0]
	c["ne"] = b[1]
	c["ns"] = b[2]
	c["nk"] = b[3]
	c["np"] = b[4]
	c["hard"] = b[5] < 0.8
	c["way"] = -b[6]                               # guino: 1 derecha, -1 izquierda
	c["p1"] = graph.bend(c.p0, b[4], ((c.e * 2 + c.s) * 4 + c.k) * 4096 + (b[1] * 2 + b[2]) * 4 + b[3])


func _pose(c: Dictionary, u: float) -> Transform3D:
	if u <= c.p0.len or c.p1.is_empty():
		return ShibGraph.along(c.p0, u)
	return ShibGraph.along(c.p1, u - c.p0.len)


func _ahead(c: Dictionary) -> Array:
	var left: float = c.p0.len - c.u - c.len * 0.5
	var want: float = c.limit * (1.0 if graph.edges[c.e].w > 11.0 else 0.75)
	var stop := INF
	c.turn = 0.0
	if c.p1.is_empty():
		return [want, stop]
	if c.hard and (left < 34.0):
		c.turn = c.way
	if left > -0.5:
		if graph.lit.has(c.at):
			var l := graph.signal_of(c.at, c.e, c.s, clock)
			if l == 0 or (l == 1 and left > c.v * 1.1):
				stop = left
		elif graph.busy.get(c.at, 0) > 0:
			stop = left
		elif left < 13.0:
			graph.claim[c.at] = clock
	if c.hard and left < 14.0:
		want = 5.4
	return [want, stop]


func _advance(c: Dictionary) -> void:
	var total: float = c.p0.len + (c.p1.len if not c.p1.is_empty() else 0.0)
	if c.u < total:
		return
	if c.p1.is_empty():
		if not _hay_lugar(c):      # la entrada esta ocupada: espera en la punta en vez de encimarse
			c.u = total
			c.v = 0.0
			return
		if graph is PaisGrafo and world.get("via") and world.via.traffic.take(c, String(Pais.nodos[c.at][3]).get_slice("/", 0)):      # sigue viaje por la autopista
			c["gone"] = true
			c.xf.origin.y = -500.0
			return
		if not graph is PaisGrafo and world.get("pais"):      # sale a la ruta
			world.pais.traffic.llega(c, graph.ward.id + "/" + String(graph.ward.data.names[c.at]))
		c.xf.origin = Vector3(0, -500, 0)          # salio del barrio: se retira en la proxima vuelta
		c.u = total
		c["gone"] = true
		return
	c.u -= total
	c.e = c.ne
	c.s = c.ns
	c.k = c.nk
	c.p0 = c.np
	_plan(c)


## Auto que entra al lugar desde la ruta, por la salida de ese nombre.
## El tramo que sigue del otro lado del borde, tiene lugar en la entrada?
func _hay_lugar(c: Dictionary) -> bool:
	var otro: ShibTraffic = null
	if graph is PaisGrafo:
		var n := String(Pais.nodos[c.at][3])
		var z: ShibZone = world.lugar(n.get_slice("/", 0)) if n != "" and not ViaPlan.ARMS.has(n.get_slice("/", 0)) else null
		otro = z.traffic if z else null
	elif world.get("pais"):
		otro = world.pais.traffic
	if otro == null or otro.process_mode == Node.PROCESS_MODE_DISABLED:
		return true
	var fw: Vector3 = -c.xf.basis.z
	for o: Dictionary in otro.list:
		var d: Vector3 = o.xf.origin - c.xf.origin
		if d.length() < (c.len + o.len) * 0.5 + 1.5 and fw.dot(-o.xf.basis.z) > 0.0 and d.dot(fw) > -1.0:
			return false
	return true


func llega_de_afuera(from: Dictionary, salida: String) -> void:
	var n: int = graph.ward.data.names.find(salida)
	if n < 0 or not graph.arms.has(n) or list.size() > 34 or process_mode == Node.PROCESS_MODE_DISABLED:
		return
	var a: Array = graph.arms[n][0]
	if not graph.edges[a[0]].main:
		return
	var c := _make(Vector2i.ZERO, Vector2i.ZERO, 0.0)
	for k in ["m", "len", "w", "h", "r", "roll", "who", "col", "dirt", "v", "xf"]:
		c[k] = from[k]
	c.erase("moto")      # la marca es del modelo que llega, no del que salio sorteado
	if TrafficKit.es_moto(c.m): c["moto"] = true
	c["e"] = a[0]
	c["s"] = 1 - int(a[1])
	c["k"] = 0
	c["p0"] = graph.path(c.e, c.s, 0)
	c["off"] = ShibGraph.along(c.p0, 0.0).affine_inverse() * (from.xf as Transform3D)
	c["off_k"] = 1.0
	_plan(c)
	list.append(c)


func _populate(p: Vector3) -> void:
	list = list.filter(func(c: Dictionary) -> bool: return not c.has("gone"))
	super(p)

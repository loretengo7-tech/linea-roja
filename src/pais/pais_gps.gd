class_name PaisGps
extends RefCounted
## Camino entre dos puntos cualesquiera del pais: calles, avenidas entre barrios, rutas, y la autopista de Ciudad Neon.
## Con las salidas de cada lugar y los cruces de rutas arma una red chica; la busqueda va desde el destino y queda guardada.

const CALLE := 1.35                      ## cuanto mas largo se hace un tramo por calles que en linea recta
static var _red: Array = []              ## por nodo: [[otro, metros, clase, dato], ...]; clases: ruta, lugar, via
static var _sector := PackedInt32Array()      ## componente de calles de cada salida
static var _hub := -1
static var _hacia := Vector3.INF
static var _d := PackedFloat32Array()
static var _sig: Array = []              ## por nodo: el paso siguiente hacia el destino


static func _armar() -> void:
	if not _red.is_empty():
		return
	Pais.ensure()
	ViaPlan.ensure()
	_hub = Pais.nodos.size()
	_sector.resize(_hub)
	for i in _hub + 1:
		_red.append([])
	for i in Pais.tramos.size():
		var t: Dictionary = Pais.tramos[i]
		_red[t.a].append([t.b, Pais.largo[t.i1], "ruta", i])
		_red[t.b].append([t.a, Pais.largo[t.i1], "ruta", i])
	var by := {}
	for i in _hub:
		var l := String(Pais.nodos[i][3]).get_slice("/", 0)
		if l == "":
			continue
		if ViaPlan.ARMS.has(l):
			_red[i].append([_hub, ViaPlan.roads[l + "_out"].len, "via", l + "_out"])
			_red[_hub].append([i, ViaPlan.roads[l + "_in"].len, "via", l + "_in"])
			continue
		var g := grupo(l)
		_sector[i] = PaisCalles.sector(g, _punto(i))
		if not by.has(g):
			by[g] = []
		by[g].append(i)
	for g: String in by:
		for i: int in by[g]:
			for j: int in by[g]:
				if i != j and _sector[i] == _sector[j]:
					_red[i].append([j, _punto(i).distance_to(_punto(j)) * CALLE, "lugar", g])


## Los tres barrios de Tokio se cruzan por adentro.
static func grupo(l: String) -> String: return "tokio" if ShibuyaPlan.WARDS.has(l) else l


static func _punto(i: int) -> Vector3: return Vector3(Pais.nodos[i][0], Pais.nodos[i][1], Pais.nodos[i][2]) if i < _hub else ViaPlan.HUB
static func _lugar(i: int) -> String: return String(Pais.nodos[i][3]).get_slice("/", 0) if i < _hub else ""


## Entradas a la red desde un punto: [[nodo, metros], ...].
static func _entradas(p: Vector3, z: String) -> Array:
	if z == "" or ViaPlan.on(p) or ViaPlan.on_isle(p):
		var n := ViaPlan.near(p)
		if ViaPlan.on(p) and not n.is_empty() and n.id != "puente":
			var r: Dictionary = ViaPlan.roads[n.id]
			for i in _hub:
				if _lugar(i) == r.arm:
					return [[_hub, n.u if r.way == "in" else r.len - n.u, r.way == "out"], [i, r.len - n.u if r.way == "in" else n.u, r.way == "in"]]
		return [[_hub, p.distance_to(ViaPlan.HUB)]]
	if z == "pais":
		var s: Array = ShibuyaPlan.wards.pais.nearest_street(p)
		var t: Dictionary = Pais.tramos[s[0]]
		var u := _avance(t, s[1])
		return [[t.a, u + s[2]], [t.b, Pais.largo[t.i1] - u + s[2]]]
	var o := []
	var g := grupo(z)
	var sector := PaisCalles.sector(g, p)
	for i in _hub:
		if _lugar(i) != "" and grupo(_lugar(i)) == g and _sector[i] == sector:
			o.append([i, _punto(i).distance_to(p) * CALLE])
	return o


static func _avance(t: Dictionary, p: Vector3) -> float:
	var k: int = t.i0
	var bd := INF
	for i in range(t.i0, int(t.i1) + 1):
		var d := Pais.pts[i].distance_squared_to(p)
		if d < bd:
			bd = d
			k = i
	return Pais.largo[k]


static func _buscar(b: Vector3, zb: String) -> void:
	if _hacia.distance_squared_to(b) < 4.0:
		return
	_hacia = b
	_d.resize(_red.size())
	_d.fill(INF)
	_sig = []
	_sig.resize(_red.size())
	var cola := []
	for e: Array in _entradas(b, zb):
		if e.size() > 2 and e[2]:      # por una mano sola no se llega desde esa punta
			continue
		_d[e[0]] = e[1]
		_sig[e[0]] = null
		cola.append(e[0])
	while not cola.is_empty():
		var i: int = cola.pop_front()
		for e: Array in _red[i]:      # la red es de ida y vuelta: se recorre al reves
			var j: int = e[0]
			if _d[i] + e[1] < _d[j] - 0.01:
				_d[j] = _d[i] + e[1]
				var clase: String = e[2]
				var dato: Variant = e[3]
				if clase == "via":      # la mano contraria
					dato = String(dato).trim_suffix("_in") + "_out" if String(dato).ends_with("_in") else String(dato).trim_suffix("_out") + "_in"
				_sig[j] = [i, clase, dato]
				cola.append(j)


## Metros aproximados de viaje, para el taxi y los carteles.
static func metros(a: Vector3, za: String, b: Vector3, zb: String) -> float:
	_armar()
	_buscar(b, zb)
	var best := INF
	for e: Array in _entradas(a, za):
		best = minf(best, e[1] + _d[e[0]])
	return best


static func route(a: Vector3, za: String, b: Vector3, zb: String, w: OpenWorld) -> PackedVector3Array:
	_armar()
	if za == "pais" and zb == "pais" and not ViaPlan.on(a) and not ViaPlan.on(b):
		return ShibGraph.of(ShibuyaPlan.wards.pais).route(a, b)
	_buscar(b, zb)
	var n := -1
	var bd := INF
	for e: Array in _entradas(a, za):
		if e.size() > 2 and not e[2]:      # va por una mano sola: sigue hasta la punta
			continue
		if e[1] + _d[e[0]] < bd:
			bd = e[1] + _d[e[0]]
			n = e[0]
	if n < 0:
		return PackedVector3Array()
	var o := _tramo_calle(a, za, n, w, false)
	var guarda := 0
	while _sig[n] != null and guarda < 200:
		guarda += 1
		var s: Array = _sig[n]
		match s[1]:
			"ruta":
				var t: Dictionary = Pais.tramos[s[2]]
				var p := Pais.pts.slice(t.i0, int(t.i1) + 1)
				if t.a != n:
					p.reverse()
				for i in range(0, p.size(), 2):
					o.append(p[i])
				o.append(p[p.size() - 1])
			"via": o.append_array(ViaPlan._part(s[2], 0.0, INF))
			"lugar": o.append_array(_por_calles(_punto(n), _lugar(n), _punto(s[0]), _lugar(s[0]), w))
		n = s[0]
	o.append_array(_tramo_calle(b, zb, n, w, true))
	return o


## Del punto a la red, o al reves con `vuelta`.
static func _tramo_calle(p: Vector3, z: String, n: int, w: OpenWorld, vuelta: bool) -> PackedVector3Array:
	if n == _hub:
		return ViaPlan.from_hub(p, w.graph_of) if vuelta else ViaPlan.to_hub(p, w.graph_of)
	var q := ViaPlan.near(p)
	if ViaPlan.on(p) and not q.is_empty() and q.id != "puente":
		return ViaPlan._part(q.id, 0.0, q.u) if vuelta else ViaPlan._part(q.id, q.u, INF)
	if z == "pais":
		var g: ShibGraph = ShibGraph.of(ShibuyaPlan.wards.pais)
		return g.route(_punto(n), p) if vuelta else g.route(p, _punto(n))
	return _por_calles(_punto(n), _lugar(n), p, z, w) if vuelta else _por_calles(p, z, _punto(n), _lugar(n), w)


## Por las calles de un lugar: con su plano si esta en memoria, o con el resumen de todas las calles del pais.
static func _por_calles(a: Vector3, za: String, b: Vector3, zb: String, w: OpenWorld) -> PackedVector3Array:
	if not ShibuyaPlan.wards[za].is_open() or not ShibuyaPlan.wards[zb].is_open():
		return PaisCalles.route(grupo(za), a, b)
	return w._across(a, b, za, zb) if za != zb else w.graph_of(za).route(a, b)

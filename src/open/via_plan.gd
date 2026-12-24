class_name ViaPlan
extends RefCounted
## Autopista que une la ciudad con los barrios de Tokio: rampa, puente sobre la bahia, isla con parador y dos tubos de una mano por barrio.
## Solo datos y cuentas (sin nodos): por donde pasa, a que altura, que hay cerca de un punto y que camino sigue el GPS.

const STEP := 5.0
const CITY := Vector3(700, 0, 300)          ## esquina de la ciudad donde nace la rampa
const CITY_NODE := Vector2i(14, 8)
const HUB := Vector3(1850, 4.0, 670)        ## centro de la rotonda de la isla
const RING := 24.0
const ISLE := Rect2(1696, 536, 460, 268)    ## plataforma de la isla
const TOWN := Rect2(1716, 804, 196, 118)    ## Hoshimi-cho, pegado al sur de la isla (via_town.gd)
const IY := 4.0                             ## altura de la isla
const DEEP := {"in": -17.0, "out": -8.5}    ## los tubos de ida y vuelta se cruzan a distinta profundidad
const SLOPE := 0.082
const TUBE := 4.6                           ## medio ancho de cada tubo
## Eje del puente: x, z, altura
const BRIDGE := [[700, 300, 0.16], [724, 300, 0.16], [800, 302, 3.2], [850, 318, 6.0], [895, 352, 9.0], [935, 410, 11.5], [975, 480, 13.5], [1030, 560, 16.0], [1100, 625, 19.0], [1180, 660, 22.0], [1260, 670, 25.0], [1340, 670, 26.0], [1430, 670, 24.5], [1520, 670, 19.0], [1610, 670, 11.5], [1680, 670, 5.6], [1720, 670, 4.0], [1826, 670, 4.0]]
const ARMS := {"akihabara": Vector2(150, -60), "shibuya": Vector2(150, 0), "tokio": Vector2(150, 60)}
const LIMIT := 120.0                        ## km/h en la autopista

static var roads: Dictionary = {}           ## id -> {id, ward, way, pts, half, len, open (metros a cielo abierto desde la isla)}
static var _grid: Dictionary = {}
static var _lock := Mutex.new()


static func ensure() -> void:
	_lock.lock()
	if roads.is_empty():
		var c := Curve3D.new()
		for i in BRIDGE.size():
			var p := Vector3(BRIDGE[i][0], BRIDGE[i][2], BRIDGE[i][1])
			var a: Array = BRIDGE[maxi(i - 1, 0)]
			var b: Array = BRIDGE[mini(i + 1, BRIDGE.size() - 1)]
			var t := (Vector3(b[0], b[2], b[1]) - Vector3(a[0], a[2], a[1])).normalized()
			c.add_point(p, -t * p.distance_to(Vector3(a[0], a[2], a[1])) * 0.33, t * p.distance_to(Vector3(b[0], b[2], b[1])) * 0.33)
		var deck := _even(c)
		for i in deck.size():
			if deck[i].x > 1690.0:      # la curva bajaba 15 cm de mas al llegar y el piso de la isla tapaba la calzada
				deck[i].y = maxf(deck[i].y, IY)
		_road("puente", "", "", deck, 9.0)
		ShibuyaPlan.ensure()
		for w: String in ARMS:
			if ShibuyaPlan.wards.has(w):
				_tubes(w)
	_lock.unlock()


static func _even(c: Curve3D) -> PackedVector3Array:
	c.bake_interval = 1.0
	var l := c.get_baked_length()
	var n := maxi(2, roundi(l / STEP))
	var o := PackedVector3Array()
	for i in n + 1:
		o.append(c.sample_baked(l * i / n, true))
	return o


static func _road(id: String, ward: String, way: String, pts: PackedVector3Array, half: float) -> Dictionary:
	var l := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		l.append(l[i - 1] + pts[i].distance_to(pts[i - 1]))
	var h := PackedFloat32Array()
	h.resize(pts.size())
	h.fill(half)
	var r := {"id": id, "ward": ward, "way": way, "pts": pts, "half": h, "at": l, "len": l[l.size() - 1]}
	roads[id] = r
	for i in pts.size():
		var k := Vector2i(floori(pts[i].x / 24.0), floori(pts[i].z / 24.0))
		if not _grid.has(k):
			_grid[k] = []
		_grid[k].append([id, i])
	return r


## Boca del tunel en un barrio: [centro de la calzada, rumbo hacia adentro, medio ancho de la calle].
static func gate(w: String) -> Array:
	var wd: Ward = ShibuyaPlan.wards[w]
	wd.build_streets()
	var g: Array = wd.info.gate
	for s: Dictionary in wd.streets:
		if wd.end_of(s) == g[0]:
			var p := wd.outward(s)
			var u := 0.0
			for i in range(p.size() - 1, 1, -1):
				u += p[i].distance_to(p[i - 1])
				if u >= float(g[1]):
					var f := p[i - 4] - p[i]
					f.y = 0.0
					return [p[i], f.normalized(), float(s.w) * 0.5, s]
	return []


static func _tubes(w: String) -> void:
	var g := gate(w)
	var a := Vector3(ARMS[w].x, 0, ARMS[w].y).normalized()
	var r := Vector3(-a.z, 0, a.x)
	var f: Vector3 = g[1]
	var gr := Vector3(-f.z, 0, f.x)
	var off := maxf(float(g[2]) * 0.5, 2.6)
	var bend: Array = ShibuyaPlan.wards[w].info.get("bend", [])      # puntos de paso bajo la bahia, para llegar de frente a la boca
	for way: String in ["in", "out"]:
		var s := 1.0 if way == "in" else -1.0
		var p: Array = [HUB + a * (RING + 5.0) + r * 5.6 * s, HUB + a * 110.0 + r * 6.4 * s, HUB + a * 330.0 + r * 9.0 * s]
		for i in bend.size():
			var q := Vector3(bend[i].x, 0, bend[i].y)
			var to: Vector3 = Vector3(bend[i + 1].x, 0, bend[i + 1].y) if i + 1 < bend.size() else (g[0] as Vector3) - f * 170.0
			var t := ((to - q) * Vector3(1, 0, 1)).normalized()
			# en la isla se maneja por la derecha y en los barrios por la izquierda: los tubos se cruzan antes de la primera curva, bien abajo
			p.append(q + Vector3(-t.z, 0, t.x) * 9.0 * s * -1.0)
		p.append(g[0] - f * 170.0 - gr * 5.4 * s)
		p.append(g[0] - f * 60.0 - gr * 5.4 * s)
		p.append(g[0] - gr * off * s)
		var c := Curve3D.new()
		for i in p.size():
			var q: Vector3 = p[i]
			q.y = 0.0
			var t: Vector3 = p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
			t = a if i < 3 else f if i > p.size() - 4 else Vector3(t.x, 0, t.z).normalized()
			var d0 := q.distance_to(p[maxi(i - 1, 0)] * Vector3(1, 0, 1))
			var d1 := q.distance_to(p[mini(i + 1, p.size() - 1)] * Vector3(1, 0, 1))
			c.add_point(q, -t * d0 * 0.34, t * d1 * 0.34)
		var pts := _even(c)
		var n := pts.size()
		var y1: float = g[0].y
		var h := PackedFloat32Array()
		for i in n:
			var u := i * STEP
			var v := (n - 1 - i) * STEP
			h.append(maxf(DEEP[way], maxf(IY - maxf(0.0, u - 96.0) * SLOPE, y1 - maxf(0.0, v - 4.0) * SLOPE)))
		for k in 14:
			var o := h.duplicate()
			for i in range(1, n - 1):
				h[i] = (o[i - 1] + o[i] * 2.0 + o[i + 1]) * 0.25
		for i in n:
			pts[i].y = h[i]
		if way == "out":
			pts.reverse()
		var road := _road(w + "_" + way, w, way, pts, TUBE)
		for i in n:      # se angosta hasta el ancho de la calle del barrio
			var v: float = road.len - road.at[i] if way == "in" else road.at[i]
			road.half[i] = minf(TUBE, lerpf(off, 5.4, smoothstep(0.0, 60.0, v)) - 0.3)      # sin pisar el tubo de al lado


## Lo mas cercano de la autopista: {id, i, u (metros desde el comienzo), side (a la derecha +), y, d}. Vacio si no hay nada a menos de ~24 m.
static func near(p: Vector3) -> Dictionary:
	if p.x < 690.0 or roads.is_empty():
		return {}
	var k := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
	var best := {}
	var bd := INF
	for j in range(-1, 2):
		for i in range(-1, 2):
			for e: Array in _grid.get(k + Vector2i(i, j), []):
				var r: Dictionary = roads[e[0]]
				var q: Vector3 = r.pts[e[1]]
				var d := Vector2(q.x - p.x, q.z - p.z).length_squared() + pow((q.y - p.y) * 1.6, 2.0)      # dos tubos se cruzan: manda la altura
				if d < bd:
					bd = d
					best = {"id": e[0], "i": e[1]}
	if best.is_empty():
		return best
	var rd: Dictionary = roads[best.id]
	var i: int = best.i
	var a: Vector3 = rd.pts[maxi(i - 1, 0)]
	var b: Vector3 = rd.pts[mini(i + 1, rd.pts.size() - 1)]
	var f := (b - a) * Vector3(1, 0, 1)
	var fl := f.length()
	f /= maxf(fl, 0.01)
	var v := p - (rd.pts[i] as Vector3)
	var al := v.dot(f)
	best["u"] = clampf(rd.at[i] + al, 0.0, rd.len)
	best["side"] = v.dot(Vector3(-f.z, 0, f.x))
	best["y"] = (rd.pts[i] as Vector3).y + al * (b.y - a.y) / maxf(fl, 0.01)
	best["d"] = absf(best.side)
	best["half"] = rd.half[i]
	best["past"] = absf(al) > STEP * 1.6      # mas alla de una punta
	return best


## Sobre la autopista (rampa, puente o tubos), con los pies a su altura.
static func on(p: Vector3) -> bool:
	if p.x < 704.0:
		return false
	var n := near(p)
	return not n.is_empty() and not n.past and n.d < float(n.half) + 1.6 and p.y > n.y - 2.5 and p.y < n.y + 9.0


static func in_town(p: Vector3) -> bool: return TOWN.has_point(Vector2(p.x, p.z))
static func isle_has(p: Vector3) -> bool: return ISLE.has_point(Vector2(p.x, p.z)) or in_town(p)
static func on_isle(p: Vector3) -> bool: return (ISLE.grow(1.0).has_point(Vector2(p.x, p.z)) or in_town(p)) and p.y > IY - 1.5


## Debajo de un techo: metros recorridos dentro de un tubo, o -1.
static func covered(p: Vector3) -> bool:
	if p.x < HUB.x or p.y > 60.0:
		return false
	var n := near(p)
	return not n.is_empty() and n.id != "puente" and not n.past and n.d < 7.0 and absf(p.y - n.y - 2.0) < 7.5 and open_from(n.id) < _from_isle(n)


static func _from_isle(n: Dictionary) -> float: return n.u if roads[n.id].way == "in" else roads[n.id].len - n.u
## Metros a cielo abierto antes de que empiece el techo.
static func open_from(_id: String) -> float: return 150.0


## Barrio que tiene que estar cargado en ese punto de un tubo; "" del lado de la ciudad; "?" si no esta en un tubo.
static func ward_at(p: Vector3) -> String:
	if p.x < HUB.x:
		return "?"
	var n := near(p)
	if n.is_empty() or n.id == "puente" or n.past or absf(p.y - n.y - 2.0) > 8.0 or n.d > 8.0:
		return "?"
	var r: Dictionary = roads[n.id]
	return r.ward if _from_isle(n) > r.len * 0.5 else ""


## El terreno le hace lugar a la rampa.
static func carve(x: float, z: float, h: float) -> float:
	if x < 716.0 or x > 1000.0 or z < 200.0 or z > 470.0 or h < 0.02:
		return h
	var bd := INF
	var y := 0.0
	for i in BRIDGE.size() - 1:
		var a := Vector2(BRIDGE[i][0], BRIDGE[i][1])
		var b := Vector2(BRIDGE[i + 1][0], BRIDGE[i + 1][1])
		if a.x > 1000.0:
			break
		var q := Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b)
		var d := q.distance_to(Vector2(x, z))
		if d < bd:
			bd = d
			y = lerpf(BRIDGE[i][2], BRIDGE[i + 1][2], a.distance_to(q) / a.distance_to(b))
	return minf(h, lerpf(maxf(y - 1.6, 0.0), h, smoothstep(13.0, 52.0, bd)))


# ---------------------------------------------------------------- GPS

static func _part(id: String, u0: float, u1: float) -> PackedVector3Array:
	var r: Dictionary = roads[id]
	var o := PackedVector3Array()
	u0 = minf(u0, r.len)      # INF es hasta el final; pasarlo a entero da cualquier cosa
	u1 = minf(u1, r.len)
	var i0 := clampi(int(minf(u0, u1) / STEP), 0, r.pts.size() - 1)
	var i1 := clampi(int(maxf(u0, u1) / STEP), 0, r.pts.size() - 1)
	for i in range(i0, i1 + 1, 2):
		o.append(r.pts[i])
	if u1 < u0:
		o.reverse()
	return o


## De un punto cualquiera a la rotonda (o al reves con `back`). `w` = barrio donde esta el punto, "" del lado de la ciudad.
static func to_hub(p: Vector3, w: String, graph: Callable) -> PackedVector3Array:
	var o := PackedVector3Array()
	var n := near(p)
	if on(p) and not n.is_empty():
		var r: Dictionary = roads[n.id]
		if n.id == "puente" or r.way == "out":
			o = _part(n.id, n.u, r.len)
		else:      # va para el otro lado por un tubo de una mano: sale en el barrio y vuelve
			o = _part(n.id, n.u, r.len)
			o.append_array(_part(r.ward + "_out", 0.0, INF))
	elif on_isle(p):
		o.append(p)
	elif w == "":
		o = (graph.call("") as StreetGraph).route(p, CITY)
		o.append_array(_part("puente", 0.0, INF))
	else:
		o = (graph.call(w) as StreetGraph).route(p, roads[w + "_out"].pts[0])
		o.append_array(_part(w + "_out", 0.0, INF))
	o.append(HUB)
	return o


static func from_hub(p: Vector3, w: String, graph: Callable) -> PackedVector3Array:
	var o := PackedVector3Array([HUB])
	if on_isle(p):
		o.append(p)
		return o
	var n := near(p)
	if on(p) and not n.is_empty():
		var r: Dictionary = roads[n.id]
		o.append_array(_part(n.id, r.len, n.u) if n.id == "puente" or r.way == "out" else _part(n.id, 0.0, n.u))
		return o
	if w == "":
		o.append_array(_part("puente", INF, 0.0))
		o.append_array((graph.call("") as StreetGraph).route(CITY, p))
	else:
		o.append_array(_part(w + "_in", 0.0, INF))
		var q: PackedVector3Array = roads[w + "_in"].pts
		o.append_array((graph.call(w) as StreetGraph).route(q[q.size() - 1], p))
	return o

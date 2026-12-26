class_name ViaPlan
extends RefCounted
## Autopista que une Ciudad Neon con el resto del pais: rampa, puente sobre la bahia, isla con parador y, desde ahi, dos salidas de
## doble mano: el tunel bajo el mar que sale al pie del Fuji ("boca") y el gran puente abierto a la bahia de Yokohama ("muelle").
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
const HIGH := {"in": 11.0, "out": 20.0}     ## y los tableros del puente largo, a distinta altura
const SLOPE := 0.082
const TUBE := 4.6                           ## medio ancho de cada tubo
## Eje del puente: x, z, altura
const BRIDGE := [[700, 300, 0.16], [724, 300, 0.16], [800, 302, 3.2], [850, 318, 6.0], [895, 352, 9.0], [935, 410, 11.5], [975, 480, 13.5], [1030, 560, 16.0], [1100, 625, 19.0], [1180, 660, 22.0], [1260, 670, 25.0], [1340, 670, 26.0], [1430, 670, 24.5], [1520, 670, 19.0], [1610, 670, 11.5], [1680, 670, 5.6], [1720, 670, 4.0], [1826, 670, 4.0]]
const ARMS := {"boca": Vector2(150, -60), "muelle": Vector2(150, 0)}
const BENDS := {"boca": [Vector2(2330, 80), Vector2(2200, -1500), Vector2(900, -3000), Vector2(-60, -3720), Vector2(-110, -4300)], "muelle": [Vector2(2400, 560), Vector2(2440, -800), Vector2(2420, -2600)]}
const NAMES := {"boca": ["富士", "Fuji"], "muelle": ["横浜", "Yokohama"]}
const LIMIT := 120.0                        ## km/h en la autopista

static var roads: Dictionary = {}           ## id -> {id, ward, arm, way, pts, half, len, open (metros a cielo abierto desde la isla)}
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
		for w: String in ARMS:
			_tubes(w)
		_huecos()
	_lock.unlock()


const TECHO := 6.0                          ## del asfalto al techo del tubo, por fuera
static var hoyos: Array[PackedVector2Array] = []      ## donde un tubo cruza la superficie del mar: ahi adentro no va agua
static var tubo: PackedVector3Array = []              ## eje de los tubos que van bajo el mar y entran en la ladera


## El mar no entra al tunel: tramos en que el nivel del agua queda entre el asfalto y el techo.
static func _huecos() -> void:
	for id: String in ["boca_in", "boca_out"]:
		var p: PackedVector3Array = roads[id].pts
		for i in p.size() - 1:
			if (roads[id].len - roads[id].at[i] if id == "boca_in" else roads[id].at[i]) > 22.0: tubo.append(p[i])      # en la boca misma el corte ya lo hace Pais.en_tunel
			if minf(p[i].y, p[i + 1].y) > Pais.MAR + 0.12 or maxf(p[i].y, p[i + 1].y) + TECHO < Pais.MAR - 0.6:
				continue
			var a := Vector2(p[i].x, p[i].z)
			var b := Vector2(p[i + 1].x, p[i + 1].z)
			var f := (b - a).normalized()
			var s := Vector2(-f.y, f.x)
			hoyos.append(PackedVector2Array([a - f * 0.4 - s * (roads[id].half[i] + 0.25), b + f * 0.4 - s * (roads[id].half[i + 1] + 0.25), b + f * 0.4 + s * (roads[id].half[i + 1] + 0.25), a - f * 0.4 + s * (roads[id].half[i] + 0.25)]))


## Saca de una malla de agua (plana) lo que cae adentro de los tubos. `o`: donde esta parada la malla.
static func recortar(o: Vector2, v: PackedVector3Array, n: PackedVector3Array, k: PackedColorArray, ix: PackedInt32Array) -> PackedInt32Array:
	if v.is_empty():
		return ix
	var caja := Rect2(Vector2(v[0].x, v[0].z) + o, Vector2.ZERO)
	for q in v:
		caja = caja.expand(Vector2(q.x, q.z) + o)
	for h in hoyos:
		var hb := Rect2(h[0] - o, Vector2.ZERO)
		for q in h: hb = hb.expand(q - o)
		if not caja.intersects(Rect2(hb.position + o, hb.size)):
			continue
		var out := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var tri: Array = [ix[t], ix[t + 1], ix[t + 2]]
			var tb := Rect2(v[tri[0]].x, v[tri[0]].z, 0, 0).expand(Vector2(v[tri[1]].x, v[tri[1]].z)).expand(Vector2(v[tri[2]].x, v[tri[2]].z))
			if not tb.intersects(hb):
				out.append_array(tri)
				continue
			var resto := tri      # lo que queda adentro de los lados ya mirados
			var fuera: Array = []
			for e in 4:
				var a := h[e] - o
				var d := h[(e + 1) % 4] - o - a
				var den: Array = []
				var afu: Array = []
				for i in resto.size():
					var i0: int = resto[i]
					var i1: int = resto[(i + 1) % resto.size()]
					var s0 := d.cross(Vector2(v[i0].x, v[i0].z) - a)
					var s1 := d.cross(Vector2(v[i1].x, v[i1].z) - a)
					(den if s0 >= 0.0 else afu).append(i0)
					if (s0 > 0.0 and s1 < 0.0) or (s0 < 0.0 and s1 > 0.0):
						var u := s0 / (s0 - s1)
						v.append(v[i0].lerp(v[i1], u))
						n.append(n[i0])
						k.append(k[i0].lerp(k[i1], u))
						den.append(v.size() - 1)
						afu.append(v.size() - 1)
				if afu.size() > 2: fuera.append(afu)
				resto = den
				if resto.size() < 3: break
			if resto.size() < 3:      # no lo toca
				out.append_array(tri)
				continue
			for g: Array in fuera:
				for i in range(1, g.size() - 1):
					out.append_array([g[0], g[i], g[i + 1]])
		ix = out
	return ix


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
	var r := {"id": id, "ward": "pais" if ward != "" else "", "arm": ward, "way": way, "pts": pts, "half": h, "at": l, "len": l[l.size() - 1]}
	roads[id] = r
	for i in pts.size():
		var k := Vector2i(floori(pts[i].x / 24.0), floori(pts[i].z / 24.0))
		if not _grid.has(k):
			_grid[k] = []
		_grid[k].append([id, i])
	return r


## Donde la salida `w` llega al pais: [centro de la calzada, rumbo hacia adentro, medio ancho, tramo de ruta, punta del tramo].
static func gate(w: String) -> Array: return Pais.boca(w)


static func _tubes(w: String) -> void:
	var g := gate(w)
	var a := Vector3(ARMS[w].x, 0, ARMS[w].y).normalized()
	var r := Vector3(-a.z, 0, a.x)
	var f: Vector3 = g[1]
	var gr := Vector3(-f.z, 0, f.x)
	var off := 2.6
	var bend: Array = BENDS[w]      # puntos de paso, para llegar de frente a la boca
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
			h.append(minf(HIGH[way], minf(IY + maxf(0.0, u - 60.0) * 0.05, y1 + maxf(0.0, v - 14.0) * 0.05)) if w == "muelle" else maxf(DEEP[way], maxf(IY - maxf(0.0, u - 96.0) * SLOPE, y1 - maxf(0.0, v - 4.0) * SLOPE)))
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


## Descarta rapido lo que no puede estar en la autopista: la ciudad y sus sierras.
static func side(p: Vector3) -> bool: return p.x > 690.0 or p.z < -1700.0


## Lo mas cercano de la autopista: {id, i, u (metros desde el comienzo), side (a la derecha +), y, d}. Vacio si no hay nada a menos de ~24 m.
static func near(p: Vector3) -> Dictionary:
	if not side(p) or roads.is_empty():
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
	if p.x < 704.0 and p.z > -1700.0:
		return false
	var n := near(p)
	return not n.is_empty() and not n.past and n.d < float(n.half) + 1.6 and p.y > n.y - 2.5 and p.y < n.y + 9.0


static func in_town(p: Vector3) -> bool: return TOWN.has_point(Vector2(p.x, p.z))
static func isle_has(p: Vector3) -> bool: return ISLE.has_point(Vector2(p.x, p.z)) or in_town(p)
static func on_isle(p: Vector3) -> bool: return (ISLE.grow(1.0).has_point(Vector2(p.x, p.z)) or in_town(p)) and p.y > IY - 1.5


## Debajo de un techo: metros recorridos dentro de un tubo, o -1.
static func covered(p: Vector3) -> bool:
	if p.x < HUB.x and p.z > -1700.0 or p.y > 60.0:
		return false
	var n := near(p)
	return not n.is_empty() and n.id != "puente" and not n.past and n.d < 7.0 and absf(p.y - n.y - 2.0) < 7.5 and open_from(n.id) < _from_isle(n)


static func _from_isle(n: Dictionary) -> float: return n.u if roads[n.id].way == "in" else roads[n.id].len - n.u
## Metros a cielo abierto antes de que empiece el techo.
static func open_from(id: String) -> float: return INF if id.begins_with("muelle") else 150.0


## Barrio que tiene que estar cargado en ese punto de un tubo; "" del lado de la ciudad; "?" si no esta en un tubo.
static func ward_at(p: Vector3) -> String:
	if p.x < HUB.x and p.z > -1700.0:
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


## De un punto de este lado (o de la autopista misma) a la rotonda.
static func to_hub(p: Vector3, city: Callable) -> PackedVector3Array:
	var o := PackedVector3Array()
	var n := near(p)
	if on(p) and not n.is_empty():
		var r: Dictionary = roads[n.id]
		o = _part(n.id, n.u, r.len)
		if r.way == "in":      # va para el otro lado por una mano sola: sale en la punta y vuelve
			o.append_array(_part(r.arm + "_out", 0.0, INF))
	elif on_isle(p):
		o.append(p)
	else:
		o = (city.call("") as StreetGraph).route(p, CITY)
		o.append_array(_part("puente", 0.0, INF))
	o.append(HUB)
	return o


static func from_hub(p: Vector3, city: Callable) -> PackedVector3Array:
	var o := PackedVector3Array([HUB])
	if on_isle(p):
		o.append(p)
		return o
	var n := near(p)
	if on(p) and not n.is_empty():
		var r: Dictionary = roads[n.id]
		o.append_array(_part(n.id, r.len, n.u) if n.id == "puente" or r.way == "out" else _part(n.id, 0.0, n.u))
		return o
	o.append_array(_part("puente", INF, 0.0))
	o.append_array((city.call("") as StreetGraph).route(CITY, p))
	return o

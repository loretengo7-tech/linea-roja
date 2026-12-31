class_name Ward
extends RefCounted
## Un barrio de Tokio: relieve, calles, senderos, locales y viviendas. Coordenadas locales en metros (x = este, z = sur) y `origin` en el mundo.
## Los datos salen de tools/shibuya (PLATEAU). ShibuyaPlan reparte las consultas al barrio que corresponda.

var id := ""
var info: Dictionary               ## la entrada de ShibuyaPlan.WARDS
var origin: Vector3
## El plano entero. El de los lugares lejanos se lee la primera vez que hace falta y se suelta al irse.
var data: Dictionary:
	get:
		if data.is_empty():
			_read()
		return data
var brief: Dictionary              ## lugares lejanos: solo locales y viviendas (assets/lugares/indice.json)
var streets: Array = []            ## por tramo: {name, main, w, a, b, pts: PackedVector3Array}
var _h: PackedFloat32Array
var _rx: float
var _rn: float
var _g: float
var _nx: int
var _ny: int
var _step: PackedFloat32Array      # muro de contencion en la union con el vecino: cuanto sube en cada columna
var _step_n: float
var _step_up: bool
var _asphalt := {}
var _near := {}


func _init(k: String, i: Dictionary) -> void:
	id = k
	info = i
	origin = i.origin
	brief = i.get("brief", {})
	if brief.is_empty():
		_read()


func is_open() -> bool: return not _h.is_empty()


## Suelta el plano de un lugar lejano.
func close() -> void:
	if brief.is_empty() or not is_open():
		return
	data = {}
	_h.clear()
	streets = []
	_near = {}
	_asphalt = {}
	_doors = []
	ShibGraph._made.erase(id)


func _read() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/plano.json" % id))
	var r: Dictionary = data.relief
	_h = PackedFloat32Array(r.h)
	_rx = r.x
	_rn = r.n
	_g = r.g
	_nx = int(r.nx)
	_ny = int(r.ny)
	if r.has("salto"):
		_step = PackedFloat32Array(r.salto.d)
		_step_n = r.salto.n
		_step_up = r.salto.lado > 0
	for v: Dictionary in ShibMarks.venues(self):      # los locales de adentro de los monumentos van al final: no corren los numeros de los demas
		v["cel"] = data.venues.size()
		data.venues.append(v)


## Altura de la calzada en un punto del mundo.
func height(x: float, z: float) -> float:
	if _h.is_empty():
		_read()
	if z - origin.z > 50.0 and Playa.pisa(self, x, z): return Playa.arena(self, x - origin.x, z - origin.z)
	var gx := clampf((x - origin.x - _rx) / _g, 0.0, _nx - 1.001)
	var gz := clampf((origin.z - z - _rn) / _g, 0.0, _ny - 1.001)
	var i := int(gx)
	var j := int(gz)
	var u := gx - i
	var v := gz - j
	var a := _h[j * _nx + i]
	var b := _h[j * _nx + i + 1]
	var c := _h[(j + 1) * _nx + i]
	var d := _h[(j + 1) * _nx + i + 1]
	var h := a + (b - a) * u + (d - b) * v if u >= v else a + (d - c) * u + (c - a) * v      # los mismos triangulos con que esta dibujado el suelo
	if _step.size() and _rn + j * _g <= _step_n and _step_n < _rn + (j + 1) * _g:      # la celda del muro: escalon, no rampa
		var past := (origin.z - z > _step_n) == _step_up
		var mixed := v if _step_up else 1.0 - v
		h += ((1.0 if past else 0.0) - mixed) * lerpf(_step[i], _step[i + 1], u)
	return h


func at(x: float, z: float, dy := 0.0) -> Vector3:
	return Vector3(origin.x + x, height(origin.x + x, origin.z + z) + dy, origin.z + z)


func cell(p: Vector3) -> Vector2i:
	var c: Array = data.cells
	return Vector2i(floori((p.x - origin.x - float(c[2])) / float(c[4])), floori((origin.z - p.z - float(c[3])) / float(c[4])))


## Adentro de la zona jugable, con `m` metros de margen.
func inside(p: Vector3, m := 0.0) -> bool:
	var r: Array = data.play
	var q := p - origin
	if q.x > float(r[0]) + m and q.x < float(r[2]) - m and q.z > float(r[1]) + m and q.z < float(r[3]) - m:
		return true
	for e: Array in data.get("mas", []):      # la avenida que lo une con el barrio de al lado
		if q.x > float(e[0]) + m and q.x < float(e[2]) - m and q.z > float(e[1]) and q.z < float(e[3]):
			return true
	return false


func build_streets() -> void:
	if not streets.is_empty():
		return
	var n: Array = data.names
	var names: Dictionary = info.get("streets", {})
	for e: Dictionary in data.edges:
		var pts := PackedVector3Array()
		for q: Array in e.p:
			pts.append(at(float(q[0]), float(q[1])))
		streets.append({"name": e.get("n", names.get(e.get("nn", "%s-%s" % [n[e.a], n[e.b]]), info.back)), "main": e.main, "w": float(e.w), "a": int(e.a), "b": int(e.b), "pts": pts})


func lanes() -> Array:
	build_streets()
	return streets


## Las consultas de suelo y de calle mas cercana usan tablas que tardan unos 50 ms en armarse: se hacen con el barrio, repartidas.
func warm(air: Pausa = null) -> void:
	build_streets()
	if not _asphalt.is_empty():
		return
	var o := {}      # baldosas de 2 m cubiertas por las calzadas
	for s: Dictionary in streets:
		if air and air.corto(): await air.sigue
		var r := float(s.w) * 0.5
		var disk: Array[Vector2i] = []
		for dz in range(-int(r / 2.0) - 1, int(r / 2.0) + 2):
			for dx in range(-int(r / 2.0) - 1, int(r / 2.0) + 2):
				if Vector2(dx, dz).length() * 2.0 <= r + 0.6:
					disk.append(Vector2i(dx, dz))
		var last := Vector2i(1 << 30, 0)
		for q: Vector3 in s.pts:
			var c := Vector2i(floori(q.x / 2.0), floori(q.z / 2.0))
			if c != last:      # los puntos van cada medio metro: caen muchos en la misma baldosa
				last = c
				for d in disk:
					o[c + d] = true
	_asphalt = o
	if air and air.corto(): await air.sigue
	nearest_street(origin)


## Calle mas cercana: [indice, punto, distancia].
func nearest_street(p: Vector3, only_main := false) -> Array:
	build_streets()
	if _near.is_empty():      # por baldosas de 40 m: medir contra todas las curvas en cada consulta era caro
		for i in streets.size():
			var q: PackedVector3Array = streets[i].pts
			for k in range(0, q.size(), 3):
				var c := Vector2i(floori(q[k].x / 40.0), floori(q[k].z / 40.0))
				if not _near.has(c):
					_near[c] = []
				_near[c].append([i, k])
	var best := [-1, p, INF]
	var c0 := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
	for r in 6:      # anillos hasta que el proximo ya no puede ganar
		if best[2] < pow(maxf(0.0, (r - 1) * 40.0), 2.0):
			break
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r:
					continue
				for e: Array in _near.get(c0 + Vector2i(i, j), []):
					var s: Dictionary = streets[e[0]]
					if only_main and not s.main:
						continue
					var q: Vector3 = s.pts[e[1]]
					var d := Vector2(q.x - p.x, q.z - p.z).length_squared()
					if d < best[2]:
						best = [e[0], q, d]
	best[2] = sqrt(best[2])
	return best


func street_name(p: Vector3) -> String:
	var s := nearest_street(p)
	return streets[s[0]].name if s[0] >= 0 and s[2] < 45.0 else info.alley


func address(p: Vector3) -> String:
	return "%s %d, %s" % [street_name(p), 1 + absi(int((p.x - origin.x) * 0.5) + int((p.z - origin.z) * 0.3)) % 40, info.name]


## Que se pisa: calzada, callejon o vereda. Lo consultan el jugador y las ruedas.
func surface(p: Vector3) -> String:
	build_streets()
	if Playa.pisa(self, p.x, p.z): return "sand"
	if p.y > height(p.x, p.z) + 0.6:
		return "sidewalk"
	if _asphalt.is_empty():
		warm()
	return "asphalt" if _asphalt.has(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))) else "sidewalk"


func on_crossing(p: Vector3, m := 0.0) -> bool:
	var q := Vector2(p.x - origin.x, p.z - origin.z)
	for c: Array in data.cross:
		if Geometry2D.get_closest_point_to_segment(q, Vector2(c[0], c[1]), Vector2(c[2], c[3])).distance_to(q) < float(c[4]) * 0.5 + m:
			return true
	return false


## Nombre de la punta de una calle que sale del barrio; "" si no sale.
func end_of(s: Dictionary) -> String:
	for q: int in [s.b, s.a]:
		if String(data.names[q]).begins_with("e_"):
			return data.names[q]
	return ""


## Los puntos de una calle que sale del barrio, del centro hacia el borde.
func outward(s: Dictionary) -> PackedVector3Array:
	var p: PackedVector3Array = s.pts
	if String(data.names[s.a]).begins_with("e_") and not String(data.names[s.b]).begins_with("e_"):
		p = p.duplicate()
		p.reverse()
	return p


## Donde cada calle llega al borde del barrio: [punto, nombre de la calle, rumbo hacia adentro, tramo].
func exits() -> Array:
	build_streets()
	var o := []
	for i in streets.size():
		var s: Dictionary = streets[i]
		if end_of(s) == "":
			continue
		var p := outward(s)
		for k in range(p.size() - 2, 1, -1):
			if inside(p[k], 9.0):
				o.append([p[k], s.name, (p[k - 1] - p[k + 1]).normalized(), i])
				break
	return o


func arrival() -> Vector3:
	var s: Vector3 = info.station
	if not brief.is_empty():
		return origin + s + Vector3.UP * 0.2
	return at(s.x, s.z, 0.2)


## Puertas del barrio: locales, torres y casas, para repartos y pasajeros.
var _doors: Array = []
func doors() -> Array:
	if _doors.is_empty():
		for v: Dictionary in CityPlan.venues.values():
			if v.get("zone", "") == id:
				_doors.append(v.out)
		for p: Dictionary in CityPlan.properties.values():
			if p.get("zone", "") == id and p.kind == "house":
				_doors.append(p.entry)
	return _doors


## Suma los locales y las viviendas del barrio a los del resto del mundo.
func register(venues: Dictionary, properties: Dictionary) -> void:
	var pre: Array = info.ids
	var i := 0
	var lobby := {}
	var d := data if brief.is_empty() else brief
	for v: Dictionary in d.venues:
		var o := Vector3(v.ox, 0, v.oz)
		var f := origin + Vector3(v.x, v.y, v.z)
		var vid := "%s_%d" % [pre[0], i]
		i += 1
		var out := origin + Vector3(v.out[0], 0, v.out[1])
		out.y = v.oy if v.has("oy") else height(out.x, out.z)
		var e := {"id": vid, "type": ShibuyaPlan.TYPE.get(v.tema, v.tipo), "name": v.nombre, "block": Vector2i(-99, -99), "building": -1, "side": _side(o), "yaw": atan2(-o.x, -o.z), "front": f, "w": float(v.w), "d": float(v.d), "h": 4.4, "center": f - o * float(v.d) * 0.5, "out": out, "zone": id, "raw": v}
		if v.tema == "barra" and v.tipo == "sushi":
			e.type = "sushi"
		if v.tipo == "lobby":
			e.building = int(info.tower) + int(v.cel)
			lobby[int(v.cel)] = e
		venues[vid] = e
	var n := 0
	for h: Dictionary in d.homes:
		var lb: Dictionary = lobby[int(h.slot)]
		for p: Dictionary in h.pisos:
			var o := Vector3(p.ox, 0, p.oz)
			var st: Array = ShibuyaPlan.FLAT_STYLE[p.tipo]
			var pid := "%s_%d_%d" % [pre[1], int(h.slot), int(p.piso)]
			var price := snappedf(float(ShibuyaPlan.PRICE[p.tipo]) * float(info.get("dear", 1.0)) * (1.0 + float(p.piso) * 0.012) * (1.15 if p.ultimo else 1.0), 500.0)
			properties[pid] = {"id": pid, "name": "%s · %s%s" % [h.torre, ShibuyaPlan.FLAT_NAME[p.tipo], " en el último piso" if p.ultimo else ", piso %d" % int(p.piso)], "template": p.tipo, "style": st[n % st.size()], "price": int(price), "origin": origin + Vector3(p.x, p.y, p.z), "yaw": atan2(-o.x, -o.z), "floor": int(p.piso),
				"building": lb.building, "lobby": lb.id, "address": lb.raw.dir if lb.raw.has("dir") else address(lb.out), "entry": lb.out, "district": info.name, "kind": "flat", "span": 16.0, "block_id": Vector2i(-99, -99), "side": _side(o), "zone": id}
			n += 1
	var c := {}
	for h: Dictionary in d.houses:
		var k: Array = info.get("lots", ShibuyaPlan.LOTS).get(h.kind, ShibuyaPlan.LOTS[h.kind])
		var m: int = c.get(h.kind, 0)
		c[h.kind] = m + 1
		var o := Vector3(h.ox, 0, h.oz)
		var pid := "%s_%s_%d" % [pre[2], h.kind, m]
		var out := origin + Vector3(h.out[0], 0, h.out[1]) + o * 0.6
		out.y = h.oy if h.has("oy") else height(out.x, out.z)
		properties[pid] = {"id": pid, "name": k[1][m % k[1].size()] + (" II" if m >= k[1].size() else ""), "template": k[0], "style": k[3][m % k[3].size()], "price": int((int(k[2]) + m * 12000) * (float(info.dear) if not brief.is_empty() else 1.0)), "origin": origin + Vector3(h.x, h.y, h.z), "yaw": atan2(-o.x, -o.z), "floor": 0, "building": -1, "address": h.dir if h.has("dir") else address(out), "entry": out,
			"district": info.name, "kind": "house", "span": float(h.w), "deep": float(h.d), "zone": id}


static func _side(o: Vector3) -> int:
	return (0 if o.z < 0.0 else 2) if absf(o.z) > absf(o.x) else (1 if o.x > 0.0 else 3)

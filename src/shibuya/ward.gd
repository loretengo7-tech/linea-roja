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
	_despejar()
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


## Correcciones locales sobre el plano horneado, antes de crear cables, sólidos y luces.
## Tipo, índice, posición original y posición nueva. Si cambia el plano, no mover otros objetos.
const DESPEJAR := {
	"shibuya": [
		["pole", 150, 147.45, 171.33, 146.5, 171.79],
		["tree", 69, 277.14, 188.54, 278.67, 187.11],
		["tree", 215, 169.76, -204.07, 170.24, -203.56]
	],
	"akihabara": [
		["lamp", 152, 343.59, 225.13, 336.59, 224.92],
		["lamp", 155, 376.43, 226.13, 383.08, 226.33],
		["lamp", 241, 201.6, -59.37, 202.39, -60.06],
		["lamp", 245, 198.96, -50.69, 199.88, -49.63],
		["lamp", 426, 339.03, 453.82, 337.41, 456.92],
		["pole", 304, -34.42, -141.48, -34.4, -141.86]
	],
	"tokio": [
		["lamp", 94, 62.07, -298.48, 62.61, -300.87],
		["pole", 91, 223.4, 399.19, 223.64, 402.6],
		["pole", 93, 267.69, 385.05, 271.73, 383.99],
		["pole", 141, 188.87, 413.27, 191.25, 416.71],
		["pole", 150, 126.8, 441.54, 131.12, 443.94],
		["pole", 175, -60.92, 394.9, -61.5, 394.51],
		["tree", 130, 188.0, -276.63, 187.73, -278.0]
	],
	"osaka": [
		["pole", 163, 257.65, 364.17, 258.43, 364.26],
		["pole", 180, 298.22, 209.31, 298.46, 209.63],
		["pole", 183, 354.11, 237.27, 354.49, 237.28],
		["pole", 185, 378.21, 240.67, 378.2, 241.05],
		["pole", 234, 88.39, 319.39, 88.41, 319.74],
		["pole", 299, -169.11, 252.15, -169.49, 252.15],
		["pole", 311, -179.67, 336.0, -178.98, 335.62]
	],
	"kioto": [
		["pole", 324, -203.31, -393.83, -202.93, -393.79],
		["pole", 374, -401.29, -365.62, -401.23, -365.24],
		["pole", 477, -292.88, 296.48, -292.9, 296.86]
	],
	"sapporo": [
		["arbol", 149, 380.54, -53.28, 380.52, -53.63],
		["arbol", 167, 415.53, 132.0, 415.76, 131.73],
		["arbol", 170, 398.56, 95.35, 398.4, 95.66]
	],
	"yokohama": [
		["pole", 36, 219.29, 242.27, 218.95, 242.44],
		["pole", 263, -80.61, -21.7, -80.45, -20.96],
		["pole", 264, -53.26, -27.68, -53.18, -27.31]
	],
	"fukuoka": [
		["pole", 161, 365.18, -68.96, 365.06, -68.63],
		["pole", 334, 18.38, 328.71, 18.19, 329.0]
	],
	"kanazawa": [
		["pole", 62, 428.84, -116.78, 426.8, -116.26],
		["pole", 173, 266.43, 381.7, 266.14, 381.89],
		["pole", 353, -236.21, -264.47, -235.85, -264.6],
		["pole", 473, -205.63, 195.25, -206.01, 195.24]
	],
	"furukawa": [
		["pole", 85, 347.31, -22.26, 346.26, -23.19],
		["pole", 116, 117.45, 317.07, 117.76, 317.29],
		["pole", 422, -311.58, -129.91, -312.27, -129.58],
		["pole", 565, 206.37, -212.64, 208.02, -212.04]
	],
	"shirakawa": [
		["pole", 18, -334.44, 143.89, -333.51, 143.4]
	],
	"fuji": [
		["pole", 212, 198.52, 46.34, 198.19, 46.44],
		["pole", 341, -246.74, -19.62, -246.86, -20.31],
		["pole", 363, -351.15, -36.44, -342.79, -40.02],
		["pole", 369, -389.18, 34.61, -389.52, 34.68]
	],
	"takayama": [
		["pole", 662, -169.6, -148.3, -169.04, -145.92]
	],
	"kinosaki": [
		["pole", 65, 398.04, -8.18, 398.21, -8.92],
		["pole", 275, 63.74, -38.09, 64.5, -38.08],
		["pole", 276, 90.65, -37.95, 90.67, -40.23],
		["pole", 360, -351.17, 122.9, -350.54, 122.47],
		["pole", 380, 252.38, 285.38, 252.09, 286.08],
		["pole", 424, -62.13, 25.94, -62.37, 25.28]
	],
	"onomichi": [
		["pole", 70, 378.5, -344.73, 378.2, -344.55],
		["pole", 452, -187.65, 115.78, -187.4, 116.03],
		["pole", 454, -165.56, 130.38, -165.76, 130.06],
		["pole", 504, -273.23, 259.34, -273.32, 259.0]
	],
	"otaru": [
		["pole", 180, 32.14, -268.25, 31.89, -268.49]
	],
	"yotsuya": [
		["pole", 79, -212.77, -118.04, -212.39, -118.01]
	],
	"ouchi": [
		["pole", 260, 31.21, -149.93, 31.52, -149.77]
	],
	"miyama": [
		["pole", 74, 191.79, 100.21, 183.74, 100.3],
		["pole", 85, 37.75, 124.75, 42.05, 122.41],
		["pole", 122, -100.73, 388.54, -100.38, 388.59]
	],
}


func _despejar() -> void:
	for cambio: Array in DESPEJAR.get(id, []):
		var lista: Array = data.props.get(cambio[0], [])
		var i: int = cambio[1] * 4
		if i + 1 < lista.size() and is_equal_approx(lista[i], cambio[2]) and is_equal_approx(lista[i+1], cambio[3]):
			lista[i] = cambio[4]
			lista[i+1] = cambio[5]


func escala_farol(x: float, z: float) -> float:
	# Dos luminarias bajo el viaducto de Shibuya.
	if id == "shibuya" and (Vector2(x,z).is_equal_approx(Vector2(70.61,206.49)) or Vector2(x,z).is_equal_approx(Vector2(87.31,237.33))):
		return 0.80
	return 1.0

class_name ShibuyaPlan
extends RefCounted
## Datos del barrio: relieve, calles, senderos, locales, viviendas. Coordenadas locales en metros (x = este, z = sur) y ORIGIN en el mundo.

const LIVE := true
const ORIGIN := Vector3(6000, 0, 0)

static var data: Dictionary = {}
static var _h := PackedFloat32Array()
static var _r := {}


static func ensure() -> void:
	if not data.is_empty():
		return
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/shibuya/plano.json"))
	_r = data.relief
	_h = PackedFloat32Array(_r.h)


static func here(p: Vector3) -> bool: return p.x > 3000.0


## Altura de la calzada en un punto del mundo.
static func height(x: float, z: float) -> float:
	var gx := clampf((x - ORIGIN.x - float(_r.x)) / float(_r.g), 0.0, float(_r.nx) - 1.001)
	var gz := clampf((-(z - ORIGIN.z) - float(_r.n)) / float(_r.g), 0.0, float(_r.ny) - 1.001)
	var i := int(gx)
	var j := int(gz)
	var u := gx - i
	var v := gz - j
	var w := int(_r.nx)
	return lerpf(lerpf(_h[j * w + i], _h[j * w + i + 1], u), lerpf(_h[(j + 1) * w + i], _h[(j + 1) * w + i + 1], u), v)


static func at(x: float, z: float, dy := 0.0) -> Vector3:
	var p := ORIGIN + Vector3(x, 0, z)
	p.y = height(p.x, p.z) + dy
	return p


static func cell(p: Vector3) -> Vector2i:
	var c: Array = data.cells
	return Vector2i(floori((p.x - ORIGIN.x - float(c[2])) / float(c[4])), floori((ORIGIN.z - p.z - float(c[3])) / float(c[4])))


# ---------------------------------------------------------------- locales y viviendas

## tema -> tipo de lugar (horario, etiqueta e icono del mapa). Lo que no figura usa el tipo del catalogo.
const MAP_RECT := Rect2(-500, -450, 960, 910)      ## lo que cubre mapa.png, en metros desde ORIGIN
const TYPE := {
	"yokocho": "izakaya", "whisky": "izakaya", "discobar": "izakaya", "nabe": "restaurant", "takoyaki": "dulces", "crepes": "dulces", "taiyaki": "dulces", "perlas": "dulces", "helados": "dulces", "dulces": "dulces", "donas": "dulces", "panaderia": "dulces", "wagashi": "dulces",
	"manga": "anime", "mandala": "anime", "shonen": "anime", "idols": "anime", "figuras": "anime", "robots": "anime", "monstruos": "anime", "juguetes": "anime", "consolas": "anime", "retro": "anime", "cartas": "anime", "gacha": "anime", "cosplay": "anime",
	"garras": "arcade", "ritmo": "arcade", "vr": "arcade", "purikura": "arcade", "pachinko": "arcade", "donki": "zakka", "manos": "zakka", "zakka": "zakka", "cienyen": "zakka", "sake": "zakka", "joyas": "zakka", "lentes": "clothes", "libros": "libros", "cruce": "cafe",
	"torre": "discos", "usados": "discos", "instrumentos": "discos", "cosmetica": "pharmacy", "depachika": "supermarket", "discos": "discos", "gimnasio": "gym", "inmobiliaria": "realty", "salon": "barber", "banco": "bank", "camara": "electronics", "fruta": "electronics",
	"kimono": "clothes", "gal": "clothes", "basico": "clothes", "urbano": "clothes", "vintage": "clothes", "zapatillas": "clothes", "nordico": "furniture", "mascotas": "petshop", "ryokan": "hotel", "capsula": "hotel", "livehouse": "club",
}
const HOURS := {"ramen": [10, 28], "sushi": [11, 24], "izakaya": [16, 29], "dulces": [9, 24], "anime": [9, 23], "karaoke": [0, 24], "cine": [9, 26], "mangacafe": [0, 24], "sento": [6, 25], "discos": [10, 23], "zakka": [8, 26], "libros": [9, 23], "flores": [8, 22], "koban": [0, 24], "juku": [8, 22]}
const LABEL := {"ramen": "Ramen", "sushi": "Sushi", "izakaya": "Izakaya", "dulces": "Dulces y meriendas", "anime": "Animé y coleccionables", "karaoke": "Karaoke", "cine": "Cine", "mangacafe": "Café manga", "sento": "Baño público", "discos": "Discos e instrumentos", "zakka": "Tienda de variedades", "libros": "Librería", "flores": "Florería", "koban": "Comisaría de barrio", "juku": "Academia"}
const PRICE := {"tatami": 58000, "otaku": 64000, "modern": 180000, "loft": 135000, "family": 128000, "galeria": 210000, "penthouse": 1350000, "cielo": 5200000}
const FLAT_NAME := {"tatami": "Tatami", "otaku": "Cuarto otaku", "modern": "Semipiso", "loft": "Loft", "family": "Familiar", "galeria": "Galería", "penthouse": "Penthouse", "cielo": "Residencia Cielo"}
const FLAT_STYLE := {"tatami": ["washitsu", "showa"], "otaku": ["otaku", "kawaii"], "modern": ["neon", "luxe", "japandi"], "loft": ["industrial", "showa", "otaku"], "family": ["japandi", "nordic", "kawaii"], "galeria": ["washitsu", "neon", "luxe"], "penthouse": ["luxe", "washitsu", "neon", "japandi"], "cielo": ["luxe"]}
const LOTS := {   ## diseño -> [plantilla, nombres, precio, estilos]
	"machiya": ["kyomachiya", ["Machiya Fuji", "Machiya Suzume", "Machiya Hana"], 285000, ["washitsu", "showa", "japandi"]], "minka": ["minka", ["Minka del Bosque", "Minka Kawa", "Minka Yama"], 460000, ["washitsu", "showa", "washitsu"]],
	"angosta": ["angosta", ["Casa Angosta Neko", "Casa Angosta Mori", "Casa Angosta Sora"], 198000, ["kawaii", "japandi", "otaku"]], "dojo": ["dojo", ["Dōjō Ryū"], 690000, ["washitsu"]], "terreno": ["own", ["Terreno en Shoto"], 96000, ["washitsu"]],
}


## Suma los locales y las viviendas del barrio a los del resto del mundo.
static func register(venues: Dictionary, properties: Dictionary) -> void:
	ensure()
	var i := 0
	var lobby := {}
	for v: Dictionary in data.venues:
		var o := Vector3(v.ox, 0, v.oz)
		var f := ORIGIN + Vector3(v.x, v.y, v.z)
		var id := "sh_%d" % i
		i += 1
		var out := ORIGIN + Vector3(v.out[0], 0, v.out[1])
		out.y = height(out.x, out.z)
		var yaw := atan2(-o.x, -o.z)
		var e := {"id": id, "type": TYPE.get(v.tema, v.tipo), "name": v.nombre, "block": Vector2i(-99, -99), "building": -1, "side": _side(o), "yaw": yaw, "front": f, "w": float(v.w), "d": float(v.d), "h": 4.4, "center": f - o * float(v.d) * 0.5, "out": out, "zone": "shibuya", "raw": v}
		if v.tema == "barra" and v.tipo == "sushi":
			e.type = "sushi"
		if v.tipo == "lobby":
			e.building = 10000 + int(v.cel)
			lobby[int(v.cel)] = e
		venues[id] = e
	var n := 0
	for h: Dictionary in data.homes:
		var lb: Dictionary = lobby[int(h.slot)]
		for p: Dictionary in h.pisos:
			var o := Vector3(p.ox, 0, p.oz)
			var st: Array = FLAT_STYLE[p.tipo]
			var id := "sf_%d_%d" % [int(h.slot), int(p.piso)]
			var price := snappedf(float(PRICE[p.tipo]) * (1.0 + float(p.piso) * 0.012) * (1.15 if p.ultimo else 1.0), 500.0)
			properties[id] = {"id": id, "name": "%s · %s%s" % [h.torre, FLAT_NAME[p.tipo], " en el último piso" if p.ultimo else ", piso %d" % int(p.piso)], "template": p.tipo, "style": st[n % st.size()], "price": int(price), "origin": ORIGIN + Vector3(p.x, p.y, p.z), "yaw": atan2(-o.x, -o.z), "floor": int(p.piso),
				"building": lb.building, "lobby": lb.id, "address": address(lb.out), "entry": lb.out, "district": "Shibuya", "kind": "flat", "span": 16.0, "block_id": Vector2i(-99, -99), "side": _side(o), "zone": "shibuya"}
			n += 1
	var c := {}
	for h: Dictionary in data.houses:
		var k: Array = LOTS[h.kind]
		var m: int = c.get(h.kind, 0)
		c[h.kind] = m + 1
		var o := Vector3(h.ox, 0, h.oz)
		var id := "sc_%s_%d" % [h.kind, m]
		var out := ORIGIN + Vector3(h.out[0], 0, h.out[1]) + o * 0.6
		out.y = height(out.x, out.z)
		properties[id] = {"id": id, "name": k[1][m % k[1].size()] + (" II" if m >= k[1].size() else ""), "template": k[0], "style": k[3][m % k[3].size()], "price": int(k[2]) + m * 12000, "origin": ORIGIN + Vector3(h.x, h.y, h.z), "yaw": atan2(-o.x, -o.z), "floor": 0, "building": -1, "address": address(out), "entry": out,
			"district": "Shibuya", "kind": "house", "span": float(h.w), "deep": float(h.d), "zone": "shibuya"}


static func _side(o: Vector3) -> int:
	return (0 if o.z < 0.0 else 2) if absf(o.z) > absf(o.x) else (1 if o.x > 0.0 else 3)


# ---------------------------------------------------------------- calles

const STREET := {"A-B": "Dogenzaka", "B-Q2": "Bunkamura-dori", "Q2-P": "Bunkamura-dori", "P-e_bk": "Bunkamura-dori", "B-O": "Dogenzaka", "O-M": "Dogenzaka", "O-e_dg": "Dogenzaka", "M-e_246w": "Ruta 246 Tamagawa", "M-U": "Ruta 246 Tamagawa", "U-K": "Ruta 246 Tamagawa", "K-J": "Ruta 246 Aoyama", "J-e_246e": "Ruta 246 Aoyama",
	"J-e_ms": "Meiji-dori", "J-G": "Meiji-dori", "A-G": "Miyamasuzaka", "A-C": "Koen-dori", "C-D": "Koen-dori", "D-E": "Koen-dori", "D-X": "Inokashira-dori", "X-E": "Orugan-zaka", "X-R": "Inokashira-dori", "X-e_xn": "Inokashira-dori", "R-e_ri": "Udagawa-cho", "R-Z": "Spain-zaka", "Z-Q": "Center-gai", "Q-C": "Inokashira-dori", "Q-Q2": "Center-gai",
	"E-F": "Fire-dori", "E-e_kn": "Koen-dori", "F-e_mn": "Meiji-dori", "F-H": "Meiji-dori", "H-G": "Meiji-dori", "F-e_fe": "Cat Street", "G-e_my": "Miyamasuzaka", "K-e_ks": "Sakuragaoka"}
static var streets: Array = []        ## por tramo: {name, main, w, a, b, pts: PackedVector3Array}


static func _streets() -> void:
	if not streets.is_empty():
		return
	ensure()
	var n: Array = data.names
	for e: Dictionary in data.edges:
		var pts := PackedVector3Array()
		for q: Array in e.p:
			pts.append(at(float(q[0]), float(q[1])))
		streets.append({"name": STREET.get("%s-%s" % [n[e.a], n[e.b]], "Udagawa-cho"), "main": e.main, "w": float(e.w), "a": int(e.a), "b": int(e.b), "pts": pts})


## Calle mas cercana: [indice, punto, distancia].
static func nearest_street(p: Vector3, only_main := false) -> Array:
	_streets()
	var best := [-1, p, INF]
	for i in streets.size():
		var s: Dictionary = streets[i]
		if only_main and not s.main:
			continue
		var q: PackedVector3Array = s.pts
		for k in range(0, q.size(), 3):
			var d := Vector2(q[k].x - p.x, q[k].z - p.z).length_squared()
			if d < best[2]:
				best = [i, q[k], d]
	best[2] = sqrt(best[2])
	return best


static func street_name(p: Vector3) -> String:
	var s := nearest_street(p)
	return streets[s[0]].name if s[2] < 45.0 else "Callejones de Shibuya"


static func address(p: Vector3) -> String:
	return "%s %d, Shibuya" % [street_name(p), 1 + absi(int(p.x * 0.5) + int(p.z * 0.3)) % 40]


## Que se pisa: calzada, callejon o vereda. Lo consultan el jugador y las ruedas.
static var _asphalt := {}
static func surface(p: Vector3) -> String:
	_streets()
	if p.y > height(p.x, p.z) + 0.6:
		return "sidewalk"
	if _asphalt.is_empty():      # baldosas de 2 m cubiertas por las calzadas: medir contra las curvas en cada paso era caro
		for s: Dictionary in streets:
			var r := float(s.w) * 0.5
			for i in s.pts.size():
				var q: Vector3 = s.pts[i]
				for dz in range(-int(r / 2.0) - 1, int(r / 2.0) + 2):
					for dx in range(-int(r / 2.0) - 1, int(r / 2.0) + 2):
						if Vector2(dx, dz).length() * 2.0 <= r + 0.6:
							_asphalt[Vector2i(floori(q.x / 2.0) + dx, floori(q.z / 2.0) + dz)] = true
	return "asphalt" if _asphalt.has(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))) else "sidewalk"


static func on_crossing(p: Vector3, m := 0.0) -> bool:
	var q := Vector2(p.x - ORIGIN.x, p.z)
	for c: Array in data.cross:
		var a := Vector2(c[0], c[1])
		if Geometry2D.get_closest_point_to_segment(q, a, Vector2(c[2], c[3])).distance_to(q) < float(c[4]) * 0.5 + m:
			return true
	return false


## Donde cada calle llega al borde del barrio: [punto, nombre de la calle, rumbo hacia adentro].
static func exits() -> Array:
	_streets()
	var o := []
	for i in data.edges.size():
		var s: Dictionary = streets[i]
		if not String(data.names[s.b]).begins_with("e_"):
			continue
		for k in range(s.pts.size() - 2, 1, -1):
			if inside(s.pts[k], 9.0):
				o.append([s.pts[k], s.name, (s.pts[k - 1] - s.pts[k + 1] as Vector3).normalized(), i])
				break
	return o


## Adentro de la zona jugable, con `m` metros de margen.
static func inside(p: Vector3, m := 0.0) -> bool:
	var r: Array = data.play
	return p.x - ORIGIN.x > float(r[0]) + m and p.x - ORIGIN.x < float(r[2]) - m and p.z > float(r[1]) + m and p.z < float(r[3]) - m


const STATION := Vector3(52.0, 0, 6.0)          ## salida Hachiko de la estacion (local)
const HACHIKO := Vector3(33.0, 0, 9.0)


## Puertas del barrio: locales, torres y casas, para repartos y pasajeros.
static func doors() -> Array:
	if _doors.is_empty():
		for v: Dictionary in CityPlan.venues.values():
			if v.get("zone", "") == "shibuya":
				_doors.append(v.out)
		for p: Dictionary in CityPlan.properties.values():
			if p.get("zone", "") == "shibuya" and p.kind == "house":
				_doors.append(p.entry)
	return _doors


static var _doors: Array = []
static func arrival() -> Vector3: return at(STATION.x, STATION.z, 0.2)

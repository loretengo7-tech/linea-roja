class_name ShibuyaPlan
extends RefCounted
## Los barrios de Tokio. `cur` es el que esta cargado; las consultas por un punto del mundo van al barrio donde cae ese punto.

const EDGE := [-8745.0, -7850.0]     ## z donde termina Akihabara y donde empieza Tokio (tools/shibuya/union.py)
## Cada barrio con su lugar en el mundo. `ids`: prefijos de locales, departamentos y casas; no cambian nunca, estan en las partidas guardadas.
const WARDS := {
	"shibuya": {"name": "Shibuya", "jp": "渋谷", "origin": Vector3(2600, 0, -8300), "ids": ["sh", "sf", "sc"], "tower": 10000, "map": Rect2(-500, -450, 960, 910), "station": Vector3(52.0, 0, 6.0), "meet": Vector3(33.0, 0, 9.0),
		"back": "Udagawa-cho", "alley": "Callejones de Shibuya", "streets": STREET, "sub": "El cruce, 122 locales, templos, trenes y departamentos con vista",
		"labels": [["Cruce de Shibuya", 0, -8], ["Center-gai", -70, -72], ["Dogenzaka", -180, 60], ["Maruyamacho", -350, 20], ["Udagawa-cho", -200, -230], ["Shoto", -440, -160], ["Miyamasuzaka", 250, -60], ["Sakuragaoka", 60, 330], ["Hikarie", 250, 40], ["Cat Street", 330, -300], ["Miyashita Park", 110, -300], ["Ruta 246", 180, 165]]},
	"akihabara": {"name": "Akihabara", "jp": "秋葉原", "origin": Vector3(2600, 0, -9300), "ids": ["ak", "af", "ac"], "tower": 20000, "map": Rect2(-500, -480, 960, 940), "station": Vector3(104.0, 0, 14.0), "meet": Vector3(86.0, 0, 34.0),
		"back": "Sotokanda", "alley": "Callejones de Akihabara", "dear": 0.92, "streets": AKIHABARA, "sub": "Electrónica, animé, juegos, cafés meido y dos centros comerciales",
		"labels": [["Chuo-dori", -4, -200], ["Estación Akihabara", 150, 50], ["Santuario Myōjin", -325, -330], ["Canal Kanda", 150, 228], ["Junk Street", 62, -190], ["Puente Manseibashi", -45, 200], ["Sotokanda", -120, -250], ["Kanda", 120, 330], ["Showa-dori", 370, -130], ["UDX", 100, -170], ["Ochanomizu", -390, 150]]},
	"tokio": {"name": "Tokio", "jp": "東京", "origin": Vector3(2600, 0, -7300), "ids": ["tk", "tf", "tc"], "tower": 30000, "map": Rect2(-500, -450, 960, 910), "station": Vector3(394.0, 0, 6.0), "meet": Vector3(366.0, 0, 4.0),
		"back": "Shiba", "alley": "Callejones de Shiba", "dear": 1.15, "streets": TOKIO, "lots": {"terreno": ["own", ["Terreno en Azabu"], 420000, ["washitsu"]]}, "sub": "La torre roja, el templo con su gran puerta, parques y la calle Daimon",
		"labels": [["Torre Akai", -267, -150], ["Templo Zōjō", -14, -26], ["Gran puerta roja", 142, 10], ["Calle Daimon", 280, 8], ["Parque Shiba", 20, 180], ["Avenida Hibiya", 190, -120], ["Azabu", -420, -120], ["Akabanebashi", -290, 240], ["Hamamatsucho", 410, 150], ["Kamiyachō", -430, -330], ["Onarimon", 260, -330]]},
}
const AKIHABARA := {"e_cn-B": "Chuo-dori", "B-A": "Chuo-dori", "A-S": "Chuo-dori", "S-C2": "Chuo-dori", "C2-D": "Chuo-dori", "D-e_cs": "Chuo-dori", "P-e_sn": "Sotokanda-dori", "P-R": "Sotokanda-dori", "R-T": "Shoheibashi", "T-U": "Hongo-dori", "U-D": "Yasukuni-dori", "D-G": "Yasukuni-dori", "G-e_ge": "Yasukuni-dori", "G-e_ss": "Showa-dori", "G-H": "Showa-dori",
	"H-I": "Showa-dori", "I-J": "Showa-dori", "J-e_nn": "Showa-dori", "S-H": "Kanda-gawa", "A-P": "Myojin-dori", "A-X": "Myojin-dori", "X-O": "Myojin-dori", "O-K": "Myojin-dori", "K-I": "Myojin-dori", "P-Y": "Myojin-zaka", "B-W": "Kuramaebashi-dori", "W-M": "Kuramaebashi-dori", "M-L": "Kuramaebashi-dori", "L-J": "Kuramaebashi-dori", "W-X": "Junk Street", "M-O": "Ekimae-dori", "L-K": "Izumi-dori", "L-e_ln": "Izumi-dori",
	"R-S": "Ruta 17", "e_yw-R": "Ruta 17", "T-V2": "Awajicho", "V2-C2": "Awajicho"}
const TOKIO := {"I-B": "Sakurada-dori", "e_sn-I": "Sakurada-dori", "B-e_bs": "Sakurada-dori", "e_gw-B": "Azabu-dori", "I-Q": "Kamiyachō-zaka", "Q-R": "Atago-dori", "R-S": "Onarimon-dori", "S-H1": "Onarimon-dori", "S-e_np": "Atago-dori", "Q-P1": "Paseo de la Torre", "P1-L": "Paseo de la Torre", "L-B": "Paseo de la Torre", "P1-H2": "Senda del Parque", "J1-H1": "Avenida Hibiya", "H1-H2": "Avenida Hibiya", "H2-H3": "Avenida Hibiya", "H3-H4": "Avenida Hibiya",
	"H4-H5": "Avenida Hibiya", "H5-e_hs": "Avenida Hibiya", "B-H5": "Ruta 1 Akabanebashi", "H3-D": "Calle Daimon", "D-e_dm": "Calle Daimon", "J1-D1": "Shimbashi-dori", "D1-e_ne": "Shimbashi-dori", "D1-D2": "Daiichi Keihin", "D2-D": "Daiichi Keihin", "D-D3": "Daiichi Keihin", "D3-D4": "Daiichi Keihin", "D4-e_ds": "Daiichi Keihin", "H1-D2": "Hamamatsu-dori", "H4-D3": "Shibazaki-dori", "H5-D4": "Shiba-dori", "D4-e_de": "Shiba-dori"}
const STREET := {"A-B": "Dogenzaka", "B-Q2": "Bunkamura-dori", "Q2-P": "Bunkamura-dori", "P-e_bk": "Bunkamura-dori", "B-O": "Dogenzaka", "O-M": "Dogenzaka", "O-e_dg": "Dogenzaka", "M-e_246w": "Ruta 246 Tamagawa", "M-U": "Ruta 246 Tamagawa", "U-K": "Ruta 246 Tamagawa", "K-J": "Ruta 246 Aoyama", "J-e_246e": "Ruta 246 Aoyama",
	"J-e_ms": "Meiji-dori", "J-G": "Meiji-dori", "A-G": "Miyamasuzaka", "A-C": "Koen-dori", "C-D": "Koen-dori", "D-E": "Koen-dori", "D-X": "Inokashira-dori", "X-E": "Orugan-zaka", "X-R": "Inokashira-dori", "X-e_xn": "Inokashira-dori", "R-e_ri": "Udagawa-cho", "R-Z": "Spain-zaka", "Z-Q": "Center-gai", "Q-C": "Inokashira-dori", "Q-Q2": "Center-gai",
	"E-F": "Fire-dori", "E-e_kn": "Koen-dori", "F-e_mn": "Meiji-dori", "F-H": "Meiji-dori", "H-G": "Meiji-dori", "F-e_fe": "Cat Street", "G-e_my": "Miyamasuzaka", "K-e_ks": "Sakuragaoka"}
## tema -> tipo de lugar (horario, etiqueta e icono del mapa). Lo que no figura usa el tipo del catalogo.
const TYPE := {
	"yokocho": "izakaya", "whisky": "izakaya", "discobar": "izakaya", "nabe": "restaurant", "takoyaki": "dulces", "crepes": "dulces", "taiyaki": "dulces", "perlas": "dulces", "helados": "dulces", "dulces": "dulces", "donas": "dulces", "panaderia": "dulces", "wagashi": "dulces",
	"manga": "anime", "mandala": "anime", "shonen": "anime", "idols": "anime", "figuras": "anime", "robots": "anime", "monstruos": "anime", "juguetes": "anime", "consolas": "anime", "retro": "anime", "cartas": "anime", "gacha": "anime", "cosplay": "anime",
	"garras": "arcade", "ritmo": "arcade", "vr": "arcade", "purikura": "arcade", "pachinko": "arcade", "donki": "zakka", "manos": "zakka", "zakka": "zakka", "cienyen": "zakka", "sake": "zakka", "joyas": "zakka", "lentes": "clothes", "libros": "libros", "cruce": "cafe",
	"mall": "mall", "componentes": "electronics", "gamer": "electronics", "kebab": "fastfood", "trenes": "anime", "recuerdos": "zakka", "dagashi": "dulces", "torre": "discos", "usados": "discos", "instrumentos": "discos", "cosmetica": "pharmacy", "depachika": "supermarket", "discos": "discos", "gimnasio": "gym", "inmobiliaria": "realty", "salon": "barber", "banco": "bank", "camara": "electronics", "fruta": "electronics",
	"kimono": "clothes", "gal": "clothes", "basico": "clothes", "urbano": "clothes", "vintage": "clothes", "zapatillas": "clothes", "nordico": "furniture", "mascotas": "petshop", "ryokan": "hotel", "capsula": "hotel", "livehouse": "club",
}
const HOURS := {"mall": [9, 22], "ramen": [10, 24], "sushi": [11, 23], "izakaya": [16, 26], "dulces": [9, 21], "anime": [9, 22], "karaoke": [10, 29], "cine": [9, 25], "mangacafe": [0, 24], "sento": [6, 24], "discos": [10, 21], "zakka": [8, 21], "libros": [9, 21], "flores": [8, 22], "koban": [0, 24], "juku": [8, 22]}
const LABEL := {"mall": "Centro comercial", "ramen": "Ramen", "sushi": "Sushi", "izakaya": "Izakaya", "dulces": "Dulces y meriendas", "anime": "Animé y coleccionables", "karaoke": "Karaoke", "cine": "Cine", "mangacafe": "Café manga", "sento": "Baño público", "discos": "Discos e instrumentos", "zakka": "Tienda de variedades", "libros": "Librería", "flores": "Florería", "koban": "Comisaría de barrio", "juku": "Academia"}
const PRICE := {"flat": 300000, "studio": 170000, "capsule": 60000, "duplex": 800000, "tatami": 190000, "otaku": 200000, "modern": 520000, "loft": 400000, "family": 430000, "galeria": 620000, "penthouse": 2400000, "cielo": 8000000}      ## por 150 yenes: un departamento comun, unos 45 millones
const FLAT_NAME := {"flat": "Departamento", "studio": "Monoambiente", "capsule": "Cápsula", "duplex": "Dúplex", "tatami": "Tatami", "otaku": "Cuarto otaku", "modern": "Semipiso", "loft": "Loft", "family": "Familiar", "galeria": "Galería", "penthouse": "Penthouse", "cielo": "Residencia Cielo"}
const FLAT_STYLE := {"flat": ["japandi", "nordic", "kawaii"], "studio": ["otaku", "nordic"], "capsule": ["neon"], "duplex": ["japandi", "luxe"], "tatami": ["washitsu", "showa"], "otaku": ["otaku", "kawaii"], "modern": ["neon", "luxe", "japandi"], "loft": ["industrial", "showa", "otaku"], "family": ["japandi", "nordic", "kawaii"], "galeria": ["washitsu", "neon", "luxe"], "penthouse": ["luxe", "washitsu", "neon", "japandi"], "cielo": ["luxe"]}
const LOTS := {   ## diseño -> [plantilla, nombres, precio, estilos]
	"machiya": ["kyomachiya", ["Machiya Fuji", "Machiya Suzume", "Machiya Hana"], 560000, ["washitsu", "showa", "japandi"]], "minka": ["minka", ["Minka del Bosque", "Minka Kawa", "Minka Yama"], 720000, ["washitsu", "showa", "washitsu"]],
	"angosta": ["angosta", ["Casa Angosta Neko", "Casa Angosta Mori", "Casa Angosta Sora"], 390000, ["kawaii", "japandi", "otaku"]], "dojo": ["dojo", ["Dōjō Ryū"], 980000, ["washitsu"]], "terreno": ["own", ["Terreno en Shoto"], 260000, ["washitsu"]],
}


## Las demas ciudades y pueblos (tools/shibuya/lugares.py), de a uno o dos en memoria. Entre medio esta el campo (src/pais), que es
## un barrio mas para las consultas: "pais".
const TRIO := {"akihabara": Rect2(2100, -9776, 928, 1031), "shibuya": Rect2(2100, -8745, 928, 895), "tokio": Rect2(2100, -7850, 960, 1000)}
static var placas: Dictionary = {}         ## id -> Rect2 que ocupa en el mundo
static var infos: Dictionary = {}          ## WARDS y los lugares lejanos: id -> datos
static var wards: Dictionary = {}
static var cur: Ward
static var ORIGIN: Vector3:
	get: return cur.origin
static var data: Dictionary:
	get: return cur.data
static var streets: Array:
	get:
		cur.build_streets()
		return cur.streets


static func ensure() -> void:
	if not wards.is_empty():
		return
	infos = WARDS.duplicate()
	for e: Dictionary in _far():
		e.origin = Vector3(e.origin[0], 0, e.origin[1])
		e.station = Vector3(e.station[0], e.station[1], e.station[2])
		e["meet"] = e.station
		e["gate"] = []
		e["map"] = Rect2(-480, -420, 960, 840)
		e["lugar"] = true
		infos[e.id] = e
	for k: String in infos:
		placas[k] = TRIO.get(k, Rect2(infos[k].origin.x - 480.0, infos[k].origin.z - 420.0, 960.0, 840.0))
		wards[k] = Ward.new(k, infos[k])
	wards["pais"] = PaisWard.new()
	cur = wards.shibuya


static func _far() -> Array:
	var f := "res://assets/lugares/indice.json"
	return JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else []


static func is_far(id: String) -> bool: return infos.get(id, {}).has("lugar")
static func far_ids() -> Array: return infos.keys().filter(is_far)


## Suelta los planos de los lugares lejanos que no se estan usando.
static func tidy(keep: Array) -> void:
	for k: String in wards:
		if is_far(k) and k not in keep and wards[k] != cur:
			wards[k].close()


static func use(id: String) -> Ward:
	ensure()
	cur = wards[id]
	return cur


## Barrio donde cae un punto del mundo; "" en la isla de Ciudad Neon y "pais" en el campo abierto.
static func zone(p: Vector3) -> String:
	if Pais.en_neon(p.x, p.z):
		return ""
	ensure()
	var q := Vector2(p.x, p.z)
	for k: String in placas:
		if (placas[k] as Rect2).has_point(q):
			return k
	return "pais"


## Metros hasta el borde mas cercano de un lugar, de adentro o de afuera.
static func filo(p: Vector3) -> float:
	var best := INF
	for r: Rect2 in placas.values():
		var x := maxf(r.position.x - p.x, p.x - r.end.x)
		var z := maxf(r.position.y - p.z, p.z - r.end.y)
		best = minf(best, absf(maxf(x, z)) if x < 0.0 or z < 0.0 else Vector2(x, z).length())
	return best


## Metros hasta el limite con otro barrio, y cual es: [distancia, id]. Los limites son avenidas: se cruzan caminando o manejando.
static func border(p: Vector3, from: String) -> Array:
	match from:
		"akihabara": return [absf(p.z - EDGE[0]), "shibuya"]
		"tokio": return [absf(p.z - EDGE[1]), "shibuya"]
		"shibuya": return [absf(p.z - EDGE[0]), "akihabara"] if absf(p.z - EDGE[0]) < absf(p.z - EDGE[1]) else [absf(p.z - EDGE[1]), "tokio"]
	return [INF, ""]


## Tramos que unen dos barrios vecinos, en el sentido de `a` hacia `b`.
static func links(a: String, b: String) -> Array:
	var out := []
	for w: Ward in [wards[a], wards[b]]:
		for l: Dictionary in w.data.get("puentes", []):
			if l.a == a and l.b == b or l.a == b and l.b == a:
				var pts := PackedVector3Array()
				for q: Array in l.p:
					var g := Vector3(w.origin.x + float(q[0]), 0, w.origin.z + float(q[1]))
					g.y = height(g.x, g.z)
					pts.append(g)
				if l.a != a:
					pts.reverse()
				out.append(pts)
	return out


static func here(p: Vector3) -> bool: return not Pais.en_neon(p.x, p.z)


## Lugar mas cercano a un punto y a cuantos metros esta: [id, metros] (0 adentro).
static func cerca(p: Vector3) -> Array:
	ensure()
	var best := ["", INF]
	for k: String in placas:
		var r: Rect2 = placas[k]
		var d := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.z, p.z - r.end.y), 0.0)).length()
		if d < best[1]:
			best = [k, d]
	return best


## Lugar donde buscar locales, clientes o casas desde un punto: si se esta en el campo, el mas cercano.
static func vecino(p: Vector3) -> String:
	var z := zone(p)
	return cerca(p)[0] if z == "pais" else z


static func _mine(x: float, z: float) -> bool: return cur.id != "pais" and (placas[cur.id] as Rect2).has_point(Vector2(x, z))


static func of(p: Vector3) -> Ward:
	ensure()
	return cur if _mine(p.x, p.z) else wards.get(zone(p), cur)


static func name_of(p: Vector3) -> String:
	if not here(p):
		return "Ciudad Neón"
	var w := of(p)
	return (w as PaisWard).region(p) if w is PaisWard else w.info.name


static func loc(p: Vector3) -> Vector2: return Vector2(p.x - cur.origin.x, p.z - cur.origin.z)
static func height(x: float, z: float) -> float: return (cur if _mine(x, z) else of(Vector3(x, 0, z))).height(x, z)
static func at(x: float, z: float, dy := 0.0) -> Vector3: return cur.at(x, z, dy)      ## punto local del barrio cargado
static func cell(p: Vector3) -> Vector2i: return cur.cell(p)
static func inside(p: Vector3, m := 0.0) -> bool: return of(p).inside(p, m)
static func nearest_street(p: Vector3, only_main := false) -> Array: return of(p).nearest_street(p, only_main)
static func street_name(p: Vector3) -> String: return of(p).street_name(p)
static func address(p: Vector3) -> String: return of(p).address(p)
static func surface(p: Vector3) -> String: return of(p).surface(p)
static func on_crossing(p: Vector3, m := 0.0) -> bool: return of(p).on_crossing(p, m)
static func exits() -> Array: return cur.exits()
static func arrival(id := "") -> Vector3: return (wards[id] as Ward if id != "" else cur).arrival()
static func doors(p := Vector3.INF) -> Array: return (cur if p == Vector3.INF and cur.id != "pais" else wards[vecino(p)] if here(p) and p != Vector3.INF else wards.shibuya).doors()


## Suma los locales y las viviendas de los barrios a los del resto del mundo.
static func register(venues: Dictionary, properties: Dictionary) -> void:
	ensure()
	for w: Ward in wards.values():
		w.register(venues, properties)


## Partidas de antes de que hubiera un solo pais: primero Shibuya estaba en x = 6000, despues los tres barrios en x = 3400 y los
## lugares lejanos en una grilla. `nueva`: la partida ya usa las posiciones de ahora.
const VIEJOS := ["osaka", "kioto", "sapporo", "yokohama", "nagoya", "fukuoka", "hiroshima", "kanazawa", "furukawa", "shirakawa", "fuji", "takayama", "ginzan", "kinosaki", "onomichi", "otaru", "kamakura", "yotsuya", "suwa"]
static func moved(p: Vector3) -> Vector3:
	ensure()
	if p.x > 5000.0 and p.x < 6800.0:
		p = p - Vector3(6000, 0, 0) + Vector3(3400, 0, 640)
	if p.x > 6800.0:
		var i := clampi(roundi((p.x - 7600.0) / 1800.0), 0, 4)
		var j := clampi(roundi((p.z + 2700.0) / 1800.0), 0, 3)
		var k: String = VIEJOS[mini(j * 5 + i, VIEJOS.size() - 1)]
		return p - Vector3(7600.0 + 1800.0 * i, 0, -2700.0 + 1800.0 * j) + infos[k].origin if infos.has(k) else arrival("shibuya")
	if p.x > 2900.0:
		return p + Vector3(-800, 0, -8940)
	return p if p.x < 2350.0 else ViaPlan.HUB + Vector3(0, 0.3, -40)      # estaba dentro de un tunel que ya no va por ahi

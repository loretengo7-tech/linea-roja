class_name ShibuyaPlan
extends RefCounted
## Los barrios de Tokio. `cur` es el que esta cargado; las consultas por un punto del mundo van al barrio donde cae ese punto.

const ZONE_X := 2350.0             ## al este de aca (dentro de los tuneles) empieza Tokio; igual que en shaders/city.gdshaderinc
## Cada barrio con su lugar en el mundo. `ids`: prefijos de locales, departamentos y casas; no cambian nunca, estan en las partidas guardadas.
const WARDS := {
	"shibuya": {"name": "Shibuya", "jp": "渋谷", "origin": Vector3(3400, 0, 640), "ids": ["sh", "sf", "sc"], "tower": 10000, "map": Rect2(-500, -450, 960, 910), "station": Vector3(52.0, 0, 6.0), "meet": Vector3(33.0, 0, 9.0), "gate": ["e_dg", 14.0], "bend": [Vector2(2560, 930), Vector2(2720, 1140)],
		"back": "Udagawa-cho", "alley": "Callejones de Shibuya", "streets": STREET, "sub": "El cruce, 122 locales, templos, trenes y departamentos con vista",
		"labels": [["Cruce de Shibuya", 0, -8], ["Center-gai", -70, -72], ["Dogenzaka", -180, 60], ["Maruyamacho", -350, 20], ["Udagawa-cho", -200, -230], ["Shoto", -440, -160], ["Miyamasuzaka", 250, -60], ["Sakuragaoka", 60, 330], ["Hikarie", 250, 40], ["Cat Street", 330, -300], ["Miyashita Park", 110, -300], ["Ruta 246", 180, 165]]},
}
const STREET := {"A-B": "Dogenzaka", "B-Q2": "Bunkamura-dori", "Q2-P": "Bunkamura-dori", "P-e_bk": "Bunkamura-dori", "B-O": "Dogenzaka", "O-M": "Dogenzaka", "O-e_dg": "Dogenzaka", "M-e_246w": "Ruta 246 Tamagawa", "M-U": "Ruta 246 Tamagawa", "U-K": "Ruta 246 Tamagawa", "K-J": "Ruta 246 Aoyama", "J-e_246e": "Ruta 246 Aoyama",
	"J-e_ms": "Meiji-dori", "J-G": "Meiji-dori", "A-G": "Miyamasuzaka", "A-C": "Koen-dori", "C-D": "Koen-dori", "D-E": "Koen-dori", "D-X": "Inokashira-dori", "X-E": "Orugan-zaka", "X-R": "Inokashira-dori", "X-e_xn": "Inokashira-dori", "R-e_ri": "Udagawa-cho", "R-Z": "Spain-zaka", "Z-Q": "Center-gai", "Q-C": "Inokashira-dori", "Q-Q2": "Center-gai",
	"E-F": "Fire-dori", "E-e_kn": "Koen-dori", "F-e_mn": "Meiji-dori", "F-H": "Meiji-dori", "H-G": "Meiji-dori", "F-e_fe": "Cat Street", "G-e_my": "Miyamasuzaka", "K-e_ks": "Sakuragaoka"}
## tema -> tipo de lugar (horario, etiqueta e icono del mapa). Lo que no figura usa el tipo del catalogo.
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
	for k: String in WARDS:
		wards[k] = Ward.new(k, WARDS[k])
	cur = wards.shibuya


static func use(id: String) -> Ward:
	ensure()
	cur = wards[id]
	return cur


## Barrio donde cae un punto del mundo; "" en la ciudad, la autopista y las afueras.
static func zone(p: Vector3) -> String:
	if p.x < ZONE_X:
		return ""
	var best := ""
	var d := INF
	for k: String in WARDS:
		var o: Vector3 = WARDS[k].origin
		var q := Vector2(o.x - p.x, o.z - p.z).length_squared()
		if q < d:
			d = q
			best = k
	return best


static func here(p: Vector3) -> bool: return p.x > ZONE_X


static func of(p: Vector3) -> Ward:
	ensure()
	if absf(p.z - cur.origin.z) < 700.0:
		return cur
	return wards.get(zone(Vector3(maxf(p.x, ZONE_X + 1.0), 0, p.z)), cur)


static func name_of(p: Vector3) -> String: return of(p).info.name if here(p) else "Ciudad Neón"


static func loc(p: Vector3) -> Vector2: return Vector2(p.x - cur.origin.x, p.z - cur.origin.z)
static func height(x: float, z: float) -> float: return (cur if absf(z - cur.origin.z) < 700.0 else of(Vector3(x, 0, z))).height(x, z)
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
static func doors(p := Vector3.INF) -> Array: return (cur if p == Vector3.INF else of(p)).doors()


## Suma los locales y las viviendas de los barrios a los del resto del mundo.
static func register(venues: Dictionary, properties: Dictionary) -> void:
	ensure()
	for w: Ward in wards.values():
		w.register(venues, properties)


## Partidas de antes de unir los mapas: Shibuya estaba en x = 6000.
const OLD := Vector3(6000, 0, 0)
static func moved(p: Vector3) -> Vector3:
	return p - OLD + WARDS.shibuya.origin if p.x > 5000.0 else p

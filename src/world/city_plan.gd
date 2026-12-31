class_name CityPlan
extends RefCounted
## Plano determinista de Ciudad Neon. No crea nodos: describe manzanas, edificios, locales, propiedades y calles.
## Todo lo demas (constructor de sectores, mapa, GPS, trafico, trabajos) lee de aca, asi nunca se contradicen.

const SEED := 20451
const PITCH := 100.0
const NX := 14
const NZ := 9
const X0 := -700.0
const Z0 := -500.0
const ROAD := 9.0            ## medio ancho de calzada
const WALK := 13.5           ## medio ancho hasta la linea de edificacion
const COAST_Z := 400.0
const WATER_Y := -1.6
const MAP := [
	"IIIAARRRRRYYYY",
	"IIIAARRRRRYYYY",
	"LLRRARDDDNYYYY",
	"LLRRDDDDDNNRRI",
	"LLLPDDCCDNNRRI",
	"LLLPDDCCDNNRRR",
	"RRRRDDDDDNNRRR",
	"RRRRRDDDNNRRRR",
	"HHHHHHHHHHHMMM"]
const DISTRICTS := {"C": "Núcleo", "D": "Centro", "N": "Distrito Neón", "R": "Barrio Residencial", "L": "Altos del Lago", "I": "Zona Industrial", "A": "Distrito Automotor", "P": "Parque Central", "H": "Costanera", "M": "Marina y Puerto", "Y": "Aeropuerto"}

## Usos fijos de manzana (columna, fila)
const SPECIAL := {
	Vector2i(8, 6): "hospital", Vector2i(3, 0): "dealer_new", Vector2i(4, 0): "dealer_lux", Vector2i(3, 1): "workshop", Vector2i(4, 1): "used_cars", Vector2i(4, 2): "gas",
	Vector2i(2, 6): "gas", Vector2i(12, 6): "gas", Vector2i(9, 1): "gas", Vector2i(0, 1): "depot", Vector2i(1, 0): "warehouse", Vector2i(2, 0): "warehouse", Vector2i(0, 0): "warehouse", Vector2i(1, 1): "warehouse", Vector2i(2, 1): "busdepot",
	Vector2i(13, 3): "warehouse", Vector2i(13, 4): "warehouse", Vector2i(3, 4): "park", Vector2i(3, 5): "park", Vector2i(12, 7): "plaza", Vector2i(1, 7): "school", Vector2i(6, 1): "houses", Vector2i(8, 0): "houses", Vector2i(12, 5): "houses", Vector2i(2, 3): "houses", Vector2i(0, 7): "houses", Vector2i(5, 1): "plaza",
	Vector2i(11, 8): "marina", Vector2i(12, 8): "port", Vector2i(13, 8): "port",
}
## Locales: tipo, nombre, manzana, lado de calle (0 norte -Z, 1 este +X, 2 sur +Z, 3 oeste -X)
const VENUES := [
	["bank", "Banco Meridiano", 6, 5, 2], ["bank", "Banco Meridiano · Barrio", 11, 3, 3], ["bank", "Banco Meridiano · Costa", 5, 8, 2],
	["supermarket", "Mercado Sur", 5, 0, 2], ["supermarket", "Mercado Neo", 7, 6, 2], ["supermarket", "Mercado Costa", 3, 8, 0], ["supermarket", "Mercado Este", 11, 6, 3],
	["convenience", "Kiosco 24", 6, 0, 3], ["convenience", "Kiosco Neón", 9, 4, 3], ["convenience", "Kiosco Puerto", 10, 8, 0], ["convenience", "Kiosco Centro", 4, 6, 2], ["convenience", "Kiosco Alto", 2, 2, 2],
	["clothes", "Hilo & Acero", 7, 3, 2], ["clothes", "Trama Urbana", 9, 5, 3], ["clothes", "Atelier Ónix", 7, 4, 2], ["furniture", "Casa Forma", 5, 4, 1], ["furniture", "Mueblería Sur", 11, 4, 3],
	["electronics", "Voltio Electrónica", 8, 5, 3], ["electronics", "Circuito", 10, 3, 0], ["pharmacy", "Farmacia Vital", 7, 0, 2], ["pharmacy", "Farmacia Centro", 6, 3, 2], ["pharmacy", "Farmacia Este", 13, 6, 3],
	["hardware", "Ferretería El Tornillo", 11, 7, 0], ["petshop", "Patitas", 3, 6, 0], ["petshop", "Mundo Mascota", 9, 0, 2], ["vet", "Veterinaria San Roque", 3, 7, 0],
	["fastfood", "Turbo Burger", 6, 0, 2], ["fastfood", "Turbo Burger Centro", 5, 5, 1], ["fastfood", "Ramen Kuro", 10, 5, 0], ["fastfood", "Turbo Burger Costa", 7, 8, 0], ["restaurant", "Fuego Lento", 8, 3, 2], ["restaurant", "Altamar", 6, 8, 2], ["restaurant", "Trattoria Luna", 4, 4, 2],
	["cafe", "Café Órbita", 6, 4, 0], ["cafe", "Café Esquina", 7, 1, 2], ["cafe", "Café del Muelle", 9, 8, 2], ["bar", "Bar Voltaje", 9, 3, 1], ["club", "Club Prisma", 10, 4, 3], ["club", "Club Vértigo", 9, 6, 1],
	["hotel", "Hotel Cápsula", 10, 6, 3], ["hotel", "Gran Hotel Núcleo", 7, 5, 1], ["hotel", "Hotel Marea", 4, 8, 2], ["gym", "Hierro Gym", 8, 1, 2], ["gym", "Pulso Fitness", 4, 5, 0],
	["realty", "Inmobiliaria Horizonte", 6, 6, 0], ["realty", "Inmobiliaria Costa", 8, 8, 0], ["jobcenter", "Oficina de Empleo", 5, 2, 2], ["office", "Corporación Nexo", 6, 2, 2], ["barber", "Barbería Filo", 9, 7, 0], ["barber", "Estudio Capilar", 5, 6, 2],
	["arcade", "Arcade Píxel", 9, 2, 3], ["restoration", "Restauraciones Clásicas", 10, 7, 0], ["clinic", "Clínica del Barrio", 5, 7, 2], ["cityhall", "Municipalidad", 8, 4, 3], ["business", "Local en alquiler", 7, 7, 2], ["security", "Domótica Hogar Seguro", 7, 2, 2],
]
const HOURS := {"bank": [8, 17], "supermarket": [8, 22], "convenience": [0, 24], "clothes": [9, 21], "furniture": [9, 20], "electronics": [9, 21], "pharmacy": [8, 23], "hardware": [8, 19], "petshop": [9, 20], "vet": [8, 20], "fastfood": [9, 23], "restaurant": [11, 23],
	"cafe": [6, 22], "bar": [18, 28], "club": [20, 30], "hotel": [0, 24], "gym": [6, 23], "realty": [9, 18], "jobcenter": [8, 18], "office": [7, 20], "barber": [9, 20], "arcade": [10, 26], "restoration": [9, 19], "clinic": [0, 24], "cityhall": [8, 17], "business": [0, 24], "security": [9, 19],
	"hospital": [0, 24], "dealer_new": [9, 20], "dealer_lux": [9, 20], "used_cars": [9, 20], "workshop": [9, 19], "gas": [0, 24], "marina": [7, 21], "airport": [0, 24], "depot": [6, 22], "busdepot": [5, 24], "heliport": [7, 22], "racing": [0, 24], "lobby": [0, 24], "carwash": [0, 24], "parks": [7, 19], "taxi": [0, 24], "school": [8, 22], "garaje": [0, 24]}
const VENUE_LABEL := {"bank": "Banco", "supermarket": "Supermercado", "convenience": "Kiosco 24 h", "clothes": "Ropa", "furniture": "Mueblería", "electronics": "Electrónica", "pharmacy": "Farmacia", "hardware": "Ferretería", "petshop": "Mascotas", "vet": "Veterinaria", "fastfood": "Comida rápida", "restaurant": "Restaurante",
	"cafe": "Café", "bar": "Bar", "club": "Discoteca", "hotel": "Hotel", "gym": "Gimnasio", "realty": "Inmobiliaria", "jobcenter": "Oficina de empleo", "office": "Oficinas", "barber": "Peluquería", "arcade": "Arcade", "restoration": "Restauración", "clinic": "Clínica", "cityhall": "Municipalidad", "business": "Local comercial", "security": "Domótica",
	"hospital": "Hospital", "dealer_new": "Concesionario", "dealer_lux": "Concesionario de lujo", "used_cars": "Autos usados", "workshop": "Taller", "gas": "Estación de servicio", "marina": "Marina", "airport": "Aeropuerto", "depot": "Centro logístico", "busdepot": "Terminal de colectivos", "heliport": "Helipuerto", "racing": "Club de carreras", "lobby": "Edificio", "carwash": "Lavadero", "parks": "Parques y Jardines", "taxi": "Parada de taxis", "school": "Instituto", "garaje": "Garaje propio"}
## Propiedades en edificios: id, nombre, manzana, lado, plantilla, piso, precio
const FLATS := [      ## id, nombre, manzana, lado, distribucion, piso (-1 = ultimo), precio, estilo
	["room_start", "Habitación en Pensión Alba", 5, 0, 3, "room", 3, 18000, "boho"], ["studio_1", "Monoambiente Barrio Norte", 7, 0, 3, "studio", 6, 30000, "nordic"], ["studio_2", "Cápsula Neón", 9, 4, 1, "capsule", 9, 38000, "neon"],
	["flat_1", "Departamento Este", 11, 3, 1, "flat", 7, 62000, "nordic"], ["flat_2", "Departamento Sur", 4, 7, 2, "flat", 10, 74000, "japandi"], ["loft_1", "Loft Industrial", 9, 5, 1, "loft", 5, 120000, "industrial"], ["loft_2", "Loft Prisma", 10, 3, 1, "loft", 12, 145000, "neon"],
	["modern_1", "Departamento Vista Centro", 5, 3, 3, "modern", 24, 210000, "luxe"], ["modern_2", "Residencias Marea", 2, 8, 2, "modern", 14, 240000, "coastal"], ["pent_1", "Penthouse Cénit", 5, 5, 3, "penthouse", -1, 1000000, "luxe"], ["pent_2", "Penthouse Núcleo", 7, 4, 1, "penthouse", -1, 1850000, "neon"], ["pent_3", "Penthouse Horizonte", 8, 8, 2, "penthouse", -1, 1350000, "japandi"],
	["sakura_1", "Torre Sakura · Estudio", 10, 5, 2, "studio", 6, 45000, "japandi"], ["faro_1", "Edificio Faro · 2 ambientes", 12, 4, 0, "flat", 4, 58000, "coastal"], ["merid_1", "Torre Meridiano · Semipiso", 8, 5, 1, "modern", 18, 255000, "industrial"], ["volt_1", "Residencias Voltaje · Loft", 9, 6, 2, "loft", 9, 165000, "neon"],
]
## Mas unidades en los mismos edificios (se eligen en el ascensor): id, nombre, unidad vecina, distribucion, piso, precio, estilo
const UNITS := [
	["flat_4", "Departamento Alba", "room_start", "flat", 9, 66000, "boho"], ["loft_3", "Loft Alba", "room_start", "loft", 14, 128000, "nordic"], ["studio_3", "Monoambiente Olmo", "studio_1", "studio", 8, 33000, "boho"], ["family_3", "Departamento Olmo", "studio_1", "family", 10, 98000, "classic"],
	["capsule_2", "Cápsula Sakura", "studio_2", "capsule", 12, 41000, "japandi"], ["duplex_1", "Dúplex Neón", "studio_2", "duplex", 20, 320000, "neon"], ["family_1", "Departamento Familiar Este", "flat_1", "family", 10, 105000, "nordic"], ["duplex_2", "Dúplex del Este", "flat_1", "duplex", 14, 285000, "japandi"],
	["modern_3", "Departamento Sur Premium", "flat_2", "modern", 14, 228000, "classic"], ["loft_4", "Loft Galería", "loft_1", "loft", 14, 150000, "boho"], ["pent_4", "Penthouse Fundición", "loft_1", "penthouse", -1, 1250000, "industrial"], ["family_2", "Departamento Prisma", "loft_2", "family", 8, 118000, "industrial"], ["pent_5", "Ático Prisma", "loft_2", "penthouse", -1, 1180000, "boho"],
	["modern_4", "Semipiso Vista Centro", "modern_1", "modern", 20, 205000, "japandi"], ["duplex_3", "Dúplex Vista Centro", "modern_1", "duplex", 26, 390000, "luxe"], ["pent_6", "Penthouse Vista Centro", "modern_1", "penthouse", -1, 1550000, "classic"], ["flat_5", "Departamento Marea", "modern_2", "flat", 8, 92000, "coastal"], ["pent_7", "Penthouse Marea", "modern_2", "penthouse", -1, 1290000, "coastal"],
	["modern_5", "Residencia Cénit", "pent_1", "modern", 22, 262000, "luxe"], ["duplex_4", "Dúplex Cénit", "pent_1", "duplex", 30, 460000, "classic"], ["modern_6", "Suite Núcleo", "pent_2", "modern", 40, 340000, "neon"], ["duplex_5", "Dúplex Núcleo", "pent_2", "duplex", 55, 720000, "industrial"], ["family_4", "Departamento Costanera", "pent_3", "family", 8, 139000, "coastal"], ["duplex_6", "Dúplex Horizonte", "pent_3", "duplex", 12, 360000, "coastal"],
	["sakura_2", "Torre Sakura · Familiar", "sakura_1", "family", 11, 132000, "japandi"], ["sakura_3", "Torre Sakura · Penthouse", "sakura_1", "penthouse", -1, 1420000, "japandi"], ["faro_2", "Edificio Faro · Familiar", "faro_1", "family", 6, 99000, "classic"], ["faro_3", "Edificio Faro · Dúplex", "faro_1", "duplex", -1, 268000, "nordic"],
	["merid_2", "Torre Meridiano · Cápsula", "merid_1", "capsule", 7, 47000, "industrial"], ["merid_3", "Torre Meridiano · Penthouse", "merid_1", "penthouse", -1, 1720000, "luxe"], ["volt_2", "Residencias Voltaje · Cápsula", "volt_1", "capsule", 6, 39000, "neon"], ["volt_3", "Residencias Voltaje · Ático", "volt_1", "penthouse", -1, 1150000, "neon"],
]
const HOUSES := {   ## id: nombre, manzana, parcela 0-3, distribucion ("own" = terreno para construir), precio, estilo
	"house_1": ["Casa Los Tilos", 6, 1, 0, "house", 165000, "classic"], "house_2": ["Casa del Pasaje", 12, 5, 1, "house", 178000, "nordic"], "house_3": ["Casa Moderna Norte", 8, 0, 2, "modern_house", 250000, "luxe"], "house_4": ["Casa Moderna Arce", 2, 3, 1, "modern_house", 285000, "japandi"],
	"villa_1": ["Residencia Ámbar", 1, 3, 0, "villa", 620000, "luxe"], "mansion_1": ["Mansión del Lago", 0, 4, 3, "mansion", 3000000, "classic"], "mansion_2": ["Mansión Obsidiana", 1, 5, 2, "mansion", 4200000, "luxe"], "mansion_3": ["Mansión Aurora", 0, 2, 1, "mansion", 3600000, "coastal"],
	"tiny_1": ["Casa Container Olmo", 6, 1, 1, "tiny", 59000, "industrial"], "town_1": ["Casa Dos Plantas Cedro", 6, 1, 3, "townhouse", 214000, "nordic"], "machiya_1": ["Casa Japonesa Hanami", 8, 0, 0, "machiya", 238000, "japandi"], "patio_1": ["Casa del Patio", 8, 0, 3, "patio_house", 196000, "boho"],
	"town_2": ["Casa Dos Plantas Onda", 12, 5, 0, "townhouse", 226000, "classic"], "patio_2": ["Casa Jardín Interior", 12, 5, 2, "patio_house", 204000, "coastal"], "tiny_2": ["Casa Container Mar", 0, 7, 0, "tiny", 64000, "coastal"], "town_3": ["Casa Esquina Faro", 0, 7, 3, "townhouse", 232000, "industrial"],
	"machiya_2": ["Casa Japonesa Tsuki", 2, 3, 2, "machiya", 268000, "japandi"], "villa_2": ["Villa Neón", 2, 3, 0, "villa", 690000, "neon"], "villa_3": ["Villa Lago Norte", 1, 4, 1, "villa", 740000, "coastal"], "mansion_4": ["Mansión Kintsugi", 1, 2, 2, "mansion", 3900000, "japandi"],
	"lot_1": ["Terreno en Calle Olmo", 6, 1, 2, "own", 42000, "nordic"], "lot_2": ["Terreno en Calle Onda", 12, 5, 3, "own", 48000, "nordic"], "lot_3": ["Terreno en Barrio Oeste", 0, 7, 1, "own", 45000, "nordic"], "lot_4": ["Terreno en Altos del Lago", 1, 3, 2, "own", 96000, "luxe"], "lot_5": ["Terreno Mirador del Lago", 0, 3, 3, "own", 120000, "luxe"],
}
## Propiedades fuera de la ciudad (posicion libre): id: nombre, x, z, orientacion, distribucion, precio, estilo
const RURAL := {
	"beach_1": ["Casa de Playa Coral", -640.0, 452.0, PI, "beach_house", 390000, "coastal"], "beach_2": ["Casa de Playa Duna", -560.0, 452.0, PI, "beach_house", 420000, "boho"],
	"cabin_1": ["Cabaña del Bosque", -260.0, -920.0, 0.4, "cabin", 88000, "cabin"], "cabin_2": ["Cabaña Mirador", 210.0, -1180.0, -2.2, "cabin", 125000, "cabin"],
}

static var _ready := false
static var blocks: Dictionary = {}       ## Vector2i -> {kind, district, buildings, lots}
static var buildings: Array[Dictionary] = []
static var venues: Dictionary = {}       ## id -> local
static var properties: Dictionary = {}   ## id -> propiedad
static var parked: Array = []            ## plazas de estacionamiento en calle: [pos, yaw]
static var landmarks: Dictionary = {}    ## nombre -> posicion


static func ensure() -> void:
	if _ready:
		return
	_ready = true
	for j in NZ:
		for i in NX:
			_make_block(i, j)
	_assign_venues()
	_assign_flats()
	_houses()
	_rural()
	_landmarks()
	ShibuyaPlan.ensure()
	ShibuyaPlan.register(venues, properties)
	ViaIsle.register(venues)


static func district_at(p: Vector3) -> String:
	if ViaPlan.on_isle(p):
		return "Hoshimi-chō" if ViaPlan.in_town(p) else "Isla Umihoshi"
	if ViaPlan.on(p):
		return "Autopista de la Bahía"
	if ShibuyaPlan.here(p):
		return ShibuyaPlan.name_of(p)
	if p.z > COAST_Z + WALK:
		return "Playa Coral"
	if p.z < Z0 - 20.0 or absf(p.x) > 720.0:
		return "Sierras del Norte"
	return DISTRICTS[MAP[clampi(int((p.z - Z0) / PITCH), 0, NZ - 1)][clampi(int((p.x - X0) / PITCH), 0, NX - 1)]]


static func block_at(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - X0) / PITCH), floori((p.z - Z0) / PITCH))


static func node(i: int, j: int) -> Vector3:
	return Vector3(X0 + i * PITCH, 0, Z0 + j * PITCH)


static func center(b: Vector2i) -> Vector3:
	return Vector3(X0 + (b.x + 0.5) * PITCH, 0, Z0 + (b.y + 0.5) * PITCH)


static func in_city(p: Vector3, margin := 0.0) -> bool:
	return p.x > X0 - WALK - margin and p.x < X0 + NX * PITCH + WALK + margin and p.z > Z0 - WALK - margin and p.z < COAST_Z + WALK + margin


## Tramo entre dos esquinas vecinas: false si esta absorbido por el aeropuerto o el parque.
static func has_road(a: Vector2i, b: Vector2i) -> bool:
	if a.x < 0 or b.x < 0 or a.x > NX or b.x > NX or a.y < 0 or b.y < 0 or a.y > NZ or b.y > NZ:
		return false
	var mid := (node(a.x, a.y) + node(b.x, b.y)) * 0.5
	if mid.x > 310.0 and mid.z < -210.0:
		return false
	if absf(mid.z) < 1.0 and mid.x > -400.0 and mid.x < -300.0:
		return false
	return true


## Direccion de cada lado de manzana y su orientacion (frente = -Z local).
static func side_dir(s: int) -> Vector3:
	return [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][s]


## Adonde se despierta quien se desmayo o cayo herido (`types` = lugares de atencion) o de donde sale un detenido, siempre por la zona:
## el mas cercano de esos tipos; si no hay ninguno a mano, el local mas cercano del mismo pueblo.
static func refuge(p: Vector3, types: Array) -> Dictionary:
	ensure()
	var z := ShibuyaPlan.zone(p)
	var o := [{}, {}, {}, {}]      # del tipo pedido en el mismo lugar; cualquiera del mismo lugar; del tipo pedido en todo el pais; cualquiera
	var d := [INF, INF, INF, INF]
	for v: Dictionary in venues.values():
		var q: float = p.distance_to(v.out)
		var va: bool = v.type in types
		var aca: bool = z != "pais" and v.get("zone", "") == z
		var local: bool = v.type != "lobby" and v.type != "homes"
		for i in 4:
			if q < d[i] and [va and aca, aca and local, va, local][i]:
				d[i] = q
				o[i] = v
	for i in 2:
		if not o[i].is_empty():
			return o[i]
	return o[3] if d[2] > 1500.0 and d[3] < d[2] * 0.6 else o[2]      # en pleno campo, lo que haya cerca


static func venue_yaw(v: Dictionary) -> float: return v.yaw if v.has("yaw") else side_yaw(v.side)


static func side_yaw(s: int) -> float:
	return [0.0, -PI / 2.0, PI, PI / 2.0][s]


static func _rng(i: int, j: int, k := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = SEED + i * 7919 + j * 104729 + k * 13
	return r


static func _make_block(i: int, j: int) -> void:
	var b := Vector2i(i, j)
	var d := String(MAP[j][i])
	var kind: String = SPECIAL.get(b, {"L": "villas", "Y": "airport"}.get(d, "towers"))
	var c := center(b)
	var block := {"id": b, "district": d, "kind": kind, "center": c, "buildings": []}
	blocks[b] = block
	if kind != "towers":
		return
	var rng := _rng(i, j)
	var half := PITCH * 0.5 - WALK
	var gap := 5.0
	var plan := 0
	match d:
		"C": plan = 0
		"D": plan = [0, 1, 2, 2, 3][rng.randi() % 5]
		"N": plan = [2, 3, 4, 4][rng.randi() % 4]
		"R": plan = [3, 4, 4, 2][rng.randi() % 4]
		_: plan = [1, 2, 3][rng.randi() % 3]
	var rects: Array = []
	match plan:
		0: rects = [Rect2(-half, -half, half * 2, half * 2)]
		1: rects = [Rect2(-half, -half, half * 2, half - gap / 2), Rect2(-half, gap / 2, half * 2, half - gap / 2)]
		2: rects = [Rect2(-half, -half, half - gap / 2, half * 2), Rect2(gap / 2, -half, half - gap / 2, half * 2)]
		3:
			for q in 4:
				rects.append(Rect2(-half if q % 2 == 0 else gap / 2, -half if q < 2 else gap / 2, half - gap / 2, half - gap / 2))
		4:
			var w := (half * 2 - gap * 2) / 3.0
			for q in 6:
				rects.append(Rect2(-half + (q % 3) * (w + gap), -half if q < 3 else gap / 2, w, half - gap / 2))
	for k in rects.size():
		_make_building(block, rects[k], rng, k, plan)


static func _make_building(block: Dictionary, r: Rect2, rng: RandomNumberGenerator, k: int, plan: int) -> void:
	var d: String = block.district
	var c: Vector3 = block.center + Vector3(r.get_center().x, 0, r.get_center().y)
	var h := 0.0
	var style := 0
	match d:
		"C":
			h = rng.randf_range(230, 330)
			style = [0, 3, 0][rng.randi() % 3]
		"D":
			h = rng.randf_range(75, 185) * (1.15 if plan == 0 else 1.0)
			style = [0, 0, 2, 3, 5][rng.randi() % 5]
		"N":
			h = rng.randf_range(34, 105)
			style = [3, 2, 1, 3, 4][rng.randi() % 5]
		"R":
			h = rng.randf_range(22, 62)
			style = [1, 1, 4, 5, 1][rng.randi() % 5]
		"H":
			h = rng.randf_range(38, 96)
			style = [5, 5, 0, 1][rng.randi() % 4]
		_:
			h = rng.randf_range(20, 45)
			style = 2
	h = roundf(h / 3.4) * 3.4 + 5.6
	var sd := rng.randf()
	var sd2 := rng.randf()
	var tiers: Array = []
	# Basamento comercial de 5.6 m y volumen escalonado
	var base := Vector3(r.size.x, 5.6, r.size.y)
	tiers.append({"c": c + Vector3(0, 2.8, 0), "s": base, "style": 6})
	var y := 5.6
	var w := r.size.x
	var dd := r.size.y
	if h > 60.0:
		var pod := 3.4 * (2 + rng.randi() % 4)
		tiers.append({"c": c + Vector3(0, y + pod * 0.5, 0), "s": Vector3(w - 1.0, pod, dd - 1.0), "style": style})
		y += pod
		var steps := 2 + rng.randi() % 3 if h > 110.0 else 1 + rng.randi() % 2
		var shape := rng.randi() % 3
		var cx := 0.0
		var cz := 0.0
		w = maxf(w * rng.randf_range(0.66, 0.84), 20.0) if w > 26.0 else w - 2.0
		dd = maxf(dd * rng.randf_range(0.66, 0.84), 20.0) if dd > 26.0 else dd - 2.0
		if w > 46.0: w = 46.0 + rng.randf() * 6.0
		if dd > 46.0: dd = 46.0 + rng.randf() * 6.0
		var left := h - y
		for s in steps:
			var part := left if s == steps - 1 else roundf(left * rng.randf_range(0.38, 0.6) / 3.4) * 3.4
			tiers.append({"c": c + Vector3(cx, y + part * 0.5, cz), "s": Vector3(w, part, dd), "style": style})
			y += part
			left -= part
			if left <= 3.0:
				break
			if shape == 0:
				w *= 0.80
				dd *= 0.80
			elif shape == 1:
				cx += w * 0.10
				w *= 0.8
			else:
				dd *= 0.76
				cz -= dd * 0.10
	else:
		tiers.append({"c": c + Vector3(0, y + (h - y) * 0.5, 0), "s": Vector3(w - 1.2, h - y, dd - 1.2), "style": style})
		y = h
	var streets: Array[int] = []
	var half := PITCH * 0.5 - WALK
	if r.position.y <= -half + 0.1: streets.append(0)
	if r.end.x >= half - 0.1: streets.append(1)
	if r.end.y >= half - 0.1: streets.append(2)
	if r.position.x <= -half + 0.1: streets.append(3)
	var bd := {"id": buildings.size(), "block": block.id, "district": d, "c": c, "w": r.size.x, "d": r.size.y, "h": y, "style": style, "seed": sd, "seed2": sd2, "tiers": tiers, "streets": streets, "slots": {}, "hue": rng.randf()}
	buildings.append(bd)
	block.buildings.append(bd)


## Reserva un hueco de frente en un edificio y crea el local.
static func _slot(b: Vector2i, side: int, type: String, name: String, id: String, w := 14.0, d := 11.0) -> Dictionary:
	var block: Dictionary = blocks[b]
	var best: Dictionary = {}
	for bd: Dictionary in block.buildings:
		if side in bd.streets and not bd.slots.has(side):
			if best.is_empty() or (bd.slots.size() < best.slots.size()):
				best = bd
	if best.is_empty():      # Todos los frentes de ese lado ocupados: usa otro lado libre de la manzana
		for s in 4:
			for bd: Dictionary in block.buildings:
				if best.is_empty() and s in bd.streets and not bd.slots.has(s):
					best = bd
					side = s
	assert(not best.is_empty(), "Sin lugar para %s en %s" % [name, b])
	var along: float = best.w if side % 2 == 0 else best.d
	var deep: float = best.d if side % 2 == 0 else best.w
	w = minf(w, along - 6.0 if best.streets.size() < 2 else along * 0.5)
	d = minf(d, deep * 0.42)
	# Con dos frentes en esquina los huecos se corren para no tocarse
	var shift := 0.0
	if best.streets.size() > 1:
		shift = -(along * 0.5 - w * 0.5 - 2.5)
		var dir := side_dir(side)
		var lateral := Vector3(-dir.z, 0, dir.x)
		for s2: int in best.streets:
			if s2 != side and side_dir(s2).dot(lateral) < -0.5:
				shift = -shift
				break
	var o := side_dir(side)
	var lat := Vector3(-o.z, 0, o.x)
	var front: Vector3 = best.c + o * (deep * 0.5) + lat * shift
	var v := {"id": id, "type": type, "name": name, "block": b, "building": best.id, "side": side, "yaw": side_yaw(side), "front": front, "w": w, "d": d, "h": 4.4, "center": front - o * d * 0.5, "out": front + o * 2.4}
	best.slots[side] = v
	venues[id] = v
	return v


static func _assign_venues() -> void:
	var count := {}
	for row: Array in VENUES:
		var n: int = count.get(row[0], 0)
		count[row[0]] = n + 1
		_slot(Vector2i(row[2], row[3]), row[4], row[0], row[1], "%s_%d" % [row[0], n])
	# Locales con manzana propia: el punto de entrada lo define su plantilla
	var own := {"hospital": ["Hospital General", Vector2i(8, 6)], "dealer_new": ["Autos Aurora", Vector2i(3, 0)], "dealer_lux": ["Akai Motors", Vector2i(4, 0)], "workshop": ["Taller Pistón", Vector2i(3, 1)], "used_cars": ["Usados El Trébol", Vector2i(4, 1)], "depot": ["Rápido Envíos", Vector2i(0, 1)], "busdepot": ["Terminal MetroBus", Vector2i(2, 1)], "marina": ["Marina Coral", Vector2i(11, 8)], "school": ["Instituto Neón", Vector2i(1, 7)]}
	for t: String in own:
		var c := center(own[t][1])
		var w: float = {"hospital": 40.0, "dealer_new": 40.0, "dealer_lux": 44.0, "workshop": 36.0, "used_cars": 14.0, "depot": 40.0, "busdepot": 26.0, "marina": 14.0, "school": 24.0}[t]
		var d: float = {"hospital": 22.0, "dealer_new": 26.0, "dealer_lux": 28.0, "workshop": 20.0, "used_cars": 9.0, "depot": 26.0, "busdepot": 14.0, "marina": 10.0, "school": 12.6}[t]
		var h: float = {"hospital": 5.0, "dealer_new": 7.0, "dealer_lux": 8.0, "workshop": 6.0, "depot": 8.0}.get(t, 4.4)
		var front := c + Vector3(0, 0, 6.0)
		if t == "used_cars": front = c + Vector3(-24, 0, -18)
		if t == "busdepot": front = c + Vector3(-18, 0, -14)
		if t == "school": front = c + Vector3(4, 0, -6)
		if t == "marina": front = c + Vector3(-22, 0, -14)
		venues[t + "_0"] = {"id": t + "_0", "type": t, "name": own[t][0], "block": own[t][1], "building": -1, "side": 2, "yaw": PI, "front": front, "w": w, "d": d, "h": h, "center": front - Vector3(0, 0, d * 0.5), "out": front + Vector3(0, 0, 2.4)}
	var n := 0
	for b: Vector2i in SPECIAL:
		if SPECIAL[b] == "gas":
			var c := center(b)
			var front := c + Vector3(0, 0, -12.0)
			venues["gas_%d" % n] = {"id": "gas_%d" % n, "type": "gas", "name": ["Energía Uno", "Energía Oeste", "Energía Este", "Energía Norte"][n], "block": b, "building": -1, "side": 2, "yaw": PI, "front": front, "w": 16.0, "d": 10.0, "h": 4.4, "center": front - Vector3(0, 0, 5), "out": front + Vector3(0, 0, 2.4), "pumps": c + Vector3(0, 0, Lots.PUMP_Z), "wash": c + Lots.WASH}
			n += 1
	# Garaje del jugador, a una cuadra de la pension
	var gf := center(Lots.GARAGE_BLOCK) + Lots.GARAGE_AT
	venues["garaje_0"] = {"id": "garaje_0", "type": "garaje", "name": "Mi garaje", "block": Lots.GARAGE_BLOCK, "building": -1, "side": 3, "yaw": side_yaw(3), "front": gf, "w": 34.0, "d": 20.0, "h": 5.0, "center": gf + Vector3(10.0, 0, 0), "out": gf + Vector3(-2.4, 0, 0)}
	venues["airport_0"] = {"id": "airport_0", "type": "airport", "name": "Aeropuerto Internacional Neón", "block": Vector2i(10, 2), "building": -1, "side": 3, "yaw": PI / 2.0, "front": Vector3(336, 0, -260), "w": 60.0, "d": 24.0, "h": 9.0, "center": Vector3(348, 0, -260), "out": Vector3(333, 0, -260)}


static func _assign_flats() -> void:
	for f: Array in FLATS:
		var b := Vector2i(f[2], f[3])
		_unit(f[0], f[1], b, _slot(b, f[4], "lobby", f[1].get_slice(" · ", 0), "lobby_" + f[0], 9.0, 8.0), f[4], f[5], f[6], f[7], f[8])
	for u: Array in UNITS:
		var host: Dictionary = properties[u[2]]
		_unit(u[0], u[1], host.block_id, venues[host.lobby], host.side, u[3], u[4], u[5], u[6])


static func _unit(id: String, name: String, b: Vector2i, lobby: Dictionary, side: int, template: String, fl: int, price: int, style: String) -> void:
	var bd: Dictionary = buildings[lobby.building]
	var tier: Dictionary = bd.tiers[1]
	var tall := 3.4 * (2 if HomePlans.P[template].levels.size() > 1 else 1)
	var y := 5.6 + 3.4 * (fl - 1)
	if fl < 0:
		tier = bd.tiers[bd.tiers.size() - 1]
		y = bd.h - tall - 3.4
	else:
		y = minf(y, bd.h - tall)
	fl = int((y - 5.6) / 3.4 + 0.01) + 1
	y = 5.6 + 3.4 * (fl - 1)
	for t: Dictionary in bd.tiers:
		if t.style != 6 and y >= t.c.y - t.s.y * 0.5 - 0.1 and y < t.c.y + t.s.y * 0.5 - 3.0:
			tier = t
	# La vivienda se apoya contra la fachada del lado elegido
	var deep: float = tier.s.z if side % 2 == 0 else tier.s.x
	var face: Vector3 = tier.c + side_dir(side) * deep * 0.5
	face.y = y
	properties[id] = {"id": id, "name": name, "template": template, "style": style, "price": price, "origin": face, "yaw": side_yaw(side), "floor": fl, "building": bd.id, "lobby": lobby.id, "address": address(b, lobby.front), "entry": lobby.out, "district": DISTRICTS[bd.district], "kind": "flat", "span": tier.s.x if side % 2 == 0 else tier.s.z,
		"block_id": b, "side": side}


static func lot_center(b: Vector2i, q: int) -> Vector3:
	return center(b) + Vector3(-18.2 if q % 2 == 0 else 18.2, 0, -18.2 if q < 2 else 18.2)


static func _houses() -> void:
	for id: String in HOUSES:
		var h: Array = HOUSES[id]
		var b := Vector2i(h[1], h[2])
		var c := lot_center(b, h[3])
		var yaw := 0.0 if h[3] < 2 else PI
		var o := Vector3(0, 0, -1).rotated(Vector3.UP, yaw)
		var front := c + o * 6.0
		properties[id] = {"id": id, "name": h[0], "template": h[4], "style": h[6], "price": h[5], "origin": front, "yaw": yaw, "floor": 0, "building": -1, "address": address(b, c + o * 18.0), "entry": c + o * 15.0, "district": DISTRICTS[MAP[b.y][b.x]], "kind": "house", "block": b, "lot": h[3], "lot_center": c, "span": 34.0}


static func _rural() -> void:
	for id: String in RURAL:
		var h: Array = RURAL[id]
		var p := Vector3(h[1], 0, h[2])
		p.y = Terrain.height(p.x, p.z) + 0.25
		if id.begins_with("beach"): p.y = 0.35
		properties[id] = {"id": id, "name": h[0], "template": h[4], "style": h[6], "price": h[5], "origin": p, "yaw": h[3], "floor": 0, "building": -1, "address": "Sierras del Norte" if p.z < 0 else "Playa Coral", "entry": p + Vector3(0, 0, -3).rotated(Vector3.UP, h[3]), "district": "Sierras del Norte" if p.z < 0 else "Playa Coral", "kind": "house", "span": 14.0}


static func _landmarks() -> void:
	landmarks = {
		"Club de carreras Akai Yoru": center(Vector2i(4, 0)) + Vector3(30, 0, 36), "Parque Central": Vector3(-350, 0, 0), "Playa Coral": Vector3(-100, 0, 436), "Muelle": Vector3(60, 0, 440), "Mirador de las Sierras": Vector3(120, 0, -1330),
		"Lago Espejo": Vector3(-420, 0, -900), "Granja El Molino": Vector3(-640, 0, -760), "Helipuerto Núcleo": Vector3(50, 0, 0), "Parada de taxis": Vector3(-6, 0, 188),
	}


const STREETS_X := ["Av. del Lago", "Calle Fragua", "Calle Yunque", "Av. del Motor", "Av. Libertad", "Calle Prisma", "Av. Núcleo", "Calle Central", "Av. Meridiano", "Calle Voltaje", "Av. Neón", "Calle Lumen", "Calle Aurora", "Calle Faro", "Av. del Este"]
const STREETS_Z := ["Ruta Norte", "Calle Olmo", "Calle Cedro", "Av. Horizonte", "Calle Onda", "Av. Corrientes Nuevas", "Calle Zafiro", "Calle Mar", "Calle Arena", "Costanera"]


static func address(_b: Vector2i, p: Vector3) -> String:
	if ViaPlan.on_isle(p) or ViaPlan.on(p):
		return district_at(p)
	if ShibuyaPlan.here(p):
		return ShibuyaPlan.address(p)
	var ix := (p.x - X0) / PITCH
	var iz := (p.z - Z0) / PITCH
	var dx := absf(ix - roundf(ix))
	var dz := absf(iz - roundf(iz))
	if dx < dz:
		return "%s %d" % [STREETS_X[clampi(roundi(ix), 0, NX)], int(p.z - Z0) + 100]
	return "%s %d" % [STREETS_Z[clampi(roundi(iz), 0, NZ)], int(p.x - X0) + 100]


static func street_name(p: Vector3) -> String:
	if ViaPlan.on_isle(p) or ViaPlan.on(p):
		return district_at(p)
	if ShibuyaPlan.here(p):
		return ShibuyaPlan.street_name(p)
	if not in_city(p):
		return district_at(p)
	return address(Vector2i.ZERO, p).rsplit(" ", true, 1)[0]


## Locales y viviendas repartidos en cuadros de 64 m, para no recorrerlos todos en cada cuadro. No se mueven una vez armado el plano.
const CUADRO := 64.0
static var _cuadros := [{}, {}]
static var _cuantos := [-1, -1]
static func _cerca(cual: int, todos: Dictionary, campo: String, p: Vector3, r: float) -> Array:
	if _cuantos[cual] != todos.size():
		_cuantos[cual] = todos.size()
		var g := {}
		for v: Dictionary in todos.values():
			var c := Vector2i(floori(v[campo].x / CUADRO), floori(v[campo].z / CUADRO))
			if not g.has(c): g[c] = []
			g[c].append(v)
		_cuadros[cual] = g
	var g: Dictionary = _cuadros[cual]
	var o := []
	for j in range(floori((p.z - r) / CUADRO), floori((p.z + r) / CUADRO) + 1):
		for i in range(floori((p.x - r) / CUADRO), floori((p.x + r) / CUADRO) + 1):
			for v: Dictionary in g.get(Vector2i(i, j), []):
				if Vector2(v[campo].x - p.x, v[campo].z - p.z).length_squared() <= r * r:
					o.append(v)
	return o


static func locales_cerca(p: Vector3, r: float) -> Array: return _cerca(0, venues, "out", p, r)            ## por su puerta
static func viviendas_cerca(p: Vector3, r: float) -> Array: return _cerca(1, properties, "origin", p, r)   ## por su frente


## Horario de un local. Toda la noche atienden los kioscos y, de los demas, solo algunos: siempre los mismos.
const NOCHE := {"fastfood": 3, "ramen": 5, "pharmacy": 4, "gym": 4, "supermarket": 4, "cafe": 9}      ## uno de cada tantos no cierra nunca
static func hours(v: Dictionary) -> Array:
	var t: String = v.type
	var n := absi(hash(v.id))
	var z: String = v.get("zone", "")
	var pueblo: bool = z != "" and ShibuyaPlan.infos.get(z, {}).get("clase", "") == "pueblo"
	if NOCHE.has(t) and not pueblo and n % int(NOCHE[t]) == 0:
		return [0, 24]
	var h: Array = HOURS.get(t, ShibuyaPlan.HOURS.get(t, [0, 24])).duplicate()
	if h[1] - h[0] >= 24:
		return h
	if h[1] <= 24:      # no cierran todos a la vez
		h[1] = maxi(h[0] + 6, h[1] - n % 2)
	if pueblo:
		h[1] = mini(h[1], 23 if t in ["izakaya", "bar", "sento"] else 20)
	return h


static func open_now(v: Dictionary, hour: float) -> bool: return _entre(hours(v), hour) and not (Life.cierran_por_tifon() and not siempre(v))
static func siempre(v: Dictionary) -> bool: return hours(v)[1] - hours(v)[0] >= 24


## "Abre a las 9:00".
static func opens(v: Dictionary) -> String: return "abre a las %d:00" % (int(hours(v)[0]) % 24)


static func is_open(type: String, hour: float) -> bool: return _entre(HOURS.get(type, ShibuyaPlan.HOURS.get(type, [0, 24])), hour)


static func _entre(h: Array, hour: float) -> bool:
	return (hour >= h[0] and hour < h[1]) or (h[1] > 24 and hour < h[1] - 24)


static func venue(id: String) -> Dictionary:
	ensure()
	return venues.get(id, {})


## Local mas cercano de alguno de esos tipos en la misma ciudad que `p` (vacio si no hay).
static func venue_here(p: Vector3, types: Array) -> Dictionary:
	ensure()
	var best := {}
	var bd := INF
	var z := ShibuyaPlan.vecino(p)
	for v: Dictionary in venues.values():
		if v.type in types and v.get("zone", "") == z and p.distance_squared_to(v.out) < bd:
			bd = p.distance_squared_to(v.out)
			best = v
	return best


## El mas cercano que este abierto ahora; si no hay ninguno a una distancia parecida, el mas cercano aunque haya que esperar.
static func nearest_open(p: Vector3, type: String, hour: float) -> Dictionary:
	var near := nearest_venue(p, type)
	if near.is_empty() or open_now(near, hour):
		return near
	var best := {}
	var bd: float = near.out.distance_to(p) * 1.5 + 900.0
	for v: Dictionary in venues.values():
		if v.type == type and p.distance_to(v.out) < bd and open_now(v, hour):
			bd = p.distance_to(v.out)
			best = v
	return best if not best.is_empty() else near


static func nearest_venue(p: Vector3, type: String) -> Dictionary:
	ensure()
	var best := {}
	var bd := INF
	for v: Dictionary in venues.values():
		if v.type == type and p.distance_squared_to(v.out) < bd:
			bd = p.distance_squared_to(v.out)
			best = v
	return best

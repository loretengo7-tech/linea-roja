class_name CityMap
extends Control
## Mapa de la ciudad: minimapa que gira con el jugador o mapa completo con zoom, arrastre y destino tocando.

signal picked(name: String, pos: Vector3)

## Celdas de assets/ui/map_icons.png, en el orden de tools/ui/map_icons.py.
const ICONS := ["garage", "home", "forsale", "car", "luxcar", "tag", "moto", "truck", "bank", "cart", "bag", "fork", "burger", "cup", "cross", "pill", "fuel", "wrench", "case", "paw", "vet", "shirt", "sofa", "gym", "plane", "anchor", "bed", "note", "glass", "box", "bus", "scissors", "joystick", "bolt", "hammer", "hall", "office", "flag", "heart", "person", "pin", "cap", "heli", "drop", "star", "taxi", "boat", "baby", "tree", "key", "bowl", "sushi", "lantern", "sweet", "robot", "mic", "film", "book", "onsen", "disc", "gift", "flower", "badge", "train", "torii", "pagoda", "castillo", "mirador", "noria", "puente", "cascada", "campo"]
const SHEET := preload("res://assets/ui/map_icons.png")
## tipo de lugar -> [icono, color, nombre en las referencias]. El orden es la prioridad cuando no entran todos.
const POI := {
	"garaje": ["garage", "ff7a45", "Mi garaje"], "hospital": ["cross", "ff6a6a", "Hospital"], "gas": ["fuel", "ffd23a", "Estación de servicio"], "bank": ["bank", "6fe08a", "Banco"],
	"supermarket": ["cart", "8fd8ff", "Supermercado"], "workshop": ["wrench", "c9b6ff", "Taller"], "jobcenter": ["case", "ffffff", "Oficina de empleo"], "airport": ["plane", "ffffff", "Aeropuerto"], "marina": ["anchor", "6fb8ff", "Marina"],
	"dealer_new": ["car", "c9b6ff", "Autos 0 km"], "dealer_lux": ["luxcar", "ffd98a", "Autos de lujo"], "used_cars": ["tag", "c9b6ff", "Autos usados"], "realty": ["key", "ff9ad5", "Inmobiliaria"], "cityhall": ["hall", "ffffff", "Municipalidad"],
	"clothes": ["shirt", "ff9ad5", "Ropa"], "furniture": ["sofa", "ffb98a", "Muebles"], "petshop": ["paw", "8ff0d8", "Mascotas"], "vet": ["vet", "8ff0d8", "Veterinaria"], "restaurant": ["fork", "ffb05c", "Restaurante"], "fastfood": ["burger", "ffb05c", "Comida rápida"],
	"cafe": ["cup", "e8c8a0", "Café"], "convenience": ["bag", "8fd8ff", "Kiosco"], "pharmacy": ["pill", "ff8a8a", "Farmacia"], "clinic": ["cross", "ff8a8a", "Clínica"], "gym": ["gym", "8ff0d8", "Gimnasio"], "club": ["note", "d77bff", "Club"], "bar": ["glass", "d77bff", "Bar"],
	"arcade": ["joystick", "d77bff", "Arcade"], "electronics": ["bolt", "ffe27a", "Electrónica"], "hardware": ["hammer", "d0c0a0", "Ferretería"], "barber": ["scissors", "ff9ad5", "Peluquería"], "hotel": ["bed", "ffb05c", "Hotel"], "school": ["cap", "ffffff", "Escuela"],
	"restoration": ["star", "c9b6ff", "Restauración"], "depot": ["truck", "ffffff", "Depósito"], "busdepot": ["bus", "ffffff", "Terminal"], "ramen": ["bowl", "ff8a4a", "Ramen"], "sushi": ["sushi", "ff9a8a", "Sushi"], "izakaya": ["lantern", "ff5a4a", "Izakaya"], "anime": ["robot", "7ad8ff", "Animé y figuras"], "karaoke": ["mic", "ff6fc8", "Karaoke"], "sento": ["onsen", "ff8a8a", "Baño público"],
	"cine": ["film", "ffe27a", "Cine"], "mangacafe": ["book", "c9b6ff", "Café manga"], "dulces": ["sweet", "ff9ad5", "Dulces"], "zakka": ["gift", "ffd98a", "Variedades"], "discos": ["disc", "d77bff", "Discos e instrumentos"], "libros": ["book", "8fd8ff", "Librería"],
	"mall": ["bag", "ff7ad0", "Centro comercial"], "flores": ["flower", "8ff0a8", "Florería"], "koban": ["badge", "6fb8ff", "Comisaría de barrio"], "juku": ["cap", "ffe27a", "Academia"],
	"business": ["office", "c0ccd8", "Negocios"], "office": ["office", "c0ccd8", "Oficinas"]}
## Los que se ven siempre: si no entran todos los iconos, ceden los cafes y los negocios, no estos.
const PRIMERO := ["garaje", "hospital", "clinic", "school", "juku", "koban", "cityhall", "airport", "gas", "bank", "mall", "cine", "supermarket", "gym", "sento", "workshop"]
## Lugares para visitar dentro de una ciudad o pueblo (japan_marks): [icono, nombre].
const VISITA := {"santuario": ["torii", "Santuario"], "santuario_mar": ["torii", "Santuario del mar"], "torii_mar": ["torii", "Gran torii del mar"], "toriis": ["torii", "Pasillo de torii"], "myojin": ["torii", "Santuario Kanda Myojin"], "templo": ["pagoda", "Templo"], "templo_chico": ["pagoda", "Templo"], "templo_chino": ["pagoda", "Templo chino"], "pagoda": ["pagoda", "Pagoda"], "pagoda_chica": ["pagoda", "Pagoda"], "pagoda_oscura": ["pagoda", "Pagoda de Yasaka"], "puerta_chica": ["pagoda", "Puerta del templo"],
	"mirador": ["mirador", "Mirador"], "torre_tv": ["mirador", "Torre de televisión"], "torre_faro": ["mirador", "Torre del puerto"], "noria": ["noria", "Rueda gigante"], "noria_oval": ["noria", "Rueda gigante"], "puente_rojo": ["puente", "Puente rojo"], "puente_madera": ["puente", "Puente de madera"], "colgante": ["puente", "Puente colgante"], "bambu_senda": ["tree", "Bosque de bambú"], "humedal": ["tree", "Humedal"], "cartel_parque": ["tree", "Parque natural"], "ciervos": ["paw", "Ciervos"], "monos": ["paw", "Monos"],
	"carpas_camping": ["campo", "Campamento"], "botes": ["boat", "Botes"], "botes_rio": ["boat", "Botes del río"], "barco": ["boat", "Barco museo"], "domo": ["hall", "Cúpula de la Paz"], "locomotora": ["train", "Locomotora"], "baranda": ["heart", "Escalera del encuentro"], "molino": ["hall", "Molino de agua"], "corredor": ["star", "Cartel del corredor"], "reloj": ["star", "Reloj a vapor"], "torre": ["mirador", "Torre Akai"], "puerta": ["pagoda", "Gran puerta roja"], "daimon": ["pagoda", "Puerta Daimon"], "kimonos": ["shirt", "Bosque de kimonos"]}
## Sitios sueltos por el pais que no son una estrella: su icono.
const SITIO := {"inari": "torii", "nara": "paw", "nachi": "cascada", "meoto": "torii", "himeji": "castillo", "osakajo": "castillo", "takeda": "castillo", "matsumoto": "castillo", "hirosaki": "castillo", "motonosumi": "torii", "kumanoimasu": "torii", "takachiho": "cascada", "fujien": "flower", "hitachi": "flower", "shimonada": "train", "enoden": "train", "jigokudani": "onsen", "yamadera": "pagoda", "haguro": "pagoda", "gotokuji": "pagoda", "oyama": "pagoda", "matsuri": "lantern", "biei": "drop", "tottori": "mirador", "saiko": "home", "sado": "puente"}
const VER := ["torii", "ff9ac0", "Para visitar"]
## Lo que no es un local: [icono, color, nombre].
const OWN := {"yatai": ["bowl", "ffb05c", "Puesto de comida"], "train": ["train", "8ff0a8", "Estación de tren"], "home": ["home", "6fe08a", "Tu casa"], "forsale": ["forsale", "ffffff", "En venta o alquiler"], "car": ["car", "ffffff", "Tu vehículo"], "race": ["flag", "ff7a45", "Carrera"], "stop": ["bus", "3ac0d8", "Parada"], "courier": ["box", "ffd23a", "Tu pedido"],
	"love": ["heart", "ff6fa8", "Tu pareja"], "friend": ["person", "3aff9a", "Otro jugador"], "pet": ["paw", "ffd98a", "Tu mascota"], "kid": ["baby", "ffd98a", "Tu familia"], "heli": ["heli", "ffffff", "Helicóptero"], "boat": ["boat", "6fb8ff", "Barco"], "target": ["pin", "ff4a1c", "Destino"], "story": ["star", "ff3a24", "Historia"]}

const CITY := [["Núcleo", 50, 0], ["Distrito Neón", 300, 60], ["Barrio Residencial", -200, -350], ["Altos del Lago", -550, -100], ["Zona Industrial", -500, 250], ["Distrito Automotor", -280, -440], ["Costanera", -100, 430], ["Aeropuerto", 500, -300], ["Sierras", 0, -1150], ["Lago Espejo", -420, -900]]
const VIA := [["Puente Umihoshi", 1340, 645], ["Isla Umihoshi", 1760, 620], ["Hoshimi-chō", 1814, 868], ["Bahía", 1300, 1500]]

var world: OpenWorld
var mini := true
var scale_px := 1.0
var center := Vector2.ZERO
var filter := ""
var rot := 0.0
var _base: Base
var _lejos: Lejos
var _over: Over
var _touch: Dictionary = {}
var _moved := 0.0
var _zoom0 := 0.0
var _wait := 0.0
var _used := PackedVector2Array()          ## iconos ya puestos en este cuadro
static var _list: Dictionary = {}


## Node2D y no Control: un Control se descarta por su rectangulo propio y al girar el mapa mas de 90 grados desaparecia.
class Base extends Node2D:
	const MAR := Color("14323f")          ## los mismos tonos que tools/pais/mapa.py
	const BAJO := Color("235468")
	static var _art: Dictionary = {}      ## barrio -> su mapa. Se guarda: si nadie la retiene, la textura se suelta y el mapa queda en blanco
	func _draw() -> void:
		draw_rect(Rect2(-60000, -60000, 120000, 120000), MAR)
		if not _art.has("pais"):
			_art["pais"] = load("res://assets/pais/mapa.png")
		draw_texture_rect(_art["pais"], Rect2(Pais.x0, Pais.z0, (Pais.nx - 1) * Pais.PASO, (Pais.nz - 1) * Pais.PASO), false)
		draw_rect(Pais.NEON, MAR)
		var isla := PackedVector2Array()                                               # la isla de Ciudad Neon, con sus sierras
		for i in 72:
			var a := i * TAU / 72.0
			var d := Vector2(cos(a), sin(a))
			var q := d * 2600.0
			for k in 12:      # la costa: donde Terrain.isla vale 0.96
				q = d * q.length() * (0.96 / Terrain.isla(q.x, q.y - 60.0))
			isla.append(Vector2(q.x, minf(q.y - 60.0, CityPlan.COAST_Z)))
		for i in 9:      # el agua se aclara cerca de la costa, como en el resto del pais
			draw_colored_polygon(Geometry2D.offset_polygon(isla, 240.0 - i * 28.0, Geometry2D.JOIN_ROUND)[0], Color(BAJO, 0.10))
		draw_colored_polygon(isla, Color("394f40"))
		_rutas(true)      # primero las veredas, despues las calzadas, para que en los cruces no se corten
		_rutas(false)
		draw_rect(Rect2(-CityPlan.NX * 50.0, CityPlan.Z0 - 0.0, CityPlan.NX * 100.0, CityPlan.COAST_Z - CityPlan.Z0 + 14), Color("3f454e"))
		for b: Vector2i in CityPlan.blocks:
			var c := CityPlan.center(b)
			var k: String = CityPlan.blocks[b].kind
			var col := Color("474d57") if k == "towers" else Color("3a5a45") if k == "park" else Color("4b5049") if k in ["houses", "villas"] else Color("4a5059")
			draw_rect(Rect2(c.x - 40, c.z - 40, 80, 80), col)
		for bd: Dictionary in CityPlan.buildings:
			draw_rect(Rect2(bd.c.x - bd.w * 0.5, bd.c.z - bd.d * 0.5, bd.w, bd.d), Color("5c6372").lightened(clampf(float(bd.h) / 700.0, 0.0, 0.25)))
		var r := PackedVector2Array()
		for i in range(0, Terrain.road.size(), 4):
			r.append(Vector2(Terrain.road[i].x, Terrain.road[i].z))
		if r.size() > 1:
			draw_polyline(r, Color("5b616b"), 9.0)
		draw_rect(Rect2(55, 415, 9, 140), Color("6a5a44"))
		draw_circle(Vector2(-420, -900), 72.0, BAJO)
		# Cada barrio visto de arriba (tools/shibuya/mapa.py) y la autopista que los une
		ViaPlan.ensure()
		for id: String in ViaPlan.roads:
			var t := _line(ViaPlan.roads[id].pts)
			if id.begins_with("muelle"):
				draw_polyline(t, Color("747d8d"), 9.0)
			elif id != "puente":
				for i in range(0, t.size() - 1, 2):      # bajo el agua: a rayas
					draw_line(t[i], t[i + 1], Color("4a5a68"), 7.0)
		for id: String in ShibuyaPlan.WARDS:
			var w: Dictionary = ShibuyaPlan.WARDS[id]
			var a: Rect2 = w.map
			if not _art.has(id):
				_art[id] = load("res://assets/%s/mapa.png" % id)
			draw_texture_rect(_art[id], Rect2(w.origin.x + a.position.x, w.origin.z + a.position.y, a.size.x, a.size.y), false)
		for id: String in ["akihabara", "tokio"]:      # las avenidas que unen los barrios
			var lines: Array = ShibuyaPlan.links(id, "shibuya")
			ShibuyaPlan.wards[id].build_streets()
			for st: Dictionary in ShibuyaPlan.wards[id].streets.slice(-6):
				if st.name in ["Kyōkai-dori", "Shin-Meiji-dori"]:
					lines.append(st.pts)
			for l: PackedVector3Array in lines:
				draw_polyline(_line(l), Color("747d8d"), 13.0)
		draw_rect(ViaPlan.ISLE, Color("2c323a"))
		draw_rect(ViaPlan.TOWN, Color("35402f"))
		for q: Array in [[1797, 804, 6, 98], [1716, 830, 166, 4], [1716, 853.5, 170, 5], [1716, 878, 166, 4]]:
			draw_rect(Rect2(q[0], q[1], q[2], q[3]), Color("6b727d"))
		draw_rect(Rect2(1716, 902, 196, 16), Color("c98aa0"))
		draw_dashed_line(Vector2(1716, 812), Vector2(1912, 812), Color("d8d2c0"), 2.0, 5.0)
		draw_rect(Rect2(1722, 552, 84, 20), Color("5a6478"))
		draw_circle(Vector2(ViaPlan.HUB.x, ViaPlan.HUB.z), 28.0, Color("6b727d"))
		draw_circle(Vector2(ViaPlan.HUB.x, ViaPlan.HUB.z), 18.0, Color("23402c"))
		draw_polyline(_line(ViaPlan.roads.puente.pts), Color("6b727d"), 18.0)

	## Las rutas del pais con el ancho de verdad y el mismo gris que las calles de cada ciudad: en el mapa tambien siguen una en la otra.
	## Todo en una sola malla que se arma una vez: dibujadas de a una eran miles de llamadas por cuadro.
	func _rutas(vereda: bool) -> void:
		var k := "rutas%d" % int(vereda)
		if not _art.has(k):
			_art[k] = malla(vereda)
		if (_art[k] as ArrayMesh).get_surface_count() > 0:
			draw_mesh(_art[k], null, Transform2D(), Color("545a65") if vereda else Color("737a87"))

	static func malla(vereda: bool, fija := 0.0) -> ArrayMesh:      ## fija: todas con ese medio ancho
		var v := PackedVector2Array()
		var ix := PackedInt32Array()
		for t: Dictionary in Pais.tramos:
			var pp := PackedVector2Array()
			var rr := PackedFloat32Array()
			var i: int = t.i0
			while true:
				pp.append(Vector2(Pais.pts[i].x, Pais.pts[i].z))
				rr.append(fija if fija > 0.0 else Pais.med[i] if not vereda else Pais.med[i] + Pais.ver[i] if Pais.ver[i] > 0.05 else 0.0)
				if i >= int(t.i1):
					break
				i = mini(i + (6 if fija > 0.0 else 2), t.i1)
			var n := pp.size()
			for j in n:
				var d := (pp[mini(j + 1, n - 1)] - pp[maxi(j - 1, 0)]).orthogonal().normalized() * rr[j]
				v.append(pp[j] + d)
				v.append(pp[j] - d)
				if j > 0 and (rr[j] > 0.0 or rr[j - 1] > 0.0):
					var o := v.size()
					ix.append_array([o - 4, o - 3, o - 2, o - 3, o - 1, o - 2])
			for j: int in [0, n - 1]:      # las puntas, redondas: asi los cruces quedan llenos
				if rr[j] <= 0.0:
					continue
				var c := v.size()
				v.append(pp[j])
				for q in 14:
					v.append(pp[j] + Vector2.from_angle(q * TAU / 14.0) * rr[j])
					ix.append_array([c, c + 1 + q, c + 1 + (q + 1) % 14])
		var m := ArrayMesh.new()
		if ix.size() > 0:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_INDEX] = ix
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

	func _line(p: PackedVector3Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for i in range(0, p.size(), 3):
			o.append(Vector2(p[i].x, p[i].z))
		o.append(Vector2(p[-1].x, p[-1].z))
		return o


## Con Japon entero en la pantalla las rutas medirian menos de un pixel: ahi se dibujan mas gordas.
class Lejos extends Node2D:
	func _draw() -> void:
		if not Base._art.has("lejos"):
			Base._art["lejos"] = Base.malla(false, 13.0)
		draw_mesh(Base._art["lejos"], null, Transform2D(), Color("8f97a6"))


class Over extends Control:
	var m: CityMap
	func _draw() -> void: m._draw_over(self)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE if mini else Control.MOUSE_FILTER_STOP
	_base = Base.new()
	_base.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_base)
	_lejos = Lejos.new()
	_base.add_child(_lejos)
	_over = Over.new()
	_over.m = self
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_over)


## Zonas del mapa: "" = ciudad e isla, y cada barrio. Devuelve las que entran en la vista.
func _views() -> Array:
	var r := Rect2(center, Vector2.ZERO).grow(size.length() * 0.5 / scale_px)
	var o := []
	if r.intersects(Rect2(-1100, -1200, 3200, 2200)):
		o.append("")
	for id: String in ShibuyaPlan.infos:
		var w: Dictionary = ShibuyaPlan.infos[id]
		if r.intersects(Rect2(w.origin.x + w.map.position.x, w.origin.z + w.map.position.y, w.map.size.x, w.map.size.y)):
			o.append(id)
	return o


## Centro de cada zona, para saltar de una a otra.
static func jumps() -> Array:
	var o := [["Ciudad Neón", Vector2(0, -20)], ["Isla Umihoshi", Vector2(1850, 670)], ["Hoshimi-chō", Vector2(1814, 865)]]
	for id: String in ShibuyaPlan.infos:
		var w: Dictionary = ShibuyaPlan.infos[id]
		o.append([w.name, Vector2(w.origin.x, w.origin.z)])
	for s: Dictionary in Pais.sitios:
		o.append([s.n, Vector2(s.o[0], s.o[2])])
	return o


func to_px(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) - center).rotated(rot) * scale_px + size * 0.5


func to_world(q: Vector2) -> Vector3:
	var v := ((q - size * 0.5) / scale_px).rotated(-rot) + center
	return Vector3(v.x, 0, v.y)


func _process(_dt: float) -> void:
	if not is_visible_in_tree() or world == null:
		return
	if mini:
		_wait -= _dt      # 30 veces por segundo alcanza y sobra
		if _wait > 0.0:
			return
		_wait = 0.03
		var p := world.focus()
		center = Vector2(p.x, p.z)
		rot = world.heading() if not world.fleet.driving else world.fleet.driving.global_rotation.y
	_far_art()
	_base.scale = Vector2.ONE * scale_px
	_lejos.visible = scale_px < 0.17
	_base.rotation = rot
	_base.position = size * 0.5 - (center * scale_px).rotated(rot)
	_over.queue_redraw()


## Los mapas de los lugares lejanos se cargan cuando entran en la vista y se sueltan al irse.
var _far: Dictionary = {}
func _far_art() -> void:
	var seen := _views().filter(ShibuyaPlan.is_far)
	for id: String in _far.keys():
		if id not in seen:
			_far[id].queue_free()
			_far.erase(id)
	for id: String in seen:
		if _far.has(id):
			continue
		var w: Dictionary = ShibuyaPlan.infos[id]
		var s := Sprite2D.new()
		s.texture = load("res://assets/%s/mapa.png" % id)
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.position = Vector2(w.origin.x + w.map.position.x, w.origin.z + w.map.position.y)
		s.scale = w.map.size / s.texture.get_size()
		_base.add_child(s)
		_far[id] = s


## Icono suelto de la planilla, para botones y referencias.
static func icon(id: String) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = SHEET
	a.region = _cell(id)
	return a


static func _cell(id: String) -> Rect2:
	var i := maxi(0, ICONS.find(id))
	return Rect2(i % 8 * 64.0, i / 8 * 64.0, 64, 64)


## Dibuja un icono. Con `edge` se queda en el borde del mapa, con `over` tapa a los demas; si no, cede el lugar.
func _mark(o: Control, p: Vector3, d: Array, r: float, edge := false, over := false) -> bool:
	var q := to_px(p)
	var box := Rect2(Vector2.ZERO, size).grow(-r * 0.9)
	var out := not box.has_point(q)
	if out:
		if not edge:
			return false
		q = q.clamp(box.position, box.end)
		r *= 0.82
	if not over:
		for e: Vector2 in _used:
			if absf(e.x - q.x) < r * 1.55 and absf(e.y - q.y) < r * 1.55:
				return false
	_used.append(q)
	o.draw_texture_rect_region(SHEET, Rect2(q - Vector2.ONE * r, Vector2.ONE * r * 2.0), _cell(d[0]), Color(d[1]))
	return true


func _shown(t: String) -> bool: return filter == "" or filter == t or filter == "school" and t == "juku"


## Lo fijo del mapa: lugares para visitar, locales, estaciones, carreras, paradas y casas en venta.
func _iconos(o: Control, r: float) -> void:
	if filter in ["", "visita"] and scale_px > 0.3:
		for e: Array in _visitas():
			_mark(o, e[1], [e[2], VER[1]], r * 0.95)
	for v: Dictionary in _places():
		if _shown(v.type) and (scale_px > 0.3 or filter != ""):
			_mark(o, v.out, POI[v.type], r, mini and v.type == "garaje")
	if filter in ["", "visita"] and (not mini or scale_px > 0.2):
		var con: Dictionary = Life.s.get("sellos", {})
		for s: Dictionary in Pais.sitios:
			if Aeropuerto.es(s):
				_mark(o, Vector3(s.o[0], 0, s.o[2]), POI.airport, r, false, not mini)
				continue
			_mark(o, Vector3(s.o[0], 0, s.o[2]), [SITIO.get(s.id, "star"), "ffd23a" if con.has(s.id) else "ff9ac0"], r * 0.95, false, not mini and scale_px < 0.3)
	var seen := _views()
	for z: String in seen:
		if z != "" and ShibuyaPlan.wards[z].is_open() and scale_px > 0.45 and (filter == "" or filter == "ramen"):
			var wd: Ward = ShibuyaPlan.wards[z]
			for e: Array in wd.data.yatai:
				_mark(o, wd.at(e[0], e[1]), OWN.yatai, r * 0.72)
		if filter in ["", "bus"]:
			_mark(o, ShibuyaPlan.arrival(z) if z != "" else Transit.TRAIN, OWN.train, r, false, not mini)
	if not mini:
		if filter in ["", "race"]:
			for id: String in LifeEvents.RACE_AT:
				_mark(o, LifeEvents.RACE_AT[id], OWN.race if Life.events.open(id) else ["flag", "8a8a8a"], r, false, filter == "race")
			for id: String in RoadRace.LIST:
				_mark(o, RoadRace.start_of(id), ["flag", "ffd23a"], r, false, filter == "race")
		if filter == "bus" or filter == "" and scale_px > 0.7:
			for s: Dictionary in Transit.STOPS:
				_mark(o, s.pos, OWN.stop, r * 0.85, false, filter == "bus")
		if filter == "forsale" or filter == "" and scale_px > 1.0:
			for id: String in CityPlan.properties:
				if not Life.estate.mine(id):
					_mark(o, Life.estate.door(id), OWN.forsale, r * 0.9, false, false)
	elif scale_px > 0.5:
		for s: Dictionary in Transit.STOPS:
			_mark(o, s.pos, OWN.stop, r * 0.75)


func _draw_over(o: Control) -> void:
	if world == null or world.fleet == null:
		return
	if world.route.size() > 1:
		var l := PackedVector2Array()
		var from := world.focus()
		l.append(to_px(from))
		for p in world.route if not mini else world.route.slice(0, 90):
			l.append(to_px(p))
		o.draw_polyline(l, Color(0, 0, 0, 0.6), 8.0 if mini else 9.0)
		o.draw_polyline(l, Waypoint.color(world.target.get("kind", "user")), 4.5 if mini else 5.5)
	_used.clear()
	var r := 13.5 if mini else clampf(scale_px * 26.0, 14.0, 26.0)
	# Primero lo propio: si no entran todos, los locales son los que ceden
	if not world.target.is_empty():
		_mark(o, world.target.pos, OWN.target, r * 1.15, true, true)
	if world.story and filter == "" and not world.road.on:
		for e: Array in world.story.marks():
			_mark(o, e[1], OWN.story, r * (1.1 if e[2] else 0.95), e[2], true)
	for k: int in world.net.friends:
		var f: Dictionary = world.net.friends[k]
		if f.to != Vector3.INF:
			_mark(o, f.to, OWN.love if Life.duo.couple() and world.net.duo.partner() == k else OWN.friend, r * 1.05, true, true)
	if world.courier and world.courier.where().is_finite():
		_mark(o, world.courier.where(), OWN.courier, r, true, true)
	for id: String in Life.s.props:
		_mark(o, Life.estate.door(id), OWN.home, r * 1.1, mini and id == Life.s.get("home", ""), true)
	for c: Dictionary in Life.s.cars:
		var p := world.fleet.position_of(c)
		if p.is_finite() and str(int(c.uid)) != world.fleet.uid:
			_mark(o, p, [_vehicle_icon(c.model), "ffffff"], r * 0.92)
	for id: String in Life.s.get("craft", []):
		_mark(o, world.craft.rigs[id].global_position, OWN[CraftWorld.RIGS[id].kind], r)
	_iconos(o, r)
	if world.heat and world.heat.stars > 0:      # patrulleros y policias a pie, y la zona donde lo buscan
		var on := int(Time.get_ticks_msec() / 260) % 2 == 0
		if not world.heat.seen:
			o.draw_circle(to_px(world.heat.spot), 90.0 * scale_px, Color(0.3, 0.55, 1.0, 0.16))
		for c in world.heat.cars:
			if c.on:
				o.draw_circle(to_px(c.position).clamp(Vector2.ONE * 8.0, size - Vector2.ONE * 8.0), 7.5, Color("ff4a4a") if on else Color("5aa0ff"))
		for b in world.extras.cops():
			o.draw_circle(to_px(b.pos), 4.5, Color("5aa0ff"))
	var me := to_px(world.focus())
	var a := rot - world.heading()
	var t := PackedVector2Array([Vector2(0, -12), Vector2(8.5, 9), Vector2(0, 4.5), Vector2(-8.5, 9)])
	var bk := PackedVector2Array([Vector2(0, -16), Vector2(12, 12.5), Vector2(0, 7.5), Vector2(-12, 12.5)])
	for i in 4:
		t[i] = me + t[i].rotated(a)
		bk[i] = me + bk[i].rotated(a)
	o.draw_colored_polygon(bk, Color(0, 0, 0, 0.75))
	o.draw_colored_polygon(t, Color.WHITE)
	if not mini:
		var f := UITheme.font("num")
		var names: Array = []
		if scale_px > 0.3:
			var seen := _views()
			names = (CITY + VIA) if "" in seen else []
			for z: String in seen:
				if z != "":
					var w: Dictionary = ShibuyaPlan.infos[z]
					names = names + w.labels.map(func(e: Array) -> Array: return [e[0], w.origin.x + e[1], w.origin.z + e[2]])
		else:
			names = jumps().map(func(e: Array) -> Array: return [e[0], e[1].x, e[1].y])
		for lb: Array in names:
			var q := to_px(Vector3(lb[1], 0, lb[2])) - Vector2(f.get_string_size(lb[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x * 0.5, 0)
			o.draw_string_outline(f, q, lb[0], HORIZONTAL_ALIGNMENT_CENTER, -1, 20, 6, Color(0, 0, 0, 0.7))
			o.draw_string(f, q, lb[0], HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color(1, 1, 1, 0.75))


static func _vehicle_icon(model: String) -> String:
	return "moto" if "moto" in model else "truck" if model in ["titan_truck", "cargo_van", "hako_kei"] else "bus" if "bus" in model else "taxi" if "taxi" in model else "car"


## Locales con icono de las zonas que se estan mirando, en orden de prioridad. Se arma una sola vez.
func _places() -> Array:
	if _list.is_empty():
		CityPlan.ensure()
		for t: String in PRIMERO + POI.keys().filter(func(k: String) -> bool: return not PRIMERO.has(k)):
			for v: Dictionary in CityPlan.venues.values():
				if v.type == t:
					var z: String = v.get("zone", "")
					z = "" if z == "isla" else z
					if not _list.has(z):
						_list[z] = []
					_list[z].append(v)
	var o := []
	for z: String in _views():
		o = o + _list.get(z, [])
	return o


var _ver := {}
## Santuarios, templos, miradores y demas de los lugares a la vista: [nombre, posicion, icono].
func _visitas() -> Array:
	var o := []
	for z: String in _views():
		if z == "":
			continue
		if not _ver.has(z):
			var w: Ward = ShibuyaPlan.wards[z]
			_ver[z] = []
			for h: Array in w.info.get("hitos", []) + ShibMarks.PLACES.get(z, []):
				if VISITA.has(h[0]):
					_ver[z].append([VISITA[h[0]][1], Vector3(w.origin.x + float(h[1]), w.origin.y, w.origin.z + float(h[2])), VISITA[h[0]][0]])
		o = o + _ver[z]
	return o


## Acerca o aleja sin mover lo que hay bajo `foco` (el centro de la pantalla si no se dice).
func zoom(k: float, foco := Vector2.INF) -> void:
	var q := foco if foco.is_finite() else size * 0.5
	var a := to_world(q)
	scale_px = clampf(scale_px * k, _todo_px() * 0.9, 3.0)
	var b := to_world(q)
	center += Vector2(a.x - b.x, a.z - b.z)
	_tope()


## Todo el pais y la isla de Ciudad Neon: hasta donde se puede arrastrar.
static func limites() -> Rect2:
	Pais.ensure()
	return Rect2(Pais.x0, Pais.z0, (Pais.nx - 1) * Pais.PASO, (Pais.nz - 1) * Pais.PASO).merge(Rect2(-2600, -2100, 5200, 4400))


func _todo_px() -> float:
	var r := limites()
	return minf(size.x / r.size.x, size.y / r.size.y) if size.x > 0.0 else 0.02


func _tope() -> void:
	var r := limites()
	center = center.clamp(r.position, r.end)


## Japon entero en la pantalla.
func ver_todo() -> void:
	center = limites().get_center()
	scale_px = _todo_px()


func _gui_input(e: InputEvent) -> void:
	if mini:
		return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
		zoom(1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89, e.position)
	elif e is InputEventScreenTouch:
		if e.pressed:
			_touch[e.index] = e.position
			_moved = 0.0 if _touch.size() == 1 else 99.0
		else:
			if _moved < 14.0 and _touch.size() == 1:
				_pick(e.position)
			_touch.erase(e.index)
		accept_event()
	elif e is InputEventScreenDrag and _touch.has(e.index):
		if _touch.size() == 1:
			center -= e.relative / scale_px
			_moved += e.relative.length()
		else:
			var k := _touch.keys()
			var d0: float = _touch[k[0]].distance_to(_touch[k[1]])
			var m0: Vector2 = (_touch[k[0]] + _touch[k[1]]) * 0.5
			_touch[e.index] = e.position
			var m1: Vector2 = (_touch[k[0]] + _touch[k[1]]) * 0.5
			center -= (m1 - m0) / scale_px      # con dos dedos tambien se arrastra
			zoom(clampf(_touch[k[0]].distance_to(_touch[k[1]]) / maxf(d0, 20.0), 0.8, 1.25), m1)
		_touch[e.index] = e.position
		_tope()
		accept_event()


func _pick(q: Vector2) -> void:
	var o: Array = []                # [nombre, posicion]
	for v: Dictionary in _places():
		if _shown(v.type):
			o.append([v.name, v.out])
	if filter in ["", "visita"]:
		o = o + _visitas()
		for s: Dictionary in Pais.sitios:
			o.append([s.n, Vector3(s.o[0], s.o[1], s.o[2])])
	if filter in ["", "race"]:
		for id: String in LifeEvents.RACE_AT:
			o.append([Life.data.races[id].name, LifeEvents.RACE_AT[id]])
		for id: String in RoadRace.LIST:
			o.append([RoadRace.LIST[id][0], RoadRace.start_of(id)])
	if filter == "":
		for e: Array in world.story.marks():
			o.append(["Historia: " + e[0], e[1]])
	o.append(["Estación de trenes a Tokio", Transit.TRAIN])
	for z: String in _views():
		if z == "":
			continue
		var wd: Ward = ShibuyaPlan.wards[z]
		for e: Array in wd.data.yatai if wd.is_open() else []:
			o.append([["Puesto de ramen", "Puesto de takoyaki", "Puesto de oden y sake"][int(e[3])], wd.at(e[0], e[1])])
		o.append(["Estación de " + wd.info.name, wd.arrival()])
	if filter == "bus":
		for s: Dictionary in Transit.STOPS:
			o.append(["Parada " + s.name, s.pos])
	for id: String in CityPlan.properties:
		if Life.estate.mine(id) or filter == "forsale" or filter == "" and scale_px > 1.0:
			o.append([CityPlan.properties[id].name + ("" if Life.estate.mine(id) else " · en venta"), Life.estate.door(id)])
	for c: Dictionary in Life.s.cars:
		if world.fleet.position_of(c).is_finite():
			o.append([Life.garage.title(c), world.fleet.position_of(c)])
	for f: Dictionary in world.net.friends.values():
		if f.to != Vector3.INF:
			o.append([f.name, f.to])
	var best := 30.0
	var nm := ""
	var at := Vector3.ZERO
	for e: Array in o:
		var d := to_px(e[1]).distance_to(q)
		if d < best:
			best = d
			nm = e[0]
			at = e[1]
	if nm == "":
		at = to_world(q)
		if ViaPlan.isle_has(at):
			at.y = ViaPlan.IY
			nm = CityPlan.district_at(at)
		elif ShibuyaPlan.here(at):
			var wd := ShibuyaPlan.of(at)
			var c := Vector2(at.x - wd.origin.x, at.z - wd.origin.z)
			if not wd is PaisWard and not (wd.info.map as Rect2).has_point(c) or wd is PaisWard and Pais.hay_agua(at.x, at.z):
				return
			at.y = wd.height(at.x, at.z)
			nm = wd.address(at)
		elif at.x > 760.0 and at.z > -400.0 or Terrain.isla(at.x, at.z) > 0.96:
			return      # en el medio de la bahia no hay a donde ir
		else:
			nm = CityPlan.address(CityPlan.block_at(at), at) if CityPlan.in_city(at) else "Punto marcado"
	picked.emit(nm, at)

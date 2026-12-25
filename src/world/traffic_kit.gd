class_name TrafficKit
extends RefCounted
## Modelos livianos de trafico: una malla y un material por tipo.

const PAINTS := [Color(0.02, 0.022, 0.026), Color(0.55, 0.56, 0.57), Color(0.30, 0.31, 0.33), Color(0.72, 0.72, 0.70), Color(0.30, 0.02, 0.02), Color(0.02, 0.06, 0.20), Color(0.10, 0.12, 0.13), Color(0.42, 0.20, 0.03), Color(0.03, 0.14, 0.11), Color(0.20, 0.03, 0.22)]
const PAINTS_ANIME := [Color(0.055, 0.065, 0.10), Color(0.80, 0.82, 0.86), Color(0.86, 0.86, 0.84), Color(0.62, 0.045, 0.06), Color(0.10, 0.28, 0.62), Color(0.30, 0.62, 0.72), Color(0.88, 0.48, 0.56), Color(0.90, 0.56, 0.10), Color(0.28, 0.58, 0.34), Color(0.52, 0.42, 0.74)]
## En el estilo anime los autos comunes son los japoneses de tools/autos_anime.py; los del garaje no cambian.
const CAMBIO := {"aurora_sedan": "sora_hatch", "nimbo_hatch": "koto_kei", "kodiak_suv": "kumo_hatch", "brisa_hatch": "akane_hatch", "aurora_wagon": "mori_mini", "volta_ev": "tsuki_coupe", "nido_van": "koto_kei", "pampa_pickup": "hako_kei", "metro_bus": "miyako_bus", "centella_coupe": "tsuki_coupe", "duna_4x4": "mori_mini"}
## Deportivos y furgoneta de dibujo plano (tools/autos_toon.py). En la calle hay unos pocos por partida: cada modelo distinto es un dibujo mas.
const TOON := ["hachi_86", "sakura_s", "hana_5", "rota_7", "raijin_vi", "zeta_35", "savia_7", "tsubame_2000", "oni_r", "ryu_mk4", "kaze_ns", "fuji_22", "hakobu_van"]
static var _toon: Array = []
static var _m: Dictionary = {}
static var _info: Dictionary = {}
static var _glass: ShaderMaterial


static func de_calle() -> Array:
	if _toon.is_empty() and Estilo.anime:
		var o := TOON.slice(0, 12)
		o.shuffle()
		_toon = ["hakobu_van"] + o.slice(0, 5)
	return _toon


static func comun(id: String) -> String: return CAMBIO.get(id, id) if Estilo.anime else id
static func one_sided(id: String) -> bool: return id in CAMBIO.values() or id in TOON      ## los del estilo anime no traen el lado de adentro de la carroceria
static func paint(k: int) -> Color: return (PAINTS_ANIME if Estilo.anime else PAINTS)[k % PAINTS.size()]


static func has(id: String) -> bool:
	return not info(id).is_empty() or FileAccess.file_exists("res://vehicles/%s/atlas.png" % id)


static func info(id: String) -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/traffic.json"))
	return _info.get(id, {})


## Malla del auto: superficie 0 todo lo opaco (con cabina y ruedas que giran), 1 los vidrios.
static func mesh(id: String) -> Mesh:
	if _m.is_empty():
		_glass = ShaderMaterial.new()
		_glass.shader = load("res://shaders/car_glass.gdshader")
		var r := (load("res://assets/models/traffic_cars.glb") as PackedScene).instantiate()
		for n: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var k := String(n.name)
			var m := ShaderMaterial.new()
			if ResourceLoader.exists("res://vehicles/%s/atlas.png" % k):
				m.shader = load("res://shaders/pack_traffic.gdshader")
				m.set_shader_parameter("atlas", load("res://vehicles/%s/atlas.png" % k))
				m.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
				full_color(m, k)
			else:
				m.shader = load("res://shaders/traffic_car.gdshader")
			var ax := PackedVector4Array()
			var w: Array = info(k).wheels
			for q in 4:
				var a: Array = w[mini(q, w.size() - 1)]
				ax.append(Vector4(a[0], a[1], a[2], 1.0 if float(a[2]) < 0.0 else 0.0))
			m.set_shader_parameter("wheel", ax)
			n.mesh.surface_set_material(0, m)
			if n.mesh.get_surface_count() > 1:
				n.mesh.surface_set_material(1, _glass)
			_m[k] = n.mesh
		r.free()
	return _m[id]


## Autos con atlas a todo color: avisa al material y le pasa las medidas para ubicar las opticas.
static func full_color(m: ShaderMaterial, id: String) -> void:
	var i := info(id)
	if i.get("color", false):
		m.set_shader_parameter("color", true)
		m.set_shader_parameter("punta", Vector2(float(i.L), float(i.W)) * 0.5)


# ------------------------------------------------------------- cabina y conductores

static var _cab: Dictionary = {}
## Cabina para los modelos que maneja el jugador: "id" y "id_volante".
static func cabin(id: String) -> Mesh:
	if _cab.is_empty():
		var r := (load("res://assets/models/cabinas.glb") as PackedScene).instantiate()
		for n: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			_cab[String(n.name)] = n.mesh
		r.free()
	return _cab.get(id)


const DRIVERS := 4
static var _dr: Array[Mesh] = []
## Conductor liviano sentado al volante (tests/dev/bake_driver.gd).
static func driver(k: int) -> Mesh:
	if _dr.is_empty():
		for i in DRIVERS:
			var m := load(("res://assets/anime/gente/conductor_%d.res" if Estilo.anime else "res://assets/models/conductor_%d.res") % i) as ArrayMesh
			var s := ShaderMaterial.new()
			s.shader = load("res://shaders/car_driver.gdshader")
			s.set_shader_parameter("tex", load(("res://assets/anime/gente/%02d.png" if Estilo.anime else "res://assets/shibuya/gente/%02d.png") % int(m.resource_name)))
			for q in m.get_surface_count():
				m.surface_set_material(q, s)
			_dr.append(m)
	return _dr[k]


## Donde va el conductor respecto del auto, o null si no lleva (motos, autos sin datos).
static func seat(id: String) -> Variant:
	var i := info(id)
	return at_seat(Vector3(i.seat[0], i.seat[1], i.seat[2]), float(i.scale)) if i.has("seat") else null


## La cadera de la pose "drive" queda a 0.58 m del origen: se baja hasta el almohadon.
static func at_seat(p: Vector3, k := 1.0) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * k), p - Vector3(0, 0.49 * k, 0))

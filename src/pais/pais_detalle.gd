class_name PaisDetalle
extends RefCounted
## Lo que crece y lo que se construyo en el campo: bosques, casas, barrios de las afueras, los costados de las rutas y las maquetas
## de los lugares. `sembrar` y `maqueta` corren en un hilo y dejan listos los datos de cada MultiMesh; `poner` los cuelga del casillero.

const ARBOL := 9.143                 ## separacion de los arboles
const CERCA := [42.0, 54.0, 66.0, 92.0]           ## hasta donde se ven los arboles de cerca
const CASA := [62.0, 78.0, 92.0, 115.0]           ## y las casas con detalle
## Cada zona de bosque (manchas de unos 190 m) tiene sus arboles: pocos por zona, muchos en total.
const TIPOS := {"nieve": ["abeto", "pino_joven", "abedul_b", "abeto", "sugi"], "monte": ["sugi", "sugi_b", "cipres", "pine_b", "broad_b"], "cedros": ["sugi", "sugi_b", "sugi", "sugi_b", "cipres"], "abedules": ["abedul", "abedul_b", "abedul", "abeto", "abedul_b"],
	"alto": ["pino_rojo", "karamatsu", "abeto", "pino_joven", "abedul_b"], "bosque": ["haya", "zelkova", "broad_a", "cipres", "arbolito"], "bosque_b": ["broad_a", "broad_b", "haya", "arbolito", "kaki"], "bosque_c": ["zelkova", "cipres", "broad_b", "sugi", "arbolito"],
	"rojo": ["momiji", "momiji", "roble_o", "broad_b"], "rosa": ["sakura", "broad_a", "sakura", "arbolito"], "dorado": ["ginkgo", "abedul_o", "roble_o", "karamatsu"]}
const NUEVOS := ["sugi", "sugi_b", "cipres", "haya", "zelkova", "arbolito", "kaki", "karamatsu", "pino_rojo", "pino_joven", "abeto", "abedul", "abedul_b", "abedul_o", "roble_o", "seco"]
const SUELO := [24.0, 32.0, 40.0, 52.0]           ## hasta donde se ve lo del piso del bosque
const RALO := [0.45, 0.72, 1.0, 1.0]              ## y cuanto hay
## Casas: las propias (c_) y las de Sketchfab (k_, creditos en LICENCIAS.md). El orden es el tono de la version de lejos.
const CASAS := ["c_0", "c_1", "c_2", "c_3", "c_4", "c_5", "c_6", "c_7", "c_8", "k_barrio1", "k_barrio2", "k_barrio3", "k_esquina", "k_miyama", "k_solar", "k_tienda", "k_pescador", "k_deptos", "k_templo", "k_dojo"]
const TONOS := [["f1efe8", "3b4252"], ["d8cdbf", "4a4f58"], ["dccbb8", "2f4a72"], ["f1efe8", "3a3d44"], ["a8927e", "7a4334"], ["cfc5b8", "45505e"], ["cdb892", "8d774d"], ["cdb892", "9c8658"], ["e4e1da", "3a3f4a"], ["e9e9ea", "3c4344"], ["d5d7da", "39403f"],
	["9a5630", "464a4c"], ["b05a3a", "8a6a62"], ["d9d4c8", "c9c3b6"], ["c9a98e", "7c7468"], ["d8cfc6", "77706c"], ["a48a68", "3e5468"], ["8f8e92", "77787c"], ["c8cde2", "6a7086"], ["d8c8b8", "6c6866"],
	["b5aa99", "6b6c70"], ["8c6f5c", "5d5e62"], ["b4b8bf", "7b7d82"], ["6f7a88", "585c62"], ["d9d3c5", "8a8a88"], ["a99a90", "66666a"], ["c7c9cd", "707378"], ["7f6a5f", "56565a"], ["e2dccf", "8f8d88"], ["9aa3ad", "64686e"], ["c2a58f", "6b6764"], ["8795a6", "5a6068"]]
const BARRIO := ["c_0", "k_barrio1", "c_1", "k_barrio2", "c_3", "k_barrio3", "c_4", "k_deptos", "c_2", "c_5"]
const CAMPO := ["c_6", "c_1", "k_solar", "c_7", "c_4", "c_8", "c_5", "c_6", "k_barrio3", "c_3"]
## Hasta donde se ven con volumen los edificios (Edificios); mas alla, su caja, sin crecer ni achicarse.
const EDIF := [70.0, 95.0, 130.0, 180.0]
const CERCADAS := ["c_0", "c_1", "c_2", "c_3", "c_4", "c_5", "c_6", "c_7", "c_8", "k_barrio1", "k_barrio2", "k_barrio3", "k_solar"]      ## las que pueden llevar muro
const NEGOCIO := ["k_esquina", "k_miyama", "k_tienda"]

var mallas: Dictionary = {}          ## id -> malla
const RADIO_B := 0.8                 ## media piedra a ras del agua: roca_b y roca_d
const RADIO_D := 0.6
var _choques: Dictionary = {}        ## lote -> forma
var _caja_de: Dictionary = {}        ## casa -> AABB
var _maq: PackedByteArray
var _maq_ind: Dictionary = {}
var _maq0 := 0
var _alambre: Material
var _fuji := Vector2.ZERO


func preparar() -> void:
	for id: String in ["pine_a", "pine_b", "broad_a", "broad_b", "momiji", "sakura", "ginkgo"]:
		var t := Models.tree(id)
		mallas[id] = t[0]
		mallas["l_" + id] = Models.lejano(id)
	for id: String in NUEVOS:
		mallas[id] = Models.bosque(id)
		mallas["l_" + id] = Models.lejano(id)
	for id: String in Models.MANCHAS:
		mallas["m_" + id] = Models.mancha(id)
	for id: String in ["rana", "caido_b", "seco_b", "seco_c", "roca_b", "roca_d", "loto_hoja"]:
		mallas[id] = Models.bosque(id)
	mallas["m_tablas"] = _tablas()
	for id: String in CASAS:
		mallas[id] = Models.pueblo(id)
		_caja_de[id] = mallas[id].get_aabb()
	for id: String in ["poste", "baranda", "flecha", "delineador", "cartel", "kakashi", "secado", "invernadero", "jizo", "parada", "espejo"]:
		mallas[id] = Models.pueblo(id)
	preparar_casas()
	_alambre = ShaderMaterial.new()
	_alambre.shader = load("res://shaders/shib_wire.gdshader")
	_fuji = Vector2(Pais.datos.fuji[0], Pais.datos.fuji[1])
	if FileAccess.file_exists(Pais.DIR + "maquetas.bin"):
		_maq = FileAccess.get_file_as_bytes(Pais.DIR + "maquetas.bin")
		var n := _maq.decode_u32(0)
		_maq_ind = JSON.parse_string(_maq.slice(4, 4 + n).get_string_from_utf8())
		_maq0 = 4 + n


func preparar_casas() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pais_casa.gdshader")
	m.set_shader_parameter("ruido", load("res://assets/textures/noise.png"))
	for k in 2:
		var l := PackedColorArray()
		for t: Array in TONOS:
			l.append(Color(t[k]))
		m.set_shader_parameter(["pared", "tejas"][k], l)
		if k == 0:
			Edificios.material().set_shader_parameter("pared", l)
	mallas["caja"] = _volumen(false, m)
	mallas["casa"] = _volumen(true, m)
	for id: String in Edificios.MODELOS.keys() + Edificios.LOTES:
		mallas[id] = Edificios.malla(id)
		if id in Edificios.LOTES:
			_choques[id] = Edificios.choque(mallas[id])


## Caja o casa a dos aguas de lado 1, apoyada en y = 0. La cumbrera corre a lo largo de x.
static func _volumen(aguas: bool, m: Material) -> ArrayMesh:
	var b := MeshBuffer.new()
	var h := 0.70 if aguas else 1.0
	var w := 0.5
	var pared := Color(0, 0, 0)
	var techo := Color(1, 0, 0)
	b.quad_pts(Vector3(-w, 0, w), Vector3(w, 0, w), Vector3(w, h, w), Vector3(-w, h, w), Vector2.ONE, pared)
	b.quad_pts(Vector3(w, 0, -w), Vector3(-w, 0, -w), Vector3(-w, h, -w), Vector3(w, h, -w), Vector2.ONE, pared)
	b.quad_pts(Vector3(w, 0, w), Vector3(w, 0, -w), Vector3(w, h, -w), Vector3(w, h, w), Vector2.ONE, pared)
	b.quad_pts(Vector3(-w, 0, -w), Vector3(-w, 0, w), Vector3(-w, h, w), Vector3(-w, h, -w), Vector2.ONE, pared)
	if aguas:
		var a := 0.57
		var l := 0.655
		for s: float in [1.0, -1.0]:
			var x := a * s
			b.quad_pts(Vector3(-x, l, a * s), Vector3(x, l, a * s), Vector3(x, 1, 0), Vector3(-x, 1, 0), Vector2.ONE, techo)
			var i := b.vert(Vector3(w * s, h, w * s), Vector3(s, 0, 0), Vector2.ZERO, pared)      # timpano
			b.vert(Vector3(w * s, h, -w * s), Vector3(s, 0, 0), Vector2.ZERO, pared)
			b.vert(Vector3(w * s, 0.985, 0), Vector3(s, 0, 0), Vector2.ZERO, pared)
			b.idx.append_array([i, i + 2, i + 1])
	else:
		b.quad_pts(Vector3(-w, 1, w), Vector3(w, 1, w), Vector3(w, 1, -w), Vector3(-w, 1, -w), Vector2.ONE, techo)
	return Models.mesh_from({m: b})


static func _al(x: int, z: int, s := 0) -> float:      ## azar fijo por lugar
	var h := (x * 73856093) ^ (z * 19349663) ^ (s * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFFFF) / 65536.0


static func _az(x: int, z: int, s: int) -> float:      ## lo mismo, mejor mezclado: para sacar varios azares del mismo punto
	var h := (x * 73856093 + z * 19349663 + s * 83492791) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xFFFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFF) / 65536.0


static func _mete(l: Dictionary, id: String, at: Vector3, giro: float, s: Vector3, cu: Color) -> void:
	if not l.has(id):
		l[id] = PackedFloat32Array()
	var c := cos(giro)
	var n := sin(giro)
	l[id].append_array([c * s.x, 0.0, n * s.z, at.x, 0.0, s.y, 0.0, at.y, -n * s.x, 0.0, c * s.z, at.z, cu.r, cu.g, cu.b, cu.a])


static func _mete_t(l: Dictionary, id: String, t: Transform3D, alcance: float, nieve := 0.0) -> void:
	if not l.has(id):
		l[id] = PackedFloat32Array()
	var b := t.basis
	l[id].append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, nieve, 0.0, 0.0, alcance])


## z: 0 casillero de 128 m (todo el detalle), 1 de 256, 2 de 512 y 3 de 1024 (menos arboles y mas grandes).
func sembrar(r: Rect2, z: int, e: Dictionary) -> void:
	var lejos := {}
	var subs: Array = [{}, {}, {}, {}]
	var solidos := []
	var vecinos := []
	for p: Dictionary in Pais.placas.values():
		if (p.r as Rect2).intersects(r.grow(20.0)):
			vecinos.append(p)
	_bosque(r, z, vecinos.size() > 0, lejos, subs, solidos)
	_casas(r, z, vecinos.size() > 0, lejos, subs, solidos)
	if z < 2:
		_costados(r, z, subs, solidos, e)
	if z == 0:
		var piso: Array = []
		for i in 16:
			piso.append({})
		_sotobosque(r, vecinos.size() > 0, piso, solidos)
		_riberas(r, piso, solidos)
		e["piso"] = piso
	e["lejos"] = lejos
	if z < 2:
		e["cerca"] = subs
	if z == 0:
		e["cajas"] = solidos


func _especie(x: float, zz: float, y: float, nieve: float, suelto: bool, i: int, j: int) -> String:
	var zona := _al(floori(x / 190.0), floori(zz / 190.0), 3)
	var otra := _al(floori(x / 190.0), floori(zz / 190.0), 41)
	if not suelto and _al(i, j, 42) < 0.012:
		return "seco"
	var l: Array = TIPOS["nieve" if nieve > 0.35 else "alto" if y > 230.0 else ("cedros" if otra < 0.42 else "abedules" if otra > 0.80 else "monte") if y > 90.0 \
		else "rojo" if zona < 0.13 else "rosa" if zona < 0.25 or suelto and zona < 0.6 else "dorado" if zona < 0.31 else "cedros" if zona > 0.86 else "bosque" if otra < 0.36 else "bosque_b" if otra < 0.68 else "bosque_c"]
	return l[int(_al(i, j, 4) * l.size())]


func _bosque(r: Rect2, z: int, junto: bool, lejos: Dictionary, subs: Array, solidos: Array) -> void:
	var o := r.position
	var paso: float = ARBOL * [1.0, 1.0, 1.75, 3.5][z]
	var tam: float = [1.0, 1.05, 1.45, 2.3][z]
	var corte: float = CERCA[GraphicsSettings.level]
	var desde := floorf(corte) * 1000.0 + 999.0
	for j in range(ceili((o.y - Pais.z0) / paso), ceili((r.end.y - Pais.z0) / paso)):
		for i in range(ceili((o.x - Pais.x0) / paso), ceili((r.end.x - Pais.x0) / paso)):
			var x := Pais.x0 + i * paso + (_al(i, j) - 0.5) * paso * 0.8
			var zz := Pais.z0 + j * paso + (_al(i, j, 1) - 0.5) * paso * 0.8
			var b := Pais.bioma(x, zz)
			var q := _al(i, j, 2)
			var suelto := b.r < 0.3 and b.g < 0.4 and q < 0.045
			if not suelto and q > b.r * 1.25 - 0.22:
				continue
			if x < o.x or zz < o.y or x >= r.end.x or zz >= r.end.y or Pais.en_neon(x, zz) or Pais.hay_agua(x, zz) or junto and (Pais.placa(x, zz, 7.0) != null or Pais.asoma(x, zz)) or Pais.ruta(x, zz).x < 8.6 or not Pais.libre(x, zz) or Pais.en_duna(x, zz) or not Pais.seco(x, zz, 2.6):
				continue
			var y := Pais.height(x, zz)
			if y > 395.0 or Pais.orilla(x, zz) and y < Pais.nivel(x, zz) + 1.3:
				continue
			if y > 110.0 and suelto and Vector2(x, zz).distance_squared_to(_fuji) < 1690000.0:      # en la ceniza del Fuji no crece nada: el bosque se corta donde dice el bioma
				continue
			var id := _especie(x, zz, y, b.a, suelto, i, j)
			var s := tam * (0.78 + 0.5 * _al(i, j, 5))
			var r0 := Pais.raw(x, zz)
			var cae := minf(Vector2(Pais.raw(x + 1.0, zz) - r0, Pais.raw(x, zz + 1.0) - r0).length() * 0.7 * s, 0.9)      # en la ladera, el tronco se hunde lo que baja el suelo
			var at := Vector3(x - o.x, y - 0.2 - cae, zz - o.y)
			var g := _al(i, j, 6) * TAU
			var nv := smoothstep(0.35, 0.6, b.a) * 0.9
			_mete(lejos, "l_" + id, at, g, Vector3.ONE * s, Color(nv, 0, 0, desde if z == 0 else 999.0 if z == 1 else 1.0))
			if z == 0:
				_mete(subs[int(at.x / 64.0) + 2 * int(at.z / 64.0)], id, at, g, Vector3.ONE * s, Color(nv, 0, 0, corte * 1.03))
				solidos.append([at, 0.0, Vector3(0.45, 3.0, 0.45) * s])


## Pone algo en el suelo de a manchones, acostado sobre la pendiente. `alto`: metros sobre el piso.
func _tira(piso: Array, o: Vector2, id: String, x: float, zz: float, giro: float, tam: float, alcance: float, y := INF) -> void:
	var at := Vector3(x - o.x, y, zz - o.y)
	var b := Basis(Vector3.UP, giro)
	if y == INF:
		at.y = Pais.height(x, zz)
		var n := Vector3(Pais.height(x - 1.2, zz) - Pais.height(x + 1.2, zz), 2.4, Pais.height(x, zz - 1.2) - Pais.height(x, zz + 1.2)).normalized()
		b = Basis(Quaternion(Vector3.UP, n)) * b
		at.y -= 0.03
	_mete_t(piso[clampi(int(at.x / 32.0), 0, 3) + 4 * clampi(int(at.z / 32.0), 0, 3)], id, Transform3D(b.scaled(Vector3.ONE * tam), at), alcance, smoothstep(0.35, 0.6, Pais.bioma(x, zz).a) * 0.9)


## El piso del bosque: helechos, hojas, ramas, hongos, piedras, tocones y algun tronco caido.
func _sotobosque(r: Rect2, junto: bool, piso: Array, solidos: Array) -> void:
	var o := r.position
	var paso := 5.4
	var lvl: int = GraphicsSettings.level
	var lejos: float = SUELO[lvl]
	for j in range(ceili((o.y - Pais.z0) / paso), ceili((r.end.y - Pais.z0) / paso)):
		for i in range(ceili((o.x - Pais.x0) / paso), ceili((r.end.x - Pais.x0) / paso)):
			var x := Pais.x0 + (i + (_az(i, j, 51) - 0.5) * 0.8) * paso
			var zz := Pais.z0 + (j + (_az(i, j, 52) - 0.5) * 0.8) * paso
			if x < o.x or zz < o.y or x >= r.end.x or zz >= r.end.y:
				continue
			var b := Pais.bioma(x, zz)
			var q := _az(i, j, 53)
			var bosque := b.r > 0.34
			if b.b > 0.45 or q > (b.r * 1.15 if bosque else 0.10 if b.g < 0.4 else 0.0) * float(RALO[lvl]) * (0.4 if b.a > 0.35 else 1.0):
				continue
			if Pais.en_neon(x, zz) or Pais.hay_agua(x, zz) or Pais.ruta(x, zz).x < 7.6 or junto and Pais.placa(x, zz, 4.0) != null or not Pais.libre(x, zz) or Pais.en_duna(x, zz) or not Pais.seco(x, zz, 2.4):
				continue
			var y := Pais.raw(x, zz)
			if y > 390.0 or Pais.orilla(x, zz) and y < Pais.nivel(x, zz) + 1.6 or y > 110.0 and b.r < 0.3 and Vector2(x, zz).distance_squared_to(_fuji) < 1690000.0:
				continue
			var k := _az(i, j, 54)
			var g := _az(i, j, 55) * TAU
			var t := 0.8 + 0.5 * _az(i, j, 56)
			var zona := _al(floori(x / 190.0), floori(zz / 190.0), 3)
			var id: String
			if b.a > 0.35:      # en la nieve asoman piedras, troncos y tocones
				id = "tronco" if k < 0.22 else "derribado" if k < 0.40 else "rocas" if k < 0.72 else "ribera"
			elif not bosque:
				id = "claro" if k < 0.75 else "matorral"
			elif k < 0.035:
				id = "tronco"
			elif k < 0.055:
				id = "derribado"
			elif k < 0.085:
				id = "rocas"
			elif zona < 0.31 and y < 90.0 and k < 0.70:
				id = "hojarasca"
			else:
				id = ["sombra", "sombra", "hojarasca", "piedras", "matorral", "tocon", "claro", "sombra"][int(_az(i, j, 57) * 8.0)]
			if id in ["tronco", "derribado"] and (Pais.ruta(x, zz).x < 13.5 or junto and Pais.placa(x, zz, 9.0) != null):      # un tronco largo no llega a pisar la calle
				id = "rocas"
			var grande := id in ["tronco", "derribado", "rocas"]
			_tira(piso, o, "m_" + id, x, zz, g, t, lejos * (1.5 if grande else 1.0))
			if grande:
				solidos.append([Vector3(x - o.x, Pais.height(x, zz) - 0.2, zz - o.y), g, {"tronco": Vector3(3.0, 1.2, 1.1), "derribado": Vector3(7.0, 0.9, 0.7), "rocas": Vector3(1.4, 1.7, 1.3)}[id] * t])


## Pasarela en zigzag (yatsuhashi) que cruza el pantano: cada cuatro tramos las tablas se corren al costado.
func _yatsuhashi(r: Rect2, q: Array, piso: Array, solidos: Array) -> void:
	var c := Vector2(q[0], q[1])
	var g := float(q[4]) * 0.7
	var d := Vector2.from_angle(g)
	var l := Vector2(-d.y, d.x)
	for lado: float in [1.0, -1.0]:
		for k in range(0 if lado > 0.0 else 1, 44):
			var p := c + d * lado * k * 2.4 + l * (1.35 if posmod(int(lado) * k, 8) < 4 else 0.0)
			var h := Pais.height(p.x, p.y)
			if Pais.pantano(p.x, p.y).x > 0.0 and h > float(q[3]) + 0.12 or Pais.ruta(p.x, p.y).x < 9.0:
				break
			if r.has_point(p):
				var y := maxf(float(q[3]) + 0.34, h + 0.10)
				_tira(piso, r.position, "m_tablas", p.x, p.y, -g, 1.0, 150.0, y)
				solidos.append([Vector3(p.x - r.position.x, y - 0.2, p.y - r.position.y), -g, Vector3(2.42, 0.2, 1.5)])


static func _tablas() -> Mesh:
	var b := MeshBuffer.new()
	for i in 6:
		b.box(Transform3D(Basis(Vector3.UP, sin(i * 5.0) * 0.02), Vector3(-1.0 + i * 0.4, -0.05, sin(i * 3.1) * 0.04)), Vector3(0.36, 0.10, 1.5), ShibMarks.col(["8f7556", "9d8262", "84694c"][i % 3], 4))
	for s: float in [-1.0, 1.0]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0.5 * s)), Vector3(2.4, 0.14, 0.14), ShibMarks.col("6b533b", 4))
		b.box(Transform3D(Basis.IDENTITY, Vector3(1.1, -0.75, 0.62 * s)), Vector3(0.16, 1.5, 0.16), ShibMarks.col("5d4833", 4))
	return Models.mesh_from({ShibMarks.material(): b})


## Lo que crece a la orilla de los arroyos y en los pantanos: cantos, juncos, espadañas, nenufares, ranas y arboles secos.
## La piedra grande que este paso del arroyo tiene adentro del agua, si tiene: x, z, radio y hacia donde corre. La misma cuenta que `_riberas`.
static func piedra(k: int) -> Vector4:
	var q := _az(k, 3, 63)
	if q >= 0.5 or _az(k, 3, 61) > float(RALO[GraphicsSettings.level]) * 0.9: return Vector4.ZERO
	var a := k * 4
	var t := _az(k, 3, 62)
	var l := PaisMundo._lado_ar(k)
	var p := Vector2(lerpf(Pais.ar[a], Pais.ar[a + 4], t), lerpf(Pais.ar[a + 1], Pais.ar[a + 5], t)) + l * (Pais.ar[a + 3] * 0.5 * 0.55 * _az(k, 3, 64))
	if Pais.ruta(p.x, p.y).x < 9.5 or not Pais.libre(p.x, p.y): return Vector4.ZERO
	return Vector4(p.x, p.y, (0.75 + 0.5 * _az(k, 3, 67)) * (RADIO_B if q < 0.12 else RADIO_D), atan2(-l.x, l.y))


func _riberas(r: Rect2, piso: Array, solidos: Array) -> void:
	var o := r.position
	var lvl: int = GraphicsSettings.level
	var lejos: float = SUELO[lvl] * 1.25
	var hechas := {}
	for j in range(floori(o.y / 32.0) - 1, floori(r.end.y / 32.0) + 1):
		for i in range(floori(o.x / 32.0) - 1, floori(r.end.x / 32.0) + 1):
			for k: int in Pais._ac.get(Vector2i(i, j), PackedInt32Array()):
				if hechas.has(k):
					continue
				hechas[k] = true
				var a := k * 4
				var l := PaisMundo._lado_ar(k)
				var caida := (Pais.ar[a + 2] - Pais.ar[a + 6]) / 7.0
				var m := Pais.ar[a + 3] * 0.5
				for n in 4:
					if _az(k, n, 61) > float(RALO[lvl]) * 0.9:
						continue
					var t := _az(k, n, 62)
					var s := -1.0 if n % 2 == 0 else 1.0
					var c := Vector2(lerpf(Pais.ar[a], Pais.ar[a + 4], t), lerpf(Pais.ar[a + 1], Pais.ar[a + 5], t))
					var q := _az(k, n, 63)
					var d := m + (0.3 + 1.3 * _az(k, n, 64))
					var id := "m_ribera"
					if n == 3 and q < 0.5:      # piedras grandes adentro del agua
						d = m * 0.55 * _az(k, n, 64)
						id = "roca_b" if q < 0.12 else "roca_d"
					elif Pais.bioma(c.x, c.y).a > 0.35:
						id = "m_ribera"
					elif caida < 0.02 and q < 0.45:
						id = "m_juncal"
						d = m + 0.4
					elif q > 0.75:
						id = ["m_sombra", "m_matorral", "m_claro", "m_piedras"][int(_az(k, n, 65) * 4.0)]
						d = m + 3.4
					var p := c + l * s * d
					if not r.has_point(p) or Pais.ruta(p.x, p.y).x < 9.5 or not Pais.libre(p.x, p.y):
						continue
					_tira(piso, o, id, p.x, p.y, _az(k, n, 66) * TAU, 0.75 + 0.5 * _az(k, n, 67), lejos)
				if _az(k, 9, 68) < 0.035 and m < 3.2:      # un arbol caido que cruza el arroyo
					var p := Vector2(Pais.ar[a], Pais.ar[a + 1])
					if r.has_point(p) and Pais.ruta(p.x, p.y).x > 14.0 and Pais.libre(p.x, p.y):
						var g := atan2(-l.y, l.x) + (_az(k, 9, 69) - 0.5) * 0.7
						_tira(piso, o, "caido_b", p.x, p.y, g, 1.35 + m * 0.18, lejos * 1.5, Pais.ar[a + 2] + 0.10)
						solidos.append([Vector3(p.x - o.x, Pais.ar[a + 2] + 0.25, p.y - o.y), g, Vector3(7.0, 0.5, 0.55)])
			var u: int = Pais._pa.get(Vector2i(i, j), -1)
			if u >= 0 and not hechas.has(-1 - u):
				hechas[-1 - u] = true
				var q: Array = Pais.pantanos[u]
				if q[2] > 55.0:
					_yatsuhashi(r, q, piso, solidos)
				var n := int(float(q[2]) * float(q[2]) * (0.13 if q[2] < 40.0 else 0.075) * float(RALO[lvl]))
				for h in n:
					var g := _az(u, h, 71) * TAU
					var p := Vector2(q[0], q[1]) + Vector2.from_angle(g) * float(q[2]) * 1.08 * sqrt(_az(u, h, 72))
					if not r.has_point(p):
						continue
					var agua := Pais.mojado(p.x, p.y)
					var e := Pais.pantano(p.x, p.y).x
					if e > 5.0 or Pais.ruta(p.x, p.y).x < 9.0:
						continue
					var f := _az(u, h, 73)
					var t := 0.8 + 0.5 * _az(u, h, 74)
					if agua > 0.24:
						if f < 0.62:
							_tira(piso, o, "m_nenufares", p.x, p.y, g * 3.0, t, lejos, float(q[3]) + 0.02)
						elif f < 0.80:
							_tira(piso, o, "m_juncal", p.x, p.y, g * 3.0, t, lejos)
						elif f < 0.86:
							var id: String = "seco_b" if f < 0.83 else "seco_c"
							_tira(piso, o, id, p.x, p.y, g * 3.0, 0.7 * t, lejos * 2.0, Pais.height(p.x, p.y))
							solidos.append([Vector3(p.x - o.x, float(q[3]) - 0.8, p.y - o.y), 0.0, Vector3(0.4, 3.0, 0.4)])
						elif f < 0.89:
							_tira(piso, o, "loto_hoja", p.x, p.y, 0.0, 0.8, lejos * 0.6, float(q[3]) + 0.02)
							_tira(piso, o, "rana", p.x, p.y, g * 5.0, 1.3, lejos * 0.6, float(q[3]) + 0.03)
					elif e < 3.0:
						_tira(piso, o, "m_juncal" if f < 0.60 else "m_ribera" if f < 0.72 else "m_matorral" if f < 0.84 else "m_claro", p.x, p.y, g * 3.0, t, lejos)


## Pone una casa: de cerca el modelo, de lejos su caja con el mismo tono.
func _casa(id: String, at: Vector3, g: float, pisa: float, z: int, lejos: Dictionary, sub: Dictionary, solidos: Array, azar: float) -> void:
	var b: AABB = _caja_de[id]
	var c := b.get_center()
	var s := Vector3(b.size.x / 1.12, b.size.y + pisa, b.size.z / 1.12)
	var k: float = CASA[GraphicsSettings.level]
	var m := at + Vector3(c.x, 0, c.z).rotated(Vector3.UP, g)
	var plano := id in ["k_miyama", "k_deptos"]
	_mete(lejos, "caja" if plano else "casa", m - Vector3.UP * pisa, g, s, Color(0.5 if plano else 0.0, (CASAS.find(id) + 0.5) / 32.0, azar, floorf(k) * 1000.0 + 999.0 if z == 0 else 1.0))
	if z == 0:
		_mete(sub, id, at, g, Vector3.ONE, Color(0, 0, 0, k * 1.03))
		solidos.append([m - Vector3.UP * pisa, g, Vector3(b.size.x * 0.9, s.y, b.size.z * 0.9)])


## El lote (i, j): que casa o edificio lleva, hacia donde mira y cuanto ocupa. {} si queda vacio. Da siempre lo mismo, lo pida el casillero que lo pida.
func _lote(i: int, j: int, z: int, lote: float) -> Dictionary:
	var x := Pais.x0 + i * lote + (_al(i, j, 7) - 0.5) * 2.0
	var zz := Pais.z0 + j * lote + (_al(i, j, 8) - 0.5) * 2.0
	var b := Pais.bioma(x, zz)
	if b.b < 0.16 or _al(i, j, 9) > b.b * 1.15 or z < 3 and (posmod(i, 5) == 0 or posmod(j, 7) == 0) and b.b > 0.5:
		return {}
	if Pais.en_neon(x, zz) or Pais.placa(x, zz, 11.0) != null or Pais.hay_agua(x, zz) or Pais.hay_agua(x + 9.0, zz + 9.0) or Pais.hay_agua(x - 9.0, zz - 9.0) or not Pais.seco(x, zz, 14.0):
		return {}
	var ru := Pais.ruta(x, zz)
	if ru.x < 13.5 or not Pais.libre(x, zz) or Paradores.frente(x, zz, 9.0):
		return {}
	var y0 := INF
	var y1 := -INF
	for q: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)]:
		var h := Pais.height(x + q.x, zz + q.y)
		y0 = minf(y0, h)
		y1 = maxf(y1, h)
	if y1 - y0 > 2.6 or Pais.orilla(x, zz) and y0 < Pais.nivel(x, zz) + 0.8:
		return {}
	var k := _al(i, j, 10)
	var g := 0.0
	var frente := ru.x < 27.0
	if frente:      # el frente a la ruta, derecho: mirando al punto mas cercano, junto a los cruces quedaban en diagonal
		var a := Pais.pts[int(ru.z)].lerp(Pais.pts[int(ru.z) + 1], ru.w)
		var d := Pais.rumbo(int(ru.z))
		var n := Vector2(-d.z, d.x).normalized()
		if n.dot(Vector2(a.x - x, a.z - zz)) < 0.0: n = -n
		g = atan2(n.x, n.y)
	elif b.b > 0.5:      # o a la callecita de la manzana
		var u := posmod(i, 5)
		g = -PI * 0.5 if u == 1 else PI * 0.5 if u == 4 else 0.0 if posmod(j, 7) >= 4 else PI
	else:
		g = _al(i / 4, j / 4, 15) * TAU
	var l := {"x": x, "z": zz, "b": b.b, "ru": ru.x, "y0": y0, "y1": y1, "k": k, "g": g, "lo": "", "id": "", "pri": _al(i, j, 25) + (1.0 if frente else 0.0)}
	if b.b > 0.62 and k > 0.62:
		var s := Vector3(12.0 + 2.0 * _al(i, j, 11), 11.0 + 28.0 * pow(_al(i, j, 12), 2.0) * smoothstep(0.6, 1.0, b.b), 12.0 + 2.0 * _al(i, j, 13))
		if z == 3:
			var ancho := minf(1.7, (ru.x - Pais.ANCHO - 0.75) / (Vector2(s.x, s.z).length() * 0.5))      # de lejos se agrandan, pero sin meterse en la ruta
			s *= Vector3(ancho, 1.0, ancho)
		l["ed"] = Edificios.de(s.y, _al(i, j, 18))
		s.y = Edificios.alto(l.ed)
		l["s"] = s
		l["caja"] = Rect2(-s.x * 0.5, -s.z * 0.5, s.x, s.z)
		if y1 - y0 < 1.3 and ru.x > 15.5:
			l.lo = "p_local" if l.ed.begins_with("e_l") else "p_autos" if _al(i, j, 19) < 0.55 else "p_cerco"
	else:
		if frente and k < 0.30 and b.b > 0.25:
			l.id = NEGOCIO[int(k * 9.99)]
		elif b.b > 0.45:
			l.id = BARRIO[int(k / 0.62 * 9.99) % 10]
		elif k > 0.90 and Pais.orilla(x + 20.0, zz + 20.0):
			l.id = "k_pescador"
		elif k > 0.985:
			l.id = "k_templo"
		else:
			l.id = CAMPO[int(k * 9.99)]
		var ca: AABB = _caja_de[l.id]
		l["caja"] = Rect2(ca.position.x, ca.position.z, ca.size.x, ca.size.z)
		if b.b > 0.30 and y1 - y0 < 1.1 and ru.x > 16.5 and l.id in CERCADAS and maxf(ca.end.x, -ca.position.x) < 7.6 and maxf(ca.end.z, -ca.position.z) < 7.6:
			l.lo = "p_casa" if _al(i, j, 19) < 0.5 else "p_casa_b"
	if l.lo != "":
		var q: AABB = mallas[l.lo].get_aabb()
		l["terreno"] = Rect2(q.position.x, q.position.z, q.size.x, q.size.z)
	return l


## Si el rectangulo `a` del lote `p` toca al `b` del lote `q`, cada uno con su giro. `aire`: metros que tienen que quedar en el medio.
static func _pisa(p: Dictionary, a: Rect2, q: Dictionary, b: Rect2, aire: float) -> bool:
	var ejes := [Vector2(cos(p.g), -sin(p.g)), Vector2(sin(p.g), cos(p.g)), Vector2(cos(q.g), -sin(q.g)), Vector2(sin(q.g), cos(q.g))]      # x y z de cada casa, vistos desde arriba
	var ca: Vector2 = Vector2(p.x, p.z) + ejes[0] * a.get_center().x + ejes[1] * a.get_center().y
	var cb: Vector2 = Vector2(q.x, q.z) + ejes[2] * b.get_center().x + ejes[3] * b.get_center().y
	for e: Vector2 in ejes:
		var ra := (absf(e.dot(ejes[0])) * a.size.x + absf(e.dot(ejes[1])) * a.size.y) * 0.5
		var rb := (absf(e.dot(ejes[2])) * b.size.x + absf(e.dot(ejes[3])) * b.size.y) * 0.5
		if absf(e.dot(cb - ca)) > ra + rb + aire:
			return false
	return true


## Si el rectangulo `a` del lote toca un edificio de la ciudad que sobresale de su borde.
static func _tapado(l: Dictionary, a: Rect2) -> bool:
	if Pais.placa(l.x, l.z, 90.0) == null:
		return false
	var n := Vector2i((a.size / 2.5).ceil())
	for j in n.y + 1:
		for i in n.x + 1:
			var e := a.position + a.size * Vector2(i, j) / Vector2(n)
			if Pais.asoma(l.x + e.x * cos(l.g) + e.y * sin(l.g), l.z - e.x * sin(l.g) + e.y * cos(l.g)):
				return true
	return false


## Que nada quede encima de nada: entre dos casas que se pisan queda la que da a la ruta, y el patio que no entra no se pone.
## Con `l.va` a false el lote queda vacio.
func _lugar(l: Dictionary, c: Vector2i, todos: Dictionary) -> void:
	l["va"] = not _tapado(l, l.caja)
	if not l.va:
		return
	if l.lo != "" and _tapado(l, l.terreno):
		l.lo = ""
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var q: Dictionary = todos.get(c + Vector2i(di, dj), {})
			if q.is_empty() or di == 0 and dj == 0:
				continue
			if q.pri > l.pri and _pisa(l, l.caja, q, q.caja, 0.3):
				l.va = false
				return
			if l.lo != "" and (_pisa(l, l.terreno, q, q.caja, 0.0) or q.lo != "" and q.pri > l.pri and _pisa(l, l.terreno, q, q.terreno, -0.4)):
				l.lo = ""
	if l.lo != "":
		var t: Rect2 = l.terreno
		for e: Vector2 in [t.position, t.end, Vector2(t.position.x, t.end.y), Vector2(t.end.x, t.position.y)]:
			if Pais.ruta(l.x + e.x * cos(l.g) + e.y * sin(l.g), l.z - e.x * sin(l.g) + e.y * cos(l.g)).x < Pais.ANCHO + 2.2:
				l.lo = ""
				return


func _casas(r: Rect2, z: int, junto: bool, lejos: Dictionary, subs: Array, solidos: Array) -> void:
	var o := r.position
	var lote: float = 17.0 if z < 3 else 34.0
	var todos := {}
	for j in range(ceili((o.y - Pais.z0) / lote) - 2, ceili((r.end.y - Pais.z0) / lote) + 2):
		for i in range(ceili((o.x - Pais.x0) / lote) - 2, ceili((r.end.x - Pais.x0) / lote) + 2):
			var l := _lote(i, j, z, lote)
			if not l.is_empty():
				todos[Vector2i(i, j)] = l
	for c: Vector2i in todos:
		var l: Dictionary = todos[c]
		if l.x < o.x or l.z < o.y or l.x >= r.end.x or l.z >= r.end.y:
			continue
		if z < 3:
			_lugar(l, c, todos)
			if not l.va:
				continue
		var g: float = l.g
		var y0: float = l.y0
		var y1: float = l.y1
		var at := Vector3(l.x - o.x, y1 - 0.12, l.z - o.y)
		var az := _al(c.x, c.y, 17)
		var sub: Dictionary = subs[mini(int(at.x / 64.0), 1) + 2 * mini(int(at.z / 64.0), 1)] if z == 0 else {}
		if l.has("ed"):
			var s: Vector3 = l.s
			var tono := (20.0 + int(_al(c.x, c.y, 16) * 12.0) + 0.5) / 32.0
			var estilo := 0.45 + 0.1 * int(Edificios.MODELOS[l.ed][0])
			var pie := Vector3(at.x, y1 - 0.15, at.z)      # apoyado donde el terreno es mas alto; lo que queda abajo es zocalo
			_mete(lejos, "caja", pie, g, s, Color(estilo, tono, az, EDIF[GraphicsSettings.level] * 1000.0 + 999.0 if z == 0 else 1.0))
			if y1 - y0 > 0.25:
				_mete(lejos, "caja", Vector3(at.x, y0 - 0.3, at.z), g, Vector3(s.x + 0.3, y1 - y0 + 0.25, s.z + 0.3), Color(0.35, tono, az, 1.0))
			if z == 0:
				_mete(sub, l.ed, pie, g, Vector3(s.x / 12.0, 1.0, s.z / 12.0), Color(estilo, tono, az, EDIF[GraphicsSettings.level]))
				solidos.append([Vector3(at.x, y0 - 0.3, at.z), g, s + Vector3.UP * (y1 - y0)])
				if l.lo != "":
					_mete(sub, l.lo, pie + Vector3.UP * 0.02, g, Vector3.ONE, Color(estilo, tono, az, 76.0))
					solidos.append([pie + Vector3.UP * 0.02, g, _choques[l.lo]])
			continue
		_casa(l.id, at, g, y1 - y0 + 0.3, z, lejos, sub, solidos, az)
		if z == 0 and l.lo != "":
			_mete(sub, l.lo, Vector3(at.x, y0 + 0.1, at.z), g, Vector3.ONE, Color(0.0, 0.5, az, 76.0))
			solidos.append([Vector3(at.x, y0 + 0.1, at.z), g, _choques[l.lo]])
	# Entre los arrozales: espantapajaros, paja a secar e invernaderos
	if z == 0:
		for j in range(floori(o.y / 32.0), floori(r.end.y / 32.0)):
			for i in range(floori(o.x / 32.0), floori(r.end.x / 32.0)):
				var k := _al(i, j, 21)
				var x := (i + 0.2 + 0.6 * _al(i, j, 22)) * 32.0
				var zz := (j + 0.2 + 0.6 * _al(i, j, 23)) * 32.0
				if k > 0.30 or not Pais.libre(x, zz) or not r.has_point(Vector2(x, zz)) or Pais.bioma(x, zz).g < 0.6 or Paradores.frente(x, zz, 9.0) or Pais.ruta(x, zz).x < 14.0 or Pais.hay_agua(x, zz) or Pais.en_neon(x, zz) or junto and Pais.placa(x, zz, 9.0) != null or not Pais.seco(x, zz, 9.0):
					continue
				var id: String = "kakashi" if k < 0.14 else "secado" if k < 0.24 else "invernadero"
				var at := Vector3(x - o.x, Pais.height(x, zz) - (0.05 if id != "invernadero" else 0.25), zz - o.y)
				var g := _al(i, j, 24) * TAU
				_mete(subs[mini(int(at.x / 64.0), 1) + 2 * mini(int(at.z / 64.0), 1)], id, at, g, Vector3.ONE, Color(0, 0, 0, 110.0))
				if id == "invernadero":
					solidos.append([at, g, Vector3(14, 2.4, 5.2)])


# ---------------------------------------------------------------- los costados de la ruta

## Lugar del poste que le toca al punto k de una ruta; Vector3.INF si ahi no va.
static func _poste(k: int) -> Vector3:
	if k < 0 or k >= Pais.pts.size() or Pais.pte[k] == 1:
		return Vector3.INF
	var t := Pais.tramo_de(k)
	if k - int(t.i0) < 3 or int(t.i1) - k < 3:
		return Vector3.INF
	var lado := 1.0 if (int(t.i0) * 7) % 3 != 0 else -1.0
	var p := Pais.pts[k] + Pais.rumbo(k).cross(Vector3.UP).normalized() * 6.5 * lado
	if Paradores.frente(p.x, p.z): p = Pais.pts[k] * 2.0 - p      # frente a un parador el tendido cruza la ruta
	if Pais.ruta(p.x, p.z).x < 5.9 or Pais.hay_agua(p.x, p.z) or Pais.en_neon(p.x, p.z) or Pais.placa(p.x, p.z, 1.0) != null:
		return Vector3.INF
	p.y = Pais.height(p.x, p.z)
	return p


func _costados(r: Rect2, z: int, subs: Array, solidos: Array, e: Dictionary) -> void:
	var o := Vector3(r.position.x, 0, r.position.y)
	var lado := r.size.x * 0.5
	var hechas := {}
	var cables := MeshBuffer.new()
	var carteles := []
	for j in range(floori(r.position.y / 32.0), floori(r.end.y / 32.0) + 1):
		for i in range(floori(r.position.x / 32.0), floori(r.end.x / 32.0) + 1):
			for k: int in Pais._rc.get(Vector2i(i, j), PackedInt32Array()):
				if hechas.has(k) or not r.has_point(Vector2(Pais.pts[k].x, Pais.pts[k].z)):
					continue
				hechas[k] = true
				var a := Pais.pts[k]
				var t := Pais.tramo_de(k)
				var n: int = k - int(t.i0)
				var resta: int = int(t.i1) - k
				var dir := Pais.rumbo(k)
				var der := dir.cross(Vector3.UP).normalized()
				var sub: Dictionary = subs[mini(int((a.x - o.x) / lado), 1) + 2 * mini(int((a.z - o.z) / lado), 1)]
				if n % 6 == 3:
					var p := _poste(k)
					if p.is_finite():
						var g := atan2(-dir.z, dir.x) + PI * 0.5
						_mete(sub, "poste", p - o, g, Vector3.ONE, Color(0, 0, 0, 330.0))
						if z == 0:
							solidos.append([p - o, 0.0, Vector3(0.36, 7.0, 0.36)])
							var q := _poste(k + 6)
							if q.is_finite():
								_cable(cables, p - o, q - o, der, o)
				if z > 0 or Pais.pte[k] == 1 or Pais.placa(a.x, a.z, 4.0) != null:
					continue
				var doble := 0.0
				if n > 2 and resta > 2:
					var d0 := Pais.rumbo(k - 2)
					var d1 := Pais.rumbo(k + 2)
					doble = Vector2(d0.x, d0.z).angle_to(Vector2(d1.x, d1.z))
				for s: float in [1.0, -1.0]:
					var q := a + der * 10.5 * s
					var cae := a.y - Pais.height(q.x, q.z)
					var m := a + der * (Pais.med[k] + Pais.ver[k] + 0.85) * s
					if Paradores.frente(m.x, m.z): continue
					if n > 2 and resta > 3 and (cae > 1.9 or Pais.hay_agua(q.x, q.z) or Pais.hay_agua(q.x + der.x * 6.0 * s, q.z + der.z * 6.0 * s)):
						if Pais.ruta(m.x, m.z).x > Pais.ANCHO + 0.5:
							var w := (Pais.pts[k + 1] + Pais.rumbo(k + 1).cross(Vector3.UP).normalized() * (Pais.med[k + 1] + Pais.ver[k + 1] + 0.85) * s) - m
							if Pais.ruta(m.x + w.x, m.z + w.z).x > Pais.ANCHO + 0.5 and Pais.ruta(m.x + w.x * 0.5, m.z + w.z * 0.5).x > Pais.ANCHO + 0.5:      # donde se juntan dos rutas no queda una baranda cruzada
								var x := w.normalized() * -s
								var zz := x.cross(Vector3.UP).normalized()
								var bs := Basis(x * (w.length() / 6.0), zz.cross(x).normalized(), zz)
								var c := m + w * 0.5
								_mete_t(sub, "baranda", Transform3D(bs, c - o), 150.0)
								solidos.append([c - o - Vector3.UP * 0.2, atan2(-x.z, x.x), Vector3(w.length(), 1.0, 0.25)])
					elif n % 4 == 1 and n > 2 and resta > 3 and Pais.bioma(a.x, a.z).b < 0.4:
						m.y = Pais.height(m.x, m.z)
						_mete(sub, "delineador", m - o, 0.0, Vector3.ONE, Color(0, 0, 0, 95.0))
					if absf(doble) > 0.30 and signf(doble) == -s and k % 2 == 0:      # flechas del lado de afuera de la curva, para quien viene por su mano
						var f := a + der * (Pais.med[k] + Pais.ver[k] + 1.5) * s
						if Pais.ruta(f.x, f.z).x > Pais.ANCHO + 1.0:
							f.y = Pais.height(f.x, f.z)
							_mete(sub, "flecha", f - o, atan2(-dir.x, -dir.z) if s < 0.0 else atan2(dir.x, dir.z), Vector3.ONE, Color(0, 0, 0, 130.0))
				# Cartel azul un poco antes de cada cruce: en Japon se maneja por la izquierda
				for q: Array in [[n, int(t.a), 1.0], [resta, int(t.b), -1.0]]:
					if q[0] == 9 and n > 6 and resta > 6:
						var v: float = q[2]      # 1 = va hacia el comienzo del tramo
						var avanza := dir * -v
						var izq := Vector3.UP.cross(avanza).normalized()
						var p := a + izq * 7.6
						if not Paradores.frente(p.x, p.z) and Pais.ruta(p.x, p.z).x > 6.6 and not Pais.hay_agua(p.x, p.z):
							var l := Pais.destinos(int(q[1]), avanza, tramo_idx(t))
							if not l.is_empty():
								p.y = Pais.height(p.x, p.z)
								var g := atan2(-avanza.x, -avanza.z)
								_mete(sub, "cartel", p - o, g, Vector3.ONE, Color(0, 0, 0, 260.0))
								solidos.append([p - o, g, Vector3(2.8, 4.0, 0.2)])
								carteles.append([p - o, g, l])
				if n % 97 == 40 and Pais.bioma(a.x, a.z).b < 0.6:      # parada de colectivo, Jizo con flores o espejo
					var p := a - der * 8.2
					if not Paradores.frente(p.x, p.z) and Pais.ruta(p.x, p.z).x > 7.6 and not Pais.hay_agua(p.x, p.z) and absf(Pais.height(p.x, p.z) - a.y) < 1.2:
						p.y = Pais.height(p.x, p.z)
						var id: String = ["parada", "jizo", "parada"][k % 3]
						_mete(sub, id, p - o, atan2(a.x - p.x, a.z - p.z), Vector3.ONE, Color(0, 0, 0, 160.0))
						solidos.append([p - o, atan2(a.x - p.x, a.z - p.z), Vector3(3.0, 2.3, 1.2) if id == "parada" else Vector3(0.7, 1.2, 0.6)])
	if not cables.empty():
		e["cables"] = cables.arrays()
	if not carteles.is_empty():
		e["carteles"] = carteles


static func tramo_idx(t: Dictionary) -> int: return Pais.tramos.find(t)


static func _cable(b: MeshBuffer, p: Vector3, q: Vector3, der: Vector3, base: Vector3) -> void:
	for c: Array in [[9.1, 0.45], [9.1, -0.45], [7.9, 0.12]]:
		var pa := p + Vector3(0, c[0], 0) + der * float(c[1])
		var pz := q + Vector3(0, c[0], 0) + der * float(c[1])
		var i0 := b.v.size()
		var l := pa.distance_to(pz)
		Cables.anota(pa + base, pz + base, 0.9 / l, c[0])
		for i in 7:
			var t := i / 6.0
			var d := (pz - pa + Vector3.UP * 4.0 * 0.9 * (2.0 * t - 1.0)).normalized()
			var x := pa.lerp(pz, t) - Vector3(0, 0.9 * 4.0 * t * (1.0 - t), 0)
			b.vert(x, d, Vector2(t, l), Color.WHITE, Vector2(-1, 0))
			b.vert(x, d, Vector2(t, l), Color.WHITE, Vector2(1, 0))
		for i in 6:
			b.quad(i0 + i * 2, i0 + i * 2 + 1, i0 + i * 2 + 3, i0 + i * 2 + 2)


# ---------------------------------------------------------------- maquetas

func maqueta(k: String, r: Rect2, e: Dictionary) -> void:
	var l := {}
	var ocupa := {}
	if _maq_ind.has(k):
		var c := r.get_center()
		var p := _maq0 + int(_maq_ind[k][0]) * 16
		for i in int(_maq_ind[k][1]):
			var q := p + i * 16
			var s := Vector3(_maq.decode_s16(q + 6), _maq.decode_s16(q + 10), _maq.decode_s16(q + 8)) * 0.1
			var a := _maq.decode_s16(q + 14) == 1
			var at := Vector3(c.x + _maq.decode_s16(q) * 0.1 - r.position.x, _maq.decode_s16(q + 4) * 0.1, c.y + _maq.decode_s16(q + 2) * 0.1 - r.position.y)
			_mete(l, "casa" if a else "caja", at, _maq.decode_s16(q + 12) * 0.001, s, Color(0.0 if a else 0.5, ((_al(i, 5) * 12.0 if a else 20.0 + int(_al(i, 5) * 12.0)) + 0.5) / 32.0, _al(i, 9), 1.0))
			for u in [-6.0, 6.0]:
				for w in [-6.0, 6.0]:
					ocupa[Vector2i(int((at.x + u) / 12.0), int((at.z + w) / 12.0))] = true
	else:      # los barrios de Tokio
		for j in range(1, int(r.size.y / 26.0)):
			for i in range(1, int(r.size.x / 26.0)):
				if i % 5 == 0 or j % 4 == 0:
					continue
				var x := i * 26.0
				var z := j * 26.0
				ocupa[Vector2i(int(x / 12.0), int(z / 12.0))] = true
				_mete(l, "caja", Vector3(x, Pais.grilla(r.position.x + x, r.position.y + z) - 1.5, z), 0.0, Vector3(20.0 + 4.0 * _al(i, j, 1), 12.0 + 62.0 * pow(_al(i, j, 2), 2.5), 20.0 + 4.0 * _al(i, j, 3)), Color(0.5, (20.0 + int(_al(i, j, 4) * 12.0) + 0.5) / 32.0, _al(i, j, 5), 1.0))
	for j in int(r.size.y / 15.0):      # sus arboles
		for i in int(r.size.x / 15.0):
			var x := (i + _al(i, j, 31)) * 15.0
			var z := (j + _al(i, j, 32)) * 15.0
			var b := Pais.bioma(r.position.x + x, r.position.y + z)
			if _al(i, j, 33) > b.r * 1.25 - 0.22 + 0.04 or ocupa.has(Vector2i(int(x / 12.0), int(z / 12.0))) or Pais.hay_agua(r.position.x + x, r.position.y + z) or Pais.en_aire(r.position.x + x, r.position.y + z):
				continue
			var y := Pais.grilla(r.position.x + x, r.position.y + z)
			_mete(l, "l_" + _especie(r.position.x + x, r.position.y + z, y, b.a, false, i, j), Vector3(x, y - 0.3, z), _al(i, j, 34) * TAU, Vector3.ONE * (1.1 + 0.6 * _al(i, j, 35)), Color(smoothstep(0.35, 0.6, b.a) * 0.9, 0, 0, 1.0))
	e["lejos"] = l


# ---------------------------------------------------------------- al arbol de nodos

func _mm(id: String, d: PackedFloat32Array, nd: Node3D, alcance := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mallas[id]
	mm.instance_count = d.size() / 16
	mm.buffer = d
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (alcance > 0.0 or id == "casa" or id == "caja") and id not in ["delineador", "flecha"] and not (id.begins_with("m_") and GraphicsSettings.level < 3) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if alcance > 0.0:
		n.visibility_range_end = alcance
	nd.add_child(n)


func poner(e: Dictionary, nd: Node3D) -> void:
	for id: String in e.get("lejos", {}):
		_mm(id, e.lejos[id], nd)
	for s: Dictionary in e.get("cerca", []):
		for id: String in s:
			_mm(id, s[id], nd, s[id][15] + 92.0)      # el alcance va en el cuarto dato de cada una
	for s: Dictionary in e.get("piso", []):
		for id: String in s:
			_mm(id, s[id], nd, s[id][15] + 26.0)
	if e.has("cables"):
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e.cables)
		am.surface_set_material(0, _alambre)
		var n := MeshInstance3D.new()
		n.mesh = am
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 230.0
		nd.add_child(n)
	for c: Array in e.get("carteles", []):
		for i in c[2].size():
			var d: Array = c[2][i]
			for q: Array in [["%s  %s" % [d[0], d[1]], 52, 0.0, 0.0], ["%s   %s km" % [d[2], d[3]], 30, -0.24, 0.0]]:
				var t := Label3D.new()
				t.font_size = q[1]
				t.pixel_size = 0.0052
				t.outline_size = 0
				t.modulate = Color(0.97, 0.97, 0.95)
				t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				t.visibility_range_end = 120.0
				t.position = c[0] + (Vector3(-1.55, 3.84 - i * 0.60 + q[2], 0.13)).rotated(Vector3.UP, c[1])
				t.rotation.y = c[1]
				nd.add_child(t)
				Barre.letra(t, q[0])


func solidos(e: Dictionary, b: StaticBody3D) -> void:
	for q: Array in e.get("cajas", []):
		var c := CollisionShape3D.new()
		if q[2] is Shape3D:
			c.shape = q[2]
			c.transform = Transform3D(Basis(Vector3.UP, q[1]), q[0])
			b.add_child(c)
			continue
		var s := BoxShape3D.new()
		s.size = q[2]
		c.shape = s
		c.transform = Transform3D(Basis(Vector3.UP, q[1]), (q[0] as Vector3) + Vector3.UP * (q[2] as Vector3).y * 0.5)
		b.add_child(c)

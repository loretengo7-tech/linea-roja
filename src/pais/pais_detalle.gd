class_name PaisDetalle
extends RefCounted
## Lo que crece y lo que se construyo en el campo: bosques, casas, barrios de las afueras, los costados de las rutas y las maquetas
## de los lugares. `sembrar` y `maqueta` corren en un hilo y dejan listos los datos de cada MultiMesh; `poner` los cuelga del casillero.

const ARBOL := 9.143                 ## separacion de los arboles
const CERCA := [46.0, 62.0, 78.0, 96.0]           ## hasta donde se ven los arboles de cerca
const CASA := [62.0, 78.0, 92.0, 115.0]           ## y las casas con detalle
const TIPOS := {"nieve": ["pine_a", "pine_b", "pine_a"], "monte": ["pine_a", "broad_b", "pine_b", "broad_a"], "bosque": ["broad_a", "broad_b", "pine_a", "broad_a"], "rojo": ["momiji", "broad_b", "momiji"], "rosa": ["sakura", "broad_a", "sakura"], "dorado": ["ginkgo", "broad_b", "broad_a"]}
## Casas: las propias (c_) y las de Sketchfab (k_, creditos en LICENCIAS.md). El orden es el tono de la version de lejos.
const CASAS := ["c_0", "c_1", "c_2", "c_3", "c_4", "c_5", "c_6", "c_7", "c_8", "k_barrio1", "k_barrio2", "k_barrio3", "k_esquina", "k_miyama", "k_solar", "k_tienda", "k_pescador", "k_deptos", "k_templo", "k_dojo"]
const TONOS := [["f1efe8", "3b4252"], ["d8cdbf", "4a4f58"], ["dccbb8", "2f4a72"], ["f1efe8", "3a3d44"], ["a8927e", "7a4334"], ["cfc5b8", "45505e"], ["cdb892", "8d774d"], ["cdb892", "9c8658"], ["e4e1da", "3a3f4a"], ["e9e9ea", "3c4344"], ["d5d7da", "39403f"],
	["9a5630", "464a4c"], ["b05a3a", "8a6a62"], ["d9d4c8", "c9c3b6"], ["c9a98e", "7c7468"], ["d8cfc6", "77706c"], ["a48a68", "3e5468"], ["8f8e92", "77787c"], ["c8cde2", "6a7086"], ["d8c8b8", "6c6866"],
	["b5aa99", "6b6c70"], ["8c6f5c", "5d5e62"], ["b4b8bf", "7b7d82"], ["6f7a88", "585c62"], ["d9d3c5", "8a8a88"], ["a99a90", "66666a"], ["c7c9cd", "707378"], ["7f6a5f", "56565a"], ["e2dccf", "8f8d88"], ["9aa3ad", "64686e"], ["c2a58f", "6b6764"], ["8795a6", "5a6068"]]
const BARRIO := ["c_0", "k_barrio1", "c_1", "k_barrio2", "c_3", "k_barrio3", "c_4", "k_deptos", "c_2", "c_5"]
const CAMPO := ["c_6", "c_1", "k_solar", "c_7", "c_4", "c_8", "c_5", "c_6", "k_barrio3", "c_3"]
const NEGOCIO := ["k_esquina", "k_miyama", "k_tienda"]

var mallas: Dictionary = {}          ## id -> malla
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
	for id: String in CASAS:
		mallas[id] = Models.pueblo(id)
		_caja_de[id] = mallas[id].get_aabb()
	for id: String in ["poste", "baranda", "flecha", "delineador", "cartel", "kakashi", "secado", "invernadero", "jizo", "parada", "espejo"]:
		mallas[id] = Models.pueblo(id)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pais_casa.gdshader")
	for k in 2:
		var l := PackedColorArray()
		for t: Array in TONOS:
			l.append(Color(t[k]))
		m.set_shader_parameter(["pared", "tejas"][k], l)
	mallas["caja"] = _volumen(false, m)
	mallas["casa"] = _volumen(true, m)
	_alambre = ShaderMaterial.new()
	_alambre.shader = load("res://shaders/shib_wire.gdshader")
	_fuji = Vector2(Pais.datos.fuji[0], Pais.datos.fuji[1])
	if FileAccess.file_exists(Pais.DIR + "maquetas.bin"):
		_maq = FileAccess.get_file_as_bytes(Pais.DIR + "maquetas.bin")
		var n := _maq.decode_u32(0)
		_maq_ind = JSON.parse_string(_maq.slice(4, 4 + n).get_string_from_utf8())
		_maq0 = 4 + n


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


static func _mete(l: Dictionary, id: String, at: Vector3, giro: float, s: Vector3, cu: Color) -> void:
	if not l.has(id):
		l[id] = PackedFloat32Array()
	var c := cos(giro)
	var n := sin(giro)
	l[id].append_array([c * s.x, 0.0, n * s.z, at.x, 0.0, s.y, 0.0, at.y, -n * s.x, 0.0, c * s.z, at.z, cu.r, cu.g, cu.b, cu.a])


static func _mete_t(l: Dictionary, id: String, t: Transform3D, alcance: float) -> void:
	if not l.has(id):
		l[id] = PackedFloat32Array()
	var b := t.basis
	l[id].append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, 0.0, 0.0, 0.0, alcance])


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
	e["lejos"] = lejos
	if z < 2:
		e["cerca"] = subs
	if z == 0:
		e["cajas"] = solidos


func _especie(x: float, zz: float, y: float, nieve: float, suelto: bool, i: int, j: int) -> String:
	var zona := _al(floori(x / 190.0), floori(zz / 190.0), 3)
	var l: Array = TIPOS["nieve" if nieve > 0.35 else "monte" if y > 105.0 else "rojo" if zona < 0.13 else "rosa" if zona < 0.25 or suelto and zona < 0.6 else "dorado" if zona < 0.31 else "bosque"]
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
			if x < o.x or zz < o.y or x >= r.end.x or zz >= r.end.y or Pais.en_neon(x, zz) or Pais.hay_agua(x, zz) or junto and Pais.placa(x, zz, 7.0) != null or Pais.ruta(x, zz).x < 8.6 or not Pais.libre(x, zz) or Pais.en_duna(x, zz):
				continue
			var y := Pais.height(x, zz)
			if y > 395.0 or Pais.orilla(x, zz) and y < Pais.nivel(x, zz) + 1.3:
				continue
			if y > 120.0 and Vector2(x, zz).distance_squared_to(_fuji) < 2560000.0 and q > 0.9 - (y - 120.0) / 90.0:      # el bosque del Fuji se corta a media ladera
				continue
			var id := _especie(x, zz, y, b.a, suelto, i, j)
			var s := tam * (0.78 + 0.5 * _al(i, j, 5))
			var at := Vector3(x - o.x, y - 0.2, zz - o.y)
			var g := _al(i, j, 6) * TAU
			_mete(lejos, "l_" + id, at, g, Vector3.ONE * s, Color(0, 0, 0, desde if z == 0 else 999.0 if z == 1 else 1.0))
			if z == 0:
				_mete(subs[int(at.x / 64.0) + 2 * int(at.z / 64.0)], id, at, g, Vector3.ONE * s, Color(0, 0, 0, corte * 1.03))
				solidos.append([at, 0.0, Vector3(0.45, 3.0, 0.45) * s])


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


func _casas(r: Rect2, z: int, junto: bool, lejos: Dictionary, subs: Array, solidos: Array) -> void:
	var o := r.position
	var lote: float = 17.0 if z < 3 else 34.0
	for j in range(ceili((o.y - Pais.z0) / lote), ceili((r.end.y - Pais.z0) / lote)):
		for i in range(ceili((o.x - Pais.x0) / lote), ceili((r.end.x - Pais.x0) / lote)):
			var x := Pais.x0 + i * lote + (_al(i, j, 7) - 0.5) * 2.0
			var zz := Pais.z0 + j * lote + (_al(i, j, 8) - 0.5) * 2.0
			var b := Pais.bioma(x, zz)
			if b.b < 0.16 or _al(i, j, 9) > b.b * 1.15 or z < 3 and (posmod(i, 5) == 0 or posmod(j, 7) == 0) and b.b > 0.5:
				continue
			if x < o.x or zz < o.y or x >= r.end.x or zz >= r.end.y or Pais.en_neon(x, zz) or junto and Pais.placa(x, zz, 11.0) != null or Pais.hay_agua(x, zz) or Pais.hay_agua(x + 9.0, zz + 9.0) or Pais.hay_agua(x - 9.0, zz - 9.0):
				continue
			var ru := Pais.ruta(x, zz)
			if ru.x < 13.5:
				continue
			var y0 := INF
			var y1 := -INF
			for q: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)]:
				var h := Pais.height(x + q.x, zz + q.y)
				y0 = minf(y0, h)
				y1 = maxf(y1, h)
			if y1 - y0 > 2.6 or Pais.orilla(x, zz) and y0 < Pais.nivel(x, zz) + 0.8:
				continue
			var k := _al(i, j, 10)
			var g := 0.0
			if ru.x < 27.0:      # el frente a la ruta
				var a := Pais.pts[int(ru.z)].lerp(Pais.pts[int(ru.z) + 1], ru.w)
				g = atan2(a.x - x, a.z - zz)
			elif b.b > 0.5:      # o a la callecita de la manzana
				var u := posmod(i, 5)
				g = -PI * 0.5 if u == 1 else PI * 0.5 if u == 4 else 0.0 if posmod(j, 7) >= 4 else PI
			else:
				g = _al(i / 4, j / 4, 15) * TAU
			var at := Vector3(x - o.x, y1 - 0.12, zz - o.y)
			var az := _al(i, j, 17)
			var sub: Dictionary = subs[mini(int(at.x / 64.0), 1) + 2 * mini(int(at.z / 64.0), 1)] if z == 0 else {}
			if b.b > 0.62 and k > 0.62:
				var s := Vector3(12.0 + 2.0 * _al(i, j, 11), 11.0 + 28.0 * pow(_al(i, j, 12), 2.0) * smoothstep(0.6, 1.0, b.b), 12.0 + 2.0 * _al(i, j, 13))
				if z == 3:
					s *= Vector3(1.7, 1.0, 1.7)
				_mete(lejos, "caja", Vector3(at.x, y0 - 0.3, at.z), g, s + Vector3.UP * (y1 - y0), Color(0.5, (20.0 + int(_al(i, j, 16) * 12.0) + 0.5) / 32.0, az, 1.0))
				if z == 0:
					solidos.append([Vector3(at.x, y0 - 0.3, at.z), g, s])
				continue
			var id: String
			if ru.x < 27.0 and k < 0.30 and b.b > 0.25:
				id = NEGOCIO[int(k * 9.99)]
			elif b.b > 0.45:
				id = BARRIO[int(k / 0.62 * 9.99) % 10]
			elif k > 0.90 and Pais.orilla(x + 20.0, zz + 20.0):
				id = "k_pescador"
			elif k > 0.985:
				id = "k_templo"
			else:
				id = CAMPO[int(k * 9.99)]
			_casa(id, at, g, y1 - y0 + 0.3, z, lejos, sub, solidos, az)
	# Entre los arrozales: espantapajaros, paja a secar e invernaderos
	if z == 0:
		for j in range(floori(o.y / 32.0), floori(r.end.y / 32.0)):
			for i in range(floori(o.x / 32.0), floori(r.end.x / 32.0)):
				var k := _al(i, j, 21)
				var x := (i + 0.2 + 0.6 * _al(i, j, 22)) * 32.0
				var zz := (j + 0.2 + 0.6 * _al(i, j, 23)) * 32.0
				if k > 0.30 or not r.has_point(Vector2(x, zz)) or Pais.bioma(x, zz).g < 0.6 or Pais.ruta(x, zz).x < 14.0 or Pais.hay_agua(x, zz) or Pais.en_neon(x, zz) or junto and Pais.placa(x, zz, 9.0) != null:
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
								_cable(cables, p - o, q - o, der)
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
					var m := a + dir * 3.0 * 0.0 + der * (Pais.ANCHO + 0.85) * s
					if n > 2 and resta > 3 and (cae > 1.9 or Pais.hay_agua(q.x, q.z) or Pais.hay_agua(q.x + der.x * 6.0 * s, q.z + der.z * 6.0 * s)):
						if Pais.ruta(m.x, m.z).x > Pais.ANCHO + 0.5:
							var w := (Pais.pts[k + 1] + Pais.rumbo(k + 1).cross(Vector3.UP).normalized() * (Pais.ANCHO + 0.85) * s) - m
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
						var f := a + der * (Pais.ANCHO + 1.5) * s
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
						if Pais.ruta(p.x, p.z).x > 6.6 and not Pais.hay_agua(p.x, p.z):
							var l := Pais.destinos(int(q[1]), avanza, tramo_idx(t))
							if not l.is_empty():
								p.y = Pais.height(p.x, p.z)
								var g := atan2(-avanza.x, -avanza.z)
								_mete(sub, "cartel", p - o, g, Vector3.ONE, Color(0, 0, 0, 260.0))
								solidos.append([p - o, g, Vector3(2.8, 4.0, 0.2)])
								carteles.append([p - o, g, l])
				if n % 97 == 40 and Pais.bioma(a.x, a.z).b < 0.6:      # parada de colectivo, Jizo con flores o espejo
					var p := a - der * 8.2
					if Pais.ruta(p.x, p.z).x > 7.6 and not Pais.hay_agua(p.x, p.z) and absf(Pais.height(p.x, p.z) - a.y) < 1.2:
						p.y = Pais.height(p.x, p.z)
						var id: String = ["parada", "jizo", "parada"][k % 3]
						_mete(sub, id, p - o, atan2(a.x - p.x, a.z - p.z), Vector3.ONE, Color(0, 0, 0, 160.0))
						solidos.append([p - o, atan2(a.x - p.x, a.z - p.z), Vector3(3.0, 2.3, 1.2) if id == "parada" else Vector3(0.7, 1.2, 0.6)])
	if not cables.empty():
		e["cables"] = cables.arrays()
	if not carteles.is_empty():
		e["carteles"] = carteles


static func tramo_idx(t: Dictionary) -> int: return Pais.tramos.find(t)


static func _cable(b: MeshBuffer, p: Vector3, q: Vector3, der: Vector3) -> void:
	for c: Array in [[9.1, 0.45], [9.1, -0.45], [7.9, 0.12]]:
		var pa := p + Vector3(0, c[0], 0) + der * float(c[1])
		var pz := q + Vector3(0, c[0], 0) + der * float(c[1])
		var i0 := b.v.size()
		for i in 7:
			var t := i / 6.0
			var d := (pz - pa + Vector3.UP * 4.0 * 0.9 * (2.0 * t - 1.0)).normalized()
			var x := pa.lerp(pz, t) - Vector3(0, 0.9 * 4.0 * t * (1.0 - t), 0)
			b.vert(x, d, Vector2.ZERO, Color.WHITE, Vector2(-1, 0))
			b.vert(x, d, Vector2.ZERO, Color.WHITE, Vector2(1, 0))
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
			if _al(i, j, 33) > b.r * 1.25 - 0.22 + 0.04 or ocupa.has(Vector2i(int(x / 12.0), int(z / 12.0))) or Pais.hay_agua(r.position.x + x, r.position.y + z):
				continue
			var y := Pais.grilla(r.position.x + x, r.position.y + z)
			_mete(l, "l_" + _especie(r.position.x + x, r.position.y + z, y, b.a, false, i, j), Vector3(x, y - 0.3, z), _al(i, j, 34) * TAU, Vector3.ONE * (1.1 + 0.6 * _al(i, j, 35)), Color(0, 0, 0, 1.0))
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
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (alcance > 0.0 or id == "casa" or id == "caja") and id not in ["delineador", "flecha"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if alcance > 0.0:
		n.visibility_range_end = alcance
	nd.add_child(n)


func poner(e: Dictionary, nd: Node3D) -> void:
	for id: String in e.get("lejos", {}):
		_mm(id, e.lejos[id], nd)
	for s: Dictionary in e.get("cerca", []):
		for id: String in s:
			_mm(id, s[id], nd, s[id][15] + 92.0)      # el alcance va en el cuarto dato de cada una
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
				t.text = q[0]
				t.font_size = q[1]
				t.pixel_size = 0.0052
				t.outline_size = 0
				t.modulate = Color(0.97, 0.97, 0.95)
				t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				t.visibility_range_end = 120.0
				t.position = c[0] + (Vector3(-1.55, 3.84 - i * 0.60 + q[2], 0.13)).rotated(Vector3.UP, c[1])
				t.rotation.y = c[1]
				nd.add_child(t)


func solidos(e: Dictionary, b: StaticBody3D) -> void:
	for q: Array in e.get("cajas", []):
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[2]
		c.shape = s
		c.transform = Transform3D(Basis(Vector3.UP, q[1]), (q[0] as Vector3) + Vector3.UP * (q[2] as Vector3).y * 0.5)
		b.add_child(c)

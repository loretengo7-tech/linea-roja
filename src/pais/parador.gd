class_name Parador
extends SitioFotos
## Parador de ruta (michi no eki): playa para estacionar, surtidores y cargador bajo techo, mercado de productos de la zona con comedor,
## baños, expendedoras, mesas al aire libre y el cartel azul que lo anuncia antes de llegar. Donde estan y el suelo: Paradores.

const STOCK := ["onigiri", "melonpan", "snack", "chocolate", "icecream", "water", "tea", "coffee", "cola", "ramune", "omamori", "fan"]
const MENU := ["r_shoyu", "r_miso", "yakisoba", "oden", "gyoza", "onigiri", "matcha", "tea"]
const SURT := [Vector2(-21.4, -17.6), Vector2(-21.4, -12.2), Vector2(-7.4, -17.6), Vector2(-7.4, -12.2)]      ## los surtidores del modelo
const ARCHIVOS := ["res://assets/pais/estacion.glb", "res://assets/pais/estacion_c.webp", "res://shaders/estacion.gdshader"]
const PUERTA := Vector2(7.7, -18.3)
var tardo := {}                 ## microsegundos de cada parte, para las pruebas
static var _ref: WeakRef          ## el modelo y su hoja se comparten y se sueltan solos cuando no queda ningún parador cerca
var _molde: Modelo


class Modelo:
	var mat := ShaderMaterial.new()
	var piezas := {}
	func _init() -> void:
		mat.shader = load("res://shaders/estacion.gdshader")
		mat.set_shader_parameter("hoja", load("res://assets/pais/estacion_c.webp"))
		var r := (load("res://assets/pais/estacion.glb") as PackedScene).instantiate()
		for n: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false): piezas[String(n.name)] = n.mesh
		r.free()


func _y(x: float) -> float: return float(sitio.s) * x      ## la playa sigue la pendiente de la ruta


## Cosas para usar: [punto, texto, accion, datos, radio].
static func puntos_de_uso(s: Dictionary) -> Array:
	var m := Paradores.marco(s)
	var p := func(x: float, z: float) -> Vector3: return m * Vector3(x, float(s.s) * x + 1.1, z)
	var o := []
	for q: Vector2 in SURT: o.append([p.call(q.x, q.y), "Cargar combustible", "pump", {"venue": s.id}, 3.0])
	o.append([p.call(9.6, -21.2), "Comprar en la tienda", "parador", {"k": "local", "n": s.n}, 2.6])
	o.append([p.call(10.4, -26.6), "Pedir algo caliente", "parador", {"k": "comedor", "n": s.n}, 2.2])
	o.append([p.call(18.6, -27.5), "Usar el baño", "parador", {"k": "bano"}, 2.2])
	o.append([p.call(14.6, -17.2), "Mirar el mapa de la zona", "parador", {"k": "mapa", "r": s.ruta}, 2.0])
	for i in 3: o.append([p.call(16.6 + i * 1.15, -18.3), ShibActs.VEND[i][0], "vend_jp", {"k": i}, 1.0])
	return o


## Lo mas cercano, para el cartel del mapa.
static func que_hay(p: Vector3) -> String:
	var l: Array = Pais.sitios.map(func(s: Dictionary) -> Array: return [Vector2(p.x - s.o[0], p.z - s.o[2]).length(), s.n])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return "Cerca: %s (%.1f km) y %s (%.1f km)." % [l[0][1], l[0][0] / 1000.0, l[1][1], l[1][0] / 1000.0]


func armar(air: Pausa = null) -> void:
	await Models.arma_hojas(air)
	while air and not Adelanto.listo(ARCHIVOS): await get_tree().process_frame
	ward = SitioWard.new(sitio)
	name = "Sitio_" + String(sitio.id)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_here = Paradores.marco(sitio)
	for f: Callable in [_estacion, _choque, _cajero, _playa, _afuera, _carteles]:
		if air and air.corto(): await air.sigue
		_b = MeshBuffer.new()
		_solid = []
		var t0 := Time.get_ticks_usec()
		f.call()
		tardo[f.get_method()] = Time.get_ticks_usec() - t0
		_place(_here, 560.0)
	Adelanto.suelta(ARCHIVOS)
	listo = true


func _pone(id: String, x: float, z: float, yaw := 0.0, y := 0.0, caja := Vector3.ZERO) -> void:
	if not Models.has_furn(id): return
	var n := MeshInstance3D.new()
	n.mesh = Models.furn(id)
	n.transform = _here * Transform3D(Basis(Vector3.UP, yaw), Vector3(x, _y(x) + y, z))
	n.visibility_range_end = 130.0
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(n)
	if caja != Vector3.ZERO: _wall(Vector3(x, _y(x) + y + caja.y * 0.5, z), caja, yaw)


func _luz(at: Vector3, alcance: float, fuerza: float) -> void:
	if GraphicsSettings.level < 1: return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.93, 0.80)
	l.light_energy = fuerza
	l.omni_range = alcance
	l.distance_fade_enabled = true
	l.distance_fade_begin = 120.0
	l.distance_fade_length = 40.0
	l.position = _here * at
	l.visible = false
	add_child(l)
	_luces.append(l)


## Asfalto desde el borde mismo de la calzada, con cordon atras, cantero al frente y las rayas de cada lugar.
func _playa() -> void:
	var a := col("43454b", 1)
	var sol := PackedVector3Array()
	var xs := []
	for i in 19: xs.append(-Paradores.ANCHO + i * 3.0)
	var filas := []
	for x: float in xs:      # el borde de la ruta no es del todo recto: se busca donde esta de verdad
		var v := 0.0
		for k in 6:
			var q := _here * Vector3(x, 0, -v)
			v += Pais.ANCHO - Pais.ruta(q.x, q.z).x
		var w := _here * Vector3(x, 0, -v)
		var alto := Pais.ruta(w.x, w.z).y - _here.origin.y
		filas.append([Vector3(x, alto - 0.015, -v + 0.35), Vector3(x, lerpf(alto, _y(x), 0.6), -v - 2.6), Vector3(x, _y(x), -v - 6.0), Vector3(x, _y(x), -20.0), Vector3(x, _y(x), -Paradores.FONDO)])
	for i in filas.size() - 1:
		for k in 4:
			var q: Array = [filas[i][k], filas[i + 1][k], filas[i + 1][k + 1], filas[i][k + 1]]
			_b.quad_pts(q[0], q[1], q[2], q[3], Vector2.ONE, a)
			for j: int in [0, 1, 2, 0, 2, 3]: sol.append(_here * (q[j] as Vector3))
	_solido(sol)
	var b := col("f0efe8", 1)
	var raya := func(x0: float, z0: float, x1: float, z1: float, c: Color, w := 0.12) -> void: _beam(Vector3(x0, _y(x0) + 0.012, z0), Vector3(x1, _y(x1) + 0.012, z1), w, c, 0.012)
	for i in 9:      # autos, de frente al mercado
		raya.call(-4.0 + i * 3.0, -16.6, -4.0 + i * 3.0, -11.6, b)
		if i < 8: _both(Vector3(-2.5 + i * 3.0, _y(-2.5 + i * 3.0) + 0.07, -16.2), Vector3(1.7, 0.14, 0.18), col("b9b7ae", 1))
	for x: float in [-0.95, 0.95]: raya.call(-2.5 + x * 0.5, -13.4, -2.5 + x * 0.5, -14.6, col("3f7fd0", 1), 0.2)      # lugar reservado, junto a la entrada
	raya.call(-3.4, -14.0, -1.6, -14.0, col("3f7fd0", 1), 0.2)
	for s: float in [-1.0, 1.0]:      # flechas de entrada y de salida
		var x := 20.0 if s > 0.0 else -15.6
		raya.call(x, -4.4, x, -8.4, b, 0.2)
		var pz := -8.4 if s < 0.0 else -4.4
		for l: float in [-0.7, 0.7]: raya.call(x, pz, x + l, pz + (1.3 if s < 0.0 else -1.3), b, 0.2)
	var cor := col("a9a79f", 5)
	for i in 8:      # cantero que separa de la ruta
		var x := -10.5 + i * 3.0
		_both(Vector3(x, _y(x) + 0.12, -4.4), Vector3(3.0, 0.34, 1.5), cor)
		_box(Vector3(x, _y(x) + 0.31, -4.4), Vector3(2.98, 0.06, 1.24), col("5a4632", 13))
	var ma: Array = []
	for i in 9:      # el cerco de azaleas trae una sola cara: van de a dos, espalda con espalda
		var x := -10.6 + i * 2.66
		for g: float in [0.0, PI]: ma.append(_here * Transform3D(Basis(Vector3.UP, g).scaled(Vector3(1.05, 0.85, 0.75)), Vector3(x, _y(x) + 0.32, -4.4)))
	_muchos(Models.roji("azalea_b"), ma, 200.0, true)
	for x: float in [-26.8, 26.8]: _borde(Vector3(x, 0, -6.5), Vector3(x, 0, -33.8))
	_borde(Vector3(-26.8, 0, -33.8), Vector3(26.8, 0, -33.8))


func _borde(a: Vector3, z: Vector3) -> void:
	var n := maxi(1, roundi(a.distance_to(z) / 6.0))
	for i in n:
		var p := a.lerp(z, float(i) / n)
		var q := a.lerp(z, float(i + 1) / n)
		p.y = _y(p.x)
		q.y = _y(q.x)
		_beam(p + Vector3.DOWN * 0.1, q + Vector3.DOWN * 0.1, 0.28, col("b4b2aa", 5), 0.56)
		_solid.append([Transform3D(Basis.looking_at((q - p).normalized()), (p + q) * 0.5), Vector3(0.28, 0.36, p.distance_to(q))])


## El modelo (tools/pais/estacion.py): techo con surtidores, tienda y baños que se recorren, y el cartel de precios.
func _estacion() -> void:
	_molde = _ref.get_ref() if _ref else null
	if _molde == null:
		_molde = Modelo.new()
		_ref = weakref(_molde)
	var piezas: Dictionary = _molde.piezas
	var inclina := Transform3D(Basis(Vector3(1, float(sitio.s), 0), Vector3.UP, Vector3.BACK), Vector3.ZERO)      # acompaña la pendiente
	for k: String in piezas:
		var n := MeshInstance3D.new()
		n.mesh = piezas[k]
		n.material_override = WorldMaterials.get_role("glass") if k == "vidrio" else _molde.mat
		n.transform = _here * inclina
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.visibility_range_end = 45.0 if k.ends_with("menudo") else 160.0 if k == "vidrio" else 640.0
		if k.ends_with("menudo") or k == "vidrio": n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k == "cartel": n.position += _here.basis * Vector3(-12.6, _y(-12.6), -4.4)
		add_child(n)
	_luz(Vector3(-14.4, _y(-14.4) + 5.6, -15.0), 17.0, 7.0)
	_luz(Vector3(5.5, _y(5.5) + 3.3, -15.6), 9.0, 2.5)
	_luz(Vector3(5.5, _y(5.5) + 3.2, -21.5), 9.0, 2.0)


func _choque() -> void:
	var inclina := Transform3D(Basis(Vector3(1, float(sitio.s), 0), Vector3.UP, Vector3.BACK), Vector3.ZERO)
	var c := FileAccess.get_file_as_bytes("res://assets/pais/estacion_choque.bin")
	var v := PackedVector3Array()
	v.resize(c.size() / 6)
	for i in v.size(): v[i] = _here * (inclina * (Vector3(c.decode_s16(i * 6), c.decode_s16(i * 6 + 2), c.decode_s16(i * 6 + 4)) / 200.0))
	_solido(v)


## Quien cobra y alguien mirando las heladeras.
func _cajero() -> void:
	var az := _az(5)
	_paradito(_here * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(10.7, _y(10.7) + 0.12, -20.9)), Look.random_look(az), "idle")
	_paradito(_here * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.0, _y(1.0) + 0.12, -20.6)), Look.random_look(az), "idle")


func _afuera() -> void:
	for i in 3: _pone("jp_expendedora%d" % i, 16.6 + i * 1.15, -19.2, 0.0, 0.0, Vector3(1.0, 1.85, 0.8))
	_pone("jp_reciclaje", 20.4, -19.2, 0.0, 0.0, Vector3(1.0, 1.0, 0.6))
	for i in 2: _pone("ph_picnic", -10.0 - i * 5.0, -29.0, 0.2 * i, 0.0, Vector3(1.8, 0.75, 1.6))
	for i in 4: _pone("jp_nobori%d" % i, -7.0 + i * 5.4, -4.4, 0.0, 0.28)
	for x: float in [1.0, 25.4]: _pone("jp_farola", x, -8.4, 0.0, 0.0, Vector3(0.3, 3.0, 0.3))
	# Tablero con el mapa de la zona
	var q := Vector3(14.6, _y(14.6), -18.4)
	for s: float in [-1.0, 1.0]: _tube(q + Vector3(0.95 * s, 0, 0), q + Vector3(0.95 * s, 2.2, 0), 0.06, 0.06, col("5c4330", 4), 8)
	_both(q + Vector3(0, 1.45, 0), Vector3(2.0, 1.2, 0.08), col("e9f0e4", 1))
	_box(q + Vector3(0, 1.45, 0.05), Vector3(1.84, 1.04, 0.02), col("9cc489", 1))
	_beam(q + Vector3(-0.9, 1.2, 0.07), q + Vector3(0.3, 1.5, 0.07), 0.07, col("f2d23a", 1), 0.02)
	_beam(q + Vector3(0.3, 1.5, 0.07), q + Vector3(0.9, 1.8, 0.07), 0.07, col("f2d23a", 1), 0.02)
	_box(q + Vector3(0.3, 1.5, 0.08), Vector3(0.12, 0.12, 0.02), col("d8281c", 1))
	_words("観光案内", q + Vector3(0, 2.12, 0.07), 0.17, "3a2a1c")
	for e: Array in [["kodiak_suv", 0.5], ["brisa_hatch", 12.5]]:      # dos autos de verdad, estacionados
		var id: String = TrafficKit.comun(e[0])
		_pone_auto(id, float(e[1]))


func _pone_auto(id: String, x: float) -> void:
	var n := MeshInstance3D.new()
	n.mesh = TrafficKit.mesh(id)
	n.transform = _here * Transform3D(Basis.IDENTITY, Vector3(x, _y(x), -13.4))
	n.visibility_range_end = 260.0
	add_child(n)
	_wall(Vector3(x, _y(x) + 0.75, -13.4), Vector3(1.9, 1.5, 4.5))


## Los carteles azules que avisan 400 m antes de cada lado.
func _carteles() -> void:
	var i := int(Pais.ruta(_here.origin.x, _here.origin.z).z)
	for paso: int in [-1, 1]:
		var k := i
		while absf(Pais.largo[k] - Pais.largo[i]) < 400.0 and Pais.sig[mini(k, k + paso)] == 1 and k + paso >= 0: k += paso
		if absf(Pais.largo[k] - Pais.largo[i]) < 200.0 or Pais.pte[k]: continue
		var va := Pais.rumbo(k) * float(-paso)      # hacia donde maneja quien lo lee, por la izquierda
		va = (va * Vector3(1, 0, 1)).normalized()
		var p := Pais.pts[k] + Vector3(va.z, 0, -va.x) * (Pais.ANCHO + 1.6)
		if Pais.placa(p.x, p.z, 10.0) != null or Pais.hay_agua(p.x, p.z): continue
		p.y = Pais.height(p.x, p.z)
		var de := _here
		var b := _b
		var so := _solid
		_b = MeshBuffer.new()
		_solid = []
		_here = Transform3D(Basis(Vector3.UP, atan2(-va.x, -va.z)), p)
		_tube(Vector3(0, -0.4, 0), Vector3(0, 4.4, 0), 0.08, 0.08, col("d8dade", 7), 10)
		_wall(Vector3(0, 2.0, 0), Vector3(0.2, 4.0, 0.2))
		_box(Vector3(0, 3.5, 0.10), Vector3(2.5, 1.9, 0.06), col("f4f6f8", 6))
		_box(Vector3(0, 3.5, 0.12), Vector3(2.38, 1.78, 0.06), col("1f5fae", 6))
		_words("道の駅", Vector3(0, 4.0, 0.17), 0.44, "ffffff")
		_words(String(sitio.jp), Vector3(0, 3.5, 0.17), minf(0.42, 2.1 / String(sitio.jp).length()), "ffffff")
		_words("P  WC  %d m" % (roundi(absf(Pais.largo[k] - Pais.largo[i]) / 50.0) * 50), Vector3(0, 2.98, 0.17), 0.30, "ffffff")
		_place(_here, 260.0)
		_here = de
		_b = b
		_solid = so

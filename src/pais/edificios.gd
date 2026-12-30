class_name Edificios
extends RefCounted
## Edificios de departamentos, oficinas y locales de las afueras (PaisDetalle los siembra). Volumen de verdad: balcones, barandas, aire
## acondicionado, escaleras, tanques y carteles. Todos miden 12 x 12 m y se estiran apenas; la pared, el tono y lo que hay adentro salen
## de INSTANCE_CUSTOM (shaders/edificio.gdshader). Los nombres de los carteles son inventados (assets/textures/signs.png).
##
## Vertice: COLOR.r = pieza / 16, COLOR.gb = ancho y alto del paño / 16 m, COLOR.a = cuanto cielo ve. UV = lugar en el paño (0 a 1), UV2 = azar y dato.

enum {PARED, CLARO, LOSA, VIDRIO, METAL, BLOQUE, BARANDA, VIDRIERA, CARTEL, MAQUINA, PUERTA, AIRE, TANQUE, TOLDO, VERTICAL, SETO}
## id -> [estilo, pisos]
const MODELOS := {"e_d3": [0, 3], "e_d5": [0, 5], "e_d7": [0, 7], "e_d10": [0, 10], "e_d13": [0, 13], "e_o4": [1, 4], "e_o6": [1, 6], "e_o9": [1, 9], "e_o12": [1, 12], "e_l3": [2, 3], "e_l4": [2, 4], "e_l5": [2, 5]}
## Lo que hay alrededor, en el lote de 15 x 15: cochera, vereda con cerco, playita y, para las casas, el muro con su portón.
const LOTES := ["p_autos", "p_cerco", "p_local", "p_casa", "p_casa_b"]
const PISO := 3.0
const PB := 3.5            ## la planta baja
const PRETIL := 1.0

static var _mat: ShaderMaterial


static func alto(id: String) -> float:
	return PB + PISO * (int(MODELOS[id][1]) - 1) + PRETIL


## El modelo que mejor representa un edificio de `h` metros. az: azar de 0 a 1 del lote.
static func de(h: float, az: float) -> String:
	var mejor := ""
	var dif := INF
	for id: String in MODELOS:
		var d := absf(alto(id) - h) + (0.0 if MODELOS[id][0] == int(az * 2.999) else 4.0)
		if d < dif:
			dif = d
			mejor = id
	return mejor


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/edificio.gdshader")
		_mat.set_shader_parameter("mat_c", load("res://assets/textures/interior_c.webp"))
		_mat.set_shader_parameter("shop_tex", load("res://assets/textures/vidrieras.webp"))
		_mat.set_shader_parameter("letras", load("res://assets/textures/signs.png"))
		_mat.set_shader_parameter("ruido", load("res://assets/textures/noise.png"))
	return _mat


var b := MeshBuffer.new()


static func malla(id: String) -> ArrayMesh:
	var e := Edificios.new()
	if id in LOTES:
		e._lote(id)
		return e._cierra()
	var pisos: int = MODELOS[id][1]
	match int(MODELOS[id][0]):
		0: e._deptos(pisos)
		1: e._oficina(pisos)
		2: e._locales(pisos)
	e._techo(PB + PISO * (pisos - 1), hash(id))
	return e._cierra()


## Lo que frena los pasos en un lote: la losa, los muros y los cercos. Una sola forma compartida por todos los lotes iguales.
static func choque(m: ArrayMesh) -> ConcavePolygonShape3D:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var f := PackedVector3Array()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, idx.size(), 3):
		if int(c[idx[i]].r * 16.0) in [CLARO, LOSA, BLOQUE, SETO, MAQUINA]:
			for k in 3:
				f.append(v[idx[i + k]])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	return s


func _cierra() -> ArrayMesh:
	var a := b.arrays()
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, material())
	return m


## Paño plano: o = esquina de abajo a la izquierda mirado desde afuera, u = hacia la derecha, w = ancho, h = alto.
func _p(k: int, o: Vector3, u: Vector3, w: float, h: float, az := 0.0, luz := 1.0, dato := 0.0, v := Vector3.UP) -> void:
	var c := Color((k + 0.5) / 16.0, w / 16.0, h / 16.0, luz)
	var n := u.cross(v)
	var i := b.vert(o, n, Vector2(0, 0), c, Vector2(az, dato))
	b.vert(o + u * w, n, Vector2(1, 0), c, Vector2(az, dato))
	b.vert(o + u * w + v * h, n, Vector2(1, 1), c, Vector2(az, dato))
	b.vert(o + v * h, n, Vector2(0, 1), c, Vector2(az, dato))
	b.quad(i, i + 1, i + 2, i + 3)


## Caja de una pieza, sin la cara de abajo salvo que se pida. c = centro de la base.
func _c(k: int, c: Vector3, s: Vector3, luz := 1.0, abajo := false, az := 0.0) -> void:
	var h := s * 0.5
	_p(k, c + Vector3(-h.x, 0, h.z), Vector3.RIGHT, s.x, s.y, az, luz)
	_p(k, c + Vector3(h.x, 0, -h.z), Vector3.LEFT, s.x, s.y, az, luz)
	_p(k, c + Vector3(h.x, 0, h.z), Vector3.FORWARD, s.z, s.y, az, luz)
	_p(k, c + Vector3(-h.x, 0, -h.z), Vector3.BACK, s.z, s.y, az, luz)
	_p(k, c + Vector3(-h.x, s.y, h.z), Vector3.RIGHT, s.x, s.z, az, luz, 0.0, Vector3.FORWARD)
	if abajo:
		_p(k, c + Vector3(-h.x, 0, -h.z), Vector3.RIGHT, s.x, s.z, az, luz * 0.45, 0.0, Vector3.BACK)


## Una pared con ventanas hundidas. v: [[x, y, ancho, alto], ...] en metros desde la esquina o; hondo = cuanto se mete el vidrio.
func _pared(o: Vector3, u: Vector3, w: float, h: float, v: Array, hondo := 0.14, az := 0.0, k := PARED) -> void:
	var n := u.cross(Vector3.UP)
	if v.is_empty():
		_p(k, o, u, w, h)
		return
	# por filas: el paño entero debajo y arriba de cada una, y entre ventana y ventana
	var y0: float = v[0][1]
	var y1: float = y0 + v[0][3]
	_p(k, o, u, w, y0)
	_p(k, o + Vector3.UP * y1, u, w, h - y1)
	var x := 0.0
	for i in v.size():
		var q: Array = v[i]
		_p(k, o + u * x + Vector3.UP * y0, u, q[0] - x, y1 - y0)
		var a: Vector3 = o + u * q[0] + Vector3.UP * y0
		_p(VIDRIO, a - n * hondo, u, q[2], q[3], fmod(az + 0.137 * i + 0.311 * i * i, 1.0), 0.86)
		_p(CLARO, a, -n, hondo, q[3], 0.0, 0.7)      # las jambas, el alfeizar y el dintel
		_p(CLARO, a + u * q[2] - n * hondo, n, hondo, q[3], 0.0, 0.7)
		_p(CLARO, a, u, q[2], hondo, 0.0, 1.0, 0.0, -n)
		_p(CLARO, a - n * hondo + Vector3.UP * q[3], u, q[2], hondo, 0.0, 0.4, 0.0, n)
		x = q[0] + q[2]
	_p(k, o + u * x + Vector3.UP * y0, u, w - x, y1 - y0)


func _aire(c: Vector3, giro := false) -> void:
	_c(METAL, c, Vector3(0.34, 0.58, 0.82) if giro else Vector3(0.82, 0.58, 0.34), 0.9)
	if giro:
		_p(AIRE, c + Vector3(0.18, 0.02, 0.39), Vector3.FORWARD, 0.78, 0.54, 0.0, 0.9)
	else:
		_p(AIRE, c + Vector3(-0.39, 0.02, 0.18), Vector3.RIGHT, 0.78, 0.54, 0.0, 0.9)


## Departamentos: balcones corridos adelante, galeria con puertas atras y escalera al costado.
func _deptos(pisos: int) -> void:
	var f := 4.7      # la pared del frente; los balcones llegan a 6
	for q in pisos:
		var y := 0.0 if q == 0 else PB + PISO * (q - 1)
		var h := PB if q == 0 else PISO
		var az := fmod(q * 0.377, 1.0)
		# costados: ventanas chicas y el caño
		for s: float in [1.0, -1.0]:
			_pared(Vector3(6, y, f) if s > 0 else Vector3(-6, y, -4.9), Vector3.FORWARD if s > 0 else Vector3.BACK, 9.6, h, [[2.0, 1.05, 1.1, 1.0], [6.4, 1.05, 0.8, 1.0]], 0.12, az + 0.2 * s)
		# atras: galeria con una puerta y una ventanita por departamento
		_p(PARED, Vector3(6, y, -4.9), Vector3.LEFT, 12.0, h, 0.0, 0.55)
		for i in 3:
			_p(PUERTA, Vector3(5.2 - i * 4.0, y + 0.02, -4.93), Vector3.LEFT, 0.9, 2.05, fmod(az + i * 0.29, 1.0), 0.6)
			_p(VIDRIO, Vector3(3.6 - i * 4.0, y + 1.1, -4.93), Vector3.LEFT, 1.1, 0.9, fmod(az + i * 0.41, 1.0), 0.6)
		if q > 0:
			_c(CLARO, Vector3(0, y - 0.18, -5.45), Vector3(12.0, 0.18, 1.1), 0.9, true)
			_p(PARED, Vector3(6, y, -5.98), Vector3.LEFT, 12.0, 1.12, 0.0, 0.95)
			_p(PARED, Vector3(-6, y, -5.88), Vector3.RIGHT, 12.0, 1.12, 0.0, 0.5)
			_p(CLARO, Vector3(6, y + 1.12, -5.98), Vector3.LEFT, 12.0, 0.1, 0.0, 1.0, 0.0, Vector3.BACK)
		# frente
		if q == 0:      # entrada, buzones y bicicletero en sombra
			_p(PARED, Vector3(-6, 0, f), Vector3.RIGHT, 8.0, h, 0.0, 0.6)
			_p(PARED, Vector3(4.2, 0, f), Vector3.RIGHT, 1.8, h, 0.0, 0.6)
			_p(PARED, Vector3(2, 2.6, f), Vector3.RIGHT, 2.2, h - 2.6, 0.0, 0.5)
			_p(VIDRIERA, Vector3(2, 0, f - 0.5), Vector3.RIGHT, 2.2, 2.6, 0.97, 0.6, 1.0)
			_p(CLARO, Vector3(2, 0, f), Vector3.FORWARD, 0.5, 2.6, 0.0, 0.5)
			_p(CLARO, Vector3(4.2, 0, f - 0.5), Vector3.BACK, 0.5, 2.6, 0.0, 0.5)
			_p(CLARO, Vector3(2, 2.6, f - 0.5), Vector3.RIGHT, 2.2, 0.5, 0.0, 0.4, 0.0, Vector3.BACK)
			_c(CLARO, Vector3(3.1, 2.75, f + 0.75), Vector3(3.0, 0.16, 1.5), 1.0, true)
			for i in 2:
				_p(VIDRIO, Vector3(-5.2 + i * 3.4, 0.9, f + 0.01), Vector3.RIGHT, 2.0, 1.5, fmod(0.3 + i * 0.4, 1.0), 0.6)
				_c(METAL, Vector3(-4.2 + i * 3.4, 0.8, f + 0.05), Vector3(2.1, 0.06, 0.1), 0.8)
			continue
		for i in 3:
			var x := -6.0 + i * 4.0
			var aq := fmod(az + i * 0.23, 1.0)
			_p(PARED, Vector3(x, y, f), Vector3.RIGHT, 0.7, h, 0.0, 0.5)
			_p(VIDRIO, Vector3(x + 0.7, y + 0.02, f - 0.08), Vector3.RIGHT, 2.6, 2.15, aq, 0.55, 1.0)
			_p(PARED, Vector3(x + 0.7, y + 2.17, f), Vector3.RIGHT, 2.6, h - 2.17, 0.0, 0.35)
			_p(PARED, Vector3(x + 3.3, y, f), Vector3.RIGHT, 0.7, h, 0.0, 0.5)
			_aire(Vector3(x + 3.35, y, f + 0.35))
			if i > 0:      # tabique entre balcones
				_c(METAL, Vector3(x, y, f + 0.62), Vector3(0.05, 2.0, 1.1), 0.7)
			if (q * 5 + i * 3) % 4 == 1:      # ropa tendida: toallas de colores
				_c(METAL, Vector3(x + 1.6, y + 2.05, f + 0.85), Vector3(2.6, 0.04, 0.04), 0.7)
				for t in 4:
					_p(TOLDO, Vector3(x + 0.5 + t * 0.58, y + 1.25 + 0.12 * (t % 2), f + 0.86), Vector3.RIGHT, 0.44, 0.8 - 0.12 * (t % 2), fmod(aq + t * 0.31, 1.0), 0.8, 1.0)
		_c(CLARO, Vector3(0, y - 0.20, f + 0.65), Vector3(12.0, 0.20, 1.3), 1.0, true)
		_p(BARANDA, Vector3(-6, y, 6.0), Vector3.RIGHT, 12.0, 1.12, az)
		_p(BARANDA, Vector3(6, y, 5.95), Vector3.LEFT, 12.0, 1.12, az, 0.45)
		_p(BARANDA, Vector3(6, y, 6.0), Vector3.FORWARD, 1.3, 1.12, az)
		_p(BARANDA, Vector3(-6, y, 4.7), Vector3.BACK, 1.3, 1.12, az)
		_c(METAL, Vector3(0, y + 1.12, 5.98), Vector3(12.0, 0.06, 0.09))
	var top := PB + PISO * (pisos - 1)
	_c(CLARO, Vector3(0, top - 0.02, 5.35), Vector3(12.0, 0.18, 1.3), 1.0, true)      # alero sobre el ultimo balcon
	_c(CLARO, Vector3(0, top - 0.02, -5.45), Vector3(12.0, 0.18, 1.1), 1.0, true)
	for s: float in [1.0, -1.0]:      # muros de punta y bajadas de agua
		_c(PARED, Vector3(5.9 * s, 0, 5.35), Vector3(0.2, top + 0.15, 1.28), 0.9)
		_c(METAL, Vector3(5.7 * s, 0, 4.82), Vector3(0.1, top, 0.1), 0.6)


## Oficinas: ventanas corridas entre pilares, planta baja vidriada.
func _oficina(pisos: int) -> void:
	var lados := [[Vector3(-6, 0, 6), Vector3.RIGHT], [Vector3(6, 0, 6), Vector3.FORWARD], [Vector3(6, 0, -6), Vector3.LEFT], [Vector3(-6, 0, -6), Vector3.BACK]]
	for l in 4:
		var o: Vector3 = lados[l][0]
		var u: Vector3 = lados[l][1]
		var n := u.cross(Vector3.UP)
		for q in pisos:
			var y := 0.0 if q == 0 else PB + PISO * (q - 1)
			var h := PB if q == 0 else PISO
			var az := fmod(q * 0.377 + l * 0.21, 1.0)
			if q == 0 and l == 0:
				_p(PARED, o + Vector3.UP * 2.8, u, 12.0, h - 2.8)
				_p(VIDRIERA, o - n * 0.6 + u * 0.5, u, 11.0, 2.8, 0.95, 0.75, 1.0)
				for i in 4:
					_c(CLARO, o + u * (0.25 + i * 3.833) - n * 0.3, Vector3(0.5, 2.8, 0.6))
				_p(CLARO, o + Vector3.UP * 2.8 - n * 0.6, u, 12.0, 0.6, 0.0, 0.4, 0.0, n)
				_c(CLARO, o + u * 6.0 + n * 0.5 + Vector3.UP * 2.8, Vector3(4.0, 0.14, 1.0), 1.0, true)
				continue
			var v := []
			if l == 0 or l == 2:
				for i in 4:
					v.append([0.55 + i * 2.8, 0.95, 2.5, 1.55])
			elif q > 0 or l == 1:
				for i in 3:
					v.append([1.1 + i * 3.5, 0.95, 1.7, 1.55])
			_pared(o + Vector3.UP * y, u, 12.0, h, v, 0.22, az)
			if l == 2 and q > 0:
				_aire(o + u * (2.0 + 3.0 * (q % 3)) + n * 0.28 + Vector3.UP * (y + 0.15))
		for i in 5 if l == 0 else 0:      # pilares que suben por el frente
			_c(CLARO, o + u * (0.2 + i * 2.8 + (0.2 if i == 4 else 0.0)) + n * 0.09 + Vector3.UP * PB, Vector3(0.3, PISO * (pisos - 1) + 0.4, 0.2))
	_carteles(PB + PISO * (pisos - 1), pisos)


## Un cartel vertical en la esquina, a dos caras, con sus soportes.
func _carteles(top: float, pisos: int) -> void:
	var h := minf(4.6, top - PB - 0.4)
	var y := PB + 0.5
	_c(METAL, Vector3(6.55, y - 0.03, 5.6), Vector3(1.0, h + 0.06, 0.24))
	_p(VERTICAL, Vector3(6.10, y, 5.725), Vector3.RIGHT, 0.90, h, 0.1)
	_p(VERTICAL, Vector3(7.00, y, 5.475), Vector3.LEFT, 0.90, h, 0.1)
	for s: float in [0.2, 0.8]:
		_c(METAL, Vector3(6.05, y + h * s, 5.6), Vector3(0.3, 0.07, 0.07))


## Locales abajo y viviendas arriba.
func _locales(pisos: int) -> void:
	# planta baja: dos locales con vidriera, toldo o cortina metalica
	for i in 2:
		var x := -6.0 + i * 6.0
		var az := 0.17 + 0.41 * i
		_c(CLARO, Vector3(x + 0.15, 0, 5.85), Vector3(0.3, 2.7, 0.3))
		_p(VIDRIERA, Vector3(x + 0.3, 0.0, 5.45), Vector3.RIGHT, 5.4, 2.7, az, 0.75)
		_c(CLARO, Vector3(x + 3.0, 0, 5.62), Vector3(5.4, 0.14, 0.3), 0.8)
		_p(CARTEL, Vector3(x + 0.12, 2.7, 6.13), Vector3.RIGHT, 5.76, 0.95, az)
		_c(METAL, Vector3(x + 3.0, 2.68, 6.0), Vector3(5.8, 0.99, 0.24), 0.9, true)
		var t := Vector3(x + 0.35, 2.05, 7.1)      # toldo inclinado
		_p(TOLDO, t, Vector3.RIGHT, 5.3, 1.14, az, 1.0, 0.0, Vector3(0, 0.62, -0.98).normalized())
		_p(TOLDO, t + Vector3(5.3, 0, 0), Vector3.LEFT, 5.3, 1.14, az, 0.5, 0.0, Vector3(0, 0.62, -0.98).normalized())
		_p(TOLDO, t - Vector3(0, 0.22, 0), Vector3.RIGHT, 5.3, 0.22, az)
	_c(CLARO, Vector3(5.85, 0, 5.85), Vector3(0.3, 2.7, 0.3))
	_p(PARED, Vector3(-6, 2.7, 5.99), Vector3.RIGHT, 12.0, PB - 2.7)
	_p(CLARO, Vector3(-6, 2.7, 5.44), Vector3.RIGHT, 12.0, 0.56, 0.0, 0.4, 0.0, Vector3.BACK)
	for s: float in [1.0, -1.0]:
		_pared(Vector3(6, 0, 6) if s > 0 else Vector3(-6, 0, -6), Vector3.FORWARD if s > 0 else Vector3.BACK, 12.0, PB, [[7.6, 1.0, 1.4, 1.1]] if s > 0 else [])
	_pared(Vector3(6, 0, -6), Vector3.LEFT, 12.0, PB, [[7.0, 1.2, 1.2, 0.9]])
	_p(PUERTA, Vector3(4.8, 0.02, -6.02), Vector3.LEFT, 0.95, 2.1, 0.4)
	for q in range(1, pisos):
		var y := PB + PISO * (q - 1)
		var az := fmod(q * 0.377, 1.0)
		_pared(Vector3(-6, y, 6), Vector3.RIGHT, 12.0, PISO, [[0.9, 0.75, 2.2, 1.55], [4.9, 0.75, 2.2, 1.55], [8.9, 0.75, 2.2, 1.55]], 0.16, az)
		for i in 3:      # barandita y aire por ventana
			var x := -6.0 + 0.9 + i * 4.0
			_c(CLARO, Vector3(x + 1.1, y + 0.62, 6.24), Vector3(2.5, 0.10, 0.48), 1.0, true)
			_p(BARANDA, Vector3(x - 0.12, y + 0.72, 6.46), Vector3.RIGHT, 2.44, 0.62, 0.9, 1.0, 1.0)
			_c(METAL, Vector3(x + 1.1, y + 1.33, 6.46), Vector3(2.5, 0.05, 0.05))
			if (q + i) % 2 == 0:
				_aire(Vector3(x + 1.6, y + 0.72, 6.22))
		for s: float in [1.0, -1.0]:
			_pared(Vector3(6, y, 6) if s > 0 else Vector3(-6, y, -6), Vector3.FORWARD if s > 0 else Vector3.BACK, 12.0, PISO, [[2.2, 1.0, 1.4, 1.1], [7.6, 1.0, 1.4, 1.1]], 0.14, az + 0.3 * s)
		_pared(Vector3(6, y, -6), Vector3.LEFT, 12.0, PISO, [[1.5, 1.2, 1.2, 0.9], [5.4, 1.2, 1.2, 0.9], [9.2, 1.2, 1.2, 0.9]], 0.14, az + 0.6)
		_c(CLARO, Vector3(0, y - 0.09, 6.03), Vector3(12.02, 0.18, 0.08))
	_c(METAL, Vector3(-5.7, 0, -6.08), Vector3(0.1, PB + PISO * (pisos - 1), 0.1), 0.8)
	_carteles(PB + PISO * (pisos - 1), pisos)


## Azotea: losa, pretil, caseta de la escalera, tanque de agua, equipos y antena.
func _techo(y: float, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	_p(LOSA, Vector3(-6, y + 0.12, 6), Vector3.RIGHT, 12.0, 12.0, 0.0, 0.8, 0.0, Vector3.FORWARD)
	for l: Array in [[Vector3(-6, y, 6), Vector3.RIGHT], [Vector3(6, y, 6), Vector3.FORWARD], [Vector3(6, y, -6), Vector3.LEFT], [Vector3(-6, y, -6), Vector3.BACK]]:
		var u: Vector3 = l[1]
		var n := u.cross(Vector3.UP)
		_p(PARED, l[0], u, 12.0, PRETIL)
		_p(PARED, (l[0] as Vector3) + u * 12.0 - n * 0.22, -u, 12.0, PRETIL, 0.0, 0.6)
		_p(CLARO, (l[0] as Vector3) + Vector3.UP * PRETIL + n * 0.05, u, 12.0, 0.32, 0.0, 1.0, 0.0, -n)
		_p(CLARO, (l[0] as Vector3) + Vector3.UP * (PRETIL - 0.12) + n * 0.05, u, 12.0, 0.12)
	var s := 1.0 if r.randf() < 0.5 else -1.0
	_c(PARED, Vector3(3.2 * s, y + 0.12, -3.0), Vector3(3.0, 2.5, 3.4))
	_c(CLARO, Vector3(3.2 * s, y + 2.62, -3.0), Vector3(3.3, 0.16, 3.7), 1.0, true)
	_p(PUERTA, Vector3(3.2 * s - 0.45, y + 0.14, -1.29), Vector3.RIGHT, 0.9, 2.0, 0.7)
	# tanque cilindrico sobre patas
	var c := Vector3(-3.0 * s, y + 0.12, -2.6)
	for q: Vector2 in [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)]:
		_c(METAL, c + Vector3(q.x, 0, q.y), Vector3(0.09, 1.1, 0.09), 0.8)
	_c(METAL, c + Vector3(0, 1.05, 0), Vector3(2.0, 0.09, 2.0), 0.8, true)
	for i in 10:
		var a := i / 10.0 * TAU
		var d := (i + 1) / 10.0 * TAU
		var p := c + Vector3(sin(a) * 1.0, 1.14, cos(a) * 1.0)
		var q := c + Vector3(sin(d) * 1.0, 1.14, cos(d) * 1.0)
		_p(TANQUE, p, (q - p).normalized(), (q - p).length(), 1.7)
		var j := b.vert(c + Vector3(0, 3.05, 0), Vector3.UP, Vector2.ZERO, Color((TANQUE + 0.5) / 16.0, 0.1, 0.1, 1))
		b.vert(p + Vector3.UP * 1.7, Vector3.UP, Vector2.ZERO, Color((TANQUE + 0.5) / 16.0, 0.1, 0.1, 1))
		b.vert(q + Vector3.UP * 1.7, Vector3.UP, Vector2.ZERO, Color((TANQUE + 0.5) / 16.0, 0.1, 0.1, 1))
		b.idx.append_array([j, j + 2, j + 1])
	for i in 3 + r.randi() % 3:      # equipos en fila
		_c(METAL, Vector3(-4.4 + i * 1.5, y + 0.2, 1.6 + 0.2 * (i % 2)), Vector3(1.1, 1.0, 0.7))
		_p(AIRE, Vector3(-4.9 + i * 1.5, y + 0.24, 1.96 + 0.2 * (i % 2)), Vector3.RIGHT, 1.0, 0.9)
	_c(METAL, Vector3(3.2 * s + 1.0, y + 2.7, -4.0), Vector3(0.05, 3.2, 0.05))
	for i in 4:
		_c(METAL, Vector3(3.2 * s + 1.0, y + 4.8 + i * 0.25, -4.0), Vector3(0.9 - i * 0.14, 0.03, 0.03))


## Losa del lote con su zocalo (el terreno puede caer hasta 1,3 m) y lo que lleva arriba. La losa queda a 0 y el edificio va de -6 a 6.
func _lote(id: String) -> void:
	var casa := id.begins_with("p_casa")
	if not casa:
		_p(LOSA, Vector3(-7.4, 0.0, 7.8), Vector3.RIGHT, 14.8, 15.2, 0.5, 1.0, 1.0, Vector3.FORWARD)
		for l: Array in [[Vector3(-7.4, -1.6, 7.8), Vector3.RIGHT, 14.8], [Vector3(7.4, -1.6, 7.8), Vector3.FORWARD, 15.2], [Vector3(7.4, -1.6, -7.4), Vector3.LEFT, 14.8], [Vector3(-7.4, -1.6, -7.4), Vector3.BACK, 15.2]]:
			_p(CLARO, l[0], l[1], l[2], 1.6, 0.0, 0.8)
		_c(BLOQUE, Vector3(0, 0, -7.25), Vector3(14.8, 1.5, 0.15))
		for s: float in [1.0, -1.0]:
			_c(BLOQUE, Vector3(7.3 * s, 0, -1.2), Vector3(0.15, 1.1, 12.0))
	match id:
		"p_autos":      # rayas en el piso, topes de rueda y conos
			for i in 5:
				_p(METAL, Vector3(-6.9 + i * 2.6, 0.012, 7.7), Vector3.RIGHT, 0.10, 1.6, 1.0, 1.0, 0.0, Vector3.FORWARD)
			for i in 4:
				_c(CLARO, Vector3(-5.6 + i * 2.6, 0, 6.35), Vector3(1.5, 0.11, 0.14))
			_c(SETO, Vector3(5.7, 0, 7.0), Vector3(2.9, 0.9, 0.8))
			_c(CLARO, Vector3(5.7, 0, 7.0), Vector3(3.1, 0.22, 1.0))
		"p_cerco":
			for s: float in [1.0, -1.0]:
				_c(CLARO, Vector3(4.6 * s, 0, 7.2), Vector3(5.2, 0.25, 0.9))
				_c(SETO, Vector3(4.6 * s, 0.2, 7.2), Vector3(5.0, 0.85, 0.7))
			_c(METAL, Vector3(1.65, 0, 7.5), Vector3(0.09, 0.85, 0.09))
			_c(METAL, Vector3(-1.65, 0, 7.5), Vector3(0.09, 0.85, 0.09))
			_bici(Vector3(-6.75, 0, 3.0), 0.12)
			_bici(Vector3(-6.75, 0, 1.9), -0.08)
			_bici(Vector3(-6.7, 0, 0.7), 0.05)
		"p_local":
			for i in 2:      # dos maquinas de bebidas contra la pared
				_maquina(Vector3(6.75, 0, 3.6 - i * 1.15), i * 0.4 + 0.15)
			_bici(Vector3(-6.7, 0, 5.0), 0.1)
			_bici(Vector3(-6.7, 0, 4.1), 0.0)
			for i in 3:
				_c(CLARO, Vector3(-1.2 + i * 1.2, 0, 7.4), Vector3(0.5, 0.42, 0.5))
				_c(SETO, Vector3(-1.2 + i * 1.2, 0.36, 7.4), Vector3(0.55, 0.5, 0.55))
		"p_casa", "p_casa_b":      # muro de bloques con cerco vivo o reja, y el porton
			var alto_ := 1.15 if id == "p_casa" else 0.7
			var z := 7.9
			_c(BLOQUE, Vector3(0, -1.2, -z), Vector3(15.8, 1.2 + alto_ + 0.4, 0.14))
			for s: float in [1.0, -1.0]:
				_c(BLOQUE, Vector3(7.83 * s, -1.2, 0), Vector3(0.14, 1.2 + alto_, 15.8))
				_c(BLOQUE, Vector3((4.75 + 0.6) * s - 0.6, -1.2, z), Vector3(5.0 - 0.0, 1.2 + alto_, 0.14))
				_c(CLARO, Vector3((4.75 + 0.6) * s - 0.6, alto_, z), Vector3(5.06, 0.07, 0.2))
				_c(CLARO, Vector3(2.65 * s - 0.6, -1.2, z), Vector3(0.36, 1.2 + alto_ + 0.35, 0.36))
			if id == "p_casa":
				_c(SETO, Vector3(-5.4, 0, z - 0.6), Vector3(4.2, 1.6, 0.7))
				_c(SETO, Vector3(7.2, 0, 2.0), Vector3(0.7, 1.7, 8.0))
			else:
				for s: float in [1.0, -1.0]:
					_p(BARANDA, Vector3((4.75 + 0.6) * s - 0.6 - 2.5, alto_ + 0.07, z), Vector3.RIGHT, 5.0, 0.62, 0.9, 1.0, 1.0)
					_p(BARANDA, Vector3((4.75 + 0.6) * s - 0.6 + 2.5, alto_ + 0.07, z), Vector3.LEFT, 5.0, 0.62, 0.9, 1.0, 1.0)
				_c(SETO, Vector3(-6.4, 0, 5.2), Vector3(1.6, 1.0, 1.6))
				_bici(Vector3(5.6, 0, 6.6), 1.5)
			_c(METAL, Vector3(1.75, 0.95, z + 0.2), Vector3(0.32, 0.22, 0.12))      # buzon


func _maquina(c: Vector3, az: float) -> void:
	_c(METAL, c, Vector3(0.75, 1.85, 1.02))
	_p(MAQUINA, c + Vector3(0.38, 0.03, 0.49), Vector3.FORWARD, 0.98, 1.78, az)


## Bicicleta de paseo hecha con pocos paños finos: de lejos se lee bien y no pesa.
func _bici(c: Vector3, giro: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, giro), c)
	var barra := func(p: Vector3, q: Vector3, g: float, k: int) -> void:
		var d := q - p
		var z := Basis.looking_at(d.normalized(), Vector3.RIGHT if absf(d.normalized().x) < 0.9 else Vector3.UP)
		for i in 4:
			var a := z * Vector3(cos(i * PI / 2.0 + 0.78), sin(i * PI / 2.0 + 0.78), 0) * g
			var e := z * Vector3(cos((i + 1) * PI / 2.0 + 0.78), sin((i + 1) * PI / 2.0 + 0.78), 0) * g
			var n := t.basis * (a + e).normalized()
			var col := Color((k + 0.5) / 16.0, 0.02, 0.05, 0.9)
			var j := b.vert(t * (p + a), n, Vector2(0, 0), col, Vector2(0.3, 1))
			b.vert(t * (p + e), n, Vector2(1, 0), col, Vector2(0.3, 1))
			b.vert(t * (q + e), n, Vector2(1, 1), col, Vector2(0.3, 1))
			b.vert(t * (q + a), n, Vector2(0, 1), col, Vector2(0.3, 1))
			b.idx.append_array([j, j + 1, j + 2, j, j + 2, j + 3])
	for x: float in [-0.52, 0.52]:
		for i in 10:
			var a := i / 10.0 * TAU
			var e := (i + 1) / 10.0 * TAU
			barra.call(Vector3(x + cos(a) * 0.32, 0.33 + sin(a) * 0.32, 0), Vector3(x + cos(e) * 0.32, 0.33 + sin(e) * 0.32, 0), 0.018, PUERTA)
	barra.call(Vector3(-0.52, 0.33, 0), Vector3(-0.18, 0.62, 0), 0.016, METAL)
	barra.call(Vector3(-0.52, 0.33, 0), Vector3(-0.05, 0.30, 0), 0.016, METAL)
	barra.call(Vector3(-0.05, 0.30, 0), Vector3(-0.20, 0.82, 0), 0.018, METAL)
	barra.call(Vector3(-0.05, 0.30, 0), Vector3(0.38, 0.72, 0), 0.020, METAL)
	barra.call(Vector3(0.52, 0.33, 0), Vector3(0.36, 0.98, 0), 0.018, METAL)
	barra.call(Vector3(0.36, 0.98, -0.26), Vector3(0.36, 0.98, 0.26), 0.014, METAL)
	_c(PUERTA, c + t.basis * Vector3(-0.22, 0.82, 0), Vector3(0.24, 0.07, 0.17))
	_c(METAL, c + t.basis * Vector3(0.62, 0.70, 0), Vector3(0.30, 0.24, 0.34), 0.7)

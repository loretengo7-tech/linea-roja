class_name TerminalEdificio
extends PaisSitio
## El edificio de la terminal: estructura, fachada, hall, mostradores, locales y sala de embarque. Aeropuerto le suma lo de afuera.
## Todo va en una sola malla con shaders/terminal.gdshader: el alfa del color dice el material (ver la lista ahi).

const PUERTAS := [-50.0, 0.0, 50.0]
const ENTRADAS := [-37.5, 0.0, 37.5]
const VANO := 12.5
const BLANCO := "f3f3f0"
const ACERO := "c3c9d1"
const HINOKI := "dcc19a"
const TINTA := "16202e"
const ROJO := "c8242c"
const NOMBRE := {"haneda": "HANEDA AIRPORT", "kansai": "KANSAI INTERNATIONAL AIRPORT", "chitose": "NEW CHITOSE AIRPORT", "fukuokaap": "FUKUOKA AIRPORT", "sendai": "SENDAI AIRPORT"}

var _vidrio: MeshBuffer
static var _mat_t: ShaderMaterial
static var _mat_v: StandardMaterial3D


static func material_terminal() -> ShaderMaterial:
	if _mat_t == null:
		_mat_t = ShaderMaterial.new()
		_mat_t.shader = load("res://shaders/terminal.gdshader")
		_mat_t.set_shader_parameter("rotulos", load("res://assets/textures/rotulos.webp"))
		_mat_t.set_shader_parameter("pintado", 1.0 if Estilo.mundo else 0.0)
	return _mat_t


static func material_vidrio() -> StandardMaterial3D:
	if _mat_v == null:
		_mat_v = StandardMaterial3D.new()
		_mat_v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_v.albedo_color = Color(0.62, 0.80, 0.84, 0.10)
		_mat_v.roughness = 0.05
		_mat_v.metallic_specular = 0.6
		_mat_v.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_v


# ---------------------------------------------------------------- piezas

func _c(u: float, y: float, v: float, su: float, sy: float, sv: float, c: Color, duro := false) -> void:
	_box(Vector3(u, y, -v), Vector3(su, sy, sv), c)
	if duro:
		_wall(Vector3(u, y, -v), Vector3(su, sy, sv))


## Losa apoyada en el terreno, con `y` como altura de su cara de arriba.
func _losa(u0: float, u1: float, v0: float, v1: float, y: float, c: Color) -> void: _c((u0 + u1) * 0.5, y - 0.3, (v0 + v1) * 0.5, u1 - u0, 0.6, v1 - v0, c, true)


func _raya(u: float, v: float, su: float, sv: float, c: Color, y := 0.10) -> void: _c(u, y + 0.005, v, su, 0.02, sv, c)


func _luna(a: Vector3, b: Vector3, alto: float, duro := true) -> void:      ## paño de vidrio parado entre dos puntos del piso
	var m := (a + b) * 0.5
	var t := Transform3D(Basis.looking_at((b - a).normalized()), m + Vector3.UP * alto * 0.5)
	_vidrio.box(t, Vector3(0.04, alto, a.distance_to(b)), Color.WHITE, true)
	if duro: _solid.append([t, Vector3(0.16, maxf(alto, 1.4), a.distance_to(b))])


## Como el de los monumentos, pero con las caras hacia afuera: aquel material se ve de los dos lados y este no.
func _tube(a: Vector3, z: Vector3, r0: float, r1: float, c: Color, sides := 10, cap := false) -> void:
	var i := _b.idx.size()
	super(a, z, r0, r1, c, sides, cap)
	var fin := i + sides * 6
	while i < fin:
		var q := _b.idx[i + 1]
		_b.idx[i + 1] = _b.idx[i + 2]
		_b.idx[i + 2] = q
		i += 3


## Volumen redondeado: copas, piedras, flores.
func _bola(at: Vector3, r: Vector3, c: Color, lados := 9, anillos := 5) -> void:
	var base := _b.v.size()
	for j in anillos + 1:
		var f := -PI * 0.5 + PI * j / anillos
		for i in lados + 1:
			var a := TAU * i / lados
			var n := Vector3(cos(a) * cos(f), sin(f), sin(a) * cos(f))
			_b.vert(at + n * r, (n / r).normalized(), Vector2(float(i) / lados, float(j) / anillos), c)
	for j in anillos:
		for i in lados:
			var q := base + j * (lados + 1) + i
			_b.quad(q, q + lados + 1, q + lados + 2, q + 1)


func _tri(a: Vector3, b: Vector3, d: Vector3, c: Color) -> void:      ## papel: se ve de los dos lados
	for s in 2:
		var n := (b - a).cross(d - a).normalized() * (1.0 if s == 0 else -1.0)
		var i := _b.vert(a, n, Vector2.ZERO, c)
		_b.vert(b, n, Vector2.ZERO, c)
		_b.vert(d, n, Vector2.ZERO, c)
		_b.idx.append_array([i, i + 2, i + 1] if s == 0 else [i, i + 1, i + 2])


## Cara plana que mira a `gira` (0 = hacia la calle), con UV de 0 a 1 o las del letrero `n` del atlas.
func _cara(at: Vector3, ancho: float, alto: float, gira: float, c: Color, n := -1) -> void:
	var b := Basis(Vector3.UP, gira)
	var x := b.x * ancho * 0.5
	var y := Vector3.UP * alto * 0.5
	var i := _b.v.size()
	var o := Vector2.ZERO if n < 0 else Vector2((n % 4) * 0.25, floorf(n / 4.0) * 0.125)
	var e := Vector2.ONE if n < 0 else Vector2(0.25, 0.125)
	for q: Array in [[-x - y, Vector2(0, 0)], [x - y, Vector2(1, 0)], [x + y, Vector2(1, 1)], [-x + y, Vector2(0, 1)]]:
		var w: Vector2 = q[1]
		if n >= 0: w = o + Vector2(lerpf(0.004, 0.996, w.x), lerpf(0.98, 0.02, w.y)) * e
		_b.vert(at + q[0], b.z, w, c, Vector2.ZERO, b.x)
	_b.quad(i, i + 1, i + 2, i + 3)


func _pantalla(at: Vector3, ancho: float, alto: float, gira: float, n: int) -> void:
	_box(at - Basis(Vector3.UP, gira).z * 0.06, Vector3(ancho + 0.12, alto + 0.12, 0.10), col(TINTA, 1), gira)
	_cara(at, ancho, alto, gira, Color8(n * 37 % 250 + 4, n * 71 % 250 + 4, 128, int(255.0 * 13.0 / 16.0)))


## Pino de jardin en su cantero: tronco torcido y copas en capas.
func _niwaki(u: float, v: float, y: float, alto: float, semilla: int) -> void:
	var az := RandomNumberGenerator.new()
	az.seed = semilla
	var p := Vector3(u, y, -v)
	var dir := Vector3(az.randf_range(-0.5, 0.5), 1, az.randf_range(-0.3, 0.3))
	for i in 4:
		var q := p + dir.normalized() * alto * 0.25
		_tube(p, q, 0.10 - i * 0.018, 0.085 - i * 0.018, col("6a4b36", 1), 7)
		var lado := Vector3(az.randf_range(-1, 1), 0, az.randf_range(-1, 1)).normalized() * alto * (0.30 - i * 0.05)
		if i > 0:
			_beam(q - dir.normalized() * 0.1, q + lado * 0.8, 0.05, col("6a4b36", 1))
			for k in 3: _bola(q + lado * (0.75 + 0.1 * k) + Vector3(az.randf_range(-0.2, 0.2), 0.05 + k * 0.05, az.randf_range(-0.2, 0.2)) * alto * 0.4, Vector3(0.24, 0.09, 0.22) * alto * (1.15 - i * 0.15), col(["3f7a3c", "4f8f46", "35692f"][k], 12))
		p = q
		dir = Vector3(-dir.x * 0.9 + az.randf_range(-0.25, 0.25), 1, -dir.z + az.randf_range(-0.25, 0.25))
	for k in 3: _bola(p + Vector3((k - 1) * 0.14, 0.02, (k % 2) * 0.12) * alto * 0.5, Vector3(0.24, 0.13, 0.22) * alto, col(["4f8f46", "5c9c4e", "3f7a3c"][k], 12))


## Grulla de papel, mirando a `gira`.
func _grulla(at: Vector3, r: float, gira: float, c: Color, ala: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, gira).scaled(Vector3.ONE * r), at)
	var o := col(c.to_html(false), 1)
	var s := col(c.darkened(0.12).to_html(false), 1)
	var q := func(x: float, y: float, z: float) -> Vector3: return t * Vector3(x, y, z)
	for l: float in [-1.0, 1.0]:
		_tri(q.call(0, 0.25, -0.35), q.call(0, 0.25, 0.35), q.call(1.15 * l, 0.25 + ala, 0.05), o)
		_tri(q.call(0.16 * l, 0, 0), q.call(0, 0.28, -0.38), q.call(0, 0.28, 0.38), s)
		_tri(q.call(0.16 * l, 0, 0), q.call(0, -0.16, 0), q.call(0, 0.28, 0.38), o)
		_tri(q.call(0.16 * l, 0, 0), q.call(0, -0.16, 0), q.call(0, 0.28, -0.38), o)
	_tri(q.call(0, 0.05, -0.22), q.call(0, 0.25, -0.38), q.call(0, 0.85, -0.95), o)
	_tri(q.call(0, 0.85, -0.95), q.call(0, 0.74, -0.88), q.call(0, 0.62, -1.18), s)
	_tri(q.call(0, 0.05, 0.22), q.call(0, 0.25, 0.38), q.call(0, 0.80, 1.15), o)


# ---------------------------------------------------------------- el edificio

## Techo en ala: sube rapido del alero de la calle y baja largo hacia la pista.
static func _techo(v: float) -> float:
	var t := clampf((v - 37.0) / 50.0, 0.0, 1.0)
	return 9.2 + 5.4 * sin(PI * pow(t, 0.72) * 0.97)


func _terminal() -> void:
	var bla := col(BLANCO, 1)
	var ace := col(ACERO, 6)
	_losa(-75, 75, 44, 80.6, 0.15, col("bfc0bd", 5))
	_raya(0, 78.95, 132.0, 1.2, col("8d939c", 5), 0.146)
	for s: float in [-1.0, 1.0]: _raya(25.0 * s, 74.55, 42.0, 7.6, col("24466b", 8), 0.150)      # alfombra de la sala de espera
	_raya(0, 52.4, 132.0, 0.30, col("f0bd1c", 9), 0.148)
	for u: float in ENTRADAS: _raya(u, 48.1, 0.30, 8.3, col("f0bd1c", 9), 0.148)
	# el techo: chapa clara arriba, cielorraso con claraboyas abajo, canto de acero
	var n := 24
	for i in n:
		var a := 37.0 + 50.0 * i / n
		var b := 37.0 + 50.0 * (i + 1) / n
		var ya := _techo(a)
		var yb := _techo(b)
		_b.quad_pts(Vector3(-79, ya + 0.5, -a), Vector3(79, ya + 0.5, -a), Vector3(79, yb + 0.5, -b), Vector3(-79, yb + 0.5, -b), Vector2(158, 2.1), col("d4d9df", 11))
		_b.quad_pts(Vector3(79, ya, -a), Vector3(-79, ya, -a), Vector3(-79, yb, -b), Vector3(79, yb, -b), Vector2(158, 2.1), col("ffffff", 7))
		for s: float in [-1.0, 1.0]:
			var q := [Vector3(79.0 * s, ya, -a), Vector3(79.0 * s, yb, -b), Vector3(79.0 * s, yb + 0.5, -b), Vector3(79.0 * s, ya + 0.5, -a)]
			_b.quad_pts(q[0] if s > 0.0 else q[1], q[1] if s > 0.0 else q[0], q[2] if s > 0.0 else q[3], q[3] if s > 0.0 else q[2], Vector2.ONE, bla)
	_wall(Vector3(0, 13.4, -62), Vector3(158, 1.0, 40))
	for v: float in [37.0, 87.0]:
		_c(0, _techo(v) + 0.25, v, 158.1, 0.56, 0.16, bla)
		_c(0, _techo(v) + 0.05, v + (-0.09 if v < 60.0 else 0.09), 158, 0.14, 0.05, col(ROJO, 1))      # el hilo rojo recorre los dos aleros
	# cerchas: un arco de tubo por vano, con su cordon de abajo y las diagonales
	for i in 13:
		var u := -75.0 + i * VANO
		if absf(u) > 74.0: continue
		var antes := Vector3.ZERO
		for j in 15:
			var v := 44.4 + j * 2.557
			var f := sin(PI * j / 14.0)
			var arr := Vector3(u, _techo(v) - 0.12, -v)
			var aba := arr - Vector3(0, 0.25 + 1.05 * f, 0)
			if j > 0:
				_beam(antes, aba, 0.17, bla)
				_beam(antes if j % 2 == 0 else Vector3(antes.x, _techo(-antes.z) - 0.12, antes.z), arr if j % 2 == 0 else aba, 0.07, bla)
			antes = aba
		if i % 2 == 1:      # columnas: un fuste fino que se abre en cuatro
			for v: float in [57.0, 70.0]:
				var h := 5.6
				_tube(Vector3(u, 0.14, -v), Vector3(u, h, -v), 0.34, 0.24, bla, 14)
				_tube(Vector3(u, 0.14, -v), Vector3(u, 0.50, -v), 0.40, 0.40, ace, 14)
				_tube(Vector3(u, h - 0.12, -v), Vector3(u, h + 0.16, -v), 0.30, 0.22, ace, 12, true)
				_wall(Vector3(u, 2.4, -v), Vector3(0.7, 4.8, 0.7))
				for k in 4:
					var e := Vector3(u + (VANO * 0.5 - 0.1) * (1.0 if k < 2 else -1.0), 0, -v + (3.6 if k % 2 == 0 else -3.6))
					e.y = _techo(-e.z) - 0.1
					_tube(Vector3(u, h, -v), e, 0.15, 0.09, bla, 8)
	# fachadas de vidrio: la de la calle con tres entradas y la que mira a los aviones
	for v: float in [44.0, 80.4]:
		var calle := v < 60.0
		var s := 1.0 if calle else -1.0
		var top := _techo(v)
		for i in 48:
			var u := -75.0 + (i + 0.5) * 3.125
			var libre := calle and ENTRADAS.any(func(x: float) -> bool: return absf(u - x) < 3.1)
			if not libre:
				_luna(Vector3(u - 1.5625, 0.15, -v), Vector3(u + 1.5625, 0.15, -v), 3.5)
				_c(u, 0.24, v, 3.125, 0.20, 0.16, ace)
			_luna(Vector3(u - 1.5625, 3.7, -v), Vector3(u + 1.5625, 3.7, -v), top - 3.7, false)
			_c(u - 1.5625, (top + (3.7 if libre and absf(u - 1.5625) < 99.0 and ENTRADAS.any(func(x: float) -> bool: return absf(u - 1.5625 - x) < 3.0) else 0.15)) * 0.5, v, 0.07, top - (3.7 if libre and ENTRADAS.any(func(x: float) -> bool: return absf(u - 1.5625 - x) < 3.0) else 0.15), 0.16, bla)
			_box(Vector3(u - 1.5625, (top + 4.7) * 0.5, -v + 0.42 * s), Vector3(0.06, top - 4.7, 0.62), bla)      # aletas que dan sombra
		_wall(Vector3(0, 8.0, -v), Vector3(150, 8.2, 0.2))
		for y: float in [3.70, 6.3, 8.6]: _c(0, y, v, 150.0, 0.10 if y > 4.0 else 0.22, 0.20, bla)
	# marquesina corrida sobre la vereda, de madera por abajo, y los tres portales
	_c(0, 4.50, 40.4, 142.0, 0.16, 7.0, col("d4d9df", 11))
	_c(0, 4.40, 40.4, 141.6, 0.06, 6.8, col(HINOKI, 14))
	_c(0, 4.47, 36.88, 142.2, 0.34, 0.10, bla)
	for s: float in [-1.0, 1.0]: _c(0, 4.36, 40.4 + 1.9 * s, 138.0, 0.03, 0.14, col("fff1d8", 3))
	for i in 12:
		var u := -68.75 + i * VANO
		for s: float in [-1.0, 1.0]: _tube(Vector3(u, 0.12, -38.4), Vector3(u + 1.5 * s, 4.38, -38.4), 0.09, 0.07, bla, 10)
		_wall(Vector3(u, 1.6, -38.4), Vector3(0.5, 3.2, 0.3))
	for k in 3:
		var u: float = ENTRADAS[k]
		for s: float in [-1.0, 1.0]:
			_c(u + 3.25 * s, 1.95, 43.6, 0.26, 3.7, 1.3, bla, true)
			_luna(Vector3(u + 3.05 * s, 0.15, -43.9), Vector3(u + 1.75 * s, 0.15, -43.9), 2.9, false)      # las hojas corredizas, abiertas
			_c(u + 1.75 * s, 1.6, 43.9, 0.05, 2.9, 0.06, ace)
		_c(u, 3.45, 43.6, 6.7, 0.75, 1.3, col(TINTA, 1))
		_c(u, 3.06, 43.6, 6.2, 0.03, 0.16, col("fff1d8", 3))
		_words(["国内線 到着", "出発ロビー", "国内線 出発"][k], Vector3(u, 3.56, -42.93), 0.40, "ffffff")
		_words(["Llegadas", "Salidas", "Salidas"][k], Vector3(u, 3.22, -42.93), 0.18, "b9c8dc")
		_cara(Vector3(u - 2.75, 3.45, -42.93), 0.42, 0.42, 0.0, col("f0bd1c", 3))
		_words("%d" % (k + 1), Vector3(u - 2.75, 3.45, -42.92), 0.36, TINTA)
		_raya(u, 42.2, 3.6, 1.8, col("3a3f49", 8), 0.150)      # felpudo
	for i in 24:      # bolardos en el cordon
		var u := -69.0 + i * 6.0
		if absf(u) > 4.0: _tube(Vector3(u, 0.1, -34.9), Vector3(u, 0.95, -34.9), 0.08, 0.08, ace, 8, true)
	for u: float in [-56.25, -18.75, 18.75, 56.25]:      # canteros de la vereda
		_c(u, 0.38, 36.3, 5.0, 0.52, 1.1, col("8e939b", 15), true)
		for k in 9: _bola(Vector3(u - 2.1 + k * 0.52, 0.80, -36.3), Vector3(0.40, 0.34 + 0.05 * (k % 3), 0.42), col(["3f7a3c", "4f8f46", "5c9c4e"][k % 3], 12), 8, 4)
	# muros de los costados; el derecho tiene el paso a la terraza
	_c(-75.0, 5.0, 62.2, 0.4, 10.0, 36.6, col("e7e7e3", 11), true)
	for r: Array in [[43.9, 70.5, 0.0, 10.0], [73.5, 80.5, 0.0, 10.0], [70.5, 73.5, 0.0, 4.15], [70.5, 73.5, 6.9, 10.0]]:
		_c(75.0, (r[2] + r[3]) * 0.5, (r[0] + r[1]) * 0.5, 0.4, r[3] - r[2], r[1] - r[0], col("e7e7e3", 11), true)
		_c(74.77, (maxf(r[2], 0.15) + r[3]) * 0.5, (r[0] + r[1]) * 0.5, 0.06, r[3] - maxf(r[2], 0.15), r[1] - r[0], col(HINOKI, 14))
	for s: float in [-1.0, 1.0]:      # del muro al techo
		for i in 12:
			var va := 43.9 + 36.6 * i / 12.0
			var alto := maxf(_techo(va), _techo(va + 3.05)) + 0.1
			_c(75.0 * s, (9.9 + alto) * 0.5, va + 1.525, 0.4, alto - 9.9, 3.05, col("e7e7e3", 11))
			_c(74.77 * s, (9.9 + alto) * 0.5, va + 1.525, 0.06, alto - 9.9, 3.05, col(HINOKI, 14))
	_c(-75.25, 7.4, 62.2, 0.1, 0.5, 34.0, col(ROJO, 1))
	_c(75.25, 7.4, 62.2, 0.1, 0.5, 34.0, col(ROJO, 1))
	# el nombre, grande, sobre el alero
	_letras(sitio.jp, Vector3(0, _techo(38.0) + 2.7, -39.0), 3.6)
	_letras(NOMBRE.get(sitio.id, "AIRPORT"), Vector3(0, _techo(38.0) + 0.75, -37.4), 0.8)
	for i in 6: _beam(Vector3(-10.0 + i * 4.0, _techo(39.6) + 0.4, -40.2), Vector3(-10.0 + i * 4.0, _techo(38.0) + 4.2, -39.2), 0.12, bla)


func _letras(s: String, at: Vector3, size: float) -> void:
	_words(s, at, size, "d8262e")
	(get_child(get_child_count() - 1) as Label3D).visibility_range_end = 700.0


# ---------------------------------------------------------------- adentro

const FILAS_TABLERO := 6
var _tablero: Array = []         ## por fila: hora, destino en japones, en español y estado; las dos caras seguidas
var _tab_t := 0.0


func _rotulo(at: Vector3, size: float, c: String, yaw: float) -> Label3D:
	_words(" ", at, size, c, yaw)
	return get_child(get_child_count() - 1)


## Los proximos vuelos de este aeropuerto: [minuto, id, estado, color], por hora.
static func proximos(id: String, ahora: float, cuantos := FILAS_TABLERO) -> Array:
	var r: Array = []
	for a: String in [""] + Aeropuerto.lista().map(func(s: Dictionary) -> String: return s.id):
		if a == id: continue
		for t: float in AirRide.salidas(id, a, ahora - AirRide.CIERRA, 3):
			var e := ["定刻 A tiempo", "8ff0a0"]
			if AirRide.reprograma(id, a, t) != t: e = ["欠航 Cancelado", "ff6a5a"]
			elif Life.tiempo_en(t) == "storm": e = ["遅延 Demorado", "ffb347"]
			elif t - ahora < 25.0: e = ["搭乗中 Embarcando", "6fd0ff"]
			r.append([t, a, e[0], e[1]])
	r.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return r.slice(0, cuantos)


func _escribe_tablero() -> void:
	if _tablero.is_empty() or Life.s == null or not Life.s.has("minutes"): return
	var l := proximos(sitio.id, Life.s.minutes)
	for k in _tablero.size():
		var f: Array = _tablero[k]
		var i := k % (FILAS_TABLERO + 1) - 1
		if i < 0:
			_pone(f[0], Life.time_text(Life.s.minutes))
			continue
		var v: Array = l[i] if i < l.size() else []
		var s := Aeropuerto.de(v[1]) if not v.is_empty() and v[1] != "" else {}
		_pone(f[0], Life.time_text(v[0]) if v else " ")
		_pone(f[1], (String(s.jp).trim_suffix("空港").trim_suffix("国際") if s else "ネオンシティ") if v else " ")
		_pone(f[2], AirRide.nombre(v[1]) if v else " ")
		_pone(f[3], v[2] if v else " ")
		if v: (f[3] as Label3D).modulate = Color(v[3])


func _pone(l: Label3D, t: String) -> void:
	if l.text != t: l.text = t

func _poste(a: Vector3, alto: float) -> void:
	_tube(a, a + Vector3.UP * alto, 0.035, 0.035, col(ACERO, 6), 7)
	_tube(a, a + Vector3.UP * 0.03, 0.17, 0.15, col("3a3f49", 1), 10, true)


func _salon() -> void:
	var bla := col(BLANCO, 1)
	var ace := col(ACERO, 6)
	var tin := col(TINTA, 1)
	var luz := col("fff1d8", 3)
	for k in 2:      # las dos islas de mostradores
		var u0 := -27.0 if k == 0 else 27.0
		_c(u0, 1.85, 62.9, 19.0, 3.4, 0.30, col(HINOKI, 14), true)
		_c(u0, 3.60, 62.75, 19.4, 0.14, 0.9, bla)
		_c(u0, 3.52, 62.55, 19.0, 0.03, 0.08, luz)
		_bola(Vector3(u0 - 7.4, 2.5, -62.72), Vector3(0.55, 0.55, 0.05), col("e02b33", 1), 20, 10)
		_words("赤い夜航空", Vector3(u0 - 4.2, 2.66, -62.70), 0.62, TINTA)
		_words("AKAI YORU AIR", Vector3(u0 - 4.2, 2.16, -62.70), 0.24, ROJO)
		for j in 3: _pantalla(Vector3(u0 + 1.4 + j * 3.1, 2.35, -62.68), 2.8, 1.45, 0.0, k * 3 + j)
		for j in 3: _pantalla(Vector3(u0 - 6.0 + j * 6.0, 2.0, -63.12), 4.6, 2.2, PI, k * 3 + j + 7)
		_c(u0, 3.36, 59.7, 18.4, 0.62, 0.16, tin)      # banda luminosa de arriba, colgada del techo
		_c(u0, 3.02, 59.7, 18.4, 0.04, 0.20, col("e02b33", 3))
		for s: float in [-1.0, 1.0]: _tube(Vector3(u0 + 7.6 * s, 3.6, -59.7), Vector3(u0 + 7.6 * s, _techo(59.7), -59.7), 0.025, 0.025, ace, 5)
		_words("%s   国内線 チェックイン   Mostrador %s" % [["A", "B"][k], ["A", "B"][k]], Vector3(u0, 3.37, -59.60), 0.34, "ffffff")
		for i in 5:
			var u := u0 - 7.0 + i * 3.5
			_libre("mostrador", Vector3(u - 1.15, 0.15, -59.28), 0.0, Vector3(1.25, 1.0, 1.0))
			_wall(Vector3(u - 0.47, 0.66, -59.55), Vector3(1.36, 1.02, 0.6))
			_c(u, 2.55, 59.9, 1.7, 0.42, 0.06, col("2f6fd0" if i < 3 else "c8242c", 3))
			_words(["受付", "Check-in", "受付", "手荷物", "Equipaje"][i], Vector3(u, 2.55, -59.86), 0.26, "ffffff")
			if i < 4:
				for v: float in [57.1, 58.5]: _poste(Vector3(u + 1.75, 0.15, -v), 0.95)
				_c(u + 1.75, 1.03, 57.8, 0.02, 0.06, 1.4, col(ROJO, 1))
		for i in 5:      # maquinas para hacerlo solo
			var u := (19.0 + i * 2.7) * (-1.0 if k == 0 else 1.0)
			_c(u, 0.68, 47.9, 0.56, 1.06, 0.36, bla, true)
			_box(Vector3(u, 1.42, -47.86), Vector3(0.62, 0.62, 0.07), tin)
			_cara(Vector3(u, 1.42, -47.90), 0.54, 0.52, PI, col("5fb2ea", 3))
			_cara(Vector3(u, 1.56, -47.905), 0.40, 0.07, PI, col("ffffff", 3))
			for q in 3: _cara(Vector3(u, 1.44 - q * 0.10, -47.905), 0.40, 0.06, PI, col("1f6fb8", 3))
			_c(u, 1.84, 47.9, 0.56, 0.18, 0.06, col("2f6fd0", 3))
			_c(u, 0.98, 48.12, 0.36, 0.05, 0.10, col("24262c", 1))
	# grullas de papel que dan vueltas sobre el hall
	var az := RandomNumberGenerator.new()
	az.seed = 77
	for i in 64:
		var f := i / 63.0
		var a := f * TAU * 2.6
		var r := lerpf(6.4, 2.2, f)
		var p := Vector3(cos(a) * r * 1.35, lerpf(7.4, 11.6, f) + az.randf_range(-0.2, 0.2), -54.4 + sin(a) * r * 0.62)
		p.y = minf(p.y, _techo(-p.z) - 1.2)
		var c := Color("f7f5ef").lerp(Color("d8262e"), clampf((f - 0.35) * 1.9 + az.randf_range(-0.25, 0.25), 0.0, 1.0))
		_grulla(p, az.randf_range(0.34, 0.50), -a + PI, c, az.randf_range(0.1, 0.55))
		_beam(p + Vector3.UP * 0.1, Vector3(p.x, _techo(-p.z), p.z), 0.008, col("dfe3e8", 1))
	# tablero de salidas, de los dos lados: los vuelos son los que se venden en el mostrador
	_c(0, 5.0, 64.0, 15.0, 4.0, 0.34, col("0e1218", 1))
	_c(0, 7.06, 64.0, 15.3, 0.12, 0.46, ace)
	_c(0, 2.94, 64.0, 15.3, 0.12, 0.46, ace)
	for s: float in [-1.0, 1.0]:
		_c(7.58 * s, 5.0, 64.0, 0.12, 4.2, 0.46, ace)
		for x: float in [3.0, 7.0]: _tube(Vector3(x * s, 7.1, -64.0), Vector3(x * s, _techo(64.0), -64.0), 0.05, 0.05, ace, 8)
	for lado: float in [1.0, -1.0]:
		var gira := 0.0 if lado > 0.0 else PI
		var en := func(x: float, y: float) -> Vector3: return Vector3(x * lado, y, -64.0 + 0.27 * lado)
		_c(0, 6.72, 64.0 - 0.2 * lado, 14.8, 0.5, 0.06, col("f0bd1c", 3))
		for i in FILAS_TABLERO: if i % 2 == 0: _c(0, 6.12 - i * 0.54, 64.0 - 0.175 * lado, 14.8, 0.50, 0.02, col("1b2230", 1))
		_words("出発  Salidas", en.call(-5.4, 6.72), 0.36, "15181f", gira)
		var hora := _rotulo(en.call(5.6, 6.72), 0.36, "15181f", gira)
		_tablero.append([hora])
		for i in FILAS_TABLERO:
			var y := 6.12 - i * 0.54
			_tablero.append([_rotulo(en.call(-6.2, y), 0.36, "ffd36b", gira), _rotulo(en.call(-2.6, y), 0.38, "f4f1ea", gira), _rotulo(en.call(1.7, y), 0.37, "c8d2e8", gira), _rotulo(en.call(5.3, y), 0.31, "8ff0a0", gira)])
	_escribe_tablero()
	# señales colgadas: amarillas las de embarque, como en los aeropuertos de alla
	for q: Array in [[-50.0, 66.6, "↑ 1  搭乗口  Embarque"], [50.0, 66.6, "↑ 3  搭乗口  Embarque"], [-58.0, 54.4, "← おみやげ・食事  Locales"], [57.0, 54.4, "手荷物・展望  Equipaje y terraza →"]]:
		_c(q[0], 4.4, q[1], 6.4, 0.72, 0.16, col("f0bd1c" if q[1] > 60.0 else TINTA, 3 if q[1] > 60.0 else 1))
		for s: float in [-1.0, 1.0]:
			_tube(Vector3(q[0] + 2.8 * s, 4.7, -q[1]), Vector3(q[0] + 2.8 * s, _techo(q[1]), -q[1]), 0.03, 0.03, ace, 5)
		for s: float in [0.0, PI]: _words(q[2] if s == 0.0 else String(q[2]).substr(2).trim_suffix("→"), Vector3(q[0], 4.4, -float(q[1]) + (0.09 if s == 0.0 else -0.09)), 0.34, TINTA if q[1] > 60.0 else "ffffff", s)
	# los jardines de adentro
	for q: Array in [[-44.0, 66.0], [44.0, 66.0], [-9.5, 48.4], [9.5, 48.4]]:
		_c(q[0], 0.40, q[1], 3.6, 0.5, 1.5, col("8e939b", 15), true)
		_c(q[0], 0.66, q[1], 3.3, 0.04, 1.2, col("e8e6de", 1))
		_niwaki(q[0] - 0.6, q[1], 0.66, 2.5, int(q[0] * 7.0))
		for k in 3: _bola(Vector3(q[0] + 0.5 + k * 0.42, 0.72, -q[1] + 0.2 - 0.25 * (k % 2)), Vector3(0.28 - k * 0.05, 0.20 - k * 0.04, 0.24), col("6f747c", 15), 8, 4)
		_wall(Vector3(q[0], 1.2, -q[1]), Vector3(3.4, 1.6, 1.3))


## La sala de espera y las tres puertas.
const ASIENTO := -PI * 0.5
func _embarque() -> void:
	var bla := col(BLANCO, 1)
	var ace := col(ACERO, 6)
	var tin := col(TINTA, 1)
	for u: float in [-33.0, -19.0, 19.0, 33.0]:
		for f in 2:
			var v := 72.6 + f * 2.7
			_wall(Vector3(u, 0.5, -v - 0.1), Vector3(6.6, 0.8, 0.7))
			for q in 3: _libre("asientos", Vector3(u - 2.25 + q * 2.25, 0.15, -v - 0.1), ASIENTO)
	for g in 3:
		var u: float = PUERTAS[g]
		_c(u, 2.99, 79.7, 7.2, 1.02, 0.28, tin)      # portal: cartel, hojas y marco
		_c(u - 2.7, 2.99, 79.55, 1.3, 1.02, 0.06, col("f0bd1c", 3))
		for s: float in [-1.0, 1.0]: _c(u + 3.5 * s, 1.5, 79.7, 0.22, 2.9, 0.34, bla, true)
		_words("%d" % (g + 1), Vector3(u - 2.7, 3.0, -79.50), 0.86, "15181f")
		_words("搭乗口", Vector3(u - 0.9, 3.0, -79.52), 0.42, "ffffff")
		_words("Puerta %d" % (g + 1), Vector3(u + 1.7, 3.0, -79.52), 0.34, "ffd36b")
		_c(u, 1.35, 79.95, 3.0, 2.4, 0.12, col("4a5568", 1))
		_c(u, 1.35, 79.87, 0.04, 2.3, 0.06, ace)
		for s: float in [-1.0, 1.0]:
			_c(u + 0.75 * s, 1.55, 79.88, 0.9, 1.3, 0.02, col("9fc4dc", 3))
			_c(u + 0.14 * s, 1.2, 79.86, 0.03, 0.5, 0.05, ace)
		_c(u + 2.3, 0.62, 78.0, 1.5, 0.94, 0.6, col("f0f0ee", 15), true)
		_c(u + 2.3, 1.13, 78.0, 1.62, 0.06, 0.72, col(HINOKI, 4))
		_c(u + 2.3, 0.80, 77.69, 1.5, 0.05, 0.02, col(ROJO, 1))
		_box(Vector3(u + 2.6, 1.38, -78.1), Vector3(0.5, 0.32, 0.03), tin, PI)
		_pantalla(Vector3(u + 5.6, 2.1, -79.6), 2.6, 1.6, 0.0, 20 + g)
		for s: float in [-1.0, 1.0]:
			for k in 3: _poste(Vector3(u + 1.2 * s, 0.15, -78.6 + k * 1.5), 0.95)
			_c(u + 1.2 * s, 1.03, 77.1, 0.02, 0.06, 3.0, col(ROJO, 1))
		_c(u - 1.9, 0.72, 78.4, 0.24, 1.14, 0.9, ace, true)      # el lector de pasajes
		_c(u - 1.9, 1.32, 78.1, 0.20, 0.05, 0.28, col("6fe08a", 3))


## Una fila de locales contra una pared: el frente con fondo (shib_front), su letrero y el marco. `gira` es hacia donde miran.
func _locales(u: float, y: float, v0: float, v1: float, alto: float, gira: float, rubros: Array) -> void:
	var n := rubros.size()
	var w := (v1 - v0) / n
	var s := signf(sin(gira))
	var b := Basis(Vector3.UP, gira)
	for i in n:
		var v := v0 + (i + 0.5) * w
		_frentes.append([Transform3D(b.scaled_local(Vector3(w - 0.5, alto - 0.75, 1.0)), Vector3(u, y, -v)), float(rubros[i]), float(hash([rubros[i], i]) % 1000) / 1000.0])
		_box(Vector3(u + 0.10 * s, y + alto - 0.37, -v), Vector3(0.22, 0.74, w - 0.5), col(["22262e", "efe9dc", "5a3a26"][i % 3], 1))
		_cara(Vector3(u + 0.23 * s, y + alto - 0.37, -v), minf(w - 0.7, 3.3), 0.62, gira, col("ffffff", 0), rubros[i])
		_c(u + 0.16 * s, y + alto - 0.79, v, 0.20, 0.04, w - 0.6, col("fff1d8", 3))
	for i in n + 1: _c(u + 0.12 * s, y + alto * 0.5, v0 + i * w, 0.44, alto, 0.5, col(HINOKI, 14))
	_wall(Vector3(u - 0.2 * s, y + alto * 0.5, -(v0 + v1) * 0.5), Vector3(0.5, alto, v1 - v0 + 0.5))

var _frentes: Array = []


func _interior() -> void:
	_salon()
	_embarque()
	var bla := col(BLANCO, 1)
	var ace := col(ACERO, 6)
	var tin := col(TINTA, 1)
	# la calle de los locales, contra la pared izquierda, en dos pisos
	_locales(-71.4, 0.15, 46.0, 79.0, 3.9, PI * 0.5, [0, 15, 14, 8, 20])
	_c(-71.9, 4.28, 62.3, 5.9, 0.40, 34.6, bla, true)
	_c(-69.0, 4.06, 62.3, 0.10, 0.06, 34.0, col("fff1d8", 3))
	_locales(-72.6, 4.48, 46.0, 79.0, 3.7, PI * 0.5, [1, 10, 26, 2, 21])
	_luna(Vector3(-69.1, 4.48, -45.0), Vector3(-69.1, 4.48, -79.6), 1.0)
	_c(-69.1, 5.52, 62.3, 0.08, 0.06, 34.6, ace)
	for v: float in [45.0, 79.6]: _c(-72.0, 5.0, v, 5.8, 1.1, 0.06, bla)
	_c(-73.7, 8.28, 62.3, 2.4, 0.24, 34.6, bla)
	_c(-73.2, 9.1, 62.3, 0.5, 1.5, 24.0, tin)
	_words("空港横丁", Vector3(-72.93, 9.12, -58.0), 1.15, "ffffff", PI * 0.5)
	_words("Paseo de compras y comidas", Vector3(-72.93, 9.12, -66.6), 0.5, "f0bd1c", PI * 0.5)
	for i in 11:      # faroles de papel a lo largo del balcon
		var p := Vector3(-68.7, 3.55, -47.0 - i * 3.1)
		_bola(p, Vector3(0.24, 0.32, 0.24), col("ffd9a0" if i % 2 else "ff8f78", 3), 10, 6)
		for s: float in [-1.0, 1.0]: _tube(p + Vector3.UP * (0.30 * s - 0.03), p + Vector3.UP * (0.30 * s + 0.03), 0.10, 0.10, tin, 8, true)
		_beam(p + Vector3.UP * 0.33, Vector3(p.x, 4.08, p.z), 0.015, tin)
	# quiosco, suelto en el medio
	_c(-63.0, 0.62, 59.6, 7.0, 0.94, 0.8, col(HINOKI, 14), true)
	_c(-63.0, 1.11, 59.55, 7.2, 0.05, 0.95, col("f0f0ee", 15))
	_c(-63.0, 1.7, 63.0, 7.4, 3.1, 0.4, col(HINOKI, 14), true)
	_c(-63.0, 3.42, 61.2, 8.2, 0.16, 4.6, bla)
	_c(-63.0, 3.33, 61.2, 7.6, 0.03, 0.12, col("fff1d8", 3))
	for s: float in [-1.0, 1.0]: _tube(Vector3(-63.0 + 3.8 * s, 0.1, -59.2), Vector3(-63.0 + 3.8 * s, 3.4, -59.2), 0.07, 0.07, bla, 8)
	_c(-63.0, 3.02, 59.1, 7.6, 0.66, 0.14, col(ROJO, 1))
	for s: float in [-1.0, 1.0]:
		for q in 5: _c(-63.0 + (2.0 + q * 0.34) * s, 2.48, 59.1, 0.32, 0.44, 0.02, col(ROJO if q % 2 == 0 else "efe9dc", 1))      # noren
	_words("売店  おみやげ", Vector3(-63.0, 3.10, -59.0), 0.40, "f8f4ea")
	_words("Quiosco y recuerdos", Vector3(-63.0, 2.79, -59.0), 0.17, "f8dcd8")
	_pantalla(Vector3(-63.0, 1.9, -63.24), 5.6, 2.3, PI, 31)
	var az := RandomNumberGenerator.new()
	az.seed = hash(sitio.id)
	for j in 4:
		_c(-63.0, 0.8 + j * 0.62, 62.6, 7.0, 0.04, 0.5, bla)
		_c(-63.0, 0.77 + j * 0.62, 62.36, 7.0, 0.02, 0.03, col("fff1d8", 3))
		var x := -66.3
		while x < -59.8:      # cajas y paquetes de distinto ancho, de a grupos
			var w := az.randf_range(0.16, 0.34)
			var h := az.randf_range(0.18, 0.44)
			var c: String = ["e85a4a", "f2c21a", "6fb0e0", "f4a8c0", "7cc08a", "f4f1ea", "8a5ac0", "e98a3a"][az.randi() % 8]
			for r in az.randi_range(1, 3):
				_c(x + w * 0.5, 0.82 + j * 0.62 + h * 0.5, 62.55, w - 0.02, h, 0.28, col(c, 1))
				_c(x + w * 0.5, 0.82 + j * 0.62 + h * 0.55, 62.405, w * 0.7, h * 0.35, 0.008, col("f8f4ea", 1))
				x += w
			x += 0.05
	for q in 9:
		_c(-66.0 + q * 0.75, 1.17, 59.5, 0.5, 0.07, 0.4, ace)
		for r in 3: _c(-66.15 + q * 0.75 + r * 0.15, 1.26, 59.5, 0.12, 0.12, 0.32, col(["f4f1ea", "e85a4a", "f4a8c0", "f2c21a"][(q + r) % 4], 1))
	for s: float in [-1.0, 1.0]:      # carritos encajados, cerca de las entradas
		for q in 7: _libre("carrito", Vector3((43.5 + q * 0.30) * s, 0.15, -46.3), PI * 0.5 * s)
		_wall(Vector3(44.4 * s, 0.6, -46.3), Vector3(2.9, 1.0, 0.7))
	# retiro de equipaje; las valijas las mueve TerminalMov
	_c(60.0, 0.40, 62.0, 11.0, 0.5, 5.0, ace, true)
	_c(60.0, 0.655, 62.0, 10.6, 0.02, 4.6, col("23262e", 1))
	_c(60.0, 0.78, 62.0, 6.6, 0.24, 1.9, bla)
	_c(60.0, 1.35, 62.0, 4.8, 0.95, 0.4, tin)
	for s: float in [1.0, -1.0]: _pantalla(Vector3(60.0, 1.40, -62.0 + 0.30 * s), 4.5, 0.78, 0.0 if s > 0.0 else PI, 41)
	_c(60.0, 3.3, 64.8, 6.4, 0.72, 0.16, tin)
	_cara(Vector3(57.3, 3.3, -64.70), 0.56, 0.56, 0.0, col("f0bd1c", 3))
	_words("手荷物受取  Equipaje", Vector3(60.4, 3.3, -64.70), 0.38, "f8f4ea")
	for s: float in [-1.0, 1.0]: _tube(Vector3(60.0 + 2.8 * s, 3.6, -64.8), Vector3(60.0 + 2.8 * s, _techo(64.8), -64.8), 0.03, 0.03, ace, 6)
	for q: Array in [[-20.6, 71.6, "e0a020"], [32.9, 71.5, "2f5fae"], [8.7, 57.4, "d87a9a"], [-26.9, 54.0, "3c6a4a"]]:      # las de la gente
		_c(q[0], 0.55, q[1], 0.44, 0.66, 0.26, col(q[2], 10))
		for s: float in [-0.13, 0.0, 0.13]: _c(q[0] + s, 0.55, q[1] - 0.135, 0.04, 0.60, 0.012, col(Color(q[2]).darkened(0.25).to_html(false), 1))
		for s: float in [-1.0, 1.0]:
			_c(q[0] + 0.10 * s, 1.0, q[1] + 0.1, 0.02, 0.28, 0.02, ace)
			for z: float in [-0.09, 0.09]: _c(q[0] + 0.17 * s, 0.19, q[1] + z, 0.05, 0.07, 0.07, tin)
		_c(q[0], 1.14, q[1] + 0.1, 0.24, 0.035, 0.035, tin)
	_pantalla(Vector3(74.66, 9.6, -58.0), 13.0, 5.0, -PI * 0.5, 4)
	_words("ようこそ 日本へ", Vector3(74.60, 11.3, -54.6), 0.75, "ffffff", -PI * 0.5)
	# el cafe de abajo del balcon
	_locales(73.9, 0.15, 68.4, 79.0, 3.4, -PI * 0.5, [2, 8])
	for v: float in [70.2, 73.0, 75.8]:
		_tube(Vector3(69.8, 0.15, -v), Vector3(69.8, 0.90, -v), 0.04, 0.04, ace, 7)
		_tube(Vector3(69.8, 0.88, -v), Vector3(69.8, 0.92, -v), 0.42, 0.42, col("f0f0ee", 15), 16, true)
		_wall(Vector3(69.8, 0.5, -v), Vector3(0.6, 0.8, 0.6))
		for s: float in [-1.0, 1.0]:
			_c(69.8, 0.60, v + 0.75 * s, 0.42, 0.05, 0.42, col(HINOKI, 4))
			_c(69.8, 0.90, v + 0.94 * s, 0.42, 0.40, 0.04, col(HINOKI, 4))
			for x: float in [-0.17, 0.17]: _c(69.8 + x, 0.37, v + 0.75 * s, 0.03, 0.44, 0.36, tin)


const CAPA := 1 << 9
var _lamparas: Array = []


func _luces() -> void:      ## de noche alumbran a la gente; de dia, apagadas
	for i in 5:
		var l := OmniLight3D.new()
		l.position = _here * Vector3(-56.0 + i * 28.0, 7.2, -62.0)
		l.omni_range = 25.0
		l.omni_attenuation = 0.7
		l.light_color = Color(1.0, 0.94, 0.84)
		l.light_specular = 0.1
		l.light_cull_mask = 0xFFFFF & ~CAPA
		l.visible = false
		add_child(l)
		_lamparas.append(l)


func _alumbra(noche: float, cerca: bool) -> void:
	for l: OmniLight3D in _lamparas:
		l.visible = cerca and noche > 0.05 and GraphicsSettings.level > 0
		l.light_energy = noche * 1.5


## Modelos libres aligerados (tools/pais/aeropuerto_piezas.py): mostradores, asientos, carritos, mangas y el tractor. Uno por dibujo, con el material de la terminal.
const MODELOS := "res://assets/pais/aeropuerto.glb"
static var _mallas := {}
var _libres := {}


func _libre(n: String, at: Vector3, gira := 0.0, escala := Vector3.ONE) -> void:
	if not _libres.has(n): _libres[n] = []
	_libres[n].append([at, gira, escala])


func _monta_libres(far: float, afuera: float) -> void:
	if _mallas.is_empty():
		var r := (load(MODELOS) as PackedScene).instantiate()
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false): _mallas[String(m.name)] = m.mesh
		r.free()
	for n: String in _libres:
		var l: Array = _libres[n]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _mallas[n]
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, l[i][1]).scaled_local(l[i][2]), l[i][0]))
			mm.set_instance_custom_data(i, Color(l[i][0].x, l[i][0].y, l[i][0].z, l[i][1]))
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = material_terminal()
		m.transform = _here
		m.layers = CAPA
		m.visibility_range_end = afuera if n in ["manga", "tractor", "carro"] else far
		add_child(m)
	_libres = {}


## Arma lo que juntaron las funciones de arriba con los materiales de la terminal.
func _monta(far: float) -> void:
	var n := _place(_here, far)
	if n:
		(n.mesh as ArrayMesh).surface_set_material(0, material_terminal())
		n.layers = CAPA      # la terminal trae su luz en el sombreador: las lamparas son para la gente
	if _frentes.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = ShibKit.front_mesh()
	mm.instance_count = _frentes.size()
	for i in _frentes.size():
		mm.set_instance_transform(i, _frentes[i][0])
		mm.set_instance_color(i, Color(0.9, 0.86, 0.78))
		mm.set_instance_custom_data(i, Color(_frentes[i][1], 1.0, _frentes[i][2], 0.0))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.transform = _here
	m.visibility_range_end = far
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_frentes = []

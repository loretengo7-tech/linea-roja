class_name Aeropuerto
extends PaisSitio
## Un aeropuerto del pais: vereda y calle de acceso, terminal que se recorre, mangas con aviones, terraza para mirar, torre, hangares y la pista
## con aviones que salen y llegan. En el marco del sitio: `u` hacia la derecha y `v` hacia adentro (en la pieza, x = u y z = -v).

const LEJOS_AIRE := 1500.0
const PISTA_V := 235.0
const LARGO := 310.0             ## media pista
const PUERTAS := [-50.0, 0.0, 50.0]
const TERRAZA := Vector2(92.0, 70.0)

var _avion: Node3D               ## el que sale o llega
var _ruido: AudioStreamPlayer3D
var _pasa := Doppler.new()
var _ciclo := 0.0
var _gente: Array = []
var _vidrio: MeshBuffer


static func es(s: Dictionary) -> bool: return s.hitos[0][0] == "aeropuerto"
static func lista() -> Array: return Pais.sitios.filter(es)


static func de(id: String) -> Dictionary:
	for s: Dictionary in Pais.sitios:
		if s.id == id:
			return s
	return {}


## Marco: x a la derecha, z hacia la ruta, el piso en y = 0.
static func marco(s: Dictionary) -> Transform3D:
	var z := Vector3(-float(s.f[0]), 0, -float(s.f[1])).normalized()
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(s.o[0], s.o[1], s.o[2]))


## Donde se espera la salida y donde se baja al llegar.
static func embarque(s: Dictionary) -> Vector3: return marco(s) * Vector3(0, 0.3, -76.4)
static func llegada(s: Dictionary) -> Vector3: return marco(s) * Vector3(4.0, 0.35, -70.5)


static func puntos_aire(s: Dictionary) -> Array:
	var m := marco(s)
	return [[m * Vector3(-27, 1.2, -56.2), "Comprar un pasaje de avión", "vuelos", {"a": s.id}, 4.2], [m * Vector3(27, 1.2, -56.2), "Comprar un pasaje de avión", "vuelos", {"a": s.id}, 4.2],
		[m * Vector3(TERRAZA.x, 5.4, -TERRAZA.y - 11.0), "Mirar por el telescopio", "scope", {"yaw": m.basis.get_euler().y, "a": s.id}, 2.0], [m * Vector3(TERRAZA.x - 6.0, 5.4, -TERRAZA.y - 10.5), "Foto con los aviones", "mark_photo", {"n": "los aviones", "a": s.id}, 2.4],
		[m * Vector3(-63.0, 1.2, -58.4), "Comprar algo en el quiosco", "vend_jp", {"k": 0, "a": s.id}, 2.6]]


func armar(air: Pausa = null) -> void:
	ward = SitioWard.new(sitio)
	name = "Sitio_" + String(sitio.id)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_here = marco(sitio)
	for f: Callable in [_suelos, _pista, _terminal, _interior, _balcon, _control, _mangas, _terraza, _torre_control, _hangares, _cercos]:
		if air and air.corto(): await air.sigue
		_b = MeshBuffer.new()
		_solid = []
		_vidrio = MeshBuffer.new()
		f.call()
		_place(_here, LEJOS_AIRE if f not in [_interior, _balcon, _control] else 260.0)
		if not _vidrio.empty():
			var n := MeshInstance3D.new()
			n.mesh = Models.mesh_from({WorldMaterials.get_role("glass"): _vidrio})
			n.transform = _here
			n.visibility_range_end = 420.0
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
	for h: Array in sitio.hitos:
		if h[0] == "cartel_sitio":
			_one(h)
	_here = marco(sitio)
	if air and air.corto(): await air.sigue
	for i in 3:
		var p := Models.avion(["cuerpo", "alas", "tren"])
		p.transform = _here * Transform3D(Basis(Vector3.UP, PI), Vector3(PUERTAS[i], 0.08, -117))
		p.visibility_range_end = LEJOS_AIRE
		add_child(p)
		_caja_solida(p.transform * Transform3D(Basis.IDENTITY, Vector3(0, 4.6, 0)), Vector3(5.6, 5.6, 46))
		_caja_solida(p.transform * Transform3D(Basis.IDENTITY, Vector3(0, 4.0, 1.0)), Vector3(44, 0.8, 7))
	_avion = Models.avion(["cuerpo", "alas", "tren"])
	_avion.visible = false
	add_child(_avion)
	_ruido = AudioStreamPlayer3D.new()
	_ruido.stream = AudioManager.sound("avion", true)
	_ruido.bus = "Ambient"
	_ruido.unit_size = 40.0
	_ruido.max_distance = 900.0
	_avion.add_child(_ruido)
	_ciclo = randf() * 60.0
	var mov := TerminalMov.new()
	add_child(mov)
	mov.armar(_pieza(_un_escalon), _pieza(_una_valija), _here)
	_sendas()
	listo = true


func _caja_solida(t: Transform3D, s: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = s
	b.add_child(c)
	b.transform = t
	add_child(b)


# ---------------------------------------------------------------- aviones que se mueven

const VUELTA := 95.0
static var pista_ocupada := false
const SUBE := 0.85               ## empuje al trepar y altura al llegar: con menos, en Fukuoka el ala tocaba una ladera
const BAJA := 3.5

## Lo menos que le sobra a un avion sobre el terreno al pasar por esa punta de la pista (`lado` 1 = hacia +u). Negativo = hay un cerro.
static func despeje(m: Transform3D, lado: float) -> float:
	var peor := 99.0
	for x in range(360, 1300, 20):
		for w: float in [-26.0, 0.0, 26.0]:
			var q := m * Vector3(x * lado, 0, -PISTA_V + w)
			if ShibuyaPlan.here(q): peor = minf(peor, m.origin.y + (x - 285.0) * 0.12 - maxf(Pais.height(q.x, q.z), 0.0))
	return peor


var _lados := Vector2.ZERO       ## hacia donde despega y desde donde llega: el lado sin cerros


static func lados(m: Transform3D) -> Vector2:
	var mas := despeje(m, 1.0)
	var menos := despeje(m, -1.0)
	return Vector2(-1.0 if mas < 5.0 and menos > mas else 1.0, 1.0 if menos < 5.0 and mas > menos else -1.0)


## Donde esta el avion a los `t` segundos de la vuelta, respecto del aeropuerto: hasta los 34 sale, desde los 50 llega.
static func vuelo_de_tierra(t: float, por: Vector2) -> Transform3D:
	var gira := (por.x if t < 34.0 else -por.y) < 0.0
	var x := -LARGO + 30.0
	var y := 0.0
	var cab := 0.0
	if t < 34.0:
		var k := maxf(t - 4.0, 0.0)
		x += 1.9 * k * k
		var a := maxf(k - 15.0, 0.0)
		y = SUBE * a * a
		cab = smoothstep(13.5, 17.0, k) * 0.20
	else:
		var k := t - 50.0
		var fr := 13.0      # toca la pista a los 13 segundos y frena
		if k < fr:
			x = -LARGO + 70.0 - (fr - k) * 62.0
			y = pow(fr - k, 1.35) * BAJA
			cab = 0.07
		else:
			var q := minf(k - fr, 12.0)
			x = -LARGO + 70.0 + 62.0 * q - 2.45 * q * q
			cab = 0.07 * (1.0 - smoothstep(0.0, 1.6, q))
	return Transform3D(Basis(Vector3.UP, PI * 0.5 if gira else -PI * 0.5) * Basis(Vector3.RIGHT, cab), Vector3(-x if gira else x, y + 0.10, -PISTA_V))


func _process(dt: float) -> void:
	super(dt)
	if not listo:
		return
	_ciclo = _ciclo + dt if not pista_ocupada else 40.0      # mientras sale o llega el avion del jugador, este espera
	var c := get_viewport().get_camera_3d()
	var d := c.global_position.distance_to(_here * Vector3(0, 0, -120)) if c else 0.0
	var t := fmod(_ciclo, VUELTA)
	var sale := t < 34.0
	var llega := t > 50.0 and t < 84.0
	_avion.visible = (sale or llega) and d < 1700.0
	if _avion.visible:
		if _lados == Vector2.ZERO: _lados = lados(_here)
		_avion.global_transform = _here * vuelo_de_tierra(t, _lados)
		if not _ruido.playing:
			_ruido.play()
		if c: _ruido.pitch_scale = _pasa.tono(c.global_position.distance_to(_avion.global_position), dt)
		_ruido.volume_db = lerpf(-20.0, 4.0, clampf((t / 8.0) if sale else 1.0 - (t - 74.0) / 10.0, 0.0, 1.0))
	elif _ruido.playing:
		_ruido.stop()
	_tab_t -= dt
	if _tab_t <= 0.0:
		_tab_t = 1.5
		if d < 260.0: _escribe_tablero()
	_poblar(c)


## Gente de la terminal: se suma de a uno cuando estoy cerca.
const LUGARES := [[-30.5, -61.2, 0.0, "idle"], [-23.5, -61.2, 0.0, "idle"], [30.5, -61.2, 0.0, "idle"], [-63.0, -61.4, 0.0, "idle"], [15.5, -67.4, 0.0, "idle"], [62.0, -58.5, PI, "phone_text"], [-15.5, -67.4, 0.0, "idle"], [56.5, -58.6, PI, "idle"], [1.8, -78.3, 0.0, "idle"], [-26.0, -54.4, PI, "idle"], [-20.0, -73.0, PI, "sit"], [-18.2, -73.0, PI, "sit"], [18.5, -73.0, PI, "sit"],
	[32.0, -73.0, PI, "sit"], [8.0, -57.0, 2.7, "phone_text"], [-6.0, -78.0, PI, "idle"]]

func _poblar(c: Camera3D) -> void:
	var cerca := c != null and c.global_position.distance_to(_here * Vector3(0, 2, -62)) < 85.0
	if not cerca:
		if not _gente.is_empty() and (c == null or c.global_position.distance_to(_here * Vector3(0, 2, -62)) > 130.0):
			for h: Human in _gente:
				h.queue_free()
			_gente.clear()
		return
	if Engine.get_process_frames() % 5 == 0:      # donde se actua una escena no queda nadie parado en el medio
		for h: Human in _gente:
			h.visible = h.global_position.distance_to(ShibFolk.corte) > 7.0
	if _gente.size() < LUGARES.size() - (3 - GraphicsSettings.level) * 3 and Engine.get_process_frames() % 6 == 0:
		var e: Array = LUGARES[_gente.size()]
		var r := RandomNumberGenerator.new()
		r.seed = hash([sitio.id, _gente.size()])
		var h := Human.create(Look.random_look(r), true)
		add_child(h)
		var asiento: float = 0.0 if e[3] != "sit" else SENTADO
		h.global_transform = _here * Transform3D(Basis(Vector3.UP, float(e[2]) + PI), Vector3(e[0], 0.15 + asiento, e[1]))
		h.play(e[3] if h.knows(e[3]) else "idle")
		_gente.append(h)

const SENTADO := 0.0


func _sendas() -> void:
	var linea := func(l: Array) -> void:
		var o := PackedVector3Array()
		for i in l.size() - 1:
			var a := Vector3(l[i].x, 0.16, -l[i].y)
			var b := Vector3(l[i + 1].x, 0.16, -l[i + 1].y)
			var n := maxi(1, int(a.distance_to(b)))
			for k in n:
				o.append(_here * a.lerp(b, float(k) / n))
		sendas.append(o)
	linea.call([Vector2(-66, 40), Vector2(66, 40)])
	linea.call([Vector2(0, 40), Vector2(0, 52), Vector2(14, 63.6), Vector2(14, 68.6), Vector2(20, 68.8), Vector2(40, 66.5)])
	linea.call([Vector2(-37.5, 40), Vector2(-37.5, 52), Vector2(-12, 53), Vector2(0, 52)])
	linea.call([Vector2(37.5, 40), Vector2(37.5, 52), Vector2(12, 53)])
	# adentro: del hall a los mostradores, por los costados a las tres puertas, y de la cinta de valijas a la calle
	linea.call([Vector2(-37.5, 52), Vector2(-27, 56), Vector2(-14, 56), Vector2(-12, 53)])
	linea.call([Vector2(37.5, 52), Vector2(27, 56), Vector2(14, 56), Vector2(12, 53)])
	linea.call([Vector2(-14, 56), Vector2(-14, 68.4), Vector2(-9, 69.5), Vector2(0, 69.5), Vector2(9, 69.5), Vector2(14, 68.6)])
	linea.call([Vector2(-14, 68.4), Vector2(-20, 69.0), Vector2(-26, 67.2), Vector2(-40, 67.2), Vector2(-50, 74), Vector2(-50, 76)])
	linea.call([Vector2(40, 66.5), Vector2(40, 69.0), Vector2(50, 74), Vector2(50, 76)])
	linea.call([Vector2(0, 69.5), Vector2(0, 76)])
	linea.call([Vector2(37.5, 52), Vector2(50, 57), Vector2(60, 58)])
	linea.call([Vector2(-37.5, 52), Vector2(-50, 56), Vector2(-62, 57.5)])


# ---------------------------------------------------------------- piezas

func _c(u: float, y: float, v: float, su: float, sy: float, sv: float, c: Color, duro := false) -> void:
	_box(Vector3(u, y, -v), Vector3(su, sy, sv), c)
	if duro:
		_wall(Vector3(u, y, -v), Vector3(su, sy, sv))


## Losa apoyada en el terreno, con `y` como altura de su cara de arriba.
func _losa(u0: float, u1: float, v0: float, v1: float, y: float, c: Color) -> void: _c((u0 + u1) * 0.5, y - 0.3, (v0 + v1) * 0.5, u1 - u0, 0.6, v1 - v0, c, true)


func _raya(u: float, v: float, su: float, sv: float, c: Color, y := 0.10) -> void: _c(u, y + 0.005, v, su, 0.02, sv, c)


func _suelos() -> void:
	var asf := col("50535c", 1)
	var bla := col("eceae2", 1)
	_losa(-74, 74, 4, 34, 0.08, asf)
	_losa(-78, 78, 34, 44, 0.15, col("c9c4ba", 5))
	for i in 24:      # cordon amarillo y rayas de la parada
		_raya(-69.0 + i * 6.0, 33.4, 3.2, 0.25, col("f2c21a", 1), 0.09)
	for i in 9:      # cebra hasta la puerta
		_raya(-3.6 + i * 0.9, 24.0, 0.45, 18.0, bla, 0.09)
	for s: float in [-1.0, 1.0]:
		for i in 14:
			_raya((14.0 + i * 3.2) * s, 12.0, 0.14, 5.2, bla, 0.09)
			if i < 13:
				_raya((15.6 + i * 3.2) * s, 9.0, 1.7, 0.14, col("5b8fd6" if i < 2 else "eceae2", 1), 0.09)
	_losa(-160, 160, 84, 152, 0.08, col("a9aab0", 1))
	for i in 17:
		_raya(-160.0 + i * 20.0, 118.0, 0.10, 68.0, col("8e9098", 1), 0.081)
	for i in 4:
		_raya(0, 90.0 + i * 18.0, 320.0, 0.10, col("8e9098", 1), 0.081)
	var am := col("f2b91a", 1)
	for u: float in PUERTAS:
		_raya(u, 122.0, 0.30, 60.0, am, 0.085)
		for s: float in [-1.0, 1.0]:
			_raya(u + 24.6 * s, 118.0, 0.2, 58.0, col("d8463a", 1), 0.085)
	_raya(0, 149.5, 316.0, 0.4, am, 0.085)
	for u: float in [-240.0, 0.0, 240.0]:      # calles de rodaje hasta la pista
		_losa(u - 11, u + 11, 196 if absf(u) > 160.0 else 152, 214, 0.08, asf)
		_raya(u, 185.0 if absf(u) < 160.0 else 205.0, 0.35, 60.0 if absf(u) < 160.0 else 18.0, am, 0.085)
		for k in 6:
			_raya(u - 9.0 + k * 3.6, 211.0, 2.2, 0.5, am, 0.085)
	_losa(-300, 300, 174, 196, 0.079, asf)
	_raya(0, 185.0, 596.0, 0.35, am, 0.085)
	for i in 41:      # luces azules del rodaje
		for v: float in [173.0, 197.0]:
			_c(-300.0 + i * 15.0, 0.22, v, 0.22, 0.3, 0.22, col("5a8cff", 3))


func _pista() -> void:
	var bla := col("f2f0ea", 1)
	_losa(-LARGO - 12, LARGO + 12, PISTA_V - 22, PISTA_V + 22, 0.10, col("42454e", 1))
	for s: float in [-1.0, 1.0]:
		_raya(0, PISTA_V + 20.6 * s, LARGO * 2.0, 0.8, bla, 0.105)
		for i in 12:      # umbral
			_raya((LARGO - 18.0) * s, PISTA_V - 17.6 + i * 3.2, 26.0, 1.7, bla, 0.105)
		for k: float in [-1.0, 1.0]:      # zona de toque
			_raya((LARGO - 150.0) * s, PISTA_V + 7.0 * k, 36.0, 4.0, bla, 0.105)
			_raya((LARGO - 100.0) * s, PISTA_V + 6.0 * k, 20.0, 2.2, bla, 0.105)
		_numero("16" if s < 0.0 else "34", Vector2((LARGO - 54.0) * s, PISTA_V), s)
		for i in 9:      # luces de aproximacion
			for k in 3:
				_c((LARGO + 22.0 + i * 9.0) * s, 0.5, PISTA_V - 3.0 + k * 3.0, 0.3, 1.0, 0.3, col("fff2cf", 3))
		for k in 4:      # PAPI: dos blancas y dos rojas
			_c((LARGO - 130.0) * s, 0.5, PISTA_V - 32.0 - k * 4.0, 1.0, 0.7, 1.4, col("fff2cf" if k < 2 else "ff4a3a", 3))
	for i in 13:
		_raya(-216.0 + i * 36.0, PISTA_V, 20.0, 0.7, bla, 0.105)
	for i in 32:
		for s: float in [-1.0, 1.0]:
			_c(-LARGO + i * 20.0, 0.25, PISTA_V + 22.8 * s, 0.28, 0.4, 0.28, col("fff2cf", 3))
	# manga de viento
	_tube(Vector3(150, -0.2, -204), Vector3(150, 6.0, -204), 0.09, 0.07, col("e8e6e0", 1), 8)
	for k in 5:
		_tube(Vector3(150.0 + k * 0.7, 6.0 - k * 0.05, -204), Vector3(150.7 + k * 0.7, 5.95 - k * 0.05, -204), 0.42 - k * 0.05, 0.37 - k * 0.05, col("e8502a" if k % 2 == 0 else "f4f1ea", 1), 10)


const SEG := {"1": [2, 5], "3": [0, 2, 3, 5, 6], "4": [1, 2, 3, 5], "6": [0, 1, 3, 4, 5, 6]}

func _numero(t: String, p: Vector2, s: float) -> void:      ## se lee llegando a la pista
	for i in t.length():
		var o := (i - 0.5) * 7.4
		for g: int in SEG[t[i]]:
			var e: Array = [[0.0, 6.0, 4.4, 1.2], [-1.9, 3.0, 1.2, 6.6], [1.9, 3.0, 1.2, 6.6], [0.0, 0.0, 4.4, 1.2], [-1.9, -3.0, 1.2, 6.6], [1.9, -3.0, 1.2, 6.6], [0.0, -6.0, 4.4, 1.2]][g]
			_raya(p.x - float(e[1]) * s, p.y - (o + float(e[0])) * s, e[3], e[2], col("f2f0ea", 1), 0.105)


## Techo en onda: sube del frente al medio y baja hacia la pista.
static func _techo(v: float) -> float:
	var t := clampf((v - 37.0) / 50.0, 0.0, 1.0)
	return 8.6 + 4.6 * sin(t * PI * 0.92 + 0.12)


func _terminal() -> void:
	var bla := col("f4f1ea", 1)
	var mad := col("b98a5a", 4)
	var gris := col("dfe2e6", 1)
	_losa(-75, 75, 44, 80.6, 0.15, col("e9e4da", 5))
	for i in 15:      # juntas del piso y franja guia amarilla para ciegos
		_raya(-70.0 + i * 10.0, 62.0, 0.07, 36.0, col("cfc8ba", 1), 0.147)
	_raya(0, 53.0, 148.0, 0.5, col("f2c21a", 1), 0.149)
	_raya(0, 47.6, 0.5, 11.0, col("f2c21a", 1), 0.149)
	# el techo, de chapa clara arriba y listones de madera abajo
	var n := 20
	for i in n:
		var a := 37.0 + 50.0 * i / n
		var b := 37.0 + 50.0 * (i + 1) / n
		var ya := _techo(a)
		var yb := _techo(b)
		_b.quad_pts(Vector3(-79, ya + 0.5, -a), Vector3(79, ya + 0.5, -a), Vector3(79, yb + 0.5, -b), Vector3(-79, yb + 0.5, -b), Vector2(158, 2.5), bla)
		_b.quad_pts(Vector3(79, ya, -a), Vector3(-79, ya, -a), Vector3(-79, yb, -b), Vector3(79, yb, -b), Vector2(158, 2.5), mad)
		for s: float in [-1.0, 1.0]:
			var q := [Vector3(79.0 * s, ya, -a), Vector3(79.0 * s, yb, -b), Vector3(79.0 * s, yb + 0.5, -b), Vector3(79.0 * s, ya + 0.5, -a)]
			_b.quad_pts(q[0] if s > 0.0 else q[1], q[1] if s > 0.0 else q[0], q[2] if s > 0.0 else q[3], q[3] if s > 0.0 else q[2], Vector2.ONE, gris)
	_wall(Vector3(0, 12.0, -62), Vector3(158, 1.0, 40))
	for v: float in [37.0, 87.0]:
		_c(0, _techo(v) + 0.25, v, 158, 0.62, 0.16, col("c8242c", 1))      # el hilo rojo recorre los dos aleros
	for i in 13:
		var u := -75.0 + i * 12.5
		for v: float in [44.0, 80.4]:
			_tube(Vector3(u, 0.1, -v), Vector3(u, _techo(v) + 0.1, -v), 0.24, 0.20, bla, 10)
		if i % 2 == 1 and i != 0:      # arboles de madera que sostienen el techo
			for v: float in [57.0, 70.0]:
				if absf(u) < 70.0:
					var h := 4.6
					_tube(Vector3(u, 0.1, -v), Vector3(u, h, -v), 0.38, 0.30, mad, 10)
					_wall(Vector3(u, 2.4, -v), Vector3(0.7, 4.8, 0.7))
					for k in 6:
						var a := k * TAU / 6.0
						var e := Vector3(u + cos(a) * 4.4, 0, -v + sin(a) * 4.4)
						e.y = _techo(-e.z) + 0.1
						_beam(Vector3(u, h - 0.1, -v), e, 0.24, mad)
	# vidrios: el frente con tres entradas y el fondo que da a los aviones
	for i in 12:
		var u := -75.0 + (i + 0.5) * 12.5
		for v: float in [44.0, 80.4]:
			var top := _techo(v)
			var puerta := v < 60.0 and i in [2, 3, 5, 6, 8, 9]      # las tres entradas, de 6 m, quedan entre dos paños
			var a := u - 6.25
			var b := u + 6.25
			if puerta:
				if i in [2, 5, 8]: b = u + 6.25 - 3.4
				else: a = u - 6.25 + 3.4
			_vidrio.box(Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, 0.15 + 1.7, -v)), Vector3(b - a, 3.4, 0.05), Color.WHITE, true)
			_wall(Vector3((a + b) * 0.5, 2.0, -v), Vector3(b - a, 4.0, 0.2))
			_vidrio.box(Transform3D(Basis.IDENTITY, Vector3(u, 3.7 + (top - 3.7) * 0.5, -v)), Vector3(12.5, top - 3.7, 0.05), Color.WHITE, true)
			_c(u, 3.62, v, 12.5, 0.18, 0.2, gris)
			_c(u, 6.4, v, 12.5, 0.10, 0.14, gris)
			for k in 4:
				if not puerta or (k < 2) == (i in [2, 5, 8]):
					_c(u - 4.7 + k * 3.12, 1.9, v, 0.09, 3.5, 0.12, gris)
				_c(u - 4.7 + k * 3.12, (3.7 + top) * 0.5, v, 0.09, top - 3.7, 0.12, gris)
	for k in 3:      # marquesinas de las entradas
		var u := (k - 1) * 37.5
		_c(u, 3.75, 41.4, 9.0, 0.22, 5.4, col("c8242c", 1))
		_c(u, 3.62, 41.4, 7.0, 0.05, 0.4, col("fff2cf", 3))
		_words(["国内線 到着", "出発ロビー", "国内線 出発"][k], Vector3(u, 4.25, -38.6), 0.62, "f8f4ea")
		_c(u, 4.25, 38.75, 5.2, 0.9, 0.16, col("1f2b4a", 1))
	_c(-75.0, 5.0, 62.2, 0.4, 10.0, 36.6, bla, true)      # muros de los costados; el derecho tiene el paso a la terraza
	_c(-75.25, 6.4, 62.2, 0.1, 1.2, 30.0, col("c8242c", 1))
	for r: Array in [[43.9, 70.5, 0.0, 10.0], [73.5, 80.5, 0.0, 10.0], [70.5, 73.5, 0.0, 4.15], [70.5, 73.5, 6.9, 10.0]]:
		_c(75.0, (r[2] + r[3]) * 0.5, (r[0] + r[1]) * 0.5, 0.4, r[3] - r[2], r[1] - r[0], bla, true)
	for s: float in [-1.0, 1.0]:      # del muro al techo quedaba una cuña abierta por la que se veia el cielo
		for i in 12:
			var va := 43.9 + 36.6 * i / 12.0
			var alto := maxf(_techo(va), _techo(va + 3.05)) + 0.2
			_c(75.0 * s, (9.9 + alto) * 0.5, va + 1.525, 0.4, alto - 9.9, 3.05, bla)
	_c(75.25, 6.4, 58.6, 0.1, 1.2, 22.8, col("c8242c", 1))
	_c(75.25, 6.4, 75.5, 0.1, 1.2, 3.0, col("c8242c", 1))
	# el nombre, grande, sobre el alero
	_letras(sitio.jp, Vector3(0, _techo(38.0) + 2.6, -39.0), 3.6)
	_letras(NOMBRE.get(sitio.id, "AIRPORT"), Vector3(0, _techo(38.0) + 0.95 + 0.25, -38.2), 0.9)
	for i in 6:
		_beam(Vector3(-15.0 + i * 6.0, _techo(39.0) + 0.4, -39.6), Vector3(-15.0 + i * 6.0, _techo(38.0) + 4.0, -39.3), 0.14, gris)

const NOMBRE := {"haneda": "HANEDA AIRPORT", "kansai": "KANSAI INTERNATIONAL AIRPORT", "chitose": "NEW CHITOSE AIRPORT", "fukuokaap": "FUKUOKA AIRPORT", "sendai": "SENDAI AIRPORT"}


func _letras(s: String, at: Vector3, size: float) -> void:
	_words(s, at, size, "d8262e")
	(get_child(get_child_count() - 1) as Label3D).visibility_range_end = 700.0


const FILAS_TABLERO := 6
var _tablero: Array = []         ## por fila: hora, destino en japones, en español y estado; las dos caras seguidas
var _tab_t := 0.0


func _rotulo(at: Vector3, size: float, c: String, yaw: float) -> Label3D:
	_words(" ", at, size, c, yaw)
	return get_child(get_child_count() - 1)


## Los proximos vuelos de este aeropuerto: [minuto, id, estado, color], por hora.
static func proximos(id: String, ahora: float, cuantos := FILAS_TABLERO) -> Array:
	var r: Array = []
	for a: String in [""] + lista().map(func(s: Dictionary) -> String: return s.id):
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
		var s := de(v[1]) if not v.is_empty() and v[1] != "" else {}
		_pone(f[0], Life.time_text(v[0]) if v else " ")
		_pone(f[1], (String(s.jp).trim_suffix("空港").trim_suffix("国際") if s else "ネオンシティ") if v else " ")
		_pone(f[2], AirRide.nombre(v[1]) if v else " ")
		_pone(f[3], v[2] if v else " ")
		if v: (f[3] as Label3D).modulate = Color(v[3])


func _pone(l: Label3D, t: String) -> void:
	if l.text != t: l.text = t


## La multitud de la terminal: valijas, y adentro no llueve.
func pasajeros(f: ShibFolk) -> void:
	f.cap = [10, 20, 34, 48][GraphicsSettings.level]
	f.marco = marco(sitio).affine_inverse()
	f.techado = Rect2(-79, -87, 158, 50)
	f.con_valijas()


func _interior() -> void:
	var bla := col("f4f1ea", 1)
	var azul := col("1f2b4a", 1)
	var rojo := col("c8242c", 1)
	var luz := col("fff2dc", 3)
	for u: float in [-60.0, -36.0, -12.0, 12.0, 36.0, 60.0]:      # luces colgadas en linea
		_c(u, 7.6, 62.0, 0.22, 0.12, 26.0, luz)
	for k in 2:      # dos islas de mostradores
		var u0 := -27.0 if k == 0 else 27.0
		_c(u0, 3.55, 60.0, 17.0, 0.9, 0.3, azul)
		_words("赤い夜航空  %s" % ["A", "B"][k], Vector3(u0, 3.62, -59.8), 0.5, "f8f4ea")
		_words("Akai Yoru Air · Mostrador %s" % ["A", "B"][k], Vector3(u0, 3.26, -59.8), 0.2, "f0c8c0")
		for s: float in [-1.0, 1.0]:
			_tube(Vector3(u0 + 8.2 * s, 0.1, -60), Vector3(u0 + 8.2 * s, 3.2, -60), 0.09, 0.09, bla, 8)
		for i in 5:
			var u := u0 - 7.0 + i * 3.5
			_c(u, 0.72, 59.6, 2.3, 1.14, 0.7, bla, true)
			_c(u, 1.31, 59.55, 2.4, 0.06, 0.85, col("b98a5a", 4))
			_c(u, 0.72, 59.23, 2.3, 0.18, 0.04, rojo)
			_c(u - 0.6, 1.58, 59.7, 0.5, 0.36, 0.05, col("23262e", 1))
			_c(u + 1.72, 0.32, 59.8, 1.0, 0.34, 1.5, col("6d7078", 6))      # balanza de valijas
			_c(u, 2.55, 60.0, 2.2, 0.5, 0.1, col("ffffff", 11) if false else col("3d6fd0", 3))
			_words(["受付", "Check-in"][i % 2], Vector3(u, 2.55, -59.9), 0.26, "ffffff")
	# tablero de salidas, de los dos lados: los vuelos son los que se venden en el mostrador
	_c(0, 5.0, 64.0, 15.0, 4.0, 0.35, col("15181f", 1))
	for lado: float in [1.0, -1.0]:
		var gira := 0.0 if lado > 0.0 else PI
		var en := func(x: float, y: float) -> Vector3: return Vector3(x * lado, y, -64.0 + 0.27 * lado)
		_c(0, 6.72, 64.0 - 0.2 * lado, 14.8, 0.5, 0.06, col("e8b21c", 1))
		_words("出発  Salidas", en.call(-5.4, 6.72), 0.36, "15181f", gira)
		var hora := _rotulo(en.call(5.6, 6.72), 0.36, "15181f", gira)
		_tablero.append([hora])
		for i in FILAS_TABLERO:
			var y := 6.12 - i * 0.54
			_tablero.append([_rotulo(en.call(-6.2, y), 0.36, "ffd36b", gira), _rotulo(en.call(-2.6, y), 0.38, "f4f1ea", gira), _rotulo(en.call(1.7, y), 0.37, "c8d2e8", gira), _rotulo(en.call(5.3, y), 0.31, "8ff0a0", gira)])
	_escribe_tablero()
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(7.0 * s, 0.1, -64.0), Vector3(7.0 * s, 9.5, -64.0), 0.12, 0.12, bla, 8)
	# asientos frente al ventanal
	for u: float in [-33.0, -19.0, 19.0, 33.0]:
		for f in 2:
			_c(u, 0.36, 72.6 + f * 2.7, 6.6, 0.08, 0.1, col("8a8e98", 6))
			_wall(Vector3(u, 0.5, -72.7 - f * 2.7), Vector3(6.6, 0.8, 0.7))
			for q in 6:
				_c(u - 2.75 + q * 1.1, 0.52, 72.75 + f * 2.7, 0.95, 0.1, 0.62, azul if q != 5 else rojo)
				_c(u - 2.75 + q * 1.1, 0.86, 72.4 + f * 2.7, 0.95, 0.66, 0.08, azul if q != 5 else rojo)
			for s: float in [-1.0, 1.0]:
				_c(u + 2.6 * s, 0.26, 72.6 + f * 2.7, 0.08, 0.3, 0.6, col("8a8e98", 6))
	# puertas de embarque
	for g in 3:
		var u: float = PUERTAS[g]
		_c(u, 3.0, 79.7, 7.0, 1.0, 0.3, col("f2c21a", 1))
		_words("%d" % (g + 1), Vector3(u - 2.7, 3.0, -79.5), 0.8, "15181f")
		_words("搭乗口  Puerta %d" % (g + 1), Vector3(u + 0.5, 3.0, -79.5), 0.36, "15181f")
		_c(u, 1.35, 79.95, 3.0, 2.4, 0.12, col("39415a", 1))
		_c(u, 1.35, 79.87, 0.06, 2.3, 0.06, bla)
		_c(u + 2.3, 0.68, 78.0, 1.5, 1.06, 0.6, bla, true)
		_c(u + 2.3, 1.24, 78.0, 1.6, 0.06, 0.7, col("b98a5a", 4))
		for s: float in [-1.0, 1.0]:
			for k in 3:
				_tube(Vector3(u + 1.2 * s, 0.15, -78.6 + k * 1.5), Vector3(u + 1.2 * s, 1.0, -78.6 + k * 1.5), 0.05, 0.05, col("23262e", 1), 6)
			_c(u + 1.2 * s, 0.94, 77.1, 0.04, 0.06, 3.0, rojo)
	# quiosco
	_c(-63.0, 0.62, 59.6, 7.0, 0.94, 0.8, col("b98a5a", 4), true)
	_c(-63.0, 1.7, 63.0, 7.4, 3.0, 0.4, bla, true)
	_c(-63.0, 3.0, 59.4, 7.8, 0.8, 0.3, rojo)
	_words("売店  おみやげ", Vector3(-63.0, 3.08, -59.2), 0.46, "f8f4ea")
	_words("Quiosco y recuerdos", Vector3(-63.0, 2.76, -59.2), 0.2, "f8dcd8")
	var az := RandomNumberGenerator.new()
	az.seed = hash(sitio.id)
	for j in 4:
		_c(-63.0, 0.8 + j * 0.62, 62.6, 7.0, 0.05, 0.5, col("b98a5a", 4))
		for q in 15:
			var a := az.randf_range(0.22, 0.42)
			_c(-66.2 + q * 0.46, 0.83 + j * 0.62 + a * 0.5, 62.5, 0.36, a, 0.3, col(["e85a4a", "f2c21a", "6fb0e0", "f4a8c0", "7cc08a", "f4f1ea"][az.randi() % 6], 1))
	for q in 9:
		_c(-66.0 + q * 0.75, 1.2, 59.5, 0.5, 0.2, 0.4, col(["f4f1ea", "e85a4a", "f4a8c0", "f2c21a"][az.randi() % 4], 1))
	# cinta de equipaje y valijas
	_c(60.0, 0.4, 62.0, 11.0, 0.5, 5.0, col("6d7078", 6), true)
	_c(60.0, 0.655, 62.0, 10.6, 0.02, 4.6, col("23262e", 1))      # la banda de goma; las valijas las mueve TerminalMov
	_c(60.0, 0.78, 62.0, 6.6, 0.24, 1.9, bla)
	_c(60.0, 1.20, 62.0, 4.6, 0.62, 0.5, azul)
	for s: float in [1.0, -1.0]:
		_words("ようこそ  Bienvenidos", Vector3(60.0, 1.20, -62.0 + 0.27 * s), 0.34, "f8f4ea", 0.0 if s > 0.0 else PI)
	_c(60.0, 3.2, 64.8, 6.0, 0.8, 0.2, azul)
	_words("手荷物受取  Equipaje", Vector3(60.0, 3.2, -64.65), 0.42, "f8f4ea")
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(60.0 + 2.8 * s, 0.1, -64.8), Vector3(60.0 + 2.8 * s, 2.8, -64.8), 0.06, 0.06, bla, 6)
	for q: Array in [[-20.6, 71.6, "e0a020"], [32.9, 71.5, "2f5fae"], [8.7, 57.4, "d87a9a"], [-26.9, 54.0, "3c6a4a"]]:      # las de la gente
		_c(q[0], 0.52, q[1], 0.46, 0.68, 0.28, col(q[2], 1))
		_c(q[0], 1.0, q[1] + 0.1, 0.3, 0.3, 0.04, col("4a4550", 1))
	for u: float in [-44.0, 44.0]:      # canteros con plantas
		_c(u, 0.42, 66.0, 3.4, 0.55, 1.4, col("b98a5a", 4), true)
		for q in 9:
			var a := q * 2.4
			_beam(Vector3(u + cos(a) * 0.6, 0.6, -66.0 + sin(a) * 0.3), Vector3(u + cos(a) * 1.7, 1.5 + 0.2 * (q % 3), -66.0 + sin(a) * 0.7), 0.24, col(["4f9a4e", "3f8246", "6cb65a"][q % 3], 1), 0.04)


func _mangas() -> void:
	var bla := col("e8eaee", 1)
	for u: float in PUERTAS:      # de la puerta sale el tunel que llega al avion
		_tube(Vector3(u + 8.0, -0.1, -87.0), Vector3(u + 8.0, 3.4, -87.0), 0.5, 0.5, col("9a9da6", 1), 10)
		_c(u + 4.0, 4.7, 83.6, 11.0, 2.9, 2.9, bla)
		_c(u + 4.0, 5.0, 82.1, 10.4, 1.1, 0.06, col("6f8fb8", 8))
		_tubo_manga(Vector3(u + 8.2, 4.7, -84.0), Vector3(u + 7.6, 4.75, -97.2), bla)
		_tubo_manga(Vector3(u + 8.6, 4.75, -97.2), Vector3(u + 2.9, 4.75, -97.2), bla)
		for s: float in [-1.0, 1.0]:
			_c(u + 7.6 + 1.0 * s, 1.7, 95.0, 0.3, 3.4, 0.3, col("9a9da6", 1))
			_tube(Vector3(u + 7.4 + 1.3 * s, 0.5, -95.0), Vector3(u + 7.8 + 1.3 * s, 0.5, -95.0), 0.5, 0.5, col("26282e", 1), 10, true)
		_c(u + 7.6, 0.5, 95.0, 2.6, 0.2, 0.3, col("9a9da6", 1))
		# carritos de equipaje y camion de combustible
		for k in 4:
			var z := 110.0 + k * 3.1
			_c(u + 13.0, 0.62, z, 1.5, 0.12, 2.5, col("6d7078", 1), k == 1)
			if k == 0:
				_c(u + 13.0, 1.1, z, 1.4, 0.9, 2.2, col("f2b91a", 1), true)
				_c(u + 13.0, 2.2, z - 0.2, 1.4, 0.08, 1.6, col("f4f1ea", 1))
			else:
				for q in 3:
					_c(u + 12.6 + q * 0.4, 0.98, z - 0.5 + q * 0.5, 0.5, 0.6, 0.8, col(["2f5fae", "c8242c", "4a4550"][(q + k) % 3], 1))
			for s: float in [-1.0, 1.0]:
				for w: float in [-1.0, 1.0]:
					_tube(Vector3(u + 13.0 + 0.62 * s, 0.32, -z + 0.8 * w), Vector3(u + 13.0 + 0.80 * s, 0.32, -z + 0.8 * w), 0.3, 0.3, col("26282e", 1), 8, true)


func _tubo_manga(a: Vector3, z: Vector3, c: Color) -> void:
	_beam(a, z, 2.7, c, 2.7)
	var d := (z - a).normalized()
	var l := a.distance_to(z)
	for i in int(l / 1.6):
		_beam(a + d * (0.5 + i * 1.6), a + d * (0.62 + i * 1.6), 2.84, col("c8242c" if i == 1 else "b4b8c2", 1), 2.84)


func _terraza() -> void:
	var p := col("b98a5a", 4)
	var g := col("dfe2e6", 1)
	_c(TERRAZA.x, 2.05, TERRAZA.y, 24.0, 4.1, 26.0, col("f4f1ea", 1), true)
	_c(TERRAZA.x, 4.13, TERRAZA.y, 23.6, 0.08, 25.6, p)
	_c(TERRAZA.x, 2.2, 56.9, 20.0, 2.2, 0.06, col("6f8fb8", 8))
	var n := 14      # escalera al frente
	for i in n:
		_c(TERRAZA.x, (i + 1) * 4.15 / n * 0.5, 57.0 - (n - i) * 0.62 + 0.31, 6.0, (i + 1) * 4.15 / n, 0.64, col("c9c4ba", 5))
	var l := Vector2(n * 0.62, 4.15)
	_solid.append([Transform3D(Basis(Vector3.RIGHT, atan2(l.y, l.x)), Vector3(TERRAZA.x, 4.15 * 0.5 - 0.12, -57.0 + l.x * 0.5)), Vector3(6.0, 0.24, l.length())])
	_losa(TERRAZA.x - 14.0, TERRAZA.x + 12.0, 34, 57, 0.10, col("c9c4ba", 5))
	for s: float in [-1.0, 1.0]:
		_beam(Vector3(TERRAZA.x + 3.1 * s, 1.1, -57.0 + l.x), Vector3(TERRAZA.x + 3.1 * s, 5.2, -57.0), 0.08, g)
		_wall(Vector3(TERRAZA.x + 3.15 * s, 2.0, -57.0 + l.x * 0.5), Vector3(0.12, 4.0, l.x))
	var baranda := func(a: Vector3, b: Vector3) -> void:      # vidrio bajo: se ve todo
		var m := (a + b) * 0.5
		_vidrio.box(Transform3D(Basis.looking_at((b - a).normalized()), m + Vector3.UP * 0.55), Vector3(0.04, 1.0, a.distance_to(b)), Color.WHITE, true)
		_beam(a + Vector3.UP * 1.1, b + Vector3.UP * 1.1, 0.09, g)
		_solid.append([Transform3D(Basis.looking_at((b - a).normalized()), m + Vector3.UP * 0.7), Vector3(0.12, 1.4, a.distance_to(b))])
		for i in int(a.distance_to(b) / 3.0) + 1:
			var q := a + (b - a).normalized() * i * 3.0
			_beam(q, q + Vector3.UP * 1.1, 0.07, g)
	var y := 4.17
	var x0 := TERRAZA.x - 11.8
	var x1 := TERRAZA.x + 11.8
	baranda.call(Vector3(x0, y, -82.8), Vector3(x1, y, -82.8))
	baranda.call(Vector3(x0, y, -57.2), Vector3(x0, y, -70.4))      # queda abierto el puente que viene de la terminal
	baranda.call(Vector3(x0, y, -73.6), Vector3(x0, y, -82.8))
	_c((75.0 + x0) * 0.5, y - 0.15, 72.0, x0 - 75.0 + 0.5, 0.30, 3.2, g, true)
	_c((75.0 + x0) * 0.5, y + 0.005, 72.0, x0 - 75.0 + 0.4, 0.02, 3.0, p)
	for v: float in [70.4, 73.6]:
		baranda.call(Vector3(75.2, y, -v), Vector3(x0, y, -v))
		_c((75.0 + x0) * 0.5, y + 2.75, v, x0 - 75.0, 0.12, 0.12, g)
		for u: float in [75.3, x0]: _beam(Vector3(u, y, -v), Vector3(u, y + 2.75, -v), 0.10, g)
	_c((75.0 + x0) * 0.5, y + 2.85, 72.0, x0 - 75.0 + 0.4, 0.10, 3.6, col("c8242c", 1))
	baranda.call(Vector3(x1, y, -57.2), Vector3(x1, y, -82.8))
	baranda.call(Vector3(x0, y, -57.2), Vector3(TERRAZA.x - 3.1, y, -57.2))
	baranda.call(Vector3(TERRAZA.x + 3.1, y, -57.2), Vector3(x1, y, -57.2))
	for i in 3:
		var u := TERRAZA.x - 7.0 + i * 7.0
		_c(u, y + 0.42, 76.0, 2.4, 0.1, 0.55, p)
		_c(u, y + 0.2, 76.0, 2.0, 0.4, 0.3, g)
		_wall(Vector3(u, y + 0.25, -76.0), Vector3(2.4, 0.5, 0.55))
	_tube(Vector3(TERRAZA.x, y, -82.0), Vector3(TERRAZA.x, y + 1.0, -82.0), 0.07, 0.06, g, 8)
	_beam(Vector3(TERRAZA.x, y + 1.1, -81.7), Vector3(TERRAZA.x, y + 1.2, -82.4), 0.24, col("2f5fae", 1))
	_c(TERRAZA.x, y + 2.9, 59.0, 9.0, 1.0, 0.16, col("1f2b4a", 1))
	_words("展望デッキ", Vector3(TERRAZA.x, y + 3.02, -58.86), 0.56, "f8f4ea")
	_words("Terraza para ver aviones", Vector3(TERRAZA.x, y + 2.6, -58.86), 0.22, "c8d2e8")
	for s: float in [-1.0, 1.0]:
		_beam(Vector3(TERRAZA.x + 4.3 * s, y, -59.0), Vector3(TERRAZA.x + 4.3 * s, y + 3.4, -59.0), 0.12, g)


func _un_escalon() -> void:
	_box(Vector3(0, -0.10, -TerminalMov.PASO * 0.5), Vector3(TerminalMov.ANCHO - 0.04, 0.20, TerminalMov.PASO), col("8a8e98", 6))
	for i in 9: _box(Vector3(-0.44 + i * 0.11, 0.004, -TerminalMov.PASO * 0.5), Vector3(0.05, 0.012, TerminalMov.PASO - 0.05), col("4a4d56", 1))
	_box(Vector3(0, 0.006, -0.02), Vector3(TerminalMov.ANCHO - 0.06, 0.014, 0.035), col("f2c21a", 1))


## Acostada en la cinta; el color lo pone cada una.
func _una_valija() -> void:
	_box(Vector3(0, 0.13, 0), Vector3(0.74, 0.26, 0.48), Color(1, 1, 1, col("ffffff", 1).a))
	for s: float in [-0.2, 0.0, 0.2]: _box(Vector3(s, 0.263, 0), Vector3(0.05, 0.014, 0.44), Color(0.72, 0.72, 0.74, col("ffffff", 1).a))
	_box(Vector3(0.39, 0.13, 0), Vector3(0.05, 0.05, 0.18), Color(0.25, 0.25, 0.28, col("ffffff", 1).a))
	for s: float in [-0.18, 0.18]: _box(Vector3(-0.39, 0.13, s), Vector3(0.06, 0.07, 0.06), Color(0.2, 0.2, 0.22, col("ffffff", 1).a))


## Las escaleras mecanicas, el balcon que mira al hall y el paso a la terraza.
func _balcon() -> void:
	var y := TerminalMov.PISO + TerminalMov.ALTO
	var v0 := TerminalMov.V0
	var v1 := TerminalMov.V1
	var g := col("dfe2e6", 1)
	var goma := col("23262e", 1)
	var piso := col("e9e4da", 5)
	var inox := col("9aa0aa", 6)
	# el balcon
	_c(70.7, y - 0.17, (v1 + 79.4) * 0.5, 8.2, 0.34, 79.4 - v1, piso, true)
	_c(70.7, y - 0.36, (v1 + 79.4) * 0.5, 8.3, 0.10, 79.4 - v1 + 0.1, col("b98a5a", 4))
	_raya(72.0, 72.0, 6.0, 0.4, col("f2c21a", 1), y)
	for v: float in [70.0, 78.6]:
		_tube(Vector3(67.0, 0.1, -v), Vector3(67.0, y - 0.35, -v), 0.20, 0.17, g, 10)
		_wall(Vector3(67.0, 2.0, -v), Vector3(0.4, 4.0, 0.4))
	var baranda := func(a: Vector3, b: Vector3) -> void:
		_vidrio.box(Transform3D(Basis.looking_at((b - a).normalized()), (a + b) * 0.5 + Vector3.UP * 0.55), Vector3(0.04, 1.0, a.distance_to(b)), Color.WHITE, true)
		_beam(a + Vector3.UP * 1.1, b + Vector3.UP * 1.1, 0.09, inox)
		_solid.append([Transform3D(Basis.looking_at((b - a).normalized()), (a + b) * 0.5 + Vector3.UP * 0.7), Vector3(0.12, 1.4, a.distance_to(b))])
	var su := TerminalMov.SUBE_U
	var ba := TerminalMov.BAJA_U
	var w := TerminalMov.ANCHO * 0.5 + 0.16
	baranda.call(Vector3(66.65, y, -v1), Vector3(66.65, y, -79.3))
	baranda.call(Vector3(66.65, y, -79.3), Vector3(74.7, y, -79.3))
	baranda.call(Vector3(66.65, y, -v1 - 0.04), Vector3(su - w, y, -v1 - 0.04))
	baranda.call(Vector3(su + w, y, -v1 - 0.04), Vector3(ba - w, y, -v1 - 0.04))
	baranda.call(Vector3(ba + w, y, -v1 - 0.04), Vector3(74.7, y, -v1 - 0.04))
	# cada escalera: caja, dos costados de vidrio con pasamanos y las placas de las puntas
	var a := v0 + TerminalMov.LLANO
	var b := v1 - TerminalMov.LLANO
	var pend := Vector3(0, TerminalMov.ALTO, -(b - a))
	for u: float in [su, ba]:
		var medio := Vector3(u, 0.15 + TerminalMov.ALTO * 0.5, -(a + b) * 0.5)
		var ba_ := Basis.looking_at(pend.normalized())
		_b.box(Transform3D(ba_, medio - ba_.y * 0.42), Vector3(TerminalMov.ANCHO + 0.36, 0.36, pend.length() + 0.5), inox)
		for s: float in [-1.0, 1.0]:
			var x := u + w * s
			_b.box(Transform3D(ba_, Vector3(x, medio.y, medio.z) - ba_.y * 0.02), Vector3(0.22, 0.42, pend.length() + 0.1), inox)
			_vidrio.box(Transform3D(ba_, Vector3(x, medio.y, medio.z) + ba_.y * 0.52), Vector3(0.03, 0.76, pend.length()), Color.WHITE, true)
			_c(x, 0.30, (v0 + a) * 0.5 - 0.1, 0.22, 0.34, TerminalMov.LLANO + 0.3, inox)
			_c(x, y + 0.10, (v1 + b) * 0.5, 0.22, 0.34, TerminalMov.LLANO, inox)
			var q := [Vector3(x, 0.55, -v0 + 0.30), Vector3(x, 1.02, -v0 + 0.22), Vector3(x, 1.08, -a), Vector3(x, y + 0.95, -b), Vector3(x, y + 0.95, -v1 + 0.02), Vector3(x, y + 0.45, -v1 - 0.08)]
			for k in q.size() - 1: _beam(q[k], q[k + 1], 0.09, goma)
			_solid.append([Transform3D(ba_, Vector3(x, medio.y + 0.55, medio.z)), Vector3(0.16, 1.5, pend.length() + 1.2)])
		_c(u, 0.155, v0 - 0.45, TerminalMov.ANCHO + 0.5, 0.03, 1.1, inox)
		_raya(u, v0 - 1.15, TerminalMov.ANCHO + 0.5, 0.30, col("f2c21a", 1), 0.150)
		_c(u, y + 0.005, v1 + 0.40, TerminalMov.ANCHO + 0.5, 0.03, 0.9, inox)
	_wall(Vector3((su + ba) * 0.5, 1.0, -(b + v1) * 0.5), Vector3(4.6, 2.0, 0.3))      # abajo de las escaleras no se pasa
	_c((su + ba) * 0.5, 3.1, v0 - 0.8, 5.2, 0.7, 0.14, col("1f2b4a", 1))
	for s: float in [-1.0, 1.0]: _tube(Vector3((su + ba) * 0.5 + 2.5 * s, 0.1, -v0 + 0.8), Vector3((su + ba) * 0.5 + 2.5 * s, 3.4, -v0 + 0.8), 0.05, 0.05, g, 6)
	_words("展望デッキ  Terraza", Vector3((su + ba) * 0.5, 3.18, -v0 + 0.89), 0.30, "f8f4ea")
	_words("↑ sube                    baja ↓", Vector3((su + ba) * 0.5, 2.88, -v0 + 0.89), 0.17, "f2c21a")
	_c(74.7, y + 2.9, 72.0, 0.12, 0.5, 3.0, col("1f2b4a", 1))
	_words("展望デッキ →", Vector3(74.62, y + 2.9, -72.0), 0.28, "f8f4ea", -PI * 0.5)
	for v: float in [76.2, 77.8]:      # dos bancos para mirar la pista
		_c(73.6, y + 0.42, v, 1.8, 0.08, 0.5, col("b98a5a", 4))
		_c(73.6, y + 0.2, v, 1.4, 0.36, 0.3, inox)
		_wall(Vector3(73.6, y + 0.25, -v), Vector3(1.8, 0.5, 0.5))


## Control de seguridad: el arco, la cinta de rayos con sus bandejas y la mesa. Queda a los dos lados del tablero, sobre el camino a las puertas.
func _control() -> void:
	var bla := col("f4f1ea", 1)
	var inox := col("9aa0aa", 6)
	var osc := col("2a2f3a", 1)
	for k in 2:
		var u := -14.0 if k == 0 else 14.0
		var v := 65.6
		var s := -1.0 if k == 0 else 1.0      # la maquina queda del lado de afuera
		for e: float in [-1.0, 1.0]: _c(u + 0.95 * e, 1.25, v, 0.16, 2.2, 0.55, bla, true)
		_c(u, 2.42, v, 2.06, 0.26, 0.55, bla)
		_c(u, 2.42, v - 0.285, 0.9, 0.10, 0.02, col("6fe08a", 3))
		_raya(u, v - 1.5, 1.7, 0.16, col("f2c21a", 1), 0.150)
		var m := u + 2.5 * s
		_c(m, 0.80, v, 1.0, 0.10, 5.2, osc)
		for q in 4: _c(m, 0.45, v - 2.3 + q * 1.53, 0.9, 0.62, 0.10, inox)
		_wall(Vector3(m, 0.6, -v), Vector3(1.05, 1.0, 5.2))
		_c(m, 1.30, v + 0.2, 1.24, 0.92, 1.9, col("c9d0da", 1))
		_c(m, 1.12, v - 0.76, 0.86, 0.52, 0.03, osc)      # cortina de tiras
		for q in 7: _c(m - 0.36 + q * 0.12, 1.12, v - 0.78, 0.09, 0.5, 0.012, col("4a4f5c", 1))
		_c(m, 1.12, v + 1.16, 0.86, 0.52, 0.03, osc)
		_c(m + 0.3 * s, 2.0, v + 0.2, 0.56, 0.4, 0.06, osc)
		_c(m + 0.3 * s, 2.0, v + 0.165, 0.50, 0.33, 0.01, col("4fa0d8", 3))
		for q: Array in [[-1.6, "8a9ab0"], [-2.2, "8a9ab0"], [1.9, "8a9ab0"]]:      # bandejas con cosas
			_c(m, 0.88, v + float(q[0]), 0.62, 0.05, 0.46, col(q[1], 1))
			_c(m - 0.1, 0.95, v + float(q[0]), 0.26, 0.12, 0.3, col(["c8242c", "3c6a4a", "e0a020"][int(absf(float(q[0])) * 2.0) % 3], 1))
		_c(u + 0.6 * s, 3.15, v, 4.6, 0.6, 0.12, col("1f2b4a", 1))
		_words("保安検査場  Control", Vector3(u + 0.6 * s, 3.15, -v + 0.08), 0.30, "f8f4ea")
		for e: float in [-1.65, 2.85]: _tube(Vector3(u + e * s, 0.1, -v), Vector3(u + e * s, 3.4, -v), 0.05, 0.05, inox, 6)


func _torre_control() -> void:
	var o := Vector3(128, 0, -64)
	var bla := col("f4f1ea", 1)
	_both(o + Vector3(0, 2.6, 0), Vector3(18, 5.4, 14), bla)
	_c(o.x, 2.8, 56.9, 16.0, 2.0, 0.08, col("6f8fb8", 8))
	_tube(o, o + Vector3.UP * 33.0, 3.4, 2.5, bla, 14)
	for k in 3:
		_tube(o + Vector3.UP * (10.0 + k * 8.0), o + Vector3.UP * (10.9 + k * 8.0), 3.2, 3.15, col("c8242c", 1), 14)
	_tube(o + Vector3.UP * 32.0, o + Vector3.UP * 34.6, 2.6, 5.0, bla, 14, true)
	_tube(o + Vector3.UP * 34.6, o + Vector3.UP * 38.0, 4.5, 5.4, col("6f8fb8", 8), 14)
	_tube(o + Vector3.UP * 38.0, o + Vector3.UP * 38.8, 6.0, 5.6, col("c8242c", 1), 14, true)
	_tube(o + Vector3.UP * 38.8, o + Vector3.UP * 45.0, 0.16, 0.05, bla, 6)
	_box(o + Vector3.UP * 45.0, Vector3.ONE * 0.5, col("ff4a3a", 3))
	_tube(o + Vector3(1.8, 38.8, 0), o + Vector3(1.8, 40.4, 0), 0.1, 0.1, bla, 6)
	_beam(o + Vector3(0.4, 40.6, 0), o + Vector3(3.2, 40.6, 0), 0.16, bla, 0.8)


func _hangares() -> void:
	for k in 2:
		var u := -134.0 - k * 48.0
		var v := 112.0
		var n := 12
		for i in n:
			var a := PI * i / n
			var b := PI * (i + 1) / n
			var pa := Vector3(u + cos(a) * 21.0, 5.0 + sin(a) * 9.0, -v)
			var pb := Vector3(u + cos(b) * 21.0, 5.0 + sin(b) * 9.0, -v)
			var f := Vector3(0, 0, 17.0)
			_b.quad_pts(pa + f, pa - f, pb - f, pb + f, Vector2(2.0, 8.0), col("c9d2dc" if i % 2 else "d8dfe6", 1))
			var m := Vector3(u, 5.0, -v)
			_b.quad_pts(m + f, pa + f, pb + f, m + f, Vector2.ONE, col("dfe2e6", 1))
			_b.quad_pts(m - f, pb - f, pa - f, m - f, Vector2.ONE, col("8a93a2", 1))
		_c(u, 2.5, v, 42.0, 5.0, 34.0, col("e8eaee", 1), true)
		_wall(Vector3(u, 9.0, -v), Vector3(30, 8, 34))
		_c(u, 4.6, v + 17.1, 34.0, 9.0, 0.2, col("5e6a7e", 1))
		for i in 7:
			_c(u - 15.0 + i * 5.0, 4.6, v + 17.25, 0.2, 9.0, 0.1, col("49546a", 1))
		_words(["赤い夜航空", "貨物 Carga"][k], Vector3(u, 8.4, -v + 17.12), 2.4, "c8242c")
		_losa(u - 21, u + 21, 129, 152, 0.079, col("a9aab0", 1))


func _cercos() -> void:
	var g := col("b4b8c2", 1)
	for r: Array in [[-240.0, -79.0, 46.0], [140.0, 240.0, 46.0]]:
		var n := int((r[1] - r[0]) / 4.0)
		for i in n:
			var u: float = r[0] + i * 4.0
			_beam(Vector3(u, -0.4, -r[2]), Vector3(u, 2.2, -r[2]), 0.09, g)
			for y: float in [0.4, 1.2, 2.0]:
				_beam(Vector3(u, y, -r[2]), Vector3(u + 4.0, y, -r[2]), 0.05, g)
		_wall(Vector3((r[0] + r[1]) * 0.5, 1.1, -r[2]), Vector3(r[1] - r[0], 2.6, 0.2))
	_c(109.0, 1.1, 58.0, 10.0, 2.2, 0.15, g, true)

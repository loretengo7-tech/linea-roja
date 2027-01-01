class_name AirRide
extends Node3D
## Viaje en avion: pasaje, puerta de embarque, cabina con pasajeros y ventanilla, y el vuelo entero por encima del pais de verdad
## (las mismas sierras, costas, rutas y ciudades del mapa). Se puede mirar desde afuera y saltear.

const PISO := 3.45               ## piso de la cabina dentro del modelo (tools/avion.py)
const CZ := 7.0
const PASO_FILA := 0.86
const Z0 := -5.59                ## donde empieza la primera fila
const ALTO := 430.0
const NEON := Vector3(620.0, 0.0, 1500.0)      ## frente a Ciudad Neon se vuela sobre el mar

var world: OpenWorld
var ride: Ride
var ticket := {}                 ## {from, to}: ids de aeropuerto; "" = Ciudad Neon
var step := ""                   ## "", wait, fly
var _busy := false
var _nave: Node3D
var _cuerpo: MeshInstance3D
var _tren: MeshInstance3D
var _dentro: MeshInstance3D
var _nubes: MultiMeshInstance3D
var _celdas := PackedVector2Array()
var _textura_nube: ImageTexture
var _nube_at: PackedVector3Array = []
var _luz: OmniLight3D
var _hum: AudioStreamPlayer
var _fila := 6
var _lado := -1.0
var _col := 0                    ## 0 ventanilla, 1 medio, 2 pasillo
var _u := 0.0                    ## metros recorridos
var _v := 0.0
var _t := 0.0
var _vuelo := {}                 ## {p, y, largo, despega, toca, crucero}
var _giro := 0.0
var _vel := Vector3.ZERO
var _avisos := 0
var _gente: Array = []
var cabina: Cabina


func setup(w: OpenWorld, r: Ride) -> void:
	world = w
	ride = r
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hum = AudioStreamPlayer.new()
	_hum.bus = "Ambient"
	_hum.stream = AudioManager.sound("avion", true)
	_hum.volume_db = -80.0
	add_child(_hum)


func volando() -> bool: return step == "fly"
func velocidad() -> Vector3: return _vel


static func nombre(id: String) -> String: return "Ciudad Neón" if id == "" else String(Aeropuerto.de(id).n).trim_prefix("Aeropuerto de ").trim_prefix("Aeropuerto ")
static func sitio_de(id: String) -> Vector3: return NEON if id == "" else Aeropuerto.marco(Aeropuerto.de(id)).origin


static func fare(a: String, b: String) -> float:
	return Life.yen(snappedf(7800.0 + sitio_de(a).distance_to(sitio_de(b)) * 1.15, 100.0))


# --------------------------------------------------------------- pasaje

## El pasaje comprado y todavia sin volar, {} si no hay. Va con la partida: ni alejarse del aeropuerto ni cerrar el juego lo pierden.
static func pasaje() -> Dictionary:
	var v: Dictionary = Life.s.get("vuelo", {})
	if v.is_empty():
		return {}
	for id: String in [v.get("from", ""), v.get("to", "")]:
		if id != "" and not Aeropuerto.lista().any(func(s: Dictionary) -> bool: return s.id == id):
			return {}
	return v


## Lo que falta pagar para volar de `a` a `b`: el pasaje sin usar se toma entero en parte de pago. Negativo = sobra y se devuelve.
static func falta(a: String, b: String) -> float:
	var v := pasaje()
	return fare(a, b) - (0.0 if v.is_empty() else fare(v.from, v.to))


const CIERRA := 30.0             ## minutos antes de la salida en que se deja de vender
const FILAS := [4, 11]

## Salidas de `a` a `b` que todavia se venden, en minutos desde que empezo la partida: seis por dia, siempre a la misma hora para cada ruta.
static func salidas(a: String, b: String, ahora: float, cuantas := 3) -> Array:
	var h := absi(hash(a + ">" + b))
	var r: Array = []
	var dia := floorf(ahora / 1440.0)
	while r.size() < cuantas:
		for k in 6:
			var t := dia * 1440.0 + 400.0 + (h % 12) * 5.0 + k * 170.0 + ((h / (7 + k)) % 5) * 10.0
			if t - CIERRA > ahora and r.size() < cuantas: r.append(t)
		dia += 1.0
	return r


## Con tifon no sale nadie: el primer vuelo despues de que pasa. Si a esa hora no hay tifon, el mismo.
static func reprograma(a: String, b: String, sale: float) -> float:
	var malo := func(m: float) -> bool: return maxf(Life.tifon(m), Life.tifon(m + 60.0)) > 0.2 or Life._en_tifon(m) >= 0.0 and Life._en_tifon(m) < Life.TIFON_DURA
	if not malo.call(sale): return sale
	for v: float in salidas(a, b, sale, 14):
		if not malo.call(v): return v
	return sale


## Asientos ya vendidos de ese vuelo: siempre los mismos, y nunca todos.
static func ocupado(a: String, b: String, sale: float, fila: int, letra: int) -> bool: return absi(hash([a, b, int(sale), fila, letra])) % 100 < 46


static func letra_de(lado: float, col: int) -> String: return "ABCDEF"[col if lado < 0.0 else 5 - col]


func buy(a: String, b: String, sale := 0.0, fila := 6, lado := 0.0, col := 0) -> void:
	if world.fleet.driving or world.jobs.active() or _busy or ride.on:
		Life.notify("Ahora no podés volar", "Bajá del vehículo o terminá el turno.", "warn")
		return
	var x := falta(a, b)
	if x > 0.0 and not Life.bank.pay(x, ("Vuelo a " if pasaje().is_empty() else "Cambio de vuelo a ") + nombre(b)):
		return
	if x < 0.0:
		Life.s.bank += Life.whole(-x)
		Life.bank.log_move(-x, "Diferencia por cambio de vuelo", "bank")
	ticket = {"from": a, "to": b, "sale": sale if sale > 0.0 else salidas(a, b, Life.s.minutes, 1)[0], "fila": fila, "lado": lado, "col": col}
	Life.s["vuelo"] = ticket.duplicate()
	Life.touch()
	world.ui.close()
	if a == "":
		_despega()
		return
	step = "wait"
	Life.notify("Vuelo a %s · Puerta 2" % nombre(b), "Sale a las %s, asiento %s. La puerta está al fondo del hall, frente a los aviones." % [Life.time_text(ticket.sale), _butaca()], "good")


func _butaca() -> String:
	return "%d%s" % [int(ticket.get("fila", 6)) + 1, letra_de(ticket.lado, int(ticket.get("col", 0)))] if float(ticket.get("lado", 0.0)) != 0.0 else "de ventanilla"


## El reloj llega hasta la hora de salida. Si el vuelo ya se fue, se sale en el que sigue sin pagar de nuevo; con tormenta, una hora mas tarde.
func _espera() -> String:
	if not ticket.has("sale") or Life.shared:
		return ""
	var sale := float(ticket.sale)
	var dice := ""
	if sale < Life.s.minutes:
		sale = float(salidas(ticket.from, ticket.to, Life.s.minutes - CIERRA, 1)[0])
		dice = "Perdiste tu vuelo: te pasaron al de las %s." % Life.time_text(sale)
	var otro := reprograma(ticket.from, ticket.to, sale)
	if otro != sale:
		sale = otro
		dice = "Vuelo cancelado por el tifón: te pasaron al de las %s." % Life.time_text(sale)
	elif Life.tiempo_en(sale) == "storm":
		sale += 60.0
		dice = "Salida demorada una hora por tormenta."
	Life.advance(clampf(sale - Life.s.minutes, 0.0, 1440.0), "trip")
	return dice


func prompts(o: Array, p: Vector3) -> void:
	if _busy:
		return
	if step == "":
		ticket = pasaje().duplicate()
		if ticket.is_empty():
			return
		step = "wait"
	if step != "wait" or ticket.from == "":      # en Ciudad Neon no hay puerta: se sale desde el mostrador
		return
	var s := Aeropuerto.de(ticket.from)
	var q := Aeropuerto.embarque(s)
	if p.distance_to(q) < 5.0:
		o.append({"text": "Embarcar a " + nombre(ticket.to) + ("" if not ticket.has("sale") else " · " + Life.time_text(ticket.sale)), "act": "ride", "data": {"do": "air"}, "pos": q, "d": 0.0, "pri": 0})


func riding_prompts(o: Array) -> void:
	if _busy:
		return
	o.append({"text": "Saltear el vuelo", "act": "ride", "data": {"do": "skip"}, "d": 0.0, "pri": 0})
	o.append({"text": "Ver desde afuera" if world.cam.mode == WorldCamera.Mode.FIRST else "Volver al asiento", "act": "ride", "data": {"do": "view"}, "d": 0.0, "pri": 1})
	if world.cam.mode == WorldCamera.Mode.FIRST:
		if cabina: cabina.prompts(o)
		o.append({"text": "Cambiar de ventanilla", "act": "ride", "data": {"do": "lado"}, "d": 0.0, "pri": 2})


func otro_lado() -> void:
	_col = 0
	_lado = -_lado
	_mira()


# --------------------------------------------------------------- el recorrido

## Curva en planta con su altura: carretea por la pista de salida, cruza el pais y se posa en la otra.
static func trazar(a: String, b: String) -> Dictionary:
	var c := Curve3D.new()
	c.bake_interval = 20.0
	var pa := _pista(a, sitio_de(b), true)
	var pb := _pista(b, sitio_de(a), false)
	var d: Vector3 = pa[1]
	var e: Vector3 = pb[1]
	var largo := (pb[0] as Vector3).distance_to(pa[0])
	var k := clampf(largo * 0.22, 500.0, 1500.0)
	var q0: Vector3 = pa[0]
	var q1: Vector3 = q0 + d * (520.0 + k * 0.5)
	var r0: Vector3 = pb[0]                                 # donde termina de frenar
	var toca: Vector3 = r0 - e * 430.0
	var r1: Vector3 = toca - e * (700.0 + k * 0.7)
	c.add_point(q0)
	c.add_point(q1, -d * 200.0, d * k)
	c.add_point(r1, -e * k, e * 300.0)
	c.add_point(toca, -e * 300.0, e * 100.0)
	c.add_point(r0)
	var l := c.get_baked_length()
	var n := int(l / 20.0) + 1
	var ya: float = pa[2]
	var yb: float = pb[2]
	var y := PackedFloat32Array()
	var techo := PackedFloat32Array()
	var alto := 0.0
	for i in n:
		var p := c.sample_baked(minf(i * 20.0, l))
		var lado := (c.sample_baked(minf(i * 20.0 + 10.0, l)) - c.sample_baked(maxf(i * 20.0 - 10.0, 0.0))).normalized().cross(Vector3.UP) * 34.0
		var h := maxf(relieve(p.x, p.z), maxf(relieve(p.x + lado.x, p.z + lado.z), relieve(p.x - lado.x, p.z - lado.z)))      # tambien bajo las puntas de las alas
		techo.append(h)
		alto = maxf(alto, h)
	var cru := maxf(ALTO, alto + 170.0)
	var sube := clampf(l * 0.30, 1300.0, 2600.0)
	var baja := clampf(l * 0.34, 1500.0, 3000.0)
	for i in n:
		var s := i * 20.0
		var f := l - 430.0 - s                              # lo que falta para tocar
		var x := smoothstep(0.0, 1.0, clampf((s - 400.0) / sube, 0.0, 1.0))
		x = lerpf(x, clampf((s - 400.0) / sube, 0.0, 1.0), 0.35)
		var z := smoothstep(0.0, 1.0, clampf(f / baja, 0.0, 1.0))
		z = lerpf(z, clampf(f / baja, 0.0, 1.0), 0.45)
		var v := minf(lerpf(ya, cru, x), lerpf(yb, cru, z))
		if s > 900.0 and f > 700.0:      # nunca rozando un cerro
			for j in range(-6, 7):
				v = maxf(v, techo[clampi(i + j * 2, 0, n - 1)] + 100.0 * minf((s - 900.0) / 600.0, minf((f - 700.0) / 600.0, 1.0)))
		y.append(v)
	for vez in 5:      # sin quiebres
		var w := y.duplicate()
		for i in range(1, n - 1):
			if i * 20.0 > 440.0 and i * 20.0 < l - 470.0:
				w[i] = (y[i - 1] + y[i] * 2.0 + y[i + 1]) * 0.25
		y = w
	return {"p": c, "y": y, "largo": l, "despega": 400.0, "toca": l - 430.0, "crucero": clampf((l - 2400.0) / 44.0, 95.0, 240.0)}


## Altura del suelo o del mar, tambien la de las sierras que rodean Ciudad Neon.
static func relieve(x: float, z: float) -> float: return maxf(Terrain.height(x, z) if Pais.en_neon(x, z) else Pais.height(x, z), 0.0)


## [inicio o final de la pista, direccion, altura]
static func _pista(id: String, hacia: Vector3, sale: bool) -> Array:
	if id == "":      # Ciudad Neon: se pasa por el aire, sobre el mar
		var d := ((hacia - NEON) * Vector3(1, 0, 1)).normalized() * (1.0 if sale else -1.0)
		return [NEON - d * 200.0 if sale else NEON + d * 200.0, d, 60.0]
	var m := Aeropuerto.marco(Aeropuerto.de(id))
	var x := m.basis.x
	var o := m * Vector3(0, 0, -Aeropuerto.PISTA_V)
	var d := x if x.dot(hacia - o) * (1.0 if sale else -1.0) > 0.0 else -x
	var l := signf(d.dot(x)) * (1.0 if sale else -1.0)      # la punta de la pista por la que pasa el avion
	if Aeropuerto.despeje(m, l) < 5.0 and Aeropuerto.despeje(m, -l) > Aeropuerto.despeje(m, l): d = -d      # hay un cerro: se usa la otra
	return [o - d * 285.0 if sale else o + d * 210.0, d, m.origin.y + 0.10]


func _en(s: float) -> Vector3: return _punto(_vuelo, s)


static func _punto(ruta: Dictionary, s: float) -> Vector3:
	var c: Curve3D = ruta.p
	var p := c.sample_baked(clampf(s, 0.0, ruta.largo), true)
	var y: PackedFloat32Array = ruta.y
	var k := clampf(s / 20.0, 0.0, y.size() - 1.001)
	p.y = lerpf(y[int(k)], y[int(k) + 1], k - int(k))
	return p


# --------------------------------------------------------------- vuelo

func use_gate() -> void:
	if step == "wait":
		_despega()


func _despega() -> void:
	if _busy:
		return
	_busy = true
	AudioManager.ui("bus_door", -6.0)
	var dice: Array = [""]
	var ruta := trazar(ticket.from, ticket.to)
	await world.ui.fade(func() -> void:
		dice[0] = _espera()
		var de: String = world.insides.at
		if world.insides.is_flat():
			world.insides.leave_flat()
		world.insides.at = ""
		world.walker.stand()
		world.on_place(de, "")
		_vuelo = ruta
		_u = 0.0 if ticket.from != "" else 420.0
		_v = 0.0 if ticket.from != "" else 80.0
		_t = 0.0
		_giro = 0.0
		_avisos = 0
		step = "fly"
		ride.state = "air"
		world.walker.hide_away(true)
		var p := _en(_u)
		world.walker.global_position = p
		world._load_around(p)
		_fila = clampi(int(ticket.get("fila", 6)), FILAS[0], FILAS[1])
		_col = int(ticket.get("col", 0))
		_armar()
		_ubica(0.0)
		ride._ride(66.0)
		ride._view = maxi(world.cam.mode, 0) if world.cam.mode != WorldCamera.Mode.FIRST else 0
		world.cam.set_mode(WorldCamera.Mode.FIRST)
		_lado = -1.0
		var medio := _en(_vuelo.largo * 0.45)
		var f := Vector3(Pais.datos.fuji[0], 0, Pais.datos.fuji[1])
		if f.distance_to(medio) < 9000.0:      # del lado del Fuji, si se ve
			var dir := (_en(_vuelo.largo * 0.45 + 60.0) - medio)
			_lado = 1.0 if dir.cross(Vector3.UP).dot(f - medio) > 0.0 else -1.0
		if float(ticket.get("lado", 0.0)) != 0.0: _lado = signf(float(ticket.lado))      # el que eligio al comprar
		_mira()
		_hum.play(), 0.5, _punto(ruta, 0.0 if ticket.from != "" else 420.0))
	_busy = false
	if dice[0] != "": Life.notify("赤い夜航空", dice[0], "warn")
	Life.notify("赤い夜航空 · Vuelo a " + nombre(ticket.to), "Abrochate el cinturón: mirá por la ventanilla.", "good")


func _mira() -> void:
	world.cam.yaw = look_yaw()
	world.cam.pitch = -0.10
	world.cam.base_fov = 52.0
	ride._yaw = world.cam.yaw
	ride._follow = 9.0


func _armar() -> void:
	_nave = Node3D.new()
	add_child(_nave)
	_cuerpo = Models.avion(["cuerpo"])
	_tren = Models.avion(["tren"])
	_dentro = Models.avion(["cabina"])
	_dentro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: Node3D in [_cuerpo, _tren, _dentro, Models.avion(["alas"])]:
		_nave.add_child(n)
	_luz = OmniLight3D.new()
	_luz.position = Vector3(0, PISO + 1.7, CZ + _asiento_z() - CZ)
	_luz.omni_range = 7.0
	_luz.light_color = Color(1.0, 0.93, 0.84)
	_luz.shadow_enabled = false
	_nave.add_child(_luz)
	_hacer_nubes()
	_sentar()
	cabina = Cabina.new()
	_nave.add_child(cabina)
	cabina.armar(PISO, _asiento_z(), CZ + Z0 - 0.2, CZ + Z0 + 13.5 * PASO_FILA, hash([ticket.from, ticket.to, Life.day()]), (float(_vuelo.toca) - float(_vuelo.despega) - 3900.0) / float(_vuelo.crucero))


func _asiento_z() -> float: return CZ + Z0 + (_fila + 0.62) * PASO_FILA


const ANCHO_AS := 0.53

func _sentar() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var c := _nave
	var l: Array = []
	for e: Array in [[_fila - 1, 1.18 - ANCHO_AS], [_fila, 1.18], [_fila - 1, -1.18 + ANCHO_AS], [_fila - 2, 1.18 + ANCHO_AS], [_fila - 2, -1.18], [_fila - 3, 1.18], [_fila + 1, -1.18 + ANCHO_AS], [_fila - 4, -1.18 - ANCHO_AS]].slice(0, [4, 5, 7, 8][GraphicsSettings.level]):
		l.append(e)
	var mio := float(ticket.get("lado", _lado)) * (1.18 + ANCHO_AS * (1 - _col))
	l = l.filter(func(e: Array) -> bool: return e[0] != _fila or absf(float(e[1]) - mio) > 0.2)
	for e: Array in l:
		await get_tree().process_frame
		if not is_instance_valid(c) or c != _nave:
			return
		var h := Human.create(Look.random_look(r), true)
		c.add_child(h)
		h.transform = Transform3D(Basis.IDENTITY, Vector3(e[1], PISO, CZ + Z0 + (int(e[0]) + 0.62) * PASO_FILA))
		h.play("sit")
		h.set_shadow(false)
		_gente.append(h)


func _hacer_nubes() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(260, 150)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if not _textura_nube:
		_textura_nube = _bocanada()
	m.albedo_texture = _textura_nube
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 30.0
	m.distance_fade_max_distance = 190.0
	m.disable_fog = true
	q.material = m
	_nubes = MultiMeshInstance3D.new()
	_nubes.multimesh = MultiMesh.new()
	_nubes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_nubes.multimesh.mesh = q
	_nubes.multimesh.instance_count = 46
	_nubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El radio maximo del cartel girado es 241 m. El volumen sigue al lote, no a la camara.
	_nubes.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nubes.top_level = true
	add_child(_nubes)
	_nube_at.clear()
	_celdas.resize(46)
	_celdas.fill(Vector2.INF)
	for i in 46:
		_nube_at.append(Vector3(randf() * 4400.0, randf_range(-1.0, 1.0), randf() * 4400.0))


## Nube pintada: varios redondeles superpuestos con la base chata.
static var _tex_nube: ImageTexture
static func _bocanada() -> ImageTexture:
	if _tex_nube:
		return _tex_nube
	var w := 128
	var h := 72
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var bolas: Array = []
	for i in 13:
		var x := r.randf_range(0.18, 0.82)
		bolas.append([x, 0.62 - 0.22 * sin((x - 0.18) / 0.64 * PI) * r.randf_range(0.5, 1.2), r.randf_range(0.10, 0.19)])
	for y in h:
		for x in w:
			var p := Vector2(float(x) / w, float(y) / h)
			var a := 0.0
			var luz := 0.0
			for b: Array in bolas:
				var d := Vector2(p.x - b[0], (p.y - b[1]) * 0.62).length() / float(b[2])
				var k := 1.0 - smoothstep(0.62, 1.0, d)
				if k > a:
					luz = clampf(0.5 - (p.y - b[1]) / float(b[2]) * 0.55, 0.0, 1.0)
				a = maxf(a, k)
			a *= 1.0 - smoothstep(0.66, 0.84, p.y)
			var c := Color(0.80, 0.86, 0.96).lerp(Color(1, 1, 1), smoothstep(0.2, 0.6, luz))
			c.a = a * 0.92
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	_tex_nube = ImageTexture.create_from_image(im)
	return _tex_nube


func _process(dt: float) -> void:
	if world == null or step != "fly" or _busy or not is_instance_valid(_nave):
		return
	_t += dt
	var dt2 := minf(dt, 0.05)
	var cru: float = _vuelo.crucero
	var rest: float = _vuelo.toca - _u
	var meta := cru
	if _t < 3.0 and _u < 1.0:
		meta = 0.0
	elif _u < _vuelo.despega + 300.0:
		meta = minf(cru, 95.0)
	elif rest < 0.0:
		meta = maxf(3.0, 62.0 * sqrt(maxf((float(_vuelo.largo) - _u) / 430.0, 0.0)))
	elif rest < 2600.0:
		meta = lerpf(66.0, cru, smoothstep(300.0, 2600.0, rest))
	_v = move_toward(_v, meta, dt2 * (13.0 if _u < 700.0 else 22.0 if rest < 0.0 else 16.0))
	_u += _v * dt2
	_ubica(dt2)
	Aeropuerto.pista_ocupada = _u < float(_vuelo.despega) + 2600.0 or rest < 3600.0
	if _avisos == 0 and _u > _vuelo.despega + 1500.0:
		_avisos = 1
		Life.notify("Altura de crucero", "Podés mirar para los costados, cambiar de ventanilla o verlo desde afuera.")
	elif _avisos == 1 and rest < 2400.0:
		_avisos = 2
		Life.notify("Empezamos el descenso", "En un momento llegamos a %s." % nombre(ticket.to))
	if _u >= float(_vuelo.largo) - 6.0 or ticket.to == "" and rest < 60.0:
		_llegar()


func _ubica(dt: float) -> void:
	var p := _en(_u)
	var q := _en(_u + 24.0)
	var a := _en(_u - 24.0) if _u > 24.0 else p - (q - p)
	var dir := (q - a).normalized()
	var alto := p.y - (Pais.height(p.x, p.z) if ShibuyaPlan.here(p) else 0.0)
	var r0 := atan2(-dir.x, -dir.z)
	var lejos := (_en(_u + 160.0) - p) if _u + 160.0 < float(_vuelo.largo) else dir
	var dobla := angle_difference(r0, atan2(-lejos.x, -lejos.z))
	_giro = lerpf(_giro, clampf(dobla * 1.7, -0.36, 0.36) * smoothstep(8.0, 90.0, alto), 1.0 - exp(-dt * 0.9))
	var cabeceo := asin(clampf(dir.y, -0.5, 0.5))
	var rest: float = _vuelo.toca - _u
	if rest < 260.0 and rest > -60.0 and ticket.to != "":      # levanta la nariz al posarse
		cabeceo += 0.07 * (1.0 - absf(rest - 60.0) / 200.0) if absf(rest - 60.0) < 200.0 else 0.0
	var b := Basis(Vector3.UP, r0) * Basis(Vector3.RIGHT, cabeceo) * Basis(Vector3.BACK, _giro)
	var t := Time.get_ticks_msec() * 0.001
	var piso := clampf(_v / 60.0, 0.0, 1.0) * (1.0 - smoothstep(0.4, 3.0, alto))      # ruedas en la pista
	p.y += sin(t * 31.0) * 0.012 * piso + (sin(t * 0.7) * 0.5 + sin(t * 1.9) * 0.12) * smoothstep(40.0, 200.0, alto)
	if is_instance_valid(cabina) and dt > 0.0:
		var s: Dictionary = world.sky.state
		var e := cabina.tick(dt, _u > float(_vuelo.despega) + 1500.0 and rest > 2400.0, clampf(float(s.get("rain", 0.0)) * 0.9 + world.sky.tifon * 0.5, 0.0, 1.2)) * smoothstep(1.5, 45.0, alto)      # apoyado en la pista no flota, ni con temporal
		p.y += e.x
		b = b * Basis(Vector3.RIGHT, e.y) * Basis(Vector3.BACK, e.z)
	_vel = dir * _v
	_nave.global_transform = Transform3D(b, p)
	var fp := world.cam.mode == WorldCamera.Mode.FIRST
	_cuerpo.visible = not fp
	_dentro.visible = fp
	for h: Human in _gente:
		h.visible = fp
	if is_instance_valid(cabina): cabina.visible = fp
	_tren.visible = not fp and alto < 60.0
	_luz.light_energy = 0.7 if world.sky.dark() else 1.5
	world.cam.nave = b if fp else Basis.IDENTITY
	_hum.volume_db = lerpf(-26.0, -11.0, clampf(_v / 90.0, 0.0, 1.0)) + (0.0 if fp else 3.0)
	_hum.pitch_scale = 0.75 + 0.35 * clampf(_v / 120.0, 0.0, 1.0)
	_actualizar_nubes(p, world.sky.night)


## Las nubes son fijas en el mundo. Solo se actualiza una instancia al cruzar
## el borde de su periodo, tambien si se salta directamente al aterrizaje.
func _actualizar_nubes(p: Vector3, noche: float) -> void:
	var mm := _nubes.multimesh
	var centro := Vector2(p.x, p.z)
	for i in _nube_at.size():
		var n := _nube_at[i]
		var base := Vector2(n.x, n.z)
		var celda := ((base - centro) / 4400.0).floor()
		if _celdas[i] == celda:
			continue
		_celdas[i] = celda
		var pos := base - celda * 4400.0 - Vector2.ONE * 2200.0
		var s := 0.7 + 0.9 * fposmod(n.x * 0.013, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(pos.x, ALTO - 95.0 + n.y * 55.0, pos.y)))
	# Margen para el giro de los billboards en ambas ventanillas.
	_nubes.custom_aabb = AABB(Vector3(p.x - 2460.0, ALTO - 410.0, p.z - 2460.0), Vector3(4920.0, 630.0, 4920.0))
	(mm.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color.WHITE.lerp(Color(0.16, 0.19, 0.32), noche)


## Donde van los pies de quien mira: los ojos quedan contra la ventanilla.
func seat_at() -> Vector3:
	if not is_instance_valid(_nave):
		return world.walker.global_position
	if world.cam.mode != WorldCamera.Mode.FIRST:
		return _nave.global_position + Vector3.UP * 3.0
	return _nave.global_transform * Vector3(_lado * (1.74 - _col * ANCHO_AS), PISO + 1.18, _asiento_z() - 0.17) - Vector3.UP * 1.62


func look_yaw() -> float:
	if not is_instance_valid(_nave):
		return 0.0
	var f := _nave.global_transform.basis * (Vector3(_lado * 0.97, 0, -0.20) if world.cam.mode == WorldCamera.Mode.FIRST else Vector3(0.35, 0, -1))
	return atan2(-f.x, -f.z)


# --------------------------------------------------------------- llegada

func skip() -> void:
	if step == "fly" and not _busy:
		_llegar()


func _exit_tree() -> void: Aeropuerto.pista_ocupada = false


func _llegar() -> void:
	_busy = true
	Aeropuerto.pista_ocupada = false
	await world.ui.fade(func() -> void:
		var z: String = ticket.to
		var km: float = _vuelo.largo
		Life.s.erase("vuelo")      # recien ahora queda usado: si el viaje se corta, el pasaje sigue valiendo
		_clear()
		ride.state = ""
		var p := baja_en(z)
		ride._leave(p[0], p[1])
		world.teleport(p[0], p[1])
		Life.advance(40.0 + km / 160.0)
		Life.stat("trips")
		world.sky.snap(Life.hour(), Life.weather())
		ride.to_name = nombre(z)
		ride._arrived(), 0.7, baja_en(ticket.to)[0])
	_busy = false


static func baja_en(id: String) -> Array:
	if id == "":
		return [CityPlan.venues["airport_0"].out + Vector3.UP * 0.2, PI * 0.5]
	var s := Aeropuerto.de(id)
	return [Aeropuerto.llegada(s), Aeropuerto.marco(s).basis.get_euler().y + PI]


func _clear() -> void:
	step = ""
	_vel = Vector3.ZERO
	world.cam.nave = Basis.IDENTITY
	world.cam.base_fov = 62.0
	_hum.stop()
	for n: Node3D in [_nave, _nubes]:
		if is_instance_valid(n):
			n.queue_free()
	_nave = null
	_nubes = null
	cabina = null
	_gente = []
	ticket = {}

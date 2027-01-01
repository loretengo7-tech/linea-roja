class_name Traffic
extends Node3D
## Trafico sobre el grafo de calles: respeta semaforos, distancia, giros y obstaculos. Se dibuja en MultiMesh
## y solo los autos cercanos tienen colision. Aparece y desaparece fuera de la vista.

const LANE := 2.45
const IN := 15.6              ## linea de detencion, desde el centro del cruce
const LIMIT := 12.5           ## 45 km/h
static var MIX: Array = ["aurora_sedan", "nimbo_hatch", "kodiak_suv", "brisa_hatch", "taxi_neo", "aurora_wagon", "volta_ev", "nido_van", "pampa_pickup", "cargo_van", "metro_bus", "centella_coupe", "taxi_neo", "duna_4x4", "titan_truck", "aurora_sedan", "nimbo_hatch"].map(TrafficKit.comun) + TrafficKit.de_calle() + Array(TrafficKit.motos_de_calle())
const BODIES := 7

var world: Node3D
var streets: StreetGraph
var list: Array[Dictionary] = []
var clock := 0.0
var density := 1.0
var enabled := true
## Donde se esta actuando una escena: los autos esperan a CORTE metros en vez de cruzarse por delante de la camara.
var corte := Vector3.INF
const CORTE := 24.0
var reach := 215.0            ## hasta donde se ven los autos
var _mm: Dictionary = {}
var _bodies: Array[AnimatableBody3D] = []
var _rng := RandomNumberGenerator.new()
var _spawn_t := 0.0
var _horn := 0.0
var _voice: Array[AudioStreamPlayer3D] = []
var crash := Crash.new(self)
var urgencia: Urgencia


func setup(w: Node3D) -> void:
	if urgencia == null: urgencia = Urgencia.de(self)
	world = w
	streets = w.streets
	_rng.randomize()
	for i in BODIES:
		var b := AnimatableBody3D.new()
		b.collision_layer = 2
		b.collision_mask = 0
		b.sync_to_physics = false
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		b.add_child(s)
		add_child(b)
		b.global_position = Vector3(0, -200 - i * 10, 0)
		_bodies.append(b)
	for i in 3:
		var a := AudioStreamPlayer3D.new()
		a.bus = "Ambient"
		a.stream = AudioManager.sound("roll", true)
		a.unit_size = 5.0
		a.max_distance = 60.0
		a.volume_db = -80.0
		add_child(a)
		_voice.append(a)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Todo lo que se iba creando al cruzarse con cada modelo se arma aca, detras de la pantalla de carga
	for m: String in MIX:
		if not _mm.has(m):
			_mm[m] = [_multi(m, true), _multi(m, false)]
			_seats[m] = TrafficKit.seat(m)
	for i in RIDERS:
		_rider(i)


func target_count() -> int:
	if not enabled:
		return 0
	var h := Life.hour()
	var k := 0.25 if h < 5.5 else 1.0 if h < 10.0 else 0.8 if h < 16.5 else 1.0 if h < 20.5 else 0.6
	var d := CityPlan.district_at(world.focus())
	k *= {"Centro": 1.15, "Núcleo": 1.2, "Distrito Neón": 1.1, "Altos del Lago": 0.5, "Zona Industrial": 0.65, "Sierras del Norte": 0.2, "Playa Coral": 0.6, "Barrio Residencial": 0.75}.get(d, 0.85)
	return int([8, 15, 22, 30][GraphicsSettings.level] * [0.0, 1.0, 1.5][clampi(int(SaveSystem.setting("traffic")), 0, 2)] * k * density)


# --------------------------------------------------------------- recorrido

static func _dir(a: Vector2i, b: Vector2i) -> Vector3: return Vector3(b.x - a.x, 0, b.y - a.y)
static func _right(f: Vector3) -> Vector3: return Vector3(-f.z, 0, f.x)


const VIA_NODE := ViaPlan.CITY_NODE + Vector2i(1, 0)      ## cruce que no existe: seguir derecho hacia el este es la rampa
func _pick_next(a: Vector2i, b: Vector2i) -> Vector2i:
	if b == ViaPlan.CITY_NODE and world.get("via") and _rng.randf() < 0.55:
		return VIA_NODE
	var o: Array = streets.nodes[b].filter(func(n: Vector2i) -> bool: return n != a)
	if o.is_empty():
		return a
	var straight := b + (b - a)
	return straight if straight in o and _rng.randf() < 0.6 else o[_rng.randi() % o.size()]


## Auto nuevo en un tramo al azar cerca de `p`.
func _somewhere(p: Vector3) -> Dictionary:
	var e: Array = streets.near_edges(p, 210.0)
	if e.is_empty():
		return {}
	var q: Array = e[_rng.randi() % e.size()]
	var flip := _rng.randf() < 0.5
	return _make(q[1] if flip else q[0], q[0] if flip else q[1], _rng.randf_range(0, 60))


func _make(a: Vector2i, b: Vector2i, u: float) -> Dictionary:
	var m: String = MIX[_rng.randi() % MIX.size()]
	if TrafficKit.es_moto(m) and list.filter(func(c: Dictionary) -> bool: return c.has("moto")).size() >= RIDERS:
		m = TrafficKit.comun("nimbo_hatch")      # nunca mas motos que conductores
	var i := TrafficKit.info(m)
	var paint: Color = TrafficKit.paint(_rng.randi())
	if m == "taxi_neo":
		paint = Color(0.75, 0.42, 0.02)
	elif m == "metro_bus":
		paint = Color(0.02, 0.18, 0.32)
	elif m == "miyako_bus":
		paint = [Color(0.02, 0.42, 0.16), Color(0.04, 0.24, 0.66), Color(0.66, 0.07, 0.07)][_rng.randi() % 3]
	elif m == "hako_kei" and _rng.randf() < 0.7:
		paint = Color(0.84, 0.85, 0.82)
	var c := {"m": m, "a": a, "b": b, "n": _pick_next(a, b), "u": u, "v": LIMIT * 0.7, "len": float(i.L), "w": float(i.W), "h": float(i.H), "r": float(i.r), "roll": _rng.randf(), "steer": 0.0, "who": _rng.randi() % TrafficKit.DRIVERS, "col": paint, "xf": Transform3D.IDENTITY, "brake": 0.0, "turn": 0.0, "stun": 0.0, "limit": LIMIT * _rng.randf_range(0.85, 1.12) * (0.8 if m in ["metro_bus", "titan_truck"] else 1.0), "dirt": _rng.randf() * 0.5, "wait": 0.0}
	if TrafficKit.es_moto(m): c["moto"] = true
	return c


## Un auto suelto y sin conductor (estaba estacionado): queda averiado donde esta.
func loose(m: String, xf: Transform3D, paint: Color) -> Dictionary:
	var i := TrafficKit.info(m)
	var no := Vector2i(-99, -99)
	var c := {"m": m, "a": no, "b": no, "n": no, "u": 0.0, "v": 0.0, "len": float(i.L), "w": float(i.W), "h": float(i.H), "r": float(i.r), "roll": 0.0, "steer": 0.0, "who": 0, "col": paint, "xf": xf, "brake": 0.0, "turn": 0.0, "stun": 0.0, "limit": LIMIT, "dirt": 0.2, "wait": 0.0, "left": true}
	c["free"] = {"v": Vector3.ZERO, "w": 0.0, "rest": 0.0, "dmg": 12.0, "t": 0.0, "broken": true}
	list.append(c)
	return c


## Largo total: recta hasta la linea y curva del cruce.
func _pose(c: Dictionary, u: float) -> Transform3D:
	var f := _dir(c.a, c.b)
	var A := CityPlan.node(c.a.x, c.a.y)
	var B := CityPlan.node(c.b.x, c.b.y)
	var r := _right(f)
	var straight := 100.0 - IN * 2.0
	if u <= straight:
		return Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), A + f * (IN + u) + r * LANE)
	var g := _dir(c.b, c.n)
	var p0 := B - f * IN + r * LANE
	var p2 := B + g * IN + _right(g) * LANE
	var t := clampf((u - straight) / _bend(c), 0.0, 1.0)
	var p: Vector3
	var d: Vector3
	if g.dot(f) > 0.5:
		p = p0.lerp(p2, t)
		d = f
	else:
		var p1 := B + r * LANE + _right(g) * LANE if g.dot(f) > -0.5 else B + f * -3.0
		p = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		d = (p1 - p0).lerp(p2 - p1, t)
	return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), p)


func _bend(c: Dictionary) -> float:
	var f := _dir(c.a, c.b)
	var g := _dir(c.b, c.n)
	var s := _right(f).dot(g)
	return IN * 2.0 if g.dot(f) > 0.5 else 23.0 if s > 0.5 else 29.0


func _physics_process(dt: float) -> void:
	clock += dt
	if world == null or not world.ready_ok:
		return
	var p: Vector3 = world.focus()
	_spawn_t -= dt
	if _spawn_t <= 0.0:
		_spawn_t = 0.25
		_populate(p)
	# Mirar alrededor es lo caro: cada auto lo hace cuadro por medio (los lejanos, uno de cada cuatro) y avanza siempre
	_tick += 1
	var obs: Array = world.obstacles()
	for i in list.size():
		var c: Dictionary = list[i]
		if c.has("free"):
			crash.step(c, dt)
			continue
		var every := 2 if c.xf.origin.distance_squared_to(p) < 6400.0 else 4
		if (_tick + i) % every == 0 or not c.has("stop"):
			_look(c, dt * every, obs)
		_drive(c, dt)
	crash.distract(p, dt)
	if urgencia: urgencia.tick(dt)
	if _tick & 1:
		_assign_bodies(p)
	_fresh = true


var _tick := 0
var _fresh := false
func _process(_dt: float) -> void:
	if _fresh:      # si la fisica dio dos pasos en un cuadro, se dibuja una sola vez
		_fresh = false
		_draw_all()


## Llena la zona de una vez: al empezar la partida o despues de un traslado.
var _prime := false
func prime(p: Vector3) -> void:
	_prime = true
	for i in 40:
		_populate(p)
	_prime = false


func _populate(p: Vector3) -> void:
	list = list.filter(func(c: Dictionary) -> bool: return not c.has("gone"))
	for i in range(list.size() - 1, -1, -1):
		if list[i].xf.origin.distance_to(p) > reach and list[i].xf.origin != Vector3.ZERO:
			list.remove_at(i)
	var want := target_count()
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye and list.size() > want and not list.is_empty():
		for i in range(list.size() - 1, -1, -1):
			var d: float = list[i].xf.origin.distance_to(p)
			if d > 110.0 and (d > 190.0 or not eye.is_position_in_frustum(list[i].xf.origin)):      # nunca delante de los ojos
				list.remove_at(i)
				break
	if list.size() >= want or world.insides.is_flat():
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	for tries in 6:
		var c := _somewhere(p)
		if c.is_empty():
			return
		c.xf = _pose(c, c.u)
		var d: float = c.xf.origin.distance_to(p)
		if d < (30.0 if _prime else 70.0) or d > reach - 10.0:
			continue
		if cam and not _prime and d < reach - 65.0 and world.ready_t > 3.0 and (c.xf.origin - cam.global_position).normalized().dot(-cam.global_basis.z) > 0.3:      # ni en el borde de la vista
			continue
		var ok := true
		for o: Dictionary in list:
			if o.xf.origin.distance_to(c.xf.origin) < 14.0:
				ok = false
		if ok:
			list.append(c)
			return


## Semaforo y giro que vienen: [velocidad deseada, metros libres].
func _ahead(c: Dictionary) -> Array:
	var straight := 100.0 - IN * 2.0
	var want: float = c.limit
	var stop := INF
	var left: float = straight - c.u - c.len * 0.5
	var g := _dir(c.b, c.n)
	var f := _dir(c.a, c.b)
	var straight_on := g.dot(f) > 0.5
	c.turn = 0.0 if straight_on or left > 38.0 and c.u < straight else signf(_right(f).dot(g))
	if left > -0.5 and StreetGraph.has_light(c.b):
		var l := StreetGraph.light(c.b, 0 if absf(f.x) > 0.5 else 1, clock)
		if l == 0 or (l == 1 and left > c.v * 1.1):
			stop = left
	if not straight_on and left < 14.0:
		want = 5.2
	return [want, stop]


## Que tiene adelante: semaforo, giro, otros autos y obstaculos. Deja `want` (velocidad) y `stop` (metros libres).
func _look(c: Dictionary, dt: float, obs: Array) -> void:
	_mira(c, dt, obs)
	if corte.is_finite():
		var d: Vector3 = corte - c.xf.origin
		if d.dot(-c.xf.basis.z) > 0.0 and d.length() < 70.0:
			c.stop = minf(c.stop, maxf(0.0, d.length() - CORTE))


func _mira(c: Dictionary, dt: float, obs: Array) -> void:
	var lead := _ahead(c)
	var want: float = lead[0]
	var stop: float = lead[1]
	if c.has("urg") and stop < INF:      # en rojo no espera: cruza despacio
		want = 6.5 if stop < 16.0 else want
		stop = INF
	elif c.has("cede"):      # viene una sirena: a un costado y despacio
		want = minf(want, 2.6)
	var here: Vector3 = c.xf.origin
	var fw: Vector3 = -c.xf.basis.z
	var near := INF
	for o: Dictionary in list:
		if o == c:
			continue
		var d: Vector3 = o.xf.origin - here
		if d.length_squared() > 900.0:
			continue
		var al := d.dot(fw)
		if al <= 0.0:
			continue
		var side := absf(d.dot(Vector3(-fw.z, 0, fw.x)))
		var same: float = (-o.xf.basis.z as Vector3).dot(fw)
		if o.has("free"):      # auto atravesado: se frena antes, venga como venga
			if side < c.w * 0.5 + 1.6:
				stop = minf(stop, al - c.len * 0.5 - o.len * 0.5 - 1.4)
			continue
		if c.has("urg") and o.has("cede") and al < (c.len + o.len) * 0.5: continue      # ya va a la par: frenar ahi lo dejaba encima mas tiempo
		if c.has("urg") and o.has("cede") and same > 0.96 and o.get("lat", 0.0) < -0.7 and c.get("lat", 0.0) > 0.7: continue      # ya se le corrio (el que esta doblando, todavia no)
		if side < (1.7 if same > 0.3 else 1.3 + al * 0.02) and (same > -0.3):
			stop = minf(stop, al - (o.len + c.len) * 0.5 - 1.6 + o.v * (0.9 if same > 0.5 else 0.0))
			near = minf(near, al)
	for o: Array in obs:
		var d: Vector3 = o[0] - here
		if d.length_squared() > 1000.0 or absf(d.y) > 3.0:
			continue
		var al := d.dot(fw)
		if o.size() > 3 and al < c.len * 0.5 + 2.6:      # ya esta cruzando las vias: que termine de pasar
			continue
		if al > 0.0 and absf(d.dot(Vector3(-fw.z, 0, fw.x))) < c.w * 0.5 + o[1]:
			stop = minf(stop, al - c.len * 0.5 - o[2] - 1.2)
			if stop < 1.5 and c.v < 0.5:
				c.wait += dt
				if c.wait > 3.5 and _horn <= 0.0:
					_horn = 5.0
					c.wait = 0.0
					AudioManager.at(self, "horn", here, -2.0, randf_range(0.85, 1.1), 60.0)
	_horn = maxf(0.0, _horn - dt / maxf(1.0, list.size()))
	c["want"] = want
	c["near"] = near
	c["stop"] = stop


func _drive(c: Dictionary, dt: float) -> void:
	c.brake = 0.0
	if c.stun > 0.0:
		c.stun -= dt
		c.v = move_toward(c.v, 0.0, dt * 9.0)
		c.u += c.v * dt
		_place(c, dt)
		return
	var want: float = c.want
	var stop: float = c.stop
	if c.has("daze"):      # distraido con el telefono: no frena
		c.daze -= dt
		stop = INF
		want = maxf(want, 7.0)
		crash.check(c)
		if c.has("free"):
			return
		if c.get("daze", 0.0) <= 0.0:
			c.erase("daze")
	c.stop = stop - c.v * dt
	if stop < INF:
		want = minf(want, sqrt(maxf(0.0, 2.0 * 3.6 * maxf(0.0, stop - 0.4))))
	if c.v > want + 0.2:
		c.brake = 1.0
		c.v = move_toward(c.v, want, dt * (7.5 if stop < 6.0 else 4.2))
	else:
		c.v = move_toward(c.v, want, dt * 2.3)
		if c.v < 0.3 and want < 0.5:
			c.brake = 1.0
	c.u += c.v * dt
	_advance(c)
	_place(c, dt)


## Lo ubica y hace rodar las ruedas lo que avanzo; las delanteras doblan lo que pide la curva.
func _place(c: Dictionary, dt: float) -> void:
	var was: Vector3 = c.xf.basis.z
	c.xf = _pose(c, c.u)
	if c.has("cede") or c.has("urg") or c.has("lat"):
		if c.has("cede"):
			c.cede -= dt
			if c.cede <= 0.0: c.erase("cede")
		var va: float = 0.95 * float(c.get("lado", -1.0)) if c.has("cede") else (0.1 if c.get("enfrente", false) else 1.15) if c.has("urg") else 0.0
		c["lat"] = move_toward(c.get("lat", 0.0), va, dt * clampf(c.v * 0.22, 0.45 if c.has("cede") else 0.0, 1.3))
		c.xf.origin += c.xf.basis.x * c.lat
		if va == 0.0 and absf(c.lat) < 0.001: c.erase("lat")
	if c.has("off"):
		c.off_k -= dt * clampf(c.v * 0.16, 0.0, 0.6)
		c.xf = c.xf * Transform3D.IDENTITY.interpolate_with(c.off, smoothstep(0.0, 1.0, c.off_k))
		if c.off_k <= 0.0:
			c.erase("off")
	var ds: float = c.v * dt
	if ds > 0.002:
		c.roll = fposmod(c.roll + ds / (TAU * c.r), 1.0)
		var yaw := asin(clampf(was.cross(c.xf.basis.z).y, -1.0, 1.0))
		c.steer = lerpf(c.steer, clampf(atan(yaw * c.len * 0.6 / ds), -0.6, 0.6), minf(dt * 9.0, 1.0))


## Pasa al tramo siguiente al terminar el actual.
func _advance(c: Dictionary) -> void:
	var total := 100.0 - IN * 2.0 + _bend(c)
	if c.u >= total:
		c.u -= total
		c.a = c.b
		c.b = c.n
		if c.b == VIA_NODE:      # subio a la autopista: lo sigue el transito de alla
			c["gone"] = true
			c.xf = _pose(c, c.u)
			world.via.traffic.take(c, "")
			return
		c.n = _pick_next(c.a, c.b)


## Quien maneja cada moto: una persona de verdad en pose de manejo, con casco.
const RIDERS := 3
var _riders: Array[Human] = []
func _rider(i: int) -> void:
	var h := Human.create(Look.de_moto(_rng), true)
	var montura := Node3D.new()
	add_child(montura)
	montura.add_child(h)
	h.wear_helmet([Color(0.6, 0.04, 0.03), Color(0.02, 0.02, 0.025), Color(0.75, 0.75, 0.75), Color(0.03, 0.16, 0.5)][i % 4])
	h.play("ride")
	h.visible = false
	h.process_mode = Node.PROCESS_MODE_DISABLED
	_riders.append(h)


## La moto se acuesta para doblar, con su conductor.
static func _echada(c: Dictionary) -> Transform3D:
	var lado := clampf(float(c.steer) * float(c.v) * float(c.v) / 13.0, -0.55, 0.55)
	return (c.xf as Transform3D) * Transform3D(Basis(Vector3.BACK, lado), Vector3.ZERO)


func _draw_riders(motos: Array) -> void:
	for i in maxi(motos.size(), _riders.size()):
		if i >= motos.size():
			_riders[i].visible = false
			_riders[i].process_mode = Node.PROCESS_MODE_DISABLED
			continue
		if i >= _riders.size():
			_rider(i)
		TrafficKit.monta(_riders[i], motos[i].m, _echada(motos[i]))


func _draw_all() -> void:
	var by := {}
	for c: Dictionary in list:
		if not by.has(c.m):
			by[c.m] = []
		by[c.m].append(c)
	_draw_riders(list.filter(func(c: Dictionary) -> bool: return c.has("moto")))
	var lit := 1.0 if world.sky.dark() else 0.0
	var cam := get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam else world.focus()
	var look := -cam.global_basis.z if cam else Vector3.ZERO
	var shade: float = GraphicsSettings.profile.shadow_dist
	var crew: Array = [[], [], [], []]
	var reach := 26.0 if GraphicsSettings.level == 0 else 42.0
	for m: String in by:
		if not _mm.has(m):
			_mm[m] = [_multi(m, true), _multi(m, false)]
			_seats[m] = TrafficKit.seat(m)
		# Cerca con sombra, lejos sin sombra; lo que quedo atras de la camara no se dibuja
		var near: Array = []
		var far: Array = []
		for c: Dictionary in by[m]:
			var v: Vector3 = c.xf.origin - eye
			var d := v.length()
			if d > 26.0 and v.dot(look) < -c.len:
				continue
			(near if d < shade else far).append(c)
			if d < reach and not c.has("left") and _seats.get(m) != null:
				crew[c.who].append((c.xf as Transform3D) * (_seats[m] as Transform3D))
		_put(_mm[m][0], near, lit)
		_put(_mm[m][1], far, lit)
	_draw_crew(crew)
	for m: String in _mm:
		if not by.has(m):
			_mm[m][0].visible = false
			_mm[m][1].visible = false


## Conductores: cuatro personas repartidas entre los autos cercanos.
var _seats: Dictionary = {}
var _crew: Array[MultiMeshInstance3D] = []
func _draw_crew(crew: Array) -> void:
	if _crew.is_empty():
		for k in TrafficKit.DRIVERS:
			var mi := Models.multi(TrafficKit.driver(k), [Transform3D.IDENTITY])
			mi.multimesh.instance_count = 0
			mi.multimesh.instance_count = 12
			mi.layers = 2
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(mi)
			_crew.append(mi)
	for k in TrafficKit.DRIVERS:
		var n := mini(crew[k].size(), 12)
		_crew[k].visible = n > 0
		if n == 0:
			continue
		var mm := _crew[k].multimesh
		mm.visible_instance_count = n
		var box := AABB(crew[k][0].origin, Vector3.ZERO)
		for i in n:
			mm.set_instance_transform(i, crew[k][i])
			box = box.expand(crew[k][i].origin)
		mm.custom_aabb = box.grow(1.6)


func _multi(m: String, near: bool) -> MultiMeshInstance3D:
	var mi := Models.multi(Lod.of(TrafficKit.mesh(m)), [Transform3D.IDENTITY], [Color.WHITE], [Color.BLACK])
	mi.multimesh.instance_count = 0
	mi.multimesh.instance_count = 16
	mi.layers = 2
	mi.visible = false
	if near and TrafficKit.es_moto(m): mi.lod_bias = 4.0      # son finas: el recorte automatico les hace las ruedas cuadradas
	if not near:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _put(mi: MultiMeshInstance3D, cars: Array, lit: float) -> void:
	var n := mini(cars.size(), 16)
	mi.visible = n > 0
	if n == 0:
		return
	var mm := mi.multimesh
	mm.visible_instance_count = n
	var box := AABB(cars[0].xf.origin, Vector3.ZERO)
	for i in n:
		var c: Dictionary = cars[i]
		mm.set_instance_transform(i, _echada(c) if c.has("moto") else c.xf)
		mm.set_instance_color(i, Color(c.col, c.roll))
		mm.set_instance_custom_data(i, Color(c.brake, lit + 0.4 * c.steer, c.turn if c.stun <= 0.0 else (1.0 if fmod(clock, 0.8) < 0.4 else -1.0), c.dirt))
		box = box.expand(c.xf.origin)
	mm.custom_aabb = box.grow(9.0)      # ajustada: sirve para descartar el grupo y para elegir el nivel de detalle


func _assign_bodies(p: Vector3) -> void:
	var near := list.duplicate()
	near.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.xf.origin.distance_squared_to(p) < y.xf.origin.distance_squared_to(p))
	# Cada auto conserva su cuerpo: pasarlo de uno a otro es un salto, y el motor lo cobra como un golpe a esa velocidad.
	var want: Array = []
	for i in mini(BODIES, near.size()):
		if near[i].xf.origin.distance_to(p) < 60.0:
			want.append(near[i])
	var libres: Array[AnimatableBody3D] = []
	for b in _bodies:
		var k := -1
		if b.has_meta("car"):
			var mio: Dictionary = b.get_meta("car")
			for i in want.size():
				if is_same(want[i], mio):
					k = i
					break
		if k < 0:
			_soltar(b)
			libres.append(b)
			continue
		_mover(b, want[k])
		want.remove_at(k)
	for c: Dictionary in want:
		var b: AnimatableBody3D = libres.pop_back()
		var s := b.get_child(0) as CollisionShape3D
		(s.shape as BoxShape3D).size = Vector3(c.w, c.h, c.len)
		s.position.y = c.h * 0.5 + 0.12
		b.set_meta("car", c)
		b.set_meta("desde", Engine.get_physics_frames() + 2)
		_mover(b, c)
	for i in _voice.size():
		var a := _voice[i]
		if i < near.size() and near[i].xf.origin.distance_to(p) < 45.0 and near[i].v > 1.0:
			if not a.playing:
				a.play(randf() * 0.5)
			a.global_position = near[i].xf.origin
			a.volume_db = -14.0 + near[i].v * 0.5
			a.pitch_scale = 0.7 + near[i].v * 0.03
		else:
			a.volume_db = -80.0


func _mover(b: AnimatableBody3D, c: Dictionary) -> void:
	if b.global_position.distance_squared_to(c.xf.origin) > 16.0:      # salto (barrio nuevo, vuelta del recorrido)
		b.collision_layer = 0
		b.set_meta("desde", Engine.get_physics_frames() + 2)
	b.global_transform = c.xf
	b.constant_linear_velocity = c.free.v if c.has("free") else -c.xf.basis.z * c.v
	if b.collision_layer == 0 and Engine.get_physics_frames() >= int(b.get_meta("desde", 0)):
		b.collision_layer = 2


func _soltar(b: AnimatableBody3D) -> void:
	b.collision_layer = 0
	if b.has_meta("car"):
		b.global_position = Vector3(0, -200, 0)
		b.remove_meta("car")


## Suelta ya el cuerpo solido de un auto que se saca de la lista.
func unbody(c: Dictionary) -> void:
	for b in _bodies:
		if b.has_meta("car") and is_same(b.get_meta("car"), c):
			_soltar(b)


## El jugador le pego a un auto: sale empujado segun la velocidad que traia. Lo llama el mundo al detectar el impacto.
func bump(at: Vector3, vel := Vector3.ZERO, strength := 2.0, mass := 1300.0) -> bool:
	for c: Dictionary in list:
		if c.xf.origin.distance_to(at) < c.len * 0.5 + 2.6:
			var vc: Vector3 = c.free.v if c.has("free") else -c.xf.basis.z * float(c.v)
			var n: Vector3 = ((c.xf.origin - at) * Vector3(1, 0, 1)).normalized()
			var dir := (vel - vc) * Vector3(1, 0, 1)
			var hit := maxf(strength, dir.dot(n)) if dir.length() > 0.5 else strength
			var way := (n + dir.normalized() * 1.5).normalized() if dir.length() > 0.5 else n
			crash.push(c, way * hit * clampf(1.5 * mass / (mass + Crash._mass(c) * 105.0), 0.25, 1.1), at)
			AudioManager.at(self, "horn", c.xf.origin, 0.0, 0.9, 60.0)
			return true
	return false


func clear_near(p: Vector3, r: float) -> void:
	list = list.filter(func(c: Dictionary) -> bool: return c.xf.origin.distance_to(p) > r)

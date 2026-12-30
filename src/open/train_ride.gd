class_name TrainRide
extends Node3D
## Viaje en tren: boleto, anden, vagon por dentro con pasajeros, tunel mientras se arma la otra zona y llegada al anden de destino.

const RUN := 330.0               ## metros que se ven antes y despues del tunel
const TUNNEL := 5.0              ## segundos de tunel, como minimo
const LIMBO := Vector3(40, -18, -100)      ## donde esta el tubo mientras se cambia de zona
const CAMPO := Vector3(-3200, 1400, 0)     ## el paisaje del shinkansen, lejos de todo
const PASEO := 14.0              ## segundos de campo, como minimo
const CAR := 2                   ## vagon en el que se viaja

var world: OpenWorld
var ride: Ride
var ticket := {}                 ## {to, name}
var step := ""                   ## "", wait, out, dark, in, stop
var line: RailLine               ## la linea por la que voy
var _t := 0.0
var _cabin: Node3D
var _tube: Node3D
var _yaw := 0.0
var _busy := false
var _folk: Array = []
var _hum: AudioStreamPlayer
var _seat := Vector3(1.02, 0.55, 3.6)


func setup(w: OpenWorld, r: Ride) -> void:
	world = w
	ride = r
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hum = AudioStreamPlayer.new()
	_hum.bus = "Ambient"
	_hum.stream = AudioManager.sound("roll", true)
	_hum.volume_db = -80.0
	add_child(_hum)


## Linea de la zona donde estoy.
func here() -> RailLine:
	return world.shib.rail if world.in_tokyo() else world.metro


static func name_of(z: String) -> String: return RailLine.at(z).name


static func fare(a: String, b: String) -> float:
	if a == "pais":      # desde el campo se cobra como desde el lugar de al lado
		return Life.yen(4600.0)
	if ShibuyaPlan.is_far(a) or ShibuyaPlan.is_far(b):
		return Life.yen({"fuji": 4600.0, "yotsuya": 900.0, "kamakura": 1500.0, "yokohama": 900.0, "suwa": 6200.0, "sapporo": 27000.0, "otaru": 27800.0, "fukuoka": 23000.0, "hiroshima": 19000.0, "onomichi": 18000.0}.get(b if ShibuyaPlan.is_far(b) else a, 14000.0))
	return Transit.TRAIN_FARE if a == "" or b == "" else 3.0


## Minutos de mas que tarda un tren con el tifon encima.
static func demora() -> float: return roundf(Life.tifon() * 8.0) * 10.0


func on_platform() -> bool:
	var l := here()
	if l == null or l.mine < 0:
		return false
	var p := world.walker.global_position
	return p.distance_to(l.stand) < 60.0 and p.y > l.stand.y - 1.2


# --------------------------------------------------------------- acciones

func use(d: Dictionary) -> void:
	match String(d.get("what", "")):
		"up": _lift(true)
		"down": _lift(false)
		"board": _board()


## Compra el boleto y lleva al anden: el proximo tren llega enseguida.
func buy(z: String) -> void:
	if world.fleet.driving or world.jobs.active():
		Life.notify("Ahora no podés tomar el tren", "Bajá del vehículo o terminá el turno.", "warn")
		return
	if _busy or not step in ["", "wait"]:      # un segundo toque mientras se abre la puerta cobraba otra vez
		return
	if step == "wait" and ticket.get("to", "") == z:
		world.ui.close()
		Life.notify("Ya tenés boleto a " + name_of(z), "El tren llega en un momento. Acercate a la puerta cuando pare.", "good")
		return
	if not Life.bank.pay(fare(world.zone, z), "Tren a " + name_of(z)):
		return
	if step == "wait" and ticket.has("pago"):      # cambia de destino antes de subir: se le devuelve el boleto que no uso
		Life.bank.earn(ticket.pago, "Devolución: tren a " + name_of(ticket.to))
	if ShibuyaPlan.is_far(z) or ShibuyaPlan.is_far(world.zone):
		_express(z)
		return
	ticket = {"to": z, "pago": fare(world.zone, z)}
	step = "wait"
	world.ui.close()
	if not on_platform():
		await _lift(true)
	here().hurry(14.0)
	Life.notify("Boleto a " + name_of(z), "El tren llega en un momento. Acercate a la puerta cuando pare.", "good")


## Shinkansen: sale de cualquier lado, cruza el campo con el Fuji de fondo mientras se arma el destino, y deja en la estacion.
var far := false
func _express(z: String) -> void:
	if _busy:
		return
	_busy = true
	far = true
	ticket = {"to": z}
	world.ui.close()
	AudioManager.ui("bus_door", -4.0)
	await world.ui.fade(func() -> void:
		var from: String = world.insides.at
		if world.insides.is_flat():
			world.insides.leave_flat()
		world.insides.at = ""
		world.walker.stand()
		world.on_place(from, "")
		ride.state = "train"
		world.walker.hide_away(true)
		world._load_around(CAMPO)
		world.walker.global_position = CAMPO
		_build_cabin()
		_cabin.global_transform = Transform3D(Basis.IDENTITY, CAMPO)
		_tube = Paisaje.new()
		add_child(_tube)
		_tube.global_position = CAMPO
		ride._ride(9.0)
		ride._view = maxi(world.cam.mode, 0) if world.cam.mode != WorldCamera.Mode.FIRST else 0
		world.cam.set_mode(WorldCamera.Mode.FIRST)
		world.cam.pitch = -0.02
		_turn_cam()
		_hum.play()
		_t = 0.0
		step = "dark", 0.3)
	_busy = false
	var w: Dictionary = ShibuyaPlan.infos.get(z, {"name": "Ciudad Neón", "jp": "中央駅"})
	Life.notify("Shinkansen a " + w.name, "%s  ·  %s" % [w.jp, "Mirá por la ventanilla: hoy se ve el Fuji." if demora() < 1.0 else "Demora de %d minutos por el tifón." % int(demora())], "good")


func _end_express() -> void:
	_busy = true
	await world.ui.fade(func() -> void:
		var z: String = ticket.to
		_clear()
		ride.state = ""
		ride._leave(_land(z), _face(z))
		world.teleport(_land(z), _face(z))
		Life.advance(95.0 + demora())
		world.sky.snap(Life.hour(), Life.weather())
		ride.to_name = name_of(z)
		ride._arrived(), 0.6, _land(ticket.to), "Llegando a %s…" % name_of(ticket.to))
	_busy = false


func _lift(up: bool) -> void:
	if _busy:
		return
	_busy = true
	var l := here()
	AudioManager.at(world, "lift", world.walker.global_position, -6.0)
	await world.ui.fade(func() -> void:
		var from: String = world.insides.at
		if world.insides.is_flat():
			world.insides.leave_flat()
		world.insides.at = ""
		world.walker.stand()
		if up:
			var x := l.spot(l.station.u, 0.0)
			world.walker.place(l.lift_top, atan2(x.basis.x.x, x.basis.x.z))
		else:
			world.walker.place(_foot(l) + Vector3.UP * 0.25, 0.0)
		world.cam.behind()
		world.on_place(from, "")
		world.sectors.build_now(world.walker.global_position), 0.25)
	_busy = false


## Lugar libre en la vereda junto al ascensor.
func _foot(l: RailLine) -> Vector3:
	for r: float in [1.9, 2.6, 3.4]:
		for k in 8:
			var p := l.lift_low + Basis(Vector3.UP, k * TAU / 8.0) * Vector3(0, 0, r)
			p.y = l.ground_y(p.x, p.z)
			if world.surface_at(p) != "asphalt" and not ride._blocked(p):
				return p
	return l.lift_low + Vector3(0, 0, 2.0)


func _board() -> void:
	var l := here()
	if step != "wait" or ticket.is_empty() or not l.dwelling():
		return
	line = l
	line.aboard = true
	step = "out"
	ride.state = "train"
	AudioManager.ui("bus_door", -4.0)
	world.walker.hide_away(true)
	_build_cabin()
	ride._ride(9.0)
	ride._view = maxi(world.cam.mode, 0) if world.cam.mode != WorldCamera.Mode.FIRST else 0
	world.cam.set_mode(WorldCamera.Mode.FIRST)
	world.cam.pitch = -0.03
	world.cam.yaw = look_yaw()
	ride._yaw = world.cam.yaw
	_hum.play()


# --------------------------------------------------------------- textos de accion

func prompts(o: Array, p: Vector3) -> void:
	var l := here()
	if l == null or l.mine < 0 or _busy:
		return
	if p.distance_to(l.lift_low) < 3.4 and p.y < l.lift_top.y - 2.0:
		o.append({"text": "Subir al andén", "act": "ride", "data": {"do": "train", "what": "up"}, "pos": l.lift_low, "d": 0.6, "pri": 1})
	if not on_platform():
		return
	if step == "wait" and not ticket.is_empty():
		if l.dwelling():
			o.append({"text": "Subir al tren a " + name_of(ticket.to), "act": "ride", "data": {"do": "train", "what": "board"}, "pos": p, "d": 0.0, "pri": 0})
	elif step == "" or ticket.is_empty():
		o.append({"text": "Comprar un boleto", "act": "travel", "data": {}, "pos": p, "d": 0.5, "pri": 0})
	if p.distance_to(l.lift_top) < 4.0:
		o.append({"text": "Bajar a la calle", "act": "ride", "data": {"do": "train", "what": "down"}, "pos": l.lift_top, "d": 0.4, "pri": 1})


func riding_prompts(o: Array) -> void:
	if step != "stop":
		o.append({"text": "Saltear el viaje", "act": "ride", "data": {"do": "skip"}, "d": 0.0, "pri": 0})
	if step in ["out", "in"] or far and step == "dark":
		o.append({"text": "Ver desde afuera" if world.cam.mode == WorldCamera.Mode.FIRST else "Volver al asiento", "act": "ride", "data": {"do": "view"}, "d": 0.0, "pri": 1})


# --------------------------------------------------------------- viaje

func seat_at() -> Vector3:
	if world.cam.mode != WorldCamera.Mode.FIRST:
		return _cabin.global_transform * Vector3(0, 2.6, 0) if _cabin else global_position
	return _cabin.global_transform * (_seat + Vector3(0, -0.42, 0)) if _cabin else global_position


## Mira por la ventana de enfrente, un poco hacia adelante.
func look_yaw() -> float:
	if _cabin == null:
		return 0.0
	var f := _cabin.global_transform.basis * (Vector3(-0.86, 0, -0.5) if world.cam.mode == WorldCamera.Mode.FIRST else Vector3(0, 0, -1))
	return atan2(-f.x, -f.z)


func on_rails() -> bool: return step in ["out", "in"]
func dark() -> bool: return step == "dark" and not far


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	if step == "wait":
		if world.fleet.driving:
			step = ""
			ticket = {}
		return
	if step == "" or _busy:
		return
	_t += dt
	var v := 13.5
	match step:
		"out":
			_cabin.global_transform = line.car_xf(CAR)
			v = line.speed()
			var e: Array = line.trains[line.mine]
			var u := line.progress(e, line.since(e))
			if u > line.halt(e) + RUN or u > float(e[4].len) - 30.0:
				_go_dark()
		"dark":
			if far:
				_cabin.global_transform = Transform3D(Basis.IDENTITY, CAMPO)
			else:
				_cabin.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), LIMBO)
			for c: Node3D in _tube.get_children() if not far else []:
				if c.has_meta("quieto"):
					continue
				c.position.z = fposmod(c.position.z + 24.0 * dt + 30.0, 60.0) - 30.0
			v = 18.0
			var z: String = ticket.to
			if z != "" and not world.ward_ready(z):
				world.pronto = z
				world._beside(world.walker.global_position)
			elif _t > (PASEO if far else TUNNEL):
				if far:
					_end_express()
				else:
					_come_out()
		"in":
			_cabin.global_transform = line.car_xf(CAR)
			v = line.speed()
			if line.dwelling() and line.dwell_left() < RailLine.DWELL - 1.2:
				_arrive()
	if not is_instance_valid(_cabin):
		return
	_cabin.rotate_object_local(Vector3.FORWARD, sin(Time.get_ticks_msec() * 0.0021) * 0.0012 * v / 13.5)
	_hum.volume_db = lerpf(-34.0, -13.0 if step == "dark" else -18.0, clampf(v / 13.5, 0.0, 1.0))
	_hum.pitch_scale = clampf(0.5 + v / 26.0, 0.5, 1.4)


func _go_dark() -> void:
	_busy = true
	await world.ui.fade(func() -> void:
		if ride._view >= 0 and world.cam.mode != WorldCamera.Mode.FIRST:
			world.cam.set_mode(WorldCamera.Mode.FIRST)
		_build_tube()
		step = "dark"
		_t = 0.0
		_cabin.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), LIMBO)
		_tube.global_transform = _cabin.global_transform
		world.walker.global_position = LIMBO
		if world.in_tokyo():
			world._load_around(LIMBO)
		_turn_cam(), 0.05)
	_busy = false


func _turn_cam() -> void:
	world.cam.yaw = look_yaw()
	ride._yaw = world.cam.yaw
	ride._follow = 9.0


func _come_out() -> void:
	_busy = true
	await world.ui.fade(func() -> void:
		var z: String = ticket.to
		var s: Dictionary = RailLine.at(z)
		world.walker.global_position = _land(z)
		world._load_around(_land(z))
		line = here()
		var e: Array = line.trains[line.mine]
		line.put(maxf(line.halt(e) - RUN, RailLine.LONG + 4.0))
		line.move(line._t, world.walker.global_position)
		step = "in"
		_t = 0.0
		_cabin.global_transform = line.car_xf(CAR)
		world.walker.global_position = seat_at()
		world._load_around(world.walker.global_position)
		_tube.queue_free()
		_tube = null
		world.traffic.prime(line.stand)
		world.crowd.prime(line.stand)
		Life.advance(maxf(0.0, (Transit.TRAIN_MIN if z == "" else 9.0) - 3.0) + demora())
		world.sky.snap(Life.hour(), Life.weather())
		_turn_cam()
		Life.notify("Próxima estación: " + s.name, String(s.jp)), 0.15)
	_busy = false


static func _land(z: String) -> Vector3:
	return Transit.TRAIN if z == "" else ShibuyaPlan.arrival(z)


## Al bajar se mira al lugar mas conocido.
static func _face(z: String) -> float:
	var m: Array = ShibuyaPlan.infos.get(z, {}).get("mira", [0.0, 0.0])
	return atan2(-float(m[0]), -float(m[1])) if m[0] or m[1] else 0.0


func _arrive() -> void:
	step = "stop"
	AudioManager.ui("bus_door", -4.0)
	var l := line
	var z: String = ticket.to
	_clear()
	var x := l.spot(l.station.u, RailLine.IN + 1.6, RailLine.FLOOR)
	ride.state = ""
	ride._leave(x.origin, atan2(x.basis.x.x, x.basis.x.z))
	ride.to_name = name_of(z)
	ride._arrived()


func _clear() -> void:
	world.pronto = ""
	step = ""
	far = false
	if is_instance_valid(line):
		line.aboard = false
	ticket = {}
	_hum.stop()
	for n: Node3D in [_cabin, _tube]:
		if is_instance_valid(n):
			n.queue_free()
	_cabin = null
	_tube = null
	_folk = []


func skip() -> void:
	if _busy or step == "":
		return
	_busy = true
	await world.ui.fade(func() -> void:
		var z: String = ticket.to
		var early := step in ["out", "dark"]
		_clear()
		ride.state = ""
		ride._leave(_land(z), _face(z))
		world.teleport(_land(z), _face(z))
		if early:
			Life.advance(Transit.TRAIN_MIN if z == "" else 9.0)
		world.sky.snap(Life.hour(), Life.weather())
		ride.to_name = name_of(z)
		ride._arrived(), 0.6, _land(ticket.to), "Llegando a %s…" % name_of(ticket.to))
	_busy = false


# --------------------------------------------------------------- vagon y tunel

func _build_cabin() -> void:
	if is_instance_valid(_cabin):
		_cabin.queue_free()
	_cabin = Node3D.new()
	add_child(_cabin)
	if line:      # el shinkansen sale de cualquier lado: no hay linea ni anden
		_cabin.global_transform = line.car_xf(CAR)
	var n := MeshInstance3D.new()
	n.mesh = Models.train_inside()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cabin.add_child(n)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.4, 1.6)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.35 if world.sky.dark() else 0.0
	lamp.shadow_enabled = false
	lamp.light_color = Color(0.96, 0.97, 1.0)
	_cabin.add_child(lamp)
	_seat_folk()


## Otros pasajeros: se suman de a uno por cuadro para no trabar.
func _seat_folk() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var c := _cabin
	for e: Array in [[-1.0, 4.5, "sit"], [-1.0, 1.9, "sit"], [1.0, 1.9, "sit"], [-1.0, -2.0, "sit"], [1.0, -3.0, "sit"], [-1.0, -8.3, "sit"]].slice(0, [3, 4, 5, 6][GraphicsSettings.level]):
		await get_tree().process_frame
		if not is_instance_valid(c) or c != _cabin:
			return
		var h := Human.create(Look.random_look(r), true)
		c.add_child(h)
		h.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 * e[0]), Vector3(1.02 * e[0], SIT_Y, e[1]))
		h.play(e[2])
		h.set_shadow(false)
		_folk.append(h)


const SIT_Y := 0.55


func _build_tube() -> void:
	_tube = Node3D.new()
	add_child(_tube)
	var con := MeshBuffer.new()
	for k in 10:      # tubo cerrado, visto de adentro
		var a := k * TAU / 10.0
		con.box(Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * 4.3 + Vector3(0, 1.6, 0)), Vector3(0.2, 2.9, 90.0), Color(0.022, 0.022, 0.026), true)
	for s: float in [-1.0, 1.0]:
		con.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 45.0 * s)), Vector3(9, 9, 0.2), Color(0.02, 0.02, 0.02), true)
		con.box(Transform3D(Basis.IDENTITY, Vector3(3.6 * s, 0.9, 0)), Vector3(0.12, 0.12, 90.0), Color(0.10, 0.10, 0.10), true)
	var n := MeshInstance3D.new()
	n.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): con})
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tube.add_child(n)
	n.set_meta("quieto", true)
	for i in 10:
		var b := MeshBuffer.new()
		for s: float in [-1.0, 1.0]:
			b.box(Transform3D(Basis.IDENTITY, Vector3(3.9 * s, 2.6, 0)), Vector3(0.08, 0.22, 1.3), Color(1.0, 0.86, 0.6), true)
		var l := MeshInstance3D.new()
		l.mesh = Models.mesh_from({WorldMaterials.get_role("emit"): b})
		l.position.z = -30.0 + i * 6.0
		_tube.add_child(l)

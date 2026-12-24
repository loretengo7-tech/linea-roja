class_name TrainRide
extends Node3D
## Viaje en tren: boleto, anden, vagon por dentro con pasajeros, tunel mientras se arma la otra zona y llegada al anden de destino.

const RUN := 330.0               ## metros que se ven antes y despues del tunel
const TUNNEL := 5.0              ## segundos de tunel, como minimo
const LIMBO := Vector3(40, -18, -100)      ## donde esta el tubo mientras se cambia de zona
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


static func name_of(z: String) -> String: return RailLine.STATIONS[z].name


static func fare(a: String, b: String) -> float: return Transit.TRAIN_FARE if a == "" or b == "" else 3.0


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
	if not Life.bank.pay(fare(world.zone, z), "Tren a " + name_of(z)):
		return
	ticket = {"to": z}
	step = "wait"
	world.ui.close()
	if not on_platform():
		await _lift(true)
	here().hurry(14.0)
	Life.notify("Boleto a " + name_of(z), "El tren llega en un momento. Acercate a la puerta cuando pare.", "good")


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
	if step in ["out", "in"]:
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


func dark() -> bool: return step == "dark"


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
			_cabin.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), LIMBO)
			for c: Node3D in _tube.get_children():
				if c.has_meta("quieto"):
					continue
				c.position.z = fposmod(c.position.z + 24.0 * dt + 30.0, 60.0) - 30.0
			v = 18.0
			var z: String = ticket.to
			if z != "" and not world.ward_ready(z):
				world._prepare(z)
				world.shib.work(6.0)
			elif _t > TUNNEL:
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
		var s: Dictionary = RailLine.STATIONS[z]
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
		Life.advance(maxf(0.0, (Transit.TRAIN_MIN if z == "" else 9.0) - 3.0))
		world.sky.snap(Life.hour(), Life.weather())
		_turn_cam()
		Life.notify("Próxima estación: " + s.name, String(s.jp)), 0.15)
	_busy = false


static func _land(z: String) -> Vector3:
	return Transit.TRAIN if z == "" else ShibuyaPlan.arrival(z)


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
	step = ""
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
		ride._leave(_land(z), 0.0)
		world.teleport(_land(z))
		if early:
			Life.advance(Transit.TRAIN_MIN if z == "" else 9.0)
		world.sky.snap(Life.hour(), Life.weather())
		ride.to_name = name_of(z)
		ride._arrived(), 0.6)
	_busy = false


# --------------------------------------------------------------- vagon y tunel

func _build_cabin() -> void:
	if is_instance_valid(_cabin):
		_cabin.queue_free()
	_cabin = Node3D.new()
	add_child(_cabin)
	_cabin.global_transform = line.car_xf(CAR)
	var wall := MeshBuffer.new()
	var steel := MeshBuffer.new()
	var soft := MeshBuffer.new()
	var glow := MeshBuffer.new()
	var hl := ShibKit.CAR_L * 0.5 - 0.3
	var at := func(p: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, p)
	var cream := _c(0.80, 0.79, 0.75)
	var green := _c(0.16, 0.36, 0.13)
	wall.box(at.call(Vector3(0, 0.50, 0)), Vector3(2.82, 0.08, hl * 2.0), _c(0.33, 0.33, 0.35), true)
	wall.box(at.call(Vector3(0, 2.98, 0)), Vector3(2.82, 0.06, hl * 2.0), _c(0.86, 0.86, 0.84), true)
	for s: float in [-1.0, 1.0]:
		wall.box(at.call(Vector3(1.38 * s, 0.90, 0)), Vector3(0.05, 0.72, hl * 2.0), cream, true)
		wall.box(at.call(Vector3(1.38 * s, 2.70, 0)), Vector3(0.05, 0.56, hl * 2.0), cream, true)
		for q: float in [-1.0, 1.0]:
			wall.box(at.call(Vector3(1.38 * s, 1.83, q * (hl - 0.65))), Vector3(0.05, 1.18, 1.3), cream, true)
		for d in 4:
			var z := -7.2 + d * 4.8
			for q: float in [-0.76, 0.76]:
				wall.box(at.call(Vector3(1.38 * s, 1.83, z + q)), Vector3(0.05, 1.18, 0.24), cream, true)
				steel.box(at.call(Vector3(1.24 * s, 1.72, z + q * 1.12)), Vector3(0.035, 2.4, 0.035), _c(0.8, 0.8, 0.82), true)
			for q: float in [-0.02, 0.02]:      # hojas de la puerta con su vidrio
				wall.box(at.call(Vector3(1.37 * s, 1.83, z + q)), Vector3(0.04, 1.18, 0.05), _c(0.6, 0.6, 0.6), true)
			glow.box(at.call(Vector3(1.33 * s, 2.74, z)), Vector3(0.02, 0.24, 0.62), Color(0.10, 0.22, 0.16), true)
			if d < 3:
				var m := z + 2.4
				soft.box(at.call(Vector3(1.12 * s, 0.93, m)), Vector3(0.52, 0.14, 2.9), green, true)
				soft.box(at.call(Vector3(1.32 * s, 1.18, m)), Vector3(0.10, 0.46, 2.9), green, true)
				wall.box(at.call(Vector3(1.14 * s, 0.70, m)), Vector3(0.44, 0.32, 2.9), cream.darkened(0.25), true)
				steel.box(at.call(Vector3(1.0 * s, 2.42, m)), Vector3(0.035, 0.035, 2.9), _c(0.8, 0.8, 0.82), true)
				steel.box(at.call(Vector3(1.22 * s, 2.36, m)), Vector3(0.30, 0.03, 2.8), _c(0.7, 0.7, 0.72), true)
				for k in 5:                  # manijas colgantes
					var hz := m - 1.2 + k * 0.6
					steel.box(at.call(Vector3(0.62 * s, 2.52, hz)), Vector3(0.025, 0.34, 0.02), _c(0.85, 0.82, 0.7), true)
					steel.box(at.call(Vector3(0.62 * s, 2.32, hz)), Vector3(0.02, 0.11, 0.13), _c(0.93, 0.92, 0.88), true)
				for k in 2:                  # afiches
					var c: Color = [_c(0.9, 0.42, 0.40), _c(0.32, 0.55, 0.85), _c(0.95, 0.75, 0.30), _c(0.55, 0.78, 0.55), _c(0.80, 0.55, 0.85)][(d * 2 + k + int(s + 1.0)) % 5]
					wall.box(at.call(Vector3(1.34 * s, 2.70, m - 0.7 + k * 1.4)), Vector3(0.02, 0.36, 1.1), c, true)
					wall.box(at.call(Vector3(1.325 * s, 2.64, m - 0.7 + k * 1.4)), Vector3(0.02, 0.06, 0.8), _c(0.97, 0.97, 0.95), true)
		steel.box(at.call(Vector3(0.62 * s, 2.70, 0)), Vector3(0.035, 0.035, hl * 2.0 - 0.6), _c(0.8, 0.8, 0.82), true)
		glow.box(at.call(Vector3(0.45 * s, 2.935, 0)), Vector3(0.16, 0.03, hl * 2.0 - 1.2), Color(0.42, 0.43, 0.44), true)
	for q: float in [-1.0, 1.0]:
		wall.box(at.call(Vector3(0, 1.74, q * hl)), Vector3(2.82, 2.5, 0.06), cream.darkened(0.08), true)
		wall.box(at.call(Vector3(0, 1.5, q * (hl - 0.05))), Vector3(0.8, 1.95, 0.05), _c(0.62, 0.63, 0.65), true)
	for e: Array in [["matte", wall], ["metal", steel], ["fabric", soft], ["emit", glow]]:
		var n := MeshInstance3D.new()
		n.mesh = Models.mesh_from({WorldMaterials.get_role(e[0]): e[1]})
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


## Color pintado (como se ve) a valor de luz, un poco apagado: adentro no pega el sol.
static func _c(r: float, g: float, b: float) -> Color: return Color(r, g, b).srgb_to_linear() * 0.62


## Otros pasajeros: se suman de a uno por cuadro para no trabar.
func _seat_folk() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var c := _cabin
	for e: Array in [[-1.0, 4.4, "sit"], [-1.0, 1.4, "sit"], [1.0, 1.5, "sit"], [-1.0, -2.0, "sit"], [1.0, -3.0, "sit"], [-1.0, -6.4, "sit"]].slice(0, [3, 4, 5, 6][GraphicsSettings.level]):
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

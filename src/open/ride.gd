class_name Ride
extends Node3D
## Viajar como pasajero viendo el camino: el taxi que viene a buscarte y el tren. Siempre se puede saltear.

signal changed

const HOLD := 90.0                 ## segundos que el taxi espera

var world: OpenWorld
var on := false                    ## voy arriba de algo
var state := ""                    ## "", come, wait, ride, drop, gone, y del tren: train
var cab: Cab
var to := Vector3.ZERO
var to_name := ""
var cost := 0.0
var train: TrainRide
var air: AirRide
var _t := 0.0
var _seat: Human
var _follow := 0.0                 ## hace cuanto que no se mueve la camara con el dedo
var _yaw := 0.0
var _view := -1
var _fading := false


func setup(w: OpenWorld) -> void:
	world = w
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	train = TrainRide.new()
	train.name = "Tren"
	add_child(train)
	train.setup(w, self)
	air = AirRide.new()
	air.name = "Avion"
	add_child(air)
	air.setup(w, self)


# --------------------------------------------------------------- taxi

## Pide un taxi hasta `p`. Devuelve si pudo salir uno; si no hay calle cerca se viaja como antes.
func call_taxi(p: Vector3, name_: String, price: float) -> bool:
	if on or state in ["come", "wait"]:
		Life.notify("Ya hay un taxi en camino", "Espéralo en la vereda." if state == "come" else "Te está esperando.", "warn")
		return true
	var me := world.walker.global_position
	var path := _strip(world.find_route(me, p), me, p)
	if path.size() < 2 or StreetGraph.length(path) < 30.0:
		return false
	var start := _start_for(me, path)
	if start.is_empty():
		return false
	if cab:
		cab.queue_free()
	cab = Cab.new()
	add_child(cab)
	var r := RandomNumberGenerator.new()
	r.randomize()
	var look := Look.random_look(r)
	cab.setup(world, "Taxi", look, "taxi_neo", 0.5, "e0a010")
	cab.take(start, me)
	to = p
	to_name = name_
	cost = price
	state = "come"
	_t = 0.0
	Life.notify("Taxi en camino", "Llega en %d segundos. Esperalo en la vereda." % maxi(5, int(cab.rest() / 9.0)), "good")
	changed.emit()
	return true


## El camino sin las puntas a pie: solo la parte por la calle.
static func _strip(r: PackedVector3Array, a: Vector3, b: Vector3) -> PackedVector3Array:
	var o := r.duplicate()
	if o.size() > 2 and o[0].distance_to(a) < 0.5:
		o.remove_at(0)
	if o.size() > 2 and o[o.size() - 1].distance_to(b) < 0.5:
		o.remove_at(o.size() - 1)
	return o


## Desde donde viene: a una o dos cuadras, y llegando ya en el sentido del viaje.
func _start_for(me: Vector3, path: PackedVector3Array) -> PackedVector3Array:
	var d := (path[1] - path[0]) * Vector3(1, 0, 1)
	for i in range(1, path.size()):
		d = (path[i] - path[0]) * Vector3(1, 0, 1)
		if d.length() > 6.0:
			break
	d = d.normalized()
	var best := PackedVector3Array()
	var top := -INF
	for k in 14:
		var dist := 120.0 if k % 2 == 0 else 190.0
		var from := me + Basis(Vector3.UP, (k / 2) * TAU / 7.0) * (-d * dist)
		from.y = 0.0
		if world.zone_of(from) != world.zone or ViaPlan.on(me) != ViaPlan.on(from) or world.zone == "" and not CityPlan.in_city(from) and not ViaPlan.isle_has(me):
			continue
		var r := _strip(world.find_route(from, me), from, me)
		var l := StreetGraph.length(r)
		if r.size() < 2 or l < 70.0 or l > 420.0:
			continue
		var i := r.size() - 1
		var e := Vector3.ZERO
		while i > 0 and e.length() < 6.0:
			i -= 1
			e = (r[r.size() - 1] - r[i]) * Vector3(1, 0, 1)
		var score := e.normalized().dot(d) * 200.0 - absf(l - 150.0)
		if score > top:
			top = score
			best = r
	return best


func board() -> void:
	if state != "wait" or cab == null:
		return
	if not Life.bank.pay(cost, "Taxi"):
		return
	var w := world.walker
	AudioManager.ui("car_door", -4.0)
	_seat = Human.create(Life.s.look, true)
	cab.car.add_child(_seat)
	_seat.transform = cab.car.seat_for(_seat, true)
	_seat.play("sit")
	var lamp := OmniLight3D.new()      # el tapizado es oscuro: sin esto adentro no se ve nada
	lamp.position = Vector3(0, 1.25, 0.25)
	lamp.omni_range = 1.9
	lamp.light_energy = 2.2
	lamp.light_color = Color(1.0, 0.95, 0.88)
	lamp.shadow_enabled = false
	cab.car.add_child(lamp)
	w.hide_away(true)
	_ride(6.4)
	state = "ride"
	var p := cab.global_position
	cab.take(_strip(world.find_route(p, to), p, to), to, true)
	if world.target.is_empty():
		world.set_target(to_name, to)
	changed.emit()


func _ride(far: float) -> void:
	on = true
	_view = -1
	world.cam.ride = far
	world.cam.snap()
	_follow = 9.0
	_yaw = world.cam.yaw


## Baja del taxi donde esta, del lado de la vereda.
func _out() -> void:
	var b := cab.global_basis
	var r := Vector3(-b.z.z, 0, b.z.x).normalized()
	if ShibuyaPlan.here(cab.global_position) and not ViaPlan.on(cab.global_position):
		r = -r                       # en Tokio se circula por la izquierda
	var p := cab.global_position + r * 2.0
	for k in 14:
		p = cab.global_position + r * (1.9 + k * 0.7)
		if world.surface_at(p) != "asphalt" and not _blocked(p):
			break
	if _blocked(p):
		p = cab.global_position + r * 1.9
	_leave(p, atan2(-r.x, -r.z))
	state = "gone"
	_t = 0.0
	AudioManager.ui("car_door", -4.0)
	var f := b.z
	var next := cab.global_position + f * 260.0
	var go := _strip(world.find_route(cab.global_position, next), cab.global_position, next)
	if go.size() > 1 and StreetGraph.length(go) > 40.0:
		cab.take(go, go[go.size() - 1], true)


func _blocked(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.3
	c.height = 1.5
	q.shape = c
	q.collision_mask = 1 | 2
	q.transform.origin = p + Vector3.UP * 1.2
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _leave(p: Vector3, yaw: float) -> void:
	on = false
	if is_instance_valid(_seat):
		_seat.queue_free()
	_seat = null
	world.cam.ride = 0.0
	if world.cam.mode == WorldCamera.Mode.FIRST and _view >= 0:
		world.cam.set_mode(_view)
	_view = -1
	world.walker.hide_away(false)
	world.walker.place(p + Vector3.UP * 0.25, yaw)
	world.cam.snap()
	changed.emit()


## Saltea lo que falta: funde a negro y aparece en el destino.
func skip() -> void:
	if state == "train":
		train.skip()
		return
	if state == "air":
		air.skip()
		return
	if state != "ride" or _fading:
		return
	state = "drop"
	_fading = true
	var left := cab.rest()
	cab.running = false
	await world.ui.fade(func() -> void:
		on = false
		if is_instance_valid(_seat):
			_seat.queue_free()
		_seat = null
		world.cam.ride = 0.0
		if world.cam.mode == WorldCamera.Mode.FIRST and _view >= 0:
			world.cam.set_mode(_view)
		cab.queue_free()
		cab = null
		state = ""
		world.walker.hide_away(false)
		world.teleport((world.ui._mods[2] as PagesCity)._side(to))
		Life.advance(1.0 + left / 420.0)
		world.sky.snap(Life.hour(), Life.weather())
		_arrived(), 0.6)
	_fading = false


## Corta el viaje sin moverse: lo llama el mundo al trasladar a la persona (desmayo, mision, viaje).
func drop() -> void:
	if not on:
		return
	on = false
	if is_instance_valid(_seat):
		_seat.queue_free()
	_seat = null
	world.cam.ride = 0.0
	if world.cam.mode == WorldCamera.Mode.FIRST and _view >= 0:
		world.cam.set_mode(_view)
	_view = -1
	if state == "train":
		train._clear()
	elif state == "air":
		air._clear()
	state = "gone" if cab else ""
	world.walker.hide_away(false)


func _arrived() -> void:
	Life.deed.emit("transit", {})
	Life.notify("Llegaste a " + to_name, Life.time_text(), "good")


func inside_view() -> void:
	var c := world.cam
	if c.mode == WorldCamera.Mode.FIRST:
		c.set_mode(maxi(_view, 0) if _view >= 0 else WorldCamera.Mode.NEAR)
		_view = -1
	else:
		_view = c.mode
		c.set_mode(WorldCamera.Mode.FIRST)
		c.pitch = -0.04
	_follow = 9.0
	changed.emit()


func use(d: Dictionary) -> void:
	match String(d.get("do", "")):
		"board": board()
		"skip": skip()
		"view": inside_view()
		"off":
			if state == "ride":
				state = "drop"
				cab.end = minf(cab.end, cab.u + cab.v * cab.v / (2.0 * Cab.SOFT) + 3.0)
		"cancel":
			state = "gone"
			_t = 0.0
			cab.running = true
		"train": train.use(d)
		"air": air.use_gate()
		"lado": air.otro_lado()
		"pedir": if air.cabina: air.cabina.pedir(String(d.get("q", "")))


func prompts(o: Array, p: Vector3) -> void:
	if on:
		if state == "train":
			train.riding_prompts(o)
			return
		if state == "air":
			air.riding_prompts(o)
			return
		o.append({"text": "Saltear el viaje", "act": "ride", "data": {"do": "skip"}, "d": 0.0, "pri": 0})
		o.append({"text": "Ver desde afuera" if world.cam.mode == WorldCamera.Mode.FIRST else "Mirar por la ventanilla", "act": "ride", "data": {"do": "view"}, "d": 0.0, "pri": 1})
		if state == "ride":
			o.append({"text": "Bajar acá", "act": "ride", "data": {"do": "off"}, "d": 0.0, "pri": 2})
		return
	if state == "wait" and cab.global_position.distance_to(p) < 8.0:
		o.append({"text": "Subir al taxi a %s · %s" % [to_name, Life.money(cost)], "act": "ride", "data": {"do": "board"}, "pos": cab.global_position, "d": 0.1, "pri": 0})
	train.prompts(o, p)
	air.prompts(o, p)


func obstacles(o: Array) -> void:
	if cab and state != "":
		o.append([cab.global_position, 1.0, 2.4])


func _physics_process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	if cab == null:
		return
	cab.go(dt)
	match state:
		"come":
			_t += dt
			if cab.stopped or cab.v < 0.3 and cab.global_position.distance_to(world.walker.global_position) < 14.0 and _t > 4.0:
				cab.running = false
				state = "wait"
				_t = 0.0
				Life.notify("Llegó el taxi", "Acercate para subir.", "good")
				AudioManager.at(cab, "horn", cab.global_position, -10.0)
				changed.emit()
			elif _t > 80.0:            # algo lo trabo: no se queda esperando para siempre
				state = "wait"
				cab.running = false
				var near := world.walker.global_position
				var path := _strip(world.find_route(near, to), near, to)
				if path.size() > 1:
					cab.take(path, path[0])
					cab.v = 0.0
					cab.running = false
				_t = 0.0
		"wait":
			_t += dt
			if _t > HOLD or world.fleet.driving or world.zone_of(cab.global_position) != world.zone:
				Life.notify("El taxi se fue", "No te cobró nada.")
				state = "gone"
				_t = 0.0
				cab.running = true
				changed.emit()
		"ride", "drop":
			if cab.stopped or state == "drop" and cab.v < 0.3 and not _fading:
				var there := state == "ride"
				_out()
				if there:
					_arrived()
		"gone":
			_t += dt
			if _t > 40.0 or cab.global_position.distance_to(world.focus()) > 170.0:
				cab.queue_free()
				cab = null
				state = ""


func _process(dt: float) -> void:
	if not on:
		return
	var c := world.cam
	var h := world.heading()
	if state in ["ride", "drop"] and cab:
		world.walker.global_position = cab.global_position
		if c.mode == WorldCamera.Mode.FIRST:      # los ojos, en el asiento del acompañante
			var e: Vector3 = cab.car.config.cockpit_camera
			world.walker.global_position = cab.car.global_transform * Vector3(-e.x, e.y + 0.09, e.z - 0.42) - Vector3.UP * 1.62
		h = cab.global_rotation.y + PI
	elif state == "train":
		world.walker.global_position = train.seat_at()
		h = train.look_yaw()
	elif state == "air":
		world.walker.global_position = air.seat_at()
		h = air.look_yaw()
	world.walker.facing = h
	world.walker.reset_physics_interpolation()
	# La camara acompaña el rumbo; si la muevo con el dedo, espera un rato antes de volver
	if absf(angle_difference(c.yaw, _yaw)) > 0.0015:
		_follow = -3.5
	_follow += dt
	if _follow > 0.0:
		c.yaw = lerp_angle(c.yaw, h, 1.0 - exp(-dt * 1.8 * minf(_follow, 1.0)))
	_yaw = c.yaw
	if is_instance_valid(_seat):
		_seat.visible = c.mode != WorldCamera.Mode.FIRST

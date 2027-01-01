class_name Fleet
extends Node3D
## Vehiculos con fisica del mundo: los propios, los prestados por el trabajo y los de exhibicion.
## Lee y escribe las fichas de Life.garage; la fisica es la misma que en las carreras.

signal entered(v: Vehicle)
signal exited(v: Vehicle)

const NEAR := 95.0
const FAR := 150.0

var world: Node3D
var cars: Dictionary = {}            ## uid -> Vehicle
var driving: Vehicle
var uid := ""
var borrowed: Dictionary = {}        ## ficha temporal del vehiculo de trabajo o prueba
var borrowed_why := ""
var engine_on := true
var lights := false
var auto_lights := true
var turn := 0
var rider: Human
var own: OwnGarage                   ## garaje del jugador, mientras esta armado
var shows: Dictionary = {}           ## local -> [VehicleVisual]
var km_acc := 0.0
var _hours := 0.0
var _load := 0.0
var _rough := 0.0
var _tick := 0.0
var _wake: Dictionary = {}
var _fx: VehicleFX
var _audio: VehicleAudio
var _skid: SkidMarks
var _flip := 0.0
var _scan := 0.0
var _turn_t := 0.0
var last_hit := 0.0
var smooth := 1.0                    ## calidad de manejo del turno (baja con los golpes)


func setup(w: Node3D) -> void:
	world = w
	_skid = SkidMarks.new()
	add_child(_skid)
	var none: Array[Vehicle] = []
	_skid.setup(none)


func rec(id := "") -> Dictionary:
	var k := id if id != "" else uid
	return borrowed if k == "job" else Life.garage.car(k)


func position_of(c: Dictionary) -> Vector3:
	var v: Variant = cars.get(str(int(c.uid)))
	if is_instance_valid(v):
		return v.global_position
	return Vector3(c.pos[0], c.pos[1], c.pos[2]) if c.pos.size() == 3 else Vector3.INF


# ------------------------------------------------------------- aparicion

func update(p: Vector3, dt: float) -> void:
	_scan -= dt
	if _scan > 0.0:
		return
	_scan = 0.35
	for c: Dictionary in Life.s.cars:
		var id := str(int(c.uid))
		if c.garage != "":
			if cars.has(id) and cars[id] != driving:
				_free(id)
			continue
		if c.pos.size() != 3:
			_park_new(c)
		var at := position_of(c)
		var d := at.distance_to(p)
		if not cars.has(id) and d < NEAR and world.solid_at(at) and not world.insides.is_flat():
			_spawn(c, Transform3D(Basis(Vector3.UP, float(c.yaw)), at + Vector3.UP * 0.12))
		elif cars.has(id) and d > FAR and cars[id] != driving:
			_store(id)
			_free(id)
	if borrowed_why == "stolen" and uid != "job" and cars.has("job") and cars.job.global_position.distance_to(p) > FAR:
		return_borrowed()
	for id: String in cars.keys():      # vendidos o entregados
		if id != "job" and Life.garage.car(id).is_empty() and cars[id] != driving:
			_free(id)
	Life.garage.nearby = nearest_own(world.focus(), 5.0)


func nearest_own(p: Vector3, r: float) -> String:
	var best := ""
	for id: String in cars:
		if id != "job" and cars[id].global_position.distance_to(p) < r:
			r = cars[id].global_position.distance_to(p)
			best = id
	return best


func _park_new(c: Dictionary) -> void:
	var from: Vector3 = world.focus()
	var xf := street_spot(from, VehicleRegistry.config(c.model).size.z)
	c.pos = [xf.origin.x, xf.origin.y, xf.origin.z]
	c.yaw = xf.basis.get_euler().y


## Lugar libre junto al cordon, cerca de `p`, en el sentido de circulacion.
func street_spot(p: Vector3, length := 4.8) -> Transform3D:
	if ViaPlan.on_isle(p):      # la fila libre del parador: el lugar desocupado mas cercano
		var near := Vector3.INF
		for i in 34:
			var at := Vector3(1708.2 + 2.8 * i, ViaPlan.IY + 0.05, 642.6)
			if at.distance_to(p) < near.distance_to(p) and _clear(at, 1.5):      # en bateria: alcanza con el ancho
				near = at
		return Transform3D(Basis.IDENTITY, near if near.is_finite() else Vector3(1708.2, ViaPlan.IY + 0.05, 642.6))
	if ShibuyaPlan.zone(p) == "pais":
		return _pais_spot(p, length)
	if ShibuyaPlan.here(p):
		return _shibuya_spot(p, length)
	if not CityPlan.in_city(p, 30.0) or p.z < CityPlan.Z0 - 14.0:
		return road_spot(p)
	var best := Transform3D.IDENTITY
	var score := INF
	for e: Array in world.streets.near_edges(p, 130.0):
		var a: Vector3 = CityPlan.node(e[0].x, e[0].y)
		var b: Vector3 = CityPlan.node(e[1].x, e[1].y)
		var f := (b - a).normalized()
		var r := Vector3(-f.z, 0, f.x)
		for s in [-1.0, 1.0]:
			var u := 20.0
			while u < 81.0:
				var at: Vector3 = a + f * u + r * s * 7.45
				var d: float = at.distance_to(p)
				if d < score and _clear(at, length):
					score = d
					var face: Vector3 = f * s
					best = Transform3D(Basis(Vector3.UP, atan2(-face.x, -face.z)), at + Vector3.UP * 0.05)
				u += 3.0
	return best if score < INF else Transform3D(Basis.IDENTITY, p)


## En la ruta: sobre la banquina izquierda, en el primer hueco libre.
func _pais_spot(p: Vector3, length: float) -> Transform3D:
	var s: Array = ShibuyaPlan.wards.pais.nearest_street(p)
	var t: Dictionary = Pais.tramos[s[0]]
	var i0: int = t.i0
	for i in range(t.i0, int(t.i1) + 1):
		if Pais.pts[i].distance_squared_to(s[1]) < Pais.pts[i0].distance_squared_to(s[1]):
			i0 = i
	for n in 40:
		var i := clampi(i0 + (n + 1) / 2 * (1 if n % 2 else -1), int(t.i0) + 1, int(t.i1) - 1)
		var f := (Pais.pts[i + 1] - Pais.pts[i - 1]).normalized()
		for k: float in [-1.0, 1.0]:
			var at := Pais.pts[i] + Vector3(-f.z, 0, f.x).normalized() * k * 3.9
			if ShibuyaPlan.zone(at) == "pais" and _clear(at, length):
				return Transform3D(Basis.looking_at(f * -k, Vector3.UP), at + Vector3.UP * 0.1)
	return Transform3D(Basis.IDENTITY, s[1] + Vector3.UP * 0.1)


## En Shibuya las calles son curvas: se busca sobre el cordon de cada tramo, lejos de esquinas y sendas, por la izquierda.
func _shibuya_spot(p: Vector3, length: float) -> Transform3D:
	var best := Transform3D(Basis.IDENTITY, p)
	var score := INF
	for lejos: float in [260.0, 900.0]:
		for s: Dictionary in ShibuyaPlan.of(p).lanes():
			var q: PackedVector3Array = s.pts
			var w := float(s.w)
			if w < 3.4 or not _cerca(q, p, lejos):
				continue
			var pena := 0.0 if w >= 7.5 else 45.0 if w >= 5.4 else 80.0      # en los pueblos las calles son angostas: sirven, pero solo si no hay una ancha a mano
			var m := mini(8, q.size() / 4) if pena == 0.0 else mini(3, q.size() / 4)
			for i in range(maxi(m, 1), q.size() - maxi(m, 1) - 1, 2 if q.size() > 12 else 1):
				if q[i].distance_to(p) + pena > score + 12.0:
					continue
				var f := (q[i + 1] - q[i - 1]).normalized()
				for k: float in [-1.0, 1.0]:
					var at := q[i] + Vector3(-f.z, 0, f.x).normalized() * k * maxf(w * 0.5 - 1.25, 0.0)
					var d := at.distance_to(p)
					if d < 2.6:      # nunca encima de la persona
						continue
					if d + pena < score and ShibuyaPlan.inside(at, 6.0) and not ShibuyaPlan.on_crossing(at, 4.0) and _clear(at, length):
						score = d + pena
						best = Transform3D(Basis.looking_at(f * -k, Vector3.UP), at + Vector3.UP * 0.05)
		if score < INF:
			break
	return best


## Si alguna parte de la calle pasa cerca (las hay de mas de un kilometro: el punto medio no alcanza).
static func _cerca(q: PackedVector3Array, p: Vector3, lejos: float) -> bool:
	for i in range(0, q.size(), 16):
		if q[i].distance_to(p) < lejos:
			return true
	return q[-1].distance_to(p) < lejos


func _clear(at: Vector3, length: float) -> bool:
	for c: Dictionary in Life.s.cars:
		if c.pos.size() == 3 and c.garage == "" and position_of(c).distance_to(at) < length + 1.2:
			return false
	for x: Array in world.calles().parked:
		if (x[1] as Transform3D).origin.distance_to(at) < length + 0.6:
			return false
	for v: Vehicle in cars.values():
		if v.global_position.distance_to(at) < length + 1.2:
			return false
	return true


static func road_spot(p: Vector3) -> Transform3D:
	Terrain.ensure()
	if p.z > 380.0:
		return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(clampf(p.x, -680, 680), 0.05, 392.6))
	var k := 0
	var bd := INF
	for i in Terrain.road.size() - 1:
		var d := Terrain.road[i].distance_squared_to(p)
		if d < bd:
			bd = d
			k = i
	var f := (Terrain.road[k + 1] - Terrain.road[k]).normalized()
	var r := f.cross(Vector3.UP).normalized()
	return Transform3D(Basis.looking_at(f), Terrain.road[k] + r * 2.4 + Vector3.UP * 0.25)


func _spawn(c: Dictionary, xf: Transform3D) -> Vehicle:
	var id := str(int(c.uid)) if not c.get("job", false) else "job"
	var v := Vehicle.create(VehicleRegistry.config(c.model), c.custom)
	v.ground = world
	add_child(v)
	v.global_transform = xf
	v.reset_physics_interpolation()
	v.controls_enabled = false
	v.set_meta("uid", id)
	cars[id] = v
	v.visual.desgaste(c)
	v.visual.set_wetness(world.sky.wetness)
	_apply(c, v)
	_wake[id] = 2.0
	return v


func _apply(c: Dictionary, v: Vehicle) -> void:
	var f := Life.garage.factors(c)
	v.power_scale = f.power if engine_on or v != driving else 0.0
	v.grip_scale = f.grip
	v.brake_scale = f.brake


func _store(id: String) -> void:
	var c := rec(id)
	if c.is_empty() or not cars.has(id):
		return
	var v: Vehicle = cars[id]
	var p := v.global_position
	if v.upside_down():
		p.y += 0.6
	c.pos = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	c.yaw = v.global_rotation.y
	c.nitro = v.nitro


func store_all() -> void:
	for id: String in cars:
		if id != "job":
			_store(id)


func _free(id: String) -> void:
	if cars.has(id):
		if cars[id] == driving and OS.has_environment("TRAZA_VOLANTE"):
			print("Liberando el vehículo en uso ", id, " en ", driving.global_position)
			print_stack()
		cars[id].queue_free()
		cars.erase(id)
		_wake.erase(id)


## Vehiculo de trabajo o de prueba: no pertenece al jugador.
func lend(model: String, near: Vector3, why: String, paint := "", custom := {}) -> Vehicle:
	return_borrowed()
	borrowed = Life.garage.make(model)
	borrowed["job"] = true
	borrowed.fuel = Life.garage.spec(model).tank
	borrowed_why = why
	if paint != "":
		borrowed.custom = {"paint": paint}
	elif not custom.is_empty():
		borrowed.custom = custom.duplicate(true)
	return _spawn(borrowed, street_spot(near, VehicleRegistry.config(model).size.z + 1.0))


## Un auto que se llevan de la calle: aparece manejable en el mismo lugar y con la misma pintura.
func steal(model: String, xf: Transform3D, paint: Color, dirt := 0.2) -> Vehicle:
	return_borrowed()
	borrowed = Life.garage.make(model)
	borrowed["job"] = true
	borrowed.fuel = float(Life.garage.spec(model).tank) * randf_range(0.35, 0.9)
	borrowed.dirt = dirt
	borrowed.custom = {"paint": paint.linear_to_srgb().to_html(false)}
	borrowed_why = "stolen"
	return _spawn(borrowed, xf.translated(Vector3.UP * 0.08))


func return_borrowed() -> void:
	if uid == "job":
		leave(true)
	_free("job")
	borrowed = {}


# ------------------------------------------------------------- subir y bajar

func enter(id: String) -> void:
	if driving or not cars.has(id):
		return
	driving = cars[id]
	uid = id
	var c := rec()
	driving.frozen = false
	driving.controls_enabled = true
	driving.is_player = true
	driving.nitro = float(c.get("nitro", 1.0))
	driving.assist_steer = SaveSystem.setting("steer_assist")
	driving.assist_tc = SaveSystem.setting("traction_control")
	driving.assist_abs = SaveSystem.setting("abs")
	driving.nitro_recharge = float(SaveSystem.setting("nitro_recharge"))
	engine_on = float(c.fuel) > 0.0 and float(c.battery) > 6.0
	if id != "job":
		Life.s.car = id
		c.locked = false
	turn = 0
	if not driving.has_node("FX"):
		_fx = VehicleFX.new()
		_fx.name = "FX"
		driving.add_child(_fx)
		_fx.setup(driving, true, false)
		_audio = VehicleAudio.new()
		_audio.name = "Audio"
		driving.add_child(_audio)
		_audio.setup(driving, true)
		driving.impact.connect(_on_impact.bind(driving))
		driving.drive_train.shifted.connect(func(_u: bool) -> void: Haptics.pulse(7, 0.2))
	_audio = driving.get_node("Audio")
	var one: Array[Vehicle] = [driving]
	_skid._vehicles = one
	rider = Human.create(Life.s.look)
	driving.visual.seat_driver(rider)
	driving.visual.hojas_vidrio = _hojas_en(driving.global_position)
	if driving.config.two_wheels:
		rider.wear_helmet(Color(0.6, 0.04, 0.03))
	_apply(c, driving)
	if not engine_on:
		Life.notify("No arranca", "Sin combustible." if float(c.fuel) <= 0.0 else "Batería agotada.", "bad")
	AudioManager.at(self, "car_door", driving.global_position, -4.0)
	AudioManager.radio.fleet = self
	entered.emit(driving)


## Cuantas hojas hay contra el parabrisas de un auto que estuvo parado ahi: segun la estacion y si hay arboles encima.
func _hojas_en(p: Vector3) -> float:
	if _bajo_techo(p): return 0.0
	var k: float = [0.10, 0.25, 0.15, 0.95][Life.season()]
	return k if Hojarasca.arbol_cerca(p, 7.0) else k * 0.35


func _bajo_techo(p: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.6, p + Vector3.UP * 12.0, 1)).is_empty()


func can_leave() -> bool: return driving != null and absf(driving.speed) < 2.5


## Baja del vehiculo. Devuelve un lugar libre para el jugador.
func leave(force := false) -> Vector3:
	if driving == null or not (force or can_leave()):
		return Vector3.INF
	if OS.has_environment("TRAZA_VOLANTE"):
		print("Bajar del auto en ", driving.global_position, " zona ", world.zone, " velocidad ", driving.speed, " forzado ", force)
		print_stack()
	var v := driving
	v.throttle = 0.0
	v.steer = 0.0
	v.nitro_on = false
	v.controls_enabled = false
	v.is_player = false
	v.visual.turn = 0.0
	v.visual.set_headlights(false, true)
	v.visual.visible = true
	v.visual.set_interior_view(false)
	if rider:
		rider.queue_free()
		rider = null
	_wake[uid] = 4.0
	if uid != "job":
		_store(uid)
		rec().locked = true
	for n in ["FX", "Audio"]:
		if v.has_node(n):
			v.get_node(n).queue_free()
			v.get_node(n).name = n + "_x"
	if v.impact.is_connected(_on_impact):
		v.impact.disconnect(_on_impact)
	for con: Dictionary in v.impact.get_connections():
		if con.callable.get_object() == self:
			v.impact.disconnect(con.callable)
	var out := door_spot(v)
	driving = null
	uid = ""
	AudioManager.at(self, "car_door", v.global_position, -4.0)
	exited.emit(v)
	return out


func door_spot(v: Vehicle) -> Vector3:
	var sp := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.28
	c.height = 1.5
	q.shape = c
	q.collision_mask = 3
	var b := v.global_transform.basis.orthonormalized()
	var w := v.config.size.x * 0.5 + 0.55
	var l := v.config.size.z * 0.5 + 0.7
	if v.config.cockpit_camera.x > 0.05: w = -w      # con el volante a la derecha se baja por la derecha
	for o: Vector3 in [Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(-w, 0, 1.4), Vector3(w, 0, 1.4), Vector3(0, 0, l), Vector3(0, 0, -l), Vector3(-w - 1.2 * signf(w), 0, 0), Vector3(w + 1.2 * signf(w), 0, 0)]:
		var p := v.global_position + b * o
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 3.0, 1))
		if hit.is_empty():
			continue
		p = hit.position
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.0)
		if sp.intersect_shape(q, 1).is_empty():
			return p + Vector3.UP * 0.06
	return v.global_position + Vector3.UP * (v.config.size.y + 0.2)


# ------------------------------------------------------------- manejo

func toggle_engine() -> void:
	if driving == null:
		return
	if not engine_on and (float(rec().fuel) <= 0.0 or float(rec().battery) <= 6.0):
		Life.notify("No arranca", "Pedí auxilio desde el teléfono o usá un bidón.", "bad")
		return
	engine_on = not engine_on
	AudioManager.at(self, "engine_start" if engine_on else "car_door", driving.global_position, -4.0)
	_apply(rec(), driving)


func set_turn(t: int) -> void:
	turn = 0 if turn == t else t
	_turn_t = 0.0
	if driving:
		driving.visual.turn = turn


func toggle_lights() -> void:
	auto_lights = false
	lights = not lights
	driving.visual.set_headlights(lights, true)


func horn() -> void:
	if driving:
		AudioManager.at(self, "horn_big" if driving.config.size.z > 7.0 else "horn", driving.global_position, 2.0, 1.0, 70.0)
		world.crowd_scare(driving.global_position, 7.0)
		if uid != "job":
			rec().battery = maxf(5.0, float(rec().battery) - 0.01)


func _physics_process(dt: float) -> void:
	for id: String in _wake.keys():
		var v: Vehicle = cars[id]
		if v == driving:
			_wake.erase(id)
			continue
		_wake[id] -= dt
		v.throttle = 0.0
		if _wake[id] <= 0.0 and v.linear_velocity.length() < 0.25:
			v.frozen = true
			_wake.erase(id)
			_store(id)
	if driving == null:
		return
	var v := driving
	var c := rec()
	var sp := absf(v.speed)
	var km := sp * dt / 1000.0
	km_acc += km
	_hours += dt / 3600.0
	_load = lerpf(_load, v.throttle, 0.1)
	var loose := v.wheels[2].surface not in ["asphalt", "curb", "sidewalk"] and v.wheels[2].grounded
	_rough = lerpf(_rough, 1.0 if loose else 0.0, 0.05)
	if v.brake > 0.05 and sp > 2.0:
		Life.garage.brake_wear(c, v.brake * sp * dt * 0.0028)
	if not engine_on:
		v.power_scale = 0.0
		v.nitro_on = false
	last_hit = maxf(0.0, last_hit - dt)
	# Volcado
	_flip = _flip + dt if v.upside_down() and sp < 3.0 else 0.0
	if _flip > 2.2:
		_flip = 0.0
		upright()
	var hondo: float = world.water_at(v.global_position) if v.global_position.y < CityPlan.WATER_Y - 1.2 or world.zone == "pais" else -1000.0
	if hondo > -10.0 and v.global_position.y < hondo - 1.2 and not world.in_town():
		Life.notify("El auto cayó al agua", "La grúa lo sacó por ¥13.500.", "bad")
		Life.bank.pay(minf(90.0, Life.bank.total()), "Grúa")
		Life.garage.crash(c, 1.2)
		var costa := v.global_position
		place(v, street_spot(costa) if world.zone == "pais" else street_spot(Vector3(costa.x, 0, 390)) if costa.z > 390.0 else road_spot(costa))
	if turn != 0 and turn != 2:
		_turn_t += dt * (1.0 if absf(v.steer) > 0.35 else 0.0)
		if _turn_t > 0.7 and absf(v.steer) < 0.1:
			set_turn(turn)
	_tick += dt
	if _tick < 0.5:
		return
	_tick = 0.0
	var had := float(c.fuel) > 0.0
	Life.garage.drive(c, km_acc, _load, _hours if engine_on else 0.0, _rough)
	Life.stat("km", km_acc)
	Life.gain("driving", km_acc * 5.0)
	km_acc = 0.0
	_hours = 0.0
	if Life.free_mode() or uid == "job":
		c.fuel = maxf(float(c.fuel), float(Life.garage.spec(c.model).tank) * 0.25)
	if had and float(c.fuel) <= 0.0:
		engine_on = false
		Life.notify("Sin combustible", "Usá un bidón o pedí auxilio con el teléfono.", "bad")
	_apply(c, v)
	v.wetness = world.sky.wetness
	v.visual.set_wetness(v.wetness)
	v.visual.desgaste(c)
	if world.sky.wetness > 0.7:
		c.dirt = maxf(0.0, float(c.dirt) - 0.0006)
	if auto_lights and lights != world.sky.dark():
		lights = world.sky.dark()
		v.visual.set_headlights(lights, true)
	elif v.visual.headlights_on != lights:
		v.visual.set_headlights(lights, true)


func _on_impact(s: float, _p: Vector3, _n: Vector3, v: Vehicle) -> void:
	if v != driving or world.safe_t > 0.0:
		return
	if is_instance_valid(rider): rider.impacto(_n, s)
	if s > 2.0:
		Haptics.pulse(int(clampf(s * 9.0, 15, 90)), clampf(s / 9.0, 0.3, 1.0), 120)
	if s > 2.6:
		var k := clampf((s - 2.2) / 9.0, 0.0, 1.6)
		Life.garage.crash(rec(), k)
		smooth = maxf(0.0, smooth - k * 0.35)
		last_hit = 3.0
		rec().golpes = v.visual.golpear(_n, s)
		v.visual.desgaste(rec())
		if float(rec().body) <= 9.0 and s > 5.0:
			world.combat._light(v, Combat.FUSE)
		if s > 8.5:
			if OS.has_environment("TRAZA_VOLANTE"):
				print("Impacto grave ", s, " en ", v.global_position)
			Life.needs.hurt((s - 8.0) * 2.6, "Tuviste un accidente grave.")


func place(v: Vehicle, xf: Transform3D) -> void:
	v.linear_velocity = Vector3.ZERO
	v.angular_velocity = Vector3.ZERO
	v.global_transform = xf
	v.reset_physics_interpolation()
	v._prev_velocity = Vector3.ZERO
	v.respawned.emit()


## Lo apoya derecho en el piso que tiene debajo. Si no hay piso cerca (quedo en el aire o trabado) o se toca dos veces seguidas, va a la calle mas cercana.
var _upright_ms := -9999
var _upright_at := Vector3.INF


func upright() -> void:
	var v := driving
	var p := v.global_position
	var now := Time.get_ticks_msec()
	var again := now - _upright_ms < 5000 and p.distance_to(_upright_at) < 6.0
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 3.0, 1, [v.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if again or hit.is_empty() or hit.normal.y < 0.6:
		_upright_ms = -9999
		recover()
		return
	_upright_ms = now
	_upright_at = p
	place(v, Transform3D(Basis(Vector3.UP, v.global_rotation.y), hit.position + Vector3.UP * 0.25))


## Boton de recuperar: vuelve a la calle mas cercana.
func recover() -> void:
	if driving:
		place(driving, street_spot(driving.global_position))


## Grua: trae un vehiculo propio cerca del jugador.
func bring(id: String, cost: float, why: String) -> bool:
	var c := Life.garage.car(id)
	if c.is_empty() or driving or not Life.bank.pay(cost, why):
		return false
	_free(id)
	c.garage = ""
	c.erase("bay")
	c.pos = []
	_refresh_own()
	_park_new(c)
	_scan = 0.0
	return true


## Saca un auto del garaje propio, lo deja en el playon y sube al jugador.
func take_out(id: String) -> bool:
	var c := Life.garage.car(id)
	if c.is_empty() or driving or c.garage != OwnGarage.ID:
		return false
	var l := VehicleRegistry.config(c.model).size.z
	for xf: Transform3D in OwnGarage.exits():
		if _clear(xf.origin, l - 1.4):
			c.garage = ""
			c.erase("bay")
			c.pos = [xf.origin.x, xf.origin.y, xf.origin.z]
			c.yaw = xf.basis.get_euler().y
			_refresh_own()
			_spawn(c, xf)
			enter(id)
			Life.touch()
			return true
	Life.notify("Playón ocupado", "Mové alguno de los autos que dejaste en la puerta.", "warn")
	return false


## Guarda en el garaje propio un auto que esta en la puerta.
## Estalla uno de los autos del jugador: queda quemado un rato y despues la grua lo lleva al garaje, roto pero entero.
func blow(v: Vehicle) -> void:
	if v.has_meta("burnt"):
		return
	v.set_meta("burnt", true)
	var id: String = v.get_meta("uid")
	if v == driving:
		world.leave_car(true)
		world.hurt_me(70.0, v.global_position)
	var c := rec(id)
	if not c.is_empty():
		c.body = 4.0
		c.engine = minf(float(c.engine), 12.0)
		c.susp = minf(float(c.susp), 15.0)
	v.frozen = false
	v.apply_central_impulse(Vector3.UP * v.mass * 5.5)
	v.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * v.mass * 1.6)
	for m: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		m.material_override = Patrol._coal()
	_wake.erase(id)
	get_tree().create_timer(16.0, false).timeout.connect(func() -> void:
		if not is_instance_valid(v) or not cars.has(id) or cars[id] != v:
			return
		if id == "job":
			return_borrowed()
			return
		if not put_away(id):      # garaje lleno: queda en la calle mas cercana
			var at := street_spot(v.global_position)
			_free(id)
			_spawn(c, at)
		Life.notify("La grúa se llevó tu auto", "Está en el garaje, para reparar.", "warn"))


func put_away(id: String) -> bool:
	var c := Life.garage.car(id)
	var b := Life.garage.free_bay()
	if c.is_empty() or b < 0 or VehicleRegistry.config(c.model).size.z > 6.2:
		Life.notify("No entra", "El garaje está lleno." if b < 0 else "Ese vehículo es demasiado largo para el garaje.", "bad")
		return false
	if uid == id:
		world.leave_car(true)
	_free(id)
	c.garage = OwnGarage.ID
	c["bay"] = b
	c.pos = []
	_refresh_own()
	Life.touch()
	return true


func _refresh_own() -> void:
	if is_instance_valid(own):
		own.refresh()


## Grua hasta un lugar puntual (taller).
func place_near(id: String, p: Vector3) -> void:
	var c := Life.garage.car(id)
	if c.is_empty():
		return
	_free(id)
	c.garage = ""
	c.erase("bay")
	c.pos = []
	_refresh_own()
	var xf := street_spot(p, VehicleRegistry.config(c.model).size.z)
	c.pos = [xf.origin.x, xf.origin.y, xf.origin.z]
	c.yaw = xf.basis.get_euler().y
	_scan = 0.0


func refresh_visual(id: String) -> void:
	if cars.has(id):
		var c := rec(id)
		var v: Vehicle = cars[id]
		v.visual.apply_custom(c.custom)
		v.visual.desgaste(c)
		_apply(c, v)


# ------------------------------------------------------------- exhibicion

## Autos en exposicion dentro y fuera de los concesionarios.
func show_room(it: Interior) -> void:
	if it.id == OwnGarage.ID:
		own = OwnGarage.new()
		own.setup(it, self)
		return
	if not CityPlan.venues.has(it.id) or shows.has(it.id):
		return
	var v: Dictionary = CityPlan.venues[it.id]
	var list := []
	match v.type:
		"dealer_new", "dealer_lux":
			for m: String in Life.data.vehicles:
				if not m.begins_with("_") and Life.data.vehicles[m].shop == v.type:
					list.append([m, ""])
			list.shuffle()
		"used_cars":
			for u: Dictionary in Life.s.used:
				list.append([u.model, u.paint, u.q])
		_: return
	var out: Array = []
	shows[it.id] = out
	var n: int = maxi(1, int((float(v.w) - 4.0) / 6.0))
	for i in mini(list.size(), n):
		var vis := VehicleVisual.new()
		it.add_child(vis)
		vis.setup(VehicleRegistry.config(list[i][0]), {"paint": list[i][1]} if list[i][1] != "" else {})
		if list[i].size() > 2:
			vis.set_wear(0.3, 1.0 - float(list[i][2]))
		vis.position = Vector3((i - (n - 1) * 0.5) * 6.0, 0.02, minf(4.6, float(v.d) * 0.36))
		vis.rotation.y = PI + 0.5
		out.append(vis)
		var s: Vector3 = vis.config.size
		Models.box_shape(it.body, s, vis.transform * Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0))).set_meta("f", true)
	it.tree_exiting.connect(func() -> void: shows.erase(it.id))

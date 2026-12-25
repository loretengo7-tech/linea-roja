class_name JobRunner
extends Node3D
## Parte jugable de los trabajos: objetivos en el mundo, vehiculos, pasajeros, entregas y minijuegos.
## Cada `kind` de jobs.json tiene su propio recorrido; agregar un empleo del mismo tipo solo pide datos.

signal changed

var world: OpenWorld
var id := ""
var kind := ""
var step := 0
var total := 0
var goal := {}                 ## objetivo actual {pos, text, r, drive, act}
var score := 0.0
var tips := 0.0
var clock := 0.0
var limit := 0.0
var carrying := false
var car: Vehicle
var passenger: Human
var _points: Array = []
var _marker: Node3D
var _ring: MeshInstance3D
var _seed := RandomNumberGenerator.new()
var _state := ""
var _tables: Array = []
var _client := {}
var more := JobMore.new(self)       ## los recorridos agregados despues
var _litter: Array = []


func setup(w: OpenWorld) -> void:
	world = w
	_seed.randomize()
	_marker = Node3D.new()
	_marker.top_level = true
	add_child(_marker)
	_ring = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 5.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 28
	_ring.mesh = c
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/marker.gdshader")
	_ring.material_override = m
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.layers = 4
	_ring.position.y = 2.5
	_marker.add_child(_ring)
	_marker.visible = false


func active() -> bool: return id != ""
func info() -> Dictionary: return Life.work.info(id)


func text() -> String:
	if not active():
		return ""
	var t: String = goal.get("text", info().name)
	if total > 1:
		t += "  %d/%d" % [mini(step + 1, total), total]
	return t


func time_left() -> float: return maxf(0.0, limit - clock) if limit > 0.0 else -1.0


func set_goal(pos: Vector3, txt: String, drive := false, r := 2.2, name_ := "") -> void:
	goal = {"pos": pos, "text": txt, "r": r, "drive": drive}
	_marker.visible = true
	_marker.global_position = pos
	_ring.scale = Vector3(r, 1, r)
	world.set_target(name_ if name_ != "" else txt, pos, "job")
	clock = 0.0
	limit = 0.0
	changed.emit()


func _clear_goal() -> void:
	goal = {}
	_marker.visible = false
	world.clear_target()
	changed.emit()


func _time(pos: Vector3, factor: float) -> void:
	var l := StreetGraph.length(world.streets.route(world.focus(), pos))
	limit = 25.0 + l * factor


# ------------------------------------------------------------- inicio y cierre

func begin(job: String) -> void:
	if active():
		return
	if Life.work.info(job).kind == "race":
		var r := Life.events.races(world.focus())
		world.ui.open("race", {"id": r[0].race, "job": true})
		return
	if not Life.work.start(job):
		return
	id = job
	kind = info().kind
	step = 0
	score = 0.0
	tips = 0.0
	carrying = false
	total = int(info().get("stops", info().get("rounds", 1)))
	world.fleet.smooth = 1.0
	Life.notify("Turno iniciado", "%s · %s" % [info().name, info().company], "good")
	match kind:
		"deliver": _deliver_start()
		"taxi": _taxi_start()
		"bus": _bus_start()
		"truck": _truck_start()
		"collect": _collect_start()
		"waiter": _waiter_start()
		"realtor": _realtor_start()
		"minigame": _mini()
		_: more.start()
	changed.emit()


func _finish(sc: float) -> void:
	var name_: String = info().name
	var r := Life.work.finish(sc, tips)
	_cleanup()
	world.ui.job_result(name_, r)
	world._auto_target()


func abort(why: String) -> void:
	if not active():
		return
	Life.work.cancel()
	if why != "":
		Life.notify("Turno cancelado", why, "warn")
	_cleanup()
	world._auto_target()


func _cleanup() -> void:
	id = ""
	_state = ""
	_clear_goal()
	carrying = false
	world.walker.loaded = false
	world.walker.human.drop_mesh()
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = null
	for t: Dictionary in _tables:
		if is_instance_valid(t.get("node")):
			t.node.queue_free()
	_tables = []
	more.clean()
	_sweep_up()
	world.walker.human.prop("")
	if world.fleet.uid == "job":
		world.leave_car(true)
	world.fleet.return_borrowed()
	car = null
	changed.emit()


func on_place(_at: String) -> void: pass


# ------------------------------------------------------------- vehiculo de trabajo

func _van(model: String, paint := "") -> void:
	car = world.fleet.lend(model, world.focus(), "job", paint)
	Life.notify("Vehículo asignado", "%s estacionado cerca." % car.config.display_name)


func _need_car() -> bool:
	if world.fleet.uid == "job":
		return true
	return false


# ------------------------------------------------------------- bucle

func _process(dt: float) -> void:
	if not active():
		return
	clock += dt
	if kind in JobMore.KINDS:
		more.tick(dt)
	if _marker.visible:
		_ring.rotation.y += dt
	if goal.is_empty():
		return
	var p := world.focus()
	var here: bool = Vector2(p.x - goal.pos.x, p.z - goal.pos.z).length() < goal.r and absf(p.y - goal.pos.y) < 4.0
	if goal.drive and here and world.fleet.driving and absf(world.fleet.driving.speed) < 1.0:
		_arrived_drive()


func prompts(o: Array, p: Vector3, driving: bool) -> void:
	if not active():
		if not Life.s.job.is_empty() and not driving:
			var pl := Life.events.job_place(Life.s.job.id, p)
			if pl.is_empty():
				return
			if world.insides.at == pl.id or p.distance_to(pl.out) < 7.0:
				o.append({"text": "Empezar turno: " + Life.work.info(Life.s.job.id).name, "act": "job_start", "d": 0.0, "pri": 1 if world.insides.at == "" else 3})
		return
	if goal.is_empty() or driving or goal.drive:
		return
	if Vector2(p.x - goal.pos.x, p.z - goal.pos.z).length() < goal.r and absf(p.y - goal.pos.y) < 3.0:
		o.append({"text": goal.get("do", "Continuar"), "act": "job", "data": {}, "pos": goal.pos, "d": 0.0, "pri": 0})
	for t: Dictionary in _tables:
		if t.get("open", false) and t.pos.distance_to(p) < 1.9:
			o.append({"text": t.do, "act": "job", "data": {"table": t}, "pos": t.pos, "d": 0.0, "pri": 0})


func use(d: Dictionary) -> void:
	match kind:
		"deliver": _deliver_use()
		"collect": _collect_use()
		"waiter": _waiter_use(d)
		"realtor": _realtor_use()
		"truck": pass
		_: more.use(d)


func _arrived_drive() -> void:
	match kind:
		"taxi": _taxi_arrived()
		"bus": _bus_arrived()
		"truck": _truck_arrived()
		_: more.arrived()


## Puertas de clientes: entradas de edificios y casas repartidas por la ciudad.
func _doors(n: int, lo: float, hi: float, from: Vector3) -> Array:
	var all: Array = []
	var jp := ShibuyaPlan.here(from)
	if jp:
		all = ShibuyaPlan.doors(from)
	for b: Dictionary in CityPlan.buildings if not jp else []:
		var o := CityPlan.side_dir(b.streets[0])
		all.append(b.c + o * ((b.d if b.streets[0] % 2 == 0 else b.w) * 0.5 + 1.6))
	for k: String in CityPlan.properties:
		if not jp and CityPlan.properties[k].kind == "house" and CityPlan.in_city(CityPlan.properties[k].entry):
			all.append(CityPlan.properties[k].entry)
	var out: Array = []
	var at := from
	for i in n:
		var best := Vector3.INF
		for t in 60:
			var q: Vector3 = all[_seed.randi() % all.size()]
			var d := q.distance_to(at)
			if d > lo and d < hi:
				best = q
				break
			if best == Vector3.INF or absf(d - lo) < absf(best.distance_to(at) - lo):
				best = q
		best.y = ShibuyaPlan.height(best.x, best.z) + 0.05 if jp else 0.15
		out.append(best)
		at = best
	return out


# ------------------------------------------------------------- repartidor

func _deliver_start() -> void:
	var v: Dictionary = CityPlan.nearest_venue(world.focus(), info().venue)
	_points = _doors(total, 90, 280, v.out if ShibuyaPlan.zone(v.out) == ShibuyaPlan.vecino(world.focus()) and not ViaPlan.on_isle(v.out) else world.focus())
	_van(info().vehicle, info().get("paint", "d86a10"))
	_deliver_next()


func _deliver_next() -> void:
	var p: Vector3 = _points[step]
	set_goal(p, info().get("goal", "Entregá el paquete en la puerta"), false, 2.4, "Entrega %d" % (step + 1))
	goal["do"] = "Entregar"
	_time(p, 0.17)


func _deliver_use() -> void:
	if world.fleet.driving:
		return
	var ok := clock <= limit
	world.actions.perform("offer", 1.6, 3.0, func() -> void:
		var k := clampf(0.55 + 0.45 * world.fleet.smooth, 0.2, 1.0) * (1.0 if ok else 0.6)
		score += k / total
		var tip := snappedf(_seed.randf_range(1.0, 7.0) * k, 0.5) if ok else 0.0
		tips += tip
		Life.notify("Entregado" + ("" if ok else " con demora"), "Propina %s" % Life.money(tip) if tip > 0.0 else "", "good" if ok else "warn")
		AudioManager.at(world, "bell", world.focus(), -4.0)
		Life.deed.emit("deliver", {})
		step += 1
		if step >= total:
			_finish(score)
		else:
			_deliver_next(), info().get("prop", "box"))


# ------------------------------------------------------------- taxi

func _taxi_start() -> void:
	_van("taxi_neo", "e0a010")
	_taxi_pick()


func _curb(p: Vector3) -> Vector3: return world.fleet.street_spot(p, 5.0).origin


func _taxi_pick() -> void:
	_state = "pick"
	var d: Vector3 = _doors(1, 60, 200, world.focus())[0]
	var at := _curb(d)
	_make_passenger(at)
	set_goal(at, "Buscá al pasajero", true, 6.0, "Pasajero")


func _make_passenger(at: Vector3) -> void:
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = Human.create(Look.random_look(_seed), true)
	world.add_child(passenger)
	var c := CityPlan.block_at(at)
	var to := (CityPlan.center(c) - at)
	to.y = 0
	var dir := Vector3.ZERO
	if ShibuyaPlan.here(at):      # hacia la vereda: el lado que no es calzada
		for i in 16:
			var q := Vector3(cos(i * TAU / 16.0), 0, sin(i * TAU / 16.0))
			if ShibuyaPlan.surface(at + q * 2.7) == "sidewalk" and (dir == Vector3.ZERO or ShibuyaPlan.surface(at + q * 4.5) == "sidewalk"):
				dir = q
	else:
		dir = Vector3(signf(to.x), 0, 0) if absf(fposmod(at.x - CityPlan.X0 + 50.0, 100.0) - 50.0) < 9.0 else Vector3(0, 0, signf(to.z))
	passenger.global_position = at + dir * 2.7 + Vector3(0, 0.14, 0)
	if ShibuyaPlan.here(at):
		passenger.global_position.y = ShibuyaPlan.height(passenger.global_position.x, passenger.global_position.z) + 0.02
	passenger.rotation.y = atan2(dir.x, dir.z)
	passenger.play("wave")


func _taxi_arrived() -> void:
	if world.fleet.uid != "job":
		return
	if _state == "pick":
		_state = "drop"
		if is_instance_valid(passenger):
			passenger.queue_free()
		AudioManager.at(world, "car_door", world.focus(), -2.0)
		world.fleet.smooth = 1.0
		var d: Vector3 = _doors(1, 180, 460, world.focus())[0]
		var at := _curb(d)
		set_goal(at, "Llevá al pasajero", true, 6.0, CityPlan.address(CityPlan.block_at(d), d))
		_time(at, 0.13)
		Life.notify("Pasajero a bordo", "Destino: %s, %s." % [CityPlan.district_at(d), "tranquilo, sin apuro" if _seed.randf() < 0.5 else "¡estoy llegando tarde!"])
	else:
		var ok := clock <= limit
		var k := clampf(world.fleet.smooth, 0.0, 1.0) * (1.0 if ok else 0.7)
		score += k / total
		var tip := snappedf(_seed.randf_range(3.0, 12.0) * k, 0.5)
		tips += tip
		AudioManager.at(world, "car_door", world.focus(), -2.0)
		Life.notify("Viaje terminado", "Calificación %.1f ★ · propina %s" % [1.0 + 4.0 * k, Life.money(tip)], "good")
		step += 1
		if step >= total:
			_finish(score)
		else:
			_taxi_pick()


# ------------------------------------------------------------- colectivo

func _bus_start() -> void:
	_van("metro_bus", "0c5a86")
	var s := Transit.STOPS.duplicate()
	var at := world.focus()
	s.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.distance_squared_to(at) < b.pos.distance_squared_to(at))
	_points = s.slice(0, total)
	_bus_next()


func _bus_next() -> void:
	var st: Dictionary = _points[step]
	var a := CityPlan.block_at(st.pos)
	var to := Vector3(sin(st.yaw), 0, cos(st.yaw))
	var p: Vector3 = st.pos
	# La parada esta sobre la vereda: el colectivo frena junto al cordon
	var x := fposmod(p.x - CityPlan.X0 + 50.0, 100.0) - 50.0
	var z := fposmod(p.z - CityPlan.Z0 + 50.0, 100.0) - 50.0
	p += Vector3(-signf(x) * 4.2, 0, 0) if absf(x) < absf(z) else Vector3(0, 0, -signf(z) * 4.2)
	set_goal(p, "Frená en la parada " + st.name, true, 7.5, "Parada " + st.name)
	_time(p, 0.16)
	if a == Vector2i.ZERO and to == Vector3.ZERO:
		return


func _bus_arrived() -> void:
	if world.fleet.uid != "job":
		return
	var ok := clock <= limit
	score += clampf(world.fleet.smooth, 0.0, 1.0) * (1.0 if ok else 0.75) / total
	world.fleet.smooth = minf(1.0, world.fleet.smooth + 0.3)
	AudioManager.at(world, "bus_door", world.focus(), 0.0)
	var n := _seed.randi_range(3, 14)
	Life.notify("Parada cumplida" + ("" if ok else " con demora"), "Subieron %d pasajeros." % n, "good" if ok else "warn")
	step += 1
	if step >= total:
		_finish(score)
	else:
		_bus_next()


# ------------------------------------------------------------- camion

func _truck_start() -> void:
	_van("titan_truck", "9a1414")
	var port := CityPlan.center(Vector2i(12, 8)) + Vector3(0, 0, -42.5)
	var farm := Terrain.road[int(Terrain.road.size() * 0.22)]
	_points = [port, farm] if _seed.randf() < 0.6 else [port, CityPlan.nearest_venue(Vector3.ZERO, "supermarket").out]
	_truck_next()


func _truck_next() -> void:
	var p: Vector3 = _points[step]
	if CityPlan.in_city(p):
		p = _curb(p)
	set_goal(p, "Llevá la carga a " + ("el puerto" if step == 0 else "destino"), true, 9.0, "Descarga")
	_time(p, 0.15)


func _truck_arrived() -> void:
	if world.fleet.uid != "job":
		return
	var ok := clock <= limit
	score += clampf(world.fleet.smooth, 0.0, 1.0) * (1.0 if ok else 0.75) / total
	Life.notify("Carga entregada", "Mercadería al %d %%." % int(world.fleet.smooth * 100.0), "good")
	world.fleet.smooth = 1.0
	Life.deed.emit("deliver", {})
	step += 1
	if step >= total:
		_finish(score)
	else:
		_truck_next()


# ------------------------------------------------------------- jardineria

## Tareas de a una por punto: jardines y limpieza de calles. Los gestos salen de jobs.json (`acts`: [texto, animacion, objeto]).
func _collect_start() -> void:
	_points = []
	if info().get("area", "parks") == "streets":
		_points = _doors(total, 25, 110, world.focus())
	else:
		var c := CityPlan.center(Vector2i(3, 4))
		for i in total:
			_points.append(c + Vector3((-1 if i % 2 else 1) * _seed.randf_range(5, 30), 0.15, -34 + i * 14.0))
	_collect_next()


func _collect_next() -> void:
	var a: Array = info().acts[step % info().acts.size()]
	set_goal(_points[step], info().goal, false, 2.2, info().goal)
	goal["do"] = a[0]
	_time(_points[step], 0.6)
	limit = maxf(limit, 40.0)
	_sweep_up()
	if a.size() > 3:                      # basura tirada, desaparece al limpiarla
		for i in int(a[3]):
			var m := MeshInstance3D.new()
			m.mesh = Models.item(["can_cola", "water", "cup", "can_cola"].pick_random())
			m.layers = 2
			world.add_child(m)
			m.global_position = _points[step] + Vector3(_seed.randf_range(-0.9, 0.9), 0.05, _seed.randf_range(-0.9, 0.9))
			m.rotation = Vector3(PI * 0.5, _seed.randf_range(0, TAU), 0)
			_litter.append(m)


func _sweep_up() -> void:
	for m: Node in _litter:
		if is_instance_valid(m):
			m.queue_free()
	_litter = []


func _collect_use() -> void:
	var ok := clock <= limit
	var a: Array = info().acts[step % info().acts.size()]
	world.actions.perform(a[1], 2.4, 4.0, func() -> void:
		_sweep_up()
		score += (1.0 if ok else 0.6) / total
		Life.gain("fitness", 1.0)
		step += 1
		if step >= total:
			_finish(score)
		else:
			_collect_next(), a[2])


# ------------------------------------------------------------- mozo

func _waiter_start() -> void:
	var it := world.insides.current()
	if it == null or it.plan.guests.is_empty():
		abort("Entrá al restaurante para empezar.")
		return
	_state = "ask"
	_tables = []
	for g: Array in it.plan.guests:
		if String(g[3]).begins_with("sit"):
			_tables.append({"pos": it.world(g[0], 0.1, g[1]), "open": false, "dish": ""})
	_waiter_ask()


func _kitchen() -> Vector3:
	var it := world.insides.current()
	return it.world(-float(it.plan.w) * 0.5 + 2.6, 0.1, float(it.plan.d) - 3.8) if it and it.plan.has("w") else world.focus()


func _waiter_ask() -> void:
	_state = "ask"
	for t: Dictionary in _tables:
		t.open = false
	var t: Dictionary = _tables[_seed.randi() % _tables.size()]
	t.open = true
	t.do = "Tomar el pedido"
	t.dish = ["Bife con guarnición", "Frutos de mar", "Pasta de la casa", "Menú del día", "Risotto de hongos"][_seed.randi() % 5]
	set_goal(t.pos, "Tomá el pedido", false, 0.1, "Mesa")
	limit = 30.0


func _waiter_use(d: Dictionary) -> void:
	var it := world.insides.current()
	if it == null:
		return
	if _state == "cook":
		var opts: Array = ["Bife con guarnición", "Frutos de mar", "Pasta de la casa", "Menú del día", "Risotto de hongos"]
		opts.shuffle()
		var list := []
		for o: String in opts:
			list.append([o, _take_dish.bind(o)])
		world.ui.choose("Cocina", "¿Qué plato llevás?", list)
		return
	var t: Dictionary = d.get("table", {})
	if t.is_empty():
		return
	if _state == "ask":
		t.open = false
		_client = t
		world.actions.perform("talk", 1.6, 2.0, func() -> void:
			Life.notify("Pedido", t.dish)
			_state = "cook"
			set_goal(_kitchen(), "Pedí en la cocina: " + t.dish, false, 2.6, "Cocina")
			goal["do"] = "Retirar plato"
			limit = 30.0)
	else:
		t.open = false
		var right: bool = _client.get("got", "") == t.dish
		var ok := clock <= limit
		world.walker.loaded = false
		world.actions.perform("door", 0.8, 3.0, func() -> void:
			var k := (1.0 if right else 0.25) * (1.0 if ok else 0.7)
			score += k / total
			tips += snappedf(_seed.randf_range(1.0, 6.0) * k, 0.5) if right else 0.0
			Life.notify("¡Buen provecho!" if right else "Ese no era el plato", "", "good" if right else "bad")
			step += 1
			if step >= total:
				_finish(score)
			else:
				_waiter_ask())


func _take_dish(o: String) -> void:
	_client["got"] = o
	_state = "serve"
	world.walker.loaded = true
	world.walker.human.prop("tray")
	_client.open = true
	_client.do = "Servir"
	set_goal(_client.pos, "Llevá el plato a la mesa", false, 0.1, "Mesa")
	limit = 25.0


# ------------------------------------------------------------- inmobiliaria

func _realtor_start() -> void:
	var ids := []
	for k: String in CityPlan.properties:
		var p: Dictionary = CityPlan.properties[k]
		if p.kind == "house" and not Life.estate.mine(k) and (p.get("zone", "") == ShibuyaPlan.vecino(world.focus()) and (world.in_tokyo() or CityPlan.in_city(p.entry))):
			ids.append(k)
	ids.shuffle()
	_points = ids.slice(0, total)
	total = _points.size()
	_realtor_next()


func _realtor_next() -> void:
	var p: Dictionary = CityPlan.properties[_points[step]]
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = Human.create(Look.random_look(_seed, "Business_Male_01" if _seed.randf() < 0.5 else "Business_Female_01"), true)
	world.add_child(passenger)
	passenger.global_position = p.entry + Vector3(0.8, 0.15, 0)
	passenger.play("wait")
	set_goal(p.entry, "Reunite con el cliente en " + p.name, false, 3.0, p.name)
	goal["do"] = "Mostrar la propiedad"


func _realtor_use() -> void:
	var p: Dictionary = CityPlan.properties[_points[step]]
	var wants := ["una familia que busca espacio", "alguien que trabaja de noche y quiere silencio", "una persona que cuida mucho la plata", "alguien que quiere impresionar a sus amistades"]
	var best := [0, 1, 2, 3]
	var w := _seed.randi() % 4
	var pitch := ["Destacar los ambientes y el patio", "Destacar la calle tranquila y la aislación", "Mostrar los gastos bajos y la financiación", "Mostrar el diseño y la vista"]
	var opts := []
	best.shuffle()
	for i: int in best:
		opts.append([pitch[i], _realtor_pitch.bind(i == w)])
	world.ui.choose("Tu cliente es " + wants[w], "%s, %d m². ¿Cómo la presentás?" % [p.name, Life.estate.spec(_points[step])[0]], opts)


func _realtor_pitch(ok: bool) -> void:
	world.actions.perform("talk", 2.5, 35.0, func() -> void:
		score += (1.0 if ok else 0.3) / total
		if ok:
			tips += 25.0
		Life.notify("¡Operación encaminada!" if ok else "No se convenció", "Comisión extra ¥3.750" if ok else "", "good" if ok else "warn")
		step += 1
		if step >= total:
			_finish(score)
		else:
			_realtor_next())


# ------------------------------------------------------------- puestos con minijuego

func _mini() -> void:
	var g: String = info().game
	world.doing.begin({"a": info().get("anim", "work_mid" if g in ["scan", "memory"] else "fix"), "p": info().get("prop", ""), "at": "here", "s": 0.0}, "job")
	world.ui.game(g, {"title": info().name, "rounds": int(info().rounds), "set": info().get("set", "")}, func(s: float) -> void:
		world.doing.stop()
		if s < 0.0:
			abort("Dejaste el puesto.")
		else:
			_finish(s))

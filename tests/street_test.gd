extends Node
## Lo que se vive en la calle: palanca tactil, motos con conductor, paradas, accesos de los playones y garaje propio.
## godot --headless --path . --fixed-fps 60 res://tests/street_test.tscn -- tacto | calle | accesos | garaje | viejo | semaforos | carteles | telefono | frieren | planos | casas | obra | usar | usar2 | hijos | delivery | manejo | mapa
var ok := 0
var bad := 0
var w: OpenWorld


func t(n: String, c: bool) -> void:
	if c: ok += 1
	else: bad += 1
	printerr("  ok    " if c else "FALLA ", n)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _ready() -> void:
	var part: String = (OS.get_cmdline_user_args() + PackedStringArray(["tacto"]))[0]
	SaveSystem.path = "user://test_street_%s.json" % part
	Life.dir = "user://street_%s_" % part
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 12.0 * 60.0
	Life.s.needs_on = false
	if part == "viejo": _capital()
	if part == "viejo":      # partida guardada antes de que existiera el garaje, con un auto propio
		Life.s.erase("pack")
		Life.s.cars = [Life.garage.make("halcon_82")]
		Life.save_game()
		Life.close()
		t("carga la partida vieja", Life.load_game(0))
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	await call("_" + part)
	Life.running = false
	Life.active = false
	printerr("RESULTADO %s: %d bien, %d mal" % [part, ok, bad])
	get_tree().quit(1 if bad else 0)


# ------------------------------------------------------------- palanca

func touch(p: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	get_viewport().push_input(e, true)


func drag(p: Vector2, rel: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = rel
	get_viewport().push_input(e, true)


## Arrastra el dedo desde el centro de la palanca y devuelve cuanto se movio, visto desde la camara (x derecha, y adelante).
func push(dir: Vector2) -> Vector2:
	w.walker.place(Vector3(-200, 0.1, -340), 0.0)
	w.cam.yaw = 0.7
	await wait(0.4)
	var f: FootControls = w.ui.foot
	var o := f.get_global_transform_with_canvas() * f._origin
	touch(o, true)
	drag(o + dir * 80.0, dir * 80.0)
	var p0 := w.walker.global_position
	await wait(1.2)
	var d := w.walker.global_position - p0
	touch(o + dir * 80.0, false)
	await wait(0.2)
	var bs := Basis(Vector3.UP, w.cam.yaw)
	return Vector2(d.dot(bs.x), d.dot(-bs.z))


func _tacto() -> void:
	w.teleport(Vector3(-200, 0.2, -340), 0.0)
	w.traffic.enabled = false
	w.traffic.list.clear()
	await wait(0.6)
	for e: Array in [["arriba, se aleja de la camara", Vector2(0, -1), Vector2(0, 1)], ["abajo, viene hacia la camara", Vector2(0, 1), Vector2(0, -1)], ["derecha", Vector2(1, 0), Vector2(1, 0)], ["izquierda", Vector2(-1, 0), Vector2(-1, 0)]]:
		var m: Vector2 = await push(e[1])
		t("dedo hacia %s (%.1f, %.1f)" % [e[0], m.x, m.y], m.dot(e[2]) > 1.0 and m.normalized().dot(e[2]) > 0.95)
	w.cam.mode = 1 if w.cam.get("mode") != null else 0
	var q: Vector2 = await push(Vector2(0, -1))
	t("en otra camara, arriba tambien avanza (%.1f, %.1f)" % [q.x, q.y], q.normalized().dot(Vector2(0, 1)) > 0.95)
	# Nadando en la costa
	w.walker.place(Vector3(-200, -1.2, 470), 0.0)
	w.cam.yaw = 0.0
	await wait(1.0)
	var o := w.ui.foot.get_global_transform_with_canvas() * w.ui.foot._origin
	touch(o, true)
	drag(o + Vector2(0, -80), Vector2(0, -80))
	var z0 := w.walker.global_position.z
	await wait(1.5)
	t("nadando, arriba avanza (%.1f)" % (z0 - w.walker.global_position.z), z0 - w.walker.global_position.z > 0.6)
	touch(o, false)
	# Mision inicial: salir por el ascensor al hall cuenta como salir
	w.teleport(Vector3(-200, 0.2, -340), 0.0)
	await w.actions._ride("room_start", "")
	await wait(0.4)
	var before := Life.missions.done("m1")
	await w.actions._ride("", "lobby")
	await wait(0.4)
	t("salir de la pension cumple la primera mision", not before and Life.missions.done("m1"))


# ------------------------------------------------------------- movimiento y frentes

## Junta las animaciones que van saliendo mientras pasa el tiempo.
func _watch(sec: float) -> Array:
	var seen: Array = []
	for i in int(sec * 60.0):
		await get_tree().physics_frame
		var c: String = w.walker.human.current
		if seen.is_empty() or seen[-1] != c:
			seen.append(c)
	return seen


func _movimiento() -> void:
	var q := w.walker
	w.ui.foot.set_process(false)
	w.traffic.enabled = false
	w.traffic.list.clear()
	w.teleport(Vector3(-240, 0.2, -300), 0.0)
	await wait(0.6)
	q.view_yaw = 0.0
	w.cam.yaw = 0.0
	var y0 := q.global_position.y
	q.want_jump = true
	var s: Array = await _watch(1.5)
	t("salto parado: impulso, caida y aterrizaje %s" % [s], s.find("u_jump") >= 0 and s.find("u_air") > s.find("u_jump") and s.find("u_land") > s.find("u_air") and s[-1] == "idle" and absf(q.global_position.y - y0) < 0.1)
	q.move = Vector2(0, 1)
	s = await _watch(1.2)
	t("corre %s" % [s], s[-1] == "u_jog")
	q.want_jump = true
	s = await _watch(1.1)
	t("salta corriendo y sigue %s" % [s], "u_njump" in s and "land_run" in s and s[-1] == "u_jog")
	q.move = Vector2.ZERO
	s = await _watch(0.9)
	t("frena derrapando %s" % [s], "skid" in s and s[-1] == "idle" and q.speed < 0.05)
	q.sprint = true
	q.move = Vector2(0, -1)
	s = await _watch(1.6)
	var fast := q.speed
	q.move = Vector2(0, 1)
	s += await _watch(1.3)
	t("a fondo (%.1f m/s) pega la media vuelta %s" % [fast, s], fast > 5.0 and "u_sprint" in s and "pivot" in s)
	q.move = Vector2.ZERO
	s = await _watch(1.0)
	t("frenada fuerte %s" % [s], "skid_fast" in s and s[-1] == "idle")
	t("queda derecho", q.human.rotation.x == 0.0 and q.human.rotation.z == 0.0 or Vector2(q.human.rotation.x, q.human.rotation.z).length() < 0.01)
	# Caidas altas
	q.sprint = false
	q.place(q.global_position + Vector3(0, 2.2, 0), 0.0)
	s = await _watch(2.2)
	t("caida alta quieto: tres apoyos %s" % [s], "u_land" in s and s[-1] == "idle")
	q.move = Vector2(0, 1)
	await wait(0.8)
	var g := q.global_position
	q.global_position.y += 2.2
	s = await _watch(2.2)
	t("caida alta corriendo: rueda y sigue %s" % [s], "u_roll" in s and s[-1] == "u_jog" and g.distance_to(q.global_position) > 4.0)
	q.move = Vector2.ZERO
	await wait(0.6)
	# Salto apretado un instante antes de tocar el piso
	q.want_jump = true
	var ups := 0
	for i in 110:
		await get_tree().physics_frame
		if q._air > 0.4 and q.velocity.y < -3.9 and ups == 0:
			ups = 1
			q.want_jump = true
		elif ups == 1 and q.velocity.y > 3.0:
			ups = 2
	t("el salto adelantado cuenta", ups == 2)
	# Los frentes simulados frenan
	var hits := 0
	var tried := 0
	for id: String in w.city._front_idx:
		var v: Dictionary = CityPlan.venues[id]
		if w.insides.get_live(id) or v.has("zone"):
			continue
		var o := CityPlan.side_dir(v.side)
		tried += 1
		var r := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(v.front + o + Vector3(0, 1.2, 0), v.front - o * 0.6 + Vector3(0, 1.2, 0), 1))
		if not r.is_empty():
			hits += 1
	t("los frentes de los locales no se atraviesan (%d de %d)" % [hits, tried], tried > 40 and hits == tried)


# ------------------------------------------------------------- calle

func _calle() -> void:
	# Motos con conductor
	w.teleport(Vector3(-200, 0.2, -340), 0.0)
	await wait(0.5)
	w.traffic.list.clear()
	for i in 40:
		var c := w.traffic._make(Vector2i(5, 1), Vector2i(5, 2), i * 1.7)
		if c.m == "raya_moto" or i < 3:
			w.traffic.list.append(c)
	var k := 0
	while w.traffic.list.filter(func(c: Dictionary) -> bool: return c.m == "raya_moto").size() < w.traffic.RIDERS and k < 4000:
		k += 1
		var c := w.traffic._make(Vector2i(5, 1), Vector2i(5, 2), fmod(k * 7.0, 60.0))
		if c.m == "raya_moto":
			w.traffic.list.append(c)
	await wait(0.5)
	var motos := w.traffic.list.filter(func(c: Dictionary) -> bool: return c.m == "raya_moto")
	var ride := 0
	for m: Dictionary in motos:
		for h: Human in w.traffic._riders:
			if h.visible and h.current == "ride" and h.global_position.distance_to(m.xf.origin) < 0.9:
				ride += 1
				break
	t("todas las motos llevan conductor (%d de %d)" % [ride, motos.size()], motos.size() == w.traffic.RIDERS and ride == motos.size())
	for i in 3000:
		if w.traffic._make(Vector2i(5, 1), Vector2i(5, 2), 0.0).m == "raya_moto":
			t("no salen mas motos que conductores", false)
			break
	w.traffic.list.clear()
	await wait(0.2)
	# El transito se repone solo: puede haber salido una moto nueva, pero nunca un conductor sin moto
	var left := w.traffic.list.filter(func(c: Dictionary) -> bool: return c.m == "raya_moto").size()
	var riding := w.traffic._riders.filter(func(h: Human) -> bool: return h.visible).size()
	t("no quedan conductores sueltos (%d motos, %d conductores)" % [left, riding], left == riding)
	# Paradas
	for s: Dictionary in Transit.STOPS:
		var p: Vector3 = s.pos
		var ax := Vector2(roundf(p.x / 100.0) * 100.0, roundf(p.z / 100.0) * 100.0)
		var d := Vector2(p.x - ax.x, p.z - ax.y)
		var road := Vector3(-signf(d.x), 0, 0) if absf(d.x) < absf(d.y) else Vector3(0, 0, -signf(d.y))
		var front := Basis(Vector3.UP, float(s.yaw)) * Vector3.BACK
		var near := minf(absf(d.x), absf(d.y))
		var hit := ""
		var c := w.sectors.field.key(p)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				for e: Array in w.sectors.solids.get(c + Vector2i(dx, dz), []):
					var q: Vector3 = ((e[1] as Transform3D).origin - p).rotated(Vector3.UP, -float(s.yaw))
					if absf(q.x) < 3.4 and q.z > -0.6 and q.z < 5.0 and not (absf(q.x) < 2.8 and absf(q.z) < 0.75):
						hit = str(q)
		for x: Array in w.sectors.parked:
			var q: Vector3 = ((x[1] as Transform3D).origin - p).rotated(Vector3.UP, -float(s.yaw))
			if absf(q.x) < 9.0 and q.z > 0.0 and q.z < 6.0:
				hit = "auto " + str(q)
		t("parada %s: mira a la calle, en la vereda y despejada %s" % [s.id, hit], front.dot(road) > 0.99 and near > 9.8 and near < 11.5 and hit == "")


# ------------------------------------------------------------- accesos

func _accesos() -> void:
	var sp := w.get_world_3d().direct_space_state
	var n := 0
	var wrong := []
	for b: Vector2i in CityPlan.blocks:
		if Lots.drives(b).is_empty():
			continue
		w.sectors.build_now(CityPlan.center(b))
		await get_tree().physics_frame
		await get_tree().physics_frame
		for d: Array in Lots.drives(b):
			n += 1
			var m := Lots.mouth(b, d)
			var inw: Vector3 = m[1]
			var last := INF
			for i in 40:      # piso continuo desde la calle hasta el playon
				var p: Vector3 = m[0] + inw * (-3.0 + i * 0.3)
				var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN, 1))
				if r.is_empty() or (last != INF and absf(r.position.y - last) > 0.05):
					wrong.append([b, d, "escalon", i, r.get("position", Vector3.ZERO).y])
					break
				last = r.position.y
			var q := PhysicsShapeQueryParameters3D.new()
			var s := BoxShape3D.new()
			s.size = Vector3(2.1 if d[2] > 3.0 else 1.9, 1.1, 14.0)
			q.shape = s
			q.collision_mask = 1
			q.transform = Transform3D(Basis.looking_at(inw), m[0] + inw * 4.0 + Vector3.UP * 0.95)
			for h: Dictionary in sp.intersect_shape(q, 4):
				wrong.append([b, d, "obstaculo", h.collider.name])
	printerr("    ", wrong.slice(0, 6))
	t("%d accesos sin escalon ni obstaculos" % n, n > 50 and wrong.is_empty())
	# Manejar de la calle al surtidor y salir por el lavadero
	w.traffic.enabled = false
	w.traffic.list.clear()
	for id in 4:
		var g := CityPlan.venue("gas_%d" % id)
		var c := CityPlan.center(g.block)
		var car: Vehicle = await _car_at(Vector3(c.x + 9.8, 0.4, c.z + 49.0), 0.0)
		var hits := [0]
		car.impact.connect(func(s: float, _a: Vector3, _n: Vector3) -> void: if s > 0.8: hits[0] += 1)
		await _follow(car, [c + Vector3(12.5, 0, 36), c + Vector3(12.5, 0, 28), c + Vector3(4.6, 0, 19), c + Vector3(4.2, 0, 12.0)])
		var at := w.prompts.map(func(q: Dictionary) -> String: return q.act)
		t("%s: entra de la calle al surtidor (%d golpes, %s)" % [g.name, hits[0], str(at) + str(car.global_position - c)], hits[0] == 0 and "pump" in at)
		w.fleet.place(car, Transform3D(Basis.IDENTITY, c + Vector3(Lots.WASH.x, 0.5, 25)))
		await wait(0.5)
		await _follow(car, [c + Lots.WASH + Vector3(0, 0, 4), c + Lots.WASH])
		at = w.prompts.map(func(q: Dictionary) -> String: return q.act)
		await _follow(car, [c + Lots.WASH + Vector3(0, 0, -8), c + Vector3(31.0, 0, -12.5), c + Vector3(46.0, 0, -12.5)])
		var side: bool = Lots.has_street(g.block, 1)
		t("%s: cruza el lavadero y sale a la calle (%d golpes, %s)" % [g.name, hits[0], at], hits[0] == 0 and "wash" in at and (car.global_position.x > c.x + 41.0 or not side))
		w.leave_car(true)


func _car_at(p: Vector3, yaw: float) -> Vehicle:
	w.teleport(p + Vector3(3, 0, 0), 0.0)
	w.traffic.list.clear()
	w.traffic.enabled = false
	var c := Life.garage.make("bmw_m4")
	Life.s.cars.append(c)
	c.pos = [p.x, p.y, p.z]
	c.yaw = yaw
	await wait(0.9)
	var id := str(int(c.uid))
	w.fleet.enter(id)
	w.ui.input.enabled = false
	await wait(0.3)
	return w.fleet.driving


## Conduce por puntos a paso de hombre.
func _follow(car: Vehicle, pts: Array) -> void:
	for p: Vector3 in pts:
		for k in 600:
			var l := car.global_transform.affine_inverse() * Vector3(p.x, car.global_position.y, p.z)
			if Vector2(l.x, l.z).length() < 1.6 or l.z > 0.5 and Vector2(l.x, l.z).length() < 4.0:
				break
			car.steer = clampf(atan2(l.x, -l.z) * 2.2, -1.0, 1.0)
			car.throttle = 0.45 if car.speed < 4.5 else 0.0
			car.brake = 0.4 if car.speed > 6.0 else 0.0
			await get_tree().physics_frame
	car.throttle = 0.0
	car.steer = 0.0
	for k in 150:
		car.brake = 0.8 if absf(car.speed) > 0.4 else 0.0
		car.handbrake = true
		await get_tree().physics_frame
	car.handbrake = false
	car.brake = 0.0
	await wait(0.4)


# ------------------------------------------------------------- garaje

func _garaje() -> void:
	var v := CityPlan.venue(OwnGarage.ID)
	var g: Array = Life.s.cars.filter(func(c: Dictionary) -> bool: return c.garage == OwnGarage.ID)
	var models: Array = g.map(func(c: Dictionary) -> String: return c.model)
	t("empieza con los 16 autos guardados", g.size() == 16 and LifeGarage.GIFT.all(func(m: String) -> bool: return m in models))
	var bays := {}
	for c: Dictionary in g: bays[int(c.bay)] = true
	t("cada uno en su lugar", bays.size() == 16)
	Life.garage.issue_bills()
	t("los regalados no pagan patente", Life.s.bills.filter(func(b: Dictionary) -> bool: return String(b.get("name", b.get("what", str(b)))).contains("Patente")).is_empty())
	# Entra caminando
	w.teleport(v.out + CityPlan.side_dir(v.side) * 6.0 + Vector3.UP * 0.3, 0.0)
	await wait(1.0)
	w.cam.yaw = -PI * 0.5
	for k in 420:
		w.walker.move = Vector2(0, 1)
		w.cam.yaw = -PI * 0.5
		await get_tree().physics_frame
		if w.walker.global_position.x > v.front.x + 9.5:
			break
	w.walker.move = Vector2.ZERO
	t("entra caminando por el porton", w.insides.at == OwnGarage.ID)
	for k in 200:
		if w.fleet.own and w.fleet.own.pending() == 0: break
		await wait(0.1)
	var it := w.insides.current()
	t("se ven los 16", w.fleet.own._shown.size() == 16)
	var clash := 0
	var vs: Array = w.fleet.own._shown.values()
	for i in vs.size():
		var a: AABB = AABB(vs[i].vis.position - Vector3(vs[i].vis.config.size.x, 0, vs[i].vis.config.size.z) * 0.5, vs[i].vis.config.size)
		if a.position.x < -17.0 or a.end.x > 17.0 or a.position.z < 0.1 or a.end.z > 19.9: clash += 1
		for j in range(i + 1, vs.size()):
			var b: AABB = AABB(vs[j].vis.position - Vector3(vs[j].vis.config.size.x, 0, vs[j].vis.config.size.z) * 0.5, vs[j].vis.config.size)
			if a.intersects(b): clash += 1
	t("ninguno encima de otro ni contra la pared", clash == 0)
	# Sacar, manejar a la calle, volver y guardar
	for m: String in ["bmw_m4", "veneno", "pampa_pickup"]:
		var c: Dictionary = Life.s.cars.filter(func(x: Dictionary) -> bool: return x.model == m)[0]
		var id := str(int(c.uid))
		var th: Dictionary = w.fleet.own._shown[id].thing
		w.walker.place(Vector3(th.pos.x, it.global_position.y + 0.05, th.pos.z), 0.0)
		await wait(0.8)
		var i := w.prompts.find_custom(func(q: Dictionary) -> bool: return q.act == "take_car" and q.data.uid == id)
		t("%s: aparece el boton para salir" % m, i >= 0)
		if i < 0: continue
		w.use_prompt(i)
		await wait(2.0)
		t("%s: sube y queda en el playon" % m, w.fleet.uid == id and w.insides.at == "" and c.garage == "")
		var car := w.fleet.driving
		w.ui.input.enabled = false
		w.traffic.enabled = false
		w.traffic.list.clear()
		var hits := [0]
		car.impact.connect(func(s: float, _a: Vector3, _n: Vector3) -> void: if s > 0.8: hits[0] += 1)
		await _follow(car, [v.front + Vector3(-15, 0, 0), v.front + Vector3(-25, 0, 0)])
		t("%s: sale a la calle sin golpes (%d)" % [m, hits[0]], hits[0] == 0 and car.global_position.x < v.front.x - 17.0)
		w.fleet.place(car, Transform3D(Basis(Vector3.UP, -PI * 0.5), v.front + Vector3(-22, 0.5, 0)))
		await wait(0.6)
		await _follow(car, [v.front + Vector3(-12, 0, 0), v.front + Vector3(-7, 0, 0)])
		await wait(0.5)
		i = w.prompts.find_custom(func(q: Dictionary) -> bool: return q.act == "store_car")
		t("%s: aparece guardar" % m, i >= 0)
		if i >= 0: w.use_prompt(i)
		await wait(2.0)
		t("%s: guardado y a pie adentro" % m, c.garage == OwnGarage.ID and w.fleet.driving == null and w.insides.at == OwnGarage.ID)
		for k in 60:
			if w.fleet.own._shown.has(id): break
			await wait(0.1)
	# Tablero de llaves y telefono
	w.ui.open("home_garage", {"id": OwnGarage.ID})
	await wait(0.3)
	t("tablero con los 16", w.ui._screen.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Salir manejando").size() == 16)
	w.ui.close()
	w.ui.open("phone", {"app": "cars"})
	await wait(0.3)
	w.ui.close()
	# Guardar y volver a cargar
	Life.save_game()
	Life.load_game(0)
	t("al recargar siguen siendo 16", Life.s.cars.filter(func(c: Dictionary) -> bool: return c.garage == OwnGarage.ID).size() == 16)


## En el iPhone la partida arranca con 500 millones de yenes; a una existente se le suman una sola vez.
func _capital() -> void:
	var m := Life.bank.total()
	t("en otros telefonos no cambia", m < 1000.0)
	Life.save_game()
	Life.rich = true
	Life.load_game(0)
	t("son 500 millones de yenes", absf(Life.CAPITAL * Life.YEN - 500000000.0) < 1.0)
	t("partida existente: suma 500 millones de yenes", absf(Life.bank.total() - m - Life.CAPITAL) < 0.01)
	Life.save_game()
	Life.load_game(0)
	t("una sola vez", absf(Life.bank.total() - m - Life.CAPITAL) < 0.01)
	Life.s.erase("regalo")      # una partida de antes de los yenes, que ya tenia su capital: recibe el regalo, y una sola vez
	Life.save_game()
	Life.load_game(0)
	Life.save_game()
	Life.load_game(0)
	t("partida de antes de los yenes: 500 millones mas, una sola vez", absf(Life.bank.total() - m - 2.0 * Life.CAPITAL) < 0.01)
	Life.new_game(1, {"name": "Ana", "look": Look.default_look()}, "vida")
	t("partida nueva: exactamente 500 millones de yenes", absf(Life.bank.total() - Life.CAPITAL) < 0.01)
	Life.delete_game(1)
	Life.rich = false
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 12.0 * 60.0


func _viejo() -> void:
	t("conserva su auto y suma los 16", Life.s.cars.size() == 17 and Life.s.cars[0].model == "halcon_82" and Life.s.cars[0].garage == "")
	Life.save_game()
	Life.load_game(0)
	t("no se duplican al volver a cargar", Life.s.cars.size() == 17)
	await wait(0.5)


# ------------------------------------------------------------- semaforos

func _semaforos() -> void:
	var by := {}
	for e: Array in w.sectors.signals:
		var n := Vector2i(roundi((e[0].x + 700.0) / 100.0), roundi((e[0].z + 500.0) / 100.0))
		by[n] = by.get(n, []) + [e]
	var lit := 0
	var four := true
	var side := true
	var same := true
	var free := true
	for i in CityPlan.NX + 1:
		for j in CityPlan.NZ + 1:
			var n := Vector2i(i, j)
			if not StreetGraph.has_light(n):
				four = four and not by.has(n)
				continue
			lit += 1
			four = four and by.get(n, []).size() == 4
			for e: Array in by.get(n, []):
				var f: Vector3 = e[1]
				var d: Vector3 = e[0] - CityPlan.node(i, j)
				var r := Vector3(-f.z, 0, f.x)
				side = side and d.dot(f) > 9.3 and d.dot(r) > 9.3 and d.dot(f) < 13.0      # del otro lado del cruce, a la derecha y sobre la vereda
				# Misma cuenta que hace el shader
				var basis := SignalKit.place(CityPlan.node(i, j), f, 0.0).basis
				var off := (i * 7 + j * 11) % 5 * 2.0
				for k in 44:
					var ph := fposmod(k * 0.5 + 0.1 + off + (0.0 if absf(basis.z.x) > 0.5 else 11.0), 22.0)
					var s := 2 if ph < 8.0 else 1 if ph < 9.6 else 0
					same = same and s == StreetGraph.light(n, 0 if absf(f.x) > 0.5 else 1, k * 0.5 + 0.1)
				for st: Dictionary in Transit.STOPS:
					free = free and Vector2(st.pos.x - e[0].x, st.pos.z - e[0].z).length() > 3.2
				free = free and not Lots.blocked(e[0], 0.2)
	t("cada cruce regulado tiene sus cuatro semáforos (%d cruces)" % lit, four and lit > 40)
	t("el poste queda del otro lado del cruce, a la derecha y fuera de la calzada", side)
	t("la luz que se ve es la que obedecen los autos", same)
	t("ningún poste tapa una parada ni la entrada de un playón", free)
	var a: float = SignalKit.material().get_shader_parameter("clock")
	await wait(1.0)
	t("las luces avanzan con el reloj del tránsito", SignalKit.material().get_shader_parameter("clock") > a)


# ------------------------------------------------------------- carteles

func _carteles() -> void:
	var f: FontFile = load("res://assets/fonts/noto-sans-jp-rotulos.otf")      # sin esto el telefono dibuja los kanji con otra letra
	var miss := {}
	ShibuyaPlan.ensure()
	for z: Ward in ShibuyaPlan.wards.values():
		for v: Dictionary in z.data.venues:
			for c in str(v.get("jp", "")):
				if c.unicode_at(0) > 0x3000 and not f.has_char(c.unicode_at(0)): miss[c] = true
	for c: Dictionary in Life.story.chapters() + Life.story.side():
		for k in str(c.get("jp", "")):
			if k.unicode_at(0) > 0x3000 and not f.has_char(k.unicode_at(0)): miss[k] = true
	t("la letra japonesa tiene todos los signos %s" % [miss.keys()], miss.is_empty())
	var font: Font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
	var missing := []
	var kana := RegEx.create_from_string("[\\x{3040}-\\x{30ff}\\x{4e00}-\\x{9fff}]")
	var own := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.type != "lobby" and v.get("zone", "") == "")
	var far := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.type != "lobby" and v.get("zone", "") == "shibuya")
	t("los de Shibuya llevan el suyo en la placa de carteles (%d)" % far.size(), far.size() > 100 and far.all(func(v: Dictionary) -> bool: return String(v.raw.jp) != ""))
	for v: Dictionary in own:
		var jp: String = CityBuilder.SIGNS.get(v.name, "")
		if kana.search(jp) == null:
			missing.append(v.name)
			continue
		for c in jp:
			if not font.has_char(c.unicode_at(0)):
				missing.append("%s: falta %s" % [v.name, c])
	t("todos los locales tienen su nombre en japonés y la fuente lo dibuja %s" % str(missing), missing.is_empty())
	var big := 0
	var small := 0
	var ratio := true
	for l: Label3D in w.city.find_children("*", "Label3D", false, false):
		if kana.search(l.text): big += 1
		else: small += 1
		ratio = ratio and l.pixel_size * l.font_size < 1.0
	t("cada rótulo japonés lleva su traducción (%d y %d)" % [big, small], big == small and big > 50 and ratio)
	t("hay un rótulo por local", big == own.size())


# ------------------------------------------------------------- telefonos: calidad automatica y boton atras

func _telefono() -> void:
	var lv := func(s: String, m: String, g: String, r: float) -> int: return GraphicsSettings.level_for(s, m, g, r)
	t("iPhone 12 usa calidad media", lv.call("iOS", "iPhone13,2", "Apple A14 GPU", 4.0) == 1)
	t("un iPhone más viejo usa media y uno muy nuevo ultra", lv.call("iOS", "iPhone12,1", "", 4.0) == 1 and lv.call("iOS", "iPhone17,1", "", 8.0) == 3)
	t("Android de gama baja", lv.call("Android", "", "Mali-G52", 4.0) == 0 and lv.call("Android", "", "Adreno (TM) 610", 4.0) == 0 and lv.call("Android", "", "PowerVR Rogue GE8320", 3.0) == 0)
	t("Android de gama media", lv.call("Android", "", "Adreno (TM) 619", 6.0) == 1 and lv.call("Android", "", "Mali-G68", 6.0) == 1 and lv.call("Android", "", "Adreno (TM) 642L", 6.0) == 1)
	t("Android de gama alta", lv.call("Android", "", "Adreno (TM) 740", 8.0) == 2 and lv.call("Android", "", "Mali-G78", 8.0) == 2 and lv.call("Android", "", "Samsung Xclipse 940", 8.0) == 2)
	t("Mali viejo en bajo", lv.call("Android", "", "Mali-T830", 4.0) == 0)
	t("poca memoria manda", lv.call("Android", "", "Adreno (TM) 650", 3.0) == 0)
	var px := Vector2i(3200, 1440)
	t("una pantalla enorme no multiplica el trabajo", GraphicsSettings.fit_scale(1, px, 0.62) < 0.5 and is_equal_approx(GraphicsSettings.fit_scale(2, Vector2i(1600, 720), 0.75), 0.75))
	# Baja solo cuando no llega
	SaveSystem.set_setting("quality", -1)
	var g := GraphicsSettings
	g.level = 2      # en una PC sin placa el automatico ya es Bajo
	g._drop = 0
	var from: int = g.level
	g.adaptive = true
	for i in 2600:
		g._process(0.018 + 0.030 * g.scale * g.scale)
	t("si el teléfono no llega baja la calidad y termina en 30 parejos", from == 2 and g.level == 0 and g.target_fps() == 30)
	var learned := int(SaveSystem.setting("learned_drop"))
	SaveSystem.set_setting("quality", 2)
	t("y la próxima vez arranca con lo aprendido, salvo que se elija a mano", learned == 1 and int(SaveSystem.setting("learned_drop")) == 0)
	t("elegirla a mano la deja fija", g.level == 2 and g.target_fps() == 60)
	for i in 900:
		g._process(0.005 + 0.045 * g.scale * g.scale)
	t("a mano solo cede la resolución", g.level == 2 and is_equal_approx(g.scale, g.profile.min_scale))
	g.apply()
	for i in 320:
		g._process(0.030)
	t("si frena el procesador no se pierde nitidez", is_equal_approx(g.scale, g.profile.scale) and g._hold > 0.0)
	SaveSystem.set_setting("render_scale", 0.9)
	t("la nitidez elegida manda", is_equal_approx(g.scale, 0.9) and g.profile.min_scale > 0.8)
	SaveSystem.set_setting("render_scale", 0.0)
	t("con lluvia los bordes siguen suavizados", g.profile.ssr == 0 and get_tree().root.msaa_3d == Viewport.MSAA_4X)
	SaveSystem.set_setting("quality", -1)
	SaveSystem.set_setting("show_fps", true)
	await wait(0.5)
	var meter: Label = w.ui.hud._fps
	t("el medidor de FPS también está en la ciudad (%s)" % meter.text, meter.is_visible_in_tree() and "FPS" in meter.text and GraphicsSettings.NAMES[GraphicsSettings.level] in meter.text)
	SaveSystem.set_setting("show_fps", false)
	# Boton atras
	w.ui.open("phone")
	await wait(0.3)
	Game.go_back()
	await wait(0.3)
	t("atrás cierra el teléfono del juego", w.ui.page == "")
	Game.go_back()
	await wait(0.3)
	t("atrás en la calle abre el menú", w.ui.page == "menu")
	Game.go_back()
	await wait(0.3)
	t("y otra vez atrás vuelve al juego", w.ui.page == "")
	t("el juego sigue abierto", not ProjectSettings.get_setting("application/config/quit_on_go_back"))


# ------------------------------------------------------------- Frieren

func _frieren() -> void:
	var h: Human = w.walker.human
	var shown := func(n: String) -> bool: return h.skeleton.get_node(n + "_LOD0").visible
	Life.s.look = Look.hero_look("frieren")
	Life.look_changed.emit()
	await wait(0.5)
	h = w.walker.human
	t("Frieren es el personaje", Look.hero(h.look) == "frieren" and Look.HEROES.frieren.name == "Frieren")
	t("vestido, capa y baston a la vista", shown.call("Dress") and shown.call("Cape") and shown.call("Extra") and not shown.call("Home"))
	for c: String in ["sit", "drive", "sleep"]:
		h.play(c)
		t("guarda el baston: " + c, not shown.call("Extra") and shown.call("Dress"))
	h.play("idle")
	t("vuelve a sacarlo de pie", shown.call("Extra"))
	Look.toggle_piece(Life.s.look, "h_cape")
	Life.look_changed.emit()
	await wait(0.3)
	h = w.walker.human
	t("sin capa", not shown.call("Cape") and shown.call("Dress"))
	Look.toggle_piece(Life.s.look, "h_home")
	Life.look_changed.emit()
	await wait(0.3)
	h = w.walker.human
	t("pijama", shown.call("Home") and not shown.call("Dress") and not shown.call("Cape") and not shown.call("Extra"))
	Life.save_game()
	Life.close()
	t("el armario queda guardado", Life.load_game(0) and Look.hero(Life.s.look) == "frieren" and Look.wears(Life.s.look, "h_home") and not Look.wears(Life.s.look, "h_cape"))
	var a: AABB = h.skeleton.get_node("Body_LOD0").get_aabb()
	t("altura %.2f m" % a.end.y, a.end.y > 1.45 and a.end.y < 1.7)
	for id: String in Look.HEROES:      # los demas personajes siguen armandose
		var o := Human.create(Look.hero_look(id))
		t("arma " + id, o.skeleton.find_children("Body_LOD*", "MeshInstance3D", true, false).size() == 2)
		o.free()


# ------------------------------------------------------------- viviendas

## El editor de planos: ida y vuelta de todos los modelos, plano dibujado a mano, validacion de lo que llega de afuera.
func _planos() -> void:
	for k: String in HomePlans.P:
		if HomePlans.is_flat(k):
			continue
		var d := HomeDesign.from_plan(k)
		var c := HomeDesign.clean(JSON.parse_string(JSON.stringify(d)))
		t("plano %s sin errores %s" % [k, HomeDesign.errors(c)], HomeDesign.errors(c).is_empty() and JSON.stringify(HomeDesign.clean(c)) == JSON.stringify(c))
		var p := HomePlans.plan("own", c.style, 7, c)
		t("plano %s se amuebla" % k, p.has("grid") and HomeFurnish.make(p.grid, c.style, 7).size() > 12)
	var d := HomeDesign.blank()
	t("en blanco avisa que falta", not HomeDesign.errors(d).is_empty())
	HomeDesign.paint(d, 0, Rect2i(4, 3, 7, 6), "", "living")
	HomeDesign.paint(d, 0, Rect2i(11, 3, 4, 4), "", "kitchen")
	HomeDesign.paint(d, 0, Rect2i(11, 7, 4, 4), "", "bath")
	HomeDesign.paint(d, 0, Rect2i(4, 9, 7, 4), "", "bed")
	HomeDesign.tidy(d)
	HomeDesign.auto_open(d)
	t("plano a mano listo %s" % [HomeDesign.errors(d)], HomeDesign.errors(d).is_empty() and HomeDesign.cost(d) > 20000)
	HomeDesign.add_level(d)
	t("segunda planta sin escalera avisa", not HomeDesign.errors(d).is_empty())
	var bad: Dictionary = HomeDesign.clean({"levels": [["????", 5, "AAAA"], "x"], "rooms": {"A": {"k": "nada"}, "B": 3}, "open": [[9, 9], "x", [0, 0, 1, 1, 500, "door"]], "stairs": 4, "style": "zzz", "h": 900})
	t("lo que llega roto no rompe", bad.is_empty() or bad.levels.size() <= HomeDesign.LEVELS)


func _casas() -> void:
	Life.bank.earn(3.0e7, "prueba")
	# Partida de la version anterior: muebles comprados puestos en un plano que ya no existe
	t("compra", Life.estate.buy("mansion_2") and Life.estate.buy("pent_7") and Life.estate.buy("capsule_2") and Life.estate.buy("lot_1"))
	var r := Life.estate.rec("mansion_2")
	r["v"] = 0
	r["furniture"] = [{"id": "sofa_l", "x": 90.0, "z": 3.0, "y": 0.0, "rot": 0.0, "tint": "a81f14", "bought": true}, {"id": "bed_double", "x": 1.0, "z": 3.0, "y": 0.0, "rot": 0.0, "bought": false}]
	r["started"] = true
	Life.save_game()
	Life.close()
	Life.load_game(0)
	var n0 := Life.estate.depot().size()
	var rec := Life.estate.records("mansion_2")
	t("la casa vieja se vuelve a amueblar (%d)" % rec.size(), rec.size() > 60)
	t("lo comprado no se pierde", rec.any(func(f: Dictionary) -> bool: return f.get("bought", false) and f.id == "sofa_l") or Life.estate.depot().size() == n0 + 1)
	# Por dentro: se entra, el hueco de la escalera esta abierto y no hay "Destino" adentro
	w.set_target("Mansión Obsidiana", Life.estate.door("mansion_2"))
	await _by_door("mansion_2")
	t("adentro de la mansion", w.insides.at == "mansion_2")
	var it := w.insides.current()
	var g := it.grid
	t("tiene escalera", not g.spec.get("stairs", []).is_empty())
	var holes := 0
	for x in g.nx:
		for z in g.nz:
			if g.cell(1, x, z) == HomeGrid.VOID:
				holes += 1
				var a := it.global_transform * g.at(x + 0.5, z + 0.5, g.floor_y(1) + 1.2)
				var b := it.global_transform * g.at(x + 0.5, z + 0.5, g.floor_y(1) - 0.35)
				var hit := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
				if not hit.is_empty() and hit.position.y > it.global_position.y + g.floor_y(1) - 0.05:
					holes -= 1000
	t("el hueco de la escalera no tiene piso (%d celdas)" % holes, holes > 3)
	t("el destino se borra al llegar", w.target.is_empty() or w.target.kind != "user")
	# Subir la escalera caminando
	var s: Array = g.spec.stairs[0]
	var dir: Vector3 = {"n": Vector3(0, 0, -1), "s": Vector3(0, 0, 1), "e": Vector3(1, 0, 0), "w": Vector3(-1, 0, 0)}[s[3]]
	var side := Vector3(absf(dir.z), 0, absf(dir.x)) * float(s[5]) * 0.5
	var foot := g.at(s[1], s[2], g.floor_y(s[0]) + 0.05) + side
	if dir.x + dir.z < 0.0: foot -= dir * float(s[4])
	w.walker.place(it.global_transform * (foot - dir * 0.7), 0.0)
	await wait(0.3)
	var gd := it.global_basis * dir
	for k in 420:
		w.cam.yaw = atan2(-gd.x, -gd.z)
		w.walker.move = Vector2(0, 1)
		await get_tree().physics_frame
		if w.walker.global_position.y > it.global_position.y + g.floor_y(1) - 0.05: break
	w.walker.move = Vector2.ZERO
	t("sube la escalera caminando (%.2f de %.2f)" % [w.walker.global_position.y - it.global_position.y, g.floor_y(1)], w.walker.global_position.y > it.global_position.y + g.floor_y(1) - 0.1)
	# Departamento nuevo en una torre existente
	await _by_lift("pent_7")
	await _by_lift("capsule_2")
	t("cada departamento con su plano", CityPlan.properties["pent_7"].template != CityPlan.properties["capsule_2"].template)
	t("hay mucho para elegir", CityPlan.properties.size() >= 75)
	w.actions._ride("", "lobby")
	await wait(1.0)


func _by_door(id: String) -> void:
	w.walker.place(Life.estate.door(id) + Vector3(0, 0.2, 0), 0.0)
	w.sectors.build_now(w.walker.global_position)
	for k in 300:
		await get_tree().process_frame
		var it := w.insides.get_live(id)
		if it and it.is_live(): break
	w.walker.place(w.insides.get_live(id).door_spot(), 0.0)
	await wait(1.0)


func _by_lift(id: String) -> void:
	w.actions._ride(id, "")
	await wait(1.6)
	var it := w.insides.current()
	t("en %s" % id, w.insides.at == id and it != null and it.records.size() > 8)
	var p := w.walker.global_position
	await wait(0.6)
	t("%s: hay piso firme %s" % [id, w.walker.global_position - p], absf(w.walker.global_position.y - p.y) < 0.3)
	t("%s: hay ascensor" % id, it.things.any(func(e: Dictionary) -> bool: return e.act in ["leave", "lift"]))


## Terreno propio: dibujar, ver en 3D, construir, entrar, decorar y volver a abrir la partida.
func _obra() -> void:
	Life.bank.earn(3.0e6, "prueba")
	t("compra el terreno", Life.estate.buy("lot_1") and Life.estate.empty_lot("lot_1"))
	var o: Vector3 = Life.estate.door("lot_1")
	w.walker.place(o + Vector3(0, 0.2, 0), 0.0)
	await wait(2.0)
	t("ofrece construir", w.prompts.any(func(q: Dictionary) -> bool: return q.act == "build_home") if "prompts" in w else true)
	w.actions.run("build_home", {"id": "lot_1"}, w.focus())
	await wait(0.5)
	var m := w.ui.builder
	t("abre el editor", m != null)
	m.d = HomeDesign.from_plan("patio_house", "boho")
	m._changed()
	t("sin problemas %s" % [HomeDesign.errors(m.d)], HomeDesign.errors(m.d).is_empty())
	m.put(Rect2i(1, 1, 2, 2))
	m.undo()
	m.preview()
	for k in 200:
		await get_tree().process_frame
		if m._show and m._show.is_live(): break
	t("se ve en 3D", m.showing())
	m.end_preview()
	var b0 := Life.bank.total()
	var c := m.price()
	m.build()
	await wait(2.5)
	t("cobra la obra %d" % int(c), absf(b0 - Life.bank.total() - c) < 1.0 and c > 10000.0)
	t("la casa existe", not Life.estate.empty_lot("lot_1") and w.insides.get_live("lot_1") != null)
	if w.ui.builder: w.ui.builder.leave()
	await wait(0.5)
	await _by_door("lot_1")
	t("se entra", w.insides.at == "lot_1" and w.insides.current().records.size() > 15)
	w.ui.decorate()
	await wait(0.2)
	var q := w.ui.decor
	t("se decora", q != null)
	await _dedo(q)
	q._select(q.it.furniture[0])
	var n := q.it.records.size()
	q._stash()
	t("guarda un mueble en el depósito", q.it.records.size() == n - 1 and Life.estate.depot().size() == 1)
	var id: String = Life.estate.depot()[0].id
	var cash := Life.bank.total()
	q._add(id)
	q._ghost_ok = true
	q._confirm()
	t("lo vuelve a poner sin pagar", Life.estate.depot().is_empty() and Life.bank.total() == cash and q.it.records.size() == n)
	q._finish("floor", "walnut", 100)
	q._finish("wall", "76876f", 60)
	t("piso y paredes", Life.estate.rec("lot_1").colors.get("floor", "") == "walnut" and w.insides.current().records.size() == n)
	q.finish()
	Life.save_game()
	Life.close()
	Life.load_game(0)
	t("al volver sigue construida", not Life.estate.empty_lot("lot_1") and Life.estate.plan("lot_1").has("grid") and Life.estate.records("lot_1").size() == n)


## Con toques de verdad: elige un mueble tocandolo, lo arrastra, y arrastrar en otro lado mueve la camara.
func _dedo(q: DecorMode) -> void:
	var toque := func(p: Vector2, on: bool) -> void:
		var e := InputEventScreenTouch.new()
		e.index = 3; e.position = p; e.pressed = on
		get_viewport().push_input(e, true)
	var mueve := func(a: Vector2, b: Vector2) -> void:
		var e := InputEventScreenDrag.new()
		e.index = 3; e.position = b; e.relative = b - a
		get_viewport().push_input(e, true)
	if w.ui._dialog:
		for l: Label in w.ui._dialog.find_children("*", "Label", true, false): print("CARTEL ", l.text)
		w.ui._dialog.free()
		w.ui._dialog = null
	var vs := get_viewport().get_visible_rect().size
	var c := vs * Vector2(0.5, 0.45)
	for id: String in ["comprado", "del catalogo"]:
		if id == "comprado":
			var o: Node3D = null
			for g in 16:      # girar hasta tener uno a la vista
				w.cam.yaw = g * PI / 8.0
				await get_tree().process_frame
				o = q._hit(c)
				if o: break
			toque.call(c, true)
			toque.call(c, false)
			t("un toque elige el mueble", o != null and q.sel == o)
			if q.sel == null: return
		else:
			q._add("armchair" if Life.data.furniture.has("armchair") else String(Life.data.furniture.keys()[0]))
		await get_tree().process_frame
		var f: Dictionary = q.sel.get_meta("rec")
		var antes := Vector2(f.x, f.z)
		var yaw := w.cam.yaw
		var p := w.cam.unproject_position(q.sel.global_transform * Models.furn_box(f.id).get_center())
		if id == "comprado": p = c
		toque.call(p, true)
		for k in 6:
			mueve.call(p + Vector2(20, 8) * k, p + Vector2(20, 8) * (k + 1))
		toque.call(p + Vector2(120, 48), false)
		t("arrastra el mueble %s (%.2f m)" % [id, antes.distance_to(Vector2(f.x, f.z))], antes.distance_to(Vector2(f.x, f.z)) > 0.2 and is_equal_approx(w.cam.yaw, yaw))
		q._cancel()
	var y0 := w.cam.yaw
	toque.call(c, true)
	mueve.call(c, c + Vector2(90, 0))
	toque.call(c + Vector2(90, 0), false)
	t("sin elegir nada, arrastrar mira alrededor", not is_equal_approx(w.cam.yaw, y0) and q.sel == null)


# ------------------------------------------------------------- usar cosas

## Usa cada mueble con cada accion: la persona adopta la postura, queda en un lugar valido y al soltar vuelve a caminar.
func _usar() -> void: await _use_all(0)
func _usar2() -> void: await _use_all(1)

func _use_all(half: int) -> void:
	w.ui.foot.set_process(false)
	Life.bank.earn(3.0e7, "prueba")
	Life.estate.buy("pent_1")
	await _by_lift("pent_1")
	var it := w.insides.current()
	var c := it.door_spot()
	for r: int in it.grid.rooms.size():      # el ambiente mas grande, vacio
		pass
	it.records = []
	it.furnish([])
	await wait(0.6)
	var best := 0
	for r in it.grid.rooms.size():
		if it.grid.rooms[r].cells.size() > it.grid.rooms[best].cells.size(): best = r
	var m := Vector2.ZERO
	for q: Vector2i in it.grid.rooms[best].cells: m += Vector2(q) + Vector2(0.5, 0.5)
	m /= it.grid.rooms[best].cells.size()
	var o := it.grid.at(m.x, m.y, it.grid.floor_y(0))
	c = it.global_transform * o + Vector3(0, 0.1, 0)
	var todo := []
	for id: String in Doing.F:
		for a: String in Doing.F[id]: todo.append([id, a])
	for id: String in Doing.SEATS: todo.append([id, "sit"])
	var wrong := []
	var n := 0
	for i in todo.size():
		if i % 2 != half: continue
		var id: String = todo[i][0]
		var k: String = todo[i][1]
		var f := {"id": id, "x": o.x, "z": o.z, "y": 0.0, "rot": 0.0, "tint": ""}
		it.records = [f]
		w.walker.stand()
		w.walker.place(c + Vector3(1.6, 0, 1.6), 0.0)
		Life.needs.fill() if Life.needs.has_method("fill") else null
		await get_tree().physics_frame
		var q := {"piece": f, "home": it.id}
		if k == "sit": w.doing.sit(f, q)
		else: w.doing.use(k, q)
		await wait(1.5 if k != "slide" else 0.95)
		n += 1
		var h := w.walker.human
		var want: String = "sit" if k == "sit" else Doing.D[k].a
		var okk: bool = w.walker.mode == Walker.Mode.POSE and h.knows(want) and (h.current == want or k == "sit" and h.current in ["sit", "sit_relax"])
		if not okk: wrong.append("%s/%s postura %s" % [id, k, h.current])
		if k != "sit" and Doing.D[k].get("p", "") != "" and h.prop_id != Doing.D[k].p: wrong.append("%s/%s objeto '%s'" % [id, k, h.prop_id])
		if w.walker.global_position.distance_to(c) > 3.2: wrong.append("%s/%s lejos %.1f" % [id, k, w.walker.global_position.distance_to(c)])
		w.doing.stop()
		await get_tree().physics_frame
		if w.walker.mode != Walker.Mode.FOOT or h.prop_id != "" or w.actions.busy: wrong.append("%s/%s no suelta" % [id, k])
	for e: String in wrong: printerr("    ", e)
	t("%d usos con postura, objeto y salida" % n, wrong.is_empty() and n > 30)
	# Efecto real: tomar agua baja la sed y pasa el tiempo; correr en la cinta entrena
	Life.s.needs_on = true
	it.records = [{"id": "kitchen_sink", "x": o.x, "z": o.z, "y": 0.0, "rot": 0.0, "tint": ""}]
	w.walker.place(c + Vector3(0, 0, 1.2), 0.0)
	Life.needs.add("thirst", -60.0)
	var th := Life.needs.v("thirst")
	w.doing.use("drink", {"piece": it.records[0], "home": it.id})
	await wait(4.5)
	t("tomar agua calma la sed (%.0f a %.0f) y termina sola" % [th, Life.needs.v("thirst")], Life.needs.v("thirst") > th + 15.0 and w.walker.mode == Walker.Mode.FOOT)
	var xp := float(Life.s.skills.get("fitness", 0.0))
	it.records = [{"id": "treadmill", "x": o.x, "z": o.z, "y": 0.0, "rot": 0.0, "tint": ""}]
	w.doing.use("run", {"piece": it.records[0], "home": it.id})
	await wait(5.0)
	t("la cinta entrena mientras corre", float(Life.s.skills.get("fitness", 0.0)) > xp + 1.0 and w.doing.on())
	w.walker.move = Vector2(0, 1)
	await wait(0.5)
	w.walker.move = Vector2.ZERO
	t("con la palanca se baja", not w.doing.on() and w.walker.mode == Walker.Mode.FOOT)
	for g: String in Doing.MOVES:
		for e: Array in Doing.MOVES[g]:
			w.doing.move(e[1], e[2] if e.size() > 2 else "")
			await wait(0.12)
			if w.walker.human.current != e[1]: wrong.append(e[1])
			w.doing.stop()
	t("todos los gestos y bailes %s" % [wrong], wrong.is_empty())
	w.doing.move("robot")
	await wait(20.0)
	t("el baile dura lo que uno quiera", w.walker.human.current == "robot" and w.doing.on())
	w.doing.stop()


# ------------------------------------------------------------- familia

func _hijos() -> void:
	w.ui.foot.set_process(false)
	Life.bank.earn(3.0e6, "prueba")
	Life.estate.buy("house_1") if CityPlan.properties.has("house_1") else null
	var home: String = CityPlan.properties.keys().filter(func(x: String) -> bool: return CityPlan.properties[x].kind == "house")[0]
	Life.estate.buy(home)
	Life.s.home = home
	w.ui.open("phone", {"app": "home"})
	await wait(0.2)
	w.ui.open("family", {})
	await wait(0.2)
	t("pantalla de familia vacia", w.ui.page == "family")
	w.ui.open("adopt_kid", {})
	await wait(0.4)
	w.ui.args.f.name = "Luz"
	w.ui.args.f.base = 0.3
	w.ui.refresh()
	await wait(0.2)
	var b: Array = w.ui._screen.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Adoptar")
	t("boton de adoptar", b.size() == 1)
	var m := Life.bank.total()
	if b.size() == 1: b[0].pressed.emit()
	await wait(0.2)
	t("adopta y paga", Life.kids.all().size() == 1 and Life.kids.all()[0].name == "Luz" and absf(m - Life.bank.total() - LifeKids.FEE) < 0.01)
	var k: Dictionary = Life.kids.all()[0]
	t("los papeles tardan", Life.kids.coming(k))
	var cribs := func() -> int: return Life.estate.records(home).filter(func(f: Dictionary) -> bool: return f.id == "crib").size()
	var c0: int = cribs.call()
	Life.advance(200.0)
	await wait(0.4)
	t("llega con su cuna (%d a %d)" % [c0, cribs.call()], not Life.kids.coming(k) and cribs.call() >= 1)
	await _by_door(home)
	await wait(1.0)
	t("esta en la cuna", w.kids.live.has(k.id) and w.kids.live[k.id].baby and w.kids.live[k.id].pos.distance_to(w.insides.get_live(home).global_position) < 30.0)
	w.walker.place(w.insides.get_live(home).door_spot(), 0.0)
	w.kids.pick_up(k.id)
	await wait(0.4)
	t("en brazos", w.kids.held == k.id and w.walker.human.carry and w.walker.human.prop_id.begins_with("baby") and not w.kids.live.has(k.id))
	k.hunger = 20.0
	w.kids.care(k.id, "bottle")
	await wait(0.5)
	t("mamadera", w.walker.human.current == "bottle")
	await wait(6.0)
	t("comio", float(k.hunger) > 70.0)
	w.walker.move = Vector2(0, 1)
	await wait(0.8)
	t("camina acunando (%s)" % w.walker.human.current, w.walker.human.current == "cradle_walk")
	w.walker.move = Vector2.ZERO
	await wait(0.3)
	w.kids.put_down()
	await wait(0.4)
	t("vuelve a la cuna", w.kids.held == "" and not w.walker.human.carry and w.kids.live.has(k.id))
	# Crece
	k.born = Life.s.minutes / 1440.0 - LifeKids.YEAR * 6.2
	Life.advance(5.0)
	await wait(0.6)
	t("crecio: %s" % Life.kids.age_text(k), not Life.kids.baby(k) and w.kids.live.has(k.id) and w.kids.live[k.id].h != null and _es_chico(w.kids.live[k.id].h))
	t("tiene cama", Life.estate.records(home).any(func(f: Dictionary) -> bool: return f.id in ["bed_kid", "bed_bunk"]) or Life.estate.depot().any(func(f: Dictionary) -> bool: return f.id == "bed_kid"))
	w.ui.open("kid", {"id": k.id})
	await wait(0.3)
	t("ficha con cuidados", w.ui.page == "kid" and w.ui._screen.find_children("*", "Button", true, false).size() > 8)
	w.ui.open("kid_edit", {"id": k.id})
	await wait(0.3)
	t("editar ropa y pelo", w.ui.page == "kid_edit")
	w.ui.close()
	for c: String in KidWorld.KID:
		k.homework = c == "homework"
		w.walker.place(w.kids.live[k.id].pos + Vector3(0.7, 0.1, 0), 0.0)
		w.kids.care(k.id, c)
		await wait(0.4)
		if w.walker.human.current != KidWorld.KID[c][1]: t("cuidado %s (%s)" % [c, w.walker.human.current], false)
		var l0 := float(k.love)
		await wait(float(KidWorld.KID[c][3]) + 0.4)
		if float(k.love) < l0 + 1.0 and l0 < 97.0: printerr("    ", c, " no suma ", l0, " ", k.love, " ", w.walker.human.current, " ", w.walker.mode)
	t("todos los cuidados suman (cariño %.0f, tarea %s)" % [k.love, k.homework], float(k.love) > 60.0 and not k.homework)
	w.walker.place(Vector3(-196, 0.3, -230), 0.0)
	w.kids.follow(k.id, true)
	await wait(0.6)
	w.cam.yaw = 0.0
	w.walker.move = Vector2(0, 1)
	await wait(4.0)
	w.walker.move = Vector2.ZERO
	var d: float = w.kids.live[k.id].pos.distance_to(w.walker.global_position) if w.kids.live.has(k.id) else 99.0
	t("lo sigue por la calle (%.1f m)" % d, d < 4.0)
	Life.save_game()
	Life.close()
	t("queda guardado", Life.load_game(0) and Life.kids.all().size() == 1 and Life.kids.all()[0].name == "Luz")


# ------------------------------------------------------------- delivery

func _delivery() -> void:
	w.ui.foot.set_process(false)
	Life.bank.earn(3.0e6, "prueba")
	var c := w.courier
	var home: String = CityPlan.properties.keys().filter(func(x: String) -> bool: return CityPlan.properties[x].kind == "house" and CityPlan.in_city(CityPlan.properties[x].entry))[0]
	Life.estate.buy(home)
	Life.estate.buy("pent_1")
	Life.s.home = home
	w.walker.place(Life.estate.door(home) + Vector3(0, 0.2, 0), 0.0)
	w.sectors.build_now(w.walker.global_position)
	await wait(0.5)
	# Ochenta recorridos al azar: siempre sobre la calzada
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ways: Array = CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return CityPlan.in_city(v.out))
	var out_ := 0
	for i in 80:
		var a: Vector3 = ways[rng.randi() % ways.size()].out
		var b := w.fleet.street_spot(ways[rng.randi() % ways.size()].out, 2.4).origin
		var way := Courier.lane(w.streets.route(a, b), b)
		for j in range(1, way.size()):
			for k in 5:
				var q := way[j - 1].lerp(way[j], k / 5.0)
				var bx := absf(fposmod(q.x - CityPlan.X0 + 50.0, 100.0) - 50.0)
				var bz := absf(fposmod(q.z - CityPlan.Z0 + 50.0, 100.0) - 50.0)
				if minf(bx, bz) > 9.6:
					if out_ < 5: printerr("    ", way.slice(j - 1, j + 1), " tramo ", j, "/", way.size(), " ruta ", w.streets.route(a, b))
					out_ += 1
	t("rutas por la calzada (%d puntos afuera)" % out_, out_ == 0)
	# Por la pantalla: agregar y pedir
	w.ui.open("phone", {"app": "shop", "cat": "restaurant"})
	await wait(0.2)
	var press := func(txt: String) -> bool:
		var l: Array = w.ui._screen.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == txt and not x.is_queued_for_deletion())
		if l.is_empty(): return false
		l[0].pressed.emit()
		return true
	t("agrega al carrito", press.call("Agregar"))
	await wait(0.1)
	press.call("+")
	await wait(0.1)
	var m := Life.bank.total()
	t("pide a casa", press.call("Pedir a casa"))
	await wait(0.2)
	t("pagado y en preparacion", Courier.orders().size() == 1 and Life.bank.total() < m and c.state == "")
	w.ui.close()
	Courier.orders()[0].left = 0.2
	await wait(1.0)
	t("sale en moto (%s)" % c.state, c.state == "ride" and c.moto != null and c.man.current == "ride")
	var worst := 0.0
	var off := 0
	var last := c.moto.global_position
	var steps := 0
	while c.state == "ride" and steps < 1200:
		await wait(0.1)
		steps += 1
		if c.state != "ride": break
		worst = maxf(worst, c.moto.global_position.distance_to(last))
		last = c.moto.global_position
		var bx := absf(fposmod(last.x - CityPlan.X0 + 50.0, 100.0) - 50.0)
		var bz := absf(fposmod(last.z - CityPlan.Z0 + 50.0, 100.0) - 50.0)
		if CityPlan.in_city(last) and minf(bx, bz) > 9.6:
			off += 1
			printerr("    ", last, " i ", c._i, "/", c._path.size(), " ", c._path.slice(maxi(0, c._i - 1), c._i + 3))
	t("viaja sin saltos (%.2f m por decima, %.0f s)" % [worst, steps * 0.1], worst < 1.4 and steps < 600)
	t("siempre por la calzada (%d fuera)" % off, off < 3)
	for i in 400:
		if c.state == "wait": break
		await wait(0.1)
	var gap := c.man.global_position.distance_to(Life.estate.door(home))
	var me := c.man.global_position.distance_to(w.walker.global_position)
	t("camina y espera en la puerta, o al lado de quien pidió (%s, puerta %.1f m, jugador %.1f m)" % [c.state, gap, me], c.state == "wait" and (gap < 1.0 or gap < 4.0 and me < 1.6))
	w.walker.place(c.man.global_position + Vector3(1.0, 0.1, 0.4), 0.0)
	await wait(0.4)
	t("ofrece recibir", w.prompts.any(func(x: Dictionary) -> bool: return x.act == "courier"))
	c.receive({"tip": 5.0})
	await wait(0.8)
	t("el paquete pasa de mano", w.walker.human.prop_id == "bag" and c.man.prop_id == "")
	await wait(1.2)
	t("queda en la mochila", Courier.orders().is_empty() and Life.bag.box("player").any(func(e: Dictionary) -> bool: return "restaurant" in Life.data.items[e.id].shops))
	for i in 400:
		if c.state == "": break
		await wait(0.1)
	t("se va en la moto", c.state == "" and c.man == null)
	# Mueble por telefono, en el departamento
	Life.s.home = "pent_1"
	await _by_lift("pent_1")
	var n := Life.estate.records("pent_1").size()
	c.order([["furn", "plant_small", 1]])
	Courier.orders()[0].left = 0.2
	await wait(1.0)
	t("sube y toca timbre adentro", c.state == "wait" and c.man.global_position.distance_to(w.insides.current().door_spot()) < 0.5)
	c.receive({})
	await wait(1.8)
	t("el mueble queda puesto (%d a %d)" % [n, Life.estate.records("pent_1").size()], Life.estate.records("pent_1").size() == n + 1 or Life.estate.depot().size() > 0)
	await wait(2.5)
	t("se retira", c.state == "")
	# Lejos de casa: no se pierde
	w.actions._ride("", "lobby")
	await wait(1.0)
	Life.s.home = home
	w.walker.place(Vector3(600, 0.3, -400) if Life.estate.door(home).x < 0.0 else Vector3(-600, 0.3, -400), 0.0)
	await wait(0.5)
	var k := Life.bag.count("home", "bandage")
	c.order([["item", "bandage", 2]])
	Life.save_game()
	Life.close()
	t("el pedido se guarda", Life.load_game(0) and Courier.orders().size() == 1)
	Courier.orders()[0].left = 0.1
	await wait(1.0)
	t("si no hay nadie, queda en casa", Courier.orders().is_empty() and Life.bag.count("home", "bandage") == k + 2)


# ------------------------------------------------------------- manejar por la ciudad sin saltos

func _manejo() -> void:
	var f := w.sectors.field
	t("el mobiliario no se interpola entre zonas", not f.is_physics_interpolated_and_enabled() and not w.outskirts.field.is_physics_interpolated_and_enabled() and not w.insides.is_physics_interpolated_and_enabled())
	var moving := w.find_children("*", "MultiMeshInstance3D", true, false).filter(func(m: Node) -> bool: return m.is_physics_interpolated_and_enabled())
	t("ningún conjunto de objetos se interpola %s" % [moving.map(func(m: Node) -> String: return str(w.get_path_to(m))).slice(0, 6)], moving.is_empty())
	w.jobs._van("aurora_sedan", "808080")
	await wait(0.4)
	w.fleet.enter("job")
	await wait(1.0)
	var car := w.fleet.driving
	var at := Vector3(-497.5, 0.45, -340.0)
	var yaw := PI
	var turn := 0.0
	var seen := {}
	var missing := 0
	var looked := 0
	var pops := 0
	var gone := 0
	var worst := 0
	var before: Array = []
	for k in 1500:
		# Derecho y doblando en las esquinas a 30 m/s, con la camara del auto detras
		if turn == 0.0 and k % 200 == 199:
			turn = PI * 0.5 * (1.0 if k % 400 == 199 else -1.0)
		var dy := clampf(turn, -0.035, 0.035)
		turn = 0.0 if absf(turn) < 0.036 else turn - dy
		yaw += dy
		var dir := Vector3(-sin(yaw), 0, -cos(yaw))
		at += dir * 0.5
		if not CityPlan.in_city(at, -40.0):
			at = Vector3(-97.5, 0.45, -340.0)
			await get_tree().process_frame
		car.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
		car.linear_velocity = dir * 30.0
		await get_tree().process_frame
		var cam := w.get_viewport().get_camera_3d()
		var jumped := cam.global_position.distance_to(at) > 25.0
		if jumped or k < 120:      # recien trasladado
			before = w.traffic.list.duplicate()
			continue
		if k % 3 == 0:
			for id: String in ["lamp", "bench", "semaforo"]:
				seen.clear()
				for q: Array in f._items[id].view: seen[q[0]] = true
				for xf: Transform3D in f.near(id, at, 3):
					var d := xf.origin.distance_to(cam.global_position)
					if d < f._reach(f._items[id]) * 0.8 and cam.is_position_in_frustum(xf.origin + Vector3.UP):
						looked += 1
						if not seen.has(f.key(xf.origin)): missing += 1
		for c: Dictionary in before:
			if not c in w.traffic.list and c.xf.origin.distance_to(at) < 185.0 and cam.is_position_in_frustum(c.xf.origin): gone += 1
		for c: Dictionary in w.traffic.list:
			if not c in before and not before.is_empty() and c.xf.origin.distance_to(at) < 145.0 and cam.is_position_in_frustum(c.xf.origin): pops += 1
		before = w.traffic.list.duplicate()
		worst = maxi(worst, w.insides.live.size())
	t("todo lo que mira la cámara está puesto (%d de %d faltan)" % [missing, looked], looked > 3000 and missing == 0)
	t("ningún auto aparece ni desaparece delante de los ojos (%d y %d)" % [pops, gone], pops == 0 and gone == 0)
	t("a velocidad no se arman interiores (%d)" % worst, worst <= 2)
	car.linear_velocity = Vector3.ZERO
	var v: Dictionary = CityPlan.venues["cafe_0"]
	w.leave_car(true)
	await wait(0.5)
	w.teleport(v.out + Vector3.UP * 0.2, 0.0)
	await wait(2.0)
	t("a pie el local se arma como siempre", w.insides.live.has("cafe_0"))


# ------------------------------------------------------------- iconos del mapa

func _mapa() -> void:
	var img: Image = CityMap.SHEET.get_image()
	if img.is_compressed(): img.decompress()
	var used := {}
	for e: Array in CityMap.POI.values() + CityMap.OWN.values(): used[e[0]] = true
	var blank := used.keys().filter(func(id: String) -> bool:
		var r := CityMap._cell(id)
		return not id in CityMap.ICONS or img.get_region(Rect2i(r)).is_invisible())
	t("cada lugar tiene su icono dibujado %s" % [blank], blank.is_empty() and used.size() > 40)
	var types := {}
	for v: Dictionary in CityPlan.venues.values(): types[v.type] = true
	var none := types.keys().filter(func(k: String) -> bool: return not CityMap.POI.has(k) and not k in ["lobby", "security"])
	t("no queda ningún local sin icono %s" % [none], none.is_empty())
	t("el minimapa y el mapa usan la misma lista", (w.ui.hud.map as CityMap)._places().size() > 55)
	w.ui.open("map", {"zoom": 1.3, "center": Vector2(0, -100)})
	await wait(0.3)
	var m: CityMap = w.ui._screen.find_children("*", "CityMap", true, false)[0] if not w.ui._screen.find_children("*", "CityMap", true, false).is_empty() else w.ui._screen.get_children().filter(func(n: Node) -> bool: return n is CityMap)[0]
	var bank: Dictionary = CityPlan.venues["cityhall_0"]
	m._pick(m.to_px(bank.out) + Vector2(4, 4))
	t("tocar un icono marca ese lugar", w.target.get("name", "") == bank.name)
	w.ui.open("map", {"legend": true})
	await wait(0.2)
	var labels := w.ui._screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	t("las referencias explican los iconos", "Mi garaje" in labels and "Hospital" in labels and "Tu casa" in labels)
	w.ui.close()


# ------------------------------------------------------------- tele

func _near(a: Color, b: Color, k := 0.09) -> bool: return absf(a.r - b.r) < k and absf(a.g - b.g) < k and absf(a.b - b.b) < k


func _frame(g: GifClip, i: int) -> Image:
	var im := Image.new()
	im.load_jpg_from_buffer(g.frames[i])
	return im


func _tele() -> void:
	var gifs := {}
	for n: String in ["pelota", "ruido", "barra"]:
		var g := GifClip.new()
		gifs[n] = g
		t("lee el GIF " + n, g.read(FileAccess.get_file_as_bytes("res://tests/datos/%s.gif" % n)))
	var p: GifClip = gifs.pelota
	t("pelota: 8 cuadros y sus tiempos", p.frames.size() == 8 and absf(p.length() - 0.96) < 0.02)
	var f5 := _frame(p, 5)
	t("pelota: el cuadro 5 tiene la pelota en su lugar", _near(f5.get_pixel(72, 30), Color8(230, 40, 40)) and _near(f5.get_pixel(12, 30), Color8(20, 40, 160)) and _near(f5.get_pixel(60, 72), Color8(240, 200, 40)))
	var a := _frame(gifs.ruido, 0)
	var b := Image.load_from_file(ProjectSettings.globalize_path("res://tests/datos/ruido.png"))
	var err := 0.0
	for y in range(0, 74, 3):
		for x in range(8, 190, 9):
			if (x + y * 3) % 256 > 12 and (x + y * 3) % 256 < 243:
				err = maxf(err, absf(a.get_pixel(x, y).r - b.get_pixel(x, y).r))
	t("ruido: entrelazado y diccionario lleno, error %.2f" % err, err < 0.12 and a.get_size() == b.get_size())
	var c := _frame(gifs.barra, 3)
	t("barra: borra el cuadro anterior", c.get_pixel(56, 30).g > 0.7 and c.get_pixel(8, 30).g < 0.15)
	var bad := GifClip.new()
	t("un archivo roto no se cuelga", not bad.read("GIF89a".to_ascii_buffer() + PackedByteArray([9, 0, 9, 0, 0x80, 0, 0, 1, 2, 3, 4, 5, 6, 0x2C, 0, 0])) and bad.error != "")
	t("encuentra el GIF en una pagina", Tele.find_gif("<meta content=\"https://a.b/c/x.gif?z=1\"> \"https:\\/\\/q.r\\/s.gif\"") == "https://a.b/c/x.gif")
	# en casa
	for f in Tele.files():
		DirAccess.remove_absolute(Tele.DIR + "/" + f)
	var id := ""
	for k: String in CityPlan.properties:
		if CityPlan.properties[k].kind == "flat" and id == "":
			for e: Dictionary in Life.estate.records(k):
				if Tele.SCREEN.has(e.id):
					id = k
	Life.bank.earn(3.0e7, "prueba")
	if not Life.estate.mine(id):
		Life.estate.buy(id)
	w.actions._ride(id, "")
	await wait(3.0)
	var tv := w.tele
	t("encuentra la tele del departamento", tv.home == id and tv._quads.size() > 0)
	t("arranca apagada", not tv.on())
	var piece := {}
	for e: Dictionary in w.insides.current().records:
		if Tele.SCREEN.has(e.id):
			piece = e
	w.doing.use("tv", {"piece": piece, "home": id})
	await wait(2.5)
	t("mirar TV la prende", tv.on() and tv.channel == "anime" and tv.title == "Noche Roja" and tv.video.is_playing())
	t("la imagen llega a la pantalla", tv.texture() != null and tv.texture().get_size() == Vector2(768, 432) and tv._quads[0].visible)
	t("ofrece el control remoto", w.prompts.any(func(q: Dictionary) -> bool: return q.act == "tele") and w.prompts.any(func(q: Dictionary) -> bool: return q.act == "tele_full"))
	var q := tv._quads[0]
	var me := w.walker.global_position
	t("la pantalla mira hacia quien la ve", q.global_basis.z.dot((me - q.global_position).normalized()) > 0.2)
	tv.skip()
	await wait(0.6)
	t("siguiente programa", tv.title == "Hoshino, idol del planeta 5" and tv.video.is_playing())
	tv.video.stream_position = 29.5
	await wait(0.4)
	t("se puede adelantar", tv.video.stream_position > 29.0)
	var t0 := Time.get_ticks_msec()      # el video avanza con el reloj real del audio, no con los cuadros fijos de la prueba
	while tv.title != "Tanda" and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	t("al terminar sigue la tanda (%.1f s, quedo en %.1f)" % [(Time.get_ticks_msec() - t0) / 1000.0, tv.video.stream_position], tv.title == "Tanda")
	w.actions.run("tele", {}, w.focus())
	await wait(0.3)
	t("abre el control", w.ui.page == "tele")
	var txt := w.ui.find_children("*", "Button", true, false).map(func(x: Button) -> String: return x.text)
	t("botones del control", "Apagar" in txt and "Canal +" in txt and "Pantalla completa" in txt)
	tv.hop(1 if not Tele.has_free() else 2)
	await wait(0.4)
	t("cambia de canal", tv.channel == "lofi" and Life.estate.rec(id).tv.ch == "lofi")
	tv.tune(id, "news")
	await wait(0.6)
	t("noticiero con titulares de la partida", tv.news != null and tv.news._heads.size() >= 4 and String(tv.news._heads[0][1]).contains(LifeUI.WEATHER_NAMES[Life.weather()]))
	# Animé libre: cada video abre, avanza, tiene luz para la sala y muestra autor y licencia
	var fl := Tele.free_list()
	t("hay cinco videos libres con credito", fl.size() == 5 and fl.all(func(e: Dictionary) -> bool: return String(e.nombre) != "" and (String(e.credito).contains("CC BY") or String(e.credito).contains("Dominio público"))))
	tv.tune(id, "libre")
	for i in fl.size():
		await wait(0.6)
		var t1 := Time.get_ticks_msec()
		while tv.video.stream_position < 0.3 and Time.get_ticks_msec() - t1 < 4000:
			await get_tree().process_frame
		t("libre: " + String(fl[i].nombre), tv.title == fl[i].nombre and tv.video.is_playing() and tv.video.stream_position >= 0.3 and tv.texture().get_size() == Vector2(768, 432) and tv._luz.size() > 200)
		tv.skip()
	await wait(0.4)
	t("despues del ultimo vuelve al primero", tv.title == fl[0].nombre)
	tv.tune(id, "news")
	await wait(0.4)
	w.ui.open("tele_full", {})
	await wait(0.4)
	t("en pantalla completa no se dibuja la casa", get_viewport().disable_3d and w.ui.page == "tele_full")
	w.ui.close()
	await wait(0.3)
	t("al salir vuelve la casa", not get_viewport().disable_3d)
	# mis gif
	tv.tune(id, "gif")
	await wait(0.4)
	t("sin GIF muestra la placa", tv.texture() != null and tv.title == "Todavía no hay GIF")
	t("rechaza lo que no es imagen", tv.add("malo.gif", "hola".to_utf8_buffer()) != "")
	t("agrega un GIF", tv.add("content://x/../pe:lota.gif", FileAccess.get_file_as_bytes("res://tests/datos/pelota.gif")) == "")
	await wait(1.6)
	t("lo decodifica y lo pasa", tv._clip != null and tv.texture().get_size() == Vector2(120, 80) and tv._frame >= 0)
	var fr := tv._frame
	await wait(0.2)
	t("se mueve", tv._frame != fr or tv._clip.times[tv._frame] > 0.2)
	t("agrega una foto", tv.add("foto.png", FileAccess.get_file_as_bytes("res://tests/datos/ruido.png")) == "" and Tele.files().size() == 2)
	await wait(0.5)
	t("muestra la foto", tv.texture().get_size() == Vector2(200, 150) or tv._clip != null)
	for f in Tele.files():
		tv.erase(f)
	t("borra los GIF", Tele.files().is_empty())
	w.doing.stop()
	await wait(0.4)
	t("al levantarse queda prendida", tv.on())
	tv.power(id, false)
	await wait(0.2)
	t("se apaga", not tv.on() and not tv.video.is_playing())
	tv.power(id, true)
	Life.save_game()
	await wait(0.3)
	w.actions._ride("", "lobby")
	await wait(1.5)
	t("fuera de casa se corta", not tv.on() and tv.home == "" and Life.estate.rec(id).tv.on)


## Realista: cabeza propia. Anime: el mismo cuerpo de dibujo, mas bajo y con la cabeza mas grande.
func _es_chico(h: Human) -> bool:
	return h.kid_head != null or Estilo.anime and h.skeleton.get_bone_pose_scale(h.skeleton.find_bone("Bip01 Head")).x > 1.05 and float(h.look.get("height", 1.0)) < 0.95


## Los autos del estilo anime: se compran, se suben, arrancan, frenan y se bajan como cualquier otro.
func _nuevos() -> void:
	Life.bank.earn(1.0e6, "prueba")
	w.traffic.list.clear()      # calle vacia: un choque con el transito no dice nada del auto
	w.traffic.enabled = false
	for id: String in ["koto_kei", "mori_mini", "kumo_hatch", "sora_hatch", "akane_hatch", "tsuki_coupe", "hako_kei", "miyako_bus"]:
		var had: int = Life.s.cars.size()
		if id == "miyako_bus": Life.garage.add(id) if Life.garage.has_method("add") else null
		else: Life.garage.buy(id)
		if Life.s.cars.size() == had:
			t("%s: se consigue" % id, id == "miyako_bus")      # el colectivo es de la empresa, no se vende
			continue
		var uid := str(int(Life.s.cars.back().uid))
		w.teleport(Vector3(0, 0.3, -140), 0.0)
		await wait(0.4)
		w.fleet.bring(uid, 0.0, "")
		await wait(0.8)
		w.fleet.enter(uid)
		await wait(1.2)
		var car := w.fleet.driving
		if car == null:
			t("%s: se sube" % id, false)
			continue
		w.ui.input.enabled = false
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(740, 1.0, 292)).rotated_local(Vector3.UP, PI * 0.5)
		car.linear_velocity = Vector3.ZERO
		await wait(0.8)
		var a := car.global_position
		var top := 0.0
		for k in 200:
			car.throttle = 0.8
			await get_tree().physics_frame
			top = maxf(top, car.kmh())
		for k in 240:
			car.throttle = 0.0
			car.brake = 1.0
			await get_tree().physics_frame
			if car.kmh() < 2.0: break
		var up := car.global_basis.y.y
		car.brake = 0.0
		car.linear_velocity = Vector3.ZERO
		t("%s: anda y frena (%.0f m, %.0f km/h, derecho %.2f)" % [id, a.distance_to(car.global_position), top, up], a.distance_to(car.global_position) > 8.0 and top > 15.0 and up > 0.9 and absf(car.global_position.y - a.y) < 2.0)
		w.ui.input.enabled = true
		t("%s: se baja" % id, w.leave_car(true))
		await wait(0.4)
		w.fleet._free(uid)      # despeja la calle para el siguiente
		Life.s.cars.pop_back()

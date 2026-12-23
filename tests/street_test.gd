extends Node
## Lo que se vive en la calle: palanca tactil, motos con conductor, paradas, accesos de los playones y garaje propio.
## godot --headless --path . --fixed-fps 60 res://tests/street_test.tscn -- tacto | calle | accesos | garaje | viejo | semaforos | carteles | telefono | frieren | planos | casas | obra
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
	while w.traffic.list.filter(func(c: Dictionary) -> bool: return c.m == "raya_moto").size() < 4 and k < 4000:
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
	t("todas las motos llevan conductor (%d de %d)" % [ride, motos.size()], motos.size() >= 4 and ride == motos.size())
	for i in 3000:
		if w.traffic._make(Vector2i(5, 1), Vector2i(5, 2), 0.0).m == "raya_moto":
			t("no salen mas motos que conductores", false)
			break
	w.traffic.list.clear()
	await wait(0.2)
	t("sin motos no quedan conductores sueltos", w.traffic._riders.all(func(h: Human) -> bool: return not h.visible))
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


## En el iPhone la partida arranca con 10 millones; a una existente se le suman una sola vez.
func _capital() -> void:
	var m := Life.bank.total()
	t("en otros telefonos no cambia", m < 1000.0)
	Life.save_game()
	Life.rich = true
	Life.load_game(0)
	t("partida existente: suma 10 millones", absf(Life.bank.total() - m - 10000000.0) < 0.01)
	Life.save_game()
	Life.load_game(0)
	t("una sola vez", absf(Life.bank.total() - m - 10000000.0) < 0.01)
	Life.new_game(1, {"name": "Ana", "look": Look.default_look()}, "vida")
	t("partida nueva: exactamente 10 millones", absf(Life.bank.total() - 10000000.0) < 0.01)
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
	var font: Font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
	var missing := []
	var kana := RegEx.create_from_string("[\\x{3040}-\\x{30ff}\\x{4e00}-\\x{9fff}]")
	for v: Dictionary in CityPlan.venues.values():
		if v.type == "lobby":
			continue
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
	var fronts := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.type != "lobby").size()
	t("hay un rótulo por local", big == fronts)


# ------------------------------------------------------------- telefonos: calidad automatica y boton atras

func _telefono() -> void:
	var lv := func(s: String, m: String, g: String, r: float) -> int: return GraphicsSettings.level_for(s, m, g, r)
	t("iPhone 12 usa calidad alta", lv.call("iOS", "iPhone13,2", "Apple A14 GPU", 4.0) == 2)
	t("un iPhone más viejo usa media y uno muy nuevo ultra", lv.call("iOS", "iPhone12,1", "", 4.0) == 1 and lv.call("iOS", "iPhone17,1", "", 8.0) == 3)
	t("Android de gama baja", lv.call("Android", "", "Mali-G52", 4.0) == 0 and lv.call("Android", "", "Adreno (TM) 610", 4.0) == 0 and lv.call("Android", "", "PowerVR Rogue GE8320", 3.0) == 0)
	t("Android de gama media", lv.call("Android", "", "Adreno (TM) 619", 6.0) == 1 and lv.call("Android", "", "Mali-G68", 6.0) == 1 and lv.call("Android", "", "Adreno (TM) 642L", 6.0) == 1)
	t("Android de gama alta", lv.call("Android", "", "Adreno (TM) 740", 8.0) == 2 and lv.call("Android", "", "Mali-G78", 8.0) == 2 and lv.call("Android", "", "Samsung Xclipse 940", 8.0) == 2)
	t("poca memoria manda", lv.call("Android", "", "Adreno (TM) 650", 3.0) == 0)
	# Baja solo cuando no llega
	SaveSystem.set_setting("quality", -1)
	var g := GraphicsSettings
	var from: int = g.level
	g.adaptive = true
	for i in 1400:
		g._process(0.045)
	t("si el teléfono no llega baja la calidad y termina en 30 parejos", from == 2 and g.level == 0 and g.target_fps() == 30)
	SaveSystem.set_setting("quality", 2)
	t("elegirla a mano la deja fija", g.level == 2 and g.target_fps() == 60)
	for i in 600:
		g._process(0.045)
	t("a mano solo cede la resolución", g.level == 2 and is_equal_approx(g.scale, g.profile.min_scale))
	SaveSystem.set_setting("quality", -1)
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

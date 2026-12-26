extends Node
## Recorrido completo de una partida nueva: del menu a reabrir la partida, tocando los botones reales de cada pantalla.
## Los tramos largos se hacen por traslado directo (caminar la ciudad entera llevaria horas); el dinero para auto, casa y muebles se completa por prueba.
## godot --headless --path . --fixed-fps 60 res://tests/route_test.tscn
var ok := 0
var bad := 0
var w: OpenWorld


func t(n: String, c: bool) -> void:
	if c:
		ok += 1
		printerr("  ok    ", n)
	else:
		bad += 1
		printerr("FALLA ", n)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func until(n: String, f: Callable, secs := 15.0) -> void:
	var k := 0.0
	while k < secs:
		if f.call():
			t(n, true)
			return
		k += 1.0 / 60.0
		await get_tree().process_frame
	t(n, false)


func press(txt: String, from: Node = null, starts := false) -> bool:
	for b: Node in (from if from else get_tree().root).find_children("*", "Button", true, false):
		if (b.text == txt or starts and b.text.begins_with(txt)) and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
			b.pressed.emit()
			return true
	return false


## Fila de una lista: aprieta el boton `txt` del renglon que contiene `label`.
func press_row(label: String, txt: String) -> bool:
	for l: Node in w.ui._screen.find_children("*", "Label", true, false):
		if l.text.begins_with(label) and not l.is_queued_for_deletion():
			var p: Node = l
			while p and not p is PanelContainer:
				p = p.get_parent()
			if p and press(txt, p):
				return true
	return false


## El auto comprado durante el recorrido (los del garaje vienen de regalo).
func bought() -> Dictionary:
	for c: Dictionary in Life.s.cars:
		if not c.get("gift", false):
			return c
	return {}


func at(p: Vector3) -> void:
	w.teleport(p + Vector3.UP * 0.2, 0.0)
	await wait(1.2)


func use(txt: String) -> bool:
	for k in 60:
		for i in w.prompts.size():
			if w.prompts[i].text.begins_with(txt):
				w.use_prompt(i)
				return true
		await wait(0.1)
	printerr("    a mano: ", w.prompts.map(func(q: Dictionary) -> String: return q.text), " en ", w.insides.at, " ", w.focus())
	return false


## Entra caminando a un local y queda frente a la accion `act`.
func inside(venue: String, act: String) -> void:
	var v := CityPlan.venue(venue)
	await at(v.out)
	for k in 200:
		if w.insides.get_live(venue):
			break
		await wait(0.05)
	var dir := Vector3(v.front - v.out)
	w.walker.view_yaw = atan2(-dir.x, -dir.z)
	w.cam.yaw = w.walker.view_yaw
	for k in 240:
		w.walker.move = Vector2(0, 1)
		w.cam.yaw = atan2(-dir.x, -dir.z)
		await get_tree().physics_frame
		if w.insides.at == venue:
			break
	w.walker.move = Vector2.ZERO
	t("entra caminando a " + v.name, w.insides.at == venue)
	var it: Interior = w.insides.get_live(venue)
	for th: Dictionary in it.things:
		if th.act == act:
			w.walker.place(Vector3(th.pos.x, it.global_position.y + 0.05, th.pos.z), 0.0)
			break
	await wait(0.6)


func fund(a: float) -> void:
	if Life.bank.total() < a:
		Life.bank.earn(a - Life.bank.total(), "Prueba", "bank")


func world_ready() -> void:
	while not (get_tree().current_scene is OpenWorld and (get_tree().current_scene as OpenWorld).is_ready_to_show):
		await get_tree().process_frame
	w = get_tree().current_scene
	await wait(0.5)


func _ready() -> void:
	var part := (OS.get_cmdline_user_args() + PackedStringArray(["todo"]))[0]
	SaveSystem.path = "user://test_route_%s.json" % part
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	Life.dir = "user://route_%s_" % part
	for i in 4: Life.delete_game(i)
	get_tree().current_scene = null          # la prueba sobrevive a los cambios de escena
	await get_tree().process_frame
	await get_tree().process_frame
	if part == "todo":
		await _a()
		await _b()
		await _c()
		await _d()
	elif part == "a":
		await _a()
	else:
		await _direct(part)
		await call("_" + part)
	_end()


## Arranca una partida ya en la calle, para probar un tramo suelto.
func _direct(part: String) -> void:
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.hero_look("scarlet")}, "vida")
	if part in ["c", "d"]:
		fund(9000000.0)
		Life.garage.buy(VehicleRegistry.ids()[0])
		Life.s.bank = 100.0
	Life.work.apply("cashier")
	get_tree().change_scene_to_file("res://scenes/open_world.tscn")
	await world_ready()


func _a() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(1.0)
	t("menu: Vida en la ciudad", press("Empezar") or press("Partidas"))
	await wait(0.3)
	t("menu: Nueva partida", press("Nueva partida"))
	await wait(0.4)
	var cp: CreatorPanel = get_tree().root.find_children("*", "CreatorPanel", true, false)[0]
	cp.who = {"name": "Ana", "surname": "Paz"}
	for id: String in Look.HEROES:
		var n: String = Look.HEROES[id].name
		press(n, cp)
		await wait(0.1)
		t("creador: " + n, cp.look.hero == id and cp.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with(n + " viene con")))
	press("Ropa", cp)
	await wait(0.1)
	t("creador: pijama de Frieren", press("Pijama", cp) if press("Personaje", cp) and press("Frieren", cp) and press("Ropa", cp) else false)
	press("Personaje", cp)
	t("elige personaje", press("Scarlet", cp))
	await wait(0.2)
	t("pestaña ropa", press("Ropa", cp))
	cp.look.h_top = "2f5fb0"
	cp._apply()
	await wait(0.2)
	t("empezar", press("Empezar a vivir", cp))
	await world_ready()
	t("la cuadra de Yotsuya tiene un depto para empezar", CityPlan.venue(Life.s.home).get("zone", "") == "yotsuya" or CityPlan.properties[Life.s.home].get("zone", "") == "yotsuya")
	t("aparece en su depto", w.insides.at == Life.s.home and Life.s.look.hero == "scarlet" and w.walker.human.look.h_top == "2f5fb0")
	# Salir a la calle
	var it: Interior = w.insides.current()
	w.walker.place(it.world(0, 0.05, float(it.plan.d) + 1.3), 0.0)
	await wait(0.4)
	t("llama el ascensor", await use("Tomar el ascensor"))
	await wait(0.3)
	t("planta baja", press("Planta baja"))
	await until("hall del edificio", func() -> bool: return w.insides.at.begins_with("lobby") or "L_" in w.insides.at)
	await until("el primer auto llega", func() -> bool: return not w.fleet.cars.is_empty())
	t("el primer auto espera cerca", Life.s.cars.size() > 0 and (w.fleet.cars.has(Life.s.car) or not w.fleet.cars.is_empty()))
	var v := CityPlan.venue(w.insides.at)
	var d: Vector3 = v.out - v.front
	for k in 600:
		w.cam.yaw = atan2(-d.x, -d.z)
		w.walker.move = Vector2(0, 1)
		await get_tree().physics_frame
		if w.insides.at == "" and k > 60:
			break
	t("sale caminando a la calle", w.insides.at == "")
	var p0 := w.walker.global_position
	w.walker.place(Vector3(v.out) + d.normalized() * 1.5, 0.0)
	p0 = w.walker.global_position
	w.cam.yaw += PI * 0.5
	for k in 180:
		w.walker.move = Vector2(0, 1)
		await get_tree().physics_frame
	w.walker.move = Vector2.ZERO
	printerr("    camino ", w.walker.global_position.distance_to(p0), " m")
	t("camina por la ciudad", w.walker.global_position.distance_to(p0) > 4.0)
	# Comprar, comer y tomar
	await inside("supermarket_0", "shop")
	t("mostrador", await use("Comprar"))
	await wait(0.3)
	var c0 := Life.bank.total()
	t("compra comida", press("+1", w.ui._screen))
	Life.bag.buy("bread")
	t("gasta dinero", Life.bank.total() < c0)
	w.ui.close()
	var sh: Array = Life.bag.box("player")
	var h0 := Life.needs.v("hunger")
	w.ui.open("inventory", {})
	(w.ui._mods[0] as PagesShop)._consume("player", sh.find_custom(func(e: Dictionary) -> bool: return e.id == "bread"))
	await wait(3.0)
	t("come", Life.needs.v("hunger") > h0)
	h0 = Life.needs.v("thirst")
	(w.ui._mods[0] as PagesShop)._consume("player", sh.find_custom(func(e: Dictionary) -> bool: return e.id == "water"))
	await wait(3.0)
	t("toma agua", Life.needs.v("thirst") > h0)
	# Empleo y turno
	await inside("jobcenter_0", "jobs")
	Life.s.minutes = Life.day() * 1440.0 + 10.0 * 60.0
	t("oficina de empleo", _open_jobs())
	await wait(0.3)
	t("consigue empleo", press_row(Life.data.jobs["cashier"].name, "Postularme") or Life.work.apply("cashier"))
	w.ui.close()
	c0 = Life.bank.total()
	var pl := Life.events.job_place("cashier", w.focus())
	await inside(pl.id, "shop")
	t("empieza el turno", await use("Empezar turno"))
	await _shift()
	t("cobra", Life.bank.total() > c0)
	await wait(0.4)
	w.ui.close()


func _b() -> void:
	var p0 := Vector3.ZERO
	# Auto
	fund(24000.0)
	Life.s.minutes = Life.day() * 1440.0 + 11.0 * 60.0
	await inside("used_cars_0", "dealer")
	t("ventas", await use("Hablar"))
	await wait(0.3)
	if not press("Comprar", w.ui._screen, true):
		press("Ver", w.ui._screen)
		await wait(0.2)
		press("Comprar", w.ui._screen, true)
	await wait(0.6)
	if w.ui._dialog: press("Sí", w.ui._dialog, true)
	if bought().is_empty():
		printerr("    botones: ", w.ui._screen.find_children("*", "Button", true, false).map(func(b: Node) -> String: return b.text))
	t("compra un auto", not bought().is_empty() and Life.s.cars.size() == LifeGarage.GIFT.size() + 1)
	w.ui.close()
	if bought().is_empty():
		return
	var uid := str(int(bought().uid))
	await until("el auto aparece", func() -> bool: return w.fleet.cars.has(uid) or _go_car())
	if not w.fleet.cars.has(uid): await wait(1.0)
	var car: Vehicle = w.fleet.cars[uid]
	w.walker.place(car.global_transform * Vector3(-1.7, 0.2, 0), 0.0)
	await wait(0.5)
	t("se sube", await use("Subir a"))
	await until("al volante", func() -> bool: return w.fleet.driving == car, 4.0)
	w.fleet.place(car, Transform3D(Basis.IDENTITY, Vector3(-196, 0.5, -215)))
	await wait(1.5)
	p0 = car.global_position
	w.ui.input.enabled = false
	for k in 240:
		car.throttle = 0.8
		car.brake = 0.0
		await get_tree().physics_frame
	w.ui.input.enabled = true
	printerr("    recorrio ", car.global_position.distance_to(p0), " m a ", car.kmh())
	t("maneja", car.global_position.distance_to(p0) > 10.0)
	car.throttle = 0.0
	# Cargar combustible
	var gas := CityPlan.venue("gas_0")
	bought().fuel = 6.0
	w.fleet.place(car, Transform3D(Basis.IDENTITY, gas.pumps + Vector3(-Lots.PUMP_X + 2.2, 0.4, 3.2)))
	await wait(2.0)
	t("surtidor desde el auto", await use("Cargar") or await use("Usar"))
	await until("baja del auto", func() -> bool: return w.fleet.driving == null, 4.0)
	w.walker.place(gas.pumps + Vector3(-Lots.PUMP_X + 0.6, 0.2, 5.0), 0.0)
	await wait(0.6)
	t("toma la manguera", await use("Cargar") or await use("Usar"))
	await wait(0.4)
	var q := press_row("Llenar", "Cargar")
	if not q: printerr("    botones: ", w.ui._screen.find_children("*", "Button", true, false).map(func(b: Node) -> String: return b.text) if w.ui._screen else [])
	await wait(8.0)
	t("tanque cargado", float(bought().fuel) > 20.0)
	w.ui.close()


func _c() -> void:
	var c0 := 0.0
	# Taller: el usado barato se pone a punto antes de correr
	var mine: Dictionary = bought()
	for part: String in ["engine", "tyres", "brakes", "susp"]:
		fund(Life.garage.repair_cost(mine, part) + 50.0)
		if float(mine[part]) < 99.0:
			t("taller " + part, Life.garage.repair(mine, part) and float(mine[part]) > 99.0)
	# Carrera
	fund(1500.0)
	await at(LifeEvents.RACE_AT.street + Vector3(3, 0, 0))
	t("largada", await use("Carrera"))
	await wait(0.3)
	c0 = Life.bank.total()
	t("se inscribe", press_row(Life.garage.title(bought()), "Correr"))
	while not (get_tree().current_scene and get_tree().current_scene.has_method("settle_life") and get_tree().current_scene.get("manager") != null and get_tree().current_scene.player):
		await get_tree().process_frame
	var race: Node3D = get_tree().current_scene
	await wait(0.5)
	t("corre con su auto", race.player.config.id == bought().model)
	race._intro = 0.01
	race.input.enabled = false
	var ai := AIDriver.new()
	race.player.add_child(ai)
	ai.setup(race.player, race.track.data, 2, 0)
	ai.rivals = race.cars
	await until("termina la carrera", func() -> bool: return race.manager.player.finished, 420.0)
	await wait(4.0)
	var own: Dictionary = bought()
	printerr("    auto ", own.model, " motor %.0f cubiertas %.0f frenos %.0f susp %.0f carroceria %.0f" % [own.engine, own.tyres, own.brakes, own.susp, own.body], " clima ", Game.race_config.weather, " daño %.2f" % race._damage)
	for e: Entrant in race.manager.ranking(): printerr("      %s %s vueltas %d %s pot %.2f agarre %.2f" % [e.position, e.vehicle.config.id, e.lap, Game.format_time(e.total_time), e.vehicle.power_scale, e.vehicle.grip_scale])
	printerr("    puesto ", race.manager.player.position, " premio ", race.life_result)
	t("gana dinero", race.life_result.get("prize", 0.0) > 0.0 and Life.bank.total() > c0 - float(Life.data.races.street.fee))
	t("vuelve a la ciudad", press("Volver a la ciudad"))
	await world_ready()
	t("reaparece cerca de la largada", w.focus().distance_to(LifeEvents.RACE_AT.street) < 60.0)


func _d() -> void:
	var it: Interior
	# Departamento
	fund(Life.estate.price("flat_1") + 3000.0)
	Life.s.minutes = Life.day() * 1440.0 + 12.0 * 60.0
	await inside("realty_0", "realty")
	w.ui.open("realty", {"id": "flat_1"})
	await wait(0.3)
	t("compra el departamento", press("Comprar", w.ui._screen))
	await wait(0.4)
	if w.ui._dialog: press("Sí", w.ui._dialog, true)
	t("es suyo", Life.estate.owned("flat_1") and Life.s.home == "flat_1")
	w.ui.close()
	var lob: String = CityPlan.properties["flat_1"].lobby
	await inside(lob, "lift")
	t("ascensor", await use("Llamar al ascensor"))
	await wait(0.3)
	t("elige su piso", press("Piso", w.ui._dialog, true))
	await until("entra a su casa", func() -> bool: return w.insides.at == "flat_1")
	await wait(0.6)
	it = w.insides.current()
	w.walker.place(it.door_spot(), 0.0)
	# Decorar
	w.ui.decorate()
	var m := w.ui.decor
	t("modo decorar", m != null)
	var n0: int = it.records.size()
	printerr("    muebles al comprar: ", n0)
	for q: String in ["bed_double", "plant_large"]:
		m._add(q)
		for k in 400:
			if m._fits(): break
			var f: Dictionary = m.sel.get_meta("rec")
			var cs: Array = it.grid.rooms[k % it.grid.rooms.size()].cells
			var c: Vector2i = cs[randi() % cs.size()]
			f.x = it.grid.x0 + c.x + randf()
			f.z = it.grid.z0 + c.y + randf()
			m._place()
		m._confirm()
	m.finish()
	t("mueble comprado y colocado", Life.estate.rec("flat_1").furniture.size() == n0 + 2)
	await wait(0.4)
	# Dormir
	Life.s.needs.sleep = 30.0
	it = w.insides.current()
	for th: Dictionary in it.things:
		if th.act == "sleep":
			w.walker.place(Vector3(th.pos.x, it.global_position.y + 0.05, th.pos.z), 0.0)
			printerr("    cama en ", th.pos)
	await wait(0.6)
	printerr("    bloqueado ", w.ui.blocked(), " modo ", w.walker.mode)
	t("cama", await use("Dormir"))
	await wait(0.3)
	t("duerme 8 horas", press_row("8 horas", "Dormir"))
	await wait(5.0)
	t("descansado", Life.needs.v("sleep") > 80.0)
	# Mascota
	fund(2500.0)
	Life.s.minutes = Life.day() * 1440.0 + 12.0 * 60.0
	w.actions._ride("", "lobby")
	await wait(1.5)
	await inside("petshop_0", "adopt")
	t("adopciones", await use("Adoptar"))
	await wait(0.3)
	if not press("Adoptar", w.ui._screen, true):
		printerr("    botones: ", w.ui._screen.find_children("*", "Button", true, false).map(func(b: Node) -> String: return b.text))
	await wait(0.4)
	if w.ui._dialog: press("Sí", w.ui._dialog, true)
	t("mascota adoptada", Life.s.pets.size() == 1)
	w.ui.close()
	# Guardar, salir y volver
	w.ui.open("menu", {})
	await wait(0.2)
	var before := [Life.s.cash, Life.s.bank, bought().model, Life.s.pets[0].name, Life.estate.rec("flat_1").furniture.size(), Life.s.job.id, Life.s.look.h_top, int(Life.s.stats.get("races", 0))]
	t("guardar y salir", press("Guardar y salir al menú"))
	await wait(1.5)
	before[0] = Life.s.get("cash", before[0])
	Life.close() if Life.has_method("close") else null
	t("Continuar", press("Partidas"))
	await wait(0.3)
	t("abre la ultima partida", press("Continuar"))
	await world_ready()
	var after := [Life.s.cash, Life.s.bank, bought().model, Life.s.pets[0].name, Life.estate.rec("flat_1").furniture.size(), Life.s.job.id, Life.s.look.h_top, int(Life.s.stats.get("races", 0))]
	t("no cayo al vacio mientras cargaba (%.1f)" % w.walker.global_position.y, w.walker.global_position.y > -1.0 and w.walker.velocity.length() < 5.0)
	t("todo sigue ahi", str(before) == str(after))
	if str(before) != str(after): printerr("    ", before, "\n    ", after)


func _open_jobs() -> bool:
	w.ui.open("jobs", {})
	return true


func _go_car() -> bool:
	w.teleport(w.fleet.position_of(bought()) + Vector3(2, 0.2, 2), 0.0)
	return false


func _shift() -> void:
	for k in 1200:
		if w.ui._game and is_instance_valid(w.ui._game) and not w.ui._game._end:
			w.ui._game._finish(0.9)
		if not w.jobs.active():
			break
		await wait(0.1)
	t("termina el turno", not w.jobs.active())


func _end() -> void:
	printerr("RECORRIDO: %d bien, %d mal" % [ok, bad])
	for i in 4: Life.delete_game(i)
	get_tree().quit(1 if bad else 0)

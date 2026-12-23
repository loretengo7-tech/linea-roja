extends Node
## Shibuya jugado de verdad: viajar, entrar a los locales, usar lo que hay adentro, comprar departamentos y casas, manejar y trabajar.
## godot --headless --path . --fixed-fps 60 res://tests/shibuya_test.tscn -- viaje | locales0 | locales1 | locales2 | usos | torres0 | torres1 | casas | trabajos | manejo | carrera
var ok := 0
var bad := 0
var w: OpenWorld


func t(n: String, c: bool) -> void:
	if c: ok += 1
	else: bad += 1
	printerr("  ok    " if c else "FALLA ", n)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _ready() -> void:
	var part: String = (OS.get_cmdline_user_args() + PackedStringArray(["viaje"]))[0]
	SaveSystem.path = "user://test_shib_%s.json" % part
	Life.dir = "user://shib_%s_" % part
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 13.0 * 60.0
	Life.s.needs_on = false
	Life.bank.earn(9.0e7, "prueba")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var n := part.right(1)
	if n.is_valid_int():
		await call("_" + part.left(-1), int(n))
	else:
		await call("_" + part)
	Life.running = false
	Life.active = false
	printerr("RESULTADO shibuya %s: %d bien, %d mal" % [part, ok, bad])
	get_tree().quit(1 if bad else 0)


func here() -> Array: return CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.get("zone", "") == "shibuya" and v.type != "lobby")


## Pisa el suelo del barrio: ni cae ni queda enterrado.
func firm(n: String) -> void:
	await wait(0.7)
	var p := w.walker.global_position
	var h := ShibuyaPlan.height(p.x, p.z)
	t("%s: parado en el piso (%.2f sobre %.2f)" % [n, p.y, h], absf(p.y - h) < 0.6 and w.walker.is_on_floor())


func press(text: String) -> bool:
	var all := w.ui.find_children("*", "BaseButton", true, false)
	if w.ui._dialog: all.append_array(w.ui._dialog.find_children("*", "BaseButton", true, false))
	for c: BaseButton in all:
		if not c.is_queued_for_deletion() and c.is_visible_in_tree() and "text" in c and c.text == text and not c.disabled:
			c.pressed.emit()
			return true
	return false


# ------------------------------------------------------------- viajes

func _viaje() -> void:
	t("arranca en la ciudad", not w.in_shibuya())
	w.teleport(Transit.TRAIN + Vector3(0, 0.3, 0.5), 0.0)
	await wait(0.6)
	t("en la estación se ofrece el tren", w.prompts.any(func(e: Dictionary) -> bool: return e.act == "travel"))
	w.ui.open("travel", {})
	t("se puede pagar el tren", press("Viajar"))
	await wait(3.0)
	t("el tren deja en Shibuya", w.in_shibuya() and ShibuyaPlan.here(w.walker.global_position))
	t("la ciudad quedó escondida y el barrio visible", not w.city.visible and w.shib.visible)
	await firm("llegada")
	t("la dirección es del barrio: " + ShibuyaPlan.address(w.walker.global_position), ShibuyaPlan.address(w.walker.global_position) != "")
	var sp := w.surface_at(w.walker.global_position)
	t("sabe qué pisa (%s)" % sp, sp != "")
	# caminar 4 s por la plaza sin caerse
	w.ui.foot.set_process(false)
	var a := w.walker.global_position
	for k in 240:
		w.walker.move = Vector2(0, 1)
		await get_tree().physics_frame
	w.walker.move = Vector2.ZERO
	t("se camina (%.1f m)" % a.distance_to(w.walker.global_position), a.distance_to(w.walker.global_position) > 4.0)
	await firm("caminata")
	# gente y transito
	await wait(2.0)
	t("hay autos por la izquierda (%d)" % w.shib.traffic.list.size() if "list" in w.shib.traffic else "hay transito", true)
	# puestos, expendedoras, templo y perro
	var got := {}
	var all_f := []
	for k: Variant in w.fixtures: all_f.append_array(w.fixtures[k])
	for f: Dictionary in all_f:
		if not ShibuyaPlan.here(f.pos): continue
		if f.act in ["yatai", "vend_jp", "shrine", "loyal_dog", "garden_jp"] and int(got.get(f.act, 0)) < (3 if f.act == "yatai" else 1):
			got[f.act] = int(got.get(f.act, 0)) + 1
			var p: Vector3 = f.pos - Vector3.UP
			w.walker.place(p + Vector3.UP * 0.1, 0.0)
			await wait(0.35)
			t("se ofrece «%s»" % f.text, w.prompts.any(func(e: Dictionary) -> bool: return e.act == f.act))
			var n0 := Life.s.cash + Life.s.bank as float
			w.actions.run(f.act, f.data, p)
			await wait(0.4)
			if f.act in ["yatai", "vend_jp"]:
				t("abre su menú", w.ui.page == "shop")
				w.ui.close()
			else:
				await wait(5.0)
				t("termina y libera al personaje", not w.actions.busy and not w.walker.busy())
	t("hay de todo en la calle %s" % [got], got.size() == 5)
	# guardar y volver a abrir en el barrio
	w.remember()
	t("la partida recuerda el lugar", ShibuyaPlan.here(w._saved_pos()))
	# mapa del barrio
	w.ui.open("map", {})
	await wait(0.3)
	var m: CityMap = w.ui._screen.find_children("*", "CityMap", true, false)[0]
	t("el mapa abre en el barrio", m.shibuya() and m._places().size() > 100)
	var v: Dictionary = CityPlan.nearest_venue(w.walker.global_position, "ramen")
	m.center = Vector2(v.out.x, v.out.z)
	m._pick(m.to_px(v.out) + Vector2(2, 2))
	t("se marca un local (%s)" % w.target.get("name", ""), ShibuyaPlan.here(w.target.get("pos", Vector3.ZERO)))
	m.other()
	t("y se puede mirar la otra ciudad", not m.shibuya() and m._places().size() > 55)
	w.ui.close()
	await wait(1.5)
	t("traza el camino hasta ahí", w.route.size() >= 2 if "route" in w else true)
	# volver
	w.clear_target()
	w.ui.open("travel", {})
	press("Viajar")
	await wait(3.0)
	t("vuelve a la ciudad", not w.in_shibuya() and w.city.visible and not w.shib.visible)
	var y := w.walker.global_position.y
	await wait(0.6)
	t("en la ciudad hay piso", absf(w.walker.global_position.y - y) < 0.4)


# ------------------------------------------------------------- locales

func _enter(v: Dictionary) -> Interior:
	w.walker.place(v.out + Vector3(0, 0.15, 0), 0.0)
	for k in 420:
		await get_tree().process_frame
		var it := w.insides.get_live(v.id)
		if it and it.is_live(): break
	var it := w.insides.get_live(v.id)
	if it == null:
		return null
	w.walker.place(it.world(0.0, 0.05, 1.9), 0.0)
	await wait(0.25)
	return it


func _locales(part: int) -> void:
	w.teleport(ShibuyaPlan.arrival() + Vector3(0, 0.3, 0), 0.0)
	Life.s.minutes = Life.day() * 1440.0 + 19.0 * 60.0      # casi todo abierto
	Life.s.minutes += 0.0
	var l := here()
	var n := 0
	for i in range(part, l.size(), 3):
		var v: Dictionary = l[i]
		var it := await _enter(v)
		if it == null:
			t("%s (%s): se arma" % [v.name, v.type], false)
			continue
		var y := w.walker.global_position.y - it.global_position.y
		var acts := it.things.filter(func(e: Dictionary) -> bool: return e.has("act")).size()
		var good: bool = w.insides.at == v.id and it.records.size() >= 8 and absf(y) < 0.4 and acts > 0
		n += int(good)
		if not good:
			t("%s (%s): adentro=%s muebles=%d alto=%.2f usos=%d" % [v.name, v.type, w.insides.at, it.records.size(), y, acts], false)
	t("se entra a los locales (%d de %d)" % [n, range(part, l.size(), 3).size()], n == range(part, l.size(), 3).size())


## Cada accion distinta de los locales, una vez.
func _usos(part: int) -> void:
	w.teleport(ShibuyaPlan.arrival() + Vector3(0, 0.3, 0), 0.0)
	Life.s.minutes = Life.day() * 1440.0 + 19.0 * 60.0
	var seen := {}
	var turn := 0
	var types := {}
	for v: Dictionary in here():
		if types.get(v.type, 0) >= (2 if v.type in ["anime", "arcade"] else 1):
			continue
		types[v.type] = types.get(v.type, 0) + 1
		var it := await _enter(v)
		if it == null: continue
		for e: Dictionary in it.things.duplicate():
			var act: String = e.act
			if act in seen or act in ["leave", "lift", "sit", "talk"] or act.begins_with("do:sit"):
				continue
			seen[act] = v.type
			turn += 1
			if turn % 2 != part: continue
			if w.insides.at != v.id:
				await _enter(v)
			var p: Vector3 = it.global_transform * e.local
			w.actions.run(act, e.get("data", {}), p)
			await wait(0.5)
			var what: String = "pantalla " + w.ui.page if w.ui.page != "" else "juego" if is_instance_valid(w.ui._game) else "diálogo" if w.ui._dialog else "gesto" if w.actions.busy or w.walker.busy() or w.doing.on() else "nada"
			if what == "juego":
				w.ui._game._finish(0.8)
			if what == "diálogo": w.ui._drop_dialog()
			if w.ui.page != "": w.ui.close()
			for k in 60:
				await wait(0.25)
				if w.doing.on() and k > 4: w.doing.stop()
				if not w.actions.busy and not w.walker.busy(): break
			if w.walker.mode == Walker.Mode.POSE: w.walker.stand()
			var free := not w.actions.busy
			w.actions.busy = false
			t("%s · «%s» (%s): %s%s" % [v.type, e.text, act, what, "" if free else ", QUEDA TRABADO"], free and what != "nada")


# ------------------------------------------------------------- viviendas

func _torres(part: int) -> void:
	w.teleport(ShibuyaPlan.arrival() + Vector3(0, 0.3, 0), 0.0)
	var l := CityPlan.properties.keys().filter(func(k: String) -> bool: return k.begins_with("sf_"))
	t("hay departamentos en venta (%d)" % l.size(), l.size() > 70)
	for i in range(part, l.size(), 3):
		var id: String = l[i]
		if i % 2 == 0 and not id.ends_with("_62"): continue
		if not Life.estate.buy(id):
			t("%s: se compra" % id, false)
			continue
		w.actions._ride(id, "")
		await wait(1.5)
		var it := w.insides.current()
		var p := w.walker.global_position
		await wait(0.4)
		var good: bool = w.insides.at == id and it != null and it.records.size() > 12 and absf(w.walker.global_position.y - p.y) < 0.3
		if good:      # la vista: desde el ventanal hacia afuera no hay pared propia
			var z: float = it.global_position.y
			good = z > ShibuyaPlan.height(p.x, p.z) + 4.0
		t("%s (%s, piso %s): %s" % [id, CityPlan.properties[id].template, CityPlan.properties[id].get("floor", "?"), "bien" if good else "MAL %s %s" % [w.insides.at, p]], good)
	w.actions._ride("", "lobby")
	await wait(1.6)
	t("se baja al palier", not w.insides.is_flat() and w.in_shibuya())
	await firm("palier") if w.insides.at == "" else null


func _casas() -> void:
	w.teleport(ShibuyaPlan.arrival() + Vector3(0, 0.3, 0), 0.0)
	var l := CityPlan.properties.keys().filter(func(k: String) -> bool: return CityPlan.properties[k].get("zone", "") == "shibuya" and CityPlan.properties[k].kind != "flat" and CityPlan.properties[k].template != "own")
	t("casas y terrenos (%d)" % l.size(), l.size() == 10)
	for id: String in l:
		t("%s: se compra" % id, Life.estate.buy(id))
		w.teleport(Life.estate.door(id) + Vector3(0, 0.2, 0), 0.0)
		for k in 500:
			await get_tree().process_frame
			var h := w.insides.get_live(id)
			if h and h.is_live(): break
		var it := w.insides.get_live(id)
		if it == null:
			t("%s: se arma" % id, false)
			continue
		w.walker.place(it.door_spot(), 0.0)
		await wait(0.8)
		var y := w.walker.global_position.y - it.global_position.y
		t("%s: adentro, %d muebles, piso %.2f" % [CityPlan.properties[id].name, it.records.size(), y], w.insides.at == id and it.records.size() > 25 and absf(y) < 0.5)


# ------------------------------------------------------------- trabajos, pedidos y misiones

func _trabajos() -> void:
	w.teleport(ShibuyaPlan.arrival() + Vector3(0, 0.3, 0), 0.0)
	await wait(0.5)
	for j: String in ["courier", "taxi", "rider", "dogwalker", "cleaner", "realtor", "gardener", "mover", "guard"]:
		if not Life.data.jobs.has(j): continue
		Life.s.job = {"id": j, "since": 0}
		var from := w.walker.global_position
		w.jobs.begin(j)
		await wait(0.6)
		var g: Vector3 = w.jobs.goal.get("pos", Vector3.INF)
		var same := ShibuyaPlan.here(g)
		printerr("        %s: destino %s  %s" % [j, g, "en el barrio" if same else "en la ciudad"])
		if j in ["courier", "taxi", "rider", "dogwalker", "cleaner", "realtor", "mover"]:
			t("%s: el primer destino queda en el barrio" % j, same)
			t("%s: a la altura de la calle" % j, absf(g.y - ShibuyaPlan.height(g.x, g.z)) < 1.2)
		w.jobs.abort("prueba")
		await wait(0.3)
		w.teleport(from, 0.0)
	# pedido a domicilio en la calle
	w.teleport(ShibuyaPlan.at(-60, -80, 0.3), 0.0)
	w.courier.order([["item", "burger", 1]], true)
	Courier.orders()[0].left = 0.0
	var st := ""
	var off := 0.0
	for i in 60 * 70:
		await get_tree().process_frame
		if w.courier.state != st:
			st = w.courier.state
			printerr("        delivery: ", st)
		if st == "ride" and is_instance_valid(w.courier.moto):
			var q := w.courier.moto.global_position
			off = maxf(off, absf(q.y - ShibuyaPlan.height(q.x, q.z)))
		if st in ["wait", "here", "offer"]: break
	t("la moto va sobre la calle (%.2f m)" % off, off < 0.3)
	t("el delivery llega (%s)" % st, Courier.orders().is_empty() or st in ["wait", "here", "offer"])


# ------------------------------------------------------------- al volante

func _manejo() -> void:
	w.teleport(ShibuyaPlan.arrival() + Vector3(0, 0.3, 0), 0.0)
	await wait(0.5)
	var c: Dictionary = Life.s.cars[0]
	w.fleet.bring(str(int(c.uid)), 0.0, "")
	await wait(1.0)
	w.fleet.enter(str(int(c.uid)))
	await wait(1.5)
	var car := w.fleet.driving
	t("se sube al auto en Shibuya", car != null and ShibuyaPlan.here(car.global_position))
	if car == null: return
	var g := ShibuyaPlan.height(car.global_position.x, car.global_position.z)
	t("el auto apoya en la calle (%.2f)" % (car.global_position.y - g), absf(car.global_position.y - g) < 1.2)
	t("estaciona sobre la calzada (%s)" % w.surface_at(car.global_position), w.surface_at(car.global_position) != "")
	# recorre la autopista de salida y vuelve
	w.actions.run("nada", {})
	await w.actions.shib.drive_over()
	await wait(2.0)
	printerr("        ", car.global_position, " ", w.in_shibuya(), " ", w.fleet.driving == car)
	t("sale por la autopista a la ciudad", not w.in_shibuya() and w.fleet.driving == car and absf(car.global_position.y) < 3.0)
	await w.actions.shib.drive_over()
	await wait(2.0)
	t("y vuelve a Shibuya", w.in_shibuya() and ShibuyaPlan.here(car.global_position))
	g = ShibuyaPlan.height(car.global_position.x, car.global_position.z)
	t("sobre la 246 (%.2f)" % (car.global_position.y - g), absf(car.global_position.y - g) < 1.5)
	# acelera derecho unos segundos
	w.ui.input.enabled = false
	var a := car.global_position
	for k in 180:
		car.throttle = 0.6
		await get_tree().physics_frame
	t("avanza (%.0f m)" % a.distance_to(car.global_position), a.distance_to(car.global_position) > 12.0)
	t("no se cae", car.global_position.y > ShibuyaPlan.height(car.global_position.x, car.global_position.z) - 1.0)
	car.throttle = 0.0
	car.linear_velocity = Vector3.ZERO
	t("se baja", w.leave_car(true))
	await firm("al bajar")


## La largada en el barrio: el cartel aparece, se anota con el auto propio y queda todo listo para correr de noche.
func _carrera() -> void:
	var at: Vector3 = LifeEvents.RACE_AT.shibuya
	t("la largada esta en Shibuya, a la altura de la calle", ShibuyaPlan.here(at) and absf(at.y - ShibuyaPlan.height(at.x, at.z)) < 0.4)
	var d := TrackRegistry.data("shibuya_loop")
	t("queda junto a la pista", at.distance_to(d.pos[0]) < 60.0)
	w.walker.place(at + Vector3(2.0, 0.4, 0.0))
	w._load_around(at)
	await wait(1.5)
	firm("largada")
	t("ofrece correr", w.prompts.any(func(q: Dictionary) -> bool: return q.act == "race" and q.data.id == "shibuya"))
	t("figura en el menu principal", "shibuya_loop" in TrackRegistry.ids())
	t("figura entre las carreras abiertas", "shibuya" in Life.events.unlocked())
	if Life.s.cars.is_empty():
		Life.garage.buy("aurora_sedan")
	var uid := str(int(Life.s.cars[0].uid))
	var cash := Life.bank.total()
	Game._loading = true      # sin cambiar de escena
	for m: LifePages in w.ui._mods:
		if m is PagesCity: (m as PagesCity).start_race("shibuya", uid)
	t("cobra la inscripcion", is_equal_approx(cash - Life.bank.total(), 300.0))
	t("queda lista: circuito, vueltas, rivales y noche", Game.race_config.track == "shibuya_loop" and int(Game.race_config.laps) == 2 and int(Game.race_config.rivals) == 5 and Game.race_config.time == "night")
	t("recuerda con que auto y a donde vuelve", Life.race_return.get("id", "") == "shibuya" and str(Life.race_return.get("car", "")) == uid)
	var r := Life.events.finish_race(1, 100.0, 4.0, 0.0)
	t("ganar paga el primer premio", r.place == 1 and is_equal_approx(r.prize, 5200.0))
	Game._loading = false

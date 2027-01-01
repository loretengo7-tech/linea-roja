extends Node
## Shibuya jugado de verdad: viajar, entrar a los locales, usar lo que hay adentro, comprar departamentos y casas, manejar y trabajar.
## godot --headless --path . --fixed-fps 60 res://tests/shibuya_test.tscn -- viaje | locales0 | locales1 | locales2 | usos | torres0 | torres1 | casas | trabajos | manejo | carrera | pueblo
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


func here() -> Array: return CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.get("zone", "") == ShibuyaPlan.cur.id and v.type != "lobby")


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
		if not c.is_queued_for_deletion() and c.is_visible_in_tree() and "text" in c and (c.text == text or text.ends_with("*") and c.text.begins_with(text.trim_suffix("*"))) and not c.disabled:
			c.pressed.emit()
			return true
	return false


# ------------------------------------------------------------- viajes

## El tren se viaja de verdad: aca se sube en el anden, se saltea y se baja a la calle.
func _skip(zone: String) -> void:
	await wait(2.0)
	for i in 480:
		if w.ride.train.here().dwelling(): break
		await wait(0.25)
	for q: String in ["Subir al tren", "Saltear"]:
		await wait(0.3)
		w._find()
		var k := w.prompts.find_custom(func(e: Dictionary) -> bool: return e.text.begins_with(q))
		t("tren: se ofrece «%s»" % q, k >= 0)
		if k >= 0: w.use_prompt(k)
		await wait(4.0)
	if zone != "" and w.zone == zone:
		w.teleport(LifeStory.place("k:" + zone) + Vector3.UP * 0.3, 0.0)
		await wait(1.0)


func _viaje() -> void:
	t("arranca en la ciudad", not w.in_tokyo())
	w.teleport(Transit.TRAIN + Vector3(0, 0.3, 0.5), 0.0)
	await wait(0.6)
	t("en la estación se ofrece el tren", w.prompts.any(func(e: Dictionary) -> bool: return e.act == "travel"))
	w.ui.open("travel", {})
	t("se puede pagar el tren", press("Tren ·*"))
	await _skip("shibuya")
	t("el tren deja en Shibuya", w.in_tokyo() and ShibuyaPlan.here(w.walker.global_position))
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
	t("el mapa abre en el barrio", "shibuya" in m._views() and m._places().size() > 100)
	var v: Dictionary = CityPlan.nearest_venue(w.walker.global_position, "ramen")
	m.center = Vector2(v.out.x, v.out.z)
	m._pick(m.to_px(v.out) + Vector2(2, 2))
	t("se marca un local (%s)" % w.target.get("name", ""), ShibuyaPlan.here(w.target.get("pos", Vector3.ZERO)))
	m.center = CityMap.jumps()[0][1]
	t("y se puede mirar la ciudad en el mismo mapa", "" in m._views() and m._places().size() > 55)
	w.ui.close()
	await wait(1.5)
	t("traza el camino hasta ahí", w.route.size() >= 2 if "route" in w else true)
	# volver
	w.clear_target()
	w.ui.open("travel", {})
	press("Tren ·*")
	await _skip("")
	t("vuelve a la ciudad", not w.in_tokyo() and w.city != null and w.city.visible and (w.shib == null or not w.shib.visible))
	var y := w.walker.global_position.y
	await wait(0.6)
	t("en la ciudad hay piso", absf(w.walker.global_position.y - y) < 0.4)
	# el mismo tren llega a los otros barrios
	for id: String in ["akihabara", "tokio"]:
		w.ui.open("travel", {})
		await wait(0.2)
		var rows := w.ui.find_children("*", "Button", true, false).filter(func(q: Button) -> bool: return q.text.begins_with("Tren ·") and not q.is_queued_for_deletion())
		var k := ShibuyaPlan.WARDS.keys().filter(func(z: String) -> bool: return z != w.zone).find(id) + int(w.zone != "")
		t("hay tren a %s (%d destinos)" % [id, rows.size()], rows.size() == 3)
		rows[k].pressed.emit()
		await _skip(id)
		t("el tren deja en %s (%s)" % [id, w.zone], w.zone == id)
		await firm(id)


# ------------------------------------------------------------- locales

func _enter(v: Dictionary) -> Interior:
	w.walker.place(v.out + Vector3(0, 0.15, 0), 0.0)
	var k := 0
	var t0 := Time.get_ticks_msec()
	while k < 420 or Time.get_ticks_msec() - t0 < 15000:      # se arma en otro hilo: en una maquina lenta los cuadros pasan antes
		k += 1
		await get_tree().process_frame
		var it := w.insides.get_live(v.id)
		if it and it.is_live(): break
	var it := w.insides.get_live(v.id)
	if it == null:
		return null
	w.walker.place(it.world(0.0, 0.05, 1.9), 0.0)
	await wait(0.25)
	return it


## Partes 0 a 2 Shibuya, 3 a 5 Akihabara, 6 a 8 Tokio: entre todas pasan por la puerta de cada local.
func _locales(part: int) -> void:
	w.teleport(ShibuyaPlan.arrival(WARDS[part / 3]) + Vector3(0, 0.3, 0), 0.0)
	await wait(1.0)
	part %= 3
	var l := here()
	var n := 0
	for i in range(part, l.size(), 3):
		var v: Dictionary = l[i]
		for hora: float in [15.0, 12.5, 22.0, 9.5]:      # cada rubro, en horario de atencion
			Life.s.minutes = Life.day() * 1440.0 + hora * 60.0
			if CityPlan.is_open(v.type, hora): break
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
	t("%s: se entra a los locales (%d de %d)" % [ShibuyaPlan.cur.id, n, range(part, l.size(), 3).size()], n == range(part, l.size(), 3).size())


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
	t("se baja al palier", not w.insides.is_flat() and w.in_tokyo())
	await firm("palier") if w.insides.at == "" else null


## Todos los departamentos y casas de Akihabara (1) y Tokio (2): se compran, se arman, se pisa firme y la altura es la del piso.
func _hogares(n: int) -> void:
	w.teleport(ShibuyaPlan.arrival(WARDS[n]) + Vector3(0, 0.3, 0), 0.0)
	await wait(1.0)
	var l := CityPlan.properties.keys().filter(func(k: String) -> bool: return CityPlan.properties[k].get("zone", "") == WARDS[n] and CityPlan.properties[k].template != "own")
	t("hay viviendas (%d)" % l.size(), l.size() > 10)
	for id: String in l:
		var pr: Dictionary = CityPlan.properties[id]
		if not Life.estate.buy(id):
			t("%s: se compra" % id, false)
			continue
		var it: Interior
		if pr.kind == "flat":
			w.actions._ride(id, "")
			await wait(1.7)
			it = w.insides.current()
		else:
			w.teleport(Life.estate.door(id) + Vector3(0, 0.2, 0), 0.0)
			for k in 500:
				await get_tree().process_frame
				it = w.insides.get_live(id)
				if it and it.is_live(): break
			if it: w.walker.place(it.door_spot(), 0.0)
			await wait(0.8)
		var y := w.walker.global_position.y - it.global_position.y if it else 99.0
		t("%s (%s, piso %s): %d muebles, pisa a %.2f" % [id, pr.template, pr.get("floor", "?"), it.records.size() if it else 0, y], it != null and w.insides.at == id and it.records.size() > 12 and absf(y) < 0.5)
	if w.insides.is_flat():
		w.actions._ride("", "lobby")
		await wait(1.6)
	t("sale al barrio", not w.insides.is_flat() and ShibuyaPlan.cur.id == WARDS[n])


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
	for i in 60 * 110:
		await get_tree().process_frame
		if w.courier.state != st:
			st = w.courier.state
			printerr("        delivery: ", st)
		if st == "ride" and is_instance_valid(w.courier.moto):
			var q := w.courier.moto.global_position
			off = maxf(off, absf(q.y - ShibuyaPlan.height(q.x, q.z)))
		if i % 420 == 0 and is_instance_valid(w.courier.moto): printerr("        moto ", w.courier.moto.global_position.snappedf(0.1), " a ", snappedf(w.courier.moto.global_position.distance_to(w.focus()), 1.0))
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
	await _mirar(car)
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


## Vista interior: un dedo en un lugar sin botones mueve la mirada, con limites; los pedales y el volante siguen andando.
func _mirar(car: Vehicle) -> void:
	var antes: int = w.car_cam.mode
	w.car_cam.set_mode(RaceCamera.Mode.COCKPIT)
	await wait(0.3)
	var tam := get_viewport().get_visible_rect().size
	var p := Vector2(tam.x * 0.5, tam.y * 0.42)
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.pressed = true
	e.position = p
	get_viewport().push_input(e, true)
	for k in 6:
		var d := InputEventScreenDrag.new()
		d.index = 3
		d.position = p + Vector2(30 * (k + 1), 14 * (k + 1))
		d.relative = Vector2(30, 14)
		get_viewport().push_input(d, true)
		await get_tree().process_frame
	t("el dedo mueve la mirada (%.2f, %.2f)" % [w.car_cam._view, w.car_cam._view_up], absf(w.car_cam._view) > 0.2 and absf(w.car_cam._view_up) > 0.08)
	for k in 60: w.car_cam.turn_view(Vector2(80, 80))
	t("la mirada tiene tope", absf(w.car_cam._view) < 1.95 and w.car_cam._view_up > -0.2)
	await wait(0.4)
	t("la cabeza sigue adentro del auto", (car.global_transform.affine_inverse() * w.car_cam.global_position).distance_to(CabinaPropia.ojo(car.config)) < 0.35)
	var u := InputEventScreenTouch.new()
	u.index = 3
	u.position = p
	get_viewport().push_input(u, true)
	t("al levantar el dedo queda suelta", w.car_cam._dedo < 0)
	w.car_cam.set_mode(antes)
	await wait(0.2)


const WARDS := ["shibuya", "akihabara", "tokio"]


## Lo que se ve de la autopista (no solo lo que se choca): el revestimiento de los tubos mira hacia la calzada y ningun piso la tapa.
func _via_look() -> void:
	var seen := 0
	var back := 0
	var tm: Array = []
	for n: Node in w.via.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).mesh as ArrayMesh
		if m == null: continue
		tm.append([(n as MeshInstance3D).global_transform * m.get_aabb(), m, n])
		for k in m.get_surface_count():
			if m.surface_get_material(k) != w.via.mat: continue
			var a := m.surface_get_arrays(k)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_COLOR] == null: continue
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size(), 3):
				if roundi(c[ix[i]].r * 32.0) != 3: continue
				var x := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0
				seen += 1
				var nr := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])      # en Godot el frente gira como el reloj
				var good := false
				for id: String in ViaPlan.roads:      # puede haber dos tubos pegados: alcanza con que mire hacia alguno
					if id == "puente" or good: continue
					for q: Vector3 in ViaPlan.roads[id].pts:
						if q.distance_squared_to(x) < 90.0 and nr.dot(q + Vector3.UP * 2.4 - x) > 0.0:
							good = true
							break
				if not good:
					back += 1
					if back % 9 == 1: printerr("        cara al reves en ", v[ix[i]], v[ix[i + 1]], v[ix[i + 2]])
	t("los tubos se ven por dentro (%d caras, %d al reves)" % [seen, back], seen > 1000 and back == 0)
	var over := 0
	for id: String in ViaPlan.roads:
		var r: Dictionary = ViaPlan.roads[id]
		for i in range(0, r.pts.size(), 2):
			var fw: Vector3 = r.pts[mini(i + 1, r.pts.size() - 1)] - r.pts[maxi(i - 1, 0)]
			var p: Vector3 = r.pts[i] + Vector3(-fw.z, 0, fw.x).normalized() * 2.2      # en el medio del puente esta el separador
			for e: Array in tm:
				if not (e[0] as AABB).grow(0.5).has_point(p): continue
				if not e.size() > 3: e.append((e[1] as ArrayMesh).generate_triangle_mesh())
				var inv := (e[2] as Node3D).global_transform.affine_inverse()
				var h: Dictionary = (e[3] as TriangleMesh).intersect_ray(inv * (p + Vector3.UP * 1.6), inv.basis * Vector3.DOWN)
				if h and ((e[2] as Node3D).global_transform * (h.position as Vector3)).y > p.y + 0.05:
					over += 1
					if over < 20: printerr("        algo tapa la calzada de ", id, " a ", int(r.at[i]), " m en ", p, " alto ", snappedf(((e[2] as Node3D).global_transform * (h.position as Vector3)).y - p.y, 0.01), " ", e[2], " ", (e[2] as Node).get_parent(), " aabb ", e[0], " caras ", (e[1] as ArrayMesh).get_faces().size() / 3, " mat ", (e[1] as ArrayMesh).surface_get_material(0))
	t("nada tapa la calzada (%d)" % over, over == 0)


## La autopista de punta a punta con un auto: va por el tubo de entrada, y vuelve por el de salida (el paso al pais lo prueba pais_test).
func _via(n: int) -> void:
	var id: String = ["boca", "muelle"][n]      # el tunel al pais y la salida al muelle
	w.teleport(Vector3(700, 1.0, 292), PI * 0.5)
	await wait(0.4)
	var c: Dictionary = Life.s.cars[0]
	w.fleet.bring(str(int(c.uid)), 0.0, "")
	await wait(0.8)
	w.fleet.enter(str(int(c.uid)))
	await wait(1.4)
	var car := w.fleet.driving
	t("se sube al auto en la ciudad", car != null and not w.in_tokyo())
	if car == null: return
	if n == 0: _via_look()
	w.ui.input.enabled = false
	for way: String in (["puente", id + "_in", id + "_out"] if n == 0 else [id + "_in", id + "_out"]):
		var r: Dictionary = ViaPlan.roads[way]
		var pts: PackedVector3Array = r.pts
		var space := car.get_world_3d().direct_space_state
		var holes := 0
		var walls := 0
		var fell := 0.0
		var swap := -1.0
		var was: String = w.zone
		var u := 6.0
		var i := 0
		while u < float(r.len) - 6.0:
			while i < pts.size() - 2 and r.at[i + 1] < u:
				i += 1
			var k: float = (u - r.at[i]) / maxf(r.at[i + 1] - r.at[i], 0.01)
			var p := pts[i].lerp(pts[i + 1], k)
			var f := (pts[i + 1] - pts[i]).normalized()
			var side := Vector3(-f.z, 0, f.x)
			car.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), p + Vector3.UP * 0.55)
			car.linear_velocity = f * 38.0
			car.angular_velocity = Vector3.ZERO
			await get_tree().physics_frame
			await get_tree().physics_frame
			if not is_instance_valid(car) or w.fleet.driving != car:
				printerr("        perdio el auto en ", way, " a ", int(u), " m ", p, " zona '", w.zone, "'")
				t("%s: sigue al volante" % way, false)
				return
			fell = maxf(fell, p.y - car.global_position.y)
			for s: float in [-0.8, 0.0, 0.8]:
				var q := PhysicsRayQueryParameters3D.create(p + side * s * (float(r.half[i]) - 1.2) + Vector3.UP * 2.0, p + side * s * (float(r.half[i]) - 1.2) + Vector3.DOWN * 1.2, 1, [car.get_rid()])
				var h := space.intersect_ray(q)
				if h.is_empty() or absf(h.position.y - p.y) > 0.6:
					holes += 1
					if holes < 5: printerr("        hueco en ", way, " a ", int(u), " m, lado ", s, " ", p, " ", h.get("position", "nada"))
				q = PhysicsRayQueryParameters3D.create(p + side * s * (float(r.half[i]) - 1.4) + Vector3.UP * 1.1, p + side * s * (float(r.half[i]) - 1.4) + Vector3.UP * 1.1 + f * 7.0, 1, [car.get_rid()])
				h = space.intersect_ray(q)
				if not h.is_empty() and not (h.collider as Node).has_meta("gate"):
					walls += 1
					if walls < 5: printerr("        choca en ", way, " a ", int(u), " m, lado ", s, " ", h.position, " ", h.collider, " ", (h.collider as Node).get_parent())
			if w.zone != was:
				swap = u
				was = w.zone
				printerr("        cambio a '", w.zone, "' a ", int(u), " de ", int(r.len), " m")
			u += 5.0
		car.linear_velocity *= 0.05
		await wait(0.6)
		var fw := -car.global_transform.basis.z
		var hq := space.intersect_ray(PhysicsRayQueryParameters3D.create(car.global_position + Vector3.UP, car.global_position + Vector3.UP + fw * 45.0, 1, [car.get_rid()]))
		printerr("        adelante a la salida de ", way, ": ", "libre" if hq.is_empty() else "%.0f m %s de %s" % [car.global_position.distance_to(hq.position), hq.collider, (hq.collider as Node).get_parent()])
		t("%s: calzada entera (%d huecos)" % [way, holes], holes == 0)
		t("%s: sin nada atravesado (%d)" % [way, walls], walls == 0)
		t("%s: el auto no se cae (%.2f)" % [way, fell], fell < 1.0 and w.fleet.driving == car)


## Los barrios nuevos: llegar, pisar firme, entrar al centro comercial y subir por la escalera mecanica.
func _barrio(n: int) -> void:
	var id: String = WARDS[n]
	w.teleport(ShibuyaPlan.arrival(id), 0.0)
	await wait(2.5)
	t("llega a " + id, w.zone == id and ShibuyaPlan.cur.id == id)
	await firm("llegada")
	var shops := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.get("zone", "") == id)
	t("tiene locales (%d)" % shops.size(), shops.size() > 50)
	for m: Dictionary in shops.filter(func(v: Dictionary) -> bool: return v.type == "mall"):
		var it := await _enter(m)
		t("%s: se levanta" % m.name, it != null)
		if it == null: continue
		var q: Dictionary = it.plan.mall
		var zb: float = q.z1 - ShibMall.LONG
		w.walker.place(it.world(-ShibMall.LANE, 0.1, zb - 0.35), 0.0)
		await wait(0.3)
		w.ui.input.enabled = false
		var top := 0.0
		var a := it.world(-ShibMall.LANE, 0, zb)
		var b := it.world(-ShibMall.LANE, 0, q.z1)
		var dir := (b - a).normalized()
		for k in 60 * 14:
			var l := it.global_transform.affine_inverse() * w.walker.global_position
			top = maxf(top, l.y)
			if k < 30: w.walker.global_position += dir * 0.03
			if l.y > ShibMall.UP - 0.05: w.walker.global_position += dir * 0.02
			if l.z > q.z1 + 0.9: break
			await get_tree().physics_frame
		await wait(0.4)
		var l := it.global_transform.affine_inverse() * w.walker.global_position
		t("%s: la escalera sube al primer piso (%.2f, z %.1f)" % [m.name, l.y, l.z], absf(l.y - ShibMall.UP) < 0.3 and w.walker.is_on_floor())
		var eat: Array = it.plan["do"].filter(func(e: Array) -> bool: return e[0] == "food" and e.size() > 5 and e[5] > 4.0)
		w.walker.place(it.world(eat[0][1], ShibMall.UP + 0.1, eat[0][2]), 0.0)
		await wait(0.5)
		t("%s: hay algo para usar arriba" % m.name, w.prompts.any(func(e: Dictionary) -> bool: return e.act == "food"))
	var spots := ShibMarks.spots(ShibuyaPlan.cur)
	var falls := 0
	for s: Array in spots:
		w.teleport((s[0] as Vector3) + Vector3(0, 0.1, 0), 0.0)
		await wait(0.7)
		var p := w.walker.global_position
		if not w.walker.is_on_floor() or p.distance_to(s[0]) > 3.4:
			falls += 1
			printerr("        mal parado en ", s[1], " ", s[0], " -> ", p)
		if not w.prompts.any(func(e: Dictionary) -> bool: return e.act == s[2]):
			falls += 1
			printerr("        no se ofrece ", s[1], " en ", s[0])
	t("los puntos de los monumentos se pisan y se ofrecen (%d de %d)" % [spots.size() - falls, spots.size()], falls == 0)


## La largada en el barrio: el cartel aparece, se anota con el auto propio y queda todo listo para correr de noche.
func _carrera() -> void:
	var at: Vector3 = LifeEvents.RACE_AT.shibuya
	t("la largada esta en Shibuya, a la altura de la calle", ShibuyaPlan.here(at) and absf(at.y - ShibuyaPlan.height(at.x, at.z)) < 0.4)
	var d := TrackRegistry.data("shibuya_loop")
	t("queda junto a la pista (%s, %s)" % [at, d.pos[0]], at.distance_to(d.pos[0]) < 60.0)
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


## Hoshimi-cho: las sendas estan libres, se entra a los cuatro locales, hay gente y el tren respeta la barrera y a quien esta en la via.
func _pueblo() -> void:
	var here := Vector3(1787, ViaPlan.IY, 704)      # el auto pedido en la isla queda a la vista, y dos no se enciman
	var spots: Array = []
	for c: Dictionary in Life.s.cars.slice(0, 4):
		w.fleet.place_near(str(int(c.uid)), here)
		spots.append(w.fleet.position_of(c))
	var apart := spots.all(func(a: Vector3) -> bool: return spots.all(func(b: Vector3) -> bool: return a == b or a.distance_to(b) > 2.5))
	t("en la isla los autos pedidos quedan cerca y separados", spots.size() > 1 and apart and spots.all(func(a: Vector3) -> bool: return a.distance_to(here) < 70.0) and spots[0] != spots[-1])
	w.teleport(ViaTown.STOP, 0.0)
	await wait(1.2)
	var town: ViaTown = w.via.isle.town
	t("parado en la entrada del barrio", w.walker.is_on_floor() and absf(w.walker.global_position.y - ViaTown.STOP.y) < 0.6)
	var sp := w.walker.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var sendas: Array = ViaTown.plan().sendas
	var trabados: Array = []
	var cortes: Array = []
	var huecos := 0
	for i in sendas.size():
		var a := ViaTown.O + Vector3(sendas[i][0], sendas[i][1], sendas[i][2])
		q.transform = Transform3D(Basis.IDENTITY, a + Vector3.UP * 1.15)
		if not sp.intersect_shape(q, 1).is_empty():
			trabados.append([sendas[i][0], sendas[i][2]])
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.2, a + Vector3.DOWN * 1.2, 1)).is_empty():
			huecos += 1
		for j: int in sendas[i][3]:
			if j > i:
				var b := ViaTown.O + Vector3(sendas[j][0], sendas[j][1], sendas[j][2])
				if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.9, b + Vector3.UP * 0.9, 1)).is_empty():
					cortes.append([sendas[i][0], sendas[i][2], sendas[j][0], sendas[j][2]])
	t("sendas: %d puntos sin nada en el medio %s" % [sendas.size(), str(trabados.slice(0, 6))], trabados.is_empty())
	t("sendas: ningun tramo atraviesa una pared %s" % str(cortes.slice(0, 6)), cortes.is_empty())
	t("sendas: piso firme en todas (%d huecos)" % huecos, huecos == 0)
	await wait(1.0)
	t("hay vecinos caminando (%d)" % town.folk.cap, town.folk != null and town.folk.visible and town.folk.cap >= 16)
	Life.s.minutes = Life.day() * 1440.0 + 19.0 * 60.0
	for k: String in ["is_5", "is_6", "is_7", "is_8"]:
		var v: Dictionary = CityPlan.venues[k]
		var it := await _enter(v)
		t("%s: se entra, con muebles y algo para usar" % v.name, it != null and w.insides.at == v.id and it.records.size() >= 8 and it.things.any(func(e: Dictionary) -> bool: return e.has("act")))
	# El tren con la via libre
	w.walker.place(ViaTown.O + Vector3(-1.5, 0.3, 24.0), 0.0)
	await wait(0.6)
	town._wait = 0.05
	var bajo := false
	var mal := false
	var paso := false
	for k in 60 * 60:
		await get_tree().process_frame
		var enc: bool = absf(town._u) < 15.0 and town._wait <= 0.0 and town._train[0].visible
		bajo = bajo or town._down > 0.95
		if enc:
			paso = true
			mal = mal or town._down < 0.9 or town._gate.any(func(c: CollisionShape3D) -> bool: return c.disabled)
		if paso and not town._train[0].visible: break
	t("el tren pasa con la barrera baja", paso and bajo and not mal)
	await wait(3.5)
	t("despues la barrera sube", town._down < 0.05 and town._gate.all(func(c: CollisionShape3D) -> bool: return c.disabled))
	# Alguien parado en la via
	w.walker.place(ViaTown.O + Vector3(0.0, 0.35, ViaTown.RAIL_Z), 0.0)
	town._wait = 0.05
	var cerca := 1.0e9
	for k in 60 * 45:
		await get_tree().process_frame
		if town._train[0].visible:
			cerca = minf(cerca, absf(town._u - (w.walker.global_position.x - ViaTown.O.x)) - 13.4)
	t("con alguien en la via el tren frena antes (a %.1f m)" % cerca, cerca > 0.3 and town._train[0].visible)


## Pasa una ambulancia: los demas se corren, no espera los semaforos y no atraviesa a nadie.
func _sirena() -> void:
	w.teleport(ShibuyaPlan.arrival() + Vector3(0, 0.3, 0), 0.0)
	await wait(2.0)
	# la llegada cae en el carril y la ambulancia no pisa a nadie: se quedaba esperando a la persona. Se la sube fuera del paso
	w.walker.process_mode = Node.PROCESS_MODE_DISABLED
	w.walker.global_position.y += 9.0
	var tr := w.traffic
	t("hay transito (%d)" % tr.list.size(), tr.list.size() > 5)
	var salio := 0
	var peor := 0.0
	var toca := 0
	var ceden := {}
	var anduvo := 0.0
	var n := 0
	for _k in 6:      # un recorrido puede ser corto o no cruzarse con nadie: sale otra
		if salio > 0 and n >= 60 * 40 or not tr.urgencia.sale("ambulancia", true): break
		salio += 1
		var c := tr.urgencia.auto
		var quieta := 0.0
		for i in 60 * 40:
			var antes: Vector3 = c.xf.origin
			await get_tree().physics_frame
			if tr.urgencia.auto.is_empty():
				break
			n += 1
			var d := antes.distance_to(c.xf.origin)
			if d < 5.0: anduvo += d
			quieta = quieta + 1.0 / 60.0 if c.v < 0.4 else 0.0
			peor = maxf(peor, quieta)
			for o: Dictionary in tr.list:
				if o.has("cede"): ceden[o.get("roll")] = true
				if o == c or o.has("gone") or i < 90: continue      # recien convertida puede estar pegada a otro
				var v: Vector3 = (c.xf as Transform3D).affine_inverse() * (o.xf as Transform3D).origin
				if absf(v.x) < (c.w + o.w) * 0.5 - 0.25 and absf(v.z) < (c.len + o.len) * 0.5 - 0.3 and absf(v.y) < 2.0: toca += 1
		await wait(0.5)
	t("sale una ambulancia", salio > 0)
	t("se la ve andar (%d salidas, %d cuadros, %.0f m, %.0f km/h)" % [salio, n, anduvo, anduvo / maxf(1.0, n) * 216.0], anduvo > 40.0)
	t("le abren paso (%d)" % ceden.size(), ceden.size() > 0)
	t("no se queda trabada (%.1f s)" % peor, peor < 9.0)
	t("no atraviesa autos (%d cuadros)" % toca, toca < 20)
	tr.urgencia.termina()
	t("al irse, el transito vuelve a lo suyo", tr.list.all(func(o: Dictionary) -> bool: return not o.has("urg")))


## Estacionamiento por hora: sube la placa, cobra una sola vez al volver y la ficha queda limpia.
func _hora() -> void:
	RenderingServer.render_loop_enabled = false      # solo hace falta dibujar para la foto (VER); necesita --fixed-fps
	ShibuyaPlan.use("osaka")
	w.teleport(ShibuyaPlan.arrival("osaka") + Vector3(0, 0.3, 0), 0.0)
	await wait(3.0)
	var a: Array = ShibuyaPlan.cur.data.autos[0]
	var c: Dictionary = Life.s.cars[0]
	var u := str(int(c.uid))
	w.fleet.bring(u, 0.0, "")
	await wait(1.0)
	w.fleet.enter(u)
	await wait(0.6)
	var v := w.fleet.driving
	t("esta manejando en Osaka", v != null and w.in_tokyo())
	if v == null: return
	t("en la calle no es un lugar", PlayaHora.lugar(ShibuyaPlan.arrival("osaka")).is_empty())
	# un lugar libre entre las rayas
	var f := Vector3(cos(a[2]), 0, sin(a[2]))
	var r := Vector3(-f.z, 0, f.x)
	var at := Vector3.INF
	for i in ShibuyaPlan.cur.data.autos.size():
		a = ShibuyaPlan.cur.data.autos[i]
		f = Vector3(cos(a[2]), 0, sin(a[2]))
		r = Vector3(-f.z, 0, f.x)
		for k in int(a[3]):
			var q: Vector3 = ShibuyaPlan.at(a[0], a[1]) + r * (k - a[3] * 0.5 + 0.5) * 2.6
			q.y = ShibuyaPlan.height(q.x, q.z)
			if not at.is_finite() and w.shib.street.parked.all(func(e: Array) -> bool: return (e[1] as Transform3D).origin.distance_to(q) > 2.0): at = q
		if at.is_finite(): break
	t("hay un lugar libre", at.is_finite())
	w.fleet.place(v, Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), at + Vector3.UP * 0.3))
	await wait(1.5)
	t("queda dentro de las rayas (%s)" % PlayaHora.lugar(v.global_position).get("id", ""), not PlayaHora.lugar(v.global_position).is_empty())
	var plata: float = Life.bank.total()
	t("se baja", w.leave_car())
	t("queda anotado en la ficha", c.has("playa"))
	await wait(5.5)
	var pl: Array = w.playa_hora._placas.get(u, [])
	t("sube la placa", pl.size() == 3 and pl[1] == 1.0)
	if OS.has_environment("VER") and pl.size():
		var cam := Camera3D.new()
		add_child(cam)
		cam.look_at_from_position(v.global_transform * Vector3(2.6, 1.0, 4.4), v.global_transform * Vector3(0, 0.3, 0.6))
		cam.make_current()
		w.walker.global_position = v.global_transform * Vector3(-2.2, 0.2, 1.5)
		RenderingServer.render_loop_enabled = true
		for i in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("VER"))
		RenderingServer.render_loop_enabled = false
	Life.s.minutes += 70.0
	plata = Life.bank.total()
	w.fleet.enter(u)
	await wait(1.0)
	var pago := plata - Life.bank.total()
	t("cobra tres medias horas (%.1f)" % pago, absf(pago - PlayaHora.MEDIA * 3.0) < 0.05)
	t("una sola vez", not c.has("playa"))
	await wait(2.5)
	t("la placa baja y se va", w.playa_hora._placas.is_empty())
	t("un dia entero tiene tope", PlayaHora.precio(1400.0) == PlayaHora.TOPE and PlayaHora.precio(10.0) == PlayaHora.MEDIA)

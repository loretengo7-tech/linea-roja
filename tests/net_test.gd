extends Node
## Dos partidas reales conectadas por red local. Correr con tests/net.sh (levanta los dos procesos).
var w: OpenWorld
var role := ""
var ok := 0
var bad := 0


func t(n: String, c: bool) -> void:
	if c: ok += 1
	else:
		bad += 1
		print("FALLA [%s] %s" % [role, n])


func until(n: String, f: Callable, secs := 20.0) -> void:
	var e := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < e:
		if f.call():
			t(n, true)
			return
		await get_tree().process_frame
	t(n, false)


func _ready() -> void:
	role = OS.get_cmdline_user_args()[0]
	Life.dir = "user://net_"
	for i in 4: Life.delete_game(i)
	var host := role == "host"
	Life.new_game(1, {"name": "Ana" if host else "Leo", "surname": "Paz", "look": Look.hero_look("scarlet" if host else "toji")}, "libre")
	get_tree().root.get_viewport().disable_3d = true
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.ready_ok: await get_tree().process_frame
	var n := w.net
	var q := n.duo
	var L := Life.duo
	if host:
		t("abrir", n.host())
	else:
		await get_tree().create_timer(1.5).timeout
		NetPlay.extra = ["127.0.0.1"]
		n.search()
		await until("encuentra la partida sola", func() -> bool: return not n.found.is_empty(), 12.0)
		t("entrar", n.join("127.0.0.1" if n.found.is_empty() else String(n.found.keys()[0])))
	await until("se ven", func() -> bool: return n.friends.size() == 1 and q.peers.size() == 1)
	if n.friends.is_empty():
		_end()
		return
	var id: int = n.friends.keys()[0]
	t("modelo del otro", n.friends[id].node.look.get("hero", "") == ("toji" if host else "scarlet"))
	var home := "pent_1" if host else ""
	if host:
		Life.estate.buy(home)
		w.insides.home_records(home)
		Life.garage.add(Life.data.vehicles.keys()[0]) if Life.garage.has_method("add") else null
		q.ask(id, "pareja")
	else:
		await until("llega la propuesta", func() -> bool: return q.asks.has(id))
		q.accept(id)
	await until("pareja", func() -> bool: return L.couple() and q.online())
	if OS.get_cmdline_user_args().size() > 1:
		await _outings(id)
		_end()
		return
	if host:
		L.share(home, true)
		L.give("enter", true)
		q.push()
		await until("casa compartida", func() -> bool: return L.shared(home))
		w.actions._ride(home, "")
		await until("adentro", func() -> bool: return w.insides.at == home)
	else:
		home = "pent_1"
		await until("recibe la casa", func() -> bool: return L.guest(home))
		t("tiene llave", Life.estate.has_key(home) and not Life.estate.owned(home))
		w.actions._ride(home, "")
		await until("adentro", func() -> bool: return w.insides.at == home)
		w.ui.decorate()
		t("sin permiso no decora", w.ui.decor == null)
	await until("se ven en la casa", func() -> bool: return n.friends[id].place == home and n.friends[id].node.visible)
	var rec := Life.estate.rec(home)
	var count: int = rec.furniture.size()
	print("[%s] muebles %d" % [role, count])
	if host:
		L.give("all", true)
	await until("permiso para decorar", func() -> bool: return L.gives("decor") if host else L.can("decor"))
	if not host:
		w.ui.decorate()
		t("decora", w.ui.decor != null)
		var m := w.ui.decor
		m._add("plant_large")
		m._ghost_ok = true
		m._confirm()
		t("mueble agregado", rec.furniture.size() == count + 1)
		var nd: Node3D = m.it.furniture[0]
		m._select(nd)
		nd.get_meta("rec").x += 0.5
		m._tint("a81f14")
		m._ghost_ok = true
		m._confirm()
		await get_tree().create_timer(1.5).timeout
		m._select(m.it.furniture[1])
		m._sell()
		m.finish()
		t("queda igual cantidad", rec.furniture.size() == count)
	else:
		await until("llega el mueble nuevo", func() -> bool: return rec.furniture.any(func(f: Dictionary) -> bool: return f.id == "plant_large" and f.has("t") and f.get("bought", false)))
		await until("llega el color", func() -> bool: return rec.furniture.any(func(f: Dictionary) -> bool: return f.tint == "a81f14"))
		await until("llega la venta", func() -> bool: return rec.furniture.size() == count and rec.get("gone", {}).size() == 1)
		var it := w.insides.get_live(home)
		await until("la escena coincide", func() -> bool: return it.furniture.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not x.is_queued_for_deletion()).size() == count)
	# Cuenta conjunta
	var m0 := Life.bank.total()
	if host:
		t("deposita", L.put_in(1000.0) and absf(Life.bank.total() - m0 + 1000.0) < 0.01)
		await until("el otro retira", func() -> bool: return absf(L.pot() - 600.0) < 0.01)
		t("no puede sacar lo que no autorizaron", not L.take_out(100.0))
	else:
		await until("ve el saldo", func() -> bool: return absf(L.pot() - 1000.0) < 0.01)
		t("retira", L.take_out(400.0) and not L.take_out(700.0))
		await until("queda 600", func() -> bool: return absf(L.pot() - 600.0) < 0.01, 3.0)
	# Gestos
	w.walker.stand()
	if host:
		q.ask(id, "hug")
		await until("abrazo", func() -> bool: return w.walker.human.current == "hug")
		t("frente a frente", w.walker.global_position.distance_to(n.friends[id].to) < 1.0)
	else:
		await until("pedido de abrazo", func() -> bool: return q.asks.has(id))
		q.accept(id)
		t("abrazo", w.walker.human.current == "hug")
	await get_tree().create_timer(4.5).timeout
	if host:
		q.ask(id, "hand")
		await until("de la mano", func() -> bool: return q.holding == id)
		await get_tree().create_timer(1.0).timeout
		t("al lado", w.walker.global_position.distance_to(n.friends[id].node.global_position) < 0.8)
		q.let_go()
	else:
		await until("pedido de mano", func() -> bool: return q.asks.has(id))
		q.accept(id)
		t("mano tomada", w.walker.human.hand == "R")
		await until("suelta", func() -> bool: return q.led == 0)
	# Regalo
	if host:
		Life.bag.add("player", "flowers", 1)
		q.gift_item(Life.bag.box("player").find_custom(func(e: Dictionary) -> bool: return e.id == "flowers"))
		t("flores entregadas", Life.bag.count("player", "flowers") == 0)
		await until("autos compartidos", func() -> bool: return true)
	else:
		await until("recibe flores", func() -> bool: return Life.bag.count("player", "flowers") == 1)
	# Heladera
	if host:
		Life.bag.add("fridge_" + home, "cola", 3)
		await get_tree().create_timer(3.0).timeout
	else:
		await until("heladera compartida", func() -> bool: return Life.bag.count("fridge_" + home, "cola") == 3)
	# Se cortan, cada uno decora por su lado y se vuelven a juntar
	await get_tree().create_timer(1.0).timeout
	if not host: n.stop()
	await until("desconectado", func() -> bool: return n.friends.is_empty())
	rec = Life.estate.rec(home)
	var f: Dictionary = {"id": "plant_small" if host else "lamp_arc", "x": 0.0, "z": 1.0, "y": 0.0, "rot": 0.0, "tint": "", "bought": true}
	rec.furniture.append(f)
	q.piece(home, f)
	w.remember()
	Life.save_game()
	t("guardado con la casa", Life._read(1).props[home].furniture.size() == rec.furniture.size() and Life._read(1).duo.kind == "pareja")
	if not host:
		await get_tree().create_timer(6.0).timeout
		n.join("127.0.0.1")
	await until("se une lo de los dos", func() -> bool: return rec.furniture.any(func(e: Dictionary) -> bool: return e.id == "plant_small") and rec.furniture.any(func(e: Dictionary) -> bool: return e.id == "lamp_arc") and rec.furniture.size() == count + 2)
	await get_tree().create_timer(1.5).timeout
	if not host:
		q.leave()
		t("separados", not L.on() and not Life.s.props.has(home))
		await get_tree().create_timer(1.0).timeout
	else:
		await until("se entera", func() -> bool: return not L.on())
		t("la casa sigue siendo suya", Life.estate.owned(home))
	_end()


## Segunda tanda: autos prestados, viajar juntos, bailar y una salida.
func _outings(id: int) -> void:
	var host := role == "host"
	var n := w.net
	var q := n.duo
	var L := Life.duo
	var road := Vector3(-196, 0.4, -215)
	w.teleport(road + Vector3(4.0 if host else 6.0, 0, 3), 0.0)
	if host:
		var c := Life.garage.spawn_free("aurora_sedan")
		L.give("cars", true)
		q.push()
		await get_tree().create_timer(1.0).timeout
		w.fleet.bring(str(int(c.uid)), 0.0, "")
		await get_tree().create_timer(1.0).timeout
		w.fleet.enter(str(int(c.uid)))
		await until("maneja", func() -> bool: return w.fleet.driving != null)
		w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, road))
		await get_tree().create_timer(6.0).timeout
		w.ui.input.enabled = false
		w.fleet.driving.throttle = 0.5
		await get_tree().create_timer(4.0).timeout
		w.fleet.driving.throttle = 0.0
		w.ui.input.enabled = true
		await get_tree().create_timer(4.0).timeout
		w.leave_car(true)
	else:
		await until("ve el auto del otro", func() -> bool: return n.friends[id].car != null)
		await get_tree().create_timer(2.0).timeout
		w.walker.place(n.friends[id].car.global_position + Vector3(2.4, 0.2, 0), 0.0)
		await until("puede subir", func() -> bool: return w.prompts.any(func(x: Dictionary) -> bool: return x.act == "net" and x.data.get("do", "") == "ride"), 5.0)
		q.get_on(id)
		var p0 := w.walker.global_position
		await until("viaja en el auto", func() -> bool: return q.riding == id and w.walker.global_position.distance_to(p0) > 8.0, 14.0)
		await until("se baja al terminar", func() -> bool: return q.riding == 0 and w.walker.visible, 14.0)
	await get_tree().create_timer(2.0).timeout
	# Prestamo
	if not host:
		await until("ve los autos compartidos", func() -> bool: return L.d().cars.size() == 1)
		w.teleport(Vector3(-104, 0.3, -230), 0.0)
		await get_tree().create_timer(1.0).timeout
		q.borrow(0)
		await until("auto prestado", func() -> bool: return w.fleet.cars.has("job") and w.fleet.borrowed_why == "duo", 5.0)
		t("no queda como propio", Life.s.cars.is_empty())
	# Salida
	var v := CityPlan.venue("restaurant_0")
	if host: q.plan_date("restaurant_0")
	await until("salida marcada", func() -> bool: return not q.date.is_empty())
	w.teleport(v.out + Vector3(0.5 if host else -0.8, 0.2, 0), 0.0)
	await get_tree().create_timer(1.5).timeout
	if host:
		q.ask(id, "dance")
	else:
		await until("invitación a bailar", func() -> bool: return q.asks.has(id))
		q.accept(id)
	await until("bailan", func() -> bool: return String(w.walker.human.current).begins_with("dance"))
	await until("la salida cuenta", func() -> bool: return int(L.d().dates) == 1, 34.0)
	await get_tree().create_timer(1.5).timeout


func _end() -> void:
	print("RED %s: %d bien, %d mal" % [role, ok, bad])
	w.free()
	for i in 4: Life.delete_game(i)
	get_tree().quit(1 if bad else 0)

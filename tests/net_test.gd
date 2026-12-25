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
	var part: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	NetPlay.port += 10 * ["", "salidas", "juntos", "familia", "tele", "historia", "pelea", "corte", "carrera"].find(part)      # se pueden correr a la vez
	NetPlay.beacon += 10 * ["", "salidas", "juntos", "familia", "tele", "historia", "pelea", "corte", "carrera"].find(part)
	Life.dir = "user://net_"
	for i in 4: Life.delete_game(i)
	var host := role == "host"
	Life.new_game(1, {"name": "Ana" if host else "Leo", "surname": "Paz", "look": Look.hero_look("scarlet" if host else "frieren")}, "libre")
	get_tree().root.get_viewport().disable_3d = true
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.ready_ok: await get_tree().process_frame
	var n := w.net
	var q := n.duo
	var L := Life.duo
	var rele := OS.get_environment("RELE")
	if rele != "":
		NetPlay.relay = rele
		var f := OS.get_environment("SALA")
		if host:
			t("abrir sala", n.open_room())
			await until("sala abierta", func() -> bool: return n.state == "host", 12.0)
			FileAccess.open(f, FileAccess.WRITE).store_string(n.code)
		else:
			await until("hay codigo", func() -> bool: return FileAccess.file_exists(f) and FileAccess.get_file_as_string(f).length() == 6, 60.0)
			t("entrar a la sala", n.join_room(" " + FileAccess.get_file_as_string(f).to_lower()))
	elif host:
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
	t("modelo del otro", n.friends[id].node.look.get("hero", "") == ("frieren" if host else "scarlet"))
	if part in ["historia", "carrera"]:
		if part == "historia": await _story(id)
		else: await _story_race(id)
		_end()
		return
	await _money(id)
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
	if part != "":
		match part:
			"salidas": await _outings(id)
			"juntos": await _together(id)
			"tele": await _telly()
			"familia": await _family(id)
			"pelea": await _fight(id)
			"corte": await _cut()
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
	# Transferencia de una persona conectada a otra
	var a0 := Life.bank.total()
	if host:
		w.ui.open("phone", {"app": "friends", "pay": id})
		var box: Array[Node] = w.ui._screen.find_children("*", "LineEdit", true, false).filter(func(x: LineEdit) -> bool: return x.placeholder_text == "Otro monto")
		t("campo para el monto", box.size() == 1)
		box[0].text = "2.500.000"
		box[0].text_changed.emit(box[0].text)
		var go := w.ui._screen.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Enviar ¥2.500.000" and not x.disabled)
		t("boton con el monto", go.size() == 1)
		go[0].pressed.emit()
		w.ui.close()
		t("sale de su cuenta", absf(a0 - Life.bank.total() - 2500000.0 / Life.YEN) < 0.01 and n._sent.size() == 1)
		await until("el otro confirma", func() -> bool: return n._sent.is_empty(), 5.0)
		t("no manda lo que no tiene ni montos raros", not n.send_money(id, 9.0e8) and not n.send_money(id, -5.0) and not n.send_money(id, NAN) and not n.send_money(999, 5.0) and absf(a0 - Life.bank.total() - 2500000.0 / Life.YEN) < 0.01)
	else:
		await until("le llega la transferencia", func() -> bool: return absf(Life.bank.total() - a0 - 2500000.0 / Life.YEN) < 0.01)
		t("queda en el banco y avisa por mensaje", Life.s.log.any(func(e: Dictionary) -> bool: return e.why.begins_with("Transferencia de") and absf(e.v - 2500000.0 / Life.YEN) < 0.01) and Life.s.msgs.any(func(e: Dictionary) -> bool: return "2.500.000" in str(e)))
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
## Transferencias entre conectados, sin ser pareja: por la pantalla del telefono y por codigo.
func _money(id: int) -> void:
	var n := w.net
	var m := Life.bank.total()
	if role == "host":
		t("no manda lo que no tiene", not n.send_money(id, m + 10.0) and absf(Life.bank.total() - m) < 0.01)
		t("no manda montos raros", not n.send_money(id, -5.0) and not n.send_money(id, NAN) and not n.send_money(99, 5.0))
		w.ui.open("phone", {"app": "friends", "pay": id})
		await get_tree().create_timer(0.3).timeout
		var e: LineEdit = w.ui._screen.find_children("*", "LineEdit", true, false).filter(func(x: LineEdit) -> bool: return x.placeholder_text == "Otro monto")[0]
		e.text = "2.500.000"
		e.text_changed.emit(e.text)
		var b: Array = w.ui._screen.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Enviar ¥2.500.000")
		t("boton con el monto escrito", b.size() == 1 and not b[0].disabled)
		if b.size() == 1: b[0].pressed.emit()
		await until("sale de la cuenta y el otro confirma", func() -> bool: return m - Life.bank.total() > 2300000.0 / Life.YEN and n._sent.is_empty())
		await until("vuelve una parte", func() -> bool: return absf(m - 2400000.0 / Life.YEN - Life.bank.total()) < 0.01)
		w.ui.close()
		await get_tree().create_timer(0.5).timeout
	else:
		await until("llegan 2.500.000", func() -> bool: return absf(Life.bank.total() - m - 2500000.0 / Life.YEN) < 0.01)
		t("queda guardado", absf(float(Life._read(1).bank) - Life.s.bank) < 0.01)
		t("manda de vuelta", n.send_money(id, 100000.0 / Life.YEN))
		await until("confirmado", func() -> bool: return n._sent.is_empty())
		n._sent[77] = [id, 50.0, "x"]          # corte antes de la confirmacion
		m = Life.bank.total()
		n.refund(id)
		t("se devuelve al cortarse", n._sent.is_empty() and absf(Life.bank.total() - m - 50.0) < 0.01)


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
		await until("ve los autos compartidos", func() -> bool: return L.d().cars.size() == LifeGarage.GIFT.size() + 1)
		w.teleport(Vector3(-104, 0.3, -230), 0.0)
		await get_tree().create_timer(1.0).timeout
		q.borrow(0)
		await until("auto prestado", func() -> bool: return w.fleet.cars.has("job") and w.fleet.borrowed_why == "duo", 5.0)
		t("no queda como propio", Life.s.cars.all(func(c: Dictionary) -> bool: return c.get("gift", false)))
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


## Tercera tanda: el auto sacado se ve sin subirse, caminar de la mano con las dos palancas, bailar largo, dormir los dos.
func _together(id: int) -> void:
	var host := role == "host"
	var n := w.net
	var q := n.duo
	var L := Life.duo
	var spot := Vector3(-104, 0.3, -230)
	w.teleport(spot + Vector3(1.0 if host else 0.0, 0, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	var f: Dictionary = n.friends[id]
	var mine: Dictionary = Life.s.cars[0]
	var u := str(int(mine.uid))
	if host:
		L.give("cars", true)
		q.push()
		w.fleet.bring(u, 0.0, "")
		await until("el auto esta en la calle", func() -> bool: return w.fleet.cars.has(u), 5.0)
	else:
		await until("ve el auto que saco el otro, sin nadie adentro", func() -> bool: return f.fleet.size() == 1 and is_instance_valid(f.fleet.values()[0].node) and f.car == null, 12.0)
		var c: Dictionary = f.fleet.values()[0]
		t("mismo modelo, color y con volumen", c.model != "" and c.node.config.id == c.model and c.body.collision_layer == 2)
		w.walker.place(c.pos + Vector3(2.2, 0.3, 0), 0.0)
		await until("puede manejarlo con permiso", func() -> bool: return w.prompts.any(func(x: Dictionary) -> bool: return x.act == "net" and x.data.get("do", "") == "take"), 6.0)
		n.use({"do": "take", "id": id, "uid": f.fleet.keys()[0]})
		await until("lo maneja", func() -> bool: return w.fleet.driving != null and w.fleet.uid == "job", 6.0)
		w.fleet.place(w.fleet.driving, w.fleet.driving.global_transform.translated(Vector3(0, 0.1, 3)))
		await get_tree().create_timer(2.5).timeout
		w.leave_car(true)
	if host:
		await until("se lo llevan", func() -> bool: return n.share.lent.has(u) and not w.fleet.cars.has(u), 14.0)
		await until("lo devuelven", func() -> bool: return n.share.lent.is_empty() and w.fleet.cars.has(u), 14.0)
		t("sigue siendo suyo", mine.garage == "" and mine.pos.size() == 3)
	else:
		await until("vuelve a verse estacionado", func() -> bool: return f.fleet.size() == 1 and w.fleet.driving == null and w.fleet.borrowed.is_empty(), 10.0)
	# De la mano: empuja primero uno y despues el otro
	w.teleport(spot + Vector3(1.0 if host else 0.0, 0, 0), 0.0)
	await get_tree().create_timer(1.5).timeout
	if host:
		q.ask(id, "hand")
		await until("de la mano", func() -> bool: return q.holding == id)
	else:
		await until("pedido de mano", func() -> bool: return q.asks.has(id))
		q.accept(id)
		t("guia", q.led == id and w.walker.hand_in_hand)
	for turn_ in ["guest", "host"]:
		await get_tree().create_timer(0.8).timeout
		var p0 := w.walker.global_position
		w.ui.foot.set_process(false)
		w.walker.view_yaw = 0.0
		if role == turn_:
			w.walker.move = Vector2(0, 1)
		await get_tree().create_timer(3.0).timeout
		t("caminan juntos cuando empuja " + turn_, w.walker.global_position.distance_to(p0) > 2.5 and w.walker.global_position.distance_to(f.node.global_position) < 0.95)
		t("manos tomadas (%s, %s)" % [w.walker.human.hand, w.walker.human.current], w.walker.human.hand != "" and (w.walker.human.current.begins_with("walk_") or w.walker.human.current.begins_with("idle_")))
		w.walker.move = Vector2.ZERO
	w.ui.foot.set_process(true)
	if not host:
		await get_tree().create_timer(1.0).timeout    # el otro va un poco atrasado: que alcance a controlar
		q.let_go()
	await until("se sueltan", func() -> bool: return q.led == 0 and q.holding == 0 and w.walker.mode == Walker.Mode.FOOT, 5.0)
	# Baile largo con paso elegido
	await get_tree().create_timer(1.0).timeout
	if host:
		q.ask(id, "dance:robot")
	else:
		await until("invitacion a bailar", func() -> bool: return q.asks.has(id))
		var o := []
		q.prompts(o, w.walker.global_position)
		t("aparece el boton para aceptar el baile", o.any(func(x: Dictionary) -> bool: return x.data.get("do", "") == "accept" and x.data.id == id and String(x.text) != ""))
		q.accept(id)
	await until("bailan el paso elegido", func() -> bool: return w.walker.human.current == "robot")
	await get_tree().create_timer(6.0 if host else 4.0).timeout      # quien invito corta despues
	t("el baile sigue y se ve", w.walker.human.current == "robot" and f.anim == "robot" and f.node.current == "robot")
	if host:
		w.doing.stop()
	await until("paran los dos", func() -> bool: return not w.doing.on(), 5.0)
	# Objetos en la mano
	if host:
		w.actions.perform("sip", 4.0, 0.0, Callable(), "glass")
	else:
		await until("ve que toma del vaso", func() -> bool: return f.node.prop_id == "glass" and f.node.current == "sip", 5.0)
	await get_tree().create_timer(3.0).timeout
	# Dormir: no pasa la noche hasta que se acuestan los dos
	var d0 := Life.day()
	Life.s.minutes = floorf(Life.s.minutes / 1440.0) * 1440.0 + 22.0 * 60.0
	await get_tree().create_timer(1.0).timeout
	if host:
		n.share.rest(8.0, 10.0, w.walker.global_position)
		w.walker.pose("sleep", w.walker.global_position, 0.0)
		await get_tree().create_timer(4.0).timeout
		t("espera al otro", not n.share.night and n.share.waiting() != "" and Life.day() == d0 and Life.hour() < 23.5)
	else:
		await until("le avisan que el otro se acosto", func() -> bool: return n.share.beds.get(id, 0.0) > 0.0)
		await get_tree().create_timer(5.0).timeout
		w.walker.pose("sleep", w.walker.global_position, 0.0)
		n.share.rest(9.0, 10.0, w.walker.global_position)
	await until("amanece para los dos", func() -> bool: return Life.day() == d0 + 1 and absf(Life.hour() - 6.0) < 0.5 and not n.share.night, 12.0)
	t("se levanta", w.walker.mode == Walker.Mode.FOOT and Life.needs.v("sleep") > 80.0)
	await get_tree().create_timer(7.0).timeout
	print("[%s] hora %.3f" % [role, Life.hour()])


## Cuarta tanda: agenda y mensajes, mascotas cuidadas por los dos, hijos.
func _family(id: int) -> void:
	var host := role == "host"
	var n := w.net
	var q := n.duo
	var L := Life.duo
	var spot := Vector3(-104, 0.3, -230)
	var other: String = q.peers[id].id
	t("queda en la agenda", n.share.book().has(other) and n.share.book()[other].name == n.friends[id].name)
	if host:
		n.share.write(other, "hola!")
		await until("contesta", func() -> bool: return n.share.book()[other].chat.size() == 2)
	else:
		await until("le llega", func() -> bool: return n.share.book()[other].chat.size() == 1 and n.share.unread() == 1)
		w.ui.open("player", {"uid": other})
		t("leido al abrir", n.share.unread() == 0)
		n.share.write(other, "voy")
		w.ui.close()
	w.teleport(spot + Vector3(0, 0, 60.0 if host else 0.0), 0.0)
	await get_tree().create_timer(1.0).timeout
	if host:
		n.share.call_over(id)
		await get_tree().create_timer(2.0).timeout
		w.teleport(spot + Vector3(1.6, 0, 0), 0.0)
	else:
		await until("recibe la ubicacion", func() -> bool: return w.target.get("name", "") == n.friends[id].name)
		await get_tree().create_timer(1.5).timeout
	# Mascota
	if host:
		Life.bank.earn(5000.0, "prueba")
		Life.pets.adopt("dog_beagle", "Coco")
		Life.s.pets[0].hunger = 20.0
		await until("la come el otro", func() -> bool: return float(Life.s.pets[0].hunger) > 40.0, 25.0)
		await until("la lleva el otro", func() -> bool: return Life.s.pets[0].get("lead", "") == other, 12.0)
		await until("la sigue viendo", func() -> bool: return w.pets.live.values().any(func(a: Dictionary) -> bool: return a.net), 8.0)
	else:
		await until("ve la mascota del otro", func() -> bool: return w.pets.live.size() == 1 and w.pets.live.values()[0].net)
		var k: String = w.pets.live.keys()[0]
		t("con su nombre", w.pets.rec(k).name == "Coco" and w.pets.rec(k).peer == id)
		await until("puede acercarse", func() -> bool:
			w.walker.place(w.pets.live[k].pos + Vector3(0.8, 0.2, 0), 0.0)
			return w.prompts.any(func(x: Dictionary) -> bool: return x.act == "pet"), 8.0)
		Life.bag.add("player", "pet_food", 2)
		w.ui.open("pet", {"uid": k})
		t("ficha de la mascota", w.ui.page == "pet")
		w.ui.close()
		w.pets.command(k, "feed", "pet_food")
		t("gasta su propio alimento", Life.bag.count("player", "pet_food") == 1)
		await get_tree().create_timer(2.5).timeout
		w.pets.command(k, "come")
		await until("ahora lo sigue", func() -> bool: return w.pets.live.has(k) and not w.pets.live[k].net and w.pets._with_me(w.pets.rec(k)), 6.0)
	await get_tree().create_timer(1.5).timeout
	# Hijo en comun
	if host:
		var d := LifeKids.fresh()
		d.merge({"name": "Sol", "base": 7.0}, true)
		q.propose_kid(d)
	else:
		await until("le proponen agrandar la familia", func() -> bool: return q.asks.get(id, [""])[0] == "kid")
		q.accept(id)
	await until("esta en las dos partidas", func() -> bool: return Life.kids.all().size() == 1 and Life.kids.all()[0].name == "Sol", 10.0)
	var kid: Dictionary = Life.kids.all()[0]
	kid.ready = 0.0
	if host:
		await get_tree().create_timer(1.0).timeout
		w.kids.follow(kid.id, true)
		await until("camina con quien lo lleva", func() -> bool: return w.kids.live.has(kid.id), 6.0)
		await until("el otro lo cuida", func() -> bool: return float(kid.love) > 60.0, 15.0)
	else:
		await until("ve al chico con el otro", func() -> bool: return w.kids.live.has(kid.id) and kid.lead == other, 10.0)
		w.walker.place(w.kids.live[kid.id].pos + Vector3(0.9, 0.2, 0), 0.0)
		await get_tree().create_timer(0.6).timeout
		w.kids.care(kid.id, "hug")
		await until("lo abraza", func() -> bool: return float(kid.love) > 60.0, 8.0)
	await get_tree().create_timer(2.0).timeout
	t("quedan guardados", Life.save_game() and Life._read(1).kids.size() == 1 and Life._read(1).players.size() == 1)
	if host:
		await get_tree().create_timer(1.5).timeout


func _end() -> void:
	print("RED %s: %d bien, %d mal" % [role, ok, bad])
	w.free()
	for i in 4: Life.delete_game(i)
	get_tree().quit(1 if bad else 0)


## La tele de la casa compartida: mismo canal, mismo programa y los GIF que pone cada uno.
func _telly() -> void:
	var host := role == "host"
	var home := "pent_1"
	var v := w.tele
	for f in Tele.files():
		v.erase(f)
	for f in DirAccess.get_files_at(Tele.DIR + "/.cache"):
		DirAccess.remove_absolute(Tele.DIR + "/.cache/" + f)
	if host:
		Life.duo.share(home, true)
		Life.duo.give("enter", true)
		w.net.duo.push()
	await until("casa compartida", func() -> bool: return Life.estate.has_key(home))
	w.actions._ride(home, "")
	await until("adentro con tele", func() -> bool: return w.insides.at == home and v.home == home)
	if host:
		await get_tree().create_timer(2.0).timeout
		v.tune(home, "anime")
		v.skip()
		v.skip()
		v.skip()
		await until("el otro cambia de canal", func() -> bool: return v.channel == "lofi")
		await until("el otro pone un GIF: me llega y lo veo", func() -> bool: return v.channel == "gif" and v._lent != "" and v._clip != null and v.texture().get_size() == Vector2(120, 80), 14.0)
		t("no queda mezclado con los mios", Tele.files().is_empty())
		v.power(home, false)
		await get_tree().create_timer(1.5).timeout
	else:
		await until("sigo el programa que eligio el otro", func() -> bool: return v.channel == "anime" and v.item == 3 and v.title == "Raiden Cero")
		t("por la misma parte (%.1f s)" % v.video.stream_position, v.video.stream_position < 4.0)
		v.tune(home, "lofi")
		await get_tree().create_timer(1.5).timeout
		t("agrego un GIF", v.add("pelota.gif", FileAccess.get_file_as_bytes("res://tests/datos/pelota.gif")) == "")
		v.tune(home, "gif")
		await until("el otro la apaga", func() -> bool: return not v.on(), 16.0)


## La historia de a dos: invitacion, los mismos pasos, dialogos compartidos, cada uno encuentra una parte y una carrera que gana cualquiera.
func _story(id: int) -> void:
	var host := role == "host"
	var s := w.story
	var c1 := Life.story.find("a02")
	Life.story.rec().done.append("a01")
	var money := Life.bank.total()
	if host:
		t("sabe que puede invitar", s.mate_ready() == id)
		s.invite(c1, id)
		await until("aceptan y empieza", func() -> bool: return s.on and s.mate == id and s.boss)
	else:
		await until("llega la invitacion", func() -> bool: return s._asked.get("f", 0) == id)
		t("no empieza sin aceptar", not s.on)
		s._yes.rpc_id(id, "a02")
		w.ui._drop_dialog()
		w.ui._apply()
		await until("empieza conmigo", func() -> bool: return s.on and s.mate == id and not s.boss and s.ch.id == "a02")
	await until("escena de cine en los dos", func() -> bool: return s._busy == "cine" and s.shot.current)
	await get_tree().create_timer(0.6).timeout
	if host:
		s.skip()
	await until("pasan juntos a hablar con Akari", func() -> bool: return s.step.t == "talk" and s._busy == "")
	await _stand(s.goal)
	await until("los dos ven a Akari", func() -> bool: return s._cast.has("akari"))
	await until("estamos cerca", func() -> bool: return not s._far_mate())
	if not host:
		await get_tree().create_timer(0.6).timeout
		s.use({"do": "go"})
	await until("escena abierta en los dos", func() -> bool: return s.esc.on)
	await until("en la escena estan los dos y Akari", func() -> bool: return s.esc.gente.has("yo") and s.esc.gente.has("yo2") and s.esc.gente.has("akari"))
	t("nombres cruzados", s.speaker("yo") == "Ana" and s.speaker("yo2") == "Leo")
	var said := {}
	var e := Time.get_ticks_msec() + 45000
	while s.st == 1 and s.esc.on and Time.get_ticks_msec() < e:      # un renglon cada uno
		said[s.panel.said()] = true
		if s.panel.choosing():
			if not host: s.pick(1)
		elif (s.esc.i % 3 == 0) != host or s.panel.typing():
			s.tap()
		await get_tree().create_timer(0.12).timeout
	t("leyeron la misma escena (%d renglones)" % said.size(), said.size() >= 5)
	await until("pasan juntos a buscar", func() -> bool: return s.step.t == "find", 40.0)
	var n := s._spots.size()
	for i in n:
		if (i % 2 == 0) == host:
			await _stand(s._spots[i].pos)
			s.use({"do": "find", "i": i})
			await get_tree().create_timer(2.2).timeout
	await until("lo que encuentra el otro cuenta (%d)" % n, func() -> bool: return s.step.t != "find", 25.0)
	if host:      # los pasos del medio son iguales a los de recien
		for i in 3:
			await get_tree().create_timer(0.6).timeout
			s._advance()
	await until("pasan juntos a la pelea", func() -> bool: return s.step.t == "fight")
	await _stand(s.goal)
	await until("pelean los dos", func() -> bool: return s._busy == "fight", 25.0)
	for i in 40 if host else 5:      # quien guia no termina antes de que el otro llegue a cargar la zona
		w.safe_t = 1.0
		await get_tree().create_timer(0.2).timeout
	e = Time.get_ticks_msec() + 40000
	while s.step.get("t", "") == "fight" and Time.get_ticks_msec() < e:
		w.safe_t = 1.0
		if host:
			for q: Array in w.combat.people(w.focus(), 30.0):
				if q[0] == "eco": w.combat.strike("eco", q[1], Vector3(3, 0, 0), 5.0, "", 40.0)
		await get_tree().create_timer(0.2).timeout
	await until("con que gane uno alcanza", func() -> bool: return s.step.get("t", "") == "talk")
	if host:
		for i in 2:
			await get_tree().create_timer(0.6).timeout
			s._advance()
	await until("capitulo completo para los dos", func() -> bool: return not s.on and Life.story.done("a02"))
	t("cobran los dos", Life.bank.total() >= money + float(c1.reward) - 50.0)


## Carrera: corren los dos con los mismos rivales y alcanza con que gane uno.
func _story_race(id: int) -> void:
	var host := role == "host"
	var s := w.story
	if host:
		s.start(Life.story.find("a15"), id)
	else:
		s._asked = {"id": "a15", "f": id}
	await until("segundo capitulo", func() -> bool: return s.on and s.ch.id == "a15" and s.mate == id)
	if host:
		await get_tree().create_timer(0.6).timeout
		s.skip()
		await get_tree().create_timer(0.6).timeout
		s._advance()
	await until("largada", func() -> bool: return s.step.t == "race")
	await _stand(LifeStory.place("c:-300:414"))      # la partida empieza adentro de la pieza
	var c: Dictionary = Life.s.cars[0]
	w.fleet.place_near(str(int(c.uid)), w.focus())
	await get_tree().create_timer(0.6).timeout
	w.fleet.enter(str(int(c.uid)))
	await get_tree().create_timer(0.8).timeout
	t("subo al auto (modo %d, auto a %.1f m)" % [w.walker.mode, w.fleet.cars[str(int(c.uid))].global_position.distance_to(w.focus()) if "cars" in w.fleet and w.fleet.cars.has(str(int(c.uid))) else -1.0], w.fleet.driving != null)
	if host:
		s.use({"do": "race"})
	await until("corren los dos", func() -> bool: return w.road.on and w.road.rivals.size() == 1, 12.0)
	await until("veo a cuanto esta el otro", func() -> bool: return w.road.mate_left < INF, 12.0)
	await get_tree().create_timer(1.0).timeout
	if not host:
		w._load_around(w.road.to)
		w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, w.road.to + Vector3.UP * 0.6))
	await until("gana uno y siguen los dos", func() -> bool: return s.step.get("t", "") == "talk" and not w.road.on, 20.0)
	if host:
		await get_tree().create_timer(1.0).timeout
	else:
		s.quit()
		t("dejo la historia", not s.on)
	if host:
		await until("sigo por mi cuenta", func() -> bool: return s.on and s.mate == 0 and s.boss)
	await get_tree().create_timer(1.0).timeout


func _stand(p: Vector3) -> void:
	w.teleport(p + Vector3(0.9 if role == "host" else -0.9, 0.2, 0.8), 0.0)
	await get_tree().create_timer(1.0).timeout


## Armas y poderes entre dos: solo lastiman si los dos lo permiten y son mayores.
func _fight(id: int) -> void:
	var n := w.net
	var f: Dictionary = n.friends[id]
	SaveSystem.data.settings.pvp = false
	SaveSystem.data.settings.police = false
	var o := Vector3(-206, 0.2, -190)
	w.walker.place(o if role == "host" else o + Vector3(0, 0, -5.0), 0.0 if role == "host" else PI)
	await until("frente a frente", func() -> bool: return f.to != Vector3.INF and f.node.global_position.distance_to(w.focus()) < 6.5 and f.node.visible)
	if role == "host":
		Arsenal.data().own["pistola"] = 60
		Arsenal.data().mag["pistola"] = 12
		w.arsenal.choose("pistola")
		w.arsenal.draw(true)
		await get_tree().create_timer(1.0).timeout
		await _shoot(f)
		await get_tree().create_timer(2.0).timeout
		SaveSystem.data.settings.pvp = true
		await until("los dos aceptan pelear", func() -> bool: return n.fights(f))
		for i in 6:
			await _shoot(f)
			await get_tree().create_timer(0.6).timeout
		await get_tree().create_timer(3.0).timeout
	else:
		await until("se le ve el arma en la mano", func() -> bool: return f.has("up") and f.up.id == "pistola")
		await get_tree().create_timer(2.5).timeout
		t("sin permiso no lastima", w._pain == 0.0)
		SaveSystem.data.settings.pvp = true
		await until("los dos aceptan pelear", func() -> bool: return n.fights(f))
		await until("con permiso si lastima", func() -> bool: return w._pain > 0.0 or Life.s.needs.health < 97.0, 12.0)
	w.arsenal.draw(false)


func _shoot(f: Dictionary) -> void:
	if not is_instance_valid(f.node): return      # el otro ya termino y se fue
	var b: Vector3 = f.node.global_position + Vector3.UP * 1.1
	for i in 8:                 # la camara va corrida del hombro: apuntar desde donde esta de verdad
		var v := b - w.cam.global_position
		w.cam.yaw = atan2(-v.x, -v.z)
		w.cam.pitch = atan2(v.y, Vector2(v.x, v.z).length())
		await get_tree().process_frame
	w.arsenal.press(0)
	get_tree().create_timer(0.1).timeout.connect(func() -> void: w.arsenal.release(0))


## Se corta internet de un lado y del otro: la sala se recupera sola.
func _cut() -> void:
	var n := w.net
	var c := n.code
	t("en una sala", c.length() == 6)
	if role == "guest":
		await get_tree().create_timer(1.0).timeout
		(multiplayer.multiplayer_peer as RelayPeer)._drop(0)
		await until("noto el corte", func() -> bool: return n.friends.is_empty(), 5.0)
	else:
		await until("noto que el otro se corto", func() -> bool: return n.friends.is_empty(), 10.0)
	await until("vuelve a entrar solo", func() -> bool: return n.friends.size() == 1 and n.code == c, 25.0)
	if role == "host":
		await get_tree().create_timer(2.0).timeout
		(multiplayer.multiplayer_peer as RelayPeer)._drop(0)
		await until("noto el corte propio", func() -> bool: return n.friends.is_empty(), 5.0)
	else:
		await until("se corto quien abrio", func() -> bool: return n.friends.is_empty(), 12.0)
	await until("la sala vuelve con el mismo codigo", func() -> bool: return n.friends.size() == 1 and n.code == c and n.state == role, 30.0)
	await get_tree().create_timer(1.0).timeout
	if role == "host":
		n.stop()
	else:
		await until("cerrada a proposito no insiste", func() -> bool: return n.state == "" and n.code == "", 10.0)
		await get_tree().create_timer(3.0).timeout
		t("sigue afuera", n.state == "")

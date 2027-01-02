extends Node
## Viajar de verdad: el taxi viene, sube, recorre y deja en destino; el tren para, sube, pasa por el tunel y llega al anden.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/viajes_test.tscn -- taxi|taxi2|tren|saltos

var w: OpenWorld
var bad := 0


func t(what: String, ok: bool) -> void:
	print(("bien  " if ok else "FALLA ") + what)
	bad += int(not ok)


func _ready() -> void:
	SaveSystem.path = "user://test_viajes_%d.json" % OS.get_process_id()
	Life.dir = "user://viajes_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.bank.earn(5000.0, "prueba")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var a := OS.get_cmdline_user_args()
	match a[0] if a.size() else "saltos":
		"taxi": await _taxi(Vector3(60, 0.2, 13), Vector3(312, 0.2, 189), "por la ciudad")
		"taxi2":
			await _taxi(ShibuyaPlan.arrival("shibuya"), ShibuyaPlan.WARDS.shibuya.origin + Vector3(150, 0, -250), "por Shibuya")
			await _taxi(Vector3(640, 0.2, 289), ShibuyaPlan.arrival("shibuya"), "de la ciudad a Shibuya", 60.0)
		"tren":
			await _tren("shibuya")
			await _tren("akihabara")
		"tren2":
			w.teleport(ShibuyaPlan.arrival("akihabara"))
			await _tren("tokio")
			await _tren("")
		"tren3":
			w.teleport(ShibuyaPlan.arrival("shibuya"))
			await _tren("akihabara")
		"avion":
			await _avion("haneda", "chitose")
			await _avion("chitose", "")
		"avion2":
			await _avion("", "kansai")
			await _avion("kansai", "fukuokaap")
		"avion3": await _avion("sendai", "haneda")
		"pasajes": await _pasajes()
		_: await _saltos()
	print("RESULTADO viajes: %d mal" % bad)
	get_tree().quit(bad)


func _sec(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _prompt(have: String) -> int:
	w._find()
	for i in w.prompts.size():
		if String(w.prompts[i].text).begins_with(have):
			return i
	return -1


func _taxi(from: Vector3, to: Vector3, what: String, only := 0.0) -> void:
	w.teleport(from)
	await _sec(1.0)
	if ShibuyaPlan.here(to):
		to.y = ShibuyaPlan.height(to.x, to.z)
	t("taxi %s: hay uno" % what, w.ride.call_taxi(to, "prueba", 12.0))
	var s := 0.0
	var far := 0.0
	while w.ride.state == "come" and s < 90.0:
		await _sec(0.25)
		s += 0.25
		far = maxf(far, w.ride.cab.v)
	var gap: float = w.ride.cab.global_position.distance_to(from) if w.ride.cab else INF
	print("    llega en %.0f s, a %.1f m, punta %.0f km/h, parado=%s" % [s, gap, far * 3.6, w.ride.cab.stopped if w.ride.cab else null])
	t("taxi %s: llega y para cerca" % what, w.ride.state == "wait" and gap < 16.0 and s < 80.0)
	if w.ride.state != "wait":
		return
	var d: Vector3 = w.ride.cab.global_position + w.ride.cab.global_basis.x * 3.0
	w.walker.place(d + Vector3.UP * 0.3, 0.0)
	await _sec(0.5)
	var i := _prompt("Subir al taxi")
	t("taxi %s: ofrece subir" % what, i >= 0)
	if i < 0:
		return
	var money: float = Life.bank.cash() if Life.bank.has_method("cash") else 0.0
	w.use_prompt(i)
	await _sec(0.3)
	t("taxi %s: voy arriba" % what, w.ride.on and w.walker.mode == Walker.Mode.HIDDEN)
	s = 0.0
	var was: Vector3 = w.ride.cab.global_position
	var jump := 0.0
	var still := 0.0
	var worst := 0.0
	var off := 0
	var yaw: float = w.ride.cab.global_rotation.y
	var turn := 0.0
	while w.ride.on and s < 420.0:
		await get_tree().physics_frame
		s += 1.0 / 60.0
		if not w.ride.on or w.ride.cab == null:
			break
		var p: Vector3 = w.ride.cab.global_position
		jump = maxf(jump, p.distance_to(was))
		turn = maxf(turn, absf(angle_difference(yaw, w.ride.cab.global_rotation.y)))
		yaw = w.ride.cab.global_rotation.y
		still = still + 1.0 / 60.0 if p.distance_to(was) < 0.004 else 0.0
		worst = maxf(worst, still)
		was = p
		if only > 0.0 and s > only:
			break
	print("    viaje %.0f s, salto mayor %.2f m, giro mayor por cuadro %.1f grados, quieto como mucho %.0f s" % [s, jump, rad_to_deg(turn), worst])
	t("taxi %s: anda sin saltos" % what, jump < 0.8 and turn < 0.1)
	if only > 0.0:
		var i2 := _prompt("Saltear")
		t("taxi %s: se puede saltear" % what, i2 >= 0)
		w.use_prompt(i2)
		await _sec(3.0)
	t("taxi %s: me deja en destino" % what, not w.ride.on and w.walker.mode == Walker.Mode.FOOT and w.walker.global_position.distance_to(to) < 45.0)
	print("    a %.1f m del punto pedido" % w.walker.global_position.distance_to(to))
	await _sec(1.0)
	t("taxi %s: quedo parado en el piso" % what, w.walker.is_on_floor())


## El vuelo entero, sin saltearlo: puerta, despegue, crucero sin rozar nada, aterrizaje y a pie en el otro aeropuerto.
func _avion(a: String, b: String) -> void:
	var n := "%s a %s" % [AirRide.nombre(a), AirRide.nombre(b)]
	var r := w.ride.air
	if a != "":
		w.teleport(Aeropuerto.llegada(Aeropuerto.de(a)))
		await _sec(4.0)
		t("avion %s: el hall tiene piso" % n, w.walker.is_on_floor())
	else:
		w.teleport(Vector3(60, 0.2, 13))
		await _sec(1.0)
	var antes: float = Life.bank.cash() + Life.bank.savings() if Life.bank.has_method("savings") else 0.0
	Life.bank.earn(9000.0, "prueba")
	r.buy(a, b)
	t("avion %s: pasaje con hora y asiento" % n, float(r.ticket.sale) - Life.s.minutes > AirRide.CIERRA or r.step == "fly" or r._busy)
	if a != "":
		t("avion %s: espera en la puerta" % n, r.step == "wait")
		w.walker.place(Aeropuerto.embarque(Aeropuerto.de(a)) + Vector3.UP * 0.3, 0.0)
		await _sec(1.0)
		var i := _prompt("Embarcar")
		t("avion %s: ofrece embarcar" % n, i >= 0)
		if i < 0:
			return
		w.use_prompt(i)
	var desde := Time.get_ticks_msec()      # por reloj: la carga corre en otro hilo y los cuadros sin dibujar pasan mucho mas rapido
	while not (w.ride.on and r.volando()) and Time.get_ticks_msec() - desde < 60000:
		await get_tree().process_frame
	await _sec(2.5)
	t("avion %s: voy arriba" % n, w.ride.on and r.volando() and w.walker.mode == Walker.Mode.HIDDEN)
	if not r.volando():
		return
	var s := 0.0
	var antes_p: Vector3 = r._nave.global_position
	var salto := 0.0
	var libre := INF
	var alto := 0.0
	var gira := 0.0
	var b0: Basis = r._nave.global_basis
	var toque := 0.0
	var pozo := 0.0
	var te := false
	while w.ride.on and s < 400.0:
		await get_tree().process_frame
		s += 1.0 / 60.0
		if not is_instance_valid(r._nave) or not r.volando() or r._busy:
			if r._busy or not r.volando():
				continue
			break
		pozo = maxf(pozo, r.cabina.sacude)
		if r.cabina.junto and not te and w.cam.mode == WorldCamera.Mode.FIRST:
			w._find()
			var q := _prompt("Pedir té")
			if q >= 0:
				w.use_prompt(q)
				te = r.cabina.servido
		var p: Vector3 = r._nave.global_position
		salto = maxf(salto, p.distance_to(antes_p))
		gira = maxf(gira, b0.get_rotation_quaternion().angle_to(r._nave.global_basis.get_rotation_quaternion()))
		b0 = r._nave.global_basis
		antes_p = p
		alto = maxf(alto, p.y)
		if r._u > 1100.0 and r._u < float(r._vuelo.toca) - 900.0 and ShibuyaPlan.here(p):
			libre = minf(libre, p.y - maxf(Pais.height(p.x, p.z), 0.0))
		if b != "" and r._u > float(r._vuelo.toca):
			toque = maxf(toque, absf(p.y - Aeropuerto.marco(Aeropuerto.de(b)).origin.y))
	print("    vuelo %.0f s, salto mayor %.2f m por cuadro, giro mayor %.2f grados, altura %.0f, lo mas cerca del suelo %.0f, en pista a %.2f" % [s, salto, rad_to_deg(gira), alto, libre, toque])
	print("    turbulencia mayor %.2f" % pozo)
	t("avion %s: hay algun pozo de aire" % n, pozo > 0.25 and pozo <= 1.4)
	t("avion %s: pasa el carrito y me sirve" % n, te or pozo > 0.72)      # los pozos sueltos llegan a 0.65: mas que eso es temporal, y ahi el carrito no sale
	t("avion %s: sin saltos" % n, salto < 6.0 and gira < 0.03)
	t("avion %s: vuela alto y lejos de los cerros" % n, alto > 400.0 and libre > 30.0)
	t("avion %s: se posa en la pista" % n, b == "" or toque < 0.6)
	await _sec(4.0)
	var meta: Vector3 = AirRide.baja_en(b)[0]
	t("avion %s: llego a pie" % n, not w.ride.on and w.walker.mode == Walker.Mode.FOOT and w.walker.global_position.distance_to(meta) < 12.0 and w.walker.is_on_floor())
	t("avion %s: la camara queda derecha" % n, w.cam.nave == Basis.IDENTITY and absf(w.cam.global_basis.x.y) < 0.02)
	print("    en ", w.walker.global_position, " pedido ", meta, " antes ", antes)


## Un pasaje sin usar no se cobra dos veces: se cambia pagando la diferencia, y sigue valiendo lejos del aeropuerto y al recargar.
func _pasajes() -> void:
	var r := w.ride.air
	var hay := func() -> float: return Life.bank.total()
	Life.bank.earn(9000.0, "prueba")
	w.teleport(Aeropuerto.llegada(Aeropuerto.de("haneda")))
	await _sec(4.0)
	var m0: float = hay.call()
	r.buy("haneda", "chitose")
	t("pasajes: cobra el primero", absf(m0 - hay.call() - AirRide.fare("haneda", "chitose")) < 0.01)
	r.buy("haneda", "chitose")
	t("pasajes: el mismo otra vez no cobra", absf(m0 - hay.call() - AirRide.fare("haneda", "chitose")) < 0.01)
	r.buy("haneda", "kansai")
	t("pasajes: cambiar deja pagado uno solo", absf(m0 - hay.call() - AirRide.fare("haneda", "kansai")) < 0.01 and r.ticket.to == "kansai")
	var plata := [Life.s.cash, Life.s.bank]
	Life.s.cash = 0.0
	Life.s.bank = 0.0
	r.buy("haneda", "chitose")      # sale mas caro: sin plata queda el que habia
	t("pasajes: sin fondos conserva el anterior", r.ticket.to == "kansai" and AirRide.pasaje().to == "kansai" and Life.bank.total() == 0.0)
	Life.s.cash = plata[0]
	Life.s.bank = plata[1]
	w.teleport(Vector3(60, 0.2, 13))
	await _sec(2.0)
	Life.save_game()
	Life.load_game(0)      # como al volver a entrar
	r.step = ""
	r.ticket = {}
	w.teleport(Aeropuerto.llegada(Aeropuerto.de("haneda")))
	await _sec(4.0)
	w.walker.place(Aeropuerto.embarque(Aeropuerto.de("haneda")) + Vector3.UP * 0.3, 0.0)
	await _sec(1.0)
	var i := _prompt("Embarcar a " + AirRide.nombre("kansai"))
	t("pasajes: lejos y recargado, sigue valiendo", i >= 0)
	if i < 0:
		return
	w.use_prompt(i)
	await _sec(2.5)
	t("pasajes: vuela", r.volando())
	r.skip()
	var t0 := Time.get_ticks_msec()      # la carga va por reloj, no por cuadros: sin pantalla 3 s simulados pueden ser medio segundo
	while r._busy and Time.get_ticks_msec() - t0 < 20000: await get_tree().process_frame
	t("pasajes: al llegar queda usado", AirRide.pasaje().is_empty() and r.ticket.is_empty() and r.step == "")


func _tren(z: String) -> void:
	var n := TrainRide.name_of(z)
	var habia: float = Life.bank.total()
	var vale: float = Life.whole(TrainRide.fare(w.zone, z))
	w.ride.train.buy(z)
	w.ride.train.buy(z)      # el segundo toque no compra otro boleto
	t("tren a %s: se cobra una sola vez" % n, absf(habia - Life.bank.total() - vale) < 1.0)
	await _sec(3.0)
	t("tren a %s: estoy en el anden" % n, w.ride.train.on_platform() and w.walker.is_on_floor())
	print("    en ", w.walker.global_position, " espera ", w.ride.train.here().wait_time())
	var s := 0.0
	while not w.ride.train.here().dwelling() and s < 100.0:
		await _sec(0.25)
		s += 0.25
	t("tren a %s: para en el anden (%.0f s)" % [n, s], s < 60.0)
	await _sec(1.0)
	var i := _prompt("Subir al tren")
	t("tren a %s: ofrece subir" % n, i >= 0)
	if i < 0:
		return
	w.use_prompt(i)
	s = 0.0
	var steps := {}
	var worst := 0
	while w.ride.on and s < 200.0 or s < 1.0:
		var a := Time.get_ticks_usec()
		await get_tree().physics_frame
		worst = maxi(worst, Time.get_ticks_usec() - a)
		s += 1.0 / 60.0
		steps[w.ride.train.step] = float(steps.get(w.ride.train.step, 0.0)) + 1.0 / 60.0
	print("    tramos ", steps, " cuadro mas largo %d ms" % (worst / 1000))
	await _sec(1.5)
	t("tren a %s: llegue a la zona" % n, w.zone == z and not w.ride.on)
	print("    bajo en ", w.walker.global_position, " anden ", w.ride.train.here().stand, " piso ", w.walker.is_on_floor())
	t("tren a %s: bajo en el anden" % n, w.ride.train.on_platform() and w.walker.is_on_floor())
	i = _prompt("Bajar a la calle")
	w.walker.place(w.ride.train.here().lift_top, 0.0)
	await _sec(0.3)
	i = _prompt("Bajar a la calle")
	t("tren a %s: hay ascensor" % n, i >= 0)
	if i >= 0:
		w.use_prompt(i)
		await _sec(2.5)
		var g: float = w.ride.train.here().ground_y(w.walker.global_position.x, w.walker.global_position.z)
		t("tren a %s: salgo a la vereda" % n, absf(w.walker.global_position.y - g) < 0.7 and w.walker.is_on_floor())
		print("    vereda ", w.walker.global_position, " ", w.surface_at(w.walker.global_position))
		t("tren a %s: desde la vereda se puede volver a subir" % n, _prompt("Subir al and") >= 0)


func _saltos() -> void:
	for z: String in ["shibuya", "tokio", ""]:
		w.ride.train.buy(z)
		await _sec(2.0)
		var s := 0.0
		while not w.ride.train.here().dwelling() and s < 100.0:
			await _sec(0.25)
			s += 0.25
		w.use_prompt(_prompt("Subir al tren"))
		await _sec(4.0)
		w.use_prompt(_prompt("Saltear"))
		await _sec(4.0)
		t("saltear el tren a %s" % TrainRide.name_of(z), w.zone == z and not w.ride.on and w.walker.is_on_floor())

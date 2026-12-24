extends Node
## Choques entre autos, robo de vehiculos, busqueda policial, armas y poderes.
## godot --headless --path . --fixed-fps 60 res://tests/action_test.tscn -- choques | robo | policia | detenido | escape | armas | poderes
var ok := 0
var bad := 0
var w: OpenWorld


func t(n: String, c: bool) -> void:
	if c: ok += 1
	else: bad += 1
	printerr("  ok    " if c else "FALLA ", n)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func until(f: Callable, s: float) -> bool:
	var k := 0.0
	while k < s:
		if f.call():
			return true
		await get_tree().process_frame
		k += get_process_delta_time()
	return f.call()


func _ready() -> void:
	var a := OS.get_cmdline_user_args() + PackedStringArray(["choques"])
	var part: String = a[0]
	SaveSystem.path = "user://test_action_%s.json" % part
	Life.dir = "user://action_%s_" % part
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 12.0 * 60.0
	Life.s.needs_on = false
	SaveSystem.data.settings.npc_crashes = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	await call("_" + part)
	Life.running = false
	Life.active = false
	printerr("RESULTADO %s: %d bien, %d mal" % [part, ok, bad])
	get_tree().quit(1 if bad else 0)


func near_car(maxv := 99.0) -> Dictionary:
	var best := {}
	var bd := INF
	for c: Dictionary in w.traffic.list:
		var d: float = c.xf.origin.distance_to(w.focus())
		if d < bd and c.len < 6.0 and c.m != "raya_moto" and c.v < maxv and not c.has("gone"):
			bd = d
			best = c
	return best


func _choques() -> void:
	for z: String in ["ciudad", "shibuya"]:
		if z == "shibuya":
			w.teleport(ShibuyaPlan.arrival("shibuya"), 0.0)
		else:
			w.teleport(Vector3(-206, 0.2, -190), 0.0)
		await wait(1.5)
		var a := near_car()
		var b := {}
		for c: Dictionary in w.traffic.list:
			if c != a and c.len < 6.0:
				b = c
		t("%s: hay autos" % z, not a.is_empty() and not b.is_empty())
		if b.is_empty():
			continue
		# b choca de atras a un auto detenido
		b.u = a.u
		for k: String in ["e", "s", "k", "p0", "p1", "at", "ne", "ns", "nk", "np", "hard", "way", "a", "b", "n"]:
			if a.has(k):
				b[k] = a[k]
		a.v = 0.0
		a.stun = 9.0
		b.u = maxf(a.u - 9.0, 0.0)
		b.xf = w.traffic._pose(b, b.u)
		b.v = 11.0
		b.daze = 3.0
		b["near"] = 9.0
		var p0: Vector3 = a.xf.origin
		var hit := await until(func() -> bool: return a.has("free"), 3.0)
		t("%s: el distraido choca al de adelante" % z, hit)
		await wait(1.0)
		t("%s: el chocado se corre (%.1f m)" % [z, a.xf.origin.distance_to(p0)], a.xf.origin.distance_to(p0) > 0.5 and a.xf.origin.distance_to(p0) < 14.0)
		t("%s: no quedan encimados" % z, Crash.touch(a, b).is_empty() or Crash.touch(a, b)[2] < 0.25)
		t("%s: siguen apoyados en la calle" % z, absf(a.xf.origin.y - p0.y) < 0.6 and a.xf.basis.y.y > 0.95)
		var again := await until(func() -> bool: return (not a.has("free") or a.free.get("broken", false)) and (not b.has("free") or b.free.get("broken", false)), 12.0)
		t("%s: despues siguen viaje o quedan averiados" % z, again)
	# golpe fuerte: queda averiado y el conductor se baja
	w.teleport(Vector3(-206, 0.2, -190), 0.0)
	await wait(1.5)
	var c := near_car()
	w.traffic.crash.push(c, c.xf.basis.x * 13.0, c.xf.origin + c.xf.basis.z)
	await until(func() -> bool: return Crash.broken(c), 12.0)
	t("golpe fuerte: queda averiado", Crash.broken(c))
	t("el conductor se baja", w.extras.people.any(func(b: Extras.Body) -> bool: return b.on and not b.cop) or c.xf.origin.distance_to(w.focus()) > 70.0)
	# el jugador choca un auto del transito
	var v := w.fleet.lend("sora_hatch", w.focus(), "test")
	w.fleet.enter("job")
	await wait(0.4)
	c = near_car()
	c.v = 0.0
	c.stun = 9.0
	var f: Vector3 = -c.xf.basis.z
	w.fleet.place(v, Transform3D(c.xf.basis, c.xf.origin - f * 12.0 + Vector3.UP * 0.2))
	await wait(0.3)
	var q: Vector3 = c.xf.origin
	v.linear_velocity = f * 14.0
	var pushed := await until(func() -> bool: return c.has("free"), 2.5)
	await wait(0.8)
	t("el auto del jugador lo empuja (%.1f m)" % c.xf.origin.distance_to(q), pushed and c.xf.origin.distance_to(q) > 1.0)


func _robo() -> void:
	w.teleport(Vector3(-206, 0.2, -190), 0.0)
	await wait(2.0)
	var c := near_car()
	t("hay un auto cerca", not c.is_empty())
	c.v = 0.0
	c.stun = 30.0
	w.walker.place(c.xf * Vector3(-c.w * 0.5 - 0.8, 0.2, 0.0), 0.0)
	await until(func() -> bool: return w.prompts.any(func(p: Dictionary) -> bool: return p.act == "steal_car"), 2.0)
	var i := w.prompts.find_custom(func(p: Dictionary) -> bool: return p.act == "steal_car")
	t("aparece Robar", i >= 0)
	if i < 0:
		return
	var model: String = c.m
	var at: Vector3 = c.xf.origin
	w.use_prompt(i)
	var on := await until(func() -> bool: return w.fleet.driving != null, 3.0)
	t("queda manejando el robado", on and w.fleet.driving.config.id == model and w.fleet.driving.global_position.distance_to(at) < 3.0)
	t("ya no esta en el transito", not w.traffic.list.has(c))
	t("el conductor salio corriendo", w.extras.people.any(func(b: Extras.Body) -> bool: return b.on and not b.cop and b.mode == "run"))
	var e: Extras.Body = w.extras.people.filter(func(b: Extras.Body) -> bool: return b.on and not b.cop)[0]
	var p0 := e.pos
	await wait(2.5)
	t("se aleja (%.1f m)" % e.pos.distance_to(p0), e.pos.distance_to(p0) > 4.0 and absf(e.pos.y - p0.y) < 1.5)
	t("alguien llamo o ya lo buscan", w.heat.on())
	await until(func() -> bool: return w.heat.stars > 0, 6.0)
	t("una estrella", w.heat.stars == 1)
	w.heat.clear()
	w.leave_car(true)
	# estacionado
	var pk: Array = w.sectors.parked
	t("hay estacionados en la ciudad", pk.size() > 0)
	var n := pk.size()
	var x: Transform3D = pk[0][1]
	w.teleport(x * Vector3(-2.0, 0.2, 0.0), 0.0)
	await wait(1.0)
	await until(func() -> bool: return w.prompts.any(func(p: Dictionary) -> bool: return p.act == "steal_car"), 2.0)
	i = w.prompts.find_custom(func(p: Dictionary) -> bool: return p.act == "steal_car")
	t("aparece Robar en el estacionado", i >= 0)
	if i >= 0:
		w.use_prompt(i)
		await until(func() -> bool: return w.fleet.driving != null, 5.0)
		t("queda manejando el estacionado", w.fleet.driving != null and w.sectors.parked.size() == n - 1)
		await wait(1.0)
		t("no quedo trabado", w.fleet.driving.global_position.distance_to(x.origin) < 1.5 and w.fleet.driving.global_basis.y.y > 0.95)


func _policia() -> void:
	for z: String in ["ciudad", "shibuya", "tokio"]:
		w.heat.clear()
		w.extras.clear()
		for c in w.heat.cars:
			c.off()
		w.teleport(Vector3(-206, 0.2, -190) if z == "ciudad" else ShibuyaPlan.arrival(z), 0.0)
		await wait(1.0)
		w.heat._raise(3.0, "prueba")
		w.heat.spot = w.focus()
		t("%s: dos estrellas" % z, w.heat.stars == 2)
		var out := await until(func() -> bool: return w.heat.active().size() > 0, 8.0)
		t("%s: sale un patrullero" % z, out)
		if not out:
			continue
		var c := w.heat.active()[0]
		var d0 := c.position.distance_to(w.focus())
		var near := await until(func() -> bool: return w.heat.active().any(func(q: Patrol) -> bool: return q.position.distance_to(w.focus()) < 24.0), 45.0)
		var best := INF
		for q in w.heat.active():
			best = minf(best, q.position.distance_to(w.focus()))
		t("%s: llega (salio a %.0f m, quedo a %.0f m)" % [z, d0, best], near)
		var foot := await until(func() -> bool: return w.extras.cops().size() > 0, 12.0)
		t("%s: se baja un policia" % z, foot)
		for q in w.heat.active():
			t("%s: patrullero sobre el piso y derecho" % z, absf(q.position.y - w.focus().y) < 6.0 and q.global_basis.y.y > 0.85)


func _detenido() -> void:
	w.teleport(Vector3(-206, 0.2, -190), 0.0)
	await wait(1.0)
	var cash := Life.bank.total()
	w.heat._raise(1.0, "prueba")
	w.heat.spot = w.focus()
	var b := await until(func() -> bool: return w.heat.arrest > 0.3, 60.0)
	t("empieza a detenerlo", b)
	await until(func() -> bool: return w.heat.stars == 0, 8.0)
	await wait(2.0)
	t("lo detuvieron y quedo sin estrellas", w.heat.stars == 0 and not w.heat._busy)
	t("pago la multa", Life.bank.total() < cash)
	t("quedo parado en un lugar valido", w.walker.global_position.y > -1.0 and w.walker.mode != Walker.Mode.HIDDEN)


func _escape() -> void:
	w.teleport(Vector3(-206, 0.2, -190), 0.0)
	await wait(1.0)
	w.heat._raise(1.0, "prueba")
	w.heat.spot = w.focus() + Vector3(300, 0, 0)
	for c in w.heat.cars:
		c.off()
	w.heat._send_t = 999.0
	var gone := await until(func() -> bool: return w.heat.stars == 0, 25.0)
	t("perdido de vista, las estrellas se van", gone)
	SaveSystem.data.settings.police = false
	w.heat.crime("cop", w.focus())
	t("con la policia apagada no pasa nada", w.heat.stars == 0 and w.heat.call_t <= 0.0)

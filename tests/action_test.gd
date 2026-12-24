extends Node
## Choques entre autos, robo de vehiculos, busqueda policial, armas y poderes.
## godot --headless --path . --fixed-fps 60 res://tests/action_test.tscn -- choques | robo | policia | detenido | escape | armas | poderes
var ok := 0
var bad := 0
var part2 := ""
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
	var part: String = a[0].left(-1) if a[0].right(1) in ["1", "2"] else a[0]
	part2 = a[0].right(1)
	SaveSystem.path = "user://test_action_%s.json" % a[0]
	Life.dir = "user://action_%s_" % a[0]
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


func crowd_near(n: int, r := 12.0) -> void:
	for i in mini(n, w.crowd.folk.size()):
		var k := w.crowd.folk[i]
		if not k.used:
			w.crowd._place(k, w.focus(), false)
		k.state = "phone"
		k.t = 60.0
		k.pos = w.focus() + Vector3(sin(i * 0.5) * (2.5 + i), 0, -cos(i * 0.5) * (2.5 + i))


func aim_at(p: Vector3) -> void:
	for i in 12:
		var d := p - w.cam.global_position
		w.cam.yaw = atan2(-d.x, -d.z)
		w.cam.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await get_tree().process_frame


func _armas() -> void:
	SaveSystem.data.settings.police = false
	Life.s.bank = 100000.0
	var ar := w.arsenal
	t("empieza con los puños", ar.owned() == ["puños"])
	for n: String in Arsenal.SHOP:
		t("compra " + n, ar.buy(n))
	w.teleport(Vector3(-206, 0.2, -190), 0.0)
	await wait(1.0)
	for z: String in ["ciudad" if part2 != "2" else "shibuya"]:
		if z == "shibuya":
			ar.draw(false)
			w.teleport(ShibuyaPlan.arrival("shibuya"), 0.0)
			await until(func() -> bool: return w.in_tokyo() and w.shib.done, 60.0)
			await wait(2.0)
		for n: String in ["puños", "bate", "katana", "pistola", "sub", "escopeta", "rifle"]:
			crowd_near(1)
			var k := w.crowd.folk[0]
			k.pos = w.focus() + Vector3(0, 0, -1.6)
			ar.choose(n)
			t(z + ": en mano " + n, ar.out and (n == "puños" or await until(func() -> bool: return ar.up and ar.up.id == n, 1.0)))
			if ar.gun():
				ar.press(1)
				await wait(0.5)
			await aim_at(k.pos + Vector3.UP * 1.2)
			var m := ar.mag()
			ar.press(0)
			var fell: bool = await until(func() -> bool: return k.state == "down", 2.0)
			ar.release(0)
			t(z + ": cae con " + n, fell)
			if ar.gun():
				t(z + ": gasta balas", ar.mag() < m)
			k.state = "phone"
			ar.aiming = false
			await wait(0.4)
	if w.in_tokyo():
		var best: ShibFolk.One = null
		for o in w.shib.folk.folk:
			if o.i >= 0 and (best == null or w.shib.folk.at(o).distance_to(w.focus()) < w.shib.folk.at(best).distance_to(w.focus())):
				best = o
		w.combat.strike("folk", best, Vector3(4, 0, 0), 2.0, "")
		t("alguien de la multitud cae", best.down == 1)
		t("se levanta y corre", await until(func() -> bool: return best.down == 3, 6.0))
		t("la multitud huye de los tiros", w.shib.folk.folk.filter(func(o: ShibFolk.One) -> bool: return o.down == 3).size() > 3)
	ar.choose("pistola")
	Life.s.arms.mag.pistola = 2
	ar.press(2)
	t("recarga", await until(func() -> bool: return ar.mag() == 12, 3.0))
	var c := near_car()
	var at0: Vector3 = c.xf.origin
	for i in 7:
		w.combat.dent("car", c, 18.0, Vector3(0.05, 0, 0), at0)
	t("el auto termina averiado", Crash.broken(c) and c.has("burnt"))
	ar.draw(false)
	t("se guarda", not ar.out)
	Life.s.look["age"] = 15
	t("a un menor no le venden armas de fuego", not Arsenal.allowed("pistola") and Arsenal.allowed("bate"))
	Life.s.look.erase("age")


func _poderes() -> void:
	SaveSystem.data.settings.police = false
	var ar := w.arsenal
	var pw := w.powers
	w.teleport(Vector3(-206, 0.2, -190), 0.0)
	await wait(1.0)
	for k: String in Powers.KITS.keys().slice(0, 5) if part2 != "2" else Powers.KITS.keys().slice(5):
		if Look.HEROES.has(k):
			Life.s.look = Look.hero_look(k)
			w.walker.set_look(Life.s.look)
		else:
			if Look.hero(Life.s.look) != "":
				Life.s.look = Look.default_look()
				w.walker.set_look(Life.s.look)
			Arsenal.data().el = k
		t(k + ": tiene su juego", pw.kit() == k)
		ar.choose("poderes")
		for i in 3:
			pw.mana = 100.0
			pw.wait = [0.0, 0.0, 0.0]
			await until(func() -> bool: return not w.walker.busy(), 3.0)
			w.walker.push(Vector3.ZERO, 0.0)
			w.walker.place(Vector3(-206, 0.2, -190), 0.0)
			await wait(0.3)
			crowd_near(1)
			var v := w.crowd.folk[0]
			v.pos = w.focus() - Basis(Vector3.UP, w.cam.yaw).z * 3.0
			await aim_at(v.pos + Vector3.UP)
			var p0 := w.focus()
			var kind: String = Powers.KITS[k].p[i][0]
			ar.press(i)
			match kind:
				"shield":
					t(k + ": escudo", pw.shield > 0.0 and pw.blocks(p0 + Vector3.RIGHT * 5.0))
				"slow":
					t(k + ": tiempo lento", Engine.time_scale < 0.9)
					pw._stop_slow()
				"fly":
					t(k + ": vuela", await until(func() -> bool: return w.focus().y > p0.y + 1.2, 2.0))
					ar.press(i)
					t(k + ": baja sin daño", await until(func() -> bool: return w.walker.is_on_floor(), 6.0))
				"leap":
					t(k + ": salta", await until(func() -> bool: return w.focus().y > p0.y + 1.5, 1.5))
					await until(func() -> bool: return w.walker.is_on_floor(), 6.0)
				"blink", "rush":
					await wait(0.5)
					t(k + ": se mueve %s %.1f m" % [kind, w.focus().distance_to(p0)], w.focus().distance_to(p0) > 1.0)
				_:
					t(k + ": " + kind + " lo voltea", await until(func() -> bool: return v.state == "down", 2.5))
			await wait(0.3)
	t("el tiempo quedo normal", Engine.time_scale == 1.0)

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
		if d < bd and c.len < 6.0 and not TrafficKit.es_moto(c.m) and c.v < maxv and not c.has("gone") and not Crash.broken(c):
			bd = d
			best = c
	return best


func _remate(a: Variant) -> void:
	# en el piso se lo remata: el golpe siguiente baja sobre el que esta tirado y le pega
	crowd_near(3)
	var c: Variant = null
	for q in w.crowd.folk:
		if q != a and q.used and not q.dead and q.state != "down":
			c = q
			break
	c.pos = w.focus() + Vector3(1.6, 0, 0)
	w.combat.strike("walk", c, Vector3(1, 0, 0), 6.0, "", 4.0)
	await wait(1.2)
	var vida: float = c.hurt
	var ar: Arsenal = w.arsenal
	ar.draw(true)
	for i in 6:
		if c.dead: break
		var pecho: Vector3 = w.combat.chest(["walk", c, c.pos])
		w.walker.global_position = Vector3(pecho.x, w.walker.global_position.y, pecho.z) + Vector3(1.0, 0, 0.2)
		w.walker.facing = atan2(1.0, 0.2)
		ar.press(0)
		await wait(1.3)
	t("al que esta en el piso se lo remata (golpes %.0f -> %.0f)" % [vida, c.hurt], c.dead or c.hurt > vida)
	# con tres estrellas el policia tiene la pistola en la mano antes de tirar
	var d := w.extras._take(true)
	w.extras.put(d, w.focus() + Vector3(8, 0, 0), 0.0, "stand")
	w.heat.stars = 3
	w.heat._cop(d, 0.05, w.focus(), false, 8.0)
	t("el policia que dispara tiene la pistola en la mano", Upper.of(d.h).id == "pistola")
	w.heat.stars = 1
	w.heat._cop(d, 0.05, w.focus(), false, 8.0)
	t("con una estrella la guarda", Upper.of(d.h).id == "")
	w.heat.clear()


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
		t("%s: el chocado se corre (%.1f m)" % [z, a.xf.origin.distance_to(p0)], a.xf.origin.distance_to(p0) > 0.25 and a.xf.origin.distance_to(p0) < 14.0)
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
	t("el conductor se baja", w.extras.people.any(func(b: Extras.Body) -> bool: return b.on and not b.cop) or c.xf.origin.distance_to(w.focus()) > 70.0 or c.free.dmg <= Crash.HEAVY * 0.8)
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
	Life.fainted.connect(func(_r: String) -> void: t("robar no lastima", false))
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
		k.hurt = 0.0
		k.dead = false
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
	t("el auto termina averiado y estalla", Crash.broken(c) and await until(func() -> bool: return c.has("burnt"), 5.0))
	ar.draw(false)
	t("se guarda", not ar.out)
	Life.s.look["age"] = 15
	t("a un menor no le venden armas de fuego", not Arsenal.allowed("pistola") and Arsenal.allowed("bate"))
	Life.s.look.erase("age")


## Que la gente y la policia se mueran, que los autos estallen y que los poderes arrasen.
func _bajas() -> void:
	SaveSystem.data.settings.police = false
	w.teleport(Vector3(-206, 0.2, -190), 0.0)
	await wait(1.0)
	crowd_near(3)
	var a := w.crowd.folk[0]
	a.pos = w.focus() + Vector3(3, 0, 0)
	w.combat.strike("walk", a, Vector3(3, 0, 0), 5.0, "", 18.0)
	t("un tiro lo voltea pero vive", a.state == "down" and not a.dead)
	w.combat.strike("walk", a, Vector3(3, 0, 0), 5.0, "", 18.0)
	t("el segundo lo mata", a.dead)
	t("no se le pega mas", not w.combat.people(a.pos, 1.0).any(func(q: Array) -> bool: return is_same(q[1], a)))
	await wait(6.0)
	t("no se levanta", a.used and a.state == "down")
	t("despues desaparece", await until(func() -> bool: return not a.used or not a.dead, 6.0))
	var b := w.extras._take(true)
	w.extras.put(b, w.focus() + Vector3(4, 0, 0), 0.0, "stand")
	for i in 4:
		w.combat.strike("body", b, Vector3(2, 0, 0), 5.0, "wound", 18.0)
	t("un policia aguanta cuatro tiros", not b.dead)
	w.combat.strike("body", b, Vector3(2, 0, 0), 5.0, "wound", 18.0)
	t("y al quinto cae", b.dead and w.extras.cops().is_empty())
	await _remate(a)
	w.extras.put(b, w.focus() + Vector3(4, 0, 0), 0.0, "stand")
	t("el siguiente llega entero", b.hurt == 0.0 and not b.dead)
	w.combat.magic = true
	w.combat.strike("body", b, Vector3(2, 0, 0), 5.0, "wound", 24.0)
	w.combat.magic = false
	t("un poder lo baja de una", b.dead)
	# autos
	var c := near_car()
	w.walker.place(c.xf.origin + Vector3(14, 0.3, 0), 0.0)
	c.v = 0.0
	w.combat.dent("car", c, 80.0, Vector3.ZERO, c.xf.origin)
	t("se prende fuego", w.combat.ablaze(c) and not c.has("burnt"))
	t("y estalla", await until(func() -> bool: return c.has("burnt"), 6.0) and c.col.r < 0.05)
	t("vuela y vuelve al piso", await until(func() -> bool: return not c.free.has("vy"), 3.0) and absf(c.xf.origin.y) < 0.6)
	if not w.sectors.parked.is_empty():
		var e: Array = w.sectors.parked[0]
		for q: Array in w.sectors.parked:
			if q[1].origin.distance_to(w.focus()) < e[1].origin.distance_to(w.focus()):
				e = q
		var n := w.sectors.parked.size()
		var at: Vector3 = e[1].origin
		w.teleport(at + Vector3(12, 0.3, 0), 0.0)
		w.combat.dent("parked", e, 150.0, Vector3.ZERO, at)
		t("el estacionado pasa a la calle", w.sectors.parked.size() < n)
		t("y tambien estalla", await until(func() -> bool: return w.traffic.list.any(func(q: Dictionary) -> bool: return q.has("burnt") and q.xf.origin.distance_to(at) < 6.0), 2.0))
	# patrullero
	var p := w.heat.cars[0]
	p.appear(Transform3D(Basis.IDENTITY, w.focus() + Vector3(0, 0, -14)))
	for i in 9:
		w.combat.dent("patrol", p, 18.0, Vector3.ZERO, p.position)
	t("el patrullero aguanta", not p.wreck)
	w.combat.dent("patrol", p, 120.0, Vector3.ZERO, p.position)
	t("y estalla", await until(func() -> bool: return p.wreck, 5.0))
	p.off()
	p.appear(Transform3D(Basis.IDENTITY, w.focus() + Vector3(0, 0, -14)))
	t("el que lo reemplaza llega sano", not p.wreck and p.hp > 200.0)
	p.off()
	# romper la calle
	var f: InstanceField = w.sectors.field
	var id := ""
	var spot := Vector3.INF
	for k: String in ["bin", "hydrant", "planter"]:
		if f._items.has(k):
			for cell: Vector2i in f._items[k].xf:
				if not f._items[k].xf[cell].is_empty():
					id = k
					spot = f._items[k].xf[cell][0][0].origin
	if id != "":
		var had: int = f._items[id].n
		t("rompe %s" % id, w.combat.smash(spot, 3.0) > 0 and f._items[id].n < had)
		w.combat._mend(w.combat._gone.pop_back())
		t("y vuelve a su lugar", f._items[id].n == had)
	# vida de quien tiene poderes
	Life.s.needs_on = true
	Life.s.look = Look.hero_look("toji")
	Life.look_changed.emit()
	w.safe_t = 0.0
	Life.s.needs.health = 100.0
	w.hurt_me(40.0, w.focus() + Vector3.RIGHT)
	var big := 100.0 - float(Life.s.needs.health)
	Life.s.look = Look.default_look()
	Arsenal.data().el = ""
	Life.look_changed.emit()
	Life.s.needs.health = 100.0
	w.hurt_me(40.0, w.focus() + Vector3.RIGHT)
	var small := 100.0 - float(Life.s.needs.health)
	t("con poderes aguanta mas del triple (%.0f contra %.0f)" % [big, small], big > 0.0 and small > big * 3.0)
	Life.s.needs_on = false
	# auto propio
	Life.s.needs.health = 100.0
	var v := w.fleet.steal("aurora_sedan", w.fleet.street_spot(w.focus()), Color.RED)
	await wait(0.4)
	w.fleet.enter("job")
	await wait(0.3)
	w.safe_t = 0.0
	w.combat._light(v, 0.3)
	t("el que manejo estalla y salgo", await until(func() -> bool: return v.has_meta("burnt") and w.fleet.driving == null, 3.0))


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


## La toma de la tecnica definitiva, y que las seis formas de ataque salgan y peguen.
func _tecnica() -> void:
	w.walker.place(Vector3(-206, 0.2, -190), 0.0)
	await wait(0.6)
	Arsenal.data().own["pistola"] = 5
	w.heat.points = 0.0
	Life.s.look = Look.hero_look("scarlet")
	Life.look_changed.emit()
	await wait(0.3)
	w.arsenal.choose("poderes")
	await wait(0.3)
	w.powers.ult = 40.0
	w.arsenal.press(3)
	t("sin carga completa no sale", not w.powers.cut.on)
	w.powers.ult = 100.0
	w.arsenal.press(3)
	t("empieza la toma", w.powers.cut.on and get_viewport().get_camera_3d() == w.powers.cut._cam)
	t("durante la toma nada lo toca", w.powers.blocks(w.focus() + Vector3.FORWARD * 3.0))
	await wait(1.1)
	t("segundo plano: la cara, con los ojos encendidos", w.powers.cut._shot == 1 and w.powers.cut._back.visible)
	t("la toma termina y vuelve la camara", await until(func() -> bool: return not w.powers.cut.on, 3.0) and get_viewport().get_camera_3d() == w.cam and not w.walker.locked)
	t("gasto la carga", w.powers.ult < 5.0)
	SaveSystem.data.settings.power_cut = false
	for h: String in ["toji", "frieren", "scarlet", "casual", "gura"]:
		await wait(2.4)
		w.heat.points = 0.0
		Life.s.look = Look.hero_look(h)
		Life.look_changed.emit()
		w.walker.place(Vector3(-206, 0.2, -190), 0.0)
		await wait(0.4)
		w.arsenal.choose("poderes")
		w.arsenal.draw(true)
		var k = w.crowd.folk[0]
		if not k.used: w.crowd._place(k, w.focus(), false)
		k.hurt = 0.0
		k.dead = false
		k.state = "phone"
		k.t = 60.0
		k.pos = w.focus() + w.powers.flat() * 5.0
		w.cam.pitch = -0.25
		w.powers.ult = 100.0
		w.powers.last()
		t("%s: %s alcanza a alguien" % [h, Powers.LAST[h][1]], await until(func() -> bool: return k.state == "down" or k.state != "phone", 2.6))
	Engine.time_scale = 1.0
	SaveSystem.data.settings.power_cut = true


## Edad, escuela, notas, compañeros y alumnos que van y vienen.
func _escuela() -> void:
	Life.s.look.age = 16
	Life.look_changed.emit()
	t("con 16 no hay armas de fuego", not Arsenal.allowed("pistola"))
	t("con 16 no compra alcohol", not Life.bag.buy("beer"))
	t("con 16 la ducha es con ropa", not Look.towel(Life.s.look).has("a_toalla"))
	t("con 16 no hay hijos ni pareja", Life.kids.adopt({}).is_empty() and not LifeDuo.adult(Life.s.look))
	t("con 24 el aspecto viejo es adulto", Look.years({"sex": "m"}) == 24)
	t("mas bajo de chico", Look.tall({"age": 12}) < Look.tall({"age": 16}) and Look.tall({"age": 30}) == 1.0)
	Life.s.minutes = 8.0 * 60.0
	var v: Dictionary = CityPlan.venues.school_0
	w.walker.place(v.out + Vector3(0, 0.3, 6), 0.0)
	t("llegan alumnos a la mañana", await until(func() -> bool: return w.campus.phase == "arrive" and w.campus.kids.size() >= 4, 9.0))
	var k0 := w.campus.kids[0]
	var from := k0.pos
	await wait(4.0)
	t("caminan hacia la puerta", w.campus.kids.any(func(k: CampusWorld.Kid) -> bool: return k.h.visible and k.h.current.contains("walk")) or k0.pos.distance_to(from) > 1.0)
	t("inscripcion gratis de menor", Life.campus.enroll() and Life.campus.enrolled())
	t("nivel segun la edad", Life.campus.level().begins_with("Preparatoria"))
	Life.s.minutes = 8.6 * 60.0
	await wait(1.2)
	t("a las 8:36 hay clase", Life.campus.now().kind == "class" and Life.campus.now().i == 0)
	w.walker.place(v.front - Vector3(0, -0.2, 3.0), 0.0)
	t("adentro del instituto", await until(func() -> bool: return w.insides.at == "school_0" and w.insides.current() != null, 12.0))
	await wait(2.0)
	t("alumnos sentados en el aula", w.campus.kids.filter(func(k: CampusWorld.Kid) -> bool: return k.h.visible and k.h.current == "sit_table").size() >= 3)
	w.actions.run("study_seat", {})
	var asked := 0
	for i in 60 * 40:
		await get_tree().process_frame
		if w.ui._dialog != null and i % 20 == 0:
			var b := w.ui._dialog.find_children("*", "Button", true, false)
			if not b.is_empty():
				asked += 1
				(b[0] as Button).pressed.emit()
		if not w.campus.busy and asked > 0:
			break
	t("tres preguntas en clase", asked == 3)
	t("queda la nota y la asistencia", Life.campus.attended(0) and Life.campus.d().marks.size() == 1)
	t("la hora paso hasta el recreo", absf(Life.hour() - 10.0) < 0.2)
	await wait(1.5)
	t("en el recreo salen al patio", w.campus.phase == "break" and w.campus.kids.all(func(k: CampusWorld.Kid) -> bool: return k.want == "yard"))
	var was := Life.campus.pal("sora")
	Life.campus.befriend("sora", 60.0)
	t("amistad con compañeros", Life.campus.pal("sora") > was)
	Life.campus.on_day(Life.day() + 1)
	t("dia con asistencia: sin falta", int(Life.campus.d().missed) == 0)
	Life.campus.d().last = -1
	Life.campus.on_day(Life.day() + 2)
	t("dia sin ir: falta y clases para recuperar", int(Life.campus.d().missed) == 1 and Life.campus.d().skipped.size() >= 3)
	Life.s.minutes = Life.day() * 1440.0 + 16.1 * 60.0
	await wait(1.5)
	t("a la salida se van", w.campus.phase == "leave" and w.campus.kids.all(func(k: CampusWorld.Kid) -> bool: return k.want == "out"))
	Life.s.minutes = Life.day() * 1440.0 + 20.0 * 60.0
	await wait(1.5)
	t("de noche no queda nadie", w.campus.kids.is_empty())
	w.ui.open("phone", {"app": "school"})
	await wait(0.4)
	t("app Escuela", w.ui.page == "phone")
	w.ui.close()
	Life.s.campus.on = false
	Life.s.erase("campus")
	t("partida vieja sin escuela no rompe", not Life.campus.enrolled())


## Version de escritorio (con --pc): mouse, clics, rueda de armas, mando y teclas en los botones.
func _pc() -> void:
	t("modo PC encendido", Pc.on)
	w.walker.place(Vector3(-206, 0.2, -190), 0.0)
	await wait(0.5)
	t("jugando, el mouse queda tomado", Pc.held)
	var y := w.cam.yaw
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(120, 0)
	Input.parse_input_event(m)
	await wait(0.1)
	t("mover el mouse gira la camara", absf(wrapf(w.cam.yaw - y, -PI, PI)) > 0.1)
	Arsenal.data().own["pistola"] = 30
	Arsenal.data().mag["pistola"] = 10
	w.arsenal.choose("pistola")
	w.arsenal.draw(true)
	await wait(0.5)
	_boton(MOUSE_BUTTON_RIGHT, true)
	await wait(0.1)
	t("clic derecho apunta", w.arsenal.aiming)
	var mag: int = w.arsenal.mag()
	_boton(MOUSE_BUTTON_LEFT, true)
	await wait(0.3)
	_boton(MOUSE_BUTTON_LEFT, false)
	_boton(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	t("clic izquierdo dispara", w.arsenal.mag() < mag)
	t("soltar deja de apuntar", not w.arsenal.aiming and not w.arsenal.trigger)
	var was := w.arsenal.cur()
	_boton(MOUSE_BUTTON_WHEEL_DOWN, true)
	await wait(0.1)
	t("la rueda cambia de arma", w.arsenal.cur() != was)
	w.arsenal.draw(false)
	_tecla(KEY_Q, true)
	await wait(0.1)
	t("Q abre la rueda de armas", w.ui.foot.wheel.visible)
	_tecla(KEY_Q, false)
	await wait(0.1)
	t("soltar Q la cierra y el tiempo vuelve", not w.ui.foot.wheel.visible and Engine.time_scale == 1.0)
	_tecla(KEY_P, true)
	_tecla(KEY_P, false)
	await wait(0.3)
	t("con el telefono abierto el mouse queda libre", w.ui.page == "phone" and not Pc.held)
	_tecla(KEY_ESCAPE, true)
	_tecla(KEY_ESCAPE, false)
	await wait(0.3)
	t("Esc lo cierra", w.ui.page == "" and Pc.held)
	_tecla(KEY_ESCAPE, true)
	_tecla(KEY_ESCAPE, false)
	await wait(0.3)
	t("Esc abre el menu", w.ui.page == "menu")
	w.ui.close()
	var got := [0]
	w.ui.choose("Prueba", "", [["Uno", func() -> void: got[0] = 1], ["Dos", func() -> void: got[0] = 2]])
	await wait(0.1)
	_tecla(KEY_2, true)
	_tecla(KEY_2, false)
	await wait(0.1)
	t("los numeros eligen en un dialogo", got[0] == 2 and not w.ui.blocked())
	w.ui.choose("Prueba", "", [["Uno", func() -> void: got[0] = 1]])
	_tecla(KEY_ESCAPE, true)
	_tecla(KEY_ESCAPE, false)
	await wait(0.2)
	t("Esc cierra un dialogo sin elegir", got[0] == 2 and not w.ui.blocked())
	_tecla(KEY_W, true)
	var p := w.focus()
	await wait(1.0)
	_tecla(KEY_W, false)
	t("W camina", w.focus().distance_to(p) > 0.8)
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_B
	j.pressed = true
	Input.parse_input_event(j)
	await wait(0.2)
	t("el mando agacha", w.walker.crouched)
	t("con el mando no se muestran teclas", Pc.key("Entrar", "E") == "Entrar")
	_tecla(KEY_C, true)
	_tecla(KEY_C, false)
	await wait(0.1)
	t("con el teclado si", Pc.key("Entrar", "E").contains("[E]") and not w.walker.crouched)


func _boton(b: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


func _tecla(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _finger(a: Vector2, b: Vector2, secs := 0.15) -> void:
	var xf := get_viewport().get_final_transform() * w.ui.root.get_canvas_transform()
	var send := func(e: InputEventMouse, p: Vector2) -> void:
		e.position = xf * p
		e.global_position = e.position
		Input.parse_input_event(e)
	var d := InputEventMouseButton.new()
	d.button_index = MOUSE_BUTTON_LEFT
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	d.pressed = true
	send.call(d, a)
	await get_tree().process_frame
	if a != b:
		var n := maxi(int(secs * 60.0), 3)
		for i in n:
			var m := InputEventMouseMotion.new()
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			send.call(m, a.lerp(b, (i + 1.0) / n))
			await get_tree().process_frame
	var u := InputEventMouseButton.new()
	u.button_index = MOUSE_BUTTON_LEFT
	send.call(u, b)
	await get_tree().process_frame
	await get_tree().process_frame


## AkaiPhone: abrir, desbloquear, pasar paginas, abrir, volver, recientes, centro de control, cerrar.
func _akai() -> void:
	Life.s.msgs.clear()
	Life.message("Prueba", "Hola")
	w.ui.open("phone")
	var p := AkaiPhone.current
	t("sube el telefono", p != null and AkaiPhone.view == "home")
	t("la primera vez enciende y queda bloqueado", is_instance_valid(p._logo) and is_instance_valid(p._lock))
	await wait(2.2)
	var c := p._rect.get_center()
	await _finger(c, c + Vector2(0, 40))
	t("un arrastre para abajo no desbloquea", is_instance_valid(p._lock))
	await wait(0.3)
	await _finger(c + Vector2(0, 100), c - Vector2(0, 150))
	t("deslizar para arriba desbloquea", not is_instance_valid(p._lock))
	await wait(0.5)
	t("dos paginas o mas", p._pages >= 2 and AkaiPhone.sheet == 0)
	await _finger(c + Vector2(120, 0), c - Vector2(120, 0))
	await wait(0.4)
	t("de costado cambia de pagina sin abrir nada", AkaiPhone.sheet == 1 and AkaiPhone.view == "home" and absf(p._strip.position.x + p.inner.size.x) < 1.0)
	await _finger(c - Vector2(120, 0), c + Vector2(120, 0))
	await wait(0.4)
	t("y vuelve", AkaiPhone.sheet == 0)
	var names := {}
	for i: PagesPhone.AppIcon in p.inner.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b is PagesPhone.AppIcon):
		names[i.id] = i
	t("estan todas las aplicaciones (%d)" % names.size(), names.size() == PagesPhone.APPS.size())
	var ic: Control = names["weather"]
	await _finger(ic.get_global_rect().get_center(), ic.get_global_rect().get_center())
	t("tocar un icono abre su aplicacion, acostado", AkaiPhone.view == "app" and w.ui.args.get("app", "") == "weather" and AkaiPhone.current._rect.size.x > (w.ui.root.size.y - 22.0) * 0.56)
	await wait(0.4)
	var r := AkaiPhone.current._rect
	await _finger(Vector2(r.position.x + 18, c.y), Vector2(r.position.x + 260, c.y))
	await wait(0.4)
	t("desde el borde vuelve", AkaiPhone.view == "home" and w.ui.args.get("app", "home") == "home")
	w.ui.open("phone", {"app": "missions"})
	await wait(0.4)
	r = AkaiPhone.current._rect
	await _finger(Vector2(r.get_center().x, r.end.y - 20), Vector2(r.get_center().x, r.end.y - 260), 0.12)
	await wait(0.4)
	t("la barra de abajo lleva al inicio", AkaiPhone.view == "home")
	p = AkaiPhone.current
	r = p._rect
	await _finger(Vector2(c.x, r.end.y - 20), Vector2(c.x, r.end.y - 20))
	t("en el inicio, la barra muestra las recientes", is_instance_valid(p._recent) and not AkaiPhone.recents.is_empty())
	var card: Control = p._recent.get_children().filter(func(q: Node) -> bool: return q.has_meta("app"))[0]
	var cc := card.get_global_rect().get_center()
	var had := AkaiPhone.recents.size()
	await _finger(cc, cc - Vector2(0, 130))
	t("se descarta para arriba", AkaiPhone.recents.size() == had - 1)
	await _finger(r.end - Vector2(60, 120), r.end - Vector2(60, 120))
	await wait(0.3)
	await _finger(Vector2(c.x, r.position.y + 26), Vector2(c.x, r.position.y + 330))
	await wait(0.4)
	t("desde arriba baja el centro de control", is_instance_valid(p._centre) and absf(p._centre.position.y) < 1.0)
	var fps: bool = SaveSystem.setting("show_fps")
	for b: Button in p._centre.find_children("*", "Button", true, false):
		if b.text.begins_with("Ver FPS"):
			await _finger(b.get_global_rect().get_center(), b.get_global_rect().get_center())
	t("los controles andan", SaveSystem.setting("show_fps") != fps)
	SaveSystem.set_setting("show_fps", fps)
	await _finger(Vector2(c.x, r.end.y - 80), Vector2(c.x, r.position.y + 100))
	await wait(0.4)
	t("y se guarda", not is_instance_valid(p._centre))
	for id: String in ["cars", "races", "pets", "calendar", "msgs", "help", "friends", "duo", "contacts", "missions", "story", "arms", "school", "os", "shop", "maps", "bank", "props", "jobs", "biz", "smart", "family"]:
		w.ui.open("phone", {})
		AkaiPhone.current.apps.launch(id)
		await get_tree().process_frame
		if w.ui.page == "" or id != "maps" and AkaiPhone.view != "app":
			t("abre " + id, false)
	t("las demas aplicaciones abren", true)
	w.ui.open("phone", {})
	await wait(0.4)
	await _finger(Vector2(80, 300), Vector2(80, 300))
	await wait(0.4)
	t("tocar afuera lo guarda", w.ui.page == "" and AkaiPhone.view == "" and w.ui.root.find_children("*", "AkaiPhone", false, false).is_empty())
	w.ui.open("phone", {"app": "home", "pc": true})
	t("la computadora sigue siendo un panel", AkaiPhone.view == "" and w.ui.page == "phone")
	w.ui.close()


## La academia en una librería comparte el mostrador y no exige una matrícula.
func _academia() -> void:
	Life.s.cash = 5000.0
	var k: String = Life.data.school.keys()[0]
	var antes := Life.skill_progress(k) + Life.skill(k)
	var inicio := Life.hour()
	var efectivo: float = Life.s.cash
	w.actions.run("academy", {"sede": "Librería"})
	for i in 4:
		if not await until(func() -> bool: return is_instance_valid(w.ui._dialog), 3.0):
			t("falta diálogo %d" % i, false)
			return
		var botones := w.ui._dialog.find_children("*", "Button", true, false)
		t("opciones del curso %d" % i, botones.size() > 1)
		(botones[0] as Button).pressed.emit()
		await get_tree().process_frame
	t("termina el curso", await until(func() -> bool: return not w.actions.busy, 3.0))
	t("cobra el curso una vez", is_equal_approx(efectivo - Life.s.cash, float(Life.data.school[k].price)))
	t("pasa una hora y media", absf(Life.hour() - inicio - 1.5) < 0.1)
	t("suma experiencia", Life.skill_progress(k) + Life.skill(k) > antes)
	t("sin matrícula", not Life.campus.enrolled())

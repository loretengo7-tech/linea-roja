class_name PagesCity
extends LifePages
## Banco, empleos, carreras, negocios, transporte, dialogos y menu de partida.


func atm(a: Dictionary) -> void:
	var b := ui.panel("Cajero automático", "Red Meridiano · 24 horas", 0.5)
	_cash(b, a)


func _cash(b: VBoxContainer, _a: Dictionary) -> void:
	ui.note(b, "Saldo en cuenta", UITheme.MUTED)
	b.add_child(UITheme.label(Life.money(Life.s.bank), 46, UITheme.TEXT, true))
	ui.note(b, "Efectivo encima: " + Life.money(Life.s.cash), UITheme.TEXT)
	ui.title(b, "Extraer")
	var o := []
	for v: float in [20.0, 50.0, 100.0, 500.0, 2000.0]:
		o.append([Life.money(v), act(func() -> void:
			if not Life.bank.withdraw(v):
				Life.notify("Saldo insuficiente", "", "bad"))])
	ui.buttons(b, o)
	ui.title(b, "Depositar")
	o = []
	for v: float in [20.0, 100.0, 500.0, INF]:
		o.append([Life.money(v) if v < INF else "Todo", act(func() -> void: Life.bank.deposit(minf(v, Life.s.cash)))])
	ui.buttons(b, o)


func bank(a: Dictionary) -> void:
	var tab: String = a.get("tab", "cash")
	var full: bool = a.get("full", false)
	var b := ui.panel("Banco Meridiano", "Sucursal" if full else "Banca móvil", 0.6)
	var t := [["cash", "Cuenta"], ["log", "Movimientos"], ["bills", "Facturas (%d)" % Life.s.bills.size()], ["loans", "Préstamos"], ["send", "Transferir"]]
	if not full:
		t[0] = ["log", "Movimientos"]
		t.remove_at(1)
		if tab == "cash":
			tab = "log"
	ui.tabs(b, t, tab, func(x: String) -> void: set_arg("tab", x))
	match tab:
		"cash": _cash(b, a)
		"log":
			ui.note(b, "Saldo " + Life.money(Life.s.bank), UITheme.TEXT, 28)
			for e: Dictionary in Life.s.log.slice(0, 40):
				ui.row(b, e.why, "%s · %s · %s" % [Life.date_text(int(float(e.at) / 1440.0)), Life.time_text(e.at), "banco" if e.acc == "bank" else "efectivo"], [], null, ("+" if e.v > 0 else "") + Life.money(e.v))
		"bills":
			if Life.s.bills.is_empty():
				ui.note(b, "Estás al día. Las facturas llegan una vez por semana.")
			else:
				ui.buttons(b, [["Pagar todo", act(func() -> void:
					for x: Dictionary in Life.s.bills.duplicate():
						if not Life.bank.pay_bill(x):
							break), true]])
			for e: Dictionary in Life.s.bills:
				ui.row(b, e.kind, "Vencida" if e.late else "Vence %s" % Life.date_text(int(e.due)), [["Pagar", act(func() -> void: Life.bank.pay_bill(e)), true]], null, Life.money(e.v))
		"loans":
			var lim := Life.bank.credit_limit()
			ui.note(b, "Límite disponible %s   ·   deuda %s" % [Life.money(lim), Life.money(Life.bank.debt())], UITheme.TEXT)
			var n: int = a.get("n", 20)
			ui.buttons(b, LifeBank.TERMS.map(func(x: int) -> Array: return ["%d cuotas" % x, func() -> void: set_arg("n", x), x == n]))
			for k: float in [0.25, 0.5, 1.0]:
				var v := snappedf(lim * k, 100.0)
				if v > 0.0:
					ui.row(b, "Pedir " + Life.money(v), "%d cuotas de %s, cada 3 días" % [n, Life.money(Life.bank.quote(v, n))], [["Pedir", act(func() -> void: Life.bank.take_loan(v, n)), true]])
			for l: Dictionary in Life.s.loans:
				ui.row(b, l.kind, "Cuota %d de %d · %s%s" % [int(l.paid) + 1, int(l.n), Life.money(l.quota), " · atrasada" if int(l.late) > 0 else ""], [["Pagar cuota", act(func() -> void: Life.bank.pay_quota(l))], ["Cancelar todo", act(func() -> void: Life.bank.pay_quota(l, true))]])
		"send":
			for id: int in world.net.friends:
				ui.row(b, world.net.friends[id].name, "Conectado a tu ciudad", [["Mandar dinero", func() -> void: ui.open("phone", {"app": "friends", "pay": id}), true]])
			for id: String in Life.data.npcs:
				if Life.social.rec(id).met:
					ui.row(b, Life.data.npcs[id].name, Life.social.stage(id), [["¥3.000", act(func() -> void: Life.bank.transfer(id, 20.0))], ["¥15.000", act(func() -> void: Life.bank.transfer(id, 100.0))]])
			ui.note(b, "Podés transferir a las personas que ya conociste.")


# ------------------------------------------------------------- trabajo

func jobs(a: Dictionary) -> void:
	var b := ui.panel("Empleos", "Tu puesto actual: %s" % (Life.work.info(Life.s.job.id).name if not Life.s.job.is_empty() else "ninguno"))
	if world.jobs.active():
		ui.row(b, "Turno en curso", world.jobs.text(), [["Abandonar", act(func() -> void: world.jobs.abort("Tu reputación en la empresa bajó."))]])
	for id: String in Life.data.jobs:
		var j: Dictionary = Life.data.jobs[id]
		if a.has("only") and id != a.only:
			continue
		var cur: bool = not Life.s.job.is_empty() and Life.s.job.id == id
		var pl := Life.events.job_place(id, world.focus())
		var miss := Life.work.missing(id)
		var bt := []
		if cur:
			if world.insides.at == pl.id or world.focus().distance_to(pl.out) < 12.0:
				bt.append(["Empezar turno", func() -> void:
					ui.close()
					world.jobs.begin(id), true])
			bt.append(["Renunciar", act(Life.work.quit)])
		else:
			bt.append(["Postularme", act(func() -> void:
				if Life.work.apply(id):
					world.set_target(j.company, pl.out)), true])
		bt.append(["Ir", func() -> void: go(j.company, pl.out)])
		var r: Dictionary = Life.s.jobs.get(id, {})
		ui.row(b, "%s · %s" % [j.name, j.company], "%s\n%s%s%s" % [j.desc, Life.work.hours(id), "   ·   " + Life.work.rank(id) + " · %d turnos" % int(r.shifts) if not r.is_empty() else "", "   ·   requiere " + miss if miss != "" else ""], bt, null, Life.money(Life.work.salary(id)))


func job_done(a: Dictionary) -> void:
	var r: Dictionary = a.r
	var b := ui.panel("Turno terminado", a.name, 0.45)
	b.add_child(UITheme.label("+" + Life.money(r.pay), 60, UITheme.GOOD, true))
	ui.bar(b, "Desempeño", float(r.score) * 100.0)
	ui.bar(b, "Experiencia", float(r.xp) / float(r.next) * 100.0)
	ui.note(b, ("¡Ascendiste al nivel %d!" if r.up else "Nivel %d") % int(r.level), UITheme.TEXT, 24)
	ui.note(b, "Pasó una hora y media. El sueldo está en tu cuenta.")


# ------------------------------------------------------------- carreras

const TYPES := {"street": "Callejera", "circuit": "Circuito", "time_trial": "Contrarreloj", "drift": "Derrape", "speed": "Velocidad", "mountain": "Montaña", "coastal": "Costera", "night": "Nocturna"}


func race(a: Dictionary) -> void:
	var id: String = a.id
	var r: Dictionary = Life.data.races[id]
	var pr := Life.events.prize(id)
	var b := ui.panel(r.name, "%s · %d vueltas · %d rivales" % [TYPES.get(r.type, r.type), int(r.laps), int(r.get("rivals", 0))], 0.5)
	if not Life.events.open(id):
		ui.note(b, "Se desbloquea con Competición nivel %d. Corré las fechas disponibles para subir." % int(r.rep), Color(1, 0.75, 0.3))
		return
	ui.note(b, "Premios: %s · %s · %s" % [Life.money(pr[0]), Life.money(pr[1]), Life.money(pr[2])], UITheme.TEXT, 24)
	if r.has("target"):
		ui.note(b, "Objetivo: %s" % (("%d puntos de derrape" % int(r.target)) if r.type == "drift" else "%d:%02d" % [int(r.target) / 60, int(r.target) % 60]))
	ui.note(b, "Inscripción %s. El desgaste, los golpes y el combustible quedan en tu auto." % Life.money(r.fee))
	if Life.s.cars.is_empty():
		ui.note(b, "Necesitás un vehículo propio para correr.", Color(1, 0.75, 0.3))
	for c: Dictionary in Life.s.cars:
		var u := str(int(c.uid))
		ui.row(b, Life.garage.title(c), "Estado %d %%   ·   tanque %d %%" % [int(Life.garage.condition(c) * 100.0), int(float(c.fuel) / float(Life.garage.spec(c.model).tank) * 100.0)], [["Correr", func() -> void: start_race(id, u), true, Life.garage.spec(c.model).get("work", false)]])
		if minf(float(c.engine), minf(float(c.tyres), float(c.brakes))) < 40.0:
			ui.note(b, "%s está muy gastado: con el motor, las cubiertas y los frenos así es difícil ganar. Pasá antes por un taller." % Life.garage.title(c), Color(1, 0.75, 0.3))


func start_race(id: String, uid: String) -> void:
	var from := world.focus()
	if from.distance_to(LifeEvents.RACE_AT[id]) > 60.0:
		go(Life.data.races[id].name, LifeEvents.RACE_AT[id])
		Life.notify("Andá a la largada", "La carrera empieza en el punto marcado.")
		return
	world.remember()
	if not Life.events.enter_race(id, uid):
		return
	var r: Dictionary = Life.data.races[id]
	var c := Life.garage.car(uid)
	var h := Life.hour()
	Game.race_config = {"mode": {"time_trial": "time_trial", "drift": "time_trial"}.get(r.type, "race"), "track": r.track, "car": c.model, "laps": int(r.laps), "difficulty": int(r.diff), "rivals": int(r.get("rivals", 0)),
		"time": "night" if r.get("time", "") == "night" or h < 6.0 or h > 20.0 else "sunset" if h > 18.0 or h < 7.5 else "day", "weather": {"rain": "rain", "storm": "rain", "drizzle": "rain", "fog": "fog", "cloudy": "cloudy", "wind": "cloudy", "snow": "cloudy"}.get(Life.weather(), "clear")}
	ui.close()
	Game.start_race()


# ------------------------------------------------------------- negocios

func business(a: Dictionary) -> void:
	if a.has("id"):
		_biz(a)
		return
	var b := ui.panel("Negocios", "Tus negocios trabajan todos los días, aunque no estés")
	for id: String in Life.data.businesses:
		var i: Dictionary = Life.data.businesses[id]
		var m := Life.business.mine(id)
		ui.row(b, i.name, "Caja: %s · insumos para %.1f días" % [Life.money(Life.business.rec(id).till), float(Life.business.rec(id).stock)] if m else "Ingreso base %s/día · %d empleados" % [Life.money(i.income), int(i.staff)], [["Administrar", func() -> void: set_arg("id", id), true] if m else ["Comprar", act(func() -> void: Life.business.buy(id))]], null, "" if m else Life.money(i.price))


func _biz(a: Dictionary) -> void:
	var id: String = a.id
	var i := Life.business.info(id)
	var r := Life.business.rec(id)
	var b := ui.panel(i.name, "Nivel %d · reputación %d" % [int(r.level), int(r.rep)], 0.55, func() -> void:
		ui.args.erase("id")
		ui.refresh())
	ui.row(b, "Caja", "Último día: " + Life.money(r.last), [["Retirar", act(func() -> void: Life.business.collect(id)), true]], null, Life.money(r.till))
	ui.row(b, "Insumos", "%.1f días de stock" % float(r.stock), [["7 días · " + Life.money(Life.business.supply_cost(id) * 7), act(func() -> void: Life.business.restock(id, 7))], ["30 días", act(func() -> void: Life.business.restock(id, 30))]])
	ui.row(b, "Personal: %d" % int(r.staff), "Sueldo %s por día. Ideal: %d" % [Life.money(Life.business.wage()), int(i.staff)], [["−", act(func() -> void: Life.business.hire(id, -1))], ["Contratar", act(func() -> void: Life.business.hire(id, 1))]])
	ui.row(b, "Precios: %d %%" % int(float(r.price) * 100.0), "Más caro, menos clientes", [["−", act(func() -> void: Life.business.set_price(id, float(r.price) - 0.05))], ["+", act(func() -> void: Life.business.set_price(id, float(r.price) + 0.05))]])
	ui.row(b, "Mejorar el local", "+22 % de demanda", [["Mejorar · " + Life.money(Life.business.upgrade_cost(id)), act(func() -> void: Life.business.upgrade(id)), false, int(r.level) >= 5]])
	ui.note(b, "Ganancia estimada por día: %s" % Life.money(Life.business.estimate(id)), UITheme.TEXT, 24)
	ui.buttons(b, [["Vender el negocio", func() -> void: ui.choose("¿Vender %s?" % i.name, "", [["Sí, vender", func() -> void:
		Life.business.sell(id)
		ui.args.erase("id")
		ui.refresh()]])]])


func cityhall(_a: Dictionary) -> void:
	var b := ui.panel("Municipalidad", "Trámites, impuestos y facturas")
	ui.row(b, "Pagar facturas pendientes", "%d en total" % Life.s.bills.size(), [["Ver", func() -> void: ui.open("bank", {"tab": "bills"}), true]])
	ui.row(b, "Habilitaciones comerciales", "Comprar y administrar negocios", [["Ver", func() -> void: ui.open("business", {})]])
	ui.row(b, "Registro de la propiedad", "", [["Ver", func() -> void: ui.open("realty", {"tab": "mine"})]])
	ui.note(b, "Reputación en la ciudad: %s (%d)" % [Life.rep_name(), int(Life.s.rep)], UITheme.TEXT, 24)


# ------------------------------------------------------------- transporte y viajes

func bus(a: Dictionary) -> void:
	var b := ui.panel("Línea Circular 7", "Boleto %s · %s" % [Life.money(Transit.LINE_FARE), "próximo en %d min" % Transit.next_bus(Life.s.minutes) if Transit.bus_running(Life.hour()) else "sin servicio hasta las 5:00"], 0.5)
	if not Transit.bus_running(Life.hour()):
		return
	var here: Dictionary = {}
	for s: Dictionary in Transit.STOPS:
		if s.id == a.stop:
			here = s
	for s: Dictionary in Transit.STOPS:
		if s.id == a.stop:
			continue
		var m: float = here.pos.distance_to(s.pos) / 420.0 * 2.0 + 4.0
		ui.row(b, s.name, "%d minutos de viaje" % int(m), [["Viajar", func() -> void:
			if Life.bank.pay(Transit.LINE_FARE, "Boleto de colectivo"):
				trip(s.pos + Vector3(0, 0.2, 0), m + Transit.next_bus(Life.s.minutes), s.name, "bus_door"), true]])


## Tren, taxi o auto entre la ciudad y los barrios de Tokio, y shinkansen o autopista nacional al resto de Japon.
func travel(a: Dictionary) -> void:
	var b := ui.panel("Estación", "Trenes a toda hora. En auto o a pie se llega de verdad: todo el país está unido por rutas; marcá el lugar en el mapa y seguí el GPS.", 0.62)
	var tab: String = a.get("tab", "cerca")
	ui.tabs(b, [["cerca", "Tokio y la bahía"], ["ciudad", "Ciudades de Japón"], ["pueblo", "Pueblos y rincones"]], tab, func(k: String) -> void: set_arg("tab", k))
	if tab != "cerca":
		ui.note(b, "En shinkansen: unos segundos de campo con el Fuji en la ventanilla. Autopista: llegás enseguida con tu auto, pagando el peaje. Y si querés el viaje entero, salí manejando.")
		for id: String in ShibuyaPlan.far_ids():
			var w: Dictionary = ShibuyaPlan.infos[id]
			var grupo: String = {"kioto": "ciudad", "kanazawa": "ciudad", "yotsuya": "pueblo"}.get(id, w.clase)
			if grupo != tab or id == world.zone:
				continue
			ui.row(b, "%s  %s" % [w.name, w.jp], w.sub, [["Shinkansen · %s" % Life.money(TrainRide.fare(world.zone, id)), func() -> void: world.ride.train.buy(id), true],
				["Autopista · %s" % Life.money(Life.yen(2400.0) + TrainRide.fare(world.zone, id) * 0.4), func() -> void: world.drive_to(id)]])
		return
	var lejos := ShibuyaPlan.is_far(world.zone)
	var to: Array = []
	if world.zone != "":
		to.append(["", "Ciudad Neón", "Núcleo, la costa, las sierras y el aeropuerto", Transit.TRAIN + Vector3.UP * 0.1])
	for id: String in ShibuyaPlan.WARDS:
		if id != world.zone:
			to.append([id, ShibuyaPlan.WARDS[id].name, ShibuyaPlan.WARDS[id].sub, ShibuyaPlan.arrival(id)])
	for e: Array in to:
		var name_: String = "%s%s" % [e[1], "  " + ShibuyaPlan.WARDS[e[0]].jp if e[0] != "" else ""]
		if lejos:
			ui.row(b, name_, e[2], [["Shinkansen · %s" % Life.money(TrainRide.fare(world.zone, e[0])), func() -> void: world.ride.train.buy(e[0]), true],
				["Autopista · %s" % Life.money(Life.yen(2400.0) + TrainRide.fare(world.zone, e[0]) * 0.4), func() -> void: world.drive_to(e[0])]])
			continue
		var min_: float = Transit.TRAIN_MIN if world.zone == "" or e[0] == "" else 9.0
		var cost: float = TrainRide.fare(world.zone, e[0])
		ui.row(b, name_, e[2], [["Tren · %s" % Life.money(cost), func() -> void: world.ride.train.buy(e[0]), true], ["Directo", func() -> void:
			if world.fleet.driving or world.jobs.active():
				Life.notify("Ahora no podés tomar el tren", "Bajá del vehículo o terminá el turno.", "warn")
			elif Life.bank.pay(cost, "Tren a " + e[1]):
				trip(e[3], min_, e[1], "bus_door")], ["Taxi · %s" % Life.money(fare(e[3])), func() -> void: taxi({"name": e[1], "pos": e[3]})], ["Ir en auto", func() -> void:
			ui.close()
			world.set_target(e[1], e[3])]])


## Album de cartas: abrir sobres y ver la coleccion.
func cards(a: Dictionary) -> void:
	var al := ShibActs.album()
	var b := ui.panel("Cartas Akai", "%d de %d cartas distintas" % [al.size(), ShibActs.CARDS.size()], 0.56)
	ui.buttons(b, [["Abrir un sobre (¥750)", func() -> void:
		if Life.bank.pay(5.0, "Sobre de cartas"):
			AudioManager.ui("shutter", -8.0)
			ui.args["new"] = ShibActs.open_pack()
			if al.size() == ShibActs.CARDS.size() and not Life.s.get("album_full", false):
				Life.s["album_full"] = true
				Life.bank.earn(2500.0, "Álbum completo")
				Life.notify("¡Álbum completo!", "El local te premia con ¥375.000.", "good")
			ui.refresh()], ["Vender repetidas", func() -> void:
		var v := 0.0
		for k: String in al:
			v += (int(al[k]) - 1) * [0.4, 2.0, 9.0, 60.0][ShibActs.CARDS[int(k)][1]]
			al[k] = 1
		if v > 0.0:
			Life.bank.earn(v, "Cartas repetidas")
			Life.notify("Vendiste las repetidas", Life.money(v), "good")
		ui.refresh()]])
	var fresh: Array = a.get("new", [])
	if not fresh.is_empty():
		ui.title(b, "En este sobre")
		_card_row(b, fresh, al, true)
	ui.title(b, "Tu álbum")
	_card_row(b, range(ShibActs.CARDS.size()), al, false)


func _card_row(b: VBoxContainer, l: Array, al: Dictionary, all: bool) -> void:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 12)
	f.add_theme_constant_override("v_separation", 12)
	b.add_child(f)
	for i: int in l:
		var c: Array = ShibActs.CARDS[i]
		var have := all or al.has(str(i))
		var p := Control.new()
		p.custom_minimum_size = Vector2(118, 164)
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		p.draw.connect(CardArt.paint.bind(p, i, c, have, int(al.get(str(i), 0))))
		f.add_child(p)


func trip(p: Vector3, minutes: float, name_: String, snd: String) -> void:
	ui.close()
	AudioManager.ui(snd, -4.0)
	await ui.fade(func() -> void:
		world.teleport(p)
		Life.advance(minutes)
		world.sky.snap(Life.hour(), Life.weather())
		Life.deed.emit("transit", {}), 0.8, p, "Viajando a %s…" % name_)
	Life.notify("Llegaste a " + name_, Life.time_text())


const PIEZAS := [["Habitación estándar", 60.0, 7.0], ["Suite", 180.0, 12.0], ["Suite presidencial", 650.0, 16.0]]      ## nombre, precio por noche, descanso


func hotel(a: Dictionary) -> void:
	var b := ui.panel(a.name, "Habitaciones por noche", 0.5)
	var r := reserva()
	if r.get("n", "") == a.name:
		var e: Array = PIEZAS[int(r.k)]
		var ya := Life.day() >= int(r.desde)
		ui.row(b, "Tu reserva · " + e[0], ("Código %s · hasta el %s a las 11:00" % [r.cod, Life.date_text(int(r.desde) + int(r.noches))]) if ya else "Empieza el " + Life.date_text(int(r.desde)),
			[["Usar la habitación", func() -> void: _dormir(e), true]] if ya else [], null, "Pagada")
	for e: Array in PIEZAS:
		ui.row(b, e[0], "8 horas de sueño, ducha y desayuno", [["Reservar", func() -> void:
			if world.walker.mode == Walker.Mode.FOOT and Life.bank.pay(e[1], "Hotel: " + e[0]):
				_dormir(e), true]], null, Life.money(e[1]))


func _dormir(e: Array) -> void:
	if world.walker.mode != Walker.Mode.FOOT:
		return
	ui.close()
	var w := world.walker
	var back := w.global_position
	w.pose("sit", back, w.facing)
	world.net.share.rest(8.0, e[2], back, func() -> void:
		Life.needs.shower()
		Life.needs.add("hunger", 30.0)
		Life.needs.add("thirst", 30.0))


## Reserva de hotel vigente, o vacia. Vence a las 11 del dia de salida.
static func reserva() -> Dictionary:
	var r: Dictionary = Life.s.get("hotel", {})
	if not r.is_empty() and Life.s.minutes >= (int(r.desde) + int(r.noches)) * 1440.0 + 660.0:
		Life.s.erase("hotel")
		return {}
	return r


## Precio reservando antes: diez por ciento menos que en el mostrador.
static func tarifa(k: int, noches: int) -> float: return roundf(float(PIEZAS[k][1]) * noches * 0.9)


## Cobra y guarda la reserva. Un segundo toque no vuelve a cobrar: ya hay una vigente.
static func reservar(n: String, k: int, desde: int, noches: int) -> bool:
	if not reserva().is_empty() or desde < Life.day() or noches < 1:
		return false
	var x := tarifa(k, noches)
	if not Life.bank.pay(x, "Reserva: %s, %d %s" % [n, noches, "noche" if noches == 1 else "noches"]):
		return false
	Life.s["hotel"] = {"n": n, "k": k, "desde": desde, "noches": noches, "total": x, "cod": "AY%04d" % (absi(hash([n, desde, k, Life.s.minutes])) % 10000)}
	return true


## Sin costo hasta las 18 del dia de llegada; despues no se devuelve.
static func cancela() -> float:
	var r := reserva()
	if r.is_empty():
		return 0.0
	var vuelve: float = r.total if Life.s.minutes < int(r.desde) * 1440.0 + 1080.0 else 0.0
	Life.s.erase("hotel")
	if vuelve > 0.0:
		Life.bank.earn(vuelve, "Devolución: " + r.n)
	return vuelve


const CITIES := [["Puerto Bruma", "Niebla, cafés y librerías junto al río.", 220, {"stress": -45.0, "comfort": 20.0}, "business"], ["Sierra Alta", "Tres días de montaña y senderos.", 340, {"stress": -55.0, "health": 25.0}, "fitness"], ["Bahía Dorada", "Playas, música y mar tibio.", 520, {"stress": -70.0, "energy": 30.0}, "style"], ["Metrópolis Kaze", "Autos preparados y tecnología.", 780, {"stress": -40.0}, "mechanics"], ["Valle Sommelier", "Viñedos y escuela de cocina.", 460, {"stress": -50.0, "hunger": 40.0}, "cooking"]]


## Mostrador de Akai Yoru Air: a que aeropuerto se vuela.
func vuelos(a: Dictionary) -> void:
	_vuelos(ui.panel("赤い夜航空 · Akai Yoru Air", "Vuelos dentro de Japón. El viaje es de verdad: se ve todo el país desde la ventanilla."), String(a.get("a", "")))


## Elegir la salida y el asiento antes de pagar. Los vendidos llevan una cruz y no se pueden tocar.
func butacas(a: Dictionary) -> void:
	var de: String = a.de
	var id: String = a.a
	var sale: float = a.get("sale", 0.0)
	var fila: int = a.get("fila", -1)
	var lado: float = a.get("lado", -1.0)
	var col: int = a.get("col", 0)
	var hay := AirRide.salidas(de, id, Life.s.minutes)
	if sale <= 0.0: sale = hay[0]
	var otra := func(t: float, f: int, l: float, c: int) -> void: ui.open("butacas", {"de": de, "a": id, "sale": t, "fila": f, "lado": l, "col": c})
	var b := ui.panel("%s → %s" % [AirRide.nombre(de), AirRide.nombre(id)], "Elegí la salida y el asiento. La venta cierra 30 minutos antes.", 0.6)
	ui.buttons(b, hay.map(func(t: float) -> Array: return [("Mañana " if int(t / 1440.0) > Life.day() else "") + Life.time_text(t), func() -> void: otra.call(t, -1, -1.0, 0), t == sale]))
	var libre := func(f: int, l: float, c: int) -> bool: return not AirRide.ocupado(de, id, sale, f, c if l < 0.0 else 5 - c)
	if fila < 0:      # la primera ventanilla libre, cerca del ala
		for f: int in [6, 7, 5, 8, 4, 9, 10, 11]:
			for l: float in [-1.0, 1.0]:
				if fila < 0 and libre.call(f, l, 0):
					fila = f
					lado = l
	fila = maxi(fila, 6)
	var g := GridContainer.new()
	g.columns = 8
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for t: String in ["", "A", "B", "C", "", "D", "E", "F"]:
		var e := UITheme.label(t, 20, UITheme.MUTED)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(e)
	for f in range(AirRide.FILAS[0], AirRide.FILAS[1] + 1):
		g.add_child(UITheme.label("%d" % (f + 1), 20, UITheme.MUTED))
		for k in 6:
			var l := -1.0 if k < 3 else 1.0
			var c := k if k < 3 else 5 - k
			if k == 3: g.add_child(UITheme.label("ala" if f in [6, 7, 8] else "  ", 14, UITheme.MUTED))
			var q := Chip.make("×" if not libre.call(f, l, c) else "●" if f == fila and l == lado and c == col else "○", f == fila and l == lado and c == col, otra.bind(sale, f, l, c), 0)
			q.disabled = not libre.call(f, l, c)
			q.modulate.a = 0.35 if q.disabled else 1.0
			q.mouse_filter = Control.MOUSE_FILTER_PASS
			q.tooltip_text = "Fila %d, asiento %s" % [f + 1, AirRide.letra_de(l, c)]
			g.add_child(q)
	b.add_child(g)
	ui.note(b, "Asiento %d%s, %s%s." % [fila + 1, AirRide.letra_de(lado, col), ["ventanilla", "del medio", "pasillo"][col], ", sobre el ala" if fila in [6, 7, 8] else ""], UITheme.TEXT, 24)
	var x := AirRide.falta(de, id)
	ui.buttons(b, [["Pagar " + Life.money(maxf(x, 0.0)) + " y confirmar", func() -> void: world.ride.air.buy(de, id, sale, fila, lado, col), true], ["Volver", func() -> void: ui.open("vuelos" if de != "" else "airport", {"a": de}), false]])


func _vuelos(b: VBoxContainer, de: String) -> void:
	var v := AirRide.pasaje()
	if not v.is_empty():
		ui.note(b, "Ya tenés un pasaje sin usar: %s a %s. No vence. Si lo cambiás por otro, pagás o te devuelven solo la diferencia." % [AirRide.nombre(v.from), AirRide.nombre(v.to)])
	for id: String in ([""] if de != "" else []) + Aeropuerto.lista().map(func(s: Dictionary) -> String: return s.id):
		if id == de and id != "":
			continue
		var s := Aeropuerto.de(id)
		var x := AirRide.falta(de, id)
		var mio: bool = not v.is_empty() and v.from == de and v.to == id
		var que := "Volar · " + Life.money(x)
		if mio: que = "Volar" if de == "" else "Pasaje comprado"
		elif not v.is_empty(): que = "Cambiar" if is_zero_approx(x) else "Cambiar · pagás " + Life.money(x) if x > 0.0 else "Cambiar · te devuelven " + Life.money(-x)
		ui.row(b, AirRide.nombre(id) + ("  " + String(s.jp) if id != "" else "  ネオン空港"), String(s.get("t", "El aeropuerto de la isla.")), [[que, func() -> void:
			if mio and de == "": world.ride.air.buy(de, id)
			else: ui.open("butacas", {"de": de, "a": id}), true, mio and de != ""]])


func airport(_a: Dictionary) -> void:
	var b := ui.panel("Aeropuerto Internacional Neón", "Vuelos a todo Japón y escapadas de dos días")
	_vuelos(b, "")
	ui.note(b, "Escapadas de dos días a otras ciudades, ida y vuelta:")
	for c: Array in CITIES:
		ui.row(b, c[0], "%s Mejora %s." % [c[1], Life.data.skills[c[4]]], [["Volar", func() -> void:
			if Life.bank.pay(float(c[2]), "Vuelo a " + c[0]):
				ui.close()
				await ui.fade(func() -> void:
					Life.advance(2880.0, "trip")
					for k: String in c[3]:
						Life.needs.add(k, c[3][k])
					for k: String in ["hunger", "thirst", "energy", "sleep", "hygiene"]:
						if Life.needs.v(k) < 60.0:
							Life.needs.add(k, 60.0 - Life.needs.v(k))
					Life.gain(c[4], 45.0)
					world.sky.snap(Life.hour(), Life.weather())
					Life.stat("trips")
					Life.deed.emit("transit", {}), 1.6)
				Life.notify("De vuelta en Ciudad Neón", "Volviste de %s." % c[0], "good"), true]], null, Life.money(float(c[2])))
	_craft(b, "heli")


func marina(_a: Dictionary) -> void:
	var b := ui.panel("Marina Coral", "Alquiler y venta de embarcaciones")
	_craft(b, "boat")


func _craft(b: VBoxContainer, kind: String) -> void:
	for id: String in CraftWorld.RIGS:
		var r: Dictionary = CraftWorld.RIGS[id]
		if r.kind != kind:
			continue
		var bt := [["Ubicar", func() -> void: go(r.name, world.craft.rigs[id].global_position)]]
		if not world.craft.owned(id):
			if not world.craft.allowed(id):
				bt.append(["Alquilar hoy · " + Life.money(r.rent), act(func() -> void: world.craft.rent(id)), true])
			bt.append(["Comprar", act(func() -> void: world.craft.buy(id))])
		ui.row(b, r.name, "Tuyo" if world.craft.owned(id) else "Alquilado por hoy" if world.craft.allowed(id) else "", bt, ui.icons.rect("craft", r.model, 90), "" if world.craft.owned(id) else Life.money(r.price))


# ------------------------------------------------------------- dialogo

func talk(a: Dictionary) -> void:
	var npc: String = a.npc
	var h: Human = a.node
	if not is_instance_valid(h):
		ui.close()
		return
	var known := npc != ""
	if not a.has("say"):
		if known:
			a["say"] = Life.social.greeting(npc)
		else:
			a["say"] = Life.data.dialogue.street.pick_random() if Life.s.rep < 36.0 or randf() < 0.5 else ["¡Vos sos %s! Te vi correr." % Life.s.name, "¿Me firmás algo? Mi hija te sigue.", "Dicen que tenés la casa más linda de la ciudad."].pick_random()
		h.play("talk")
		AudioManager.at(world, "voice_%s" % h.look.sex, h.global_position, -8.0, randf_range(0.9, 1.1))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.94), 8, 0, UITheme.LINE, Vector2(28, 18)))
	var m := UITheme.safe_margins(ui.root)
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = m.x + 60
	p.offset_right = -m.z - 60
	p.offset_bottom = -m.w - 6
	ui._screen.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UITheme.label("%s  ·  %s" % [Life.data.npcs[npc].name, Life.social.stage(npc)] if known else "Vecin@", 26, UITheme.ACCENT, true))
	ui.note(v, a.say, UITheme.TEXT, 25)
	var o := []
	var say := func(t: String) -> void:
		ui.args["say"] = t
		h.play("talk2" if randf() < 0.5 else "talk")
		AudioManager.at(world, "voice_%s" % h.look.sex, h.global_position, -8.0, randf_range(0.9, 1.1))
		ui.refresh()
	if known:
		for i: int in Life.social.topics(npc):
			o.append([Life.data.dialogue.topics[i].q, func() -> void: say.call(Life.social.talk(npc, i))])
		for g: String in Life.data.items:
			if Life.data.items[g].has("gift") and Life.bag.count("player", g) > 0:
				o.append(["Regalar " + Life.data.items[g].name.to_lower(), func() -> void: say.call(Life.social.gift(npc, g))])
	else:
		o.append(["¿Cómo va?", func() -> void:
			Life.needs.add("stress", -2.0)
			say.call(Life.data.dialogue.street.pick_random())])
		o.append(["¿Dónde se come bien?", func() -> void:
			var q := CityPlan.nearest_venue(world.focus(), ["restaurant", "fastfood", "cafe"].pick_random())
			world.set_target(q.name, q.out)
			say.call("Probá en %s. Te lo marco en el mapa." % q.name)])
		o.append(["¿Sabés de algún trabajo?", func() -> void:
			var j: String = Life.data.jobs.keys().pick_random()
			say.call("En %s buscan gente. Pagan %s." % [Life.data.jobs[j].company, Life.money(Life.work.salary(j))])])
	o.append(["Chau", func() -> void:
		if a.node.has_meta("walk"):
			pass
		ui.close(), true])
	ui.buttons(v, o)


# ------------------------------------------------------------- mapa y menu

## Que significa cada icono del mapa.
func _legend(m: Vector4) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.06, 0.08, 0.93), 10, 0, Color.WHITE, Vector2(16, 12)))
	p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	p.offset_left = m.x
	p.offset_top = m.y + 70
	p.offset_bottom = -m.w - 56
	ui._screen.add_child(p)
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(s)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 2)
	s.add_child(g)
	for e: Array in CityMap.OWN.values() + [CityMap.VER] + CityMap.POI.values():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		g.add_child(h)
		var t := TextureRect.new()
		t.texture = CityMap.icon(e[0])
		t.modulate = Color(e[1])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(34, 34)
		h.add_child(t)
		h.add_child(UITheme.label(e[2], 21))


func map(a: Dictionary) -> void:
	var m := UITheme.safe_margins(ui.root)
	var bg := ColorRect.new()
	bg.color = Color("14171c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui._screen.add_child(bg)
	var c := CityMap.new()
	c.mini = false
	c.world = world
	c.filter = a.get("filter", "")
	c.scale_px = a.get("zoom", 0.62)
	var p := world.focus()
	c.center = a.get("center", Vector2(p.x, p.z))
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui._screen.add_child(c)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = m.x
	top.offset_right = -m.z
	top.offset_top = m.y
	top.add_theme_constant_override("separation", 8)
	ui._screen.add_child(top)
	var s := ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.custom_minimum_size.y = 56
	top.add_child(s)
	var h := HBoxContainer.new()
	s.add_child(h)
	var filters := [["", "Todo"], ["school", "Escuelas"], ["visita", "Para visitar"], ["koban", "Comisarías"], ["restaurant", "Restaurantes"], ["ramen", "Ramen"], ["sushi", "Sushi"], ["izakaya", "Izakayas"], ["cafe", "Cafés"], ["dulces", "Dulces"], ["supermarket", "Súper"], ["convenience", "Konbini"], ["anime", "Animé"], ["arcade", "Arcades"], ["karaoke", "Karaoke"], ["cine", "Cines"], ["clothes", "Ropa"], ["zakka", "Variedades"], ["discos", "Discos"], ["libros", "Libros"], ["electronics", "Electrónica"], ["mall", "Centros comerciales"], ["furniture", "Muebles"], ["petshop", "Mascotas"], ["gas", "Nafta"], ["workshop", "Talleres"], ["used_cars", "Usados"], ["dealer_new", "Autos 0 km"], ["bank", "Bancos"], ["hotel", "Hoteles"], ["sento", "Baños"], ["hospital", "Hospital"], ["jobcenter", "Empleo"], ["realty", "Inmobiliaria"], ["forsale", "Casas"], ["race", "Carreras"], ["bus", "Colectivos y trenes"]]
	for e: Array in filters:
		var q := Chip.make(e[1], c.filter == e[0], func() -> void:
			ui.args["zoom"] = c.scale_px
			ui.args["center"] = c.center
			set_arg("filter", e[0]), 0)
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		if e[0] != "":
			q.icon = CityMap.icon(CityMap.POI[e[0]][0] if CityMap.POI.has(e[0]) else ("torii" if e[0] == "visita" else CityMap.OWN["stop" if e[0] == "bus" else e[0]][0]))
			q.add_theme_constant_override("icon_max_width", 28)
		h.add_child(q)
	for e: Array in [["−", func() -> void: c.zoom(0.75)], ["+", func() -> void: c.zoom(1.33)], ["Yo", func() -> void: c.center = Vector2(world.focus().x, world.focus().z)], ["Referencias", Callable()], ["Cerrar", ui.close]]:
		if e[0] == "Referencias":
			top.add_child(Chip.make(e[0], a.get("legend", false), func() -> void:
				ui.args["zoom"] = c.scale_px
				ui.args["center"] = c.center
				set_arg("legend", not a.get("legend", false)), 0))
			continue
		top.add_child(Chip.make(e[0], e[0] == "Cerrar", e[1], 0))
	var tira := ScrollContainer.new()      # son muchos lugares: la fila se desliza
	tira.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tira.offset_left = m.x
	tira.offset_right = -m.x
	tira.offset_top = m.y + 64
	tira.offset_bottom = m.y + 64 + 62
	tira.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tira.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	ui._screen.add_child(tira)
	var jump := HBoxContainer.new()
	jump.add_theme_constant_override("separation", 8)
	tira.add_child(jump)
	jump.add_child(Chip.make("Todo Japón", true, c.ver_todo, 0))
	for e: Array in CityMap.jumps():
		jump.add_child(Chip.make(e[0], false, func() -> void:
			c.center = e[1]
			c.scale_px = maxf(c.scale_px, 0.5), 0))
	var foot := UITheme.label("Tocá un lugar para marcar el destino.", 24)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = m.x + 8
	foot.offset_top = -m.w - 40
	foot.add_theme_constant_override("outline_size", 8)
	foot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	ui._screen.add_child(foot)
	if not world.target.is_empty():
		foot.text = "Destino: " + world.target.name
	if a.get("legend", false):
		_legend(m)
	var bt := HBoxContainer.new()
	bt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bt.offset_right = -m.z
	bt.offset_bottom = -m.w - 4
	ui._screen.add_child(bt)
	bt.add_child(UITheme.button("Quitar destino", func() -> void:
		world.clear_target()
		foot.text = "Tocá un lugar para marcar el destino."))
	bt.add_child(UITheme.button("Taxi hasta el destino", func() -> void: taxi(world.target)))
	bt.add_child(UITheme.button("Trenes", func() -> void: ui.open("travel", {})))
	c.picked.connect(func(n: String, at: Vector3) -> void:
		world.set_target(n, at)
		AudioManager.ui("ui_tap", -6.0)
		foot.text = "Destino: %s  ·  %s  ·  taxi %s" % [n, "%.1f km" % (StreetGraph.length(world.find_route(world.focus(), at)) / 1000.0), Life.money(fare(at))])


func fare(p: Vector3) -> float:
	var l := StreetGraph.length(world.find_route(world.focus(), p))
	return snappedf(4.0 + minf(l, 1500.0) / 100.0 * 1.6 + maxf(l - 1500.0, 0.0) / 100.0 * 0.9, 0.5)


func taxi(t: Dictionary) -> void:
	if t.is_empty():
		Life.notify("Elegí un destino en el mapa", "", "warn")
		return
	if world.fleet.driving or world.jobs.active():
		Life.notify("Ahora no podés tomar un taxi", "Bajá del vehículo o terminá el turno.", "warn")
		return
	var p: Vector3 = t.pos
	if ViaPlan.isle_has(p):
		p = ViaTown.STOP if ViaPlan.in_town(p) else ViaIsle.STOP
	elif ShibuyaPlan.here(p):
		p.y = ShibuyaPlan.height(p.x, p.z)
	elif not CityPlan.in_city(p) and p.z > 400.0:
		p = CityPlan.landmarks["Muelle"] + Vector3(0, 0.2, -30)
	var f := fare(p)
	if world.heat.stars > 0:
		Life.notify("Ningún chofer te quiere llevar", "Primero perdé a la policía.", "warn")
		return
	ui.choose("RadioTaxi Neón", "Viaje a %s: %s." % [t.name, Life.money(f)], [["Que me pase a buscar", func() -> void:
		if world.insides.is_flat():
			Life.notify("El taxi pasa por la calle", "Bajá a la vereda y pedilo de nuevo.", "warn")
			return
		ui.close()
		if not world.ride.call_taxi(_side(p), t.name, f):
			Life.notify("Por acá no pasa ningún taxi", "Acercate a una calle.", "warn")], ["Ir directo", func() -> void:
		if Life.bank.pay(f, "Taxi"):
			trip(_side(p), 3.0 + f * 0.6, t.name, "car_door")]])


## Punto de vereda junto al destino.
func _side(p: Vector3) -> Vector3:
	if ViaPlan.isle_has(p):
		return p
	if ShibuyaPlan.here(p):
		var g := ShibGraph.of(ShibuyaPlan.of(p))
		return p + Vector3.UP * 0.2 if ShibuyaPlan.surface(p) != "asphalt" else g.spot(g.nearest_ped(p)) + Vector3.UP * 0.2
	if CityPlan.in_city(p) and world.surface_at(p) == "asphalt":
		var c := CityPlan.center(CityPlan.block_at(p))
		p += (c - p).normalized() * 12.0
	p.y = (Terrain.height(p.x, p.z) if not CityPlan.in_city(p) else 0.0) + 0.35
	return p


func menu(_a: Dictionary) -> void:
	var b := ui.panel("Akai Yoru", "%s · %s · %s" % [Life.full_name(), Life.date_text(), "Modo libre" if Life.free_mode() else "Modo vida"], 0.5)
	for e: Array in [["Continuar", ui.close], ["Personaje y estadísticas", func() -> void: ui.open("stats", {})], ["Inventario", func() -> void: ui.open("inventory", {})], ["Propiedades", func() -> void: ui.open("realty", {"tab": "mine"})], ["Vehículos", func() -> void: ui.open("phone", {"app": "cars"})], ["Trabajos", func() -> void: ui.open("jobs", {})], ["Mapa", func() -> void: ui.open("map", {})]] + ([["Decorar esta casa", ui.decorate]] if Life.estate.has_key(world.insides.at) else []) + ([["Modo libre: herramientas", func() -> void: ui.open("sandbox", {})]] if Life.free_mode() else []) + [["Ajustes", func() -> void: ui.open("settings", {})], ["Guardar", func() -> void:
		world.remember()
		Life.notify("Partida guardada" if Life.save_game() else "No se pudo guardar", "", "good")], ["Guardar y salir al menú", func() -> void:
		world.jobs.abort("")
		world.remember()
		Life.save_game()
		Life.running = false
		ui.close()
		Game.go_menu()]]:
		var q := UITheme.button(e[0], e[1], e[0] == "Continuar")
		q.alignment = HORIZONTAL_ALIGNMENT_LEFT
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		b.add_child(q)


func settings(_a: Dictionary) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.98), 0, 0, UITheme.LINE, Vector2.ZERO))
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui._screen.add_child(p)
	var s := SettingsPanel.new()
	p.add_child(s)
	s.build(func() -> void: ui.open("menu", {}))


func stats(_a: Dictionary) -> void:
	var b := ui.panel(Life.full_name(), "Reputación: %s" % Life.rep_name())
	if Life.needs.on():
		for k: String in LifeNeeds.NAMES:
			ui.bar(b, LifeNeeds.NAMES[k], Life.needs.v(k))
	ui.title(b, "Habilidades")
	for k: String in Life.data.skills:
		ui.bar(b, "%s  %d" % [Life.data.skills[k], Life.skill(k)], Life.skill_progress(k) * 100.0, UITheme.ACCENT)
	ui.title(b, "Misiones")
	var cur := Life.missions.current()
	for m: Dictionary in ([cur] if not cur.is_empty() else []) + Life.missions.side():
		var sigue: bool = m.id == Life.missions.tracked().get("id", "")
		ui.row(b, m.name, m.text, [["Siguiendo" if sigue else "Marcar", func() -> void: ui.track(m), not sigue]], null, "%d/%d" % [Life.missions.count(m), int(m.count)])
	ui.title(b, "Historial")
	for e: Array in [["earned", "Ganado"], ["spent", "Gastado"], ["shifts", "Turnos trabajados"], ["races", "Carreras"], ["race_wins", "Victorias"], ["crashes", "Choques"], ["trips", "Viajes"]]:
		var v := float(Life.s.stats.get(e[0], 0.0))
		ui.row(b, e[1], "", [], null, Life.money(v) if e[0] in ["earned", "spent"] else str(int(v)))


func sandbox(_a: Dictionary) -> void:
	var b := ui.panel("Modo libre", "Todo disponible")
	ui.title(b, "Hora")
	var hs := []
	for h: int in [6, 9, 12, 16, 19, 21, 0]:
		hs.append(["%02d:00" % h, act(func() -> void:
			Life.s.minutes = Life.day() * 1440.0 + h * 60.0 + 0.5
			world.sky.snap(Life.hour(), Life.weather())
			world.insides.on_hour())])
	ui.buttons(b, hs)
	ui.title(b, "Clima")
	var ws := [["Automático", act(func() -> void: Life.s.weather = ""), Life.s.weather == ""]]
	for k: String in LifeUI.WEATHER_NAMES:
		ws.append([LifeUI.WEATHER_NAMES[k], act(func() -> void:
			Life.s.weather = k
			Life.tifon_ya = false), Life.s.weather == k and not Life.tifon_ya])
	ws.append(["Tifón", act(func() -> void:
		Life.s.weather = "storm"
		Life.tifon_ya = true), Life.s.weather == "storm" and Life.tifon_ya])
	ui.buttons(b, ws)
	ui.buttons(b, [["Necesidades: " + ("activadas" if Life.s.needs_on else "apagadas"), act(func() -> void: Life.s.needs_on = not Life.s.needs_on), Life.s.needs_on]])
	ui.title(b, "Crear vehículo")
	var cs := []
	for m: String in Life.data.vehicles:
		if m != "_fuel":
			cs.append([VehicleRegistry.config(m).display_name, func() -> void:
				var c := Life.garage.spawn_free(m)
				ui.close()
				world.fleet.bring(str(int(c.uid)), 0.0, "")])
	ui.buttons(b, cs)
	ui.title(b, "Ir a una propiedad (queda a tu nombre)")
	var ps := []
	for id: String in CityPlan.properties:
		var i: Dictionary = CityPlan.properties[id]
		if i.template in ["penthouse", "mansion", "beach_house", "cabin", "modern_house", "loft"]:
			ps.append([i.name, func() -> void:
				if not Life.estate.owned(id):
					Life.estate.buy(id)
				ui.close()
				if i.kind == "flat":
					world.actions._ride(id, "")
				else:
					await ui.fade(func() -> void: world.teleport(i.entry + Vector3.UP * 0.3, float(i.yaw)))])
	ui.buttons(b, ps)

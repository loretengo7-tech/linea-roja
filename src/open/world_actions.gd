class_name WorldActions
extends Node
## Lo que pasa al tocar el boton de accion. Une el mundo con los sistemas de Life y abre pantallas cuando hace falta.

signal ran(act: String, d: Dictionary)      ## se uso algo del mundo

var shib: ShibActs
var world: OpenWorld
var busy := false
var pumping := {}          ## {kind, liters, pump}


func setup(w: OpenWorld) -> void:
	world = w


## Accion con animacion, minutos de juego y resultado. `item`: objeto en la mano (ver HandProp).
func perform(anim: String, seconds: float, minutes: float, done := Callable(), item := "") -> void:
	busy = true
	world.walker.act(anim, seconds, func() -> void:
		busy = false
		if minutes > 0.0:
			Life.advance(minutes)
		if done.is_valid():
			done.call()
		world.walker.human.play("idle"), item)


## Un gesto corto frente al mueble y despues se abre la pantalla.
func _then(anim: String, seconds: float, d: Dictionary, open: Callable, prop := "", gap := 0.4) -> void:
	world.doing.begin({"a": anim, "s": seconds, "gap": gap, "p": prop}, "abrir", d, open)


## Se queda haciendo algo mientras dura el minijuego.
func _playing(key: String, d: Dictionary, kind: String, a: Dictionary, done: Callable) -> void:
	world.doing.use(key, d)
	world.ui.game(kind, a, func(s: float) -> void:
		world.doing.stop()
		done.call(s))


func _menu(v: Dictionary, d: Dictionary, eat: bool) -> Dictionary:
	var o := {"type": v.get("type", "convenience"), "name": v.get("name", "Tienda"), "eat": eat}
	if d.has("stock"):      # los locales de Shibuya tienen carta propia
		o["stock"] = d.stock
	return o


func _piece_kind(d: Dictionary) -> Dictionary: return d.get("piece", {})


func run(act: String, d: Dictionary, pos := Vector3.ZERO) -> void:
	var w := world
	if shib == null:
		shib = ShibActs.new(self, w)
	var ui := w.ui
	var at: String = w.insides.at
	var v: Dictionary = CityPlan.venues.get(at, {})
	var f := _piece_kind(d)
	ran.emit(act, d)
	if shib.run(act, d, v):
		return
	if act.begins_with("do:"):
		w.doing.use(act.substr(3), d)
		return
	match act:
		# ------------------------------------------------ vehiculos
		"enter_car":
			var car := w.fleet.rec(d.uid)
			if car.is_empty():
				return
			var au: Vehicle = w.fleet.cars.get(d.uid)
			if au == null or w.walker.mode != Walker.Mode.FOOT:
				w.fleet.enter(d.uid)
				return
			var puerta := w.fleet.door_spot(au)
			busy = true
			w.walker.subir(au, puerta, func() -> void:
				busy = false
				w.fleet.enter(d.uid)
				if w.fleet.driving == null: w.walker.no_sube(puerta))
		"steal_car": _steal(d)
		"leave_car":
			if not w.leave_car():
				Life.notify("Frená para bajar", "", "warn")
		"trunk": ui.open("inventory", {"other": "trunk_" + d.uid})
		"pump", "charger": _refuel(act, d, pos)
		"wash":
			var c := _served_car(pos, 9.0)
			if c.is_empty():
				Life.notify("Acercá tu auto al lavadero", "", "warn")
			else:
				ui.choose("Lavadero", "¿Qué lavado querés para %s?" % Life.garage.title(c), [["Básico · ¥1.500", _wash.bind(c, false)], ["Premium · ¥4.200", _wash.bind(c, true)]])
		"tele": ui.open("tele", {})
		"tele_full": ui.open("tele_full", {})
		"my_garage": ui.open("home_garage", {"id": OwnGarage.ID})
		"take_car": _take_car(d.uid)
		"store_car": _store_car(d.uid)
		"build_home": ui.build_home(d.id)
		"home_garage": ui.open("home_garage", {"id": d.id})
		"lift_down": lift_down(d.b)
		"stand":
			if not w.net.share.bed.is_empty():
				if not w.net.share.night:
					w.walker.stand(w.net.share.bed.back)
					w.net.share.get_up()
			elif w.doing.on():
				w.doing.stop()
			else:
				w.walker.stand()
		# ------------------------------------------------ transporte y lugares
		"bus": ui.open("bus", {"stop": d.stop})
		"taxi_stop": ui.open("phone", {"app": "maps", "taxi": true})
		"race": ui.open("race", {"id": d.id})
		"road_race": w.road.enter(d.id)
		"story": w.story.use(d)
		"view":
			perform("camera", 3.6, 15.0, func() -> void:
				Life.needs.add("stress", -18.0)
				Life.deed.emit("viewpoint", {})
				Life.notify("Qué vista", "Bajó tu estrés.", "good"), "camera")
		"fishing": _playing("rod", {}, "wrench", {"title": "Pesca: tirá en el momento justo", "rounds": 3}, func(s: float) -> void:
			Life.advance(40.0)
			if s > 0.45:
				Life.bag.add("player", "fish", 1 if s < 0.8 else 2)
				Life.notify("¡Picó!", "Guardaste %d pescado%s." % [1 if s < 0.8 else 2, "" if s < 0.8 else "s"], "good")
			else:
				Life.notify("Se escapó", "Probá otra vez.")
			Life.needs.add("stress", -10.0))
		"bench": w.walker.pose("sit", d.pos, d.yaw)
		"stall": ui.open("shop", {"type": "fastfood", "name": "Puesto callejero", "stock": ["ramen", "burger", "pizza_slice", "water", "cola", "beer"]})
		"event": _event(d.id)
		# ------------------------------------------------ comercios
		"shop": ui.open("shop", _menu(v, d, false))
		"food": ui.open("shop", _menu(v, d, true))
		"clothes": ui.open("clothes", {"name": v.name})
		"furniture": ui.open("furniture_shop", {"name": v.name, "goods": d.get("goods", [])})
		"bank": ui.open("bank", {"full": true})
		"atm": ui.open("atm", {})
		"vending": ui.open("shop", {"type": "vending", "name": "Máquina expendedora", "stock": ["water", "cola", "juice", "energy", "snack", "chocolate"]})
		"hotel": ui.open("hotel", {"name": v.name})
		"gym": _gym(pos)
		"realty": ui.open("realty", {"zone": d.zone} if d.has("zone") else {})
		"property": ui.open("realty", {"id": d.id})
		"closed":
			var cv: Dictionary = CityPlan.venues[d.id]
			var ot := CityPlan.nearest_open(pos, cv.type, Life.hour())
			var hay: bool = not ot.is_empty() and ot.id != cv.id and CityPlan.open_now(ot, Life.hour())
			Life.notify(cv.name + " está cerrado", ("Cerrado por el tifón." if Life.cierran_por_tifon() else "Hoy ya cerró: " + CityPlan.opens(cv) + ".") + (" Abierto ahora: %s, a %d m." % [ot.name, int(ot.out.distance_to(pos))] if hay else ""), "info")
		"jobs": ui.open("jobs", {})
		"job_office":
			ui.open("jobs", {"only": "office"})
		"job_here": ui.open("jobs", {"only": "gas"})
		"cityhall": ui.open("cityhall", {})
		"smart": ui.open("smart", {"shop": not v.is_empty()})
		"business": ui.open("business", {})
		"barber": ui.open("creator", {"barber": true})
		"arcade": _arcade(d)
		"garage": ui.open("workshop", {"name": v.name, "venue": v})
		"dealer": ui.open("dealer", {"type": v.type, "name": v.name, "venue": v})
		"vet": ui.open("vet", {})
		"heal":
			if Life.needs.v("health") > 97.0:
				Life.notify("Estás en perfecto estado", "", "good")
			else:
				var cost := snappedf(20.0 + (100.0 - Life.needs.v("health")) * 1.1, 1.0)
				ui.choose("Atención médica", "La consulta cuesta %s." % Life.money(cost), [["Atenderme", func() -> void:
					if Life.bank.pay(cost, "Consulta médica"):
						perform("idle2", 2.0, 40.0, func() -> void:
							Life.s.needs.health = 100.0
							Life.notify("Alta médica", "Salud completa.", "good"))]])
		"lift", "leave": _lift(at)
		"academy": _study(false, d.sede)
		"study": w.campus.use({"do": "desk"})
		"study_seat": w.campus.use({"do": "class"})
		"campus": w.campus.use(d)
		"class_in", "class_out":
			var it := w.insides.current()
			var into := act == "class_in"
			w.ui.fade(func() -> void:
				AudioManager.at(w, "door", w.walker.global_position, -6.0)
				w.walker.place(it.world(4.35 if into else 2.7, 0.05, 9.7), it.global_rotation.y + (-PI * 0.5 if into else PI * 0.5))
				w.cam.behind())
		"airport": ui.open("airport", {})
		"marina": ui.open("marina", {})
		"adopt": ui.open("adopt", {})
		"dance": ui.open("moves", {"tab": "Bailes"})
		"talk": _talk(d)
		"job_start": w.jobs.begin(Life.s.job.id)
		"job": w.jobs.use(d)
		"pet": ui.open("pet", {"uid": d.uid})
		"kid": ui.open("kid", {"id": d.id})
		"courier": world.courier.receive(d)
		"craft": w.craft.use(d)
		"net": w.net.use(d)
		"ride": w.ride.use(d)
		# ------------------------------------------------ casa
		"sleep": ui.open("sleep", {"piece": f})
		"fridge": _then("open", 0.9, d, func() -> void: ui.open("inventory", {"other": "fridge_" + (at if at != "" else "x")}))
		"cook", "prep", "coffee": ui.open("cook", {"tool": act, "at": d})
		"sit": w.doing.sit(f, d)
		"computer":
			w.doing.begin({"a": "scroll_up", "sit": "scroll", "at": "seat", "gap": 0.5, "screen": true}, "pc", d)
			ui.open("compu", {})
		"wardrobe": _then("open", 0.9, d, func() -> void:
			var it := world.doing._home(d)
			var out := world.walker.facing + PI
			if it and not f.is_empty():      # un paso atras, de espaldas al placard abierto
				var x := it.global_transform * Interior.xf_of(f)
				out = x.basis.get_euler().y
				for g: float in [0.95, 0.75, 0.55]:
					var p := x * Vector3(0, 0, Models.furn_box(f.id).end.z + g)
					p.y = world.walker.global_position.y
					if it.stand_ok(p):
						world.walker.place(p, out + PI)
						break
			ui.open("wardrobe", {"out": out}))
		"piano":
			_playing("piano", d, "memory", {"title": "Repetí la melodía", "rounds": 3, "piano": true}, func(s: float) -> void:
				Life.advance(25.0)
				Life.needs.add("stress", -10.0 - 12.0 * s))
		"poolgame": _playing("cue", d, "wrench", {"title": "Pool: apuntá y tacá", "rounds": 4}, func(s: float) -> void:
			Life.advance(25.0)
			Life.needs.add("stress", -8.0 - 10.0 * s))
		"petfeed": w.pets.fill_bowl()
		"lamp":
			var on := w.insides.toggle_lamp()
			AudioManager.ui("ui_tap", -6.0)
			Life.notify("Luces encendidas" if on else "Luces apagadas", "")


func _news() -> String:
	var o := ["Mañana: %s." % LifeUI.WEATHER_NAMES[Life.tiempo_en((Life.day() + 1) * 1440.0 + 810.0)]]
	for id: String in Life.events.today():
		o.append("Hoy en la ciudad: %s." % LifeEvents.KINDS[id][0])
	var h := Cronica.hechos()
	if not h.is_empty(): return h[randi() % mini(h.size(), 4)][1] + "."
	o.append("El índice inmobiliario está en %d %%." % int(Life.s.index.property * 100.0))
	return o.pick_random()


# --------------------------------------------------- dialogos

func _talk(d: Dictionary) -> void:
	var h: Human = d.node
	if d.has("walk"):
		var k: Crowd.Walk = d.walk
		k.state = "talk"
		k.t = 20.0
		k.yaw = atan2(-(world.walker.global_position.x - k.pos.x), -(world.walker.global_position.z - k.pos.z))
	var npc: String = h.get_meta("npc", d.get("npc", ""))
	world.walker.facing = atan2(-(h.global_position.x - world.walker.global_position.x), -(h.global_position.z - world.walker.global_position.z))
	world.walker.human.play("listen")
	world.cam.talk_with = h
	world.cam.set_mode(WorldCamera.Mode.TALK)
	world.ui.open("talk", {"npc": npc, "node": h})


# --------------------------------------------------- viajar en ascensor

## Cursos del instituto: clase con preguntas de verdad; cuantas mas aciertos, mas experiencia.
func _study(seated: bool, sede := "") -> void:
	var o := []
	for k: String in Life.data.school:
		var c: Dictionary = Life.data.school[k]
		o.append(["%s · %s" % [c.name, Life.money(c.price)], func() -> void:
			if Life.needs.on() and Life.needs.v("energy") < 12.0:
				Life.notify("Estás sin energía", "Descansá antes de estudiar.", "warn")
			elif Life.bank.pay(c.price, "Curso: " + c.name):
				_lesson(k, seated, sede.is_empty())])
	world.ui.choose("Instituto Neón" if sede.is_empty() else "Academia · " + sede, "Cada clase dura una hora y media.", o)


func _lesson(k: String, seated: bool, aula: bool) -> void:
	var c: Dictionary = Life.data.school[k]
	var it := world.insides.current()
	var back := world.walker.global_position
	busy = true
	if aula and it and it.plan.get("class", false):
		var s := InteriorPlans.seat(2, 1 if not seated or back.distance_to(it.global_transform * InteriorPlans.seat(2, 1)) < 1.3 else 2)
		await world.ui.fade(func() -> void:
			world.walker.pose("sit_table", it.global_transform * s, it.global_rotation.y + PI)
			world.cam.behind())
		if not seated:
			back = it.world(4.35, 0.05, 9.7)
	var qs: Array = c.q.duplicate()
	qs.shuffle()
	var right := 0
	for i in 3:
		var q: Array = qs[i]
		var op := [q[1], q[2], q[3]]
		op.shuffle()
		var pick := [-1]
		world.ui.choose("%s · pregunta %d de 3" % [c.name, i + 1], q[0], op.map(func(t: String) -> Array: return [t, func() -> void: pick[0] = 1 if t == q[1] else 0]))
		while pick[0] < 0 and world.ui._dialog != null:
			await get_tree().process_frame
		right += maxi(pick[0], 0)
		Life.notify("¡Correcto!" if pick[0] == 1 else "Era: " + String(q[1]), "", "good" if pick[0] == 1 else "warn")
		await get_tree().create_timer(0.5).timeout
	Life.advance(90.0)
	Life.needs.add("energy", -7.0)
	Life.gain(k, 12.0 + right * 14.0)
	busy = false
	world.walker.stand(back)
	Life.deed.emit("study", {"skill": k})
	Life.notify("Clase terminada", "%d de 3 respuestas · más %s" % [right, String(Life.data.skills[k]).to_lower()], "good")


func _lift(at: String) -> void:
	var opts := []
	var b := -1
	var here := at
	if CityPlan.properties.has(at):
		b = CityPlan.properties[at].building
	elif CityPlan.venues.has(at):
		b = CityPlan.venues[at].building
		if at.begins_with("lobby_"):
			here = "lobby"
	for id: String in CityPlan.properties:
		var p: Dictionary = CityPlan.properties[id]
		if p.kind == "flat" and p.building == b and id != at:
			if Life.estate.has_key(id):
				opts.append(["Piso %d · %s" % [int(p.floor), p.name], _ride.bind(id, "")])
			else:
				opts.append(["Piso %d · Visitar %s" % [int(p.floor), p.name], _ride.bind(id, "visit")])
	if CityPlan.properties.has(at):
		opts.append(["Planta baja", _ride.bind("", "lobby")])
	opts.append(["Azotea", _ride.bind(str(b), "roof")])
	world.ui.choose("Ascensor", "Elegí el piso", opts)


func _ride(id: String, how: String) -> void:
	busy = true
	AudioManager.at(world, "lift", world.walker.global_position, -6.0)
	await world.ui.fade(func() -> void:
		var from: String = world.insides.at
		if how == "lobby":
			var v := world.insides.leave_flat()
			world.sectors.build_now(v.out)
			var it := world.insides.get_live(v.id)
			world.walker.place(it.world(0.0, 0.05, float(v.d) - 1.9), it.global_rotation.y + PI * 0.0)
			world.insides.at = v.id
			world.on_place(from, v.id)
		elif how == "roof":
			if world.insides.is_flat():
				world.insides.leave_flat()
			var bd: Dictionary = CityPlan.buildings[int(id)]
			var top: Dictionary = bd.tiers[bd.tiers.size() - 1]
			world.insides.at = ""
			world.walker.place(Vector3(top.c.x, float(bd.h) + 0.3, top.c.z), 0.0)
			world.on_place(from, "")
			world.add_fixture(Vector3(top.c.x, float(bd.h) + 1.0, top.c.z), "Bajar en ascensor", "lift_down", {"b": int(id)}, 4.0)
			Life.deed.emit("viewpoint", {})
		else:
			world.insides.visiting = id if how == "visit" else ""
			var p := world.insides.enter_flat(id)
			world.walker.place(p, world.insides.current().global_rotation.y)
			world.on_place(from if from != id else "", id)
			if how == "visit":
				Life.notify("Visita guiada", "%s · %s" % [CityPlan.properties[id].name, Life.money(Life.estate.price(id))])
		world.cam.behind(), 0.5)
	busy = false


## Bajar de la azotea.
func lift_down(b: int) -> void:
	busy = true
	await world.ui.fade(func() -> void:
		var out := Vector3.ZERO
		for v: Dictionary in CityPlan.venues.values():
			if v.building == b:
				out = v.out
		if out == Vector3.ZERO:
			out = CityPlan.buildings[b].c + CityPlan.side_dir(CityPlan.buildings[b].streets[0]) * (maxf(CityPlan.buildings[b].w, CityPlan.buildings[b].d) * 0.5 + 2.0)
			out.y = 0.2
		world.teleport(out + Vector3.UP * 0.15), 0.5)
	busy = false


# --------------------------------------------------- servicios

func _served_car(pos: Vector3, r: float) -> Dictionary:
	if world.fleet.driving and world.fleet.driving.global_position.distance_to(pos) < r:
		return world.fleet.rec()
	var best := {}
	for id: String in world.fleet.cars:
		var d: float = world.fleet.cars[id].global_position.distance_to(pos)
		if d < r:
			r = d
			best = world.fleet.rec(id)
	return best


## Estacionar, apagar, bajar y cargar: en ese orden.
func _refuel(act: String, d: Dictionary, pos: Vector3) -> void:
	var c := _served_car(pos, 8.0)
	if c.is_empty():
		Life.notify("Acercá el vehículo", "Estacioná junto al surtidor.", "warn")
		return
	if world.fleet.driving:
		if absf(world.fleet.driving.speed) > 0.6:
			Life.notify("Detené el vehículo", "", "warn")
		else:
			if world.fleet.engine_on:
				world.fleet.toggle_engine()
			world.leave_car()
			Life.notify("Motor apagado", "Acercate al surtidor y tocá Cargar.")
		return
	var ev: bool = Life.garage.spec(c.model).fuel == "eléctrico"
	if ev != (act == "charger"):
		Life.notify("Conector equivocado", "Este vehículo usa %s." % ("cargador eléctrico" if ev else "surtidor"), "warn")
		return
	world.walker.facing = atan2(-(pos.x - world.walker.global_position.x), -(pos.z - world.walker.global_position.z))
	world.walker.stance = "hold"
	world.walker.human.prop("item:nozzle")
	world.ui.open("fuel", {"car": c, "ev": ev, "venue": d.venue})


func _take_car(uid: String) -> void:
	busy = true
	AudioManager.at(world, "lock", world.focus(), -4.0)
	await world.ui.fade(func() -> void:
		if world.fleet.take_out(uid):
			world.walker.place(world.fleet.driving.global_position, 0.0), 0.5)
	busy = false


func _store_car(uid: String) -> void:
	busy = true
	await world.ui.fade(func() -> void:
		var v: Dictionary = CityPlan.venues[OwnGarage.ID]
		if world.fleet.put_away(uid):
			world.walker.place((v.front as Vector3) - CityPlan.side_dir(v.side) * 8.0 + Vector3(0, 0.25, 0), CityPlan.side_yaw(v.side) + PI)
			world.cam.behind()
			Life.notify("Auto guardado", Life.garage.title(Life.garage.car(uid)), "good"), 0.5)
	busy = false


func _wash(c: Dictionary, premium: bool) -> void:
	await world.ui.fade(func() -> void:
		if Life.garage.wash(c, premium):
			world.fleet.refresh_visual(str(int(c.uid)) if not c.get("job", false) else "job")
			AudioManager.at(world, "shower", world.focus(), 0.0)
			Life.notify("Auto limpio", "", "good"), 0.6)


## Pase del gimnasio y energia.
func can_train() -> bool:
	if world.insides.at != "" and CityPlan.venues.has(world.insides.at) and Life.s.get("gym_day", -1) != Life.day():
		if not Life.bank.can(8.0) or not Life.bank.pay(8.0, "Pase diario de gimnasio"):
			Life.notify("El pase diario cuesta ¥1.200", "", "bad")
			return false
		Life.s["gym_day"] = Life.day()
	if Life.needs.on() and Life.needs.v("energy") < 12.0:
		Life.notify("Estás sin energía", "Descansá antes de entrenar.", "bad")
		return false
	return true


## En el gimnasio: el aparato mas cercano.
func _gym(pos: Vector3) -> void:
	var it := world.insides.current()
	var best := {}
	var bd := 3.0
	if it:
		for f: Dictionary in it.records:
			var g := Doing.of(f.id)
			var q := (it.global_transform * Interior.xf_of(f)).origin.distance_to(pos)
			if not g.is_empty() and Doing.D[g[0]].has("gym") and q < bd:
				bd = q
				best = f
	if best.is_empty():
		world.doing.move("pushup")
	else:
		world.doing.use(Doing.of(best.id)[0], {"piece": best, "home": it.id})


func _arcade(d: Dictionary) -> void:
	if CityPlan.venues.has(world.insides.at) and not Life.bank.pay(1.0, "Ficha de arcade", ""):
		return
	_playing("arcade", d, "arcade", {"title": "Neón Rider"}, func(s: float) -> void:
		Life.advance(12.0)
		Life.needs.add("stress", -10.0 - s * 8.0)
		if s > float(Life.s.get("arcade_best", 0.0)):
			Life.s["arcade_best"] = s
			Life.notify("Nuevo récord", "%d puntos" % int(s * 1000.0), "good"))


func _event(id: String) -> void:
	match id:
		"festival":
			Life.needs.add("stress", -12.0)
			world.doing.move("dance5")
		"market": world.ui.open("shop", {"type": "supermarket", "name": "Mercado Costero", "sale": 0.75})
		"fair": world.ui.open("dealer", {"type": "used_cars", "name": "Feria de Autos", "venue": CityPlan.venues.used_cars_0})
		"show":
			var c := Life.garage.current()
			if not c.is_empty() and Life.garage.spec(c.model).has("classic") and Life.garage.condition(c) > 0.8 and Life.s.get("show_day", -1) != Life.day():
				Life.s["show_day"] = Life.day()
				Life.bank.earn(600.0, "Premio de la exhibición")
				Life.add_rep(6.0)
			else:
				Life.notify("Exhibición de Clásicos", "Traé un clásico en buen estado para competir.")
		_: Life.notify(LifeEvents.KINDS[id][0], LifeEvents.KINDS[id][4])


## Robar un auto: del transito se baja al conductor, que sale corriendo; el estacionado hay que forzarlo un rato.
func _steal(d: Dictionary) -> void:
	var w := world
	var parked := d.has("parked")
	var at: Vector3 = d.at if parked else d.car.xf.origin
	if w.jobs.active() and w.fleet.borrowed_why == "job" and w.fleet.cars.has("job"):
		Life.notify("Estás trabajando", "Primero terminá el turno: ya tenés un vehículo a cargo.", "warn")
		return
	w.walker.facing = atan2(-(at.x - w.walker.global_position.x), -(at.z - w.walker.global_position.z))
	if not parked:
		d.car["stun"] = 3.0
		d.car.v = 0.0
	perform("u_push" if parked else "door", 2.6 if parked else 0.7, 0.0, func() -> void:
		var m: String
		var xf: Transform3D
		var paint: Color
		var dirt := 0.2
		if parked:
			var i: int = w.calles().parked.find_custom(func(e: Array) -> bool: return e[1].origin.distance_squared_to(d.at) < 0.04)
			if i < 0:
				return
			var e: Array = w.calles().parked[i]
			m = e[0]
			xf = e[1]
			paint = e[2]
			w.calles().take_parked(i)
			AudioManager.at(w, "lock", at, -2.0)
		else:
			var c: Dictionary = d.car
			if c.has("gone") or c.xf.origin.distance_to(w.walker.global_position) > 7.0:
				Life.notify("Se te escapó", "", "warn")
				return
			m = c.m
			xf = c.xf
			paint = c.col
			dirt = c.dirt
			w.extras.step_out(c, "run")
			c["gone"] = true
			for tr: Traffic in [w.traffic, w.via.traffic]:
				tr.list.erase(c)
				tr.unbody(c)
		w.fleet.steal(m, xf, paint, dirt)
		w.fleet.enter("job")
		w.heat.crime("steal", at))

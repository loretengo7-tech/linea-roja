class_name PagesPhone
extends LifePages
## Telefono: cada aplicacion usa los mismos sistemas que los locales.

const APPS := [["maps", "Mapas", "2f9e6e"], ["bank", "Banco", "2f6fd0"], ["cars", "Vehículos", "c9302c"], ["jobs", "Empleos", "8a6d2f"], ["red", "Tanzaku", "d0446e"], ["mado", "Mado", "ff5a2a"], ["ruedas", "Rueda Libre", "1f8a5a"], ["shop", "Delivery", "d0802f"], ["weather", "Clima", "4a86c8"], ["races", "Carreras", "FF4A1C"], ["props", "Propiedades", "c0508a"], ["pets", "Mascotas", "3f9aa8"], ["hotel", "Hoteles", "7a4a9a"], ["calendar", "Calendario", "b0413a"], ["msgs", "Mensajes", "3aa85a"], ["camera", "Cámara", "55595f"], ["biz", "Negocios", "6a4fc0"], ["smart", "Mi casa", "4f8f8a"], ["help", "Asistencia", "b8952f"], ["friends", "Amigos", "7a54b8"], ["duo", "Juntos", "d0446e"], ["family", "Familia", "e0873a"], ["contacts", "Contactos", "587a3a"], ["missions", "Objetivos", "9a5a2f"], ["story", "Historia", "8e0a10"], ["arms", "Armería", "3a3f55"], ["school", "Escuela", "2f7a9a"], ["manga", "Mangas", "b8327a"], ["os", "Ajustes", "4a4d57"]]


class AppIcon extends Button:
	var id := ""
	var c := Color.WHITE
	var badge := 0
	var px := 84.0
	func _draw() -> void:
		var s := 84.0
		draw_set_transform(Vector2((size.x - px) * 0.5, 0), 0.0, Vector2.ONE * px / s)
		var r := Rect2(0, 0, s, s)
		draw_style_box(UITheme.box(c, 20, 0, UITheme.LINE, Vector2.ZERO), r)
		var o := r.get_center()
		var w := Color.WHITE
		var line := func(p: Array, th := 4.0) -> void:
			var q := PackedVector2Array()
			for e: Vector2 in p:
				q.append(o + e)
			draw_polyline(q, w, th, true)
		match id:
			"maps":
				draw_circle(o + Vector2(0, -7), 14, w)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-12, 0), o + Vector2(12, 0), o + Vector2(0, 24)]), w)
				draw_circle(o + Vector2(0, -7), 6, c)
			"bank":
				line.call([Vector2(-22, -8), Vector2(0, -22), Vector2(22, -8), Vector2(-22, -8)])
				for x in [-14, 0, 14]:
					line.call([Vector2(x, -4), Vector2(x, 14)])
				line.call([Vector2(-22, 20), Vector2(22, 20)], 5.0)
			"manga":
				line.call([Vector2(0, -14), Vector2(-24, -20), Vector2(-24, 14), Vector2(0, 20), Vector2(24, 14), Vector2(24, -20), Vector2(0, -14), Vector2(0, 20)], 4.0)
				line.call([Vector2(-17, -6), Vector2(-7, -3)], 3.0)
				line.call([Vector2(-17, 4), Vector2(-7, 7)], 3.0)
				draw_circle(o + Vector2(12, 0), 5, w)
			"web":
				draw_arc(o, 21, 0, TAU, 40, w, 4.0, true)
				draw_line(o + Vector2(-21, 0), o + Vector2(21, 0), w, 3.0, true)
				for k: float in [0.42, 1.0]:
					var q := PackedVector2Array()
					for i in 33:
						q.append(o + Vector2(cos(TAU * i / 32.0) * 21.0 * (k if k < 1.0 else 0.0), sin(TAU * i / 32.0) * 21.0))
					draw_polyline(q, w, 3.0, true)
			"subs":
				line.call([Vector2(-24, -17), Vector2(24, -17), Vector2(24, 17), Vector2(-24, 17), Vector2(-24, -17)], 4.0)
				line.call([Vector2(-15, 9), Vector2(3, 9)], 4.0)
				line.call([Vector2(8, 9), Vector2(15, 9)], 4.0)
			"fotos":
				line.call([Vector2(-23, -18), Vector2(23, -18), Vector2(23, 18), Vector2(-23, 18), Vector2(-23, -18)], 4.0)
				draw_circle(o + Vector2(-11, -7), 4.5, w)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-19, 14), o + Vector2(-5, 0), o + Vector2(3, 7), o + Vector2(11, -3), o + Vector2(19, 14)]), w)
			"dibujo":
				line.call([Vector2(-20, 20), Vector2(-16, 6), Vector2(10, -20), Vector2(20, -10), Vector2(-6, 16), Vector2(-20, 20)], 4.0)
				line.call([Vector2(3, -13), Vector2(13, -3)], 3.0)
			"minas":
				draw_circle(o, 13, w)
				for i in 8:
					line.call([Vector2.from_angle(i * TAU / 8.0) * 12.0, Vector2.from_angle(i * TAU / 8.0) * 21.0], 4.0)
				draw_circle(o + Vector2(-4, -4), 3.5, c)
			"notas":
				line.call([Vector2(-17, -21), Vector2(17, -21), Vector2(17, 21), Vector2(-17, 21), Vector2(-17, -21)], 4.0)
				for y in [-10, 0, 10]:
					line.call([Vector2(-9, y), Vector2(9, y)], 3.0)
			"mado":      # una ventana con el sol
				line.call([Vector2(-22, -22), Vector2(22, -22), Vector2(22, 22), Vector2(-22, 22), Vector2(-22, -22)], 5.0)
				draw_circle(o + Vector2(8, -7), 6.5, w)
				line.call([Vector2(-20, 15), Vector2(-7, -1), Vector2(3, 10), Vector2(9, 4), Vector2(20, 15)], 4.0)
			"ruedas":
				draw_arc(o, 20, 0, TAU, 40, w, 7.0, true)
				draw_circle(o, 5, w)
				for i in 5:
					line.call([Vector2.from_angle(i * TAU / 5.0 - PI * 0.5) * 5.0, Vector2.from_angle(i * TAU / 5.0 - PI * 0.5) * 18.0], 3.5)
			"red":      # la tira de papel de los deseos, colgada
				line.call([Vector2(0, -27), Vector2(0, -19)], 3.0)
				line.call([Vector2(-12, -19), Vector2(12, -19), Vector2(12, 24), Vector2(-12, 24), Vector2(-12, -19)], 4.0)
				for y in [-9, 0, 9]:
					line.call([Vector2(-5, y), Vector2(5, y)], 3.5)
			"school":
				line.call([Vector2(-26, -6), Vector2(0, -20), Vector2(26, -6), Vector2(0, 8), Vector2(-26, -6)], 4.0)
				line.call([Vector2(-15, 1), Vector2(-15, 15), Vector2(0, 22), Vector2(15, 15), Vector2(15, 1)], 4.0)
				line.call([Vector2(26, -6), Vector2(26, 12)], 4.0)
			"arms":
				draw_texture_rect_region(ArmsWheel.sheet(), Rect2(o - Vector2(38, 19), Vector2(76, 38)), Rect2(0, 768, 256, 128))
			"props", "smart":
				line.call([Vector2(-22, 0), Vector2(0, -20), Vector2(22, 0)], 5.0)
				line.call([Vector2(-15, 0), Vector2(-15, 20), Vector2(15, 20), Vector2(15, 0)])
				if id == "smart":
					draw_arc(o + Vector2(0, 14), 9, -PI * 0.8, -PI * 0.2, 12, w, 3.0, true)
			"cars", "help":
				line.call([Vector2(-24, 8), Vector2(-24, -2), Vector2(-14, -4), Vector2(-7, -14), Vector2(9, -14), Vector2(17, -3), Vector2(24, 0), Vector2(24, 8), Vector2(-24, 8)])
				for x in [-13, 13]:
					draw_circle(o + Vector2(x, 10), 6, w)
				if id == "help":
					line.call([Vector2(0, -28), Vector2(0, -20)], 5.0)
			"jobs", "biz":
				line.call([Vector2(-20, -8), Vector2(20, -8), Vector2(20, 18), Vector2(-20, 18), Vector2(-20, -8)])
				line.call([Vector2(-8, -8), Vector2(-8, -17), Vector2(8, -17), Vector2(8, -8)])
				if id == "biz":
					line.call([Vector2(-11, 10), Vector2(-3, 2), Vector2(3, 7), Vector2(12, -2)], 3.0)
			"shop":
				line.call([Vector2(-22, -14), Vector2(-15, -14), Vector2(-9, 8), Vector2(14, 8), Vector2(20, -8), Vector2(-13, -8)])
				for x in [-6, 11]:
					draw_circle(o + Vector2(x, 17), 4, w)
			"pets":
				draw_circle(o + Vector2(0, 8), 12, w)
				for p in [Vector2(-17, -4), Vector2(-7, -15), Vector2(7, -15), Vector2(17, -4)]:
					draw_circle(o + p, 6, w)
			"races":
				line.call([Vector2(-16, -22), Vector2(-16, 24)])
				for i in 4:
					for j in 3:
						if (i + j) % 2 == 0:
							draw_rect(Rect2(o + Vector2(-14 + i * 9, -22 + j * 9), Vector2(9, 9)), w)
			"weather":
				draw_circle(o + Vector2(8, -9), 10, Color(1, 0.85, 0.3))
				for p in [[-10, 6, 11], [3, 2, 13], [14, 8, 9]]:
					draw_circle(o + Vector2(p[0], p[1]), p[2], w)
			"hotel":
				line.call([Vector2(-23, -14), Vector2(-23, 18)])
				line.call([Vector2(-23, 10), Vector2(23, 10), Vector2(23, 18)])
				draw_circle(o + Vector2(-13, -1), 6, w)
				draw_style_box(UITheme.box(w, 6, 0, UITheme.LINE, Vector2.ZERO), Rect2(o + Vector2(-4, -7), Vector2(27, 14)))
			"calendar":
				line.call([Vector2(-19, -16), Vector2(19, -16), Vector2(19, 20), Vector2(-19, 20), Vector2(-19, -16)])
				line.call([Vector2(-19, -6), Vector2(19, -6)])
				draw_string(UITheme.font("num"), o + Vector2(-20, 17), str(Life.date().day), HORIZONTAL_ALIGNMENT_CENTER, 40, 24, w)
			"msgs":
				draw_style_box(UITheme.box(w, 10, 0, UITheme.LINE, Vector2.ZERO), Rect2(o + Vector2(-22, -18), Vector2(44, 30)))
				draw_colored_polygon(PackedVector2Array([o + Vector2(-12, 10), o + Vector2(0, 10), o + Vector2(-14, 22)]), w)
			"camera":
				draw_style_box(UITheme.box(w, 6, 0, UITheme.LINE, Vector2.ZERO), Rect2(o + Vector2(-23, -13), Vector2(46, 32)))
				draw_circle(o + Vector2(0, 3), 11, c)
				draw_circle(o + Vector2(0, 3), 6, w)
			"friends", "contacts":
				for x in ([-9, 11] if id == "friends" else [0]):
					draw_circle(o + Vector2(x, -10), 9, w)
					draw_arc(o + Vector2(x, 22), 15, PI, TAU, 24, w, 6.0, true)
			"duo":
				for x in [-9, 9]:
					draw_circle(o + Vector2(x, -7), 11.5, w)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-19, -1), o + Vector2(19, -1), o + Vector2(0, 21)]), w)
			"family":
				for e: Array in [[-13, -12, 8, 13], [13, -12, 8, 13], [0, 1, 6, 10]]:
					draw_circle(o + Vector2(e[0], e[1]), e[2], w)
					draw_arc(o + Vector2(e[0], e[1] + e[2] + e[3] + 3), e[3], PI, TAU, 20, w, 5.0, true)
			"story":
				draw_circle(o + Vector2(0, -1), 22, Color(1.0, 0.30, 0.18))
				draw_circle(o + Vector2(-7, -8), 4.5, Color(0.80, 0.16, 0.10))
				draw_circle(o + Vector2(8, 3), 6, Color(0.80, 0.16, 0.10))
				draw_circle(o + Vector2(-6, 10), 3, Color(0.80, 0.16, 0.10))
			"os":
				for i in 8:
					line.call([Vector2.from_angle(i * TAU / 8.0) * 14.0, Vector2.from_angle(i * TAU / 8.0) * 23.0], 7.0)
				draw_arc(o, 14, 0, TAU, 32, w, 8.0, true)
			"missions":
				line.call([Vector2(-18, 0), Vector2(-5, 14), Vector2(20, -14)], 6.0)
		if badge > 0:
			draw_circle(r.position + Vector2(s - 6, 8), 14, Color(1, 0.2, 0.15))
			draw_string(UITheme.font("num"), r.position + Vector2(s - 26, 15), str(mini(badge, 99)), HORIZONTAL_ALIGNMENT_CENTER, 40, 19, w)


func phone(a: Dictionary) -> void:
	var app: String = a.get("app", "home")
	if app == "home":
		AkaiPhone.home(ui, self)
		return
	var t := ""
	for e: Array in APPS:
		if e[0] == app:
			t = e[1]
	var b := ui.panel(t, "", 0.6, func() -> void: ui.inicio())
	call("_" + app, b, a)


func unread() -> int: return Life.s.msgs.filter(func(m: Dictionary) -> bool: return not m.read).size()
func badge(id: String) -> int: return unread() if id == "msgs" else world.net.share.unread() if id == "contacts" else Life.s.bills.size() if id == "bank" else Life.red.nuevas() if id == "red" else Life.mado.nuevas() if id == "mado" else Life.ruedas.esperan() if id == "ruedas" else 0


func launch(id: String) -> void:
	if id != "camera":
		AkaiPhone.remember(id)
	_launch(id)


func _launch(id: String) -> void:
	match id:
		"maps": ui.open("map", {})
		"bank": ui.open("bank", {"tab": "log"})
		"props": ui.open("realty", {})
		"jobs": ui.open("jobs", {})
		"biz": ui.open("business", {})
		"smart": ui.open("smart", {})
		"camera": ui.photo_mode()
		"family": ui.open("family", {})
		"manga": ui.open("mangas", {})
		"red": ui.open("tanzaku", {})
		"mado": ui.open("mado", {})
		"ruedas": ui.open("ruedas", {})
		_: ui.open("phone", {"app": id})


## Aspecto del telefono.
func _os(b: VBoxContainer, _a: Dictionary) -> void:
	var p := AkaiPhone.prefs()
	ui.title(b, "Fondo de pantalla")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	b.add_child(g)
	for e: Array in AkaiPhone.WALLS:
		var t := TextureButton.new()
		t.texture_normal = load("res://assets/anime/cine/%s.webp" % e[0])
		t.ignore_texture_size = true
		t.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		t.custom_minimum_size = Vector2(196, 110)
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		t.modulate = Color.WHITE if p.get("wall", "roja") == e[0] else Color(0.5, 0.5, 0.5)
		t.pressed.connect(func() -> void:
			p["wall"] = e[0]
			AudioManager.ui()
			ui.refresh())
		g.add_child(t)
	ui.title(b, "Color")
	ui.buttons(b, AkaiPhone.CASES.map(func(e: Array) -> Array: return [e[1], func() -> void:
		p["case"] = e[0]
		ui.refresh(), p.get("case", AkaiPhone.CASES[0][0]) == e[0]]))
	ui.title(b, "Pantalla de bloqueo")
	ui.buttons(b, [["Activada", func() -> void:
		p["lock"] = true
		ui.refresh(), p.get("lock", true)], ["Desactivada", func() -> void:
		p["lock"] = false
		ui.refresh(), not p.get("lock", true)]])
	ui.title(b, "Gestos")
	for e: Array in [["De costado, en el inicio", "Cambia de página."], ["Desde arriba hacia abajo", "Centro de control y avisos."], ["Desde la barra de abajo hacia arriba", "Vuelve al inicio. Si te detenés a mitad de camino, muestra las aplicaciones recientes."], ["Desde el borde izquierdo", "Vuelve atrás dentro de una aplicación."], ["Tocar afuera del teléfono", "Lo guarda."]]:
		ui.row(b, e[0], e[1])
	ui.note(b, "AkaiPhone · AkaiOS 1")


func _maps(_b: VBoxContainer, a: Dictionary) -> void:
	ui.open("map", {})
	if a.get("taxi", false):
		Life.notify("Elegí el destino", "Después tocá Taxi hasta el destino.")


func _cars(b: VBoxContainer, _a: Dictionary) -> void:
	if Life.s.cars.is_empty():
		ui.note(b, "Todavía no tenés vehículos. Los más baratos están en Usados El Trébol.")
		var v: Dictionary = CityPlan.venues.used_cars_0
		ui.buttons(b, [["Ir con GPS", func() -> void: go(v.name, v.out), true]])
	for c: Dictionary in Life.s.cars:
		var id := str(int(c.uid))
		var p := world.fleet.position_of(c)
		ui.row(b, "%s  ·  %s" % [Life.garage.title(c), c.plate], "Estado %d %%  ·  tanque %d %%  ·  %d km  ·  suciedad %d %%  ·  %s" % [int(Life.garage.condition(c) * 100.0), int(float(c.fuel) / float(Life.garage.spec(c.model).tank) * 100.0), int(c.km), int(float(c.dirt) * 100.0), "en " + Life.garage.where(c).to_lower() if c.garage != "" else "en la calle"],
			[["Ubicar", func() -> void:
				if c.garage == OwnGarage.ID:
					go("Mi garaje", CityPlan.venues[OwnGarage.ID].out)
				elif c.garage != "":
					go(Life.garage.where(c), Life.estate.door(c.garage))
				elif p.is_finite():
					go(Life.garage.title(c), p), true], ["Traer · ¥5.250", act(func() -> void: world.fleet.bring(id, 35.0, "Traslado de vehículo"))], ["Destrabar" if c.locked else "Trabar", act(func() -> void:
				c.locked = not c.locked
				AudioManager.ui("lock", -4.0))], ["Quitar seguro" if c.insured else "Asegurar", act(func() -> void: Life.garage.insure(c, not c.insured))]])


var cart := []                 ## [[clase, id, cantidad]]


func _in_cart(kind: String, id: String) -> int:
	for e: Array in cart:
		if e[0] == kind and e[1] == id:
			return e[2]
	return 0


func _add(kind: String, id: String, n: int) -> void:
	for e: Array in cart:
		if e[0] == kind and e[1] == id:
			e[2] = clampi(int(e[2]) + n, 0, 12)
			if e[2] == 0:
				cart.erase(e)
			ui.refresh()
			return
	if n > 0 and cart.size() < 14:
		cart.append([kind, id, 1])
	ui.refresh()


func _name(e: Array) -> String: return (Life.data.furniture if e[0] == "furn" else Life.data.items)[e[1]].name + ("  ×%d" % e[2] if e[2] > 1 else "")


## Pedidos a domicilio: carrito, envio con repartidor (Courier) y seguimiento.
func _shop(b: VBoxContainer, a: Dictionary) -> void:
	var c := world.courier
	if not c.changed.is_connected(_order_changed):
		c.changed.connect(_order_changed)
	for o: Dictionary in Courier.orders():
		ui.row(b, c.status(o), ", ".join(o.lines.map(_name)), [], null, Life.money(o.sum))
	if not cart.is_empty():
		var sum := Courier.FEE
		for e: Array in cart:
			sum += Courier.price(e[0], e[1]) * int(e[2])
		ui.title(b, "Tu carrito  ·  " + Life.money(sum))
		ui.note(b, ", ".join(cart.map(_name)) + "  ·  envío incluido")
		var send := func(here: bool) -> void:
			if world.courier.order(cart, here):
				cart = []
				ui.refresh()
		var l := [["Pedir a casa", send.bind(false), true]] if Life.s.home != "" else []
		if world.fleet.driving == null and not world.insides.is_flat():
			l.append(["Traer donde estoy", send.bind(true), l.is_empty()])
		l.append(["Vaciar", func() -> void:
			cart = []
			ui.refresh()])
		ui.buttons(b, l)
	elif Courier.orders().is_empty():
		ui.note(b, "Elegí lo que quieras: un repartidor te lo trae en moto y te toca timbre. Envío %s." % Life.money(Courier.FEE))
	var cat: String = a.get("cat", "restaurant")
	ui.tabs(b, Courier.SHOPS.keys().map(func(k: String) -> Array: return [k, Courier.SHOPS[k]]), cat, func(x: String) -> void: set_arg("cat", x))
	if cat == "furniture":
		var kinds := {}
		for f: Dictionary in Life.data.furniture.values():
			kinds[f.cat] = true
		var fc: String = a.get("fc", kinds.keys()[0])
		ui.tabs(b, kinds.keys(), fc, func(x: String) -> void: set_arg("fc", x))
		for k: String in Life.data.furniture:
			var f: Dictionary = Life.data.furniture[k]
			if f.cat == fc:
				_line(b, "furn", k, f.name, "Comodidad +%d" % int(f.comfort), ui.icons.rect("furn", k, 76))
		return
	for k: String in Life.data.items:
		var it: Dictionary = Life.data.items[k]
		if cat in it.shops:
			_line(b, "item", k, it.name, "%.1f kg%s" % [float(it.weight), "  ·  %d en casa" % Life.bag.count("home", k) if Life.bag.count("home", k) else ""], ui.icons.rect("item", it.mesh, 56))


func _line(b: VBoxContainer, kind: String, id: String, name_: String, sub: String, icon: Control) -> void:
	var n := _in_cart(kind, id)
	var l := [["Agregar", _add.bind(kind, id, 1), true]] if n == 0 else [["−", _add.bind(kind, id, -1)], [str(n), func() -> void: pass], ["+", _add.bind(kind, id, 1), true]]
	ui.row(b, name_, sub, l, icon, Life.money(Courier.price(kind, id)))


func _order_changed() -> void:
	if ui.page == "phone" and ui.args.get("app", "") == "shop":
		ui.refresh()


func _pets(b: VBoxContainer, _a: Dictionary) -> void:
	if Life.s.pets.is_empty():
		ui.note(b, "Todavía no tenés mascotas.")
		var v: Dictionary = CityPlan.venues.petshop_0
		ui.buttons(b, [["Ir a adoptar", func() -> void: go(v.name, v.out), true]])
	for p: Dictionary in world.pets.all():
		var uid := PetWorld.id_of(p)
		if p.has("peer") and not p.follow and not Life.duo.shared(p.home):
			continue
		ui.row(b, p.name + (" (de %s)" % world.net.friends[p.peer].name if p.has("peer") and world.net.friends.has(p.peer) else ""), "%s · hambre %d · sed %d · felicidad %d · salud %d" % ["Te sigue" if world.pets._with_me(p) else "De paseo" if p.follow else "En casa", int(p.hunger), int(p.thirst), int(p.happy), int(p.health)], [["Ver", func() -> void: ui.open("pet", {"uid": uid}), true]])


func _races(b: VBoxContainer, _a: Dictionary) -> void:
	ui.title(b, "De ciudad a ciudad")
	for k: String in RoadRace.LIST:
		var l: Array = RoadRace.LIST[k]
		var best := float(Life.s.get("road", {}).get(k, 0.0))
		ui.row(b, l[0], "%s · inscripción %s · premio %s%s" % [l[6], Life.money(l[3]), Life.money(l[4][0]), " · récord " + RoadRace.stamp(best) if best > 0.0 else ""], [["Ir", func() -> void: go(l[0], RoadRace.start_of(k)), true]])
	ui.title(b, "Circuitos y fechas del club")
	ui.note(b, "Competición nivel %d   ·   %d victorias" % [Life.skill("racing"), int(Life.s.stats.get("race_wins", 0))], UITheme.TEXT)
	for id: String in Life.data.races:
		var r: Dictionary = Life.data.races[id]
		var ok := Life.events.open(id)
		ui.row(b, r.name, "%s · inscripción %s%s" % [PagesCity.TYPES.get(r.type, r.type), Life.money(r.fee), "" if ok else " · requiere Competición %d" % int(r.rep)], [["Ir", func() -> void: go(r.name, LifeEvents.RACE_AT[id]), true], ["Detalles", func() -> void: ui.open("race", {"id": id})]], null, Life.money(Life.events.prize(id)[0]))


func _weather(b: VBoxContainer, _a: Dictionary) -> void:
	ui.note(b, "Ahora: %s · %s" % [LifeUI.clima(), Life.SEASONS[Life.season()]], UITheme.TEXT, 28)
	ui.note(b, Life.aviso_lluvia(), UITheme.TEXT)
	b.add_child(Radar.new())
	ui.note(b, "Ahora en el país: " + ", ".join(Frentes.boletin().map(func(e: Array) -> String: return "%s %s" % [ShibuyaPlan.infos[e[0]].name if e[0] != "shibuya" else "Tokio", LifeUI.WEATHER_NAMES[e[1]].to_lower()])) + ".")
	for d in 4:
		var o := []
		for k: int in ([0, 2, 4, 6] if d else [0, 2, 4, 6].filter(func(q: int) -> bool: return q + 2 > int(Life.hour() / 3.0))):
			o.append("%s: %s" % [["madrugada", "mañana", "tarde", "noche"][k / 2], LifeUI.WEATHER_NAMES[Life.tiempo_en((Life.day() + d) * 1440.0 + k * 180.0 + 150.0)].to_lower()])
		ui.row(b, "Hoy" if d == 0 else Life.date_text(Life.day() + d), "   ".join(o))
	ui.note(b, "Cielo de noche", UITheme.TEXT, 28)
	for d in 4:
		ui.row(b, Life.date_text(Life.day() + d), _tonight(Life.day() + d))
	ui.note(b, "En el centro las luces tapan casi todas las estrellas. Para ver la Vía Láctea o una galaxia hay que alejarse: la costa, las afueras o el campo, con cielo despejado.")


func _al_hotel(n: String) -> void:
	for v: Dictionary in CityPlan.venues.values():
		if v.type == "hotel" and v.name == n:
			go(n, v.out)
			return


## Reservar una habitacion sin ir: hotel, noches y tipo. El total se ve antes de pagar.
func _hotel(b: VBoxContainer, a: Dictionary) -> void:
	var r := PagesCity.reserva()
	if not r.is_empty():
		ui.note(b, "Tu reserva", UITheme.TEXT, 28)
		var gratis: bool = Life.s.minutes < int(r.desde) * 1440.0 + 1080.0
		ui.row(b, r.n, "%s · %d %s desde el %s · código %s" % [PagesCity.PIEZAS[int(r.k)][0], int(r.noches), "noche" if int(r.noches) == 1 else "noches", Life.date_text(int(r.desde)), r.cod],
			[["Ir", func() -> void: _al_hotel(r.n), true], ["Cancelar", func() -> void:
				var x := PagesCity.cancela()
				Life.notify("Reserva cancelada", "Te devolvieron " + Life.money(x) if x > 0.0 else "Pasó el horario: no se devuelve el pago.")
				ui.refresh(), false]], null, Life.money(r.total))
		ui.note(b, "Podés cancelar sin costo hasta las 18:00 del día de llegada." if gratis else "Ya no se puede cancelar con devolución.")
		return
	var noches: int = a.get("noches", 1)
	var k: int = a.get("k", 0)
	var desde: int = Life.day() + int(a.get("en", 0))
	var otra := func(q: Dictionary) -> void:
		var n := {"app": "hotel", "noches": noches, "k": k, "en": a.get("en", 0)}
		n.merge(q, true)
		ui.open("phone", n)
	ui.note(b, "Reservando desde acá sale 10 % menos que en el mostrador. La habitación queda lista a cualquier hora.")
	ui.buttons(b, [0, 1, 2, 3].map(func(d: int) -> Array: return ["Hoy" if d == 0 else "Mañana" if d == 1 else Life.date_text(Life.day() + d), func() -> void: otra.call({"en": d}), int(a.get("en", 0)) == d]))
	ui.buttons(b, [1, 2, 3].map(func(n: int) -> Array: return ["%d %s" % [n, "noche" if n == 1 else "noches"], func() -> void: otra.call({"noches": n}), noches == n]))
	ui.buttons(b, range(3).map(func(i: int) -> Array: return [PagesCity.PIEZAS[i][0], func() -> void: otra.call({"k": i}), k == i]))
	var l := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.type == "hotel")
	var p := world.focus()
	l.sort_custom(func(v: Dictionary, w: Dictionary) -> bool: return p.distance_squared_to(v.out) < p.distance_squared_to(w.out))
	for v: Dictionary in l.slice(0, 12):
		var m := p.distance_to(v.out)
		ui.row(b, v.name, "A %s · salida el %s a las 11:00" % ["%d m" % int(m) if m < 1000.0 else "%.1f km" % (m / 1000.0), Life.date_text(desde + noches)], [["Reservar", func() -> void:
			if PagesCity.reservar(v.name, k, desde, noches):
				Life.notify("Reserva confirmada", "%s, desde el %s." % [v.name, Life.date_text(desde)], "good")
				ui.refresh(), true]], null, Life.money(PagesCity.tarifa(k, noches)))


## Luna y rarezas de la noche que empieza ese dia.
static func _tonight(d: int) -> String:
	var n := WorldSky.night_of(d)
	var o := [WorldSky.moon_name(d + 0.92)]
	if Life.tiempo_en(d * 1440.0 + 1350.0) not in ["clear", "partly", "wind"]:
		o.append("cielo tapado")
	else:
		if n.galaxy: o.append("se ve una galaxia")
		if n.meteors: o.append("lluvia de estrellas")
		if n.milky > 1.0: o.append("Vía Láctea muy brillante")
	return " · ".join(o)


func _calendar(b: VBoxContainer, _a: Dictionary) -> void:
	ui.note(b, Life.date_text(), UITheme.TEXT, 28)
	for id: String in Life.events.today():
		var e: Array = LifeEvents.KINDS[id]
		ui.row(b, e[0], "%s  %02d a %02d h" % [e[4], int(e[2]), int(e[3]) % 24], [["Ir", func() -> void: go(e[0], Life.events.position(id)), true]] if e[1] != "" else [])
	if not Life.s.job.is_empty():
		var j := Life.work.info(Life.s.job.id)
		ui.row(b, "Trabajo: " + j.name, "Turnos: " + Life.work.hours(Life.s.job.id))
	for e: Dictionary in Life.s.bills:
		ui.row(b, e.kind, "Vence " + Life.date_text(int(e.due)), [], null, Life.money(e.v))
	for l: Dictionary in Life.s.loans:
		ui.row(b, "Cuota: " + l.kind, Life.date_text(int(l.next)), [], null, Life.money(l.quota))
	ui.row(b, "Llegan las facturas de la semana", Life.date_text(Life.day() + 7 - Life.day() % 7))


func _msgs(b: VBoxContainer, _a: Dictionary) -> void:
	for m: Dictionary in Life.s.msgs:
		var bt := []
		if m.action.has("race"):
			bt = [["Ver", func() -> void: ui.open("race", {"id": m.action.race}), true]]
		elif m.action.has("go"):
			bt = [["Ir", func() -> void: go(LifeEvents.KINDS[m.action.go][0], Life.events.position(m.action.go)), true]]
		ui.row(b, m.from + ("" if m.read else "  ●"), "%s\n%s, %s" % [m.text, Life.date_text(int(float(m.at) / 1440.0)), Life.time_text(m.at)], bt)
		m.read = true


func _contacts(b: VBoxContainer, _a: Dictionary) -> void:
	ui.title(b, "Jugadores")
	for m: LifePages in ui._mods:
		if m is PagesFamily:
			m.players(b)
	ui.title(b, "Gente de la ciudad")
	for id: String in Life.data.npcs:
		var n: Dictionary = Life.data.npcs[id]
		var r := Life.social.rec(id)
		var pl := Life.social.place(id)
		ui.row(b, n.name if r.met else "Alguien por conocer", "%s · %s · amistad %d · %s" % [n.role, Life.social.stage(id), int(r.f), "ahora en " + CityPlan.venues[pl.venue].name if not pl.is_empty() else "en su casa"], [["Ir", func() -> void: go(CityPlan.venues[pl.venue].name, CityPlan.venues[pl.venue].out), true]] if not pl.is_empty() else [])


func _missions(b: VBoxContainer, _a: Dictionary) -> void:
	for m: Dictionary in Life.missions.all():
		var d := Life.missions.done(m.id)
		if d or m == Life.missions.current() or m in Life.missions.side():
			var sigue: bool = not d and m.id == Life.missions.tracked().get("id", "")
			var o := [] if d else [["Siguiendo" if sigue else "Marcar", func() -> void: ui.track(m), not sigue]]
			ui.row(b, m.name + ("  ✓" if d else ""), m.text + ("" if d else "\n" + Life.missions.how(m, world.focus())), o, null, "" if d else "%d/%d" % [Life.missions.count(m), int(m.count)])



## Episodios: por donde va, seguir o volver a jugar, el album de fotos y, despues del final, llamar a Akari.
func _story(b: VBoxContainer, a: Dictionary) -> void:
	var run := world.story
	if a.get("album", false):
		_album(b)
		return
	if a.get("ropa", "") != "":
		_ropa(b, a)
		return
	ui.row(b, "Cuaderno de misiones", "Todos los episodios y las crónicas, paso por paso, con guías de cómo se hace y cómo llegar.", [["Abrir", func() -> void:
		ui.close()
		ui.open("cuaderno"), true]])
	if run.on:
		var who := " · con " + run.mate_name() if run.mate else ""
		ui.row(b, "Ahora: " + run.ch.name + who, run.text(), [["Ver en el mapa", func() -> void:
			var m := run.marks()
			if not m.is_empty():
				go(run.ch.name, m[0][1]), true], ["Dejar para después", act(func() -> void: run.quit())]])
	var r := Life.story.rec()
	if Life.story.over():
		ui.row(b, "Akari", "Está libre hoy. Dice que ya terminó la lista y que quiere empezarla de nuevo.", [["Que vuelva a casa" if r.llamada else "Llamarla", act(func() -> void:
			r.llamada = not r.llamada
			Life.touch()), not r.llamada]])
		ui.row(b, "La escena final", "Volver a verla, con los créditos." if Life.s.get("final", false) else "Lo que Akari nunca contó, y los créditos.", [["Ver", func() -> void:
			ui.close()
			Game.change_scene("res://scenes/final.tscn"), not Life.s.get("final", false)]])
	if Estilo.anime:
		ui.row(b, "Ropa y peinado", "Vos y Akari: elegí qué se ponen, el corte y el color de pelo.", [["Elegir", func() -> void: ui.open("phone", {"app": "story", "ropa": "yo"}), true]])
	if not r.fotos.is_empty():
		ui.row(b, "Álbum de Akari", "%d de %d lugares" % [r.fotos.size(), Life.story.chapters().size()], [["Ver", func() -> void: ui.open("phone", {"app": "story", "album": true}), true]])
	var f := run.mate_ready()
	if f:
		ui.note(b, "%s está cerca: pueden jugar los episodios de a dos." % world.net.friends[f].name)
	for c: Dictionary in Life.story.chapters():
		var d := Life.story.done(c.id)
		for q: Array in ACTOS:
			if int(q[0]) == int(c.n):
				ui.title(b, q[1])
		if not Life.story.open(c):
			ui.row(b, "Episodio %d · ???" % int(c.n), "Se abre al terminar el anterior")
			break
		ui.row(b, "Episodio %d · %s%s" % [int(c.n), c.name, "  ✓" if d else ""], "%s · %s" % [c.zone, c.text], _story_buttons(c, d, f), null, Life.money(float(c.reward)))
	if not Life.story.side().is_empty():
		ui.title(b, "Crónicas")
	for c: Dictionary in Life.story.side():
		var d := Life.story.done(c.id)
		if Life.story.open(c):
			ui.row(b, c.name + ("  ✓" if d else ""), "%s · %s" % [c.zone, c.text], _story_buttons(c, d, f), null, Life.money(float(c.reward)))
	if Life.story.over() and not run.on:
		var red: bool = r.red
		ui.row(b, "La noche roja", "Volver a ver el cielo de aquella noche.", [["Apagar" if red else "Encender", func() -> void:
			r.red = not red
			world.sky.omen_to = 0.0 if red else 1.0
			Life.touch()
			ui.refresh(), true]])


const ACTOS := [[1, "Acto 1 · La chica que nadie ve"], [7, "Acto 2 · Lo que guardan las montañas"], [16, "Acto 3 · Mil puertas rojas"], [22, "Acto 4 · El mar en silencio"], [26, "Acto 5 · La nieve no hace ruido"], [31, "Acto 6 · La segunda noche roja"]]


const ROPERO := ["yo", "akari"]      ## a quienes se les elige ropa y peinado


var _ropero_en := ""
var _ropero_y := 0
## El guardarropa de alguien de la historia: lo suyo, los conjuntos del juego, las prendas compradas, los cortes de pelo y su color.
func _ropa(b: VBoxContainer, a: Dictionary) -> void:
	var who: String = a.ropa
	var c := Life.story.cast(who)
	var pelo: bool = a.get("pelo", false)
	var va := func(quien: String, p: bool) -> void: ui.open("phone", {"app": "story", "ropa": quien, "pelo": p})
	ui.buttons(b, ROPERO.map(func(k: String) -> Array: return ["Vos" if k == "yo" else Life.story.cast(k).name, va.bind(k, pelo), k == who]))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(PagesFamily.Preview.new(Human.create(StoryRun.look_of(who)), 470.0, 0.72).encuadra(1.36 if pelo else 0.86, 2.0 if pelo else 3.95))
	b.add_child(h)
	# La figura queda fija de un lado y lo que se elige corre del otro: se ve como queda sin subir y bajar
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size.y = 470.0
	h.add_child(sc)
	b = VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 10)
	sc.add_child(b)
	var donde := "%s %s" % [who, pelo]
	if _ropero_en != donde: _ropero_y = 0
	_ropero_en = donde
	sc.set_deferred("scroll_vertical", _ropero_y)
	sc.get_v_scroll_bar().value_changed.connect(func(y: float) -> void: if sc.is_inside_tree() and sc.get_v_scroll_bar().max_value > sc.size.y: _ropero_y = int(y))
	ui.buttons(b, [["Ropa", va.bind(who, false), not pelo], ["Corte y color", va.bind(who, true), pelo]])
	var cambio := func(f: Callable) -> Callable: return act(func() -> void:
		f.call()
		if who == "akari":
			world.story.comp.cambiarse()
		Life.touch())
	if who == "yo":
		var soy := Gente.prota(Life.s.look)
		ui.buttons(b, Gente.PROTA.map(func(k: String) -> Array: return [Gente.LISTA[k].name, cambio.call(Life.story.encarnar.bind(k)), k == soy]))
		if Look.hero(Life.s.look) != "":
			ui.note(b, "Elegí a Ella o a Él para cambiar la ropa y el corte.")
			return
	var hoy := Life.story.ropa(who)
	if pelo:
		_cortes(b, who, c, hoy, cambio)
		return
	var suyo: String = c.get("a_body", "")
	var l: Array = [suyo] if suyo != "" else []
	l.append_array((Look.ANIME_F if c.sex == "f" else Look.ANIME_M).filter(func(k: String) -> bool: return k != suyo))
	for id: String in Life.data.clothes:
		var p: Dictionary = Life.data.clothes[id]
		if p.has("cuerpo") and p.get("sex", c.sex) == c.sex and p.cuerpo != suyo and Life.bag.owns_clothes(id):
			l.append(p.cuerpo)
	for k: String in l:
		var puesto: bool = k == hoy.get("a_body", suyo)
		ui.row(b, Look.ROPA[k].name if Look.ROPA.has(k) else Look.ANIME_BODY_NAMES[k], "Lo suyo" if k == suyo else "", [["Puesto" if puesto else "Usar", cambio.call(Life.story.vestir.bind(who, k)), puesto]])
	if who == "akari":
		ui.note(b, "En algún episodio lleva puesto lo que cuenta el relato.")


func _cortes(b: VBoxContainer, who: String, c: Dictionary, hoy: Dictionary, cambio: Callable) -> void:
	var suyo: String = c.get("a_hair", "")
	var ahora: String = hoy.get("a_hair", suyo)
	var color := int(hoy.get("hair", c.get("hair", 0)))
	if ahora == suyo:
		ui.note(b, "Con el peinado de siempre va su color de siempre. Elegí otro corte para teñirlo.")
	else:
		var h := HFlowContainer.new()
		h.add_theme_constant_override("h_separation", 10)
		h.add_theme_constant_override("v_separation", 10)
		b.add_child(h)
		var tonos: Array = Look.ANIME_HAIRS + Look.HAIRS.slice(Look.ANIME_HAIRS.size())
		for i in tonos.size():
			var q := Button.new()
			q.custom_minimum_size = Vector2(52, 52)
			q.focus_mode = Control.FOCUS_NONE
			q.mouse_filter = Control.MOUSE_FILTER_PASS
			for s: String in ["normal", "hover", "pressed"]:
				q.add_theme_stylebox_override(s, UITheme.box((tonos[i] as Color).linear_to_srgb(), 26, 4 if i == color else 0, UITheme.ACCENT, Vector2.ZERO))
			q.pressed.connect(cambio.call(Life.story.peinar.bind(who, ahora, i)))
			h.add_child(q)
	var l: Array = [suyo] if suyo != "" else []
	l.append_array(Look.ANIME_HAIR.filter(func(k: String) -> bool: return k != suyo and not k in Look.PELO_PROPIO))
	for k: String in l:
		ui.row(b, Look.ANIME_HAIR_NAMES[k], "Lo suyo" if k == suyo else "", [["Puesto" if k == ahora else "Usar", cambio.call(Life.story.peinar.bind(who, k, color)), k == ahora]])


## Las fotos que se sacaron en cada lugar. Con el correr de la historia, algunas se van borrando.
func _album(b: VBoxContainer) -> void:
	ui.title(b, "Álbum de Akari")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	b.add_child(g)
	var i := 0
	for q: Dictionary in Life.story.rec().fotos:
		var v := VBoxContainer.new()
		g.add_child(v)
		var t := TextureRect.new()
		t.custom_minimum_size = Vector2(300, 150)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var ruta := StoryRun.foto_de(q.id)
		var im: Image = Image.load_from_file(ruta) if FileAccess.file_exists(ruta) else null
		if im == null:
			im = Image.create(16, 8, false, Image.FORMAT_RGB8)
			im.fill(Color(0.93, 0.86, 0.78))
		t.texture = ImageTexture.create_from_image(im)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/foto_recuerdo.gdshader")
		m.set_shader_parameter("olvido", Life.story.borrosa(i))
		t.material = m
		v.add_child(t)
		var l := UITheme.label(String(q.pie), 17, UITheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 300
		v.add_child(l)
		i += 1


func _story_buttons(c: Dictionary, d: bool, f: int) -> Array:
	if world.story.on and world.story.ch.id == c.id:
		return []
	var o := [["Marcar", func() -> void: go(c.name, LifeStory.place(c.at)), not d]]
	if not world.story.on and LifeStory.place(c.at).distance_to(world.focus()) > 250.0:
		o.append(["Ir con Ren", func() -> void: world.story.con_ren(c)])
	o.append(["Jugar otra vez" if d else "Empezar", func() -> void:
		ui.close()
		world.story.start(c, 0)])
	if f:
		o.append(["De a dos", func() -> void:
			ui.close()
			world.story.invite(c, f)])
	return o


## Servicios por telefono.
func _help(b: VBoxContainer, _a: Dictionary) -> void:
	var c := world.fleet.rec() if world.fleet.driving else Life.garage.current()
	if not c.is_empty() and not c.get("job", false):
		var u := str(int(c.uid))
		var ws: Dictionary = CityPlan.venues.workshop_0
		ui.row(b, "Grúa al taller", Life.garage.title(c), [["Pedir", func() -> void:
			if world.fleet.uid == u:
				world.leave_car(true)
			if Life.bank.pay(80.0, "Grúa"):
				world.fleet.place_near(u, ws.out)
				ui.close()
				Life.notify("Grúa en camino", "%s ya está en %s." % [Life.garage.title(c), ws.name], "good"), true]], null, "¥12.000")
		if Life.garage.spec(c.model).fuel != "eléctrico":
			ui.row(b, "Combustible a domicilio", "10 litros donde esté el auto", [["Pedir", act(func() -> void:
				if Life.bank.pay(38.0, "Asistencia: combustible"):
					c.fuel = minf(float(c.fuel) + 10.0, float(Life.garage.spec(c.model).tank))
					Life.advance(15.0)
					Life.notify("Listo", "Te cargaron 10 litros.", "good")), true]], null, "¥5.700")
		else:
			ui.row(b, "Recarga de emergencia", "15 kWh donde esté el auto", [["Pedir", act(func() -> void:
				if Life.bank.pay(45.0, "Asistencia: recarga"):
					c.fuel = minf(float(c.fuel) + 15.0, float(Life.garage.spec(c.model).tank))
					Life.advance(25.0)), true]], null, "¥6.750")
		ui.row(b, "Lavado a domicilio", "", [["Pedir", act(func() -> void:
			if Life.garage.wash(c, true):
				world.fleet.refresh_visual(u)), true]], null, "¥4.200")
	ui.row(b, "Taxi", "Hasta el destino marcado en el mapa", [["Pedir", func() -> void: (ui._mods[2] as PagesCity).taxi(world.target), true]])
	ui.row(b, "Médico a domicilio", "Salud completa", [["Llamar", act(func() -> void:
		if Life.bank.pay(120.0, "Médico a domicilio"):
			Life.s.needs.health = 100.0
			Life.advance(30.0)), true]], null, "¥18.000")
	ui.row(b, "Limpieza del hogar", "Sube la comodidad y la higiene", [["Contratar", act(func() -> void:
		if Life.bank.pay(35.0, "Servicio de limpieza"):
			Life.needs.add("comfort", 25.0)
			Life.needs.add("hygiene", 10.0)
			Life.needs.add("stress", -8.0)), true]], null, "¥5.250")
	var hs := CityPlan.refuge(world.focus(), ["hospital", "clinic", "pharmacy"])
	ui.row(b, "Hospital más cercano", hs.name, [["Ir", func() -> void: go(hs.name, hs.out)]])


func _friends(b: VBoxContainer, a: Dictionary) -> void:
	var n := world.net
	n.search()
	if not n.changed.is_connected(_net_changed):
		n.changed.connect(_net_changed)
	ui.note(b, "Recorré la ciudad con hasta 3 amigos, desde el teléfono o la PC. Cada uno conserva su partida: se ven, se saludan y manejan juntos.")
	match n.state:
		"host" when n.code != "":
			ui.row(b, "Tu sala:  " + n.code, "Pasales este código. Entra solo quien lo tenga.", [["Copiar", func() -> void:
				DisplayServer.clipboard_set(n.code)
				Life.notify("Código copiado", n.code, "good"), true], ["Cerrar", n.stop]])
		"guest", "joining" when n.code != "":
			ui.row(b, "En la sala " + n.code if n.state == "guest" else "Conectando con la sala %s…" % n.code, "", [["Salir", n.stop]])
		"host":
			ui.row(b, "Tu ciudad está abierta", "Dirección para entrar a mano: " + NetPlay.address(), [["Cerrar", n.stop]])
		"guest", "joining":
			ui.row(b, "Conectado" if n.state == "guest" else "Conectando…", "", [["Salir", n.stop]])
		_:
			if NetPlay.relay_url() != "":
				ui.title(b, "Por internet")
				ui.buttons(b, [["Crear una sala", n.open_room, true]])
				ui.field(b, a.get("code", ""), "Código de 6 letras", func(t: String) -> void: ui.args["code"] = t, 8)
				ui.buttons(b, [["Entrar a la sala", func() -> void: n.join_room(String(ui.args.get("code", "")))]])
				ui.title(b, "En el mismo Wi-Fi")
			ui.buttons(b, [["Abrir mi ciudad", n.host, true]])
			if n.found.is_empty():
				ui.note(b, "Buscando ciudades abiertas cerca… Si no aparece ninguna, escribí la dirección que muestra el otro teléfono.")
			for ip: String in n.found:
				ui.row(b, n.found[ip], ip, [["Entrar", func() -> void: n.join(ip), true]])
			ui.field(b, a.get("ip", ""), "192.168.0.12", func(t: String) -> void: ui.args["ip"] = t, 15)
			ui.buttons(b, [["Entrar con dirección", func() -> void: n.join(String(ui.args.get("ip", "")).strip_edges())]])
	for id: int in n.friends:
		var f: Dictionary = n.friends[id]
		ui.row(b, f.name, "manejando" if f.car else "a pie", [["Mandar dinero", func() -> void: set_arg("pay", 0 if a.get("pay", 0) == id else id), a.get("pay", 0) == id], ["Ir", func() -> void:
			if f.to != Vector3.INF:
				go(f.name, f.to)]])
		if a.get("pay", 0) == id:
			pay_box(b, id)
	if n.state in ["host", "guest"]:
		ui.buttons(b, [["Saludar", func() -> void: _emote("wave")], ["Bailar", func() -> void: _emote("dance")], ["Aplaudir", func() -> void: _emote("clap")]])


## Montos rapidos y uno a eleccion para alguien conectado.
func pay_box(b: VBoxContainer, id: int) -> void:
	ui.note(b, "Para %s. Tenés %s." % [world.net.friends[id].name, Life.money(Life.bank.total())], UITheme.TEXT)
	ui.buttons(b, [10000.0, 100000.0, 1000000.0, 10000000.0].map(func(y: float) -> float: return Life.yen(y)).map(func(v: float) -> Array: return [Life.money(v), act(func() -> void: world.net.send_money(id, v))]))
	var send: Array[Button] = []
	var e := ui.field(b, String(ui.args.get("sum", "")), "Otro monto", func(t: String) -> void:
		ui.args["sum"] = t
		send[0].text = "Enviar " + Life.money(amount(t))
		send[0].disabled = amount(t) <= 0.0, 13)
	e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var v0 := amount(e.text)
	var h := ui.buttons(b, [["Enviar " + Life.money(v0), act(func() -> void:
		if world.net.send_money(id, amount(String(ui.args.get("sum", "")))):
			ui.args["sum"] = ""), true]])
	send.append(h.get_child(0))
	send[0].disabled = v0 <= 0.0


## "1.500.000" o "1500000" yenes -> lo mismo en la unidad de las cuentas. Lo que va despues de la coma no cuenta.
static func amount(t: String) -> float:
	var o := ""
	for c in t.get_slice(",", 0):
		if c.is_valid_int():
			o += c
	return minf(Life.yen(float(o)), NetPlay.SEND_MAX) if o != "" else 0.0


func _emote(k: String) -> void:
	ui.close()
	world.net.emote(k)


func _net_changed() -> void:
	if ui.page == "phone" and ui.args.get("app", "") in ["friends", "duo"]:
		ui.refresh()


# ---------------------------------------------------------------- vivir de a dos

func _duo(b: VBoxContainer, a: Dictionary) -> void:
	var n := world.net
	var q := n.duo
	for sg: Signal in [n.changed, q.changed]:
		if not sg.is_connected(_net_changed):
			sg.connect(_net_changed)
	var l := Life.duo
	if not l.on():
		ui.note(b, "Para vivir juntos: 1) los dos en el mismo Wi-Fi (o uno comparte internet), 2) uno abre su ciudad en la app Amigos y el otro entra, 3) acá o al acercarse, uno propone y el otro acepta.")
		for id: int in q.peers:
			if not n.friends.has(id):
				continue
			var bt := [["Vivir juntos", q.ask.bind(id, "casa")]]
			if q.romance_ok(id):
				bt.push_front(["Ser pareja", q.ask.bind(id, "pareja"), true])
			ui.row(b, n.friends[id].name, "En la ciudad ahora", bt)
		if q.peers.is_empty():
			ui.buttons(b, [["Abrir la app Amigos", func() -> void: ui.open("phone", {"app": "friends"}), true]])
		return
	var d := l.d()
	var on := q.online()
	ui.row(b, d.name, "%s desde el día %d · %s" % [l.title(), int(d.since) + 1, "conectado" if on else "sin conexión: lo que cambies se une cuando se encuentren"], [] if on else [["Conectar", func() -> void: ui.open("phone", {"app": "friends"}), true]])
	ui.bar(b, l.level(), float(d.bond), Color("d0446e"))
	var tab: String = a.get("tab", "home")
	ui.tabs(b, [["home", "Casa"], ["perm", "Permisos"], ["pot", "Cuenta conjunta"], ["plan", "Salidas y regalos"], ["cars", "Autos"]], tab, func(t: String) -> void: set_arg("tab", t))
	match tab:
		"home":
			ui.note(b, "Las casas que compartas aparecen también en la partida de %s, con los mismos muebles. Pueden decorar a la vez y verse mover las cosas." % d.name)
			for id: String in Life.s.props:
				var g := l.guest(id)
				if not g and Life.estate.rec(id).get("let", false):
					continue
				var sh := l.shared(id)
				var btn := []
				if g:
					btn.append(["Es mi casa" if Life.s.home == id else "Mudarme", act(func() -> void: Life.s.home = id), Life.s.home != id, not l.can("enter")])
				else:
					btn.append(["Dejar de compartir" if sh else "Compartir", act(func() -> void:
						world.insides.home_records(id)
						l.share(id, not sh)
						if not sh:
							l.give("enter", true)
						q.push()), not sh])
				btn.append(["Ir", func() -> void: go(Life.estate.info(id).name, Life.estate.door(id))])
				ui.row(b, Life.estate.info(id).name, ("De " + d.name) if g else ("Compartida" if sh else "Solo tuya"), btn)
			ui.buttons(b, [["Dejar de vivir juntos", func() -> void: ui.choose("¿Seguro?", "Cada uno conserva sus casas y la mitad de la cuenta conjunta.", [["Sí, separarnos", act(func() -> void:
				if world.insides.at != "" and l.guest(world.insides.at):
					Life.notify("Salí primero de su casa", "", "warn")
					return
				q.leave())]])]])
		"perm":
			var all := true
			for k: String in LifeDuo.PERMS:
				all = all and l.gives(k)
			ui.row(b, "Darle permiso para todo", "%s puede hacer lo mismo que vos" % d.name, [["Quitar todo" if all else "Dar todo", act(func() -> void: l.give("all", not all)), not all]])
			for k: String in LifeDuo.PERMS:
				ui.row(b, LifeDuo.PERMS[k][0], LifeDuo.PERMS[k][1], [["Permitido" if l.gives(k) else "Permitir", act(func() -> void: l.give(k, not l.gives(k))), l.gives(k)]], null, "Te lo dio" if l.can(k) else "")
			ui.note(b, "“Te lo dio” marca los permisos que %s te dio a vos." % d.name)
		"pot":
			ui.row(b, "Saldo conjunto", "Los dos depositan; retira quien tenga permiso", [], null, Life.money(l.pot()))
			for m in [50, 200, 1000, 5000]:
				ui.row(b, Life.money(m), "", [["Depositar", act(func() -> void: l.put_in(m)), true, Life.s.cash + Life.s.bank < m], ["Retirar", act(func() -> void: l.take_out(m)), false, not l.can("money") or l.pot() < m]])
		"plan":
			if not on:
				ui.note(b, "Conéctense para invitar y hacer regalos.")
				return
			ui.title(b, "Invitar a salir")
			for t: String in DuoNet.DATES:
				var v := CityPlan.nearest_venue(world.focus(), t)
				if not v.is_empty():
					var op := CityPlan.open_now(v, Life.hour())
					ui.row(b, DuoNet.DATES[t], v.name if op else v.name + " · cerrado ahora", [["Invitar", func() -> void:
						ui.close()
						q.plan_date(v.id), true, not op]])
			ui.title(b, "Regalar algo de tu mochila")
			var box: Array = Life.bag.box("player")
			for i in box.size():
				var it: Dictionary = Life.data.items[box[i].id]
				ui.row(b, it.name, "×%d" % int(box[i].n), [["Regalar", act(func() -> void: q.gift_item(i)), box[i].id == "flowers"]], ui.icons.rect("item", it.mesh, 52))
			ui.title(b, "Mandar dinero")
			pay_box(b, q.partner())
		"cars":
			if not l.can("cars"):
				ui.note(b, "%s todavía no te dio permiso para manejar sus vehículos." % d.name)
			elif d.cars.is_empty():
				ui.note(b, "%s no tiene vehículos por ahora." % d.name)
			for i in (d.cars.size() if l.can("cars") else 0):
				ui.row(b, d.cars[i].name, "", [["Pedir prestado", func() -> void:
					ui.close()
					q.borrow(i), true]])
			if world.fleet.borrowed_why == "duo" and not world.fleet.borrowed.is_empty():
				ui.buttons(b, [["Devolver el auto prestado", act(world.fleet.return_borrowed)]])


## Armas, municion y elemento de los poderes. Llega al instante.
func _arms(b: VBoxContainer, _a: Dictionary) -> void:
	var ar := world.arsenal
	var d := Arsenal.data()
	ui.note(b, "Se usan solo en la calle. Mantené apretado el botón de armas para abrir la rueda. Disparar o golpear trae a la policía.")
	var h := Look.hero(Life.s.look)
	if Powers.KITS.has(h):
		var k: Dictionary = Powers.KITS[h]
		ui.row(b, "Poderes: " + k.name, "%s · %s · %s" % [k.p[0][1], k.p[1][1], k.p[2][1]], [["Usar", func() -> void: _take("poderes"), true]])
	else:
		for e: String in Powers.ELEMENTS:
			var k: Dictionary = Powers.KITS[e]
			var on: bool = d.el == e
			ui.row(b, "Elemento: " + k.name, "%s · %s · %s" % [k.p[0][1], k.p[1][1], k.p[2][1]], [["Quitar" if on else "Elegir", func() -> void:
				d.el = "" if on else e
				ar.changed.emit()
				if d.el != "":
					d.cur = "poderes"
				ui.open("phone", {"app": "arms"}), not on]])
	for n: String in Arsenal.SHOP:
		var s: Dictionary = Arsenal.LIST[n]
		var own: bool = d.own.has(n)
		var pic := TextureRect.new()
		var at := AtlasTexture.new()
		at.atlas = ArmsWheel.sheet()
		at.region = Rect2(0, s.row * 128, 256, 128)
		pic.texture = at
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(112, 56)
		var btns := []
		if own:
			btns.append(["Usar", func() -> void: _take(n), true])
			if s.has("ammo"):
				btns.append(["+%d balas · %s" % [s.ammo[0], Life.money(s.ammo[1])], func() -> void:
					if not ar.buy_ammo(n):
						Life.notify("No se pudo", "No alcanza la plata o ya llevás el máximo.", "bad")
					ui.open("phone", {"app": "arms"}), false])
		elif Arsenal.allowed(n):
			btns.append(["Comprar · " + Life.money(s.price), func() -> void:
				if ar.buy(n):
					AudioManager.ui("lock", -6.0)
				else:
					Life.notify("No alcanza la plata", s.name, "bad")
				ui.open("phone", {"app": "arms"}), true])
		ui.row(b, "%s  %s" % [s.name, s.jp], ("%d cargadas y %d de reserva" % [int(d.mag.get(n, 0)), int(d.own[n])] if s.has("ammo") else "Tuya") if own else ("Solo para mayores de 18" if not Arsenal.allowed(n) else "Cuerpo a cuerpo" if s.get("melee", false) else "%d tiros por cargador" % s.mag), btns, pic)


func _school(b: VBoxContainer, _a: Dictionary) -> void:
	var cs := Life.campus
	var v: Dictionary = CityPlan.venues[cs.near(world.focus())]
	var n := cs.now()
	if not cs.enrolled():
		ui.note(b, "%s · %s. Clases de lunes a viernes de 8:30 a 14:10 y clubes hasta las 16. Te anotás en la secretaría%s." % [v.name, cs.level(), "" if Look.years(Life.s.look) < 18 else " (matrícula %s)" % Life.money(LifeCampus.FEE)])
		ui.buttons(b, [["Ir con GPS", func() -> void: go(v.name, v.out), true]])
		return
	var c := cs.d()
	ui.note(b, "%s · ahora: %s · promedio %.1f · faltas %d" % [cs.level(), LifeCampus.NAMES[n.kind], cs.average(), int(c.missed)])
	ui.buttons(b, [["Ir con GPS", func() -> void: go(v.name, v.out), true]])
	if cs.school_day():
		for i in 3:
			var s: Dictionary = Life.data.campus.subjects[cs.subject(i)]
			ui.row(b, "%s  %s  %s" % [["8:30", "10:20", "12:40"][i], s.name, s.jp], "Examen semanal" if cs.exam() and i == 2 else "Presente" if cs.attended(i) else "Ahora" if n.i == i else "", [])
	else:
		ui.note(b, "Hoy no hay clases.")
	for k: String in Life.data.campus.subjects:
		if c.marks.has(k):
			ui.row(b, Life.data.campus.subjects[k].name, "Promedio %.1f" % float(c.marks[k]), [])
	var club: Array = Life.data.campus.clubs.filter(func(q: Dictionary) -> bool: return q.id == c.club)
	ui.row(b, "Club: " + (club[0].name + "  " + club[0].jp if not club.is_empty() else "ninguno todavía"), "De 14:10 a 16:00", [["Cambiar", func() -> void:
		c.club = ""
		ui.open("phone", {"app": "school"})]] if not club.is_empty() else [])
	for p: Dictionary in Life.data.campus.pals:
		if cs.pal(p.id) > 0.0:
			ui.row(b, p.name, "%s · amistad %d de 100" % [p.role, int(cs.pal(p.id))], [])


func _take(n: String) -> void:
	ui.close()
	world.arsenal.choose(n)

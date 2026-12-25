class_name PagesHome
extends LifePages
## Propiedades, sueño, domotica, garaje de casa, mascotas y apariencia.


func realty(a: Dictionary) -> void:
	if a.has("id"):
		_prop(a)
		return
	var tab: String = a.get("tab", a.zone if ShibuyaPlan.infos.has(a.get("zone", "")) else "sale")
	var off := Life.events.discount("property")
	var b := ui.panel("Inmobiliaria Horizonte", "Índice del mercado: %d %%" % int(Life.s.index.property * 100.0) + ("   ·   Remate de hoy: 8 % menos" if off < 1.0 else ""))
	ui.tabs(b, [["sale", "Todo"], ["flat", "Departamentos"], ["house", "Casas"], ["lux", "De lujo"]] + ShibuyaPlan.WARDS.keys().map(func(w: String) -> Array: return [w, "En " + ShibuyaPlan.WARDS[w].name]) + ShibuyaPlan.far_ids().map(func(w: String) -> Array: return [w, "En " + ShibuyaPlan.infos[w].name]) + [["own", "Terrenos"], ["mine", "Mis propiedades"]], tab, func(t: String) -> void: set_arg("tab", t))
	var ids: Array = CityPlan.properties.keys()
	ids.sort_custom(func(x: String, y: String) -> bool: return CityPlan.properties[x].price < CityPlan.properties[y].price)
	var n := 0
	for id: String in ids:
		var i: Dictionary = CityPlan.properties[id]
		var mine := Life.estate.mine(id)
		var own: bool = i.template == "own"
		if tab == "mine" != mine or (ShibuyaPlan.infos.has(tab) and i.get("zone", "") != tab) or (tab == "flat" and i.kind != "flat") or (tab == "house" and (i.kind != "house" or own)) or (tab == "own" and not own) or (tab == "lux" and i.template not in ["penthouse", "mansion", "villa", "duplex"]):
			continue
		n += 1
		if n > 90:      # con todas las ciudades son cientos: el resto se ve por ciudad
			continue
		var s := Life.estate.spec(id)
		ui.row(b, i.name, _about(id, s), [["Ver", func() -> void: set_arg("id", id), true]], null, ("Tuya" if Life.estate.owned(id) else "Alquilada") if mine else Life.money(Life.estate.price(id) * off))
	if n > 90:
		ui.note(b, "Y %d más: elegí una ciudad arriba para verlas." % (n - 90))
	if n == 0:
		ui.note(b, "No hay nada en esta lista.")


func _about(id: String, s: Array) -> String:
	var i: Dictionary = CityPlan.properties[id]
	if s[0] == 0:
		return "Terreno de 20 × 16 m · %s · para diseñar tu casa" % i.district
	return "%s · %s · %s · %d m² · %d amb. · %d baño%s%s" % [LifeEstate.KIND[i.template] if i.template != "own" else "Diseño propio", HomeStyles.get_style(Life.estate.plan(id).style).name, i.district, s[0], s[1], s[2], "" if s[2] == 1 else "s", " · piso %d" % int(i.floor) if i.kind == "flat" else ""]


func _prop(a: Dictionary) -> void:
	var id: String = a.id
	var i: Dictionary = CityPlan.properties[id]
	var s := Life.estate.spec(id)
	var off := Life.events.discount("property")
	var p := Life.estate.price(id) * off
	var b := ui.panel(i.name, i.address, 0.55, func() -> void:
		ui.args.erase("id")
		ui.refresh())
	ui.note(b, _about(id, s) + (". Garaje para %d." % s[3] if s[3] > 0 and s[0] > 0 else "."), UITheme.TEXT, 23)
	var bt := [["Ir con GPS", func() -> void: go(i.name, Life.estate.door(id))]]
	if not Life.estate.mine(id):
		bt.push_front(["Visitar", func() -> void:
			if i.kind == "flat":
				ui.close()
				world.actions._ride(id, "visit")
			else:
				world.insides.visiting = id
				go(i.name, i.entry)
				Life.notify("La puerta está abierta", "Podés recorrer la casa.")])
		ui.row(b, "Comprar al contado", "Escritura inmediata", [["Comprar", _own.bind(id, false, off), true]], null, Life.money(p))
		ui.row(b, "Hipoteca", "Anticipo %s y 40 cuotas de %s cada 3 días" % [Life.money(p * 0.2), Life.money(Life.bank.quote(p * 0.8, 40, true))], [["Solicitar", _own.bind(id, true, off)]])
		ui.row(b, "Alquilar", "Se factura cada semana", [["Alquilar", act(func() -> void: Life.estate.rent(id))]], null, Life.money(Life.estate.rent_price(id)))
	else:
		if Life.duo.guest(id):
			ui.note(b, "Es de %s y la comparten. Las cuentas las paga quien la compró." % Life.duo.d().name)
			ui.buttons(b, [["Usar como mi casa", act(func() -> void: Life.s.home = id), true], ["Cómo llegar", func() -> void: go(i.name, Life.estate.door(id))]])
			return
		var r := Life.estate.rec(id)
		ui.note(b, "Comodidad %d   ·   %d muebles   ·   %s" % [int(Life.estate.comfort(id)), r.furniture.size(), "residencia principal" if Life.s.home == id else "otra propiedad"])
		if Life.s.home != id and Life.estate.has_key(id):
			bt.append(["Usar como residencia", act(func() -> void: Life.s.home = id)])
		if r.owner:
			bt.append(["Dejar de alquilar" if r.let else "Poner en alquiler · %s/semana" % Life.money(Life.estate.rent_price(id) * 0.9), act(func() -> void: Life.estate.let_out(id, not r.let))])
			bt.append(["Vender · " + Life.money(Life.estate.sale_price(id)), func() -> void:
				ui.choose("¿Vender %s?" % i.name, "Se cancela la hipoteca si queda saldo.", [["Sí, vender", func() -> void:
					if Life.estate.sell(id):
						ui.args.erase("id")
					ui.refresh()]])])
		else:
			bt.append(["Dejar el alquiler", act(func() -> void:
				if Life.estate.leave_rental(id):
					ui.args.erase("id"))])
			ui.row(b, "Comprarla", "", [["Comprar", _own.bind(id, false, off), true]], null, Life.money(p))
		if world.insides.at == id:
			bt.push_front(["Decorar", ui.decorate, true])
		if i.template == "own":
			bt.push_front(["Construir mi casa" if Life.estate.empty_lot(id) else "Rediseñar la casa", ui.build_home.bind(id), Life.estate.empty_lot(id)])
		if not Life.estate.empty_lot(id):
			bt.append(["Cambiar de estilo · " + Life.money(Life.estate.restyle_price(id)), _restyle.bind(id)])
	ui.buttons(b, bt)


func _restyle(id: String) -> void:
	var o := []
	var now: String = Life.estate.plan(id).style
	for k: String in HomeStyles.S:
		if k != now:
			o.append([HomeStyles.S[k].name, func() -> void:
				if Life.bank.pay(Life.estate.restyle_price(id), "Reforma: " + Life.estate.info(id).name):
					ui.close()
					await ui.fade(func() -> void:
						Life.estate.restyle(id, k)
						world.insides.rebuild(id)
						if world.insides.at == id:
							var it := world.insides.current()
							if it and not it.stand_ok(world.walker.global_position):
								world.walker.place(it.door_spot(), it.global_rotation.y)
						world.net.duo.push(), 0.8)
					Life.notify("Casa redecorada", "Estilo %s. Lo que habías comprado está en el depósito." % HomeStyles.S[k].name.to_lower(), "good")
					Life.save_game()])
	ui.choose("Cambiar de estilo", "Renueva pisos, paredes, aberturas y muebles.", o)


func _own(id: String, fin: bool, off: float) -> void:
	var was: float = Life.s.index.property
	Life.s.index.property = was * off
	var ok := Life.estate.buy(id, fin)
	Life.s.index.property = was
	if ok:
		world.insides.visiting = ""
	ui.refresh()


func sleep(a: Dictionary) -> void:
	var b := ui.panel("Descansar", Life.date_text() + "  " + Life.time_text(), 0.45)
	ui.bar(b, "Sueño", Life.needs.v("sleep"))
	ui.bar(b, "Energía", Life.needs.v("energy"))
	var wake := fposmod(7.5 - Life.hour(), 24.0)
	if world.net.share.on():
		ui.note(b, "Con %s en la ciudad, la noche pasa recién cuando se acuestan todos. Vale el horario de quien quiera dormir menos." % ", ".join(world.net.friends.values().map(func(x: Dictionary) -> String: return x.name)))
	for e: Array in [["Siesta", 1.5], ["4 horas", 4.0], ["8 horas", 8.0], ["Hasta las 7:30", wake]]:
		ui.row(b, e[0], "Despertás a las " + Life.time_text(Life.s.minutes + e[1] * 60.0), [["Dormir", _sleep.bind(a.get("piece", {}), e[1]), true]])


func _sleep(f: Dictionary, h: float) -> void:
	ui.close()
	var w := world.walker
	if world.kids.held != "":
		world.kids.put_down()
	var back := w.global_position
	var it := world.insides.current()
	if it and not f.is_empty():
		var x := it.global_transform * Interior.xf_of(f)
		var wide := Models.furn_box(f.id).size.x > 1.3
		var at := x * Vector3(-0.38 if wide else 0.0, float(Doing.BEDS.get(f.id, 0.5)), 0.0)
		for o: Dictionary in world.net.friends.values():          # el otro ya esta de ese lado
			if wide and o.to != Vector3.INF and o.to.distance_to(at) < 0.45:
				at = x * Vector3(0.38, float(Doing.BEDS.get(f.id, 0.5)), 0.0)
		w.pose("sleep", at, x.basis.get_euler().y + PI)
		world.cam.pitch = -0.6
	else:
		w.pose("sleep", w.global_position, w.facing)
	var c := 6.0
	if CityPlan.properties.has(world.insides.at):
		c = Life.estate.comfort(world.insides.at) + float(Life.data.furniture.get(f.get("id", ""), {}).get("comfort", 4)) * 0.4
	elif world.insides.at != "":
		c = 10.0
	world.net.share.rest(h, c, back)


func smart(a: Dictionary) -> void:
	var b := ui.panel("Hogar Seguro", "Domótica: luces, clima, alarma y persianas desde un solo lugar", 0.55)
	if a.get("shop", false):
		for id: String in Life.data.furniture:
			var f: Dictionary = Life.data.furniture[id]
			if f.cat == "Casa inteligente":
				ui.row(b, f.name, "", [["Instalar en casa", act(func() -> void: (ui._mods[0] as PagesShop)._deliver(id)), true, Life.s.home == ""]], ui.icons.rect("furn", id, 70), Life.money(f.price))
		return
	var id: String = world.insides.at if Life.estate.has_key(world.insides.at) else Life.s.home
	if id == "" or not Life.estate._has(id, "smart_hub"):
		ui.note(b, "Instalá una central domótica (tienda Hogar Seguro o modo Decorar) para controlar tu casa.")
		return
	var s: Dictionary = Life.estate.rec(id).smart
	ui.title(b, Life.estate.info(id).name)
	var put := func(k: String, v: Variant) -> Callable: return act(func() -> void:
		s[k] = v
		Life.touch()
		world.insides.refresh_smart())
	ui.note(b, "Intensidad de luz: %d %%" % int(float(s.light) * 100.0))
	ui.buttons(b, [["Apagar", put.call("light", 0.0)], ["30 %", put.call("light", 0.3)], ["70 %", put.call("light", 0.7)], ["100 %", put.call("light", 1.0)]])
	ui.note(b, "Color")
	ui.buttons(b, [["Cálida", put.call("color", "")], ["Fría", put.call("color", "bcd6ff")], ["Neón rosa", put.call("color", "ff4fb0")], ["Cian", put.call("color", "35d6e6")], ["Ámbar", put.call("color", "ffb03a")]])
	ui.note(b, "Climatización: %d °C" % int(s.clima))
	ui.buttons(b, [["−", put.call("clima", int(s.clima) - 1)], ["+", put.call("clima", int(s.clima) + 1)]])
	ui.buttons(b, [["Alarma: " + ("activada" if s.alarm else "desactivada"), put.call("alarm", not s.alarm), s.alarm]])


func home_garage(a: Dictionary) -> void:
	var id: String = a.id
	var own: bool = id == OwnGarage.ID
	var b := ui.panel("Garaje", "%s · lugares libres: %d" % ["Mi garaje" if own else String(Life.estate.info(id).name), Life.garage.slots_free(id)])
	for c: Dictionary in Life.s.cars:
		var u := str(int(c.uid))
		var here: bool = c.garage == id
		ui.row(b, Life.garage.title(c), "Guardado acá" if here else ("En la calle" if c.garage == "" else "Guardado en " + Life.garage.where(c)), [["Salir manejando" if own else "Sacar", act(func() -> void:
			if own:
				world.actions.run("take_car", {"uid": u}, world.focus())
				return
			c.garage = ""
			world.fleet.bring(u, 0.0, "")), true] if here else ["Guardar", act(func() -> void:
			if Life.garage.slots_free(id) <= 0:
				Life.notify("Garaje lleno", "", "bad")
				return
			var p := world.fleet.position_of(c)
			if p.is_finite() and p.distance_to(world.focus()) > 45.0:
				Life.notify("Traé el vehículo hasta acá", "", "warn")
				return
			if world.fleet.uid == u:
				world.leave_car(true)
			if own:
				world.fleet.put_away(u)
				return
			world.fleet._free(u)
			c.garage = id
			Life.touch())]])


# ------------------------------------------------------------- mascotas

func adopt(a: Dictionary) -> void:
	var off := Life.events.discount("pet")
	var b := ui.panel("Refugio y tienda de mascotas", "Cada una tiene su carácter" + ("   ·   Hoy a mitad de precio" if off < 1.0 else ""))
	ui.field(b, a.get("name", ""), "Nombre de tu mascota", func(t: String) -> void: ui.args["name"] = t)
	for k: String in Life.data.pets:
		var p: Dictionary = Life.data.pets[k]
		ui.row(b, p.name, PetModel.SPECIES[p.species], [["Adoptar", func() -> void:
			var was: float = p.price
			p.price = was * off
			var ok := Life.pets.adopt(k, String(ui.args.get("name", "")))
			p.price = was
			if ok:
				ui.close()
				Life.notify("¡Bienvenida a la familia!", "Comprale alimento y dale agua.", "good"), true]], null, Life.money(float(p.price) * off))
	ui.title(b, "Productos")
	for k: String in ["pet_food", "pet_treat", "pet_ball", "pet_shampoo"]:
		var it: Dictionary = Life.data.items[k]
		ui.row(b, it.name + "  (tenés %d)" % Life.bag.count("player", k), "", [["Comprar", act(func() -> void: Life.bag.buy(k)), true]], ui.icons.rect("item", it.mesh, 56), Life.money(Life.bag.price(k)))


func pet(a: Dictionary) -> void:
	var p := world.pets.rec(a.uid)
	if p.is_empty():
		ui.close()
		return
	var k := Life.pets.info(p)
	var b := ui.panel(p.name, "%s · %s · %s" % [k.name, Life.pets.age_text(p), p.trait], 0.5)
	for s: String in LifePets.NAMES:
		ui.bar(b, LifePets.NAMES[s], float(p[s]))
	var c := func(w: String, i := "") -> Callable: return func() -> void:
		ui.close()
		world.pets.command(a.uid, w, i)
	var l := [["Acariciar", c.call("stroke"), true]]
	for i: String in ["pet_food", "pet_treat"]:
		if Life.bag.count("player", i) > 0:
			l.append(["Dar " + Life.data.items[i].name.to_lower(), c.call("feed", i)])
	l.append(["Dar agua", c.call("water")])
	l.append(["Bañar", c.call("bath")])
	if not k.get("still", false):
		l.append_array([["Jugar con la pelota", c.call("play")], ["Quedate", c.call("stay")], ["Seguime", c.call("come")], ["Volver a casa", c.call("home")]])
	ui.buttons(b, l)
	if Life.bag.count("player", "pet_food") == 0:
		ui.note(b, "No llevás alimento. Se compra en la tienda de mascotas o el supermercado.")


func vet(_a: Dictionary) -> void:
	var b := ui.panel("Veterinaria San Roque", "Atención de lunes a lunes", 0.5)
	if Life.s.pets.is_empty():
		ui.note(b, "Todavía no tenés mascotas.")
	for p: Dictionary in Life.s.pets:
		ui.row(b, p.name, "Salud %d %%" % int(p.health), [["Atender", act(func() -> void:
			if Life.pets.heal(p):
				Life.advance(20.0)), true, float(p.health) > 99.0]], null, Life.money(45.0 + (100.0 - float(p.health)) * 1.2))


func creator(a: Dictionary) -> void:
	var l: Dictionary = Life.s.look.duplicate(true)
	var c := CreatorPanel.new()
	c.look = l
	c.barber = a.get("barber", false)
	ui._screen.add_child(c)
	c.closed.connect(func(ok: bool) -> void:
		if ok and (not c.barber or Life.bank.pay(25.0, "Peluquería")):
			Life.s.look = c.look
			Life.look_changed.emit()
			Life.gain("style", 5.0)
			Life.touch()
		ui.close())

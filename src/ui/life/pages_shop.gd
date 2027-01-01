class_name PagesShop
extends LifePages
## Comercios, inventario, ropa, cocina, surtidor, taller y concesionarios.

const CATS := {"": "Todo", "comida": "Comida", "bebida": "Bebidas", "ingrediente": "Ingredientes", "salud": "Salud", "higiene": "Higiene", "herramienta": "Herramientas", "regalo": "Regalos", "mascota": "Mascotas", "electronica": "Electrónica", "repuesto": "Repuestos", "trabajo": "Trabajo"}


func _stock(a: Dictionary) -> Array:
	var l: Array = a.stock if a.has("stock") else Life.data.items.keys().filter(func(k: String) -> bool: return a.type in Life.data.items[k].shops)
	return l.filter(func(k: String) -> bool: return not LifeInventory.ALCOHOL.has(k)) if Look.minor() else l


func _what(it: Dictionary) -> String:
	var o := []
	for e: Array in [["hunger", "Hambre"], ["thirst", "Sed"], ["energy", "Energía"], ["health", "Salud"], ["hygiene", "Higiene"], ["stress", "Estrés"]]:
		if float(it.get(e[0], 0)) != 0.0:
			o.append("%s %+d" % [e[1], int(it[e[0]])])
	return ", ".join(o)


func shop(a: Dictionary) -> void:
	var eat: bool = a.get("eat", false)
	var b := ui.panel(a.name, "Lo que comprás va a tu mochila (%.1f / %.0f kg)" % [Life.bag.weight("player"), Life.bag.capacity("player")])
	var st := _stock(a)
	var cats := [["", "Todo"]]
	for k: String in st:
		var c: String = Life.data.items[k].cat
		if not [c, CATS[c]] in cats:
			cats.append([c, CATS[c]])
	if cats.size() > 2:
		ui.tabs(b, cats + [["vender", "Vender"]], a.get("cat", ""), func(c: String) -> void: set_arg("cat", c))
	if a.get("cat", "") == "vender":
		_sell_list(b)
		return
	var sale: float = a.get("sale", 1.0)
	for k: String in st:
		var it: Dictionary = Life.data.items[k]
		if a.get("cat", "") not in ["", it.cat]:
			continue
		var p := snappedf(Life.bag.price(k) * sale, 0.1)
		var bt := []
		if eat or it.cat in ["comida", "bebida"]:
			bt.append(["Consumir acá", func() -> void:
				if _buy(k, 1, sale):
					ui.close()
					_consume("player", _index("player", k)), eat])
		bt.append(["+1", act(func() -> void: _buy(k, 1, sale)), not eat])
		bt.append(["+5", act(func() -> void: _buy(k, 5, sale))])
		var n := Life.bag.count("player", k)
		ui.row(b, it.name + ("  (tenés %d)" % n if n else ""), "%.2f kg   %s" % [it.weight, _what(it)], bt, ui.icons.rect("item", it.mesh, 64), Life.money(p))


func _buy(k: String, n: int, sale: float) -> bool:
	var ok := Life.bag.buy(k, n)
	if ok and sale < 1.0:
		Life.s.cash += Life.whole(Life.bag.price(k) * n * (1.0 - sale))
	return ok


func _index(c: String, k: String) -> int:
	var b := Life.bag.box(c)
	for i in b.size():
		if b[i].id == k:
			return i
	return -1


func _sell_list(b: VBoxContainer) -> void:
	var l := Life.bag.box("player")
	if l.is_empty():
		ui.note(b, "No llevás nada para vender.")
	for i in l.size():
		var it := Life.bag.item(l[i].id)
		ui.row(b, "%s ×%d" % [it.name, int(l[i].n)], "", [["Vender 1", act(func() -> void: Life.bag.sell("player", i, 1))], ["Todo", act(func() -> void: Life.bag.sell("player", i, 999))]], ui.icons.rect("item", it.mesh, 56), Life.money(Life.bag.sell_price(l[i].id)))


## Usa un objeto con su animacion.
func _consume(c: String, i: int) -> void:
	if i < 0:
		return
	var it := Life.bag.item(Life.bag.box(c)[i].id)
	Life.garage.nearby = world.fleet.nearest_own(world.focus(), 6.0)
	var anim := Life.bag.use(c, i)
	if anim == "":
		return
	ui.close()
	if world.fleet.driving == null:
		AudioManager.at(world, "eat" if anim == "eat" else "drink", world.focus(), -8.0)
		world.doing.consume(anim, it.mesh)


func inventory(a: Dictionary) -> void:
	var side: String = a.get("side", "player")
	var other: String = a.get("other", "")
	if other.begins_with("fridge") and not a.get("lista", false):
		_heladera(a)
		return
	if other == "" and Life.estate.has_key(world.insides.at):
		other = "home"
	var names := {"player": "Conmigo", "home": "Depósito", other: "Heladera" if other.begins_with("fridge") else "Baúl" if other.begins_with("trunk") else "Depósito"}
	var b := ui.panel("Inventario", "%s: %.1f / %.0f kg" % [names[side], Life.bag.weight(side), Life.bag.capacity(side)])
	var t := [["player", names.player]]
	if other != "":
		t.append([other, names[other]])
	if other.begins_with("fridge"):
		t.append(["home", "Depósito"])
	ui.tabs(b, t, side, func(x: String) -> void: set_arg("side", x))
	var to: String = other if side == "player" else "player"
	var q := HBoxContainer.new()
	q.add_theme_constant_override("separation", 8)
	b.add_child(q)
	var e := LineEdit.new()
	e.placeholder_text = "Buscar"
	e.text = a.get("q", "")
	e.custom_minimum_size = Vector2(180, 50)
	e.text_submitted.connect(func(x: String) -> void: set_arg("q", x))
	q.add_child(e)
	if other.begins_with("fridge"):
		q.add_child(Chip.make("Ver la heladera", true, func() -> void: set_arg("lista", false), 0))
	for s: Array in [["Nombre", "name"], ["Peso", "weight"], ["Precio", "price"], ["Tipo", "cat"]]:
		q.add_child(Chip.make(s[0], false, act(func() -> void: Life.bag.sort(side, s[1])), 0))
	q.add_child(Chip.make("Apilar", false, act(func() -> void: Life.bag.stack(side)), 0))
	var l := Life.bag.box(side)
	if l.is_empty():
		ui.note(b, "Está vacío. La comida se compra en supermercados, kioscos y restaurantes.")
	for i in l.size():
		var x: Dictionary = l[i]
		var it := Life.bag.item(x.id)
		if a.get("q", "") != "" and not String(it.name).to_lower().contains(String(a.q).to_lower()):
			continue
		var sub := _what(it)
		if float(x.exp) > 0.0:
			var d: float = (float(x.exp) - Life.s.minutes) / 1440.0
			sub += "   " + ("Vencido" if d < 0.0 else "vence en %d días" % ceili(d))
		var bt := [["Usar", func() -> void:
			_consume(side, i)
			if ui.page == "inventory":
				ui.refresh(), true]]
		if to != "" and to != side:
			bt.append(["Mover 1", act(func() -> void: Life.bag.move(side, to, i, 1))])
			if int(x.n) > 1:
				bt.append(["Todo", act(func() -> void: Life.bag.move(side, to, i, 999))])
		if int(x.n) > 1:
			bt.append(["Dividir", act(func() -> void: Life.bag.split(side, i))])
		bt.append(["Tirar", act(func() -> void: Life.bag.remove(side, x.id, 1))])
		ui.row(b, "%s ×%d" % [it.name, int(x.n)], sub, bt, ui.icons.rect("item", it.mesh, 58))


## La heladera abierta: a la izquierda los estantes con lo que hay, a la derecha lo que se lleva encima para guardar.
func _heladera(a: Dictionary) -> void:
	var c: String = a.other
	var b := ui.panel("Heladera", "Tocá algo para sacarlo o comerlo. A la derecha, lo que llevás para guardar.", 0.985)
	var alto := maxf(ui.root.size.y - 175.0, 300.0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.custom_minimum_size.y = alto
	b.add_child(h)
	var izq := VBoxContainer.new()
	izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izq.size_flags_stretch_ratio = 1.7
	izq.add_theme_constant_override("separation", 8)
	h.add_child(izq)
	var v := FridgeView.new()
	v.caja = c
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.clip_contents = true
	izq.add_child(v)
	var pie := PanelContainer.new()
	pie.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	pie.custom_minimum_size.y = 78
	izq.add_child(pie)
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	h.add_child(sc)
	var der := VBoxContainer.new()
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	der.add_theme_constant_override("separation", 6)
	sc.add_child(der)
	var todo := {}      # las funciones se llaman entre si
	todo.pie = func() -> void:
		for q in pie.get_children():
			q.queue_free()
		var l := Life.bag.box(c)
		var i := v.elige
		if i < 0 or i >= l.size():
			var vacia := l.is_empty()
			ui.row(pie, "Está vacía" if vacia else "%d productos · %.1f / %.0f kg" % [l.reduce(func(n: int, e: Dictionary) -> int: return n + int(e.n), 0), Life.bag.weight(c), Life.bag.capacity(c)],
				"Guardá lo que comprás en el súper o el kiosco." if vacia else "Tocá un producto.", [["Ver como lista", func() -> void: set_arg("lista", true)]])
			return
		var e: Dictionary = l[i]
		var it := Life.bag.item(e.id)
		var sub := _what(it)
		if float(e.exp) > 0.0:
			var d: float = (float(e.exp) - Life.s.minutes) / 1440.0
			sub += "   " + ("Vencido" if d < 0.0 else "vence en %d días" % ceili(d))
		var saca := func(n: int) -> void:
			var antes := l.size()
			if Life.bag.move(c, "player", i, n):
				AudioManager.ui()
				if Life.bag.box(c).size() < antes:
					v.elige = -1
				todo.todo.call()
		var bt := [["Sacar", saca.bind(1), true]]
		if int(e.n) > 1:
			bt.append(["Sacar los %d" % int(e.n), saca.bind(999)])
		if it.cat in ["comida", "bebida", "ingrediente"]:
			bt.append(["Beber" if it.cat == "bebida" else "Comer", func() -> void:
				_consume(c, i)
				if ui.page == "inventory":
					todo.todo.call()])
		ui.row(pie, "%s ×%d" % [it.name, int(e.n)], sub, bt)
	todo.der = func() -> void:
		for q in der.get_children():
			q.queue_free()
		var l := Life.bag.box("player")
		der.add_child(UITheme.label("Llevás encima", 26, UITheme.TEXT, true))
		var hay := false
		for i in l.size():
			var it := Life.bag.item(l[i].id)
			if not it.get("cat", "") in ["comida", "bebida", "ingrediente", "salud", "mascota"]:
				continue
			hay = true
			var mete := func(n: int) -> void:
				if Life.bag.move("player", c, i, n):
					AudioManager.ui()
					todo.todo.call()
			ui.row(der, "%s ×%d" % [it.name, int(l[i].n)], "", [["Guardar", mete.bind(1), true]] + ([["Todo", mete.bind(999)]] if int(l[i].n) > 1 else []), ui.icons.rect("item", it.mesh, 54))
		if not hay:
			ui.note(der, "No llevás comida ni bebidas encima.")
	todo.todo = func() -> void:
		v.sync()
		todo.pie.call()
		todo.der.call()
	v.elegido.connect(func(_i: int) -> void: todo.pie.call())
	v.sync(true)
	todo.pie.call()
	todo.der.call()


func clothes(a: Dictionary) -> void: _wear(a, true)
func wardrobe(a: Dictionary) -> void: _wear(a, false)


func _wear(a: Dictionary, buying: bool) -> void:
	if not a.has("listo"):      # solo al abrir: despues la camara queda libre
		a["listo"] = true
		world.cam.face(float(a.get("out", world.walker.facing + PI)))
	world.cam.pan = -0.5
	var b := ui.panel(a.get("name", "Ropa") if buying else "Guardarropa", "Los cambios se ven al instante", 0.52)
	var hid := Look.hero(Life.s.look)
	if hid != "":
		_wear_hero(b, a, hid, buying)
		return
	var cat: String = a.get("cat", "outfit")
	ui.tabs(b, [["outfit", "Conjuntos"], ["top", "Parte de arriba"], ["bottom", "Pantalones"], ["shoes", "Calzado"], ["acc", "Accesorios"]], cat, func(c: String) -> void: set_arg("cat", c))
	if cat in ["top", "bottom", "shoes"]:
		ui.buttons(b, [["Color original", act(Life.bag.undress)]])
	var n := 0
	if Estilo.anime and cat == "outfit" and not buying:
		var look: Dictionary = Life.s.look
		var now: String = Look.anime(look).body
		var suyo: Array = [Gente.LISTA[Gente.prota(look)].a_body] if Gente.prota(look) != "" else []
		for k: String in suyo + (Look.ANIME_F if look.sex == "f" else Look.ANIME_M):
			n += 1
			ui.row(b, Look.ANIME_BODY_NAMES[k], "Puesto" if k == now else "Tuyo", [["Puesto" if k == now else "Usar", act(func() -> void:
				look.a_body = k
				look.a_de = look.outfit
				Life.look_changed.emit()
				Life.touch()), k == now]])
	for id: String in Life.data.clothes:
		var c: Dictionary = Life.data.clothes[id]
		if c.slot != cat or (c.has("sex") and c.sex != Life.s.look.sex) or (c.has("cuerpo") and not Estilo.anime):
			continue
		var mine := Life.bag.owns_clothes(id)
		if not buying and not mine:
			continue
		n += 1
		var ic: Control = null
		if c.has("color"):
			var r := ColorRect.new()
			r.color = Color(c.color)
			r.custom_minimum_size = Vector2(44, 44)
			ic = r
		elif c.has("acc"):
			ic = ui.icons.rect("item", {"cap": "cap", "beanie": "beanie", "glasses": "glasses", "visor": "visor", "headphones": "headphones", "backpack": "backpack", "watch": "watch"}[c.acc], 52)
		var on: bool = Life.bag.wearing(id) and (c.has("cuerpo") or not (cat == "outfit" and Estilo.anime and Life.s.look.get("a_de", "") == c.outfit))
		ui.row(b, c.name, ("Puesto" if on else "Tuyo") if mine else "", [["Quitar" if on and c.slot != "outfit" else "Puesto" if on else "Usar", act(func() -> void: Life.bag.wear(id)), on] if mine else ["Comprar", act(func() -> void: Life.bag.buy_clothes(id)), true]], ic, "" if mine else Life.money(c.price))
	if n == 0:
		ui.note(b, "Todavía no tenés prendas de este tipo. Se compran en las tiendas de ropa.")


## Personajes completos: la ropa se renueva por partes con telas de color.
func _wear_hero(b: VBoxContainer, a: Dictionary, hid: String, buying: bool) -> void:
	var h: Dictionary = Look.HEROES[hid]
	var t := []
	for z: String in h.zones:
		if z != "hair":
			t.append([z, h.zones[z]])
	t.append(["acc", "Accesorios"])
	var cat: String = a.get("cat", t[0][0])
	ui.tabs(b, t, cat, func(c: String) -> void: set_arg("cat", c))
	if cat == "acc":
		for p: Array in Look.pieces(hid, Life.s.look):
			var on := Look.wears(Life.s.look, p[0])
			ui.row(b, p[1], "En uso" if on else "", [["Quitar" if on else "Usar", act(func() -> void:
				Look.toggle_piece(Life.s.look, p[0])
				Life.look_changed.emit()
				Life.touch()), true]])
		for id: String in Life.data.clothes:
			var c: Dictionary = Life.data.clothes[id]
			if c.slot == "acc" and not c.acc in ["cap", "beanie", "headphones"] and (buying or Life.bag.owns_clothes(id)):
				var mine := Life.bag.owns_clothes(id)
				ui.row(b, c.name, "Tuyo" if mine else "", [["Quitar" if Life.bag.wearing(id) else "Usar", act(func() -> void: Life.bag.wear(id))] if mine else ["Comprar", act(func() -> void: Life.bag.buy_clothes(id)), true]], null, "" if mine else Life.money(c.price))
		return
	var k := "h_" + cat
	var own: Array = Life.s.get("dyes", []).duplicate()
	for e: String in ["e8e4dc", "2a2b30", "2f5fb0"]:      # colores que ya vienen con la casa
		if not cat + e in own:
			own.append(cat + e)
	ui.buttons(b, [["Color original", act(func() -> void: _dye(k, ""))]])
	for e: Array in [["Marfil", "e8e4dc"], ["Negro", "2a2b30"], ["Rojo", "b3261a"], ["Naranja", "d4622a"], ["Mostaza", "d9a93a"], ["Verde", "3f8f55"], ["Turquesa", "2a8f98"], ["Azul", "2f5fb0"], ["Violeta", "6a45b8"], ["Rosa", "c45a94"], ["Marrón", "8a5f3c"], ["Gris", "8b9097"]]:
		var id: String = cat + e[1]
		if not buying and not id in own:
			continue
		var r := ColorRect.new()
		r.color = Color(e[1])
		r.custom_minimum_size = Vector2(44, 44)
		var on: bool = Life.s.look[k] == e[1]
		ui.row(b, "%s · %s" % [h.zones[cat], e[0]], "Puesto" if on else "", [["Puesto" if on else "Usar", act(func() -> void: _dye(k, e[1])), on] if id in own else ["Comprar", act(func() -> void:
			if Life.bank.pay(35.0, "Ropa: " + e[0]):
				own.append(id)
				Life.s["dyes"] = own
				_dye(k, e[1])), true]], r, "" if id in own else Life.money(35.0))
	if not buying and own.filter(func(x: String) -> bool: return x.begins_with(cat)).is_empty():
		ui.note(b, "Todavía no compraste otros colores. Están en las tiendas de ropa.")


func _dye(k: String, c: String) -> void:
	Life.s.look[k] = c
	Life.look_changed.emit()
	Life.touch()


func furniture_shop(a: Dictionary) -> void:
	var b := ui.panel(a.name, "Los muebles se colocan en tu casa con el modo Decorar")
	var goods: Array = a.get("goods", [])
	var own := func(id: String) -> bool: return goods.any(func(g: String) -> bool: return id == g or id.begins_with(g) and id.trim_prefix(g).is_valid_int())
	var cats := {}
	if not goods.is_empty():
		cats["De este local"] = true
	for f: Dictionary in Life.data.furniture.values():
		cats[f.cat] = true
	var cat: String = a.get("cat", cats.keys()[0])
	ui.tabs(b, cats.keys(), cat, func(c: String) -> void: set_arg("cat", c))
	ui.note(b, "Encargá acá y lo recibís en %s. Después entrá a tu casa y elegí Decorar en el menú." % (Life.estate.info(Life.s.home).name if Life.s.home != "" else "tu casa (todavía no tenés)"))
	for id: String in Life.data.furniture:
		var f: Dictionary = Life.data.furniture[id]
		if f.cat == cat or cat == "De este local" and own.call(id):
			ui.row(b, f.name, "Comodidad +%d" % int(f.comfort), [["Encargar", act(func() -> void: _deliver(id)), true, Life.s.home == ""]], ui.icons.rect("furn", id, 76), Life.money(f.price))


## Entrega: aparece en el primer lugar libre de la casa principal.
func _deliver(id: String) -> void:
	var h: String = Life.s.home
	var f: Dictionary = Life.data.furniture[id]
	if not Life.bank.can(f.price):
		Life.notify("No alcanza la plata", "", "bad")
		return
	var e := Life.estate.add_piece(h, id)
	if e.is_empty():
		Life.notify("No hay lugar", "Hacé espacio en tu casa primero.", "bad")
	elif Life.bank.pay(f.price, "Mueble: " + f.name):
		Life.deed.emit("furnish", {"id": id, "home": h, "piece": e})
		Life.notify("Entregado", f.name + " ya está en tu casa.", "good")
		Life.save_game()


func cook(a: Dictionary) -> void:
	var b := ui.panel("Cocinar", "Usa lo que llevás y lo que hay en la heladera. Nivel de cocina %d" % Life.skill("cooking"))
	for r: String in Life.data.recipes:
		var x: Dictionary = Life.data.recipes[r]
		if a.get("tool", "") == "coffee" and r not in ["d_coffee", "d_tea"]:
			continue
		var n := []
		for k: String in x.need:
			n.append("%s %d/%d" % [Life.data.items[k].name, Life.bag.have(k), int(x.need[k])])
		var ok := Life.bag.can_cook(r)
		ui.row(b, Life.data.items[r].name, ", ".join(n) + ("" if Life.skill("cooking") >= int(x.level) else "   · requiere nivel %d" % int(x.level)), [["Cocinar", _cook.bind(r), true, not ok]], ui.icons.rect("item", Life.data.items[r].mesh, 60), "%d min" % int(x.minutes))


func _cook(r: String) -> void:
	var q: Dictionary = ui.args.get("at", {})
	var tool: String = ui.args.get("tool", "cook")
	ui.close()
	world.doing.begin({"cook": {"a": "stir", "p": "spoon", "gap": 0.26}, "prep": {"a": "chop", "p": "knife", "gap": 0.26}, "coffee": {"a": "pour", "p": "jug", "gap": 0.3, "loop": true}}.get(tool, {"a": "stir", "p": "spoon", "gap": 0.26}), "cook", q)
	AudioManager.at(world, "sizzle", world.focus(), -6.0)
	ui.game("wrench", {"title": "Cocinando: " + Life.data.items[r].name, "rounds": 4, "do": "¡Revolver!"}, func(s: float) -> void:
		world.doing.stop()
		var o := Life.bag.cook(r, s)
		if o != "":
			Life.notify("Listo: " + Life.data.items[o].name, "Quedó en tu mochila.", "good" if o == r else "bad"))


# ------------------------------------------------------------- combustible

func fuel(a: Dictionary) -> void:
	var c: Dictionary = a.car
	var sp := Life.garage.spec(c.model)
	var ev: bool = a.ev
	var u := "kWh" if ev else "L"
	var b := ui.panel("Punto de carga" if ev else "Surtidor", Life.garage.title(c), 0.5)
	var kind: String = a.get("kind", sp.fuel)
	if not ev:
		ui.tabs(b, [["nafta", "Nafta súper"], ["premium", "Premium"]] if sp.fuel == "nafta" else [["diésel", "Diésel"]], kind, func(k: String) -> void: set_arg("kind", k))
	ui.bar(b, "Batería" if ev else "Tanque", float(c.fuel) / float(sp.tank) * 100.0, Color("ffd23a"))
	var room := float(sp.tank) - float(c.fuel)
	var pr := Life.garage.fuel_price(kind)
	ui.note(b, "%.1f de %.0f %s   ·   %s por %s" % [float(c.fuel), float(sp.tank), u, Life.money(pr), u], UITheme.TEXT, 24)
	if kind == "premium":
		ui.note(b, "Premium: 3 % más de potencia hasta la próxima carga.")
	for e: Array in [[10.0, "10 " + u], [20.0, "20 " + u], [room, "Llenar"]]:
		var l := minf(e[0], room)
		ui.row(b, e[1], "%.1f %s" % [l, u], [["Cargar", _pump.bind(c, l, kind), true, l < 0.1]], null, Life.money(l * pr))


func _pump(c: Dictionary, l: float, kind: String) -> void:
	if not Life.bank.can(l * Life.garage.fuel_price(kind)):
		Life.notify("Fondos insuficientes", "", "bad")
		return
	ui.close()
	AudioManager.at(world, "pump", world.focus(), -6.0)
	world.actions.perform("hold", clampf(l * 0.12, 1.6, 5.0), clampf(l * 0.15, 2.0, 25.0), func() -> void:
		if Life.garage.refuel(c, l, kind) > 0.0:
			Life.notify("Carga completa", "%s: %.0f %%" % [Life.garage.title(c), float(c.fuel) / float(Life.garage.spec(c.model).tank) * 100.0], "good"), "item:nozzle")


# ------------------------------------------------------------- taller

func _pick_car(b: VBoxContainer, a: Dictionary) -> Dictionary:
	if Life.s.cars.is_empty():
		ui.note(b, "No tenés vehículos.")
		return {}
	var id: String = a.get("uid", Life.s.car)
	if Life.garage.car(id).is_empty():
		id = str(int(Life.s.cars[0].uid))
	ui.tabs(b, Life.s.cars.map(func(c: Dictionary) -> Array: return [str(int(c.uid)), Life.garage.title(c)]), id, func(x: String) -> void: set_arg("uid", x))
	return Life.garage.car(id)


func workshop(a: Dictionary) -> void:
	var b := ui.panel(a.get("name", "Taller"), "Reparación, mejoras, pintura y restauración")
	var c := _pick_car(b, a)
	if c.is_empty():
		return
	var id := str(int(c.uid))
	var out: Vector3 = a.venue.out
	var pos := world.fleet.position_of(c)
	if not pos.is_finite() or pos.distance_to(out) > 60.0:
		ui.note(b, "Ese vehículo no está en el taller. Traelo o pedí la grúa.", Color(1, 0.75, 0.3))
		ui.buttons(b, [["Grúa · ¥12.000", act(func() -> void: world.fleet.bring(id, 80.0, "Grúa al taller")), true]])
		return
	var tab: String = a.get("tab", "fix")
	ui.buttons(b, [["Reparar", func() -> void: set_arg("tab", "fix"), tab == "fix"], ["Mejorar", func() -> void: set_arg("tab", "up"), tab == "up"], ["Pintar", func() -> void: set_arg("tab", "paint"), tab == "paint"], ["Repuestos", func() -> void: set_arg("tab", "parts"), tab == "parts"]])
	var done := func(f: Callable) -> Callable: return func() -> void:
		f.call()
		world.fleet.refresh_visual(id)
		ui.refresh()
	match tab:
		"fix":
			ui.note(b, "Estado general %d %%   ·   %s km   ·   valor %s" % [int(Life.garage.condition(c) * 100.0), Life.num(float(c.km)), Life.money(Life.garage.value(c))], UITheme.TEXT)
			for p: String in LifeGarage.PARTS:
				var v := float(c[p])
				ui.bar(b, LifeGarage.PARTS[p], v)
				if v < 99.0:
					ui.buttons(b, [["Reparar %s · %s" % [LifeGarage.PARTS[p].to_lower(), Life.money(Life.garage.repair_cost(c, p))], done.call(func() -> void: Life.garage.repair(c, p))]])
		"up":
			for k: String in LifeGarage.UPGRADES:
				var n := int(c.up.get(k, 0))
				ui.row(b, "%s  nivel %d/4" % [LifeGarage.UPGRADES[k][0], n], "+%d %% por nivel" % int(float(LifeGarage.UPGRADES[k][2]) * 100.0), [["Instalar", done.call(func() -> void: Life.garage.upgrade(c, k)), true, n >= 4]], null, "" if n >= 4 else Life.money(Life.garage.upgrade_cost(c, k)))
		"paint":
			ui.note(b, "Pintura completa: %s" % Life.money(320.0 + float(Life.garage.spec(c.model).price) * 0.004), UITheme.TEXT)
			var f := HFlowContainer.new()
			f.add_theme_constant_override("h_separation", 12)
			f.add_theme_constant_override("v_separation", 12)
			b.add_child(f)
			for col: Color in GaragePalette.PAINTS:
				var s := Swatch.new()
				s.color = col
				s.custom_minimum_size = Vector2(62, 62)
				s.selected = String(c.custom.get("paint", "")) == col.to_html(false)
				s.picked.connect(func(_x: Variant = null) -> void:
					var n: Dictionary = c.custom.duplicate()
					n["paint"] = col.to_html(false)
					done.call(func() -> void: Life.garage.paint(c, n)).call())
				f.add_child(s)
		"parts":
			ui.note(b, "Comprá repuestos y colocalos vos: sale más barato y sube Mecánica. Ideal para restaurar clásicos.")
			for k: String in Life.data.items:
				var it: Dictionary = Life.data.items[k]
				if it.cat != "repuesto":
					continue
				var have := Life.bag.count("player", k) + Life.bag.count("home", k) + Life.bag.count("trunk_" + id, k)
				ui.row(b, it.name + ("  (tenés %d)" % have if have else ""), "%.0f kg" % float(it.weight), [["Comprar", act(func() -> void:
					var to := "player" if Life.bag.fits("player", k) else "trunk_" + id if Life.bag.fits("trunk_" + id, k) else "home"
					Life.bag.buy(k, 1, to))], ["Colocar", func() -> void:
					ui.close()
					world.walker.human.play("fix")
					ui.game("wrench", {"title": "Colocar: " + it.name, "rounds": 5, "do": "Ajustar"}, func(s: float) -> void:
						if Life.garage.fit_part(c, k, s):
							world.fleet.refresh_visual(id)
							Life.notify(it.name + " colocado", "Calidad %d %%" % int(s * 100.0), "good")), true, have == 0]], null, Life.money(Life.bag.price(k)))


# ------------------------------------------------------------- concesionarios

func dealer(a: Dictionary) -> void:
	if a.type == "used_cars":
		_used(a)
		return
	var off := Life.events.discount("cars_new") if a.type == "dealer_new" else 1.0
	if a.has("model"):
		_car_page(a, off)
		return
	var b := ui.panel(a.name, "Vehículos nuevos con garantía" if off >= 1.0 else "Oferta de hoy: 10 % menos")
	for m: String in Life.data.vehicles:
		var v: Dictionary = Life.data.vehicles[m]
		if m == "_fuel" or v.get("shop", "") != a.type:
			continue
		var cf := VehicleRegistry.config(m)
		ui.row(b, cf.full_name(), "%d CV   %d km/h   %s   %d plazas" % [int(cf.horsepower()), int(cf.top_speed_kmh), v.fuel, int(v.seats)], [["Ver", func() -> void: set_arg("model", m), true]], ui.icons.rect("car", m, 92) if TrafficKit.has(m) else null, Life.money(Life.garage.price(m) * off))
	_sell_cars(b)


func _car_page(a: Dictionary, off: float) -> void:
	var m: String = a.model
	var cf := VehicleRegistry.config(m)
	var sp := Life.garage.spec(m)
	var p := Life.garage.price(m) * off
	var b := ui.panel(cf.full_name(), Life.money(p), 0.55, func() -> void:
		ui.args.erase("model")
		ui.refresh())
	ui.note(b, cf.description, UITheme.TEXT)
	var r := cf.ratings()
	for k: String in r:
		b.add_child(StatBar.make(k, r[k]))
	ui.note(b, "Consumo %.1f %s/100 km   ·   tanque %d   ·   baúl %d kg   ·   tracción %s" % [float(sp.use), "kWh" if sp.fuel == "eléctrico" else "L", int(sp.tank), int(sp.trunk), cf.drive_name()])
	var col: String = a.get("paint", "")
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	b.add_child(f)
	for c: Color in GaragePalette.PAINTS:
		var s := Swatch.new()
		s.color = c
		s.custom_minimum_size = Vector2(54, 54)
		s.selected = col == c.to_html(false)
		s.picked.connect(func(_x: Variant = null) -> void: set_arg("paint", c.to_html(false)))
		f.add_child(s)
	ui.buttons(b, [["Comprar al contado · " + Life.money(p), _buy_new.bind(m, col, false, off), true], ["Financiar · anticipo " + Life.money(p * 0.3), _buy_new.bind(m, col, true, off)], ["Prueba de manejo", _test_drive.bind(m, col)]])


func _buy_new(m: String, col: String, fin: bool, off: float) -> void: _delivered(compra_nuevo(m, col, fin, off))


func compra_nuevo(m: String, col: String, fin: bool, off: float) -> Dictionary:
	var was: float = Life.s.index.cars
	Life.s.index.cars = was * off
	var c := Life.garage.buy(m, col, fin)
	Life.s.index.cars = was
	return c


func _delivered(c: Dictionary) -> void:
	if c.is_empty():
		return
	ui.close()
	Life.notify("¡Es tuyo!", "%s te espera en la calle, frente al local." % Life.garage.title(c), "good")
	Life.save_game()
	var p := world.fleet.position_of(c)
	if p.is_finite():
		world.set_target(Life.garage.title(c), p)


func _test_drive(m: String, col: String) -> void:
	ui.close()
	world.fleet.lend(m, world.focus(), "test", col)
	Life.notify("Prueba de manejo", "3 minutos. El auto está afuera; al bajar se devuelve.")
	await world.get_tree().create_timer(180.0).timeout
	if world.fleet.borrowed_why == "test":
		if world.fleet.uid == "job":
			world.leave_car(true)
		world.fleet.return_borrowed()
		Life.notify("Terminó la prueba", "")


func _used(a: Dictionary) -> void:
	var off := Life.events.discount("used")
	var b := ui.panel(a.name, "El mercado cambia cada tres días" + ("   ·   Feria: 15 % menos" if off < 1.0 else ""))
	for i in Life.s.used.size():
		var u: Dictionary = Life.s.used[i]
		var classic: bool = Life.garage.spec(u.model).has("classic")
		ui.row(b, VehicleRegistry.config(u.model).display_name + ("  · clásico para restaurar" if classic else ""), "Estado %d %%   %s km   %s" % [int(float(u.q) * 100.0), Life.num(float(u.km)), Life.garage.spec(u.model).fuel], [["Comprar", func() -> void:
			var p: float = u.price
			u.price = p * off
			var c := Life.garage.buy_used(i)
			if c.is_empty():
				u.price = p
			_delivered(c), true]], ui.icons.rect("car", u.model, 92) if TrafficKit.has(u.model) else null, Life.money(float(u.price) * off))
	_sell_cars(b)


func _sell_cars(b: VBoxContainer) -> void:
	if Life.s.cars.is_empty():
		return
	ui.title(b, "Vender el tuyo")
	for c: Dictionary in Life.s.cars:
		var id := str(int(c.uid))
		ui.row(b, Life.garage.title(c), "Estado %d %%   %d km" % [int(Life.garage.condition(c) * 100.0), int(c.km)], [["Vender", func() -> void:
			ui.choose("¿Vender %s?" % Life.garage.title(c), "Te pagan %s." % Life.money(Life.garage.value(c)), [["Sí, vender", func() -> void:
				if world.fleet.uid == id:
					world.leave_car(true)
				Life.garage.sell(id)
				world.fleet._free(id)
				ui.refresh()]])]], null, Life.money(Life.garage.value(c)))

class_name PagesRuedas
extends LifePages
## Rueda Libre: pagina de autos y motos. Nuevos, avisos de la gente con foto, y vender los propios.

const ORDEN := [["precio", "Más baratos"], ["caro", "Más caros"], ["rapido", "Más rápidos"]]


func _abre(a := {}) -> void: ui.open("ruedas", a)


static func _foto(m: String, px: Vector2, toca := Callable()) -> Control:
	var r := LifeRuedas.foto(m)
	return PagesMado.Foto.new(load(r) if ResourceLoader.exists(r) else null, px, toca)


func ruedas(a: Dictionary) -> void:
	var tab: String = a.get("tab", "autos")
	if a.has("model"):
		_nuevo(a)
		return
	if a.has("aviso"):
		for x: Dictionary in Life.ruedas.avisos():
			if int(x.id) == int(a.aviso):
				_aviso(x)
				return
	var b := ui.panel("Rueda Libre", "ruedalibre.jp · autos y motos", 0.6, func() -> void: ui.inicio())
	var n := Life.ruedas.esperan()
	ui.tabs(b, [["autos", "Autos 0 km"], ["motos", "Motos 0 km"], ["gente", "Usados de la gente"], ["vender", "Vender" + (" (%d)" % n if n > 0 else "")]], tab, func(id: String) -> void: _abre({"tab": id}))
	match tab:
		"gente":
			ui.note(b, "Cada uno saca la foto y pone el precio. Los avisos cambian cada dos días.")
			_grilla(b, Life.ruedas.avisos().map(func(x: Dictionary) -> Array:
				return [x.model, VehicleRegistry.config(x.model).display_name, "%s km · %s" % [Life.num(float(x.km)), Life.red.cuenta(x.de).get("n", "")], float(x.price), func() -> void: _abre({"tab": tab, "aviso": x.id})]))
		"vender": _vender(b)
		_:
			var ord: String = a.get("ord", "precio")
			ui.buttons(b, ORDEN.map(func(o: Array) -> Array: return [o[1], func() -> void: _abre({"tab": tab, "ord": o[0]}), ord == o[0]]))
			var l := Life.ruedas.nuevos("moto" if tab == "motos" else "auto")
			if ord == "caro":
				l.reverse()
			elif ord == "rapido":
				l.sort_custom(func(x: String, y: String) -> bool: return VehicleRegistry.config(x).top_speed_kmh > VehicleRegistry.config(y).top_speed_kmh)
			_grilla(b, l.map(func(m: String) -> Array:
				var cf := VehicleRegistry.config(m)
				return [m, cf.full_name(), "%d CV · %d km/h" % [int(cf.horsepower()), int(cf.top_speed_kmh)], Life.garage.price(m), func() -> void: _abre({"tab": tab, "ord": ord, "model": m})]))


## Tarjetas de a tres: [modelo, titulo, detalle, precio, al tocar].
func _grilla(b: VBoxContainer, l: Array) -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	b.add_child(g)
	for e: Array in l:
		var q := PanelContainer.new()
		q.add_theme_stylebox_override("panel", UITheme.box(Color(1, 1, 1, 0.06), 12, 0, UITheme.LINE, Vector2(8, 8)))
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		g.add_child(q)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		q.add_child(v)
		v.add_child(_foto(e[0], Vector2(0, 170), e[4]))
		for t: Array in [[e[1], 20, UITheme.TEXT, true], [e[2], 16, UITheme.MUTED, false], [Life.money(e[3]), 22, Color("7fd08a"), true]]:
			var x := UITheme.label(t[0], t[1], t[2], t[3])
			x.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			x.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(x)


func _nuevo(a: Dictionary) -> void:
	var m: String = a.model
	var cf := VehicleRegistry.config(m)
	var sp := Life.garage.spec(m)
	var off := Life.events.discount("cars_new") if sp.shop == "dealer_new" else 1.0
	var p := Life.garage.price(m) * off
	var b := ui.panel(cf.full_name(), Life.money(p) + ("  ·  oferta de hoy" if off < 1.0 else ""), 0.6, func() -> void: _abre({"tab": a.get("tab", "autos"), "ord": a.get("ord", "precio")}))
	b.add_child(_foto(m, Vector2(0, 330)))
	ui.note(b, cf.description, UITheme.TEXT)
	var r := cf.ratings()
	for k: String in r:
		b.add_child(StatBar.make(k, r[k]))
	ui.note(b, "Consumo %.1f %s/100 km   ·   tanque %d   ·   %d plazas   ·   tracción %s" % [float(sp.use), "kWh" if sp.fuel == "eléctrico" else "L", int(sp.tank), int(sp.seats), cf.drive_name()])
	var col: String = a.get("paint", "")
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 10)
	b.add_child(f)
	for c: Color in GaragePalette.PAINTS:
		var s := Swatch.new()
		s.color = c
		s.custom_minimum_size = Vector2(54, 54)
		s.selected = col == c.to_html(false)
		s.picked.connect(func(_x: Variant = null) -> void: set_arg("paint", c.to_html(false)))
		f.add_child(s)
	var tienda: PagesShop = ui._mods.filter(func(x: LifePages) -> bool: return x is PagesShop)[0]
	ui.buttons(b, [["Comprar · " + Life.money(p), func() -> void: _listo(tienda.compra_nuevo(m, col, false, off)), true], ["En cuotas · anticipo " + Life.money(p * 0.3), func() -> void: _listo(tienda.compra_nuevo(m, col, true, off))]])
	ui.note(b, "Lo trae una grúa y queda estacionado cerca de donde estés.")


func _listo(c: Dictionary) -> void:
	if c.is_empty():
		return
	ui.close()
	world.fleet._scan = 0.0
	Life.notify("¡Es tuyo!", "%s: la grúa lo deja estacionado cerca tuyo." % Life.garage.title(c), "good")
	Life.save_game()
	await world.get_tree().create_timer(0.5).timeout
	var p := world.fleet.position_of(c)
	if p.is_finite():
		world.set_target(Life.garage.title(c), p)


func _aviso(x: Dictionary) -> void:
	var cf := VehicleRegistry.config(x.model)
	var c := Life.red.cuenta(x.de)
	var b := ui.panel(cf.display_name, Life.money(float(x.price)) + "  ·  envío " + Life.money(LifeRuedas.ENVIO), 0.6, func() -> void: _abre({"tab": "gente"}))
	b.add_child(_foto(x.model, Vector2(0, 330)))
	ui.row(b, c.get("n", ""), "«%s»" % x.t, [["Perfil", func() -> void: ui.open("tanzaku", {"de": x.de})]], PagesRed.Cara.new(c))
	ui.note(b, "Estado %d %%   ·   %s km   ·   %d CV   ·   %d km/h" % [int(float(x.q) * 100.0), Life.num(float(x.km)), int(cf.horsepower()), int(cf.top_speed_kmh)], UITheme.TEXT)
	var l := [["Comprar · " + Life.money(float(x.price) + LifeRuedas.ENVIO), func() -> void: _listo(Life.ruedas.comprar(x)), true]]
	if float(x.baja) < 0.0:
		l.append(["Pedir rebaja", func() -> void:
			var si := Life.ruedas.regatear(x)
			Life.notify(c.get("n", ""), "Dale, te lo dejo en %s." % Life.money(float(x.price)) if si else "No, ese es el precio. Ya es un regalo.", "good" if si else "bad")
			ui.refresh()])
	ui.buttons(b, l)


func _vender(b: VBoxContainer) -> void:
	if Life.s.cars.is_empty():
		ui.note(b, "Cuando tengas un auto o una moto vas a poder publicarlo acá.")
		return
	ui.note(b, "Publicás el aviso y la gente te hace ofertas: la primera tarda unas dos horas. Suelen pagar algo más que la concesionaria.")
	for c: Dictionary in Life.s.cars:
		var id := str(int(c.uid))
		var det := "Estado %d %%  ·  %s km  ·  vale unos %s" % [int(Life.garage.condition(c) * 100.0), Life.num(float(c.km)), Life.money(Life.garage.value(c))]
		if not c.has("aviso"):
			ui.row(b, Life.garage.title(c), det, [["Publicar", act(func() -> void: Life.ruedas.publicar(c)), true]], _foto(c.model, Vector2(150, 96)))
			continue
		var o := Life.ruedas.oferta(c)
		if o.is_empty():
			ui.row(b, Life.garage.title(c), "Publicado. " + ("Nadie más preguntó: bajalo y probá otro día." if int(c.aviso.no) >= 4 else "Esperando ofertas."), [["Bajar el aviso", act(func() -> void: Life.ruedas.bajar(c))]], _foto(c.model, Vector2(150, 96)))
		else:
			ui.row(b, "%s ofrece %s" % [Life.red.cuenta(o.de).get("n", ""), Life.money(o.price)], "Por %s. «%s»" % [Life.garage.title(c), o.t], [["Vender", func() -> void:
				if world.fleet.uid == id:
					world.leave_car(true)
				Life.garage.sell(id, float(o.price))
				world.fleet._free(id)
				Life.notify("Vendido", "%s por %s." % [Life.garage.title(c), Life.money(o.price)], "good")
				ui.refresh(), true], ["No, gracias", act(func() -> void: Life.ruedas.rechazar(c))]], _foto(c.model, Vector2(150, 96)))

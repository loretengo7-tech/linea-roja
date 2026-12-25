class_name PagesManga
extends LifePages
## Cafe manga, estanteria y lector.

const PACKS := [["Una hora", 1.0, 3.0, "Para leer un tomo al paso."], ["Tres horas", 3.0, 7.0, "Con barra de bebidas libre."], ["Paquete nocturno", 9.0, 16.0, "Hasta la mañana, con manta, ducha y bebidas."]]
const DRINKS := [["Soda de melón", "melon_soda", "sip"], ["Té verde", "tea", "sip"], ["Café con leche", "latte", "sip"], ["Helado", "icecream", "eat"], ["Sopa de miso", "r_miso", "eat"]]


## Recepcion y cabina. El turno queda guardado: se puede salir de la pantalla y volver a la cabina.
func mangacafe(a: Dictionary) -> void:
	var here: String = world.insides.at
	var left := _left(here)
	var b := ui.panel(a.get("name", "Café manga"), "Tu cabina: quedan " + _span(left) if left > 0.0 else "Cabina privada, mangas y barra libre", 0.5)
	if left <= 0.0:
		for p: Array in PACKS:
			ui.row(b, p[0], p[3], [["Entrar", func() -> void:
				if Life.bank.pay(p[2], "Café manga: " + String(p[0]).to_lower()):
					Life.s["cabina"] = {"at": here, "until": Life.s.minutes + p[1] * 60.0, "night": p[1] > 8.0}
					_enter()
					ui.refresh(), true]], null, Life.money(p[2]))
		ui.note(b, "Se deja el calzado en la puerta y se habla bajito. Los menores no pueden pasar la noche.")
		return
	ui.title(b, "En la cabina")
	ui.row(b, "Leer mangas", "%d tomos en la estantería" % (Mangas.free_list().size() + Mangas.own_list().size()), [["Elegir", func() -> void:
		_enter()
		ui.open("mangas", {"cabina": true}), true]])
	ui.row(b, "Dormir en la cabina", "Futón, almohada y luz bajita. Despertás cuando termina tu turno." if left > 45.0 else "Queda poco turno para dormir.", [["Dormir", _nap.bind(left), true, left <= 45.0 or (Look.minor() and Life.s.cabina.night)]])
	ui.row(b, "Ducha", "Toallas y secador incluidos.", [["Ducharse", _shower, false, Life.needs.v("hygiene") > 96.0]], null, "Gratis" if Life.s.cabina.night else Life.money(2.0))
	ui.title(b, "Barra libre")
	ui.buttons(b, DRINKS.map(func(d: Array) -> Array: return [d[0], _drink.bind(d)]))
	ui.buttons(b, [["Salir de la cabina", func() -> void:
		Life.s.erase("cabina")
		ui.close()]])


func _left(here: String) -> float:
	var c: Variant = Life.s.get("cabina")
	return maxf(float(c.until) - Life.s.minutes, 0.0) if c is Dictionary and c.at == here and here != "" else 0.0


static func _span(m: float) -> String:
	return "%d h %02d min" % [int(m) / 60, int(m) % 60] if m >= 60.0 else "%d min" % int(m)


func _booth() -> Variant:
	var it := world.insides.current()
	if it:
		for f: Dictionary in it.records:
			if f.id == "jp_cabina_manga":
				return it.global_transform * Interior.xf_of(f)
	return null


## Te acomoda en el futon de una cabina, mirando la mesita.
func _enter(anim := "read_sit") -> void:
	var x: Variant = _booth()
	var w := world.walker
	if x == null or w.mode != Walker.Mode.FOOT:
		return
	if not Life.s.cabina.has("back"):
		Life.s.cabina["back"] = [w.global_position.x, w.global_position.y, w.global_position.z]
	w.pose(anim if w.human.knows(anim) else "sit", x * Vector3(0.0, 0.14, 0.3), x.basis.get_euler().y + PI)


func _nap(left: float) -> void:
	ui.close()
	var w := world.walker
	var back := w.global_position
	var x: Variant = _booth()
	if x != null:
		w.pose("sleep", x * Vector3(0.0, 0.18, 0.1), x.basis.get_euler().y + PI)
		world.cam.pitch = -0.6
	else:
		w.pose("sit", back, w.facing)
	world.net.share.rest(left / 60.0, 6.0, back, func() -> void:
		Life.s.erase("cabina")
		Life.needs.add("stress", -14.0)
		Life.notify("Se terminó tu turno", "Dormiste entre tomos de manga. Hay café en la barra.", "good"))


func _shower() -> void:
	if not Life.s.cabina.night and not Life.bank.pay(2.0, "Ducha del café manga"):
		return
	ui.close()
	world.actions.shib._rest("", 15.0, func() -> void:
		Life.needs.shower()
		Life.needs.add("stress", -8.0)
		Life.notify("Ducha lista", "Con toalla caliente y todo.", "good"))


func _drink(d: Array) -> void:
	ui.close()
	world.walker.stand()
	world.actions.perform(d[2], 2.6, 4.0, func() -> void:
		Life.needs.apply(Life.data.items.get(d[1], Life.data.items.tea), 0.8)
		Life.notify(d[0], "De la barra libre.", "good"), d[1] if Life.data.items.has(d[1]) else "tea")


# ---------------------------------------------------------------- estanteria y lector

func mangas(a: Dictionary) -> void:
	var tab: String = a.get("tab", "libres")
	var b := ui.panel("Mangas", "Seguís siempre desde la página donde dejaste", 0.55)
	ui.tabs(b, [["libres", "Estantería"], ["mios", "Mis mangas"]], tab, func(x: String) -> void: set_arg("tab", x))
	var l := Mangas.own_list(tab == "mios") if tab == "mios" else Mangas.free_list()
	for e: Dictionary in l:
		var p := Mangas.at(e.id)
		var sub := "%s · %d páginas" % [e.autor, e.paginas]
		if Mangas.done(e.id) > 0:
			sub += " · leído"
		var pic: Control = null
		if e.has("tapa"):
			var t := TextureRect.new()
			t.texture = load(e.tapa)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			t.custom_minimum_size = Vector2(62, 88)
			pic = t
		ui.row(b, e.titulo, sub, [["Seguir (pág. %d)" % (p + 1) if p > 0 else "Leer", func() -> void: ui.open("manga_read", {"id": e.id, "cabina": a.get("cabina", false)}), true]], pic)
	if tab == "mios":
		if l.is_empty():
			ui.note(b, "Todavía no copiaste ninguno.", UITheme.TEXT)
		ui.note(b, "Archivos CBZ o ZIP, o una carpeta con las páginas. En el iPhone: app Archivos → En mi iPhone → Akai Yoru → manga." if OS.get_name() == "iOS" else "Archivos CBZ o ZIP, o una carpeta con las páginas, en: " + ProjectSettings.globalize_path(Mangas.folder()))
		ui.buttons(b, [["Actualizar", func() -> void: ui.refresh()]])
	else:
		ui.title(b, "Créditos")
		for e: Dictionary in l:
			ui.note(b, "%s — %s" % [e.titulo, e.credito], UITheme.MUTED, 17)


func manga_read(a: Dictionary) -> void:
	var e := Mangas.find(a.id)
	if e.is_empty():
		mangas({})
		return
	var v := MangaView.new()
	v.setup(e, Mangas.at(e.id))
	v.turned.connect(func(p: int) -> void:
		Mangas.mark(e.id, p)
		Life.advance(1.5)
		Life.needs.add("stress", -0.8))
	v.closed.connect(func() -> void: ui.open("mangas", {"tab": "mios" if String(e.id).begins_with("mio:") else "libres", "cabina": a.get("cabina", false)}))
	v.ended.connect(func() -> void:
		var first := Mangas.finish(e.id) == 1
		if first:
			Life.gain("style", 6.0)
			Life.needs.add("stress", -12.0)
		Life.notify("Fin de «%s»" % e.titulo, "Quedó marcado como leído.", "good")
		ui.open("mangas", {"tab": "mios" if String(e.id).begins_with("mio:") else "libres", "cabina": a.get("cabina", false)}))
	ui._screen.add_child(v)

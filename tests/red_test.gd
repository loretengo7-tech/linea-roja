extends Node
## Tanzaku y la computadora: que las publicaciones salgan solas y en orden, publicar, comentar, seguir, y cada programa del escritorio.
## Con pantalla (xvfb) y una carpeta como argumento, deja una captura de cada ventana.
var ok := 0
var bad := 0
var w: OpenWorld
var fotos := ""


func t(n: String, c: bool) -> void:
	ok += int(c)
	bad += int(not c)
	print(("  ok    " if c else "FALLA ") + n)


func boton(txt: String) -> bool:
	for b: Node in w.ui._screen.find_children("*", "Button", true, false):
		if b.text.strip_edges() == txt and not b.disabled and not b.is_queued_for_deletion():
			b.pressed.emit()
			return true
	return false


func textos() -> String:
	var o := ""
	for l: Node in w.ui._screen.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			o += l.text + "\n"
	return o


func saca(n: String) -> void:
	await get_tree().create_timer(0.35).timeout
	if fotos != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [fotos, n], 0.9)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	fotos = a[0] if a.size() else ""
	Life.dir = "user://prueba_red_"
	Life.new_game(7, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	_red()
	_mado()
	_ruedas()
	if fotos == "logica":
		print("red: %d bien, %d mal" % [ok, bad])
		get_tree().quit(1 if bad else 0)
		return
	Life.s.needs_on = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	await get_tree().create_timer(1.0).timeout
	await _pantallas()
	print("red: %d bien, %d mal" % [ok, bad])
	get_tree().quit(1 if bad else 0)


func _red() -> void:
	var r := Life.red
	r.al_dia()
	Life.s.minutes += 60.0 * 24 * 6
	r.al_dia()
	var L: Array = r.rec().posts
	t("hay publicaciones (%d)" % L.size(), L.size() > 12)
	var orden := true
	for i in range(1, L.size()):
		orden = orden and float(L[i - 1].at) >= float(L[i].at)
	t("la mas nueva primero", orden)
	t("nadie de la historia antes de conocerlo", L.all(func(p: Dictionary) -> bool: return r.existe(p.de)))
	Life.story.rec().done.append("a01")
	var conocida := false
	for d in 20:
		Life.s.minutes += 1440.0
		r.al_dia()
		conocida = conocida or L.any(func(p: Dictionary) -> bool: return p.de == "kiku")
	t("despues del primer episodio aparece Kiku", conocida)
	t("no crece sin limite (%d)" % L.size(), L.size() <= LifeRed.MAX)
	var antes := r.seguidores()
	var p := r.publicar("Hola")
	Life.s.minutes += 600.0
	r.al_dia()
	t("a lo propio le llegan me gusta (%d) y comentarios (%d)" % [p.l, p.com.size()], p.l >= 1.0 and p.com.size() >= 1)
	t("suma seguidores", r.seguidores() > antes)
	var de_mora := {"id": 1, "de": "mora", "mg": false, "com": [], "at": Life.s.minutes, "l": 0.0, "tope": 1.0, "t": ""}
	var f := float(Life.social.rec("mora").f)
	r.gustar(de_mora)
	r.gustar(de_mora)
	r.gustar(de_mora)
	t("un me gusta suma amistad una sola vez", is_equal_approx(float(Life.social.rec("mora").f), f + 0.4))
	t("vacio no se publica", r.publicar("  ").is_empty())
	t("el avance sobrevive al guardado", JSON.parse_string(JSON.stringify(Life.s.red)).posts.size() == L.size())


func _mado() -> void:
	ShibuyaPlan.ensure()
	var r := Life.mado
	var b: Dictionary = Life.data.mado
	t("toda foto de Mado y de Tanzaku existe", (b.posts + Life.data.red.posts).all(func(p: Dictionary) -> bool: return not p.has("f") or ResourceLoader.exists("res://assets/red/%s.webp" % p.f)))
	t("las cuentas y los lugares existen", b.posts.all(func(p: Dictionary) -> bool: return Life.data.red.cuentas.has(p.de) and p.get("c", []).all(func(x: Array) -> bool: return Life.data.red.cuentas.has(x[0])) and (not p.has("z") or ShibuyaPlan.infos.has(p.z))) and b.vivas.de.all(func(x: String) -> bool: return Life.data.red.cuentas.has(x)))
	r.al_dia()
	var L: Array = r.rec().posts
	t("la primera vez ya hay fotos (%d)" % L.size(), L.size() >= 5)
	t("todas con imagen", L.all(func(p: Dictionary) -> bool: return PagesMado.textura(p) != null))
	var n := L.size()
	for d in 12:
		Life.s.minutes += 1440.0
		r.al_dia()
	t("la gente sigue subiendo (%d)" % L.size(), L.size() > n and L.size() <= LifeRed.MAX)
	t("nadie antes de conocerlo", L.all(func(p: Dictionary) -> bool: return r.existe(p.de)))
	t("momentos: uno por cuenta", r.momentos().size() > 0)
	var antes: int = Life.red.rec().posts.size()
	var im := Image.create(900, 600, false, Image.FORMAT_RGB8)
	var ruta := r.guardar_foto(im)
	r.viva("mei", "hola", ruta, "shibuya", [])
	t("la foto viva entra primera", L.filter(func(p: Dictionary) -> bool: return float(p.at) <= Life.s.minutes)[0].get("viva", false) and FileAccess.file_exists(ruta))
	t("no se mezcla con Tanzaku", Life.red.rec().posts.size() == antes and not r.toca_viva())
	for i in LifeMado.VIVAS:
		r.viva("mei", "hola", r.guardar_foto(im), "shibuya", [])
	t("las viejas se borran del disco", not FileAccess.file_exists(ruta) and L.filter(func(p: Dictionary) -> bool: return p.get("viva", false)).size() == LifeMado.VIVAS)
	var p := r.publicar("mía", r.guardar_foto(im))
	Life.s.minutes += 600.0
	r.al_dia()
	t("a la propia le llegan me gusta y comentarios", p.l >= 1.0 and p.com.size() >= 1)
	for x: Dictionary in L.filter(func(q: Dictionary) -> bool: return q.get("foto", "") != ""):      # las vacias de la prueba no van en las capturas
		DirAccess.remove_absolute(x.foto)
		L.erase(x)
	var plata := Life.s.cash as float
	var i := r.girar()
	t("la ruleta paga una vez por dia y nunca da el auto", LifeMado.PREMIOS[i] >= 0.0 and is_equal_approx(Life.s.cash - plata, LifeMado.PREMIOS[i]) and not r.puede_girar())
	t("Mado sobrevive al guardado", JSON.parse_string(JSON.stringify(Life.s.mado)).posts.size() == L.size())


func _ruedas() -> void:
	var r := Life.ruedas
	t("hay autos y motos nuevos (%d y %d)" % [r.nuevos("auto").size(), r.nuevos("moto").size()], r.nuevos("auto").size() > 25 and r.nuevos("moto").size() > 15)
	t("todo lo que se vende tiene foto", r.nuevos().all(func(m: String) -> bool: return ResourceLoader.exists(LifeRuedas.foto(m))))
	var a := r.avisos()
	t("avisos de la gente", a.size() == LifeRuedas.POR_TANDA and a.any(func(x: Dictionary) -> bool: return LifeRuedas.es_moto(x.model)) and a == r.avisos())
	Life.s.bank = 0.0
	Life.s.cash = 0.0
	var x: Dictionary = a[0]
	t("sin plata no se compra", r.comprar(x).is_empty() and x in r.avisos())
	Life.s.bank = 1000000.0
	var pide := float(x.price)
	var si := r.regatear(x)
	t("la rebaja se pide una vez", (float(x.price) < pide) == si and not r.regatear(x))
	var plata: float = Life.s.bank + Life.s.cash
	var autos: int = Life.s.cars.size()
	var c := r.comprar(x)
	t("comprar cobra precio y envio", is_equal_approx(plata - Life.s.bank - Life.s.cash, float(x.price) + LifeRuedas.ENVIO) and Life.s.cars.size() == autos + 1 and not x in r.avisos())
	t("no se compra dos veces", r.comprar(x).is_empty() and Life.s.cars.size() == autos + 1)
	r.publicar(c)
	t("la oferta tarda", r.oferta(c).is_empty())
	Life.s.minutes += 130.0
	var o := r.oferta(c)
	t("llega una oferta y no cambia al mirarla", not o.is_empty() and o.price == r.oferta(c).price and r.esperan() == 1)
	r.rechazar(c)
	t("al rechazar hay que esperar", r.oferta(c).is_empty())
	Life.s.minutes += 130.0
	o = r.oferta(c)
	plata = Life.s.bank + Life.s.cash
	t("vender paga la oferta", Life.garage.sell(str(int(c.uid)), float(o.price)) and is_equal_approx(Life.s.bank + Life.s.cash - plata, float(o.price)) and Life.s.cars.size() == autos)
	Life.s.minutes += 2880.0
	t("los avisos se renuevan", r.avisos() != a)
	t("Rueda Libre sobrevive al guardado", JSON.parse_string(JSON.stringify(Life.s.ruedas)).avisos.size() == LifeRuedas.POR_TANDA)


func _pantallas() -> void:
	var u := w.ui
	var solo := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""      # <carpeta> mado: nada mas que esas pantallas
	u.open("phone", {})
	await saca("telefono")
	for x: Array in [["mado", {}, "Tu historia"], ["mado", {"tab": "todo"}, ""], ["mado", {"tab": "ruleta"}, "nadie ganó el auto"], ["mado", {"tab": "yo"}, "seguidores"], ["mado", {"id": Life.mado.rec().posts[-1].id}, "Comentarios"], ["mado", {"momento": 0}, "hace"], ["mado", {"de": "mei"}, "@mei"],
			["mado", {"tab": "nuevo"}, "Nueva publicación"], ["ruedas", {}, "Rueda Libre"], ["ruedas", {"tab": "motos"}, "km/h"], ["ruedas", {"model": "yoru_1000"}, "grúa"], ["ruedas", {"tab": "gente"}, "avisos"],
			["ruedas", {"tab": "gente", "aviso": Life.ruedas.avisos()[0].id}, "Estado"], ["ruedas", {"tab": "vender"}, "Rueda Libre"]]:
		if solo != "" and x[0] != solo:
			continue
		u.open(x[0], x[1])
		await saca("%s_%s" % [x[0], "_".join(x[1].keys().map(func(k: String) -> String: return k + str(x[1][k])))])
		t("pantalla %s %s" % [x[0], x[1]], x[2] == "" and u.page == x[0] or x[2] != "" and textos().contains(x[2]))
		if x[0] == "mado" and x[1].is_empty():
			var b: Control = u._scroller.get_child(0)
			for q: Node in b.find_children("*", "Label", true, false):
				if q.text.begins_with("¡OFERTA"):
					u._scroller.scroll_vertical = int(q.global_position.y - b.global_position.y) - 90
					break
			await saca("mado_aviso")
			t("hay publicidad en el inicio", textos().contains("Publicidad."))
	u.close()
	u.open("mado", {"pc": true})
	await saca("mado_compu")
	t("Mado en la computadora", textos().contains("Tu historia"))
	u.close()
	if solo != "":
		return
	u.open("tanzaku", {})
	await saca("tanzaku_tel")
	t("Tanzaku en el telefono", textos().contains("Tanzaku") and textos().contains("@"))
	for x in ["Siguiendo", "Gente", "Mi perfil", "Publicar"]:
		t("pestaña " + x, boton(x))
		await get_tree().process_frame
	var mio: Dictionary = Life.red.rec().posts[0]
	u.open("tanzaku", {"id": mio.id})
	await saca("tanzaku_post")
	var n: int = mio.com.size()
	Life.red.comentar(mio, "¡Qué bueno!")
	u.refresh()
	await get_tree().process_frame
	t("comentario propio", mio.com.size() == n + 1 and textos().contains("¡Qué bueno!"))
	u.close()
	u.open("compu", {})
	await saca("compu")
	t("escritorio", textos().contains("Navegador") and boton("Navegador"))
	await get_tree().process_frame
	await saca("web")
	t("portada", textos().contains("Akai Noticias"))
	u.open("web", {"q": "kioto"})
	await saca("web_kioto")
	t("busca un lugar", textos().contains("Kioto"))
	u.open("web", {"lugar": "oze"})
	t("articulo", textos().contains("humedal"))
	u.open("web", {"q": "zzzz"})
	t("sin resultados", textos().contains("Sin resultados"))
	u.open("subs", {})
	t("subtitular se ofrece", boton("Empezar"))
	await get_tree().process_frame
	await saca("subs")
	var plata: float = Life.s.bank
	for i in PagesPC.TURNO:
		t("frase %d con voz y tres opciones" % (i + 1), AudioManager.hay_voz(u.args.voz) and u.args.ops.size() == 3)
		for q: Node in u._screen.find_children("*", "Label", true, false):
			if q.text == u.args.es and not q.is_queued_for_deletion():
				var c: Node = q
				while not c is PanelContainer:
					c = c.get_parent()
				c.find_children("*", "Button", true, false)[0].pressed.emit()
				break
		await get_tree().process_frame
	t("paga lo justo", is_equal_approx(Life.s.bank - plata, PagesPC.PAGA * PagesPC.TURNO))
	u.open("fotos", {})
	t("fotos", textos().contains("Fotos"))
	u.open("dibujo", {})
	var l: Node = u._screen.find_children("*", "TextureRect", true, false).filter(func(x: Node) -> bool: return x is PagesPC.Lienzo)[0]
	l._raya(Vector2(100, 100), Vector2(600, 300))
	l._raya(Vector2(600, 300), Vector2(700, 90))
	await saca("dibujo")
	t("el trazo queda pintado", l.im.get_pixel(350, 200).v < 0.4)
	u.open("minas", {})
	var m: PagesPC = u._mods.filter(func(x: LifePages) -> bool: return x is PagesPC)[0]
	m._toca(30)
	u.refresh()
	await saca("minas")
	t("la primera nunca es mina", m._minas.fin != 2 and m._minas.abiertas.size() > 1)
	for i in m._minas.w * m._minas.h:
		if not i in m._minas.minas:
			m._toca(i)
	t("se puede ganar", m._minas.fin == 1)
	u.open("notas", {})
	await saca("notas")
	t("notas", u._screen.find_children("*", "TextEdit", true, false).size() == 1)
	u.open("bank", {"tab": "log"})
	await saca("banco_pc")
	t("el banco se abre en la ventana", u._compu and textos().contains("Banco"))
	u.close()
	t("apagada", not u._compu and u.page == "")
	u.open("phone", {})
	await get_tree().process_frame
	t("el telefono sigue siendo telefono", u._handset)
	await saca("telefono")
	u.close()

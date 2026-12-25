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


func _pantallas() -> void:
	var u := w.ui
	u.open("tanzaku", {})
	await saca("tanzaku_tel")
	t("Tanzaku en el telefono", textos().contains("Tanzaku") and textos().contains("@"))
	for x in ["Siguiendo", "Gente", "Mi perfil", "Publicar"]:
		t("pestaña " + x, boton(x))
		await get_tree().process_frame
	u.open("tanzaku", {"id": Life.red.rec().posts[0].id})
	await saca("tanzaku_post")
	var n: int = Life.red.rec().posts[0].com.size()
	Life.red.comentar(Life.red.rec().posts[0], "¡Qué bueno!")
	u.refresh()
	t("comentario propio", Life.red.rec().posts[0].com.size() == n + 1 and textos().contains("¡Qué bueno!"))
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

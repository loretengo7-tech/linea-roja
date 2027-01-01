class_name PagesPC
extends LifePages
## Computadora de casa, de la escuela o del cafe: escritorio con ventanas. Las aplicaciones del telefono se abren aca adentro
## y ademas tiene las suyas: navegador, subtitulado (trabajo), fotos, dibujo, buscaminas y notas.

const PROPIAS := [["web", "Navegador", "2f6fd0"], ["tanzaku", "Tanzaku", "d0446e"], ["subs", "Subtitular", "8a6d2f"], ["fotos", "Fotos", "3f9aa8"], ["dibujo", "Dibujo", "e0873a"], ["minas", "Buscaminas", "55595f"], ["notas", "Notas", "b8952f"]]
const DEL_TELE := ["msgs", "contacts", "bank", "shop", "manga", "props", "jobs", "biz", "maps", "calendar", "weather", "races", "mado", "ruedas", "cars", "friends", "family", "story", "missions"]
const PAGA := 9.0                 ## por renglon bien subtitulado
const TURNO := 6                  ## renglones por encargo
const POR_DIA := 3

var _minas := {}
var _obra: Image
var _tinta := Color("1c1c22")
var _punta := 5.0


class Lienzo extends TextureRect:
	var im: Image
	var tinta: Callable
	var _antes := Vector2.INF
	var _sucio := false
	func _gui_input(e: InputEvent) -> void:
		var p := Vector2.INF
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				p = e.position
			else:
				_antes = Vector2.INF
		elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			p = e.position
		if p != Vector2.INF:
			p *= Vector2(im.get_size()) / size
			_raya(p if _antes == Vector2.INF else _antes, p)
			_antes = p
			accept_event()
	func _raya(a: Vector2, b: Vector2) -> void:
		var t: Array = tinta.call()
		var r: float = t[1]
		var n := int(a.distance_to(b) / maxf(r * 0.4, 1.0)) + 1
		for i in n + 1:
			var c := a.lerp(b, float(i) / n)
			for y in range(int(-r), int(r) + 1):
				var w := int(sqrt(maxf(r * r - y * y, 0.0)))
				im.fill_rect(Rect2i(int(c.x) - w, int(c.y) + y, w * 2 + 1, 1), t[0])
		_sucio = true
	func _process(_dt: float) -> void:
		if _sucio:
			_sucio = false
			(texture as ImageTexture).update(im)


# ---------------------------------------------------------------- escritorio

static func _fondo(u: LifeUI) -> Control:
	var t := TextureRect.new()
	t.texture = AkaiPhone.wall()
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u._screen.add_child(t)
	var m := UITheme.safe_margins(u.root)
	var vp := u.root.size
	var barra := Panel.new()
	barra.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.92), 0, 0, UITheme.LINE, Vector2.ZERO))
	barra.position = Vector2(0, vp.y - 62)
	barra.size = Vector2(vp.x, 62)
	u._screen.add_child(barra)
	var h := HBoxContainer.new()
	h.position = Vector2(m.x + 10, 4)
	h.size = Vector2(vp.x - m.x - m.z - 20, 54)
	h.add_theme_constant_override("separation", 10)
	barra.add_child(h)
	h.add_child(Chip.make("AkaiOS", u.page == "compu", func() -> void: u.open("compu", {})))
	for e: Array in [["web", "Navegador"], ["tanzaku", "Tanzaku"], ["notas", "Notas"]]:
		h.add_child(Chip.make(e[1], u.page == e[0], func() -> void: u.open(e[0], {})))
	var l := UITheme.label("%s   %s" % [Life.date_text(), Life.time_text()], 21)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	h.add_child(Chip.make("Apagar", false, u.close))
	return t


func compu(_a: Dictionary) -> void:
	_fondo(ui)
	var m := UITheme.safe_margins(ui.root)
	var vp := ui.root.size
	var g := GridContainer.new()
	g.columns = maxi(int((vp.x - m.x - m.z - 40.0) / 132.0), 4)
	g.position = Vector2(m.x + 24, m.y + 18)
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 14)
	ui._screen.add_child(g)
	var tele: PagesPhone = ui._mods.filter(func(x: LifePages) -> bool: return x is PagesPhone)[0]
	var lista := PROPIAS.duplicate()
	for id: String in DEL_TELE:
		for e: Array in PagesPhone.APPS:
			if e[0] == id:
				lista.append(e)
	for e: Array in lista:
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 116
		v.add_theme_constant_override("separation", 0)
		g.add_child(v)
		var i := PagesPhone.AppIcon.new()
		i.id = "red" if e[0] == "tanzaku" else e[0]
		i.c = Color(e[2])
		i.px = 74.0
		i.flat = true
		i.focus_mode = Control.FOCUS_NONE
		i.custom_minimum_size = Vector2(116, 78)
		i.badge = Life.red.nuevas() if e[0] == "tanzaku" else tele.badge(e[0])
		i.pressed.connect(func() -> void:
			AudioManager.ui()
			if e in PROPIAS:
				ui.open(e[0], {})
			else:
				tele._launch(e[0]))
		v.add_child(i)
		var l := UITheme.label(e[1], 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_outline_size", 6)
		v.add_child(l)


## Ventana donde se dibuja cualquier pantalla mientras se usa la computadora.
static func ventana(u: LifeUI) -> Control:
	_fondo(u)
	var m := UITheme.safe_margins(u.root)
	var vp := u.root.size
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.975), 12, 1, UITheme.LINE, Vector2.ZERO))
	p.size = Vector2(minf(vp.x - m.x - m.z - 60.0, 1180.0), vp.y - 62.0 - m.y - 26.0)
	p.position = Vector2((vp.x - p.size.x) * 0.5, m.y + 12.0)
	u._screen.add_child(p)
	var hold := Control.new()
	hold.position = Vector2(26, 14)
	hold.size = p.size - Vector2(48, 28)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hold)
	return hold


# ---------------------------------------------------------------- navegador

func web(a: Dictionary) -> void:
	var q: String = a.get("q", "")
	var b := ui.panel("Navegador", "Buscá un lugar, un local, un producto o a una persona", 0.7)
	var t := [q]
	var e := ui.field(b, q, "Buscar…", func(x: String) -> void: t[0] = x, 40)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var busca := func() -> void: ui.open("web", {"q": t[0]})
	e.text_submitted.connect(func(_x: String) -> void: busca.call())
	ui.buttons(b, [["Buscar", busca, true]] + ([["Portada", func() -> void: ui.open("web", {})]] if q != "" or a.has("lugar") else []))
	if a.has("lugar"):
		_lugar(b, a.lugar)
	elif q.strip_edges() != "":
		_resultados(b, q)
	else:
		_portada(b)


func _portada(b: VBoxContainer) -> void:
	ui.title(b, "Akai Noticias")
	Life.red.al_dia()
	var n := 0
	for p: Dictionary in Life.red.rec().posts:
		if p.de in ["akai", "tiempo"] and float(p.at) <= Life.s.minutes and n < 5:
			ui.row(b, p.t, "%s · hace %s" % [Life.red.cuenta(p.de).n, LifeRed.hace(Life.s.minutes - float(p.at))])
			n += 1
	ui.title(b, "Conocer el país")
	var L: Dictionary = Life.data.red.lugares
	ui.buttons(b, L.keys().filter(func(k: String) -> bool: return ShibuyaPlan.infos.has(k)).map(func(k: String) -> Array: return [ShibuyaPlan.infos[k].name, func() -> void: ui.open("web", {"lugar": k})]))


func _lugar(b: VBoxContainer, k: String) -> void:
	var i: Dictionary = ShibuyaPlan.infos[k]
	ui.title(b, "%s  %s" % [i.name, i.get("jp", "")])
	ui.note(b, Life.data.red.lugares[k], UITheme.TEXT, 22)
	var L := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.get("zone", "") == k)
	ui.buttons(b, [["Cómo llegar", func() -> void: go(i.name, LifeStory.place("k:" + k)), true]])
	if not L.is_empty():
		ui.title(b, "Locales (%d)" % L.size())
		for v: Dictionary in L.slice(0, 24):
			ui.row(b, v.name, "", [["Ir", func() -> void: go(v.name, v.out)]])


static func _llano(t: String) -> String:
	t = t.to_lower()
	for r: Array in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ō", "o"], ["ū", "u"], ["ñ", "n"]]:
		t = t.replace(r[0], r[1])
	return t


func _resultados(b: VBoxContainer, q: String) -> void:
	q = _llano(q.strip_edges())
	var n := 0
	for k: String in Life.data.red.lugares:
		if ShibuyaPlan.infos.has(k) and _llano(ShibuyaPlan.infos[k].name).contains(q):
			ui.row(b, ShibuyaPlan.infos[k].name, String(Life.data.red.lugares[k]).left(90) + "…", [["Leer", func() -> void: ui.open("web", {"lugar": k}), true]])
			n += 1
	for id: String in Life.data.red.cuentas:
		var c := Life.red.cuenta(id)
		if Life.red.existe(id) and _llano(c.n).contains(q):
			ui.row(b, c.n, "@%s · %s" % [c.u, c.bio], [["Perfil", func() -> void: ui.open("tanzaku", {"de": id})]], PagesRed.Cara.new(c, 44.0))
			n += 1
	var L := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return _llano(v.get("name", "")).contains(q))
	var at := world.focus()
	L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return at.distance_squared_to(x.out) < at.distance_squared_to(y.out))
	for v: Dictionary in L.slice(0, 12):
		ui.row(b, v.name, "%s · a %s" % [ShibuyaPlan.infos.get(v.get("zone", ""), {"name": "Ciudad Neón"}).name, _dist(at.distance_to(v.out))], [["Ir", func() -> void: go(v.name, v.out)]])
		n += 1
	for id: String in Life.data.items:
		var it: Dictionary = Life.data.items[id]
		if _llano(it.name).contains(q) and n < 30:
			ui.row(b, it.name, "Producto · se pide por Delivery", [["Pedir", func() -> void: ui.open("phone", {"app": "shop"})]], null, Life.money(Life.bag.price(id)))
			n += 1
	if n == 0:
		ui.note(b, "Sin resultados para «%s»." % q)


static func _dist(m: float) -> String: return "%d m" % int(m) if m < 1000.0 else "%.1f km" % (m / 1000.0)


# ---------------------------------------------------------------- subtitular: escuchar en japones y elegir la traduccion

func subs(a: Dictionary) -> void:
	var b := ui.panel("Subtitular", "Escuchá la frase en japonés y elegí qué dijo", 0.6)
	var r: Dictionary = Life.s.get("subs", {"d": -1, "n": 0})
	if int(r.d) != Life.day():
		r = {"d": Life.day(), "n": 0}
	Life.s["subs"] = r
	var frases := _frases()
	if frases.size() < 12:
		ui.note(b, "Los encargos se abren cuando termines el primer episodio de la historia: las frases salen de lo que ya viviste.")
		return
	if not a.has("ronda"):
		ui.row(b, "Encargo de %d frases" % TURNO, "Hoy hiciste %d de %d. Lleva una hora." % [int(r.n), POR_DIA], [["Empezar", func() -> void: _ronda(0, 0), true, int(r.n) >= POR_DIA]], null, "hasta " + Life.money(PAGA * TURNO))
		return
	if int(a.ronda) >= TURNO:
		ui.title(b, "Entregado")
		ui.note(b, "%d de %d bien. Cobraste %s." % [int(a.bien), TURNO, Life.money(PAGA * int(a.bien))], UITheme.TEXT, 24)
		ui.buttons(b, [["Volver", func() -> void: ui.open("subs", {}), true]])
		return
	ui.note(b, "Frase %d de %d · %d bien" % [int(a.ronda) + 1, TURNO, int(a.bien)])
	ui.buttons(b, [["Escuchar", func() -> void: AudioManager.voz(a.voz), true]])
	for o: String in a.ops:
		ui.row(b, o, "", [["Es esta", func() -> void:
			var ok: bool = o == a.es
			AudioManager.ui()
			AudioManager.callar()
			Life.notify("¡Bien!" if ok else "No era esa", "" if ok else "Decía: " + String(a.es), "good" if ok else "bad")
			_ronda(int(a.ronda) + 1, int(a.bien) + int(ok))]])


func _ronda(n: int, bien: int) -> void:
	if n >= TURNO:
		var r: Dictionary = Life.s.subs
		r.n = int(r.n) + 1
		if bien > 0:
			Life.bank.earn(PAGA * bien, "Subtitulado")
		Life.gain("business", 6.0 * bien)
		Life.advance(60.0)
		ui.open("subs", {"ronda": n, "bien": bien})
		return
	var f := _frases()
	f.shuffle()
	var e: Array = f[0]
	var ops := [e[1]]
	for q: Array in f:
		if ops.size() < 3 and not q[1] in ops:
			ops.append(q[1])
	ops.shuffle()
	ui.open("subs", {"ronda": n, "bien": bien, "voz": e[0], "es": e[1], "ops": ops})
	AudioManager.voz(e[0])


## Renglones con voz de los episodios ya terminados: [archivo, texto].
func _frases() -> Array:
	var o := []
	for c: Dictionary in Life.story.chapters():
		if Life.story.done(c.id):
			for s: Dictionary in c.steps:
				for l: Variant in s.get("lines", []) + s.get("tras", []):
					if l is Array and l.size() > 1 and not l[0] in ["narra", "voz", "yo", "yoru"] and String(l[1]).length() in range(14, 90):
						var k := StoryRun.clave_voz(l[0], l[1], StoryRun.look_of(l[0]).get("sex", "f"))
						if AudioManager.hay_voz(k):
							o.append([k, StoryRun.dicho(l[1])])
	return o


# ---------------------------------------------------------------- fotos y dibujo

func fotos(a: Dictionary) -> void:
	var ver: String = a.get("ver", "")
	var b := ui.panel("Fotos", "Cámara, dibujos y álbum de Akari", 0.7, (func() -> void: ui.open("fotos", {})) if ver != "" else Callable())
	if ver != "":
		var t := TextureRect.new()
		t.texture = PagesRed.mini_de(ver) if ver.ends_with(".jpg") else ImageTexture.create_from_image(Image.load_from_file(ver))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(0, ui.root.size.y * 0.55)
		b.add_child(t)
		ui.buttons(b, [["Publicar en Tanzaku", func() -> void: ui.open("tanzaku", {"tab": "nuevo", "foto": ver}), true], ["De fondo de pantalla", func() -> void:
			AkaiPhone.prefs()["wall"] = ver
			Life.touch()
			ui.refresh()]])
		return
	var L := PagesRed.archivos()
	if L.is_empty():
		ui.note(b, "Todavía no hay fotos. Sacá alguna con la cámara del teléfono.")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	b.add_child(g)
	for r: String in L:
		var q := TextureButton.new()
		q.texture_normal = PagesRed.mini_de(r)
		q.ignore_texture_size = true
		q.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		q.custom_minimum_size = Vector2(262, 150)
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		q.pressed.connect(func() -> void:
			AudioManager.ui()
			ui.open("fotos", {"ver": r}))
		g.add_child(q)


func dibujo(_a: Dictionary) -> void:
	var b := ui.panel("Dibujo", "Lo que guardes queda en Fotos", 0.7)
	if _obra == null:
		_limpia()
	ui.buttons(b, [["Negro", "1c1c22"], ["Rojo", "d0302c"], ["Naranja", "f08a2c"], ["Amarillo", "f4cf4a"], ["Verde", "3f9a5a"], ["Azul", "2f6fd0"], ["Rosa", "f090b0"], ["Piel", "f6d3b8"], ["Goma", "faf6ec"]].map(func(e: Array) -> Array:
		return [e[0], act(func() -> void: _tinta = Color(e[1])), _tinta == Color(e[1])]))
	ui.buttons(b, [["Fino", 2.0], ["Medio", 5.0], ["Grueso", 14.0]].map(func(e: Array) -> Array: return [e[0], act(func() -> void: _punta = e[1]), _punta == e[1]]) + [
		["Empezar de nuevo", act(_limpia)], ["Guardar", func() -> void:
			DirAccess.make_dir_recursive_absolute("user://fotos")
			var ok := _obra.save_png("user://fotos/linea_roja_%d.png" % int(Time.get_unix_time_from_system())) == OK
			Life.needs.add("stress", -4.0)
			Life.notify("Dibujo guardado" if ok else "No se pudo guardar", "Está en Fotos." if ok else "", "good" if ok else "bad"), true]])
	var l := Lienzo.new()
	l.im = _obra
	l.texture = ImageTexture.create_from_image(_obra)
	l.tinta = func() -> Array: return [_tinta, _punta]
	l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l.custom_minimum_size = Vector2(0, 470)
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_child(l)


func _limpia() -> void:
	_obra = Image.create(1040, 470, false, Image.FORMAT_RGB8)
	_obra.fill(Color("faf6ec"))


# ---------------------------------------------------------------- buscaminas

func minas(_a: Dictionary) -> void:
	if _minas.is_empty():
		_reparte()
	var M := _minas
	var b := ui.panel("Buscaminas", "¡Ganaste!" if M.fin == 1 else "Pum. Otra vez será." if M.fin == 2 else "Minas: %d · Marcas: %d" % [M.n, M.marcas.size()], 0.7)
	ui.buttons(b, [["Modo: marcar" if M.marcar else "Modo: abrir", act(func() -> void: M.marcar = not M.marcar), M.marcar], ["Partida nueva", act(_reparte)]])
	var g := GridContainer.new()
	g.columns = M.w
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	b.add_child(g)
	for i in M.w * M.h:
		var ab: bool = i in M.abiertas
		var n: int = _cerca(i)
		var q := Button.new()
		q.custom_minimum_size = Vector2(56, 50)
		q.focus_mode = Control.FOCUS_NONE
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		q.text = ("X" if i in M.minas else str(n) if n > 0 else "") if ab or M.fin > 0 and i in M.minas else "!" if i in M.marcas else ""
		q.add_theme_stylebox_override("normal", UITheme.box(Color(1, 1, 1, 0.03) if ab else UITheme.RAISED, 5, 0, UITheme.LINE, Vector2.ZERO))
		q.add_theme_color_override("font_color", UITheme.ACCENT if q.text in ["X", "!"] else [UITheme.TEXT, Color("6fb0ff"), Color("6be08c"), Color("ff7a6a"), Color("c08aff"), Color("ffb04a"), Color("5ad0d0"), Color.WHITE, Color.WHITE][n])
		q.pressed.connect(func() -> void:
			_toca(i)
			ui.refresh())
		g.add_child(q)


func _reparte() -> void: _minas = {"w": 14, "h": 8, "n": 16, "minas": [], "abiertas": [], "marcas": [], "marcar": false, "fin": 0}


func _vecinas(i: int) -> Array:
	var o := []
	var w: int = _minas.w
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var x: int = i % w + dx
			var y: int = i / w + dy
			if (dx or dy) and x >= 0 and x < w and y >= 0 and y < _minas.h:
				o.append(y * w + x)
	return o


func _cerca(i: int) -> int: return _vecinas(i).filter(func(q: int) -> bool: return q in _minas.minas).size()


func _toca(i: int) -> void:
	var M := _minas
	if M.fin > 0 or i in M.abiertas:
		return
	if M.marcar:
		if i in M.marcas:
			M.marcas.erase(i)
		else:
			M.marcas.append(i)
		return
	if i in M.marcas:
		return
	if M.minas.is_empty():      # la primera nunca explota
		var L := range(M.w * M.h).filter(func(q: int) -> bool: return q != i and not q in _vecinas(i))
		L.shuffle()
		M.minas = L.slice(0, M.n)
	if i in M.minas:
		M.fin = 2
		AudioManager.ui("ui_tap", -4.0)
		return
	var cola := [i]
	while not cola.is_empty():
		var q: int = cola.pop_back()
		if q in M.abiertas:
			continue
		M.abiertas.append(q)
		M.marcas.erase(q)
		if _cerca(q) == 0:
			cola.append_array(_vecinas(q).filter(func(z: int) -> bool: return not z in M.abiertas))
	if M.abiertas.size() == M.w * M.h - M.n:
		M.fin = 1
		Life.needs.add("stress", -8.0)
		Life.notify("Buscaminas", "¡Ganaste!", "good")


# ---------------------------------------------------------------- notas

func notas(_a: Dictionary) -> void:
	var b := ui.panel("Notas", "Se guardan solas", 0.6)
	var t := TextEdit.new()
	t.text = Life.s.get("notas", "")
	t.placeholder_text = "Lista de compras, lugares para volver, lo que sea…"
	t.custom_minimum_size = Vector2(0, ui.root.size.y * 0.55)
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.add_theme_font_size_override("font_size", 23)
	t.text_changed.connect(func() -> void:
		Life.s["notas"] = t.text.left(4000)
		Life.touch())
	b.add_child(t)

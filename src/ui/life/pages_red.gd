class_name PagesRed
extends LifePages
## Tanzaku en la pantalla: inicio, una publicacion con sus comentarios, perfiles y publicar con foto.

static var _tex := {}


## La cara de cada cuenta: su color con un kanji.
class Cara extends Control:
	var c := Color.WHITE
	var k := ""
	var of := false
	func _init(cuenta: Dictionary, px := 52.0) -> void:
		c = Color(cuenta.get("c", "d0446e"))
		k = cuenta.get("k", "私")
		of = cuenta.get("of", false)
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := custom_minimum_size.x * 0.5
		var o := Vector2(r, r)
		draw_circle(o, r, c, true, -1.0, true)
		draw_circle(o + Vector2(0, r * 0.12), r * 0.86, c.lightened(0.12), true, -1.0, true)
		var f := preload("res://assets/fonts/noto-sans-jp-rotulos.otf")
		var s := int(r * 1.05)
		var w := f.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, s)
		draw_string(f, o + Vector2(-w.x * 0.5, s * 0.36), k, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(1, 1, 1, 0.95))
		if of:      # cuenta oficial
			draw_circle(o + Vector2(r * 0.72, r * 0.72), r * 0.32, Color("2f8fe0"), true, -1.0, true)
			draw_polyline(PackedVector2Array([o + Vector2(r * 0.58, r * 0.73), o + Vector2(r * 0.69, r * 0.85), o + Vector2(r * 0.88, r * 0.60)]), Color.WHITE, 2.4, true)


## Boton dibujado: corazon, globo de comentario o tacho.
class Marca extends Button:
	var id := ""
	var on := false
	func _init(i: String, t: String, f: Callable, prendido := false) -> void:
		id = i
		on = prendido
		text = "      " + t
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = Vector2(86, 48)
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_theme_font_size_override("font_size", 19)
		add_theme_color_override("font_color", Color("ff5a7a") if prendido else UITheme.MUTED)
		pressed.connect(func() -> void:
			AudioManager.ui()
			f.call())
	func _draw() -> void:
		var o := Vector2(20, size.y * 0.5)
		var c := Color("ff5a7a") if on else UITheme.MUTED
		match id:
			"gusta":
				var p := PackedVector2Array()
				for i in 25:
					var t := TAU * i / 24.0
					p.append(o + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * 0.68)
				if on:
					draw_colored_polygon(p.slice(0, 24), c)
				draw_polyline(p, c, 2.2, true)
			"habla":
				draw_arc(o, 10.5, PI * 0.80, PI * 2.62, 24, c, 2.2, true)
				draw_polyline(PackedVector2Array([o + Vector2(-8.5, 6), o + Vector2(-12, 13), o + Vector2(-3.8, 9.8)]), c, 2.2, true)
			"borra":
				draw_polyline(PackedVector2Array([o + Vector2(-8, -5), o + Vector2(-6, 10), o + Vector2(6, 10), o + Vector2(8, -5)]), c, 2.2, true)
				draw_line(o + Vector2(-11, -7), o + Vector2(11, -7), c, 2.2, true)


static func _cuenta(p: Dictionary) -> Dictionary:
	if p.de == "yo":
		return {"n": Life.full_name(), "u": Life.red.usuario(), "k": "私", "c": "d0446e"}
	if String(p.de).begins_with("@"):
		return {"n": p.get("n", "Amig@"), "u": String(p.get("n", "amig@")).to_lower().replace(" ", "_"), "k": "友", "c": "7a54b8"}
	return Life.red.cuenta(p.de)


func tanzaku(a: Dictionary) -> void:
	Life.red.al_dia()
	var tab: String = a.get("tab", "todo")
	var de: String = a.get("de", "")
	var una: Dictionary = {}
	for p: Dictionary in Life.red.rec().posts:
		if a.has("id") and int(p.id) == int(a.id):
			una = p
	var vuelve := func() -> void: ui.open("tanzaku", {"tab": tab})
	if not una.is_empty():
		_una(ui.panel("Publicación", "", 0.6, vuelve), una)
		return
	if de != "":
		_perfil(ui.panel(Life.red.cuenta(de).n, "@" + Life.red.cuenta(de).u, 0.6, vuelve), de)
		return
	var b := ui.panel("Tanzaku", "@%s · %s seguidores" % [Life.red.usuario(), Life.num(Life.red.seguidores())], 0.6, func() -> void: ui.inicio())
	ui.tabs(b, [["todo", "Para vos"], ["sigo", "Siguiendo"], ["gente", "Gente"], ["yo", "Mi perfil"], ["nuevo", "Publicar"]], tab, func(id: String) -> void: ui.open("tanzaku", {"tab": id}))
	match tab:
		"nuevo": _nuevo(b, a)
		"gente": _gente(b)
		_:
			var n := 0
			for p: Dictionary in Life.red.rec().posts:
				if float(p.at) > Life.s.minutes or tab == "yo" and p.de != "yo" or tab == "sigo" and not (p.de == "yo" or Life.red.sigue(p.de) or String(p.de).begins_with("@")):
					continue
				_post(b, p)
				n += 1
				if n >= 30:
					break
			if n == 0:
				ui.note(b, "Todavía no publicaste nada. Contá algo o subí una foto de la cámara." if tab == "yo" else "Nada nuevo por acá. En Gente hay cuentas para seguir.")
			Life.red.ver()


func _post(b: Container, p: Dictionary, entero := false) -> void:
	var c := _cuenta(p)
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", UITheme.box(Color(1, 1, 1, 0.05), 12, 0, UITheme.LINE, Vector2(16, 12)))
	q.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_child(q)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	q.add_child(h)
	h.add_child(Cara.new(c))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override("separation", 10)
	v.add_child(arriba)
	var n := UITheme.label(c.n, 22, UITheme.TEXT, true)
	arriba.add_child(n)
	var u := UITheme.label("@%s · %s" % [c.u, LifeRed.hace(Life.s.minutes - float(p.at))], 17, UITheme.MUTED)
	u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	arriba.add_child(u)
	if p.t != "":
		var t := UITheme.label(p.t, 21)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
	var im := _foto(p)
	if im:
		var tr := TextureRect.new()
		tr.texture = im
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(0, 250)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tr)
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 6)
	v.add_child(f)
	f.add_child(Marca.new("gusta", Life.num(float(p.l) + (1.0 if p.mg else 0.0)), act(func() -> void: Life.red.gustar(p)), p.mg))
	f.add_child(Marca.new("habla", str(p.com.size()), func() -> void: ui.open("tanzaku", {"tab": ui.args.get("tab", "todo"), "id": p.id})))
	if p.has("ir"):
		var g := Chip.make("Ir", true, func() -> void: go(LifeEvents.KINDS[p.ir][0], Life.events.position(p.ir)), 0)
		g.mouse_filter = Control.MOUSE_FILTER_PASS
		f.add_child(g)
	if p.de == "yo" and entero:
		f.add_child(Marca.new("borra", "Borrar", func() -> void:
			Life.red.borrar(p)
			ui.open("tanzaku", {"tab": "yo"})))
	elif p.de != "yo" and not String(p.de).begins_with("@") and not Life.red.sigue(p.de):
		var s := Chip.make("Seguir", false, act(func() -> void: Life.red.seguir(p.de)), 0)
		s.mouse_filter = Control.MOUSE_FILTER_PASS
		f.add_child(s)


func _una(b: VBoxContainer, p: Dictionary) -> void:
	_post(b, p, true)
	if Life.red.cuenta(p.de).size() > 0:
		ui.buttons(b, [["Ver el perfil de " + String(Life.red.cuenta(p.de).n), func() -> void: ui.open("tanzaku", {"de": p.de})]])
	ui.title(b, "Comentarios")
	for q: Array in p.com:
		var c := _cuenta({"de": q[0]})
		var cara := Cara.new(c, 40.0)
		ui.row(b, c.get("n", ""), q[1], [], cara)
	if p.com.is_empty():
		ui.note(b, "Nadie comentó todavía.")
	var t := [""]
	var e := ui.field(b, "", "Escribí un comentario…", func(x: String) -> void: t[0] = x, 140)
	var manda := func() -> void:
		Life.red.comentar(p, t[0])
		ui.refresh()
	e.text_submitted.connect(func(_x: String) -> void: manda.call())
	ui.buttons(b, [["Comentar", manda, true]])


func _perfil(b: VBoxContainer, de: String) -> void:
	var c := Life.red.cuenta(de)
	ui.row(b, c.n, c.bio, [["Siguiendo" if Life.red.sigue(de) else "Seguir", act(func() -> void: Life.red.seguir(de)), not Life.red.sigue(de)]], Cara.new(c, 72.0))
	for p: Dictionary in Life.red.rec().posts:
		if p.de == de and float(p.at) <= Life.s.minutes:
			_post(b, p)


func _gente(b: VBoxContainer) -> void:
	for id: String in Life.data.red.cuentas:
		if Life.red.existe(id):
			var c := Life.red.cuenta(id)
			ui.row(b, c.n, "@%s · %s" % [c.u, c.bio], [["Ver", func() -> void: ui.open("tanzaku", {"de": id})], ["Siguiendo" if Life.red.sigue(id) else "Seguir", act(func() -> void: Life.red.seguir(id)), not Life.red.sigue(id)]], Cara.new(c))
	ui.note(b, "La gente que vas conociendo en la historia también se suma.")


## Escribir y elegir una foto de la camara o del album de Akari.
func _nuevo(b: VBoxContainer, a: Dictionary) -> void:
	var t := [String(a.get("t", ""))]
	var foto: String = a.get("foto", "")
	var e := ui.field(b, t[0], "¿Qué estás pensando?", func(x: String) -> void:
		t[0] = x
		a["t"] = x, 200)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.buttons(b, Life.data.red.temas.map(func(x: String) -> Array: return [x, func() -> void:
		t[0] = x
		a["t"] = x
		e.text = x]))
	var L := archivos()
	if not L.is_empty():
		ui.title(b, "Con foto")
		var g := GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		b.add_child(g)
		for r: String in L:
			var q := TextureButton.new()
			q.texture_normal = mini_de(r)
			q.ignore_texture_size = true
			q.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
			q.custom_minimum_size = Vector2(178, 104)
			q.mouse_filter = Control.MOUSE_FILTER_PASS
			q.modulate = Color.WHITE if foto == r else Color(0.55, 0.55, 0.55)
			q.pressed.connect(func() -> void:
				AudioManager.ui()
				set_arg("foto", "" if foto == r else r))
			g.add_child(q)
	else:
		ui.note(b, "Las fotos que saques con la cámara aparecen acá para subirlas.")
	ui.buttons(b, [["Publicar", func() -> void:
		var p := Life.red.publicar(t[0], Life.red.achicar(foto) if foto != "" else "")
		if p.is_empty():
			Life.notify("Falta algo", "Escribí algo o elegí una foto.", "bad")
			return
		world.net.share.tanzaku(p)
		AudioManager.ui()
		Life.notify("Publicado", "Ya está en Tanzaku.", "good")
		ui.open("tanzaku", {"tab": "yo"}), true]])


## Rutas de las fotos para publicar: las ultimas de la camara y las del album.
static func archivos() -> Array:
	var o := []
	var l: Array = (Array(DirAccess.get_files_at("user://fotos")) if DirAccess.dir_exists_absolute("user://fotos") else []).filter(func(x: String) -> bool: return x.ends_with(".png"))
	l.sort()
	l.reverse()
	for x: String in l.slice(0, 8):
		o.append("user://fotos/" + x)
	for q: Dictionary in Life.story.rec().fotos:
		if FileAccess.file_exists(StoryRun.foto_de(q.id)):
			o.append(StoryRun.foto_de(q.id))
	return o.slice(0, 16)


## Miniatura guardada: abrir la foto entera cada vez trabaria el telefono.
static func mini_de(ruta: String) -> Texture2D:
	if _tex.has(ruta):
		return _tex[ruta]
	var im: Image
	var chica := "user://fotos/mini/%s.jpg" % ruta.get_file().get_basename()
	if ruta.ends_with(".png"):
		if not FileAccess.file_exists(chica):
			DirAccess.make_dir_recursive_absolute("user://fotos/mini")
			im = Image.load_from_file(ruta)
			if im == null:
				return null
			im.convert(Image.FORMAT_RGB8)
			im.resize(320, int(320.0 * im.get_height() / im.get_width()), Image.INTERPOLATE_BILINEAR)
			im.save_jpg(chica, 0.75)
		ruta = chica
	return _carga(ruta)


## Foto propia de fondo de pantalla, a un tamaño razonable.
static func fondo(ruta: String) -> Texture2D:
	if not _tex.has("f:" + ruta):
		var im: Image = Image.load_from_file(ruta) if FileAccess.file_exists(ruta) else null
		if im == null:
			return null
		if im.get_width() > 1280:
			im.resize(1280, int(1280.0 * im.get_height() / im.get_width()), Image.INTERPOLATE_BILINEAR)
		_tex["f:" + ruta] = ImageTexture.create_from_image(im)
	return _tex["f:" + ruta]


static func _carga(ruta: String) -> Texture2D:
	if not _tex.has(ruta):
		var im: Image = Image.load_from_file(ruta) if FileAccess.file_exists(ruta) else null
		if im == null:
			return null
		if _tex.size() > 40:
			_tex.clear()
		_tex[ruta] = ImageTexture.create_from_image(im)
	return _tex[ruta]


func _foto(p: Dictionary) -> Texture2D:
	if p.get("foto", "") != "":
		return _carga(p.foto)
	var r := "res://assets/red/%s.webp" % p.get("f", "")
	return load(r) if p.has("f") and ResourceLoader.exists(r) else null

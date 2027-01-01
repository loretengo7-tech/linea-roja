class_name PagesMado
extends LifePages
## Mado en la pantalla: el celular parado, las fotos a lo ancho, historias arriba y la barra abajo.
## Es una red berreta a proposito: avisos con descuentos inventados y una ruleta donde el auto nunca sale.

const NARANJA := Color("ff6a1a")
const ROSA := Color("ff3f78")
static var _y := {}               ## hasta donde se habia bajado en cada pantalla
static var _key := ""
static var _cerrado := -1         ## dia en que se cerro el cartel de arriba
var ancho := 420.0


## Icono de linea de la barra de abajo y de las publicaciones.
class Icono extends Button:
	var id := ""
	var on := false
	func _init(i: String, f: Callable, prendido := false, px := Vector2(54, 50)) -> void:
		id = i
		on = prendido
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = px
		pressed.connect(func() -> void:
			AudioManager.ui()
			f.call())
	func _draw() -> void:
		var o := size * 0.5
		var c := Color.WHITE
		var g := 3.4 if on else 2.3
		match id:
			"casa": draw_polyline(PackedVector2Array([o + Vector2(-3.5, 11), o + Vector2(-10, 11), o + Vector2(-10, -2), o + Vector2(0, -12), o + Vector2(10, -2), o + Vector2(10, 11), o + Vector2(3.5, 11), o + Vector2(3.5, 3), o + Vector2(-3.5, 3), o + Vector2(-3.5, 11)]), c, g, true)
			"lupa":
				draw_arc(o + Vector2(-2, -2), 9.0, 0, TAU, 28, c, g, true)
				draw_line(o + Vector2(4.6, 4.6), o + Vector2(11.5, 11.5), c, g, true)
			"mas":
				draw_style_box(UITheme.box(Color(0, 0, 0, 0), 7, 3, c, Vector2.ZERO), Rect2(o - Vector2(12, 12), Vector2(24, 24)))
				draw_line(o + Vector2(-6, 0), o + Vector2(6, 0), c, 2.4, true)
				draw_line(o + Vector2(0, -6), o + Vector2(0, 6), c, 2.4, true)
			"ruleta":
				draw_circle(o, 13.0, PagesMado.NARANJA, true, -1.0, true)
				for i in 3:
					var t := TAU * i / 3.0
					draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(t) * 12.0, o + Vector2.from_angle(t + PI / 6.0) * 12.6, o + Vector2.from_angle(t + PI / 3.0) * 12.0]), Color("ffe14a"))
				draw_circle(o, 3.4, Color.WHITE, true, -1.0, true)
			"gusta":
				var p := PackedVector2Array()
				for i in 25:
					var t := TAU * i / 24.0
					p.append(o + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * 0.78)
				if on:
					draw_colored_polygon(p.slice(0, 24), PagesMado.ROSA)
				draw_polyline(p, PagesMado.ROSA if on else c, 2.3, true)
			"habla":
				draw_arc(o, 11.5, PI * 0.80, PI * 2.62, 26, c, 2.3, true)
				draw_polyline(PackedVector2Array([o + Vector2(-9.3, 6.6), o + Vector2(-13, 14), o + Vector2(-4.2, 10.8)]), c, 2.3, true)
			"lugar":
				draw_arc(o + Vector2(0, -3), 8.6, PI * 0.86, PI * 2.14, 24, c, 2.3, true)
				draw_polyline(PackedVector2Array([o + Vector2(-8, 0), o + Vector2(0, 13), o + Vector2(8, 0)]), c, 2.3, true)
				draw_circle(o + Vector2(0, -3), 2.8, c, true, -1.0, true)
			"atras": draw_polyline(PackedVector2Array([o + Vector2(5, -10), o + Vector2(-5, 0), o + Vector2(5, 10)]), c, 3.0, true)
			"cruz":
				draw_line(o + Vector2(-7, -7), o + Vector2(7, 7), c, 2.6, true)
				draw_line(o + Vector2(7, -7), o + Vector2(-7, 7), c, 2.6, true)


## La rueda de la suerte: ocho gajos. `giro` en vueltas.
class Ruleta extends Control:
	var giro := 0.0:
		set(v):
			giro = v
			queue_redraw()
	func _init(px: float) -> void:
		custom_minimum_size = Vector2(px, px)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := size.x * 0.5
		var o := Vector2(r, r)
		var n := LifeMado.PREMIOS.size()
		draw_circle(o, r, Color("ffd23a"), true, -1.0, true)
		for i in n:
			var a := TAU * (giro + (i - 0.5) / n) - PI * 0.5
			var p := PackedVector2Array([o])
			for k in 9:
				p.append(o + Vector2.from_angle(a + TAU / n * k / 8.0) * (r - 9.0))
			draw_colored_polygon(p, [PagesMado.NARANJA, Color("fff3d6"), Color("e5383b"), Color("fff3d6")][i % 4])
			var t := PagesMado.premio(i)
			var f := UITheme.font("num")
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
			draw_set_transform(o, a + PI / n)
			draw_string(f, Vector2(r - 22.0 - w.x, 8), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE if i % 2 == 0 else Color("b3261e"))
			draw_set_transform(Vector2.ZERO)
		draw_circle(o, 24.0, Color.WHITE, true, -1.0, true)
		draw_circle(o, 17.0, PagesMado.NARANJA, true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([o + Vector2(-15, -r - 6), o + Vector2(15, -r - 6), o + Vector2(0, -r + 24)]), Color.WHITE)


static func premio(i: int) -> String:
	var v: float = LifeMado.PREMIOS[i]
	return "AUTO 0 KM" if v < 0.0 else "NADA" if v == 0.0 else Life.money(v)


## La foto: un toque abre, dos seguidos son «me gusta».
class Foto extends TextureRect:
	var una: Callable
	var dos: Callable
	var _baja := Vector2.INF
	var _ult := -1.0
	var _latido := 0.0
	func _init(t: Texture2D, px: Vector2, al_tocar := Callable(), doble := Callable()) -> void:
		texture = t
		una = al_tocar
		dos = doble
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		clip_contents = true
		custom_minimum_size = px
		mouse_filter = Control.MOUSE_FILTER_PASS
		set_process(false)
	func _gui_input(e: InputEvent) -> void:
		if not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT:
			return
		if e.pressed:
			_baja = e.global_position
			return
		if _baja.distance_to(e.global_position) > 14.0:      # estaba desplazando la lista
			return
		var t := Time.get_ticks_msec() / 1000.0
		if dos.is_valid():
			if t - _ult < 0.35:
				_latido = 1.0
				set_process(true)
				dos.call()
				_ult = -1.0
			else:
				_ult = t
		elif una.is_valid():
			AudioManager.ui()
			una.call()
	func _process(dt: float) -> void:
		_latido = maxf(_latido - dt * 1.6, 0.0)
		queue_redraw()
		if _latido <= 0.0:
			set_process(false)
	func _draw() -> void:
		if _latido <= 0.0:
			return
		var p := PackedVector2Array()
		for i in 24:
			var t := TAU * i / 24.0
			p.append(size * 0.5 + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * (4.6 - _latido))
		draw_colored_polygon(p, Color(1, 1, 1, minf(_latido * 1.6, 0.95)))


## Aro de colores alrededor de la cara: hay un momento para ver.
class Aro extends Button:
	var visto := false
	func _draw() -> void:
		draw_arc(Vector2(40, 40), 37.0, 0, TAU, 40, UITheme.MUTED if visto else Color("ff8a3d"), 3.0, true)
		if not visto:
			draw_arc(Vector2(40, 40), 37.0, -PI * 0.9, PI * 0.15, 30, Color("e0357a"), 3.0, true)


static func textura(p: Dictionary) -> Texture2D:
	if p.get("foto", "") != "":
		return PagesRed._carga(p.foto)
	var r := "res://assets/red/%s.webp" % p.get("f", "")
	return load(r) if ResourceLoader.exists(r) else null


func _abre(a := {}) -> void: ui.open("mado", a)


func mado(a: Dictionary) -> void:
	Life.mado.al_dia()
	if not a.has("tab") and a.size() <= 1 and Life.mado.toca_viva():
		_viva()
	var tab: String = a.get("tab", "inicio")
	_y[_key] = ui._scroll
	_key = str(a.get("id", a.get("de", tab)))
	ui._scroll = _y.get(_key, 0) if _key in ["inicio", "todo"] else 0
	if a.has("momento"):
		_momento(int(a.momento))
		return
	if a.has("id"):
		for p: Dictionary in Life.mado.rec().posts:
			if int(p.id) == int(a.id):
				var b := _hoja("Publicación", func() -> void: _abre({"de": a.de} if a.has("de") else {"tab": tab}), tab)
				_tarjeta(b, p, true)
				_comentarios(b, p)
				return
	if a.has("de"):
		var b := _hoja("@" + String(Life.mado.cuenta(a.de).u), func() -> void: _abre({"tab": tab}), tab)
		_perfil(b, a.de)
		return
	var atras := func() -> void: _abre() if tab != "inicio" else ui.inicio()
	match tab:
		"nuevo": _nuevo(_hoja("Nueva publicación", atras, tab), a)
		"ruleta": _ruleta(_hoja("Ruleta Mado", atras, tab))
		"todo":
			var b := _hoja("", atras, tab)
			var q: String = a.get("q", "")
			var e := ui.field(_margen(b), q, "Buscar gente, lugares, comida…", func(_x: String) -> void: pass, 30)
			e.text_submitted.connect(func(x: String) -> void: _abre({"tab": "todo", "q": x}))
			_cuadros(b, _hasta_ahora().filter(func(p: Dictionary) -> bool:
				return p.de != "yo" and (q == "" or (PagesRed._cuenta(p).get("n", "") + " " + Life.mado.lugar(p) + " " + p.t).to_lower().contains(q.strip_edges().to_lower()))), tab)
		"yo": _perfil(_hoja("@" + Life.red.usuario(), atras, tab), "yo")
		_:
			var b := _hoja("Mado", atras, tab)
			_historias(b)
			if _cerrado != Life.day() and Life.mado.puede_girar():
				_cartel(b)
			var l := _hasta_ahora().slice(0, 20)
			for i in l.size():
				_tarjeta(b, l[i])
				if i % 5 == 1:
					_aviso(b, i)
			Life.mado.ver()


## Alguien saca una foto cerca, ahora. Si sale, entra arriba de todo.
func _viva() -> void:
	var salio: bool = await FotoViva.saca(world)
	if salio and ui.page == "mado" and not ui.args.has("id") and ui.args.get("tab", "inicio") == "inicio":
		ui.refresh()


func _hasta_ahora() -> Array: return Life.mado.rec().posts.filter(func(p: Dictionary) -> bool: return float(p.at) <= Life.s.minutes and textura(p) != null)


# ------------------------------------------------------------- piezas

## Donde va todo: el telefono parado, o una columna en la ventana de la computadora.
func _pantalla(back: Callable) -> Control:
	var s := ColorRect.new()
	s.color = Color(0, 0, 0, 0.35)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._screen.add_child(s)
	ui._back = back
	var h := PagesPC.ventana(ui) if ui._compu else AkaiPhone.app(ui, true)
	var c := Control.new()
	c.size = Vector2(minf(h.size.x, 520.0), h.size.y)
	c.position.x = (h.size.x - c.size.x) * 0.5
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(c)
	ancho = c.size.x
	return c


func _hoja(titulo: String, back: Callable, tab: String) -> VBoxContainer:
	var c := _pantalla(back)
	var v := VBoxContainer.new()
	v.size = c.size
	v.add_theme_constant_override("separation", 0)
	c.add_child(v)
	if titulo != "":
		var h := HBoxContainer.new()
		h.custom_minimum_size.y = 52
		h.add_theme_constant_override("separation", 4)
		v.add_child(h)
		if titulo == "Mado":
			var m := UITheme.label("  Mado", 38, Color.WHITE, true)
			h.add_child(m)
			var e := PanelContainer.new()
			e.add_theme_stylebox_override("panel", UITheme.box(NARANJA, 4, 0, UITheme.LINE, Vector2(7, 1)))
			e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			e.rotation = -0.06
			e.add_child(UITheme.label("100 % ORIGINAL*", 14, Color.WHITE, true))
			h.add_child(e)
			h.add_child(_aire())
			h.add_child(Icono.new("ruleta", func() -> void: _abre({"tab": "ruleta"})))
		else:
			h.add_child(Icono.new("atras", back))
			var t := UITheme.label(titulo, 25, Color.WHITE, true)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			h.add_child(t)
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 12
	v.add_child(s)
	ui._scroller = s
	var b := VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 4)
	s.add_child(b)
	var n := HBoxContainer.new()
	n.add_theme_constant_override("separation", 0)
	n.custom_minimum_size.y = 52
	v.add_child(n)
	for x: Array in [["casa", "inicio"], ["lupa", "todo"], ["mas", "nuevo"], ["ruleta", "ruleta"]]:
		var i := Icono.new(x[0], func() -> void: _abre({} if x[1] == "inicio" else {"tab": x[1]}), tab == x[1])
		i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.add_child(i)
	var yo := Icono.new("", func() -> void: _abre({"tab": "yo"}))
	yo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.add_child(yo)
	var cara := PagesRed.Cara.new(PagesRed._cuenta({"de": "yo"}), 32.0)
	cara.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cara.position -= Vector2(16, 16)
	yo.add_child(cara)
	return b


func _aire() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _margen(b: Container, x := 10, y := 4) -> VBoxContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	for k: String in ["left", "right"]: m.add_theme_constant_override("margin_" + k, x)
	for k: String in ["top", "bottom"]: m.add_theme_constant_override("margin_" + k, y)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_child(v)
	return v


func _boton(t: String, f: Callable, c := Color(1, 1, 1, 0.14)) -> Button:
	var q := UITheme.button(t, f)
	q.custom_minimum_size.y = 42
	q.mouse_filter = Control.MOUSE_FILTER_PASS
	q.add_theme_font_size_override("font_size", 20)
	for k: String in ["normal", "hover", "pressed"]:
		q.add_theme_stylebox_override(k, UITheme.box(c.lightened(0.08) if k != "normal" else c, 9, 0, UITheme.LINE, Vector2(14, 4)))
	for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		q.add_theme_color_override(k, Color.WHITE)
	return q


## Nombre en negrita y lo que escribio, seguido.
func _frase(b: Container, n: String, t: String, px := 18) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", px)
	r.add_theme_font_size_override("bold_font_size", px)
	r.add_theme_font_override("bold_font", UITheme.font("body_b"))
	r.push_bold()
	r.add_text(n + "  ")
	r.pop()
	r.add_text(t)
	b.add_child(r)
	return r


# ------------------------------------------------------------- inicio

func _historias(b: VBoxContainer) -> void:
	var s := ScrollContainer.new()
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.custom_minimum_size.y = 108
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	s.add_child(h)
	b.add_child(s)
	_aro(h, PagesRed._cuenta({"de": "yo"}), "Tu historia", true, func() -> void: _abre({"tab": "nuevo"}))
	var l := Life.mado.momentos()
	for i in l.size():
		var c := PagesRed._cuenta(l[i])
		_aro(h, c, String(c.n).trim_prefix("Don ").trim_prefix("Dra. ").get_slice(" ", 0), l[i].get("visto", false), func() -> void: _abre({"momento": i}))


func _aro(h: Container, c: Dictionary, nombre: String, visto: bool, f: Callable) -> void:
	var q := Aro.new()
	q.flat = true
	q.focus_mode = Control.FOCUS_NONE
	q.mouse_filter = Control.MOUSE_FILTER_PASS
	q.custom_minimum_size = Vector2(84, 104)
	q.visto = visto
	var cara := PagesRed.Cara.new(c, 64.0)
	cara.position = Vector2(8, 8)
	q.add_child(cara)
	var n := UITheme.label(nombre, 15, Color(1, 1, 1, 0.8))
	n.position = Vector2(-2, 80)
	n.size = Vector2(84, 22)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_child(n)
	q.pressed.connect(func() -> void:
		AudioManager.ui()
		f.call())
	h.add_child(q)


## Una foto en toda la pantalla con las barritas de tiempo; tocar pasa a la siguiente.
func _momento(i: int) -> void:
	var l := Life.mado.momentos()
	if i >= l.size():
		_abre()
		return
	var p: Dictionary = l[i]
	p["visto"] = true
	var c := PagesRed._cuenta(p)
	var h := _pantalla(func() -> void: _abre())
	var pasa := func() -> void: _abre({"momento": i + 1})
	var fondo := Foto.new(textura(p), h.size, pasa)
	fondo.size = h.size
	fondo.self_modulate = Color(0.28, 0.28, 0.30)
	h.add_child(fondo)
	var alto := h.size.x / 1.25
	var f := Foto.new(textura(p), Vector2(h.size.x, alto), pasa)
	f.size = Vector2(h.size.x, alto)
	f.position.y = (h.size.y - alto) * 0.46
	h.add_child(f)
	var k := HBoxContainer.new()
	k.position = Vector2(8, 8)
	k.size = Vector2(h.size.x - 16, 4)
	k.add_theme_constant_override("separation", 4)
	h.add_child(k)
	for j in l.size():
		var t := ProgressBar.new()
		t.show_percentage = false
		t.custom_minimum_size.y = 4
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_stylebox_override("background", UITheme.box(Color(1, 1, 1, 0.3), 2, 0, UITheme.LINE, Vector2.ZERO))
		t.add_theme_stylebox_override("fill", UITheme.box(Color.WHITE, 2, 0, UITheme.LINE, Vector2.ZERO))
		t.value = 100.0 if j < i else 0.0
		k.add_child(t)
		if j == i:
			var w := t.create_tween()
			w.tween_property(t, "value", 100.0, 6.0)
			w.tween_callback(pasa)
	var a := HBoxContainer.new()
	a.position = Vector2(10, 20)
	a.size = Vector2(h.size.x - 14, 50)
	h.add_child(a)
	a.add_child(PagesRed.Cara.new(c, 44.0))
	var n := UITheme.label("%s\n%s" % [c.n, " · ".join([Life.mado.lugar(p), "hace " + LifeRed.hace(Life.s.minutes - float(p.at))].filter(func(x: String) -> bool: return x != ""))], 17, Color.WHITE)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.add_theme_constant_override("line_spacing", -2)
	a.add_child(n)
	a.add_child(Icono.new("cruz", func() -> void: _abre()))
	var x := UITheme.label(p.t, 21, Color.WHITE)
	x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	x.position = Vector2(16, f.position.y + alto + 14)
	x.size = Vector2(h.size.x - 32, 80)
	h.add_child(x)


func _tarjeta(b: Container, p: Dictionary, entera := false) -> void:
	var c := PagesRed._cuenta(p)
	var tab: String = ui.args.get("tab", "inicio")
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 10)
	_margen(b, 10, 4).add_child(a)
	a.add_child(PagesRed.Cara.new(c, 40.0))
	var n := UITheme.button("%s\n%s" % [c.n, Life.mado.lugar(p) if Life.mado.lugar(p) != "" else "@" + String(c.u)], func() -> void:
		if p.de != "yo": _abre({"de": p.de, "tab": tab}))
	for k: String in ["normal", "hover", "pressed"]:
		n.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	for k: String in ["font_pressed_color", "font_hover_pressed_color"]:
		n.add_theme_color_override(k, Color.WHITE)
	n.alignment = HORIZONTAL_ALIGNMENT_LEFT
	n.mouse_filter = Control.MOUSE_FILTER_PASS
	n.custom_minimum_size.y = 42
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.add_theme_font_override("font", UITheme.font("body_b"))
	n.add_theme_font_size_override("font_size", 17)
	n.add_theme_constant_override("line_spacing", -3)
	a.add_child(n)
	if p.de != "yo" and not String(p.de).begins_with("@") and not Life.mado.sigue(p.de):
		a.add_child(_boton("Seguir", act(func() -> void: Life.mado.seguir(p.de))))
	elif p.de == "yo" and entera:
		a.add_child(_boton("Borrar", func() -> void:
			Life.mado.borrar(p)
			_abre({"tab": "yo"})))
	b.add_child(Foto.new(textura(p), Vector2(0, ancho * 0.86), Callable(), func() -> void:
		if not p.mg:
			Life.mado.gustar(p)))
	var i := HBoxContainer.new()
	i.add_theme_constant_override("separation", 0)
	b.add_child(i)
	i.add_child(Icono.new("gusta", act(func() -> void: Life.mado.gustar(p)), p.mg, Vector2(50, 46)))
	i.add_child(Icono.new("habla", func() -> void: _abre({"id": p.id, "tab": tab}), false, Vector2(48, 46)))
	if ShibuyaPlan.infos.has(p.get("z", "")):
		i.add_child(Icono.new("lugar", func() -> void: go(Life.mado.lugar(p), LifeStory.place("k:" + p.z)), false, Vector2(48, 46)))
		var ir := UITheme.label("Ir ahí", 17, Color(1, 1, 1, 0.75))
		i.add_child(ir)
	var v := _margen(b, 12, 0)
	var me := float(p.l) + (1.0 if p.mg else 0.0)
	if me > 0.0:
		v.add_child(UITheme.label("%s Me gusta" % Life.num(me), 17, Color.WHITE))
	if p.t != "":
		_frase(v, c.u, p.t)
	if not entera and not p.com.is_empty():
		var k: Array = p.com[-1]
		_frase(v, PagesRed._cuenta({"de": k[0]}).get("u", ""), k[1], 17).modulate.a = 0.75
		var t := UITheme.button("Ver los %d comentarios" % p.com.size() if p.com.size() > 1 else "Ver el comentario", func() -> void: _abre({"id": p.id, "tab": tab}))
		for q: String in ["normal", "hover", "pressed"]:
			t.add_theme_stylebox_override(q, StyleBoxEmpty.new())
		t.alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		t.custom_minimum_size.y = 32
		t.add_theme_font_size_override("font_size", 17)
		t.add_theme_color_override("font_color", UITheme.MUTED)
		v.add_child(t)
	v.add_child(UITheme.label("hace " + LifeRed.hace(Life.s.minutes - float(p.at)) if Life.s.minutes - float(p.at) >= 2.0 else "ahora", 14, UITheme.MUTED))
	v.add_child(_hueco(8))


func _hueco(y: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# ------------------------------------------------------------- lo berreta

func _caja(b: Container, c: Color, borde := 0) -> VBoxContainer:
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", UITheme.box(c, 10, borde, Color("ffe14a"), Vector2(12, 10)))
	q.mouse_filter = Control.MOUSE_FILTER_PASS
	_margen(b, 8, 6).add_child(q)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	q.add_child(v)
	return v


func _letra(b: Container, t: String, px: int, c := Color.WHITE, fuerte := false) -> Label:
	var l := UITheme.label(t, px, c, fuerte)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(l)
	return l


func _cartel(b: VBoxContainer) -> void:
	var v := _caja(b, Color("e5383b"), 3)
	var h := HBoxContainer.new()
	v.add_child(h)
	_letra(h, "¡¡FELICITACIONES, %s!!" % String(Life.s.name).to_upper(), 24, Color("ffe14a"), true)
	h.add_child(Icono.new("cruz", func() -> void:
		_cerrado = Life.day()
		ui.refresh(), false, Vector2(40, 36)))
	_letra(v, "Sos la visita número 1.000.000* y tenés un giro GRATIS.", 18)
	v.add_child(_boton("RECLAMAR YA", func() -> void: _abre({"tab": "ruleta"}), NARANJA))
	_letra(v, "*Todos son la visita 1.000.000.", 13, Color(1, 1, 1, 0.8))


## Un auto o una moto de Rueda Libre, al precio de siempre y con un «antes» inventado.
func _aviso(b: VBoxContainer, i: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash([Life.s.seed, Life.day(), i])
	var l: Array = Life.ruedas.nuevos("moto" if g.randf() < 0.6 else "auto").filter(func(x: String) -> bool: return ResourceLoader.exists(LifeRuedas.foto(x)))
	if l.is_empty():
		return
	var m: String = l[g.randi() % l.size()]
	var vale: float = Life.garage.price(m)
	var menos := g.randi_range(83, 97)
	var abre := func() -> void: ui.open("ruedas", {"model": m})
	var v := _caja(b, NARANJA)
	var h := HBoxContainer.new()
	v.add_child(h)
	_letra(h, "¡OFERTA RELÁMPAGO!", 26, Color("ffe14a"), true)
	var t := UITheme.label("", 24, Color.WHITE, true)
	h.add_child(t)
	var hasta := Time.get_ticks_msec() + g.randi_range(70, 290) * 1000
	var w := t.create_tween().set_loops()
	var pinta := func() -> void:
		var s := maxi(hasta - Time.get_ticks_msec(), 0) / 1000
		t.text = "%02d:%02d" % [s / 60, s % 60] if s > 0 else "¡OTRA VEZ!"
	pinta.call()
	w.tween_callback(pinta).set_delay(1.0)
	v.add_child(Foto.new(load(LifeRuedas.foto(m)), Vector2(0, ancho * 0.52), abre))
	var q := HBoxContainer.new()
	v.add_child(q)
	_letra(q, Life.garage.title({"model": m}), 22, Color.WHITE, true)
	var d := PanelContainer.new()
	d.add_theme_stylebox_override("panel", UITheme.box(Color("e5383b"), 4, 0, UITheme.LINE, Vector2(8, 0)))
	d.add_child(UITheme.label("-%d %%*" % menos, 24, Color("ffe14a"), true))
	q.add_child(d)
	_letra(v, "Antes %s · Ahora %s" % [Life.money(vale / (1.0 - menos / 100.0)), Life.money(vale)], 18)
	_letra(v, book_frase(g), 17)
	v.add_child(_boton("COMPRAR ANTES QUE SE ACABE", abre, Color("e5383b")))
	_letra(v, "Publicidad. *El precio de antes lo inventamos nosotros.", 13, Color(1, 1, 1, 0.85))


func book_frase(g: RandomNumberGenerator) -> String:
	var l: Array = Life.data.mado.avisos
	return l[g.randi() % l.size()]


func _ruleta(b: VBoxContainer) -> void:
	var v := _margen(b, 10, 6)
	_letra(v, "¡GIRÁ Y GANÁ!", 40, Color("ffe14a"), true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_hueco(4))
	var r := Ruleta.new(minf(ancho - 60.0, 340.0))
	v.add_child(r)
	v.add_child(_hueco(4))
	var t := _letra(v, "Un giro gratis por día." if Life.mado.puede_girar() else "Ya giraste hoy. Volvé mañana.", 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Life.mado.puede_girar():
		var q := _boton("GIRAR", Callable(), NARANJA)
		q.custom_minimum_size.y = 56
		q.add_theme_font_size_override("font_size", 28)
		v.add_child(q)
		q.pressed.disconnect(q.pressed.get_connections()[0].callable)
		q.pressed.connect(func() -> void:
			AudioManager.ui()
			q.disabled = true
			var i := Life.mado.girar()
			var w := r.create_tween()
			w.tween_property(r, "giro", 5.0 - float(i) / LifeMado.PREMIOS.size(), 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			w.tween_callback(func() -> void:
				var g: float = LifeMado.PREMIOS[i]
				t.text = "Ganaste %s. ¡Casi sale el auto!" % Life.money(g) if g > 0.0 else "¡Uy, por poquito! Mañana seguro que sí."))
	_letra(v, "Bases: hasta hoy nadie ganó el auto. Creemos que tampoco hay auto.", 14, UITheme.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# ------------------------------------------------------------- publicacion, perfil y subir

func _comentarios(b: VBoxContainer, p: Dictionary) -> void:
	var v := _margen(b, 12, 4)
	v.add_child(UITheme.label("Comentarios", 20, Color.WHITE, true))
	for q: Array in p.com:
		var c := PagesRed._cuenta({"de": q[0]})
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		v.add_child(h)
		h.add_child(PagesRed.Cara.new(c, 34.0))
		_frase(h, c.get("u", ""), q[1], 17)
	if p.com.is_empty():
		_letra(v, "Nadie comentó todavía.", 17, UITheme.MUTED)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := [""]
	var e := ui.field(h, "", "Comentá algo…", func(x: String) -> void: t[0] = x, 140)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var manda := func() -> void:
		Life.mado.comentar(p, t[0])
		ui.refresh()
	e.text_submitted.connect(func(_x: String) -> void: manda.call())
	h.add_child(_boton("Comentar", manda, NARANJA))


func _perfil(b: VBoxContainer, de: String) -> void:
	var c := PagesRed._cuenta({"de": de})
	var l := _hasta_ahora().filter(func(p: Dictionary) -> bool: return p.de == de)
	var v := _margen(b, 12, 6)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	h.add_child(PagesRed.Cara.new(c, 78.0))
	var seg := Life.mado.seguidores() if de == "yo" else 60 + absi(hash(de)) % 3900
	var sig: int = Life.red.rec().sigo.size() if de == "yo" else 20 + absi(hash(de + "s")) % 380
	for x: Array in [[l.size(), "fotos"], [seg, "seguidores"], [sig, "seguidos"]]:
		var k := VBoxContainer.new()
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		k.add_theme_constant_override("separation", -4)
		h.add_child(k)
		for y: Array in [[Life.num(x[0]), 25, true], [x[1], 15, false]]:
			var n := UITheme.label(y[0], y[1], Color.WHITE, y[2])
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			k.add_child(n)
	v.add_child(UITheme.label(c.n, 20, Color.WHITE, true))
	if c.get("bio", "") != "":
		_letra(v, c.bio, 17, Color(1, 1, 1, 0.85))
	var f := HBoxContainer.new()
	v.add_child(f)
	var bt := [_boton("Subir foto", func() -> void: _abre({"tab": "nuevo"}), NARANJA)] if de == "yo" else [
		_boton("Siguiendo" if Life.mado.sigue(de) else "Seguir", act(func() -> void: Life.mado.seguir(de)), Color(1, 1, 1, 0.14) if Life.mado.sigue(de) else NARANJA),
		_boton("Tanzaku", func() -> void: ui.open("tanzaku", {"de": de}))]
	for q: Button in bt:
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_child(q)
	_cuadros(b, l, "yo" if de == "yo" else ui.args.get("tab", "inicio"), de if de != "yo" else "")


func _cuadros(b: VBoxContainer, l: Array, tab: String, de := "") -> void:
	if l.is_empty():
		_letra(_margen(b, 12, 10), "No hay nada por acá." if tab != "yo" else "Sacá una con la cámara del teléfono y subila.", 18, UITheme.MUTED)
		return
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	b.add_child(g)
	for p: Dictionary in l.slice(0, 42):
		var f := Foto.new(textura(p), Vector2(0, (ancho - 6.0) / 3.0), func() -> void: _abre({"id": p.id, "tab": tab}.merged({"de": de} if de != "" else {})))
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(f)
	for k in range(l.size(), 3):      # con una o dos fotos, los cuadros no se estiran
		g.add_child(_aire())


func _nuevo(b: VBoxContainer, a: Dictionary) -> void:
	var v := _margen(b, 10, 6)
	var l := PagesRed.archivos()
	if l.is_empty():
		_letra(v, "Las fotos que saques con la cámara aparecen acá para subirlas.", 18, UITheme.MUTED)
		v.add_child(_boton("Abrir la cámara", func() -> void: ui.photo_mode(), NARANJA))
		return
	var foto: String = a.get("foto", l[0])
	var t := [String(a.get("t", ""))]
	v.add_child(Foto.new(PagesRed.mini_de(foto), Vector2(0, ancho * 0.56)))
	ui.field(v, t[0], "Escribí algo…", func(x: String) -> void:
		t[0] = x
		a["t"] = x, 200)
	var h := HBoxContainer.new()
	v.add_child(h)
	for q: Button in [_boton("Subir", func() -> void:
			var p := Life.mado.publicar(t[0], Life.mado.achicar(foto))
			p["z"] = world.zone_of(world.focus())
			Life.notify("Subida", "Ya está en Mado.", "good")
			_abre({"tab": "yo"}), NARANJA), _boton("Cámara", func() -> void: ui.photo_mode())]:
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(q)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	v.add_child(g)
	for r: String in l:
		var f := Foto.new(PagesRed.mini_de(r), Vector2(0, 96), func() -> void: set_arg("foto", r))
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.modulate = Color.WHITE if foto == r else Color(0.5, 0.5, 0.5)
		g.add_child(f)

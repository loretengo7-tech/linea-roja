class_name AkaiPhone
extends Control
## El telefono del juego: aparato dibujado, bloqueo, inicio con paginas, centro de control, recientes y gestos.
## Parado muestra el inicio; al abrir una aplicacion gira y queda acostado, y ahi adentro va la pantalla de siempre.
## LifeUI rehace la pantalla en cada cambio, asi que lo que tiene que durar es estatico.

const WALLS := [["roja", "Noche roja"], ["shibuya", "Shibuya"], ["tokio", "Tokio"], ["akihabara", "Akihabara"], ["hoshimi", "Hoshimi-chō"], ["puente", "El puente"], ["ciudad", "Ciudad Neón"], ["isla", "La isla"]]
const CASES := [["15161a", "Carbón"], ["8e0a10", "Rojo Akai"], ["e8e4da", "Marfil"], ["c78fa6", "Sakura"], ["2f4f7a", "Azul noche"], ["b0913f", "Dorado"]]
const DOCK := ["maps", "msgs", "contacts", "camera"]
const BEZEL := 14.0
const FIRST := 9                  ## aplicaciones en la primera pagina, debajo del reloj
const PER := 12

static var view := ""             ## "" cerrado, "home" o "app"
static var current: AkaiPhone
static var vertical := false      ## la aplicacion abierta va con el telefono parado
static var sheet := 0             ## pagina del inicio
static var recents: Array = []
static var _used := -1.0e9
static var _open_recents := false

var ui: LifeUI
var apps: PagesPhone
var device: Control
var inner: Control                ## la pantalla, sin el borde
var _rect := Rect2()
var _strip: Control
var _dots: Dots
var _lock: Control
var _centre: Control
var _recent: Control
var _logo: Control
var _pages := 1
var _kind := ""
var _from := Vector2.ZERO
var _at := Vector2.ZERO
var _speed := Vector2.ZERO
var _when := 0.0
var _still := 0.0
var _card: Control
var moved := false                ## el dedo se arrastro: el boton de abajo no cuenta


static func prefs() -> Dictionary:
	if not Life.s.get("phone") is Dictionary:
		Life.s["phone"] = {}
	return Life.s.phone


static func wall() -> Texture2D:
	var w: String = prefs().get("wall", "roja")
	if w.begins_with("user://"):      # una foto propia
		var t := PagesRed.fondo(w)
		if t:
			return t
	var p := "res://assets/anime/cine/%s.webp" % w
	return load(p if ResourceLoader.exists(p) else "res://assets/anime/cine/roja.webp")


static func shell() -> Color: return Color(String(prefs().get("case", CASES[0][0])))


static func remember(id: String) -> void:
	recents.erase(id)
	recents.push_front(id)
	if recents.size() > 6:
		recents.resize(6)


# ---------------------------------------------------------------- dibujo

class Bar extends Control:
	var dark := false
	var online := false
	func _process(_d: float) -> void:
		if Engine.get_process_frames() % 60 == 0:
			queue_redraw()
	func _draw() -> void:
		var f := UITheme.font("body_b")
		draw_string(f, Vector2(24, 25), Life.time_text(), HORIZONTAL_ALIGNMENT_LEFT, 110, 19, Color.WHITE)
		draw_style_box(UITheme.box(Color.BLACK, 11, 0, UITheme.LINE, Vector2.ZERO), Rect2(size.x * 0.5 - 40, 8, 80, 22))
		draw_circle(Vector2(size.x * 0.5 + 26, 19), 4.0, Color(0.10, 0.13, 0.22))
		var x := size.x - 28.0
		draw_style_box(UITheme.box(Color(0, 0, 0, 0), 4, 2, Color(1, 1, 1, 0.8), Vector2.ZERO), Rect2(x - 26, 12, 26, 14))
		draw_rect(Rect2(x - 23, 15, 18, 8), Color.WHITE)
		draw_rect(Rect2(x + 1, 16, 2, 6), Color(1, 1, 1, 0.8))
		if online:
			for i in 3:
				draw_arc(Vector2(x - 44, 25), 3.0 + i * 4.5, -PI * 0.75, -PI * 0.25, 10, Color.WHITE, 2.4, true)
		else:
			for i in 4:
				draw_rect(Rect2(x - 56 + i * 6, 22 - i * 3, 4, 4 + i * 3), Color.WHITE)


class Frame extends Control:
	var c := Color.BLACK
	func _draw() -> void:
		var s := UITheme.box(Color(0, 0, 0, 0), 44, int(BEZEL), Color(0.02, 0.02, 0.025), Vector2.ZERO)
		s.draw_center = false
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var o := UITheme.box(Color(0, 0, 0, 0), 46, 4, c, Vector2.ZERO)
		o.draw_center = false
		draw_style_box(o, Rect2(-Vector2(2, 2), size + Vector2(4, 4)))
		draw_style_box(_line(c.lightened(0.35)), Rect2(-Vector2(2, 2), size + Vector2(4, 4)))
		var side := size.x < size.y
		for e: Array in ([[size.x + 2, 150, 4, 70], [-6, 130, 4, 46], [-6, 190, 4, 46]] if side else [[150, -6, 70, 4], [130, size.y + 2, 46, 4], [190, size.y + 2, 46, 4]]):
			draw_rect(Rect2(e[0], e[1], e[2], e[3]), c.darkened(0.25))
	static func _line(k: Color) -> StyleBoxFlat:
		var s := UITheme.box(Color(0, 0, 0, 0), 46, 1, k, Vector2.ZERO)
		s.draw_center = false
		return s


class Pill extends Control:
	func _draw() -> void: draw_style_box(UITheme.box(Color(1, 1, 1, 0.85), 3, 0, UITheme.LINE, Vector2.ZERO), Rect2(Vector2.ZERO, size))


class Dots extends Control:
	var n := 1
	var at := 0.0
	func _draw() -> void:
		for i in n:
			var k := clampf(1.0 - absf(at - i), 0.0, 1.0)
			draw_circle(Vector2(size.x * 0.5 + (i - (n - 1) * 0.5) * 18.0, size.y * 0.5), 3.5 + k, Color(1, 1, 1, 0.4 + 0.6 * k))


# ---------------------------------------------------------------- armar

static func _new(u: LifeUI, land: bool, ancho_v := 0.56) -> AkaiPhone:
	var p := AkaiPhone.new()
	p.ui = u
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u._screen.add_child(p)
	var vp := u.root.size
	var m := UITheme.safe_margins(u.root)
	var s := Vector2(maxf(vp.x * 0.66, 820.0), vp.y - 22.0) if land else Vector2((vp.y - 22.0) * ancho_v, vp.y - 22.0)
	s.x = minf(s.x, vp.x - m.x - m.z)
	p._rect = Rect2(Vector2(vp.x - m.z - s.x - 6.0, 11.0), s)
	p.device = Control.new()
	p.device.position = p._rect.position
	p.device.size = s
	p.device.pivot_offset = s * 0.5
	p.device.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(p.device)
	p.inner = Control.new()
	p.inner.position = Vector2(BEZEL, BEZEL)
	p.inner.size = s - Vector2(BEZEL, BEZEL) * 2.0
	p.inner.clip_contents = true
	p.inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.device.add_child(p.inner)
	current = p
	return p


## Lo que va siempre encima: borde, hora y barra de inicio.
func _trim() -> void:
	var b := Bar.new()
	b.online = ui.world.net.state in ["host", "guest"]
	b.size = Vector2(inner.size.x, 38)
	b.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(b)
	var l := Pill.new()
	l.size = Vector2(inner.size.x * (0.36 if inner.size.x < inner.size.y else 0.2), 5)
	l.position = Vector2((inner.size.x - l.size.x) * 0.5, inner.size.y - 12)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(l)
	var f := Frame.new()
	f.c = shell()
	f.size = device.size
	f.mouse_filter = MOUSE_FILTER_IGNORE
	device.add_child(f)


func _back_of(tex: Texture2D, dim: float) -> void:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = inner.size
	t.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(t)
	var c := ColorRect.new()
	c.color = Color(0.02, 0.0, 0.03, dim)
	c.size = inner.size
	c.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(c)


## Aplicacion acostada: devuelve donde poner el contenido.
## `parado`: la aplicacion se usa con el telefono vertical.
static func app(u: LifeUI, parado := false) -> Control:
	var was := view
	var antes := vertical
	vertical = parado
	var p := _new(u, not parado, 0.62)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.985), 30, 0, UITheme.LINE, Vector2.ZERO))
	bg.size = p.inner.size
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	p.inner.add_child(bg)
	var hold := Control.new()
	hold.position = Vector2(26, 38)
	hold.size = p.inner.size - Vector2(26 + 22, 38 + 24)
	if parado:
		hold.position = Vector2(0, 40)
		hold.size = p.inner.size - Vector2(0, 40 + 18)
	hold.mouse_filter = MOUSE_FILTER_IGNORE
	p.inner.add_child(hold)
	p._trim()
	view = "app"
	if was == "home" and parado or was == "app" and antes != parado:
		p._fade(hold)
	elif was == "home":
		p._turn(hold)
	elif was == "":
		p._rise()
	return hold


static func home(u: LifeUI, a: PagesPhone) -> void:
	var was := view
	var p := _new(u, false)
	p.apps = a
	p._home()
	view = "home"
	if was == "app" and not vertical:
		p._turn(null)
	elif was == "":
		p._rise()
		var pr := prefs()
		if not pr.get("boot", false):
			pr["boot"] = true
			p._make_lock()
			p._boot()
		elif pr.get("lock", true) and (Time.get_ticks_msec() / 1000.0 - _used > 90.0 or a.unread() > 0):
			p._make_lock()
	if _open_recents:
		_open_recents = false
		p._show_recents()


# ---------------------------------------------------------------- inicio

func _home() -> void:
	_back_of(wall(), 0.16)
	var s := inner.size
	var rest: Array = PagesPhone.APPS.filter(func(e: Array) -> bool: return not e[0] in DOCK)
	_pages = 1 + ceili(maxf(rest.size() - FIRST, 0.0) / PER)
	sheet = clampi(sheet, 0, _pages - 1)
	_strip = Control.new()
	_strip.size = Vector2(s.x * _pages, s.y)
	_strip.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(_strip)
	var top := 44.0
	var foot := s.y - 128.0
	var row := (foot - top) / 4.0
	var col := (s.x - 16.0) / 3.0
	_widget(Rect2(16, top + 6, s.x - 32, row - 14))
	for i in rest.size():
		var pg := 0 if i < FIRST else 1 + (i - FIRST) / PER
		var k := i if pg == 0 else (i - FIRST) % PER
		var cell := Vector2(pg * s.x + 8.0 + (k % 3) * col, top + (k / 3 + (1 if pg == 0 else 0)) * row)
		_app_at(_strip, rest[i], cell, Vector2(col, row), 72.0, true)
	_dots = Dots.new()
	_dots.n = _pages
	_dots.at = sheet
	_dots.position = Vector2(0, foot + 2)
	_dots.size = Vector2(s.x, 16)
	_dots.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(_dots)
	var dock := Panel.new()
	dock.add_theme_stylebox_override("panel", UITheme.box(Color(1, 1, 1, 0.20), 26, 0, UITheme.LINE, Vector2.ZERO))
	dock.position = Vector2(10, s.y - 108)
	dock.size = Vector2(s.x - 20, 88)
	dock.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(dock)
	for i in DOCK.size():
		for e: Array in PagesPhone.APPS:
			if e[0] == DOCK[i]:
				_app_at(dock, e, Vector2(4 + i * (dock.size.x - 8) / DOCK.size(), 9), Vector2((dock.size.x - 8) / DOCK.size(), 72), 70.0, false)
	_strip.position.x = -sheet * s.x
	_trim()


func _app_at(to: Control, e: Array, at: Vector2, cell: Vector2, px: float, label: bool) -> void:
	var i := PagesPhone.AppIcon.new()
	i.id = e[0]
	i.c = Color(e[2])
	i.px = px
	i.flat = true
	i.focus_mode = Control.FOCUS_NONE
	i.tooltip_text = ""
	i.position = at + Vector2(0, maxf((cell.y - px - (22.0 if label else 0.0)) * 0.5, 0.0))
	i.size = Vector2(cell.x, px + (22.0 if label else 0.0))
	i.pivot_offset = i.size * 0.5
	i.badge = apps.badge(e[0])
	i.button_down.connect(func() -> void: create_tween().tween_property(i, "scale", Vector2.ONE * 0.9, 0.06))
	i.button_up.connect(func() -> void: create_tween().tween_property(i, "scale", Vector2.ONE, 0.12))
	i.pressed.connect(func() -> void:
		if not moved and not is_instance_valid(_lock):
			_go(e[0]))
	to.add_child(i)
	if label:
		var l := UITheme.label(e[1], 17)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, px)
		l.size = Vector2(cell.x, 22)
		l.mouse_filter = MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_y", 1)
		i.add_child(l)


func _go(id: String) -> void:
	AudioManager.ui()
	apps.launch(id)


## Reloj, fecha, clima y dinero.
func _widget(r: Rect2) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(0.04, 0.03, 0.06, 0.50), 24, 0, UITheme.LINE, Vector2.ZERO))
	p.position = r.position
	p.size = r.size
	p.mouse_filter = MOUSE_FILTER_IGNORE
	_strip.add_child(p)
	var put := func(t: String, z: int, y: float, right: bool, bold: bool, c := Color.WHITE) -> void:
		var l := UITheme.label(t, z, c, bold)
		l.position = Vector2(18, y)
		l.size = Vector2(r.size.x - 36, z + 8)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		p.add_child(l)
	put.call(Life.time_text(), 46, 8, false, true)
	put.call(Life.date_text(), 18, r.size.y - 34, false, false, Color(1, 1, 1, 0.85))
	put.call(LifeUI.clima(), 19, 16, true, false)
	put.call(Life.money(Life.s.bank), 21, r.size.y - 38, true, false, UITheme.GOOD)


# ---------------------------------------------------------------- bloqueo y encendido

func _make_lock() -> void:
	_lock = Control.new()
	_lock.size = inner.size
	_lock.mouse_filter = MOUSE_FILTER_STOP
	inner.add_child(_lock)
	var keep := inner
	inner = _lock
	_back_of(wall(), 0.10)
	inner = keep
	var s := inner.size
	var put := func(t: String, z: int, y: float, bold: bool) -> void:
		var l := UITheme.label(t, z, Color.WHITE, bold)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, y)
		l.size = Vector2(s.x, z + 10)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		_lock.add_child(l)
	put.call(Life.date_text(), 21, 74, false)
	put.call(Life.time_text(), 92, 92, true)
	var y := 236.0
	for m: Dictionary in Life.s.msgs.filter(func(q: Dictionary) -> bool: return not q.read).slice(0, 4):
		y += _notice(_lock, m, y)
	put.call("Deslizá hacia arriba", 18, s.y - 54, false)
	inner.move_child(_lock, inner.get_child_count() - 3)      # debajo de la hora y de la barra


func _notice(to: Control, m: Dictionary, y: float) -> float:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(0.06, 0.05, 0.08, 0.72), 18, 0, UITheme.LINE, Vector2(16, 9)))
	p.position = Vector2(12, y)
	p.size = Vector2(inner.size.x - 24, 74)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	to.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(v)
	var a := UITheme.label(m.from, 19, Color.WHITE, true)
	v.add_child(a)
	var b := UITheme.label(m.text, 17, Color(1, 1, 1, 0.85))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.max_lines_visible = 2
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size = Vector2(inner.size.x - 60, 42)
	v.add_child(b)
	return 90.0


func _boot() -> void:
	_logo = ColorRect.new()
	(_logo as ColorRect).color = Color(0.01, 0.0, 0.01)
	_logo.size = inner.size
	inner.add_child(_logo)
	var put := func(t: String, z: int, y: float, c: Color) -> void:
		var l := UITheme.label(t, z, c, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, inner.size.y * 0.5 + y)
		l.size = Vector2(inner.size.x, z + 12)
		_logo.add_child(l)
	put.call("赤", 110, -140, Color("#ff2a22"))
	put.call("AkaiPhone", 38, 10, Color.WHITE)
	put.call("AkaiOS 1", 18, 62, Color(1, 1, 1, 0.55))
	var t := _logo.create_tween()
	t.tween_interval(1.5)
	t.tween_property(_logo, "modulate:a", 0.0, 0.35)
	t.tween_callback(_logo.queue_free)


func _unlock(then := "") -> void:
	var l := _lock
	_lock = null
	AudioManager.ui()
	var t := l.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "position:y", -inner.size.y, 0.26)
	t.tween_callback(l.queue_free)
	if then != "":
		t.tween_callback(func() -> void: apps.launch(then))


# ---------------------------------------------------------------- centro de control

func _make_centre() -> void:
	_centre = ColorRect.new()
	(_centre as ColorRect).color = Color(0.03, 0.02, 0.05, 0.93)
	_centre.size = inner.size
	_centre.position.y = -inner.size.y
	_centre.mouse_filter = MOUSE_FILTER_STOP
	inner.add_child(_centre)
	inner.move_child(_centre, inner.get_child_count() - 3)
	var s := inner.size
	var g := GridContainer.new()
	g.columns = 2
	g.position = Vector2(14, 48)
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_centre.add_child(g)
	var tile := func(name_: String, get_: Callable, tap: Callable) -> void:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2((s.x - 36) * 0.5, 62)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 19)
		var paint := func() -> void:
			var on: bool = get_.call()
			for k: String in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(k, UITheme.box(UITheme.ACCENT if on else Color(1, 1, 1, 0.12), 18, 0, UITheme.LINE, Vector2(10, 6)))
			b.text = name_ + ("" if on else "  ·  no")
		paint.call()
		b.pressed.connect(func() -> void:
			if moved: return
			AudioManager.ui()
			tap.call()
			paint.call())
		g.add_child(b)
	var flip := func(k: String) -> Callable: return func() -> void: SaveSystem.set_setting(k, not SaveSystem.setting(k))
	var state := func(k: String) -> Callable: return func() -> bool: return bool(SaveSystem.setting(k))
	tile.call("Sonido", func() -> bool: return float(SaveSystem.setting("vol_master")) > 0.0, func() -> void: SaveSystem.set_setting("vol_master", 0.0 if float(SaveSystem.setting("vol_master")) > 0.0 else 1.0))
	tile.call("Música", func() -> bool: return float(SaveSystem.setting("vol_music")) > 0.0, func() -> void: SaveSystem.set_setting("vol_music", 0.0 if float(SaveSystem.setting("vol_music")) > 0.0 else 0.55))
	tile.call("Minimapa", state.call("minimap"), flip.call("minimap"))
	tile.call("Ver FPS", state.call("show_fps"), flip.call("show_fps"))
	tile.call("Policía", state.call("police"), flip.call("police"))
	tile.call("En línea", func() -> bool: return ui.world.net.state in ["host", "guest"], func() -> void: apps.launch("friends"))
	var y := 48.0 + 3 * 70.0 + 10.0
	var h := UITheme.label("Avisos", 22, Color.WHITE, true)
	h.position = Vector2(18, y)
	_centre.add_child(h)
	y += 36.0
	var some: Array = Life.s.msgs.slice(0, 3)
	for m: Dictionary in some:
		y += _notice(_centre, m, y)
	if some.is_empty():
		var n := UITheme.label("Nada nuevo por ahora", 18, UITheme.MUTED)
		n.position = Vector2(18, y)
		_centre.add_child(n)


func _centre_to(open: bool) -> void:
	var c := _centre
	var t := c.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "position:y", 0.0 if open else -inner.size.y, 0.24)
	if not open:
		_centre = null
		t.tween_callback(c.queue_free)


# ---------------------------------------------------------------- recientes

func _show_recents() -> void:
	if is_instance_valid(_recent):
		return
	_recent = ColorRect.new()
	(_recent as ColorRect).color = Color(0.02, 0.01, 0.03, 0.82)
	_recent.size = inner.size
	_recent.mouse_filter = MOUSE_FILTER_STOP
	inner.add_child(_recent)
	inner.move_child(_recent, inner.get_child_count() - 3)
	_recent.modulate.a = 0.0
	create_tween().tween_property(_recent, "modulate:a", 1.0, 0.16)
	_deal()


func _deal() -> void:
	for c in _recent.get_children():
		c.queue_free()
	var s := inner.size
	if recents.is_empty():
		var l := UITheme.label("Ninguna aplicación abierta", 20, UITheme.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, s.y * 0.45)
		l.size = Vector2(s.x, 30)
		_recent.add_child(l)
		return
	var w := s.x * 0.44
	for i in recents.size():
		for e: Array in PagesPhone.APPS:
			if e[0] != recents[i]:
				continue
			var p := Panel.new()
			p.set_meta("app", e[0])
			var bg := UITheme.box(Color(e[2]).darkened(0.55), 22, 2, Color(e[2]), Vector2.ZERO)
			p.add_theme_stylebox_override("panel", bg)
			p.size = Vector2(w, 172)
			p.position = Vector2(s.x * 0.5 + (-w - 6 if i % 2 == 0 else 6.0), 60 + (i / 2) * 184)
			p.set_meta("y", p.position.y)
			p.mouse_filter = MOUSE_FILTER_IGNORE
			_recent.add_child(p)
			_icon_only(p, e, Vector2(0, 26), w)
			var l := UITheme.label(e[1], 20, Color.WHITE, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position = Vector2(0, 116)
			l.size = Vector2(w, 28)
			p.add_child(l)


func _icon_only(p: Control, e: Array, at: Vector2, w: float) -> void:
	var i := PagesPhone.AppIcon.new()
	i.id = e[0]
	i.c = Color(e[2])
	i.px = 76.0
	i.flat = true
	i.position = at
	i.size = Vector2(w, 76)
	i.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(i)


# ---------------------------------------------------------------- entradas y salidas

## Sube desde abajo, un poco torcido.
func _rise() -> void:
	device.position.y = _rect.position.y + _rect.size.y + 40.0
	device.rotation = 0.16
	var t := device.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(device, "position:y", _rect.position.y, 0.34)
	t.tween_property(device, "rotation", 0.0, 0.34)


## Gira entre parado y acostado.
func _fade(c: Control) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.16)


func _turn(content: Control) -> void:
	var vp := ui.root.size
	var land := content != null
	var other := Vector2((vp.y - 22.0) * 0.56, vp.y - 22.0)
	var k := other.y / _rect.size.x if land else _rect.size.y / maxf(vp.x * 0.66, 820.0)
	var m := UITheme.safe_margins(ui.root)
	var at := Vector2(vp.x - m.z - 6.0 - other.x * 0.5, vp.y * 0.5) if land else Vector2(vp.x - m.z - 6.0 - vp.x * 0.33, vp.y * 0.5)
	device.rotation = PI * 0.5 if land else -PI * 0.5
	device.scale = Vector2.ONE * (k if land else 1.0 / maxf(k, 0.2))
	device.position = at - _rect.size * 0.5
	var t := device.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(device, "rotation", 0.0, 0.26)
	t.tween_property(device, "scale", Vector2.ONE, 0.26)
	t.tween_property(device, "position", _rect.position, 0.26)
	if content:
		content.modulate.a = 0.0
		t.tween_property(content, "modulate:a", 1.0, 0.18).set_delay(0.14)


## Al cerrar, el aparato baja solo aunque la pantalla ya no exista.
static func leave(root: Control) -> void:
	var p := current
	current = null
	view = ""
	_used = Time.get_ticks_msec() / 1000.0
	if not is_instance_valid(p) or p.is_queued_for_deletion() or not p.is_inside_tree():
		return
	p.set_process_input(false)
	p.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	p.reparent(root, false)
	var t := p.device.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(p.device, "position:y", p._rect.position.y + p._rect.size.y + 40.0, 0.22)
	t.tween_property(p.device, "rotation", 0.10, 0.22)
	t.chain().tween_callback(p.queue_free)


# ---------------------------------------------------------------- gestos

func _input(e: InputEvent) -> void:
	if is_instance_valid(ui._dialog) or not is_visible_in_tree():
		_kind = ""
		return
	if e is InputEventMouseButton:
		var p: Vector2 = (make_input_local(e) as InputEventMouseButton).position
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP] and e.pressed and view == "home" and not is_instance_valid(_lock):
			_to_page(sheet + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_begin(p)
			else:
				_end()
	elif e is InputEventMouseMotion and _kind != "":
		_drag((make_input_local(e) as InputEventMouseMotion).position)


func _begin(p: Vector2) -> void:
	_from = p
	_at = p
	_speed = Vector2.ZERO
	_when = Time.get_ticks_msec() / 1000.0
	_still = 0.0
	moved = false
	_card = null
	var q := p - _rect.position
	if not _rect.grow(8.0).has_point(p):
		_kind = "out"
	elif is_instance_valid(_logo):
		_kind = ""
	elif view == "app":
		_kind = "bar" if q.y > _rect.size.y - 40.0 else "edge" if q.x < 36.0 else ""
	elif is_instance_valid(_lock):
		_kind = "lock"
	elif is_instance_valid(_centre):
		_kind = "centre"
	elif is_instance_valid(_recent):
		_kind = "recent"
		for c in _recent.get_children():
			if c.has_meta("app") and Rect2(c.position, c.size).has_point(q - inner.position):
				_card = c
	elif q.y < 56.0:
		_kind = "pull"
	elif q.y > _rect.size.y - 34.0:
		_kind = "bar"
	else:
		_kind = "page"


func _drag(p: Vector2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var dt := maxf(now - _when, 0.001)
	_speed = _speed.lerp((p - _at) / dt, 0.45)
	_when = now
	_at = p
	var d := p - _from
	if d.length() > 12.0:
		moved = true
	if not moved:
		return
	match _kind:
		"page":
			var x := -sheet * inner.size.x + d.x
			var low := -(_pages - 1) * inner.size.x
			if x > 0.0: x *= 0.35
			elif x < low: x = low + (x - low) * 0.35
			_strip.position.x = x
			_dots.at = clampf(-x / inner.size.x, 0.0, _pages - 1.0)
			_dots.queue_redraw()
		"lock": _lock.position.y = minf(d.y, 0.0)
		"pull":
			if d.y > 12.0 and not is_instance_valid(_centre):
				_make_centre()
			if is_instance_valid(_centre):
				_centre.position.y = clampf(-inner.size.y + d.y * 1.6, -inner.size.y, 0.0)
		"centre": _centre.position.y = clampf(d.y, -inner.size.y, 0.0)
		"bar":
			var k := clampf(-d.y / _rect.size.y, 0.0, 0.5)
			if view == "app":
				device.scale = Vector2.ONE * (1.0 - k * 0.7)
				device.position.y = _rect.position.y - k * 60.0
		"edge": device.position.x = _rect.position.x + clampf(d.x, 0.0, 120.0) * 0.4
		"recent":
			if _card and absf(d.y) > absf(d.x):
				_card.position.y = float(_card.get_meta("y")) + minf(d.y, 0.0)
				_card.modulate.a = clampf(1.0 + d.y / 160.0, 0.2, 1.0)


func _end() -> void:
	var k := _kind
	_kind = ""
	var d := _at - _from
	var v := _speed if Time.get_ticks_msec() / 1000.0 - _when < 0.12 else Vector2.ZERO
	match k:
		"out":
			if not moved:
				_defer(ui.close)
		"page":
			if moved:
				_to_page(sheet + (1 if d.x < -inner.size.x * 0.3 or v.x < -500.0 else -1 if d.x > inner.size.x * 0.3 or v.x > 500.0 else 0))
		"lock":
			var y := _from.y - _rect.position.y - BEZEL
			var some := apps.unread()
			if not moved and y > 236.0 and y < 236.0 + mini(some, 4) * 90.0:
				_unlock("msgs")
			elif not moved or d.y < -90.0 or v.y < -500.0:
				_unlock()
			else:
				create_tween().tween_property(_lock, "position:y", 0.0, 0.15)
		"pull":
			if not moved:
				if not is_instance_valid(_centre): _make_centre()
				_centre_to(true)
			elif is_instance_valid(_centre):
				_centre_to(d.y > 130.0 or v.y > 500.0)
		"centre":
			if moved:
				_centre_to(not (d.y < -90.0 or v.y < -500.0))
			elif _at.y - _rect.position.y > _rect.size.y - 40.0:
				_centre_to(false)
		"bar":
			if view != "app":
				if moved and d.y < -30.0 or not moved:
					_show_recents()
			elif not moved or d.y < -50.0 or v.y < -400.0:
				_open_recents = moved and d.y < -140.0 and v.length() < 200.0
				_defer(ui.open.bind("phone", {}))
			else:
				_settle()
		"edge":
			if moved and (d.x > 80.0 or v.x > 500.0):
				_defer(ui.phone_back)
			else:
				_settle()
		"recent":
			if _card and moved and (d.y < -70.0 or v.y < -500.0):
				recents.erase(_card.get_meta("app"))
				_deal()
			elif _card and not moved:
				_defer(apps.launch.bind(_card.get_meta("app")))
			elif _card:
				_deal()
			elif not moved:
				var r := _recent
				_recent = null
				r.queue_free()


## Las pantallas se rehacen: nunca en medio del evento.
func _defer(f: Callable) -> void: f.call_deferred()


func _settle() -> void:
	var t := device.create_tween().set_parallel()
	t.tween_property(device, "scale", Vector2.ONE, 0.14)
	t.tween_property(device, "position", _rect.position, 0.14)


func _to_page(i: int) -> void:
	sheet = clampi(i, 0, _pages - 1)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_strip, "position:x", -sheet * inner.size.x, 0.24)
	t.tween_property(_dots, "at", float(sheet), 0.24)
	t.tween_method(func(_v: float) -> void: _dots.queue_redraw(), 0.0, 1.0, 0.24)

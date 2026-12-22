class_name UITheme
## Estilo unico de la interfaz: tinta oscura, texto calido y un solo acento (el rojo de la zona de corte del tacometro).

const INK := Color(0.055, 0.060, 0.068)
const PANEL := Color(0.075, 0.082, 0.092, 0.90)
const RAISED := Color(0.135, 0.146, 0.160, 0.95)
const LINE := Color(1, 1, 1, 0.10)
const TEXT := Color(0.945, 0.930, 0.900)
const MUTED := Color(0.66, 0.66, 0.65)
const ACCENT := Color("#FF4A1C")
const GOOD := Color(0.42, 0.86, 0.55)

static var _theme: Theme
static var _fonts := {}


static func font(kind: String) -> Font:
	if not _fonts.has(kind):
		_fonts[kind] = load("res://assets/fonts/%s.woff2" % {
			"body": "barlow-latin-500-normal", "body_b": "barlow-latin-600-normal",
			"cond": "barlow-condensed-latin-600-normal", "num": "barlow-condensed-latin-700-italic", "cond_i": "barlow-condensed-latin-600-italic",
		}[kind])
	return _fonts[kind]


static func box(c: Color, radius := 6, border := 0, bc := LINE, pad := Vector2(18, 10)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = bc
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	s.anti_aliasing_size = 0.7
	return s


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	_theme = t
	t.default_font = font("body")
	t.default_font_size = 21
	t.set_color("font_color", "Label", TEXT)
	for ty: String in ["Button", "OptionButton"]:
		t.set_font("font", ty, font("cond"))
		t.set_font_size("font_size", ty, 25)
		t.set_stylebox("normal", ty, box(RAISED))
		t.set_stylebox("hover", ty, box(RAISED.lightened(0.05)))
		t.set_stylebox("pressed", ty, box(TEXT))
		t.set_stylebox("disabled", ty, box(Color(RAISED, 0.4)))
		t.set_stylebox("focus", ty, StyleBoxEmpty.new())
		t.set_color("font_color", ty, TEXT)
		t.set_color("font_hover_color", ty, TEXT)
		t.set_color("font_focus_color", ty, TEXT)
		t.set_color("font_pressed_color", ty, INK)
		t.set_color("font_hover_pressed_color", ty, INK)
		t.set_color("font_disabled_color", ty, Color(TEXT, 0.35))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 8, 0, LINE, Vector2(26, 22)))
	var track := box(Color(1, 1, 1, 0.14), 3, 0, LINE, Vector2(0, 3))
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, 3, 0, LINE, Vector2(0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT, 3, 0, LINE, Vector2(0, 3)))
	var knob := _disc(30, TEXT)
	for k: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(k, "HSlider", knob)
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 12)
	t.set_stylebox("separator", "HSeparator", _hline())
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	t.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.22), 2, 0, LINE, Vector2(2, 2)))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color(1, 1, 1, 0.3), 2, 0, LINE, Vector2(2, 2)))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(Color(1, 1, 1, 0.3), 2, 0, LINE, Vector2(2, 2)))
	return t


static func _hline() -> StyleBoxLine:
	var l := StyleBoxLine.new()
	l.color = LINE
	return l


static func _disc(px: int, c: Color) -> ImageTexture:
	var im := Image.create(px, px, false, Image.FORMAT_RGBA8)
	for y in px:
		for x in px:
			var d := Vector2(x + 0.5 - px * 0.5, y + 0.5 - px * 0.5).length()
			im.set_pixel(x, y, Color(c, clampf(px * 0.5 - 0.5 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)


## `display`: condensada italica, para titulos y cifras.
static func label(text: String, size := 21, color := TEXT, display := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if display:
		l.add_theme_font_override("font", font("num"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 58)
	if primary:
		b.add_theme_stylebox_override("normal", box(ACCENT, 6, 0, LINE, Vector2(34, 12)))
		b.add_theme_stylebox_override("hover", box(ACCENT.lightened(0.06), 6, 0, LINE, Vector2(34, 12)))
		b.add_theme_stylebox_override("pressed", box(ACCENT.darkened(0.2), 6, 0, LINE, Vector2(34, 12)))
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_font_override("font", font("num"))
		b.add_theme_font_size_override("font_size", 30)
		b.custom_minimum_size.y = 68
	b.pressed.connect(func() -> void:
		AudioManager.ui()
		Haptics.pulse(8, 0.3)
		action.call())
	return b


## Margen seguro de pantalla (notch, isla e indicador de inicio) en coordenadas de la interfaz.
static func safe_margins(c: CanvasItem) -> Vector4:
	var vp := c.get_viewport()
	var win := DisplayServer.window_get_size()
	if win.x < 2 or not OS.has_feature("mobile"):
		return Vector4(24, 12, 24, 12)
	var r := DisplayServer.get_display_safe_area()
	var k := vp.get_visible_rect().size.x / float(win.x)
	var side := maxf(r.position.x, win.x - r.end.x) * k   # Simetrico: queda igual al girar el telefono
	return Vector4(maxf(side, 24), maxf(r.position.y * k, 12), maxf(side, 24), maxf((win.y - r.end.y) * k, 12))

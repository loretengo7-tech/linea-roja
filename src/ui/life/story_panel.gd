class_name StoryPanel
extends Control
## Lo que se ve de la historia: franjas de cine, titulo del episodio, dialogos centrados que se escriben solos, opciones, subtitulos,
## automatico, saltar y los fundidos.

const BAR := 78.0

var run: StoryRun
var _bars := 0.0
var _bars_to := 0.0
var _name: Label
var _text: Label
var _more: Label
var _shade: TextureRect
var _opts: VBoxContainer
var _skip: Button
var _big: Control
var _chars := 0.0
var _left := -1.0                 ## segundos que le quedan al subtitulo; -1 = espera un toque
var _touch: Control
var _raya: ColorRect
var _auto: Button
var _tela: ColorRect              ## fundido a negro o a blanco, por debajo del texto
var _tela_tw: Tween
var auto := false
var _narra := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade = TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.78)])
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, 1)
	g.width = 8
	g.height = 64
	_shade.texture = g
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela = ColorRect.new()
	_tela.color = Color(0, 0, 0, 0)
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tela)
	add_child(_shade)
	_touch = Control.new()
	_touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch.mouse_filter = Control.MOUSE_FILTER_STOP
	_touch.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			run.tap())
	_touch.visible = false
	add_child(_touch)
	_raya = ColorRect.new()
	_raya.color = Color(1.0, 0.80, 0.50, 0.75)
	_raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_raya)
	_name = UITheme.label("", 30, Color(1.0, 0.82, 0.52))
	_name.add_theme_font_override("font", UITheme.font("cond"))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text = UITheme.label("", 30)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_more = UITheme.label("Tocá para seguir", 17, UITheme.MUTED)
	for l: Label in [_name, _text, _more]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
		add_child(l)
	_opts = VBoxContainer.new()
	_opts.add_theme_constant_override("separation", 10)
	add_child(_opts)
	_skip = UITheme.button("Saltar", func() -> void: run.skip())
	add_child(_skip)
	_auto = UITheme.button("Auto", func() -> void:
		auto = not auto
		_auto.text = "Auto  ▶" if auto else "Auto")
	add_child(_auto)
	_auto.visible = false
	clear()
	_skip.visible = false


func bars(yes: bool) -> void:
	_bars_to = 1.0 if yes else 0.0
	_touch.visible = yes and run._busy == "talk"
	_skip.visible = yes
	_auto.visible = yes and run._busy == "talk"


func clear() -> void:
	_name.text = ""
	_text.text = ""
	_more.visible = false
	_left = -1.0
	unchoose()


func said() -> String: return _text.text
func typing() -> bool: return _text.visible_characters >= 0 and _text.visible_characters < _text.text.length()
func choosing() -> bool: return _opts.get_child_count() > 0


func full() -> void:
	_chars = 9999.0
	_text.visible_characters = -1


## Letra que se esta escribiendo: mueve los labios de quien habla.
func letra() -> String: return _text.text[clampi(_text.visible_characters, 0, _text.text.length() - 1)] if typing() else ""


## Fundido: `a` 1 tapa todo, 0 deja ver.
func velo(c: Color, a: float, secs: float) -> void:
	if _tela_tw and _tela_tw.is_valid():
		_tela_tw.kill()
	_tela.color = Color(c.r, c.g, c.b, _tela.color.a)
	_tela_tw = create_tween()
	_tela_tw.tween_property(_tela, "color:a", a, maxf(secs, 0.01))
	await get_tree().create_timer(maxf(secs, 0.01) + 0.02).timeout


func velo_color() -> Color: return _tela.color


func say(who: String, t: String, narra := false) -> void:
	_narra = narra
	_name.text = who
	_text.text = t
	_text.add_theme_color_override("font_color", Color(1.0, 0.93, 0.80) if narra else Color.WHITE)
	_chars = 0.0
	_text.visible_characters = 0
	_left = -1.0


## Subtitulo que se va solo.
func caption(who: String, t: String, secs: float, slow := false) -> void:
	say(who, t)
	if not slow:
		full()
	_left = secs


func choose(l: Array) -> void:
	unchoose()
	full()
	for i in l.size():
		var b := UITheme.button(StoryRun.dicho(l[i][0]), func() -> void: run.pick(i), i == 0)
		b.custom_minimum_size = Vector2(430, 62)
		_opts.add_child(b)


func unchoose() -> void:
	for c in _opts.get_children():
		_opts.remove_child(c)
		c.queue_free()


func _process(dt: float) -> void:
	_bars = move_toward(_bars, _bars_to, dt * 2.6)
	if _text.visible_characters >= 0:
		var c := _text.text[clampi(int(_chars), 0, _text.text.length() - 1)] if _text.text != "" else ""
		_chars += dt * (5.0 if c in ["…", "."] else 9.0 if c in [",", "—"] else 24.0 if _narra else 40.0)      # respira en la puntuacion
		_text.visible_characters = mini(int(_chars), _text.text.length())
	if _left >= 0.0:
		_left -= dt
		if _left < 0.0:
			_name.text = ""
			_text.text = ""
	var m := UITheme.safe_margins(self)
	var busy := run != null and run._busy == "talk"
	var on := _text.text != ""
	_more.visible = busy and not typing() and not choosing()
	var w := minf(size.x - m.x - m.z - 120.0, 1040.0)
	var cine := _bars > 0.01
	var y := size.y - (178.0 if cine else 214.0) - m.w * 0.4
	_text.size = Vector2(w, 100)
	_text.position = Vector2((size.x - w) * 0.5, y + 40.0)
	_name.size = Vector2(w, 34)
	_name.position = Vector2((size.x - w) * 0.5, y - 6.0)
	_raya.visible = _name.text != ""
	_raya.size = Vector2(150, 2)
	_raya.position = Vector2(size.x * 0.5 - 75.0, y + 33.0)
	_auto.position = Vector2(24.0 + m.x, 16.0 + m.y)
	_more.position = Vector2((size.x + w) * 0.5 - _more.size.x, size.y - 44.0 - m.w * 0.4)
	_shade.visible = on
	_shade.position = Vector2(0, y - 46.0)
	_shade.size = Vector2(size.x, size.y - y + 46.0)
	_opts.position = Vector2(size.x - 470.0 - m.z, y - 24.0 - _opts.size.y)
	_skip.position = Vector2(size.x - _skip.size.x - 24.0 - m.z, 16.0 + m.y)
	queue_redraw()


func _draw() -> void:
	if _bars > 0.0:
		var h := BAR * smoothstep(0.0, 1.0, _bars)
		draw_rect(Rect2(0, 0, size.x, h), Color.BLACK)
		draw_rect(Rect2(0, size.y - h, size.x, h), Color.BLACK)


## Titulo grande a la izquierda: capitulo, nombre, japones y un renglon.
func big(top: String, name_: String, jp: String, foot := "", secs := 5.0) -> void:
	if is_instance_valid(_big):
		_big.queue_free()
	_big = Control.new()
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_big)
	var m := UITheme.safe_margins(self)
	var x := 74.0 + m.x
	var cy := size.y * 0.36
	var kanji := Label.new()
	kanji.text = jp
	kanji.add_theme_font_override("font", load("res://assets/fonts/noto-sans-jp-rotulos.otf"))
	kanji.add_theme_font_size_override("font_size", 150)
	kanji.add_theme_color_override("font_color", Color(1.0, 0.16, 0.08, 0.62))
	_big.add_child(kanji)
	var a := UITheme.label(top, 25, UITheme.ACCENT)
	a.add_theme_font_override("font", UITheme.font("cond"))
	a.position = Vector2(x + 4.0, cy - 40.0)
	_big.add_child(a)
	var b := UITheme.label(name_, 84, Color.WHITE, true)
	b.add_theme_font_override("font", UITheme.font("cond_i"))
	b.position = Vector2(x, cy - 14.0)
	_big.add_child(b)
	var wide := maxf(b.get_minimum_size().x, 200.0)
	kanji.position = Vector2(x + wide + 74.0, cy - 92.0)      # a la derecha del titulo, sin pisarlo
	var line := ColorRect.new()
	line.color = UITheme.ACCENT
	line.position = Vector2(x + 4.0, cy + 92.0)
	line.size = Vector2(0, 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_big.add_child(line)
	if foot != "":
		var f := UITheme.label(foot, 24)
		f.position = Vector2(x + 4.0, cy + 106.0)
		_big.add_child(f)
	for l in _big.get_children():
		if l is Label:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
			l.add_theme_constant_override("shadow_offset_y", 3)
	_big.modulate.a = 0.0
	var n := _big
	var t := n.create_tween()
	t.set_parallel()
	t.tween_property(n, "modulate:a", 1.0, 0.5)
	t.tween_property(line, "size:x", wide + 30.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(kanji, "position:x", x + wide + 40.0, secs)
	t.set_parallel(false)
	t.tween_interval(maxf(secs - 1.6, 0.4))
	t.tween_property(n, "modulate:a", 0.0, 0.7)
	t.tween_callback(n.queue_free)

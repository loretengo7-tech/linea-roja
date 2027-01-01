class_name Cinema
extends Control
## Cuadros del propio juego con movimiento de camara: fondo y figura se mueven a distinta velocidad y se funden entre si.
## Se usa detras del menu y en la pantalla de carga. Lee de a un cuadro por adelantado, en otro hilo.

static var DIR := "res://assets/cine/"
## [fondo, figura, lugar, japones, hacia donde se mueve]
static var SHOTS: Array = REAL
const ANIME := [
	["hoshimi", "akari", "Hoshimi-chō", "星見町", 1.0],
	["puente", "yo", "Puente de la Bahía", "橋", -1.0],
	["akihabara", "ella", "Akihabara", "電気街", 1.0],
	["ciudad", "ren", "Ciudad", "赤い夜", -1.0],
	["shibuya", "kiku", "Shibuya", "渋谷", 1.0],
	["isla", "farolero", "Isla Umihoshi", "海星島", -1.0],
	["tokio", "", "Tokio", "東京", 1.0],
	["roja", "", "La noche roja", "赤い夜", -1.0],
]
const REAL := [
	["shibuya", "kiku", "Shibuya", "渋谷", 1.0],
	["puente", "yo", "Puente de la Bahía", "橋", -1.0],
	["akihabara", "ella", "Akihabara", "電気街", 1.0],
	["ciudad", "ren", "Ciudad", "赤い夜", -1.0],
	["tokio", "akari", "Tokio", "東京", 1.0],
	["mall", "", "Centro comercial", "電車メガモール", -1.0],
	["isla", "farolero", "Isla Umihoshi", "海星島", 1.0],
	["roja", "", "La noche roja", "赤い夜", -1.0],
]
const SECS := 6.4
const FADE := 1.1

static var _at := -1             ## el siguiente cuadro sigue donde quedo, entre pantallas

var quiet := false               ## sin el nombre del lugar
var side := 0.0                  ## corre la figura: 1 = a la derecha, para dejar lugar al menu
var _cards: Array = []           ## [nodo, fondo, figura, tiempo, sentido]
var _t := 0.0
var _name: Label
var _jp: Label
var _wait: Array = []


func _ready() -> void:
	_elegir()
	if not Estilo.cambio.is_connected(_elegir): Estilo.cambio.connect(_elegir)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var bg := ColorRect.new()
	bg.color = UITheme.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	if _at < 0:
		_at = randi() % SHOTS.size()
	_ask(_at)
	_show()


static func _elegir() -> void:
	DIR = "res://assets/anime/cine/" if Estilo.anime else "res://assets/cine/"
	SHOTS = ANIME if Estilo.anime else REAL


static func _path(n: String) -> String: return DIR + n + ".webp"


func _ask(i: int) -> void:
	_wait = []
	for n: String in [SHOTS[i][0], SHOTS[i][1]]:
		if n != "" and ResourceLoader.exists(_path(n)):
			ResourceLoader.load_threaded_request(_path(n))
			_wait.append(_path(n))


func _loaded() -> bool:
	for p: String in _wait:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


func _show() -> void:
	var s: Array = SHOTS[_at]
	var n := Control.new()
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(n)
	var l: Array = [n, null, null, 0.0, s[4]]
	for k in 2:
		if s[k] == "" or not _path(s[k]) in _wait:
			continue
		var t := TextureRect.new()
		t.texture = ResourceLoader.load_threaded_get(_path(s[k]))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if k == 0 else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.add_child(t)
		l[1 + k] = t
	_wait = []
	_cards.append(l)
	_t = 0.0
	if _cards.size() > 1:
		n.modulate.a = 0.0
		n.create_tween().tween_property(n, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_SINE)
	_caption(s)
	_at = (_at + 1) % SHOTS.size()
	_ask(_at)
	_pose(0.0)


func _caption(s: Array) -> void:
	if quiet:
		return
	if _name == null:
		_name = UITheme.label("", 36, HiloMenu.PAPEL)
		_name.add_theme_font_override("font", load("res://assets/fonts/shippori-mincho-600.woff2"))
		_jp = Label.new()
		_jp.add_theme_font_override("font", load("res://assets/fonts/noto-sans-jp-rotulos.otf"))
		_jp.add_theme_font_size_override("font_size", 25)
		_jp.add_theme_color_override("font_color", UITheme.ACCENT)
		for l: Label in [_name, _jp]:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			l.z_index = 5
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
			l.add_theme_constant_override("shadow_offset_y", 2)
			add_child(l)
	var m := UITheme.safe_margins(self)
	_name.text = s[2]
	_jp.text = s[3]
	for e: Array in [[_name, 74.0], [_jp, 108.0]]:
		var l: Label = e[0]
		l.offset_right = -m.z - 34.0
		l.offset_left = l.offset_right
		l.offset_top = -m.w - e[1]
		l.offset_bottom = l.offset_top
		l.modulate.a = 0.0
		l.create_tween().tween_property(l, "modulate:a", 1.0, 0.8).set_delay(0.5)


func _process(dt: float) -> void:
	_t += dt
	_pose(dt)
	if _t > SECS and _loaded():
		_show()
	if _cards.size() > 1 and _t > FADE + 0.1:
		_cards[0][0].queue_free()
		_cards.pop_front()


## La camara avanza despacio: el fondo crece poco y la figura mas, corrida hacia el otro lado.
func _pose(dt: float) -> void:
	for c: Array in _cards:
		c[3] += dt
		var u: float = c[3] / (SECS + FADE)
		var d: float = c[4]
		if c[1]:
			var z := 1.05 + 0.055 * u
			(c[1] as Control).size = size * z
			(c[1] as Control).position = size * (1.0 - z) * 0.5 + Vector2(d * lerpf(-0.016, 0.016, u) * size.x, 0)
		if c[2]:
			var z := 1.0 + 0.085 * u
			(c[2] as Control).size = size * z
			(c[2] as Control).position = Vector2(size.x * (1.0 - z) * 0.5 + (d * lerpf(0.022, -0.022, u) + side * 0.12) * size.x, size.y * (1.0 - z))


func _exit_tree() -> void:
	for p: String in _wait:      # lo pedido se retira para no dejarlo colgado
		ResourceLoader.load_threaded_get(p)
	_wait = []

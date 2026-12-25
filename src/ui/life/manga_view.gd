class_name MangaView
extends Control
## Lector a pantalla completa: dos paginas a la vez, se pasa tocando los costados o arrastrando, y con doble toque se agranda.

signal turned(page: int)
signal ended
signal closed

var book: Dictionary = {}
var page := 0
var _tex: Dictionary = {}           ## pagina -> textura (null = no se pudo leer)
var _busy: Dictionary = {}          ## pagina -> tarea
var _zoom := 1.0
var _pan := Vector2.ZERO
var _drag := Vector2.ZERO
var _down := Vector2.INF
var _slide := 0.0
var _tap := -1.0
var _label: Label


func setup(b: Dictionary, p: int) -> void:
	book = b
	page = _even(clampi(p, 0, count() - 1))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var m := UITheme.safe_margins(self)
	var x := UITheme.button("Cerrar", func() -> void: closed.emit())
	x.position = Vector2(m.x + 10, m.y + 10)
	add_child(x)
	_label = UITheme.label("", 20, Color(1, 1, 1, 0.8))
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.position.y -= 26 + m.w * 0.3
	add_child(_label)
	_want()


func count() -> int: return int(book.paginas)
func rtl() -> bool: return book.get("rtl", true)
func spread() -> int: return 2 if size.x > size.y * 1.15 else 1
func _even(p: int) -> int: return p


func _exit_tree() -> void:
	for t: int in _busy.values():
		WorkerThreadPool.wait_for_task_completion(t)


## Pide las paginas que se ven y las que siguen; suelta las que quedaron lejos.
func _want() -> void:
	var n := spread()
	for i in range(page, mini(page + n * 2, count())):
		if _tex.has(i) or _busy.has(i):
			continue
		if book.has("ruta"):
			_tex[i] = load(String(book.ruta) % (i + 1)) as Texture2D
		else:
			_busy[i] = WorkerThreadPool.add_task(_read.bind(i))
	for k: int in _tex.keys():
		if k < page - n or k >= page + n * 2:
			_tex.erase(k)
	_label.text = "%s   %d de %d" % [book.titulo, mini(page + n, count()), count()]
	queue_redraw()


func _read(i: int) -> void:
	var im := Mangas.load_page(book, i)
	(func() -> void:
		if not is_instance_valid(self) or not _busy.has(i):
			return
		WorkerThreadPool.wait_for_task_completion(_busy[i])
		_busy.erase(i)
		_tex[i] = ImageTexture.create_from_image(im) if im else null
		queue_redraw()).call_deferred()


func turn(d: int) -> void:
	var n := spread()
	if d > 0 and page + n >= count():
		ended.emit()
		return
	var p := clampi(page + d * n, 0, count() - 1)
	if p == page:
		return
	page = p
	_zoom = 1.0
	_pan = Vector2.ZERO
	_slide = signf(d) * (-1.0 if rtl() else 1.0)
	AudioManager.ui("ui_tap", -10.0)
	turned.emit(page)
	_want()


func _process(dt: float) -> void:
	if _slide != 0.0:
		_slide = move_toward(_slide, 0.0, dt * 6.0)
		queue_redraw()
	if _tap > 0.0:
		_tap -= dt
		if _tap <= 0.0 and _zoom == 1.0:
			_side(_drag)


func _side(p: Vector2) -> void:
	var left := p.x < size.x * 0.5
	turn(1 if left == rtl() else -1)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down = e.position
		elif _down.is_finite():
			var d: Vector2 = e.position - _down
			_down = Vector2.INF
			if _zoom == 1.0 and absf(d.x) > 60.0 and absf(d.x) > absf(d.y):
				turn(1 if (d.x > 0.0) == rtl() else -1)
			elif d.length() < 14.0:
				if _tap > 0.0:
					_tap = -1.0
					_zoom = 1.0 if _zoom > 1.0 else 2.1
					_pan = (size * 0.5 - e.position) * (_zoom - 1.0)
					_clamp()
				else:
					_drag = e.position
					_tap = 0.24
		accept_event()
	elif e is InputEventMouseMotion and _down.is_finite() and _zoom > 1.0:
		_pan += e.relative
		_clamp()
		accept_event()
	elif e.is_action_pressed("ui_right"):
		turn(-1 if rtl() else 1)
	elif e.is_action_pressed("ui_left"):
		turn(1 if rtl() else -1)


func _clamp() -> void:
	var l := size * (_zoom - 1.0) * 0.5
	_pan = _pan.clamp(-l, l)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("14100e"))
	var n := spread()
	var cell := Vector2(size.x / n, size.y)
	draw_set_transform(size * 0.5 * (1.0 - _zoom) + _pan + Vector2(_slide * size.x * 0.25, 0), 0.0, Vector2.ONE * _zoom)
	for k in n:
		var i := page + k
		if i >= count():
			continue
		var col := n - 1 - k if rtl() else k
		var r := Rect2(cell * Vector2(col, 0), cell)
		var t: Texture2D = _tex.get(i)
		if t == null:
			draw_string(get_theme_default_font(), r.get_center() - Vector2(120, 0), "No se pudo leer" if _tex.has(i) else "Pasando la página…", HORIZONTAL_ALIGNMENT_CENTER, 240, 22, Color(1, 1, 1, 0.5))
			continue
		var s := t.get_size() * minf(cell.x / t.get_width(), cell.y / t.get_height())
		var x := r.position.x + (cell.x - s.x) * 0.5
		if n == 2:          # las dos hojas se tocan en el medio
			x = size.x * 0.5 - s.x if col == 0 else size.x * 0.5
		var q := Rect2(Vector2(x, (cell.y - s.y) * 0.5), s)
		draw_texture_rect(t, q, false, Color(1, 1, 1, 1.0 - absf(_slide) * 0.6))
		if n == 2:
			draw_rect(Rect2(size.x * 0.5 - (6.0 if col == 0 else 0.0), q.position.y, 6.0, s.y), Color(0, 0, 0, 0.13))
	draw_set_transform(Vector2.ZERO)

class_name MiniGame
extends Control
## Minijuegos de trabajos y ocio. Emite `finished` con un puntaje de 0 a 1, o -1 si se abandona.

signal finished(score: float)

var kind := "wrench"
var args := {}
var icons: IconMaker
var _round := 0
var _rounds := 5
var _hits := 0.0
var _t := 0.0
var _x := 0.0
var _zone := 0.5
var _width := 0.18
var _speed := 1.0
var _hold := false
var _info: Label
var _area: Control
var _end := false
var _rng := RandomNumberGenerator.new()
var _seq: Array = []
var _at := 0
var _show := -1
var _keys: Array = []
var _icon: TextureRect
var _belt: Array = []
var _want := 0.0
var _have := 0.0
var _lane := 1
var _obs: Array = []
var _msg := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_rounds = int(args.get("rounds", 5))
	var s := ColorRect.new()
	s.color = Color(0.02, 0.025, 0.03, 0.82)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(s)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 820
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := UITheme.label(args.get("title", "Trabajo"), 34, UITheme.TEXT, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UITheme.button("Salir", func() -> void: _finish(-1.0)))
	_info = UITheme.label("", 23)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_info)
	_area = Control.new()
	_area.custom_minimum_size = Vector2(820, 300)
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.draw.connect(_paint)
	v.add_child(_area)
	var b := HBoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_theme_constant_override("separation", 14)
	v.add_child(b)
	match kind:
		"scan":
			for e: Array in [["Escanear", "scan"], ["Pesar", "weigh"]]:
				b.add_child(_big(e[0], _scan.bind(e[1])))
			for i in _rounds:
				var k: String = Life.data.items.keys().filter(func(q: String) -> bool: return "supermarket" in Life.data.items[q].shops)[_rng.randi() % 20]
				var r := icons.rect("item", Life.data.items[k].mesh, 120)
				r.position = Vector2(-200, 70)
				r.size = Vector2(120, 120)
				_area.add_child(r)
				_belt.append({"id": k, "r": r, "x": -140.0 - i * 250.0, "ok": 0})
		"fuel":
			_new_client()
			for f: String in ["nafta", "premium", "diésel"]:
				b.add_child(_big(f.capitalize(), _pick_fuel.bind(f)))
			var q := _big("Mantener para cargar", func() -> void: pass)
			q.button_down.connect(func() -> void: _hold = true)
			q.button_up.connect(_release)
			b.add_child(q)
		"memory":
			for i in 6:
				var q := _big("", _key.bind(i))
				q.custom_minimum_size = Vector2(120, 90)
				b.add_child(q)
				_keys.append(q)
			_new_seq()
		"arcade":
			b.add_child(_big("◀", func() -> void: _lane = maxi(0, _lane - 1)))
			b.add_child(_big("▶", func() -> void: _lane = mini(3, _lane + 1)))
			_info.text = "Esquivá los autos y juntá los rombos."
		_:
			b.add_child(_big(args.get("do", "¡Ahora!"), _tap))
			_new_bar()


func _big(t: String, f: Callable) -> Button:
	var b := UITheme.button(t, f, true)
	b.custom_minimum_size = Vector2(150, 76)
	return b


func _finish(s: float) -> void:
	if _end:
		return
	_end = true
	if s >= 0.0:
		_area.queue_redraw()
		_info.text = "Resultado: %d %%" % int(clampf(s, 0, 1) * 100.0)
		await get_tree().create_timer(0.9).timeout
	finished.emit(clampf(s, 0, 1) if s >= 0.0 else -1.0)


func _next() -> void:
	_round += 1
	if _round >= _rounds:
		_finish(_hits / _rounds)
	elif kind == "fuel":
		_new_client()
	elif kind == "memory":
		_new_seq()
	else:
		_new_bar()


# ---------------------------------------- aguja
func _new_bar() -> void:
	_zone = _rng.randf_range(0.2, 0.8)
	_width = maxf(0.09, 0.2 - _round * 0.014) * lerpf(0.75, 1.1, Life.needs.focus())
	_speed = 0.75 + _round * 0.13
	_info.text = "Tocá cuando la aguja pase por la zona roja.  %d/%d" % [_round + 1, _rounds]


func _tap() -> void:
	if _end:
		return
	var d := absf(_x - _zone) / (_width * 0.5)
	var ok := d < 1.0
	_hits += (1.0 - d * 0.35) if ok else maxf(0.0, 0.35 - (d - 1.0) * 0.3)
	AudioManager.ui("checkpoint" if ok else "ui_back", -6.0)
	Haptics.pulse(20 if ok else 60, 0.5)
	_next()


# ---------------------------------------- caja
func _scan(how: String) -> void:
	for b: Dictionary in _belt:
		if b.ok == 0 and b.x > 300.0 and b.x < 500.0:
			var weigh: bool = b.id in ["fruit", "tomato", "potato", "lettuce", "meat", "fish", "chicken", "cheese"]
			b.ok = 1 if (how == "weigh") == weigh else -1
			_hits += 1.0 if b.ok == 1 else 0.3
			AudioManager.ui("checkpoint" if b.ok == 1 else "ui_back", -6.0)
			return
	_hits -= 0.15


# ---------------------------------------- surtidor
func _new_client() -> void:
	_msg = ["nafta", "premium", "diésel"][_rng.randi() % 3]
	_want = snappedf(_rng.randf_range(12, 46), 1.0)
	_have = 0.0
	_at = 0
	_info.text = "Cliente %d/%d: «Poneme %d litros de %s». Elegí el combustible." % [_round + 1, _rounds, int(_want), _msg]


func _pick_fuel(f: String) -> void:
	if _at > 0 or _end:
		return
	_at = 1 if f == _msg else 2
	_info.text = "%s. Mantené apretado y soltá en %d litros." % ["Correcto" if _at == 1 else "Ese no era: el cliente se queja", int(_want)]


func _release() -> void:
	_hold = false
	if _at > 0 and _have > 2.0:
		var e := absf(_have - _want)
		_hits += clampf(1.0 - e * 0.13, 0.0, 1.0) * (1.0 if _at == 1 else 0.4)
		_next()


# ---------------------------------------- memoria
func _new_seq() -> void:
	_seq = []
	for i in 3 + _round:
		_seq.append(_rng.randi() % 6)
	_at = 0
	_info.text = "Mirá la secuencia y repetila.  %d/%d" % [_round + 1, _rounds]
	_play()


func _play() -> void:
	_show = 0
	await get_tree().create_timer(0.7).timeout
	for k: int in _seq:
		if not is_inside_tree() or _end:
			return
		_flash(k)
		await get_tree().create_timer(0.52).timeout
	_show = -1


func _flash(k: int) -> void:
	_keys[k].modulate = Color(2.2, 2.2, 2.2)
	AudioManager.ui("note_%d" % k, -6.0)
	var t: Tween = _keys[k].create_tween()
	t.tween_property(_keys[k], "modulate", Color.WHITE, 0.4)


func _key(i: int) -> void:
	if _show >= 0 or _end:
		return
	_flash(i)
	if i != _seq[_at]:
		_hits += float(_at) / _seq.size() * 0.6
		_next()
		return
	_at += 1
	if _at >= _seq.size():
		_hits += 1.0
		_next()


# ---------------------------------------- bucle
func _process(dt: float) -> void:
	if _end:
		return
	_t += dt
	match kind:
		"scan":
			var gone := 0
			for b: Dictionary in _belt:
				b.x += dt * 165.0
				b.r.position.x = b.x - 60.0
				b.r.modulate = Color(1, 1, 1) if b.ok == 0 else Color(0.5, 1, 0.6) if b.ok == 1 else Color(1, 0.5, 0.5)
				b.r.visible = b.x > -60 and b.x < 880
				if b.x > 860:
					gone += 1
			_info.text = "Escaneá cada producto en el lector. Frutas, verduras, carnes y quesos se pesan.  %d/%d" % [gone, _belt.size()]
			if gone == _belt.size():
				_finish(_hits / _belt.size())
		"fuel":
			if _hold and _at > 0:
				_have += dt * (6.0 + minf(_have, 14.0) * 0.5)
				if _have > _want + 9.0:
					_release()
		"memory": pass
		"arcade":
			_x -= dt
			_speed = 1.0 + _t * 0.022
			if _x <= 0.0:
				_x = 0.62 / _speed
				_obs.append([_rng.randi() % 4, 0.0, _rng.randf() < 0.3])
			for o: Array in _obs.duplicate():
				o[1] += dt * 0.75 * _speed
				if o[1] > 0.84 and o[1] < 0.97 and o[0] == _lane:
					if o[2]:
						_hits += 0.03
						_obs.erase(o)
						AudioManager.ui("checkpoint", -10.0)
					else:
						AudioManager.ui("crash_0", -6.0)
						_finish(minf(1.0, _t / 60.0 * 0.7 + _hits))
						return
				elif o[1] > 1.1:
					_obs.erase(o)
			_info.text = "Esquivá los autos y juntá los rombos.   %d puntos" % int((_t / 60.0 * 0.7 + _hits) * 1000.0)
			if _t > 60.0:
				_finish(1.0)
		_:
			_x = 0.5 + 0.5 * sin(_t * _speed * 2.6)
	_area.queue_redraw()


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE:
				if kind == "wrench":
					_tap()
				elif kind == "scan":
					_scan("scan")
			KEY_LEFT, KEY_A: _lane = maxi(0, _lane - 1)
			KEY_RIGHT, KEY_D: _lane = mini(3, _lane + 1)


func _paint() -> void:
	var w := _area.size.x
	var a := _area
	match kind:
		"scan":
			a.draw_rect(Rect2(0, 190, w, 60), Color(0.12, 0.13, 0.15))
			for i in 16:
				a.draw_line(Vector2(fposmod(i * 56 + _t * 165.0, w), 190), Vector2(fposmod(i * 56 + _t * 165.0, w) - 14, 250), Color(1, 1, 1, 0.08), 2)
			a.draw_rect(Rect2(300, 40, 200, 215), Color(1, 0.29, 0.11, 0.12))
			a.draw_line(Vector2(400, 40), Vector2(400, 255), Color(1, 0.2, 0.1, 0.6 + 0.4 * sin(_t * 9.0)), 3)
		"fuel":
			var r := Rect2(60, 110, w - 120, 60)
			a.draw_rect(r, Color(1, 1, 1, 0.1))
			var k := r.size.x / 60.0
			a.draw_rect(Rect2(r.position + Vector2((_want - 1.5) * k, -10), Vector2(3.0 * k, 80)), Color(UITheme.ACCENT, 0.8))
			a.draw_rect(Rect2(r.position, Vector2(minf(_have, 60) * k, 60)), Color("ffd23a"))
			a.draw_string(UITheme.font("num"), Vector2(60, 80), "%.1f L" % _have, HORIZONTAL_ALIGNMENT_LEFT, -1, 54)
		"memory":
			for i in _seq.size():
				a.draw_circle(Vector2(w * 0.5 + (i - _seq.size() * 0.5 + 0.5) * 44, 150), 13, UITheme.ACCENT if i < _at else Color(1, 1, 1, 0.2))
		"arcade":
			var hz := 30.0
			var px := func(l: float, u: float) -> Vector2: return Vector2(w * 0.5 + (l - 2.0) * lerpf(12.0, 150.0, u * u), lerpf(hz, 292.0, u * u))
			a.draw_colored_polygon(PackedVector2Array([px.call(0, 0), px.call(4, 0), px.call(4, 1), px.call(0, 1)]), Color(0.05, 0.03, 0.1))
			for l in 5:
				a.draw_line(px.call(l, 0), px.call(l, 1), Color(1, 0.2, 0.7, 0.8), 2)
			for i in 9:
				var u := fposmod(i / 9.0 + _t * 0.75 * _speed, 1.0)
				a.draw_line(px.call(0, u), px.call(4, u), Color(0.2, 0.8, 1, 0.35), 1)
			for o: Array in _obs:
				var c: Vector2 = px.call(o[0] + 0.5, minf(o[1], 1.05))
				var s: float = lerpf(6, 58, o[1] * o[1])
				if o[2]:
					a.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.7), c + Vector2(s * 0.4, 0), c + Vector2(0, s * 0.3), c + Vector2(-s * 0.4, 0)]), Color(0.3, 1, 0.8))
				else:
					a.draw_rect(Rect2(c - Vector2(s, s * 0.8), Vector2(s * 2, s * 0.8)), Color(1, 0.35, 0.2))
			var me: Vector2 = px.call(_lane + 0.5, 0.95)
			a.draw_colored_polygon(PackedVector2Array([me + Vector2(-46, 10), me + Vector2(-30, -26), me + Vector2(30, -26), me + Vector2(46, 10)]), Color.WHITE)
		_:
			var r := Rect2(30, 120, w - 60, 50)
			a.draw_rect(r, Color(1, 1, 1, 0.12))
			a.draw_rect(Rect2(r.position.x + (_zone - _width * 0.5) * r.size.x, r.position.y, _width * r.size.x, 50), UITheme.ACCENT)
			var x := r.position.x + _x * r.size.x
			a.draw_line(Vector2(x, 96), Vector2(x, 194), Color.WHITE, 6)
			for i in _rounds:
				a.draw_circle(Vector2(w * 0.5 + (i - _rounds * 0.5 + 0.5) * 34, 236), 9, UITheme.TEXT if i < _round else Color(1, 1, 1, 0.2))

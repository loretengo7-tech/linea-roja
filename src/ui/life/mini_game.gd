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
var _notes: Array = []          ## ritmo: [carril, momento, estado]
var _streak := 0
var _patience := 1.0

## Comandas: ingredientes del puesto y platos con su orden.
const SETS := {
	"cafe": [["Espresso", "Leche", "Espuma", "Chocolate", "Canela", "Hielo"], {"Capuchino": [0, 1, 2, 4], "Mocaccino": [0, 3, 1, 2], "Café helado": [5, 0, 1], "Latte": [0, 1, 1, 2], "Submarino": [1, 1, 3], "Café vienés": [0, 0, 2, 3]}],
	"chef": [["Pan", "Carne", "Queso", "Verdura", "Salsa", "Papas"], {"Hamburguesa completa": [0, 1, 2, 3, 0], "Bife con papas": [1, 4, 5], "Tostado de la casa": [0, 2, 0], "Ensalada tibia": [3, 3, 2, 4], "Milanesa napolitana": [1, 4, 2, 5], "Sándwich doble": [0, 1, 0, 1, 0]}],
	"bar": [["Hielo", "Jugo", "Soda", "Menta", "Limón", "Jarabe"], {"Limonada": [0, 4, 5, 2], "Mojito sin alcohol": [3, 4, 5, 0, 2], "Tropical": [0, 1, 1, 5], "Soda italiana": [0, 5, 2], "Fresco de menta": [3, 0, 2, 4], "Amanecer": [0, 1, 5, 4]}],
}
const TINT := [Color("8a4b22"), Color("e8e0d0"), Color("e9b44c"), Color("4f9a4a"), Color("d0432e"), Color("6fb6d8")]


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
		"order":
			for i in 6:
				b.add_child(_big(SETS[args.get("set", "cafe")][0][i], _put.bind(i)))
			b.get_children().map(func(q: Button) -> void: q.custom_minimum_size = Vector2(124, 76))
			_new_order()
		"beat":
			for i in 4:
				var q := _big(["←", "↓", "↑", "→"][i], func() -> void: pass)
				q.custom_minimum_size = Vector2(150, 90)
				q.button_down.connect(_hit.bind(i))
				b.add_child(q)
			var at := 2.0
			var gap := 0.62
			for i in _rounds:
				_notes.append([_rng.randi() % 4, at, 0])
				at += gap * (0.5 if i > 6 and _rng.randf() < 0.28 else 1.0)
				gap = maxf(0.42, gap - 0.003)
			_info.text = "Tocá cada flecha cuando llegue a la línea."
		"claw":
			var mv := _big("Mover ▶", func() -> void: pass)
			mv.button_down.connect(func() -> void: _hold = _at == 0)
			mv.button_up.connect(func() -> void: _hold = false)
			b.add_child(mv)
			b.add_child(_big("Bajar", func() -> void:
				if _at == 0 and not _end:
					_hold = false
					_at = 1
					_x = 0.0))
			_new_claw()
		"pachinko":
			b.add_child(_big("Lanzar", _shoot))
			_info.text = "Tocá Lanzar cuando la fuerza esté donde querés. El bolsillo del centro vale más."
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
	elif kind == "order":
		_new_order()
	elif kind == "claw":
		_new_claw()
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


# ---------------------------------------- comandas
func _new_order() -> void:
	var m: Dictionary = SETS[args.get("set", "cafe")][1]
	_msg = m.keys()[_rng.randi() % m.size()]
	_seq = m[_msg].duplicate()
	if _round > 2 and _rng.randf() < 0.5:
		_seq.append(_seq[0])
	_at = 0
	_have = 0.0
	_patience = 1.0
	_show = 1                          # se ve la comanda un rato; despues hay que acordarse
	_x = 1.6 + _seq.size() * 0.55
	_info.text = "Comanda %d/%d: %s. Memorizá los pasos." % [_round + 1, _rounds, _msg]


func _put(i: int) -> void:
	if _end:
		return
	_show = 0
	if i == _seq[_at]:
		_at += 1
		AudioManager.ui("note_%d" % i, -8.0)
		if _at == _seq.size():
			_hits += clampf(1.0 - _have * 0.3, 0.2, 1.0) * lerpf(0.55, 1.0, clampf(_patience * 1.6, 0.0, 1.0))
			AudioManager.ui("checkpoint", -6.0)
			_next()
	else:
		_have += 1.0
		AudioManager.ui("ui_back", -4.0)
		Haptics.pulse(60, 0.5)
		if _have >= 3.0:
			_info.text = "El cliente se fue."
			_next()


# ---------------------------------------- ritmo
func _hit(lane: int) -> void:
	if _end:
		return
	var best := -1
	var bd := 0.24
	for i in _notes.size():
		if _notes[i][0] == lane and _notes[i][2] == 0 and absf(_notes[i][1] - _t) < bd:
			bd = absf(_notes[i][1] - _t)
			best = i
	if best < 0:
		_streak = 0
		_hits -= 0.25
		AudioManager.ui("ui_back", -12.0)
		return
	_notes[best][2] = 1
	_streak += 1
	_hits += 1.0 if bd < 0.10 else 0.7
	_msg = "¡Perfecto!" if bd < 0.10 else "Bien"
	AudioManager.ui("note_%d" % (lane + (_streak / 8) % 3), -6.0)
	Haptics.pulse(14, 0.4)


# ---------------------------------------- grua de peluches
func _new_claw() -> void:
	_obs = []
	for i in 6:      # [x, ancho, color, altura]
		_obs.append([170.0 + i * 108.0 + _rng.randf_range(-24.0, 24.0), _rng.randf_range(26.0, 38.0), Color.from_hsv(_rng.randf(), 0.55, 0.95)])
	_have = 90.0
	_at = 0
	_x = 0.0
	_lane = -1
	_info.text = "Mantené Mover para llevar la garra y tocá Bajar encima de un peluche.  %d/%d" % [_round + 1, _rounds]


func _claw_tick(dt: float) -> void:
	match _at:
		0:
			if _hold:
				_have = minf(_have + dt * 190.0, 760.0)
		1:
			_x = minf(_x + dt * 1.1, 1.0)
			if _x >= 1.0:
				var bd := 1.0e9
				for i in _obs.size():
					if absf(_obs[i][0] - _have) < bd:
						bd = absf(_obs[i][0] - _have)
						_lane = i
				var grip: float = 1.0 - bd / (_obs[_lane][1] * 0.75)      # cuanto mas centrada, menos se resbala
				_want = grip
				_lane = _lane if grip > 0.0 else -1
				_at = 2
		2:
			_x -= dt * 0.8
			if _lane >= 0 and _x < 0.45 and _want < 0.42:
				_obs[_lane][0] = _have
				_lane = -1
				_msg = "Se resbaló"
				AudioManager.ui("ui_back", -6.0)
			if _x <= 0.0:
				_x = 0.0
				if _lane >= 0:
					_at = 3
				else:
					_next()
		3:
			_have = maxf(_have - dt * 330.0, 60.0)
			if _have <= 60.0:
				_hits += 1.0
				AudioManager.ui("checkpoint", -4.0)
				Haptics.pulse(40, 0.6)
				_next()


# ---------------------------------------- pachinko
func _shoot() -> void:
	if _end or _lane <= -99 or _round >= _rounds:
		return
	_round += 1
	var f := 0.5 + 0.5 * sin(_t * 2.4)
	_obs.append([Vector2(lerpf(180.0, 640.0, f), 6.0), Vector2(_rng.randf_range(-26.0, 26.0), 40.0)])
	AudioManager.ui("ui_tap", -8.0)


static func _pins() -> Array:
	var o := []
	for j in 6:
		for i in 11 + j % 2:
			o.append(Vector2(110.0 + i * 60.0 - (30.0 if j % 2 else 0.0), 56.0 + j * 34.0))
	return o


func _pachinko_tick(dt: float) -> void:
	for o: Array in _obs.duplicate():
		o[1].y += 520.0 * dt
		o[0] += o[1] * dt
		for p: Vector2 in _pins():
			var q: Vector2 = o[0] - p
			if q.length_squared() < 169.0:
				var nrm: Vector2 = q.normalized() if q.length_squared() > 0.01 else Vector2.UP
				o[0] = p + nrm * 13.0
				var vn: float = o[1].dot(nrm)
				if vn < 0.0:
					o[1] -= nrm * vn * 1.5
					o[1].x += _rng.randf_range(-22.0, 22.0)
					if vn < -120.0:
						AudioManager.ui("note_%d" % (int(p.x) / 30 % 6), -22.0)
		if o[0].x < 74.0 or o[0].x > 746.0:
			o[0].x = clampf(o[0].x, 74.0, 746.0)
			o[1].x *= -0.6
		if o[0].y > 278.0:
			_obs.erase(o)
			var c: float = absf(o[0].x - 410.0)
			var v: float = 1.0 if c < 34.0 else 0.45 if c > 150.0 and c < 206.0 else 0.0
			_hits += v
			_msg = "¡Fiebre!" if v == 1.0 else "Bien" if v > 0.0 else ""
			if v > 0.0:
				AudioManager.ui("checkpoint", -8.0)
	_info.text = "Bolitas: %d   %s" % [_rounds - _round, _msg]
	if _round >= _rounds and _obs.is_empty():
		_finish(minf(1.0, _hits / (_rounds * 0.45)))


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
		"order":
			if _show == 1:
				_x -= dt
				if _x <= 0.0:
					_show = 0
			else:
				_patience = maxf(0.0, _patience - dt / (7.0 + _seq.size() * 1.6))
				_info.text = "Comanda %d/%d: %s. Paso %d de %d" % [_round + 1, _rounds, _msg, mini(_at + 1, _seq.size()), _seq.size()]
				if _patience <= 0.0:
					AudioManager.ui("ui_back", -4.0)
					_next()
		"claw": _claw_tick(dt)
		"pachinko": _pachinko_tick(dt)
		"beat":
			for n: Array in _notes:
				if n[2] == 0 and _t - n[1] > 0.24:
					n[2] = -1
					_streak = 0
					_msg = "Se pasó"
			_info.text = "%s   racha %d" % [_msg if _msg != "" else "Tocá cada flecha cuando llegue a la línea.", _streak]
			if _t > _notes[-1][1] + 0.9:
				_finish(maxf(0.0, _hits) / _notes.size())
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
			KEY_LEFT when kind == "beat": _hit(0)
			KEY_DOWN when kind == "beat": _hit(1)
			KEY_UP when kind == "beat": _hit(2)
			KEY_RIGHT when kind == "beat": _hit(3)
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
		"order":
			var names: Array = SETS[args.get("set", "cafe")][0]
			var n := _seq.size()
			for i in n:
				var c := Vector2(w * 0.5 + (i - (n - 1) * 0.5) * 128.0, 130)
				var seen := _show == 1 or i < _at
				a.draw_circle(c, 48, TINT[_seq[i]] if seen else Color(1, 1, 1, 0.10))
				a.draw_arc(c, 48, 0, TAU, 40, UITheme.ACCENT if i == _at and _show != 1 else Color(1, 1, 1, 0.25), 3.0, true)
				a.draw_string(UITheme.font("num"), c + Vector2(-60, 82), names[_seq[i]] if seen else str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 120, 21)
			a.draw_rect(Rect2(60, 262, w - 120, 10), Color(1, 1, 1, 0.12))
			a.draw_rect(Rect2(60, 262, (w - 120) * _patience, 10), UITheme.GOOD if _patience > 0.35 else UITheme.ACCENT)
		"claw":
			a.draw_rect(Rect2(20, 0, w - 40, 300), Color(0.10, 0.05, 0.16))
			a.draw_rect(Rect2(20, 0, w - 40, 300), Color("ff4fa8"), false, 4.0)
			a.draw_rect(Rect2(28, 236, 74, 60), Color(0, 0, 0, 0.8))
			a.draw_string(UITheme.font("num"), Vector2(28, 230), "SALIDA", HORIZONTAL_ALIGNMENT_CENTER, 74, 16, Color("ffd23a"))
			var cy := 34.0 + _x * 196.0
			for i in _obs.size():
				var p := Vector2(_have, cy + 34.0) if i == _lane and _at >= 2 else Vector2(_obs[i][0], 262.0)
				var s: float = _obs[i][1]
				for q: float in [-1.0, 1.0]:
					a.draw_circle(p + Vector2(q * s * 0.55, -s * 0.72), s * 0.36, _obs[i][2].darkened(0.12))
				a.draw_circle(p, s, _obs[i][2])
				a.draw_circle(p + Vector2(0, s * 0.28), s * 0.46, _obs[i][2].lightened(0.45))
				for q: float in [-1.0, 1.0]:
					a.draw_circle(p + Vector2(q * s * 0.34, -s * 0.14), s * 0.11, Color(0.05, 0.05, 0.08))
			a.draw_line(Vector2(20, 14), Vector2(w - 20, 14), Color(0.6, 0.65, 0.75), 6.0)
			a.draw_line(Vector2(_have, 14), Vector2(_have, cy), Color(0.8, 0.85, 0.9), 3.0)
			a.draw_circle(Vector2(_have, cy), 13.0, Color(0.85, 0.88, 0.95))
			var o := 13.0 if _at >= 2 else 26.0
			for q: float in [-1.0, 1.0]:
				a.draw_polyline(PackedVector2Array([Vector2(_have, cy), Vector2(_have + q * o, cy + 18), Vector2(_have + q * o * 0.65, cy + 40)]), Color(0.85, 0.88, 0.95), 5.0, true)
		"pachinko":
			a.draw_rect(Rect2(60, 0, 700, 300), Color(0.04, 0.03, 0.12))
			a.draw_rect(Rect2(60, 0, 700, 300), Color("ffb02a"), false, 4.0)
			for p: Vector2 in _pins():
				a.draw_circle(p, 5.0, Color("ffd98a"))
			for e: Array in [[410.0, 34.0, Color("ff3a6a")], [232.0, 28.0, Color("3ac0ff")], [588.0, 28.0, Color("3ac0ff")]]:
				a.draw_rect(Rect2(e[0] - e[1], 268, e[1] * 2.0, 30), e[2])
			for o: Array in _obs:
				a.draw_circle(o[0], 8.0, Color(0.92, 0.95, 1.0))
			var f := 0.5 + 0.5 * sin(_t * 2.4)
			a.draw_colored_polygon(PackedVector2Array([Vector2(lerpf(180, 640, f), 26), Vector2(lerpf(180, 640, f) - 11, 6), Vector2(lerpf(180, 640, f) + 11, 6)]), UITheme.ACCENT)
		"beat":
			var y0 := 262.0
			for i in 4:
				var x := w * 0.5 + (i - 1.5) * 164.0
				a.draw_rect(Rect2(x - 66, 0, 132, 300), Color(1, 1, 1, 0.04))
				a.draw_arc(Vector2(x, y0), 30, 0, TAU, 32, Color(1, 1, 1, 0.55), 4.0, true)
			for n: Array in _notes:
				var y: float = y0 - (n[1] - _t) * 190.0
				if n[2] != 0 or y < -30.0 or y > 330.0:
					continue
				var x: float = w * 0.5 + (n[0] - 1.5) * 164.0
				var d: Vector2 = [Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2.RIGHT][n[0]]
				var q := Vector2(-d.y, d.x)
				a.draw_circle(Vector2(x, y), 28, [Color("ff4a1c"), Color("3aa8e8"), Color("46c46a"), Color("c05ae0")][n[0]])
				a.draw_colored_polygon(PackedVector2Array([Vector2(x, y) + d * 17.0, Vector2(x, y) - d * 9.0 + q * 14.0, Vector2(x, y) - d * 9.0 - q * 14.0]), Color.WHITE)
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

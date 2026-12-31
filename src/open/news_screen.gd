class_name NewsScreen
extends SubViewport
## Canal 9 Neón: conductora animada con los titulares, el clima y el mercado reales de la partida. Se redibuja 8 veces por segundo.

const DAYS := ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
var world: OpenWorld
var _c: Control
var _pic: Array[Texture2D] = []
var _heads: Array = []
var _k := 0
var _t := 0.0
var _show := 0.0
var _mouth := 0
var _tick := 0.0


func _ready() -> void:
	size = Vector2i(768, 432)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	disable_3d = true
	for i in 4:
		_pic.append(load("res://assets/tele/noticias_%d.webp" % i))
	_c = Control.new()
	_c.size = Vector2(768, 432)
	_c.draw.connect(_draw_all)
	add_child(_c)
	_heads = headlines()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Titulares: [volanta, texto]. Todo sale del estado de la partida.
static func headlines() -> Array:
	var o := []
	var now := Life.weather()
	var nx := Life.tiempo_en((Life.day() + 1) * 1440.0 + 870.0)
	o.append(["EL CLIMA", "%s en la ciudad. Mañana: %s" % [LifeUI.clima(), String(LifeUI.WEATHER_NAMES[nx]).to_lower()]])
	o.append(["EL TIEMPO", Life.aviso_lluvia()])
	var llueve := Frentes.boletin().filter(func(e: Array) -> bool: return e[1] in ["drizzle", "rain", "storm"]).map(func(e: Array) -> String: return "Tokio" if e[0] == "shibuya" else String(ShibuyaPlan.infos[e[0]].name))
	o.append(["EN EL PAÍS", "El sol acompaña de Fukuoka a Sapporo" if llueve.is_empty() else "Llueve en " + (", ".join(llueve.slice(0, -1)) + " y " if llueve.size() > 1 else "") + llueve[-1]])
	for h: Array in Cronica.hechos().slice(0, 6):
		o.append([h[0], h[1]])
	for id: String in Life.events.today():
		o.append(["HOY EN LA CIUDAD", LifeEvents.KINDS[id][0]])
	var ix: Dictionary = Life.s.index
	var p := int(round(float(ix.property) * 100.0))
	o.append(["MERCADO", "Las propiedades %s: índice %d" % ["suben" if p > 101 else "bajan" if p < 99 else "siguen estables", p]])
	var f := int(round(float(ix.fuel) * 100.0))
	o.append(["ECONOMÍA", "Nafta en %d %% y comida en %d %% del precio normal" % [f, int(round(float(ix.food) * 100.0))]])
	var c := int(round(float(ix.cars) * 100.0))
	o.append(["MOTORES", "Autos usados %s: índice %d" % ["más caros" if c > 101 else "más baratos" if c < 99 else "sin cambios", c]])
	return o


func _process(dt: float) -> void:
	_t += dt
	_show += dt
	_tick -= dt
	if _show > 7.0:
		_show = 0.0
		_k += 1
		if _k >= _heads.size():
			_k = 0
			_heads = headlines()
	if _tick <= 0.0:
		_tick = 0.125
		_mouth = 3 if fmod(_t, 3.7) < 0.13 else ([0, 1, 2, 1].pick_random() if _show < 5.6 else 0)
		_c.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE


func _txt(p: Vector2, s: String, size_: int, col := Color.WHITE, kind := "cond", w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_c.draw_string(UITheme.font(kind), p, s, al, w, size_, col)


func _fit(s: String, size_: int, w: float) -> int:
	while size_ > 14 and UITheme.font("cond").get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > w:
		size_ -= 1
	return size_


func _draw_all() -> void:
	_c.draw_texture_rect(_pic[_mouth], Rect2(0, 0, 768, 432), false)
	# pronostico
	var x := 384.0
	_c.draw_rect(Rect2(x, 92, 344, 168), Color(0.05, 0.06, 0.16, 0.80))
	_c.draw_rect(Rect2(x, 92, 344, 4), UITheme.ACCENT)
	_txt(Vector2(x + 14, 124), "PRONÓSTICO", 24)
	for i in 3:
		var bx := x + 14 + i * 108.0
		var d := Life.day() + i
		_c.draw_rect(Rect2(bx, 136, 100, 112), Color(1, 1, 1, 0.07))
		_txt(Vector2(bx, 156), "Hoy" if i == 0 else DAYS[d % 7], 20, Color(1, 0.86, 0.6), "cond", 100, HORIZONTAL_ALIGNMENT_CENTER)
		var w := Life.weather() if i == 0 else Life.tiempo_en(d * 1440.0 + 870.0)
		_icon(Vector2(bx + 50, 190), w)
		var n: String = LifeUI.WEATHER_NAMES[w]
		_txt(Vector2(bx, 240), n, _fit(n, 18, 94), Color(1, 1, 1, 0.85), "cond", 100, HORIZONTAL_ALIGNMENT_CENTER)
	# titular
	var h: Array = _heads[_k % _heads.size()]
	var u := clampf(_show * 3.0, 0.0, 1.0)
	u = 1.0 - pow(1.0 - u, 3.0)
	_c.draw_rect(Rect2(0, 318, 768 * u, 30), UITheme.ACCENT)
	_c.draw_rect(Rect2(0, 348, 768 * u, 50), Color(0.96, 0.95, 0.93))
	if u > 0.7:
		_txt(Vector2(28, 341), h[0], 23)
		_txt(Vector2(28, 384), h[1], _fit(h[1], 33, 712), UITheme.INK)
	# zocalo
	_c.draw_rect(Rect2(0, 398, 768, 34), Color(0.06, 0.07, 0.17))
	var line := ""
	for e: Array in _heads:
		line += "%s: %s     •     " % [e[0], e[1]]
	var lw := UITheme.font("cond").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var sx := -fmod(_t * 58.0, lw)
	while sx < 768.0:
		_txt(Vector2(sx, 422), line, 21, Color(0.86, 0.90, 1.0))
		sx += lw
	_c.draw_rect(Rect2(674, 398, 94, 34), UITheme.ACCENT)
	_txt(Vector2(674, 423), Life.time_text(), 23, Color.WHITE, "cond", 94, HORIZONTAL_ALIGNMENT_CENTER)


func _icon(p: Vector2, w: String) -> void:
	var cl := func(q: Vector2, c: Color, k := 1.0) -> void:
		for e: Array in [[-13, 3, 11], [0, -5, 14], [14, 3, 11]]:
			_c.draw_circle(q + Vector2(e[0], e[1]) * k, e[2] * k, c)
		_c.draw_rect(Rect2(q + Vector2(-13, 2) * k, Vector2(27, 12) * k), c)
	if w in ["clear", "partly"]:
		var s := p + (Vector2(-8, -6) if w == "partly" else Vector2.ZERO)
		for i in 8:
			var a := i * TAU / 8.0 + _t * 0.3
			_c.draw_line(s + Vector2.from_angle(a) * 18, s + Vector2.from_angle(a) * 24, Color(1, 0.80, 0.30), 3.0, true)
		_c.draw_circle(s, 14, Color(1, 0.80, 0.30))
	if w == "partly":
		cl.call(p + Vector2(6, 6), Color(0.95, 0.96, 1.0), 0.8)
	elif w in ["cloudy", "drizzle", "rain", "storm"]:
		cl.call(p + Vector2(0, -4), Color(0.80, 0.84, 0.94) if w != "storm" else Color(0.52, 0.56, 0.72))
	if w in ["drizzle", "rain", "storm"]:
		for i in (3 if w == "drizzle" else 5):
			var y := fmod(_t * 26.0 + i * 7.0, 14.0)
			_c.draw_line(p + Vector2(-16 + i * (16 if w == "drizzle" else 8), 11 + y), p + Vector2(-18 + i * (16 if w == "drizzle" else 8), 17 + y), Color(0.45, 0.75, 1.0), 2.5, true)
	if w == "storm":
		_c.draw_colored_polygon(PackedVector2Array([p + Vector2(3, 4), p + Vector2(-7, 20), p + Vector2(0, 20), p + Vector2(-4, 32), p + Vector2(10, 14), p + Vector2(3, 14)]), Color(1, 0.85, 0.3))
	if w in ["fog", "wind"]:
		for i in 4:
			var o := sin(_t * 1.5 + i) * 5.0
			_c.draw_line(p + Vector2(-20 + o, -13 + i * 9), p + Vector2(18 + o - (i % 2) * 8, -13 + i * 9), Color(0.85, 0.90, 1.0), 3.5, true)

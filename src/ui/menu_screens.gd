class_name MenuScreens
extends Control
## Pantallas del menu: principal, preparar carrera, garaje, ajustes y estadisticas.

var stage: GarageStage
var _page: Control
var _m := Vector4.ZERO
var current := ""


func setup(s: GarageStage) -> void:
	stage = s
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m = UITheme.safe_margins(self)
	open("main")


func open(name: String) -> void:
	current = name
	if _page:
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	stage.free_look = name == "garage"
	stage.offset_x = {"main": 0.95, "garage": -1.0, "race": 0.0}.get(name, 0.0)
	match name:
		"main": _main()
		"race": _race()
		"garage": _garage()
		"settings": _settings()
		"stats": _stats()
		"life": _life()
	_page.modulate.a = 0.0
	create_tween().tween_property(_page, "modulate:a", 1.0, 0.16)


func _scrim(from: float, to: float, alpha := 0.92) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(UITheme.INK, alpha))
	g.set_color(1, Color(UITheme.INK, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.0 if from < to else 1.0, 0)
	t.fill_to = Vector2(1.0 if from < to else 0.0, 0)
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.anchor_left = minf(from, to)
	r.anchor_right = maxf(from, to)
	r.anchor_bottom = 1.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(r)


func _solid(alpha := 0.90) -> void:
	var r := ColorRect.new()
	r.color = Color(UITheme.INK, alpha)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(r)


# --- Principal ---------------------------------------------------------------

func _main() -> void:
	_scrim(0.0, 0.62)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = _m.x + 44
	v.offset_right = _m.x + 480
	v.offset_top = _m.y + 26
	v.offset_bottom = -_m.w - 22
	v.add_theme_constant_override("separation", 0)
	_page.add_child(v)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.custom_minimum_size = Vector2(450, 128)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(logo)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	v.add_child(_big("Vida en la ciudad", func() -> void: open("life"), true))
	v.add_child(_big("Jugar", func() -> void: open("race")))
	v.add_child(_big("Carrera rápida", func() -> void:
		Game.quick_config()
		Game.start_race()))
	v.add_child(_big("Modo libre", func() -> void:
		Game.race_config.mode = "free"
		open("race")))
	v.add_child(_big("Garaje", func() -> void: open("garage")))
	v.add_child(_big("Ajustes", func() -> void: open("settings")))
	v.add_child(_big("Estadísticas", func() -> void: open("stats")))
	var c := VehicleRegistry.config(Game.race_config.car)
	var car := VBoxContainer.new()
	car.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	car.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	car.grow_vertical = Control.GROW_DIRECTION_BEGIN
	car.offset_right = -_m.z - 30
	car.offset_bottom = -_m.w - 18
	car.add_theme_constant_override("separation", -6)
	var a := UITheme.label(c.full_name(), 36, UITheme.TEXT, true)
	var b := UITheme.label("%d CV, tracción %s" % [c.horsepower(), c.drive_name().to_lower()], 21, UITheme.MUTED)
	for l: Label in [a, b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		car.add_child(l)
	_page.add_child(car)
	_news()


## Aviso de version nueva, arriba a la derecha.
func _news() -> void:
	var b := UITheme.button("", func() -> void:
		SettingsPanel.first = 5
		open("settings"), true)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.offset_right = -_m.z - 30
	b.offset_top = _m.y + 26
	_page.add_child(b)
	var show_ := func() -> void:
		var u := Updater
		b.visible = u.step in [u.S.FOUND, u.S.DOWNLOADING, u.S.READY] or Boot.failed != ""
		match u.step:
			u.S.FOUND: b.text = "Actualizar a %s · %.0f MB" % [u.info.v, u.info.bytes / 1.0e6]
			u.S.DOWNLOADING: b.text = "Bajando… %d %%" % int(u.progress * 100.0)
			u.S.READY: b.text = "Actualización lista: cerrá y abrí el juego"
			_: b.text = "La versión %s falló: se volvió a la anterior" % Boot.failed
	Updater.changed.connect(show_)
	b.tree_exiting.connect(func() -> void: Updater.changed.disconnect(show_))
	show_.call()


# --- Modo vida ---------------------------------------------------------------

func _life() -> void:
	_solid(0.82)
	_header("Vida en la ciudad", func() -> void: open("main"))
	var last := Life.latest_slot()
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = _m.x + 34
	sc.offset_right = -_m.z - 34
	sc.offset_top = _m.y + 96
	sc.offset_bottom = -_m.w - 12
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	if last >= 0:
		v.add_child(UITheme.button("Continuar", func() -> void: _enter(last), true))
	var list := Life.slots()
	for i in list.size():
		var e: Dictionary = list[i]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box(Color(1, 1, 1, 0.06), 6, 0, UITheme.LINE, Vector2(20, 12)))
		v.add_child(p)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		p.add_child(r)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_constant_override("separation", -3)
		r.add_child(t)
		t.add_child(UITheme.label(e.name if not e.is_empty() else "Ranura %d vacía" % (i + 1), 28, UITheme.TEXT, true))
		if e.is_empty():
			t.add_child(UITheme.label("Creá un personaje y elegí modo vida o modo libre", 19, UITheme.MUTED))
			r.add_child(UITheme.button("Nueva partida", func() -> void: _create(i)))
		else:
			t.add_child(UITheme.label("%s  ·  día %d  ·  %s  ·  %s" % ["Modo libre" if e.mode == "libre" else "Modo vida", e.day, Life.money(e.money), Time.get_datetime_string_from_unix_time(int(e.saved) + int(Time.get_time_zone_from_system().bias) * 60, true).left(16)], 19, UITheme.MUTED))
			r.add_child(UITheme.button("Jugar partida", func() -> void: _enter(i)))
			var del := UITheme.button("Borrar", func() -> void: pass)
			del.pressed.connect(func() -> void:
				if del.text == "Borrar":
					del.text = "¿Seguro? Borrar"
				else:
					Life.delete_game(i)
					open("life"))
			r.add_child(del)


func _enter(slot: int) -> void:
	if Life.load_game(slot):
		Game.change_scene("res://scenes/open_world.tscn")


func _create(slot: int) -> void:
	var c := CreatorPanel.new()
	c.starting = true
	add_child(c)
	c.closed.connect(func(ok: bool) -> void:
		if not ok:
			c.queue_free()
			return
		Life.new_game(slot, {"name": c.who.name if c.who.name != "" else "Alex", "surname": c.who.surname if c.who.surname != "" else "Vega", "look": c.look}, c.mode)
		Game.change_scene("res://scenes/open_world.tscn"))


func _big(text: String, action: Callable, primary := false) -> Button:
	var b := UITheme.button(text, action)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(400, 70 if primary else 60)
	b.add_theme_font_override("font", UITheme.font("num" if primary else "cond"))
	b.add_theme_font_size_override("font_size", 42 if primary else 32)
	for st: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(st, UITheme.box(UITheme.ACCENT if primary else Color(0, 0, 0, 0), 6, 0, UITheme.LINE, Vector2(20 if primary else 2, 4)))
	b.add_theme_stylebox_override("pressed", UITheme.box(UITheme.TEXT, 6, 0, UITheme.LINE, Vector2(20 if primary else 12, 4)))
	if primary:
		b.add_theme_color_override("font_color", UITheme.INK)
		b.add_theme_color_override("font_hover_color", UITheme.INK)
	return b


func _header(title: String, on_back: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = _m.x + 30
	h.offset_right = -_m.z - 30
	h.offset_top = _m.y + 14
	h.offset_bottom = _m.y + 78
	h.add_theme_constant_override("separation", 22)
	h.add_child(UITheme.button("Volver", on_back))
	var l := UITheme.label(title, 50, UITheme.TEXT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	_page.add_child(h)
	return h


# --- Preparar carrera ---------------------------------------------------------

func _race() -> void:
	_solid(0.86)
	var cfg := Game.race_config
	if cfg.mode == "quick":
		cfg.mode = "race"
	var info := TrackRegistry.info(cfg.track)
	var h := _header(Game.MODES[cfg.mode], func() -> void: open("main"))
	h.add_child(UITheme.button("Largar", Game.start_race, true))
	# Izquierda: circuitos
	var list := VBoxContainer.new()
	list.position = Vector2(_m.x + 30, _m.y + 104)
	list.custom_minimum_size.x = 330
	list.add_theme_constant_override("separation", 6)
	for id in TrackRegistry.ids():
		var ti := TrackRegistry.info(id)
		var b := UITheme.button(ti.name, func() -> void:
			cfg.track = id
			cfg.time = ti.get("time", "day")
			cfg.weather = ti.get("weather", "clear")
			cfg.laps = int(ti.get("laps", 3))
			open("race"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(330, 62)
		if id == cfg.track:
			for st: String in ["normal", "hover"]:
				b.add_theme_stylebox_override(st, UITheme.box(UITheme.TEXT))
			b.add_theme_color_override("font_color", UITheme.INK)
			b.add_theme_color_override("font_hover_color", UITheme.INK)
		list.add_child(b)
	_page.add_child(list)
	# Centro: trazado, con foto del circuito detras
	var data := TrackRegistry.data(cfg.track)
	var mid := Control.new()
	mid.anchor_right = 1.0
	mid.anchor_bottom = 1.0
	mid.offset_left = _m.x + 384
	mid.offset_right = -_m.z - 560
	mid.offset_top = _m.y + 104
	mid.offset_bottom = -_m.w - 16
	mid.clip_contents = true
	_page.add_child(mid)
	var pic := "res://assets/tracks/%s.jpg" % cfg.track
	if ResourceLoader.exists(pic):
		var tr := TextureRect.new()
		tr.texture = load(pic)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.anchor_right = 1.0
		tr.offset_bottom = 214
		mid.add_child(tr)
	var map := TrackMap.new()
	map.setup(data, UITheme.TEXT, 5.0)
	map.anchor_right = 1.0
	map.anchor_bottom = 1.0
	map.offset_top = 226
	map.offset_bottom = -92
	mid.add_child(map)
	var tx := VBoxContainer.new()
	tx.anchor_right = 1.0
	tx.anchor_top = 1.0
	tx.anchor_bottom = 1.0
	tx.offset_top = -84
	tx.add_theme_constant_override("separation", 0)
	var rec := SaveSystem.best_lap(cfg.track)
	tx.add_child(UITheme.label("%.2f km%s" % [data.length / 1000.0, "   Récord %s" % Game.format_time(rec) if rec > 0.0 else ""], 23))
	var d := UITheme.label(info.description, 18, UITheme.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.add_child(d)
	mid.add_child(tx)
	# Derecha: condiciones
	var o := VBoxContainer.new()
	o.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	o.offset_left = -_m.z - 536
	o.offset_right = -_m.z - 30
	o.offset_top = _m.y + 100
	o.add_theme_constant_override("separation", 5)
	_page.add_child(o)
	_group(o, "Modo", [["Contra IA", "race"], ["Contrarreloj", "time_trial"], ["Libre", "free"]], "mode")
	_group(o, "Momento", [["Día", "day"], ["Atardecer", "sunset"], ["Noche", "night"]], "time")
	_group(o, "Clima", [["Despejado", "clear"], ["Nublado", "cloudy"], ["Lluvia", "rain"], ["Niebla", "fog"]], "weather")
	if cfg.mode != "time_trial":
		if cfg.mode == "free" and not cfg.has("_free_init"):
			cfg["_free_init"] = true
			cfg.rivals = 0
		elif cfg.mode == "race" and cfg.rivals == 0:
			cfg.rivals = 5
			cfg.erase("_free_init")
		_group(o, "Rivales", ([["Solo", 0]] if cfg.mode == "free" else [["1", 1]]) + [["3", 3], ["5", 5]], "rivals")
		if cfg.rivals > 0:
			_group(o, "Dificultad", [["Fácil", 0], ["Media", 1], ["Difícil", 2]], "difficulty")
	if cfg.mode != "free":
		_group(o, "Vueltas", [["1", 1], ["2", 2], ["3", 3], ["5", 5], ["8", 8]], "laps")
	var c := VehicleRegistry.config(cfg.car)
	var cr := HBoxContainer.new()
	cr.custom_minimum_size.y = 54
	var cl := UITheme.label(c.full_name(), 24)
	cl.add_theme_font_override("font", UITheme.font("cond"))
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cr.add_child(cl)
	cr.add_child(Chip.make("Cambiar auto", false, func() -> void: open("garage")))
	o.add_child(cr)


func _group(parent: Control, title: String, opts: Array, key: String) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.add_child(UITheme.label(title, 18, UITheme.MUTED))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for op: Array in opts:
		var on: bool = str(Game.race_config[key]) == str(op[1])
		var b := Chip.make(op[0], on, func() -> void:
			Game.race_config[key] = op[1]
			Game.remember_config()
			open("race"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(60, 47)
		h.add_child(b)
	v.add_child(h)
	parent.add_child(v)


# --- Garaje ------------------------------------------------------------------

var _custom := {}

func _garage() -> void:
	_scrim(1.0, 0.50)
	var id := stage.car_id
	var c := VehicleRegistry.config(id)
	_custom = SaveSystem.car_custom(id).duplicate()
	var h := _header("Garaje", func() -> void:
		stage.show_car(Game.race_config.car)
		stage.reset_view()
		open("main"))
	if id == Game.race_config.car:
		h.add_child(UITheme.button("Ir a correr", func() -> void: open("race"), true))
	else:
		h.add_child(UITheme.button("Elegir este auto", func() -> void:
			Game.select_car(id)
			open("garage"), true))
	var ids := VehicleRegistry.ids()
	var i := ids.find(id)
	var nav := HBoxContainer.new()
	nav.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	nav.offset_left = _m.x + 30
	nav.offset_top = -_m.w - 78
	nav.offset_bottom = -_m.w - 18
	nav.add_child(UITheme.button("Anterior", func() -> void: _go(ids[posmod(i - 1, ids.size())])))
	nav.add_child(UITheme.button("Siguiente", func() -> void: _go(ids[posmod(i + 1, ids.size())])))
	nav.add_child(UITheme.label("%d de %d" % [i + 1, ids.size()], 22, UITheme.MUTED))
	_page.add_child(nav)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	sc.offset_left = -_m.z - 500
	sc.offset_right = -_m.z - 30
	sc.offset_top = _m.y + 96
	sc.offset_bottom = -_m.w - 10
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 7)
	sc.add_child(v)
	v.add_child(UITheme.label(c.full_name(), 40, UITheme.TEXT, true))
	var ds := UITheme.label(c.description, 19, UITheme.MUTED)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ds)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 0)
	for q: Array in [["%d CV" % c.horsepower(), "Potencia"], ["%d Nm" % int(c.torque_nm), "Par"], ["%d kg" % int(c.mass), "Peso"], ["%d km/h" % int(c.top_speed_kmh), "Máxima"], ["%.1f s" % c.zero_to_100, "0 a 100"], [c.drive_name(), "Tracción"]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -5)
		cell.custom_minimum_size.x = 134
		cell.add_child(UITheme.label(q[0], 28, UITheme.TEXT, true))
		cell.add_child(UITheme.label(q[1], 17, UITheme.MUTED))
		grid.add_child(cell)
	v.add_child(grid)
	var rt := c.ratings()
	for k: String in rt:
		v.add_child(StatBar.make(k, rt[k]))
	v.add_child(HSeparator.new())
	v.add_child(UITheme.label("Pintura", 21))
	v.add_child(_swatches(GaragePalette.PAINTS, "paint", c.default_paint))
	v.add_child(_mat_slider("Metalizado", "metallic", c.default_metallic))
	v.add_child(_mat_slider("Brillo", "gloss", c.default_gloss))
	v.add_child(UITheme.label("Llantas", 21))
	var rims: Array[Color] = []
	rims.assign(VehicleVisual.RIM_COLORS)
	v.add_child(_swatches(rims, "rim", c.default_rim))
	v.add_child(UITheme.button("Volver a los colores originales", func() -> void:
		SaveSystem.set_car_custom(id, {})
		stage.visual.apply_custom({})
		open("garage")))


func _go(id: String) -> void:
	stage.show_car(id)
	open("garage")


func _swatches(cols: Array[Color], key: String, def: Color) -> Control:
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	var cur := Color(_custom.get(key, def.to_html(false)))
	for col in cols:
		var s := Swatch.new()
		s.color = col
		s.selected = _custom.has(key) and cur.to_html(false) == col.to_html(false)
		s.picked.connect(func() -> void:
			_custom[key] = col.to_html(false)
			_store()
			for o: Swatch in g.get_children():
				o.selected = o == s
				o.queue_redraw())
		g.add_child(s)
	return g


func _mat_slider(title: String, key: String, def: float) -> Control:
	var h := HBoxContainer.new()
	var l := UITheme.label(title, 21)
	l.custom_minimum_size.x = 120
	h.add_child(l)
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.02
	s.value = _custom.get(key, def)
	s.custom_minimum_size.y = 44
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(x: float) -> void:
		_custom[key] = x
		_store())
	h.add_child(s)
	return h


func _store() -> void:
	SaveSystem.set_car_custom(stage.car_id, _custom.duplicate())
	stage.visual.apply_custom(_custom)


# --- Ajustes y estadisticas ----------------------------------------------------

func _settings() -> void:
	_solid(0.92)
	var p := SettingsPanel.new()
	_page.add_child(p)
	p.build(func() -> void: open("main"))


func _stats() -> void:
	_solid(0.90)
	_header("Estadísticas", func() -> void: open("main"))
	var s: Dictionary = SaveSystem.data.stats
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = _m.x + 30
	h.offset_right = -_m.z - 30
	h.offset_top = _m.y + 112
	h.offset_bottom = -_m.w - 16
	h.add_theme_constant_override("separation", 70)
	_page.add_child(h)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 50)
	g.add_theme_constant_override("v_separation", 14)
	h.add_child(g)
	var mins := int(float(s.time) / 60.0)
	for q: Array in [[str(int(s.races)), "Carreras terminadas"], [str(int(s.wins)), "Victorias"], [str(int(s.podiums)), "Podios"], ["%.1f km" % float(s.distance), "Distancia"],
			["%d h %02d min" % [mins / 60, mins % 60], "Al volante"], ["%d km/h" % int(s.top_speed), "Velocidad máxima"], ["%d m" % int(s.best_drift), "Derrape más largo"], [str(int(s.crashes)), "Choques fuertes"]]:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -8)
		c.custom_minimum_size.x = 260
		c.add_child(UITheme.label(q[0], 50, UITheme.TEXT, true))
		c.add_child(UITheme.label(q[1], 20, UITheme.MUTED))
		g.add_child(c)
	var r := VBoxContainer.new()
	r.custom_minimum_size.x = 620
	r.add_theme_constant_override("separation", 6)
	h.add_child(r)
	r.add_child(UITheme.label("Récords por circuito", 24))
	for id in TrackRegistry.ids():
		var e: Dictionary = SaveSystem.data.records.get(SaveSystem.record_key(id), {})
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 58
		var n := UITheme.label(TrackRegistry.info(id).name, 25)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		if e.is_empty():
			row.add_child(UITheme.label("Sin tiempo todavía", 20, UITheme.MUTED))
		else:
			row.add_child(UITheme.label(VehicleRegistry.config(e.car).display_name, 20, UITheme.MUTED))
			var t := UITheme.label(Game.format_time(float(e.time)), 32, UITheme.TEXT, true)
			t.custom_minimum_size.x = 130
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(t)
		r.add_child(row)


## Regla de tacometro bajo el titulo: el unico adorno de la pantalla principal.
class RedlineRule extends Control:
	func _draw() -> void:
		var n := 41
		for i in n:
			var x := size.x * i / (n - 1)
			var big := i % 5 == 0
			draw_line(Vector2(x, 2), Vector2(x, 20 if big else 11), UITheme.ACCENT if i >= 31 else Color(UITheme.TEXT, 0.75 if big else 0.4), 2.5 if big else 1.5, true)

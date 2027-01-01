class_name LifeHUD
extends Control
## Informacion permanente: minimapa, hora, dinero, necesidades, objetivo, avisos y botones de accion.

const ICON := {"health": "ff6a6a", "hunger": "ffb05c", "thirst": "5fb6ff", "energy": "ffd23a", "hygiene": "8ff0d8", "sleep": "b69cff"}

var ui: LifeUI
var world: OpenWorld
var map: CityMap
var tach: Tachometer
var _clock: Label
var _money: Label
var _place: Label
var _goal: Label
var _goal2: Label
var _acts: VBoxContainer
var _btns: Array[Button] = []
var _need: Dictionary = {}
var _need_box: Control
var _toasts: VBoxContainer
var _top: HBoxContainer
var _car: HBoxContainer
var _fuel: Meter
var _fuel_l: Label
var _dist: Label
var _diag: Label
var _fps: Label
var _car_b: Dictionary = {}
var _t := 0.0
var _place_t := 0.0
var _stam: Meter
var danger: HeatHud


class Meter extends Control:
	var value := 1.0:
		set(v):
			if absf(v - value) > 0.002:
				value = v
				queue_redraw()
	var color := Color.WHITE
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * clampf(value, 0, 1), size.y)), color)


class NeedDot extends Control:
	var id := ""
	var v := 1.0
	var color := Color.WHITE
	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 21, Color(0.04, 0.05, 0.06, 0.6))
		draw_arc(c, 18, -PI * 0.5, -PI * 0.5 + TAU * v, 40, color if v > 0.25 else Color(1, 0.3, 0.25), 4.5, true)
		var w := Color(1, 1, 1, 0.95)
		match id:
			"health":
				draw_line(c - Vector2(7, 0), c + Vector2(7, 0), w, 4.0)
				draw_line(c - Vector2(0, 7), c + Vector2(0, 7), w, 4.0)
			"hunger":
				for k in [-4, 0, 4]:
					draw_line(c + Vector2(k, -8), c + Vector2(k, -2), w, 2.0)
				draw_line(c + Vector2(-4, -2), c + Vector2(4, -2), w, 2.0)
				draw_line(c, c + Vector2(0, 8), w, 3.0)
			"thirst": draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(5.5, 1), c + Vector2(4.5, 5.5), c + Vector2(0, 7.5), c + Vector2(-4.5, 5.5), c + Vector2(-5.5, 1)]), w)
			"energy": draw_colored_polygon(PackedVector2Array([c + Vector2(2, -9), c + Vector2(-5.5, 1.5), c + Vector2(-0.5, 1.5), c + Vector2(-2, 9), c + Vector2(5.5, -1.8), c + Vector2(0.5, -1.8)]), w)
			"hygiene":
				draw_arc(c + Vector2(-2, 2), 5, 0, TAU, 20, w, 2.0, true)
				draw_arc(c + Vector2(5, -4), 3, 0, TAU, 16, w, 2.0, true)
			"sleep":
				draw_polyline(PackedVector2Array([c + Vector2(-5, -6), c + Vector2(5, -6), c + Vector2(-5, 6), c + Vector2(5, 6)]), w, 2.5, true)


func setup(w: OpenWorld) -> void:
	world = w
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := UITheme.safe_margins(self)
	var frame := PanelContainer.new()
	frame.position = Vector2(m.x, m.y + 4)
	frame.size = Vector2(196, 150)
	frame.add_theme_stylebox_override("panel", UITheme.box(Color(0.04, 0.05, 0.06, 0.8), 8, 2, Color(1, 1, 1, 0.25), Vector2(2, 2)))
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and not ui.blocked():
			ui.open("map"))
	add_child(frame)
	map = CityMap.new()
	map.world = w
	map.scale_px = 0.62
	frame.add_child(map)
	_place = _shadow(UITheme.label("", 20))
	_place.position = Vector2(m.x + 2, m.y + 156)
	add_child(_place)
	_need_box = HBoxContainer.new()
	_need_box.position = Vector2(m.x - 2, m.y + 186)
	_need_box.add_theme_constant_override("separation", 3)
	add_child(_need_box)
	for k: String in ["health", "hunger", "thirst", "energy", "hygiene"]:
		var d := NeedDot.new()
		d.id = k
		d.color = Color(ICON[k])
		d.custom_minimum_size = Vector2(44, 44)
		_need_box.add_child(d)
		_need[k] = d
	_stam = Meter.new()
	_stam.color = Color(1, 1, 1, 0.9)
	_stam.position = Vector2(m.x + 2, m.y + 236)
	_stam.size = Vector2(212, 5)
	add_child(_stam)
	# Centro arriba: hora y objetivo
	var c := VBoxContainer.new()
	c.position = Vector2(m.x + 214, m.y + 2)
	c.add_theme_constant_override("separation", -4)
	add_child(c)
	_clock = _shadow(UITheme.label("", 32, UITheme.TEXT, true))
	_money = _shadow(UITheme.label("", 26, UITheme.GOOD, true))
	_goal = _shadow(UITheme.label("", 21, UITheme.TEXT))
	_goal2 = _shadow(UITheme.label("", 19, UITheme.MUTED))
	for l: Label in [_clock, _money, _goal, _goal2]:
		c.add_child(l)
	for l: Label in [_goal, _goal2]:      # tocar el objetivo abre el cuaderno
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and l.text != "": ui.open("cuaderno"))
	# Botones de arriba a la derecha
	_top = HBoxContainer.new()
	_top.add_theme_constant_override("separation", 6)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_top.offset_right = -m.z
	_top.offset_left = -m.z
	_top.offset_top = m.y + 6
	add_child(_top)
	for e: Array in [["camera", "Cámara", func() -> void: world.cam.next()], ["moves", "Gestos", func() -> void: ui.open("moves")], ["quest", "Misiones", func() -> void: ui.open("cuaderno")], ["bag", "Mochila", func() -> void: ui.open("inventory")], ["phone", "Teléfono", func() -> void: ui.open("phone")], ["menu", "Menú", func() -> void: ui.open("menu")]]:
		_top.add_child(HudIcon.make(e[0], e[1] + ("  " + {"camera": "V", "moves": "J", "quest": "K", "bag": "I", "phone": "P", "menu": "Esc"}[e[0]] if Pc.on else ""), e[2], 25.0))
	# Botones del vehiculo
	_car = HBoxContainer.new()
	_car.add_theme_constant_override("separation", 2)
	_car.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_car.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_car.offset_right = -m.z
	_car.offset_left = -m.z
	_car.offset_top = m.y + 84
	add_child(_car)
	for e: Array in [["phone", "Tel.", func() -> void: ui.open("phone")], ["engine", "Motor", func() -> void: world.fleet.toggle_engine()], ["lights", "Luces", func() -> void: world.fleet.toggle_lights()], ["l", "", func() -> void: world.fleet.set_turn(-1)], ["h", "", func() -> void: world.fleet.set_turn(2)], ["r", "", func() -> void: world.fleet.set_turn(1)], ["radio", "Radio", cambia_radio], ["horn", "Bocina", func() -> void: world.fleet.horn()]]:
		var b := HudIcon.make(e[0], e[1], e[2], 22.0)
		_car.add_child(b)
		_car_b[e[0]] = b
	tach = Tachometer.new()
	tach.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tach.offset_left = -130
	tach.offset_right = 130
	tach.offset_top = -218 - m.w
	tach.offset_bottom = -18 - m.w
	add_child(tach)
	_fuel = Meter.new()
	_fuel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_fuel.offset_left = -70
	_fuel.offset_right = 70
	_fuel.offset_top = -14 - m.w
	_fuel.offset_bottom = -7 - m.w
	_fuel.color = Color(ICON.energy)
	add_child(_fuel)
	_fuel_l = _shadow(UITheme.label("", 18, UITheme.MUTED))
	_fuel_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_fuel_l.offset_left = 78
	_fuel_l.offset_top = -24 - m.w
	add_child(_fuel_l)
	_acts = VBoxContainer.new()
	_acts.add_theme_constant_override("separation", 8)
	_acts.alignment = BoxContainer.ALIGNMENT_END
	_acts.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_acts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_acts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_acts)
	for i in 3:
		var b := UITheme.button("", func() -> void: world.use_prompt(i), i == 0)
		b.add_theme_font_size_override("font_size", 25 if i == 0 else 21)
		b.custom_minimum_size = Vector2(0, 60 if i == 0 else 48)
		b.visible = false
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		_btns.append(b)
		_acts.add_child(b)
		_acts.move_child(b, 0)
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toasts.offset_left = -230
	_toasts.offset_right = 230
	_toasts.offset_top = m.y + 128
	_toasts.add_theme_constant_override("separation", 6)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(_toasts)
	_diag = UITheme.label("", 16, Color(0.7, 1, 0.8))
	_diag.position = Vector2(m.x, m.y + 250)
	add_child(_diag)
	_fps = _shadow(UITheme.label("", 16, UITheme.MUTED))
	_fps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_fps.offset_left = m.x + 4
	_fps.offset_top = -28
	add_child(_fps)
	danger = HeatHud.new()
	danger.world = w
	add_child(danger)
	Life.notified.connect(toast)
	Life.money_changed.connect(_on_money)
	Life.missions.completed.connect(func(q: Dictionary) -> void: toast("Misión completa: " + q.name, "Recompensa %s" % Life.money(q.reward), "good"))


func _shadow(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_offset_x", 1)
	return l


func cambia_radio() -> void:
	if world.fleet.driving == null: return
	var a := AudioManager.radio.siguiente()
	toast(a[0], a[1], "info")


func set_mode(mode: String, busy: bool) -> void:
	var car := mode == "car"
	_top.visible = not car and not busy
	_car.visible = car and not busy
	tach.visible = car and not busy
	tach.vehicle = world.fleet.driving
	_fuel.visible = car and not busy
	_fuel_l.visible = car and not busy
	_acts.visible = not busy
	var m := UITheme.safe_margins(self)
	_acts.offset_right = -m.z - (360 if car else 150 if mode == "craft" else 290)
	_acts.offset_left = _acts.offset_right
	_acts.offset_bottom = -m.w - (150 if car else 40)
	_acts.offset_top = _acts.offset_bottom


func place_changed(now: String) -> void:
	_place_t = 0.0
	if now != "":
		_place.text = CityPlan.properties[now].name if CityPlan.properties.has(now) else CityPlan.venues[now].name


var _luego := []
func toast(t: String, sub := "", kind := "info") -> void:
	if not is_inside_tree():
		return
	if world and world.story and world.story.holds():      # en plena escena no se cruza ningun cartel: sale al terminar
		_luego.append([t, sub, kind])
		return
	var p := PanelContainer.new()
	var st := UITheme.box(Color(UITheme.INK, 0.93), 5, 0, UITheme.LINE, Vector2(18, 8))
	st.border_width_left = 4
	st.border_color = {"good": UITheme.GOOD, "bad": Color(1, 0.35, 0.3), "warn": Color(1, 0.75, 0.25), "msg": Color(0.4, 0.75, 1)}.get(kind, UITheme.TEXT)
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -3)
	p.add_child(v)
	v.add_child(UITheme.label(t, 22))
	if sub != "":
		var l := UITheme.label(sub, 18, UITheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 400
		v.add_child(l)
	_toasts.add_child(p)
	while _toasts.get_child_count() > 3:
		_toasts.get_child(0).free()
	if kind == "msg":
		AudioManager.ui("phone", -10.0)
	var tw := p.create_tween()
	tw.tween_interval(3.4 + sub.length() * 0.025)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


func pain(from: Vector3) -> void: danger.pain(from)


func _on_money(v: float, why: String) -> void:
	AudioManager.ui("cash", -12.0)
	if v > 0.0 and why not in ["Depósito"]:
		toast("+" + Life.money(v), why, "good")
	elif v < -0.0 and why != "Extracción":
		toast(Life.money(v), why)


func _process(dt: float) -> void:
	_toasts.visible = not (world.story and world.story.holds())      # los que ya estaban puestos cuando empieza la escena
	if not _luego.is_empty() and not (world.story and world.story.holds()):
		var cola := _luego.slice(-3)
		_luego = []
		for a: Array in cola:
			toast(a[0], a[1], a[2])
	if world == null or not world.ready_ok or not Life.active:
		return
	for i in _btns.size():
		var on := i < world.prompts.size()
		_btns[i].visible = on
		if not on:
			continue
		var tx: String = Pc.key(world.prompts[i].text, "EFY"[i])
		if _btns[i].text != tx:
			_btns[i].text = tx
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.2
	_clock.text = Life.time_text() + "  " + LifeUI.clima()
	_money.text = "Efectivo " + Life.money(Life.s.cash) + "    Banco " + Life.money(Life.s.bank)
	_need_box.visible = Life.needs.on()
	_stam.visible = Life.needs.on() and world.fleet.driving == null and Life.needs.v("stamina") < 99.0
	_stam.value = Life.needs.v("stamina") / 100.0
	for k: String in _need:
		var v := Life.needs.v(k) / 100.0
		if absf(v - _need[k].v) > 0.004:
			_need[k].v = v
			_need[k].queue_redraw()
	map.get_parent().visible = SaveSystem.setting("minimap")
	_goals()
	var v := world.fleet.driving
	if v:
		var c := world.fleet.rec()
		var sp := Life.garage.spec(c.model)
		_fuel.value = float(c.fuel) / float(sp.tank)
		_fuel.color = Color(ICON.energy) if _fuel.value > 0.15 else Color(1, 0.3, 0.25)
		_fuel_l.text = "%.0f %s" % [float(c.fuel), "kWh" if sp.fuel == "eléctrico" else "L"]
		_car_b.engine.modulate = Color.WHITE if world.fleet.engine_on else Color(1, 0.5, 0.45)
		_car_b.lights.modulate = Color(0.6, 0.85, 1) if v.visual.headlights_on else Color.WHITE
		_car_b.radio.modulate = Color.WHITE if Radio.puesta() > 0 else Color(1, 1, 1, 0.5)
		for e: Array in [["l", -1], ["h", 2], ["r", 1]]:
			_car_b[e[0]].modulate = Color(1, 0.8, 0.2) if world.fleet.turn == e[1] else Color.WHITE
	_place_t -= 0.2
	if _place_t <= 0.0 and world.insides.at == "":
		_place_t = 1.0
		var p := world.focus()
		_place.text = CityPlan.street_name(p) if world.in_tokyo() else CityPlan.district_at(p) if CityPlan.in_city(p) or ViaPlan.side(p) and (ViaPlan.on(p) or ViaPlan.on_isle(p)) else ("Costa" if p.z > 400 else "Sierras")
	_fps.visible = SaveSystem.setting("show_fps")
	if _fps.visible:
		_fps.text = GraphicsSettings.report()
	_diag.visible = SaveSystem.setting("diag")
	if _diag.visible:
		_diag.text = "%d FPS  %.1f ms\n%d dibujos  %dk triángulos\n%.0f MB video  %.0f MB memoria\nautos %d  gente %d  nodos %d\nescala %.2f  sector %s" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, world.traffic.list.size(), world.crowd.folk.size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), get_viewport().scaling_3d_scale, CityPlan.block_at(world.focus())]


func _goals() -> void:
	var wait := world.net.share.waiting()
	if wait != "":
		_goal.text = "A dormir"
		_goal2.text = wait
		return
	var far := ""
	if not world.target.is_empty():
		var d := StreetGraph.length(world.route) if world.route.size() > 1 else world.focus().distance_to(world.target.pos)
		far = "%.1f km" % (d / 1000.0) if d >= 1000.0 else "%d m" % int(d)
	if world.jobs.active():
		_goal.text = world.jobs.text()
		var l := world.jobs.time_left()
		_goal2.text = far + ("   ·   %d:%02d" % [int(l) / 60, int(l) % 60] if l >= 0.0 else "")
		return
	if world.road.on:
		_goal.text = world.road.text()
		_goal2.text = far + "   ·   " + RoadRace.stamp(world.road.clock)
		return
	if world.story.on and (world.target.is_empty() or world.target.kind != "user"):
		_goal.text = world.story.text()
		var dt := world.story.detail()
		_goal2.text = far + ("   ·   " if far != "" and dt != "" else "") + dt
		return
	if not world.target.is_empty() and world.target.kind == "user":
		_goal.text = "Destino: " + world.target.name
		_goal2.text = far
		return
	var q := Life.missions.tracked()
	_goal.text = q.text if not q.is_empty() else ""
	_goal2.text = (("%d/%d   " % [Life.missions.count(q), int(q.count)] if int(q.count) > 1 else "") + ((world.target.name + " · " + far) if not world.target.is_empty() else "")) if not q.is_empty() else ""

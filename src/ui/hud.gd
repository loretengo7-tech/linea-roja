class_name HUD
extends Control
## Informacion de carrera. Tacometro como pieza central: el arco se enciende hasta la zona roja del motor de cada auto.

var manager: RaceManager
var vehicle: Vehicle
var map: TrackMap
var _tach: Tachometer
var _pos: Label
var _pos_of: Label
var _lap: Label
var _time: Label
var _best: Label
var _msg: Label
var _sub: Label
var _count: Label
var _lights: StartLights
var _gap: Label
var _fps: Label
var _msg_t := 0.0
var _wrong := false


func setup(m: RaceManager, v: Vehicle, t: TrackData) -> void:
	manager = m
	vehicle = v
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := UITheme.safe_margins(self)
	var race := m.entrants.size() > 1
	# Izquierda: posicion y vuelta
	var left := HBoxContainer.new()
	left.position = Vector2(sm.x + 4, sm.y)
	left.add_theme_constant_override("separation", 26)
	add_child(left)
	if race and m.mode != "free":
		var pb := HBoxContainer.new()
		pb.add_theme_constant_override("separation", 3)
		_pos = _shadow(UITheme.label("1", 82, UITheme.TEXT, true))
		_pos_of = _shadow(UITheme.label("/6", 34, UITheme.MUTED, true))
		_pos_of.size_flags_vertical = Control.SIZE_SHRINK_END
		_pos.custom_minimum_size.x = 42
		pb.add_child(_pos)
		pb.add_child(_pos_of)
		left.add_child(pb)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", -5)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lap = _shadow(UITheme.label("", 27, UITheme.TEXT))
	_lap.add_theme_font_override("font", UITheme.font("cond"))
	_time = _shadow(UITheme.label("0:00.000", 34, UITheme.TEXT, true))
	_best = _shadow(UITheme.label("", 21, UITheme.MUTED))
	_best.add_theme_font_override("font", UITheme.font("cond"))
	info.add_child(_lap)
	info.add_child(_time)
	info.add_child(_best)
	left.add_child(info)
	_gap = _shadow(UITheme.label("", 21, UITheme.TEXT))
	_gap.add_theme_font_override("font", UITheme.font("cond"))
	_gap.position = Vector2(sm.x + 6, sm.y + 112)
	add_child(_gap)
	# Minimapa a la derecha, debajo de los botones chicos
	map = TrackMap.new()
	map.setup(t, Color(UITheme.TEXT, 0.88), 4.0)
	map.custom_minimum_size = Vector2(170, 170)
	map.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	map.offset_left = -sm.z - 205
	map.offset_right = -sm.z - 10
	map.offset_top = sm.y + 84
	map.offset_bottom = sm.y + 250
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in m.entrants:
		map.cars.append(e.vehicle)
	map.player = v
	add_child(map)
	# Centro abajo: tacometro
	_tach = Tachometer.new()
	_tach.vehicle = v
	_tach.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_tach.offset_left = -126
	_tach.offset_right = 126
	_tach.offset_top = -228
	_tach.offset_bottom = -maxf(sm.w - 8.0, 0.0)
	_tach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tach)
	# Mensajes
	var mb := VBoxContainer.new()
	mb.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	mb.offset_left = -400
	mb.offset_right = 400
	mb.offset_top = 128
	mb.add_theme_constant_override("separation", -4)
	mb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_msg = _shadow(UITheme.label("", 44, UITheme.TEXT, true))
	_sub = _shadow(UITheme.label("", 25, UITheme.TEXT))
	for l: Label in [_msg, _sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mb.add_child(l)
	add_child(mb)
	_lights = StartLights.new()
	_lights.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_lights.offset_left = -170
	_lights.offset_right = 170
	_lights.offset_top = 46
	_lights.offset_bottom = 126
	_lights.visible = false
	add_child(_lights)
	_fps = _shadow(UITheme.label("", 16, UITheme.MUTED))
	_fps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_fps.offset_left = sm.x + 4
	_fps.offset_top = -28
	add_child(_fps)
	m.countdown.connect(_on_count)
	m.lap_done.connect(_on_lap)
	m.checkpoint_missed.connect(func(e: Entrant) -> void:
		if e.is_player:
			message("Checkpoint perdido", "+%d s" % int(RaceManager.PENALTY) if m.has_lap_limit() else "Vuelta sin validar", 2.2, UITheme.ACCENT))
	m.checkpoint.connect(func(e: Entrant, _k: int, _s: float) -> void:
		if e.is_player:
			AudioManager.ui("checkpoint", -15.0))
	m.wrong_way.connect(func(on: bool) -> void:
		_wrong = on
		if on:
			message("Vas en contramano", "", 0.0, UITheme.ACCENT)
		else:
			_msg_t = 0.01)


func _shadow(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 5)
	return l


## `hold` = 0 lo deja fijo hasta el proximo mensaje.
func message(title: String, sub := "", hold := 2.0, color := UITheme.TEXT) -> void:
	_msg.text = title
	_msg.add_theme_color_override("font_color", color)
	_sub.text = sub
	_msg.modulate.a = 1.0
	_sub.modulate.a = 1.0
	_msg_t = hold


func _on_count(n: int) -> void:
	_lights.visible = true
	_lights.lit = 3 - n + 1 if n > 0 else 0
	_lights.go = n == 0
	_lights.queue_redraw()
	AudioManager.ui("beep_low" if n > 0 else "beep_high", -6.0)
	Haptics.pulse(20 if n > 0 else 60, 0.5 if n > 0 else 1.0)
	if n == 0:
		create_tween().tween_callback(func() -> void: _lights.visible = false).set_delay(1.1)


func _on_lap(e: Entrant, t: float, valid: bool, rec: bool) -> void:
	if not e.is_player:
		return
	var last := manager.has_lap_limit() and e.lap == manager.laps - 1
	var sub := "Récord del circuito" if rec else ("" if valid else "Fuera de los límites: no cuenta como récord")
	if last and sub == "":
		sub = "Última vuelta"
	message(Game.format_time(t), sub, 3.0, UITheme.GOOD if rec else UITheme.TEXT)


func _process(dt: float) -> void:
	if manager == null:
		return
	var p := manager.player
	if _pos:
		_pos.text = str(p.position)
		_pos_of.text = "/%d" % manager.entrants.size()
	if manager.has_lap_limit():
		_lap.text = "Vuelta %d de %d" % [clampi(p.lap, 1, manager.laps), manager.laps]
	else:
		_lap.text = "Vuelta %d" % maxi(p.lap, 1) if manager.entrants.size() == 1 else "Vuelta %d, posición %d" % [maxi(p.lap, 1), p.position]
	var running := manager.state >= RaceManager.State.RACING
	_time.text = Game.format_time(maxf(manager.clock - p.lap_start, 0.001)) if running else "0:00.000"
	var rec := SaveSystem.best_lap(manager.track.id)
	_best.text = "Mejor %s" % Game.format_time(p.best_lap) if p.best_lap > 0.0 else ("Récord %s" % Game.format_time(rec) if rec > 0.0 else "")
	if p.penalty > 0.0:
		_best.text += ("  " if _best.text != "" else "") + "Sanción +%d s" % int(p.penalty)
	_update_gap(p)
	map.queue_redraw()
	if _msg_t > 0.0:
		_msg_t -= dt
		var a := clampf(_msg_t * 3.0, 0.0, 1.0)
		_msg.modulate.a = a
		_sub.modulate.a = a
	_fps.visible = SaveSystem.setting("show_fps")
	if _fps.visible:
		_fps.text = "%d FPS   3D %d %%" % [Engine.get_frames_per_second(), int(GraphicsSettings.scale * 100)]


func _update_gap(p: Entrant) -> void:
	if manager.entrants.size() < 2 or manager.state != RaceManager.State.RACING:
		_gap.text = ""
		return
	var r := manager.ranking()
	var i := r.find(p)
	var t := ""
	if i > 0 and not r[i - 1].finished:
		t = "−%.1f s  %s" % [manager.gap_seconds(p, r[i - 1]), r[i - 1].name]
	if i < r.size() - 1:
		t += ("\n" if t != "" else "") + "+%.1f s  %s" % [manager.gap_seconds(p, r[i + 1]), r[i + 1].name]
	_gap.text = t


class StartLights extends Control:
	var lit := 0
	var go := false

	func _draw() -> void:
		draw_style_box(UITheme.box(Color(0.03, 0.03, 0.035, 0.85), 10), Rect2(Vector2.ZERO, size))
		for i in 3:
			var c := Vector2(size.x * (0.5 + (i - 1) * 0.29), size.y * 0.5)
			var on := go or i < lit
			var col := UITheme.GOOD if go else UITheme.ACCENT
			draw_circle(c, 25.0, Color(0.10, 0.10, 0.11) if not on else col, true, -1, true)
			if on:
				draw_circle(c, 34.0, Color(col, 0.18), true, -1, true)

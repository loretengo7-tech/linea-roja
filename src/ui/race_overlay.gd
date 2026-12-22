class_name RaceOverlay
extends CanvasLayer
## Pausa y resultados.

var race: Node3D
var _root: Control
var _table: VBoxContainer
var _t := 0.0


func _init() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(r: Node3D) -> void:
	race = r


func hide_all() -> void:
	if _root:
		_root.queue_free()
		_root = null
		_table = null


func _frame(dim: float) -> void:
	hide_all()
	_root = Control.new()
	_root.theme = UITheme.get_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(UITheme.INK, dim)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.18)


func show_pause() -> void:
	get_tree().paused = true
	race.controls.release_all()
	race.controls.visible = false
	_frame(0.72)
	var m := UITheme.safe_margins(_root)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	v.offset_left = m.x + 60
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.custom_minimum_size.x = 340
	v.add_child(UITheme.label("Pausa", 68, UITheme.TEXT, true))
	v.add_child(UITheme.button("Seguir", resume, true))
	if race.life.is_empty():
		v.add_child(UITheme.button("Reiniciar", func() -> void:
			resume()
			race.restart()))
	v.add_child(UITheme.button("Ajustes", _settings))
	v.add_child(UITheme.button("Volver al menú" if race.life.is_empty() else "Abandonar la carrera", _leave))
	_root.add_child(v)


func resume() -> void:
	hide_all()
	get_tree().paused = false
	GraphicsSettings.settle()
	race.controls.visible = race.manager.state in [RaceManager.State.COUNTDOWN, RaceManager.State.RACING]


func _settings() -> void:
	_frame(0.86)
	var p := SettingsPanel.new()
	_root.add_child(p)
	p.build(show_pause)


func _leave() -> void:
	hide_all()
	get_tree().paused = false
	if race.life.is_empty():
		Game.go_menu()
	else:
		race.settle_life(0)
		Game.change_scene("res://scenes/open_world.tscn")


func show_results() -> void:
	_frame(0.60)
	var m := UITheme.safe_margins(_root)
	var mgr: RaceManager = race.manager
	var p := mgr.player
	var solo := mgr.entrants.size() == 1
	var left := VBoxContainer.new()
	left.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	left.offset_left = m.x + 60
	left.grow_vertical = Control.GROW_DIRECTION_BOTH
	left.custom_minimum_size.x = 360
	var title := "Ganaste" if p.position == 1 else ("Podio" if p.position <= 3 else "Terminaste %d.º" % p.position)
	var lr: Dictionary = race.life_result
	if not lr.is_empty():
		title = "Ganaste" if lr.place == 1 else "Podio" if lr.place <= 3 else "Sin premio"
	elif solo:
		title = Game.format_time(p.best_lap) if p.best_lap > 0.0 else "Sin vuelta válida"
	left.add_child(UITheme.label(title, 78, UITheme.ACCENT if p.position == 1 and not solo else UITheme.TEXT, true))
	var info: String = TrackRegistry.info(race.cfg.track).name
	left.add_child(UITheme.label("%s, %d vueltas" % [info, mgr.laps] if not solo else "Mejor vuelta en %s" % info, 24, UITheme.MUTED))
	if p.missed > 0:
		left.add_child(UITheme.label("%d checkpoint%s perdido%s: +%d s" % [p.missed, "" if p.missed == 1 else "s", "" if p.missed == 1 else "s", int(p.penalty)], 21, UITheme.ACCENT))
	if not lr.is_empty():
		var extra := ""
		if Life.data.races[race.life.id].type == "drift":
			extra = "  ·  %d puntos de derrape" % int(race._drift_total)
		left.add_child(UITheme.label(("Premio " + Life.money(lr.prize) if lr.prize > 0.0 else "Esta vez no hubo premio") + extra, 30, UITheme.GOOD if lr.prize > 0.0 else UITheme.MUTED, true))
	var sp := Control.new()
	sp.custom_minimum_size.y = 12
	left.add_child(sp)
	if race.life.is_empty():
		left.add_child(UITheme.button("Correr de nuevo", func() -> void:
			hide_all()
			race.restart(), true))
	else:
		left.add_child(UITheme.button("Volver a la ciudad", _leave, true))
	left.add_child(UITheme.button("Ver repetición", race.start_replay))
	if race.life.is_empty():
		left.add_child(UITheme.button("Volver al menú", _leave))
	_root.add_child(left)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.offset_right = -m.z - 40
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size.x = 740
	_table = VBoxContainer.new()
	_table.add_theme_constant_override("separation", 4)
	panel.add_child(_table)
	_root.add_child(panel)
	_fill()


func _process(dt: float) -> void:
	_t += dt
	if _table and _t > 0.5:   # Los rivales que faltan siguen corriendo: la tabla se completa sola
		_t = 0.0
		_fill()


func _row(cells: Array, color: Color, strong := false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 50
	var widths := [46, 190, 210, 112, 126]
	for i in cells.size():
		var l := UITheme.label(str(cells[i]), 25 if i != 0 else 32, color, i == 0)
		if i > 0:
			l.add_theme_font_override("font", UITheme.font("cond"))
		l.custom_minimum_size.x = widths[i]
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.clip_text = true
		if i >= 3:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l)
	if strong:
		h.modulate = Color(1, 1, 1)
	return h


func _fill() -> void:
	for c in _table.get_children():
		c.queue_free()
	var mgr: RaceManager = race.manager
	if mgr.entrants.size() == 1:
		var p := mgr.player
		_table.add_child(_row(["", "Vuelta", "", "", "Tiempo"], UITheme.MUTED))
		for i in p.lap_times.size():
			var best := is_equal_approx(p.lap_times[i], p.best_lap)
			_table.add_child(_row([i + 1, "Mejor vuelta" if best else "", "", "", Game.format_time(p.lap_times[i])], UITheme.ACCENT if best else UITheme.TEXT))
		return
	_table.add_child(_row(["", "Piloto", "Auto", "Mejor", "Total"], UITheme.MUTED))
	var order := mgr.ranking()
	var lead := order[0].total_time
	for i in order.size():
		var e := order[i]
		var total := "En pista"
		if e.finished:
			total = Game.format_time(e.total_time) if i == 0 else "+%.3f" % (e.total_time - lead)
		_table.add_child(_row([i + 1, e.name, e.vehicle.config.display_name, Game.format_time(e.best_lap), total], UITheme.ACCENT if e.is_player else UITheme.TEXT, e.is_player))

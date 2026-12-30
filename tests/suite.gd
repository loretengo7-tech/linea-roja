extends Node
## Pruebas funcionales sin pantalla: godot --headless --path . --fixed-fps 60 res://tests/suite.tscn -- <caso>
## Casos: menu, touch, rules, save, flow, trial, free, physics

var fails := 0
var checks := 0
var race: Node3D


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("  %s %s" % ["ok   " if cond else "FALLA", what])


func _ready() -> void:
	var c := OS.get_cmdline_user_args()[0]
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveSystem.path = "user://suite_%s.json" % c
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSystem.path))
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	SaveSystem.data.settings.dynamic_resolution = false
	print("== ", c)
	await get_tree().process_frame
	await call("_test_" + c)
	print("RESULTADO %s: %d comprobaciones, %d fallas" % [c, checks, fails])
	get_tree().quit(1 if fails else 0)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func open_race(cfg: Dictionary) -> void:
	Game.race_config.merge({"mode": "race", "track": "pro_raceway", "time": "day", "weather": "clear", "car": "laferrari", "laps": 1, "rivals": 1, "difficulty": 1}, true)
	Game.race_config.merge(cfg, true)
	race = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(race)
	if not race.is_ready_to_show:
		await race.ready_to_show


func start_now() -> void:
	race._intro = 0.01
	await frames(4)
	race.manager._count = 2.84
	await frames(6)


func autopilot(level := 1) -> AIDriver:
	race.input.enabled = false
	var a := AIDriver.new()
	race.player.add_child(a)
	a.setup(race.player, race.track.data, level, 0)
	a.rivals = race.cars
	return a


func buttons(root: Node) -> Array:
	return root.find_children("*", "BaseButton", true, false).filter(func(b: BaseButton) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion())


func find_button(root: Node, text: String) -> BaseButton:
	for b in buttons(root):
		if b is Button and b.text == text:
			return b
	return null


## Toque real a traves del sistema de entrada, en coordenadas de ventana.
func touch(p: Vector2, down: bool, idx := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = get_viewport().get_final_transform() * p
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _test_menu() -> void:
	var m: Node3D = (load("res://scenes/menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(m)
	await frames(5)
	var s: MenuScreens = m.screens
	var labels := buttons(s).map(func(b: Button) -> String: return b.text)
	var vida := "Partidas" if "Partidas" in labels else "Empezar"
	for t in [vida, "Ajustes", "Estadísticas"]:
		ok(t in labels, "menu principal tiene '%s'" % t)
	ok(not "Garaje" in labels and not "Carrera rápida" in labels, "el menu ya no ofrece carreras")
	for pair in [[vida, "life"], ["Ajustes", "settings"], ["Estadísticas", "stats"]]:
		s.open("main")
		await frames(2)
		find_button(s, pair[0]).pressed.emit()
		await frames(2)
		ok(s.current == pair[1], "'%s' abre %s" % pair)
	# Todos los circuitos, momentos, climas, rivales, vueltas
	Game.race_config.mode = "race"
	s.open("race")
	await frames(2)
	for id in TrackRegistry.ids():
		find_button(s, TrackRegistry.info(id).name).pressed.emit()
		await frames(2)
		ok(Game.race_config.track == id, "elegir circuito " + id)
	for t in [["Noche", "time", "night"], ["Lluvia", "weather", "rain"], ["Niebla", "weather", "fog"], ["3", "rivals", 3], ["Difícil", "difficulty", 2], ["Contrarreloj", "mode", "time_trial"], ["Libre", "mode", "free"], ["Contra IA", "mode", "race"], ["5", "", 0]]:
		var b := find_button(s, t[0])
		ok(b != null, "existe opcion '%s'" % t[0])
		if b:
			b.pressed.emit()
			await frames(2)
			if t[1] != "":
				ok(str(Game.race_config[t[1]]) == str(t[2]), "'%s' cambia %s" % [t[0], t[1]])
	# Garaje: recorre los autos y toca cada muestra de color
	s.open("garage")
	await frames(3)
	find_button(s, "Siguiente").pressed.emit()
	await frames(3)
	var pick := find_button(s, "Elegir este auto")
	ok(pick != null, "otro auto ofrece 'Elegir este auto'")
	pick.pressed.emit()
	await frames(3)
	ok(Game.race_config.car == m.stage.car_id, "elegir auto")
	var seen := {}
	for i in VehicleRegistry.ids().size():
		seen[m.stage.car_id] = true
		find_button(s, "Siguiente").pressed.emit()
		await frames(3)
	ok(seen.size() == VehicleRegistry.ids().size() and seen.size() >= 5, "el garaje recorre %d autos" % seen.size())
	var before: String = JSON.stringify(SaveSystem.car_custom(m.stage.car_id))
	var sw := s.find_children("*", "Swatch", true, false)
	ok(sw.size() >= 12, "%d muestras de color" % sw.size())
	for b in sw:
		b.picked.emit()
	for sl: HSlider in s.find_children("*", "HSlider", true, false):
		sl.value = lerpf(sl.min_value, sl.max_value, 0.33)
		sl.drag_ended.emit(true)
	await frames(3)
	ok(JSON.stringify(SaveSystem.car_custom(m.stage.car_id)) != before, "personalizar guarda color, metalizado, brillo y llantas")
	print("     ", SaveSystem.car_custom(m.stage.car_id))
	# Ajustes: aprieta todo en cada pestaña
	s.open("settings")
	await frames(3)
	var snapshot := JSON.stringify(SaveSystem.data.settings)
	var pressed := 0
	for tab: String in SettingsPanel.TABS:
		var tb := find_button(s, tab)
		ok(tb != null, "pestaña " + tab)
		tb.pressed.emit()
		await frames(2)
		for k in buttons(s).size():
			var bs := buttons(s)
			if k >= bs.size():
				break
			var b: BaseButton = bs[k]
			if b is Button and (b as Button).text in SettingsPanel.TABS + ["Listo", "Borrar datos", "Crearla en GitHub"]:
				continue
			if b.toggle_mode:
				b.button_pressed = not b.button_pressed
			b.pressed.emit()
			pressed += 1
			await frames(1)
		for sl: Range in s.find_children("*", "HSlider", true, false):
			sl.value = lerpf(sl.min_value, sl.max_value, 0.4)
	ok(pressed >= 15, "%d controles de ajustes accionados sin error" % pressed)
	ok(JSON.stringify(SaveSystem.data.settings) != snapshot, "los ajustes quedan guardados")
	find_button(s, "Listo").pressed.emit()
	await frames(2)
	ok(s.current == "main", "'Listo' vuelve al menu")
	m.queue_free()


func _test_touch() -> void:
	await open_race({})
	await start_now()
	var tc: TouchControls = race.controls
	ok(tc.visible, "controles visibles en carrera")
	var c := func(n: String) -> Vector2: return tc._zones[n].c
	touch(c.call("throttle"), true, 0)
	await frames(3)
	ok(race.player.throttle > 0.9, "acelerador")
	touch(c.call("right"), true, 1)
	await frames(40)
	ok(race.player.throttle > 0.9 and race.player.steer > 0.5, "multitouch: acelera y dobla a la derecha a la vez")
	touch(c.call("right"), false, 1)
	touch(c.call("left"), true, 1)
	await frames(40)
	ok(race.player.steer < -0.5, "izquierda")
	touch(c.call("left"), false, 1)
	touch(c.call("nitro"), true, 2)
	await frames(90)
	ok(race.player.nitro_active and race.player.nitro < 0.95, "nitro se consume (%.2f)" % race.player.nitro)
	touch(c.call("nitro"), false, 2)
	var v0: float = race.player.speed
	ok(v0 > 8.0, "el auto avanza (%.0f km/h)" % race.player.kmh())
	touch(c.call("throttle"), false, 0)
	touch(c.call("brake"), true, 3)
	await frames(60)
	ok(race.player.speed < v0 - 5.0, "freno")
	touch(c.call("brake"), false, 3)
	touch(c.call("handbrake"), true, 4)
	await frames(3)
	ok(race.player.handbrake, "freno de mano")
	touch(c.call("handbrake"), false, 4)
	await frames(3)
	ok(race.player.throttle == 0.0 and race.player.brake == 0.0 and not race.player.handbrake, "al soltar todo queda en cero")
	var modes := {}
	for i in 5:
		modes[race.camera.mode] = true
		touch(c.call("camera"), true, 5)
		touch(c.call("camera"), false, 5)
		await frames(3)
	ok(modes.size() == 5, "el boton recorre %d camaras" % modes.size())
	touch(c.call("reset"), true, 5)
	touch(c.call("reset"), false, 5)
	await frames(3)
	ok(absf(race.player.track_coord.y) < 8.0, "reposicionar")
	for st in ["wheel", "tilt", "buttons"]:
		SaveSystem.set_setting("steering", st)
		await frames(2)
		ok(tc._zones.has("wheel") == (st == "wheel") and tc._zones.has("left") == (st == "buttons"), "esquema de direccion: " + st)
	SaveSystem.set_setting("steering", "wheel")
	await frames(2)
	var w: Vector2 = c.call("wheel")
	touch(w, true, 0)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = get_viewport().get_final_transform() * (w + Vector2(110, 0))
	Input.parse_input_event(d)
	Input.flush_buffered_events()
	await frames(20)
	ok(race.player.steer > 0.5, "volante virtual (%.2f)" % race.player.steer)
	touch(w, false, 0)
	await frames(30)
	# El volante gira con el dedo desde donde se lo agarre: tomarlo de un costado o de arriba no pega un volantazo
	var rad: float = tc._zones.wheel.r
	for g: Array in [["de arriba", Vector2(0, -0.8), Vector2(0.55, -0.55)], ["del costado derecho", Vector2(0.8, 0), Vector2(0.5, 0.6)], ["de abajo", Vector2(0, 0.8), Vector2(-0.6, 0.5)], ["del costado izquierdo", Vector2(-0.8, 0), Vector2(-0.5, -0.6)]]:
		touch(w + g[1] * rad, true, 0)
		await frames(6)
		ok(absf(race.player.steer) < 0.08, "agarrar el volante %s no dobla solo (%.2f)" % [g[0], race.player.steer])
		for q in 6:
			var e := InputEventScreenDrag.new()
			e.index = 0
			e.position = get_viewport().get_final_transform() * (w + (g[1] as Vector2).slerp(g[2], (q + 1) / 6.0) * rad)
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			await frames(2)
		await frames(14)
		ok(race.player.steer > 0.12, "girarlo %s en el sentido del reloj dobla a la derecha (%.2f)" % [g[0], race.player.steer])
		touch(w + g[2] * rad, false, 0)
		await frames(40)
		ok(absf(race.player.steer) < 0.08, "al soltarlo vuelve al centro")
	# Ningun control tapa a otro ni queda fuera de la pantalla en tamaños reales de iPhone
	for st in ["buttons", "wheel", "tilt"]:
		SaveSystem.set_setting("steering", st)
		for sz: Vector2 in [Vector2(1558, 720), Vector2(1280, 720), Vector2(1565, 720), Vector2(960, 720)]:
			tc.set_anchors_preset(Control.PRESET_TOP_LEFT)
			tc.size = sz
			tc._layout()
			var good := true
			var ks := tc._zones.keys()
			for i in ks.size():
				var a: Dictionary = tc._zones[ks[i]]
				good = good and Rect2(Vector2.ZERO, sz).encloses(Rect2(a.c - Vector2.ONE * a.r, Vector2.ONE * a.r * 2.0))
				for j in range(i + 1, ks.size()):
					var b: Dictionary = tc._zones[ks[j]]
					good = good and (a.c as Vector2).distance_to(b.c) > a.r + b.r - 1.0
			ok(good, "controles '%s' sin encimarse en %dx%d" % [st, sz.x, sz.y])
	tc.pause_pressed.emit()
	await frames(2)
	ok(get_tree().paused, "pausa")
	find_button(race.overlay, "Seguir").pressed.emit()
	await frames(2)
	ok(not get_tree().paused, "seguir")


func _test_rules() -> void:
	await open_race({"laps": 2, "rivals": 0, "mode": "time_trial"})
	var mgr: RaceManager = race.manager
	var t: TrackData = race.track.data
	ok(mgr.state != RaceManager.State.RACING, "espera la cuenta regresiva")
	race._intro = 0.01
	var counts: Array = []
	mgr.countdown.connect(func(n: int) -> void: counts.append(n))
	race.input.enabled = false
	race.player.throttle = 1.0
	var p0: Vector3 = race.player.global_position
	for i in 160:
		await get_tree().physics_frame
	ok(race.player.global_position.distance_to(p0) < 0.6, "nadie se mueve antes del verde")
	for i in 60:
		await get_tree().physics_frame
	ok(counts == [3, 2, 1, 0], "cuenta regresiva %s" % [counts])
	race.player.throttle = 0.0
	ok(t.checkpoints.size() >= 8, "%d checkpoints" % t.checkpoints.size())
	var n := t.checkpoints.size()
	# Cruza bien los primeros dos, saltea el tercero por afuera
	var e := mgr.player
	race.player.frozen = true
	var put := func(s: float, lat: float) -> void:
		race.player.place_on_track(fposmod(s, t.length), lat)
	var walk := func(a: float, b: float, lat: float) -> void:
		var s := a
		while s < b:
			s += 6.0
			put.call(s, lat)
			await get_tree().physics_frame
			await get_tree().physics_frame
	await walk.call(-8.0, t.checkpoints[2] + 8.0, 0.0)
	ok(e.missed == 0 and e.lap == 1 and e.next_gate == 3, "checkpoints por la pista: sin sancion (vuelta %d, puerta %d)" % [e.lap, e.next_gate])
	var g: float = t.checkpoints[3]
	await walk.call(t.checkpoints[2] + 10.0, g + 8.0, t.half_width[0] + 9.0)
	ok(e.missed == 1 and is_equal_approx(e.penalty, 3.0) and not e.lap_valid, "checkpoint salteado: +3 s y vuelta invalida")
	# Atajo: aparecer mucho mas adelante
	put.call(t.checkpoints[7] + 20.0, 0.0)
	await frames(3)
	ok(e.missed >= 4, "atajo grande: %d checkpoints perdidos" % e.missed)
	var pen := e.penalty
	await walk.call(t.checkpoints[7] + 20.0, t.length + 10.0, 0.0)
	ok(e.lap == 2, "completa la vuelta 1")
	ok(e.lap_times.size() == 1 and e.best_lap == 0.0, "vuelta con sancion no cuenta como mejor")
	await walk.call(10.0, t.length + 10.0, 0.0)
	ok(e.finished and mgr.state == RaceManager.State.FINISHED, "termina a las 2 vueltas")
	ok(e.best_lap > 0.0 and SaveSystem.best_lap(t.id) > 0.0, "vuelta limpia: mejor vuelta y record guardado")
	ok(is_equal_approx(e.total_time, mgr.clock + pen) or e.total_time > e.lap_times[0] + e.lap_times[1], "el total incluye la sancion")
	# Contramano
	race.restart()
	await start_now()
	race.player.frozen = false
	var ww := [false]
	mgr.wrong_way.connect(func(on: bool) -> void: ww[0] = ww[0] or on)
	put.call(300.0, 0.0)
	race.player.rotate_object_local(Vector3.UP, PI)
	race.player.linear_velocity = -race.player.global_basis.z * 15.0
	race.player.throttle = 1.0
	for i in 100:
		await get_tree().physics_frame
	ok(ww[0], "detecta contramano")


func _test_save() -> void:
	SaveSystem.set_setting("sensitivity", 1.35)
	SaveSystem.set_setting("quality", 1)
	SaveSystem.set_car_custom("bmw_m4", {"paint": "ff0000ff", "metallic": 0.4})
	SaveSystem.submit_best_lap("tokyo_night", "bmw_m4", 91.5)
	ok(not SaveSystem.submit_best_lap("tokyo_night", "bmw_m4", 95.0), "un tiempo peor no pisa el record")
	Game.select_car("bmw_m4")
	SaveSystem.save_now()
	SaveSystem.data = {}
	SaveSystem.load_all()
	ok(is_equal_approx(SaveSystem.setting("sensitivity"), 1.35) and int(SaveSystem.setting("quality")) == 1, "ajustes sobreviven al reinicio")
	ok(SaveSystem.car_custom("bmw_m4").paint == "ff0000ff", "pintura sobrevive")
	ok(is_equal_approx(SaveSystem.best_lap("tokyo_night"), 91.5), "record sobrevive")
	ok(SaveSystem.data.garage.selected == "bmw_m4", "auto elegido sobrevive")
	var f := FileAccess.open(SaveSystem.path, FileAccess.WRITE)
	f.store_string("{roto")
	f.close()
	SaveSystem.load_all()
	ok(SaveSystem.setting("fps") == 60, "archivo dañado: arranca con valores por defecto")
	f = FileAccess.open(SaveSystem.path, FileAccess.WRITE)
	f.store_string('{"settings":{"fps":30}}')
	f.close()
	SaveSystem.load_all()
	ok(int(SaveSystem.setting("fps")) == 30 and SaveSystem.setting("haptics") == true, "guardado viejo: completa claves nuevas")


## Carrera entera, resultados, repeticion, reinicio y pausa.
func _test_flow() -> void:
	await open_race({"track": "coastal_highway", "rivals": 3})
	await start_now()
	var a := autopilot()
	var t := 0.0
	while not race._results_shown and t < 200.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok(race._results_shown, "la carrera termina y muestra resultados (%.0f s)" % t)
	var p: Entrant = race.manager.player
	ok(p.position >= 1 and p.position <= 4 and p.total_time > 40.0, "clasificacion: %d.º en %s" % [p.position, Game.format_time(p.total_time)])
	ok(int(SaveSystem.data.stats.races) == 1, "estadisticas actualizadas")
	for b in ["Correr de nuevo", "Ver repetición", "Volver al menú"]:
		ok(find_button(race.overlay, b) != null, "resultados tiene '%s'" % b)
	find_button(race.overlay, "Ver repetición").pressed.emit()
	await frames(30)
	ok(race.replay != null and race.replay.length > 30.0, "repeticion de %.0f s" % (race.replay.length if race.replay else 0.0))
	var x0: Vector3 = race.player.global_position
	await frames(60)
	ok(race.player.global_position.distance_to(x0) > 0.5 or race.replay.time < 6.0, "la repeticion mueve los autos")
	for i in 6:
		race.replay._next_shot()
		await frames(8)
		ok(race.replay.cam.global_position.is_finite() and race.replay.cam.global_position.distance_to(race.player.global_position) < 250.0, "toma %d" % (i + 1))
	race.stop_replay()
	await frames(4)
	ok(race.replay == null and find_button(race.overlay, "Correr de nuevo") != null, "salir de la repeticion vuelve a resultados")
	a.queue_free()
	find_button(race.overlay, "Correr de nuevo").pressed.emit()
	await frames(4)
	ok(race.manager.player.lap == 0 and race.player.kmh() < 5.0, "reiniciar vuelve a la grilla")
	await start_now()
	ok(race.manager.state == RaceManager.State.RACING, "larga de nuevo")
	race.pause()
	await frames(2)
	find_button(race.overlay, "Ajustes").pressed.emit()
	await frames(2)
	ok(find_button(race.overlay, "Listo") != null, "ajustes desde la pausa")
	find_button(race.overlay, "Listo").pressed.emit()
	await frames(2)
	find_button(race.overlay, "Reiniciar").pressed.emit()
	await frames(4)
	ok(not get_tree().paused and race.manager.state != RaceManager.State.RACING, "reiniciar desde la pausa")


func _test_trial() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ghost.path("coastal_highway")))
	await open_race({"track": "coastal_highway", "mode": "time_trial", "laps": 2, "rivals": 5, "car": "amg_gt3"})
	ok(race.cars.size() == 1, "contrarreloj sin rivales")
	await start_now()
	autopilot(2)
	var t := 0.0
	while race.manager.player.lap_times.is_empty() and t < 160.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await frames(10)
	ok(race.manager.player.lap_times.size() == 1, "vuelta: %s" % Game.format_time(race.manager.player.best_lap))
	ok(race.ghost != null and Ghost.time_of("coastal_highway") > 0.0, "guarda y muestra el fantasma")
	await frames(120)
	ok(race.ghost and race.ghost.visual.global_position.distance_to(race.player.global_position) < 260.0, "el fantasma corre (%.0f m)" % (race.ghost.visual.global_position.distance_to(race.player.global_position) if race.ghost else -1.0))


func _test_free() -> void:
	await open_race({"track": "coastal_highway", "mode": "free", "rivals": 0, "laps": 1, "car": "veneno"})
	await start_now()
	ok(race.manager.state == RaceManager.State.RACING and race.cars.size() == 1, "modo libre arranca solo")
	autopilot(2)
	var t := 0.0
	while race.manager.player.lap_times.size() < 2 and t < 200.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok(race.manager.player.lap_times.size() == 2 and not race.manager.player.finished, "sigue despues de la vuelta: sin limite")
	ok(race.manager.player.penalty == 0.0, "sin sanciones")


## Medidas de manejo de cada auto en la recta del autodromo.
func _test_physics() -> void:
	for id in VehicleRegistry.ids():
		await open_race({"car": id, "rivals": 0, "mode": "free"})
		await start_now()
		race.input.enabled = false
		var v: Vehicle = race.player
		var d: TrackData = race.track.data
		var best := 0
		var run := 0
		var end := 0
		for i in d.count:   # La recta mas larga
			run = run + 1 if absf(d.curvature[i]) < 0.0012 else 0
			if run > best:
				best = run
				end = i
		v.place_on_track((end - best + 4) * TrackData.STEP, 0.0)
		await frames(30)
		v.throttle = 1.0
		var t := 0.0
		var t100 := 0.0
		while v.kmh() < 100.0 and t < 12.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		t100 = t
		while v.kmh() < 160.0 and t < 16.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		var t160 := t
		v.throttle = 0.0
		while v.kmh() > 100.0:
			v.brake = 1.0
			await get_tree().physics_frame
		var x: Vector3 = v.global_position
		while v.kmh() > 1.5 and v.brake > 0.0:
			await get_tree().physics_frame
			if v.kmh() < 3.0:
				break
		var stop := v.global_position.distance_to(x)
		v.brake = 0.0
		print("     %-12s 0-100 %.1f s   0-160 %.1f s   100-0 %.0f m   ficha 0-100 %.1f s" % [id, t100, t160, stop, VehicleRegistry.config(id).zero_to_100])
		ok(t100 > 1.8 and t100 < 6.0, "%s: 0-100 creible" % id)
		ok(stop > 20.0 and stop < 48.0, "%s: frenada creible" % id)
		ok(absf(v.track_coord.y) < 6.0, "%s: se mantiene derecho" % id)
		race.queue_free()
		await frames(4)


## El estilo grafico: cada variante existe y el cambio de Ajustes llega a los sombreadores que ya estan en uso.
func _test_estilo() -> void:
	var faltan: Array = Estilo.LISTA.filter(func(n: String) -> bool: return not FileAccess.file_exists(Estilo.DIR + n + ".gdshader") or not FileAccess.file_exists("res://shaders/" + n + ".gdshader"))
	ok(faltan.is_empty(), "cada sombreador tiene su version anime %s" % str(faltan))
	var sueltos: Array = Array(DirAccess.get_files_at("res://shaders/anime")).filter(func(f: String) -> bool: return f.ends_with(".gdshader") and not f.get_basename() in Estilo.LISTA)
	ok(sueltos.is_empty(), "no sobra ninguna version anime %s" % str(sueltos))
	var de_fabrica: bool = Estilo.anime
	ok(de_fabrica and not Estilo.mundo and Estilo.arboles, "de fabrica: gente anime en un mundo real")
	ok("#define ANIME" in load("res://shaders/hero.gdshader").code or "ANIME" in load("res://shaders/shib_people.gdshader").code, "la gente arranca con el sombreador anime")
	Estilo.poner(true)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/city_ground.gdshader")
	var avisos := [0]
	Estilo.cambio.connect(func() -> void: avisos[0] += 1)
	ok("#define ANIME" in m.shader.code, "Anime pinta un material cualquiera")
	Estilo.poner(false)
	ok(not "#define ANIME" in m.shader.code and avisos[0] == 1, "Realista cambia el mismo material sin volver a cargarlo")
	var h := Human.create(Look.default_look("f"))
	add_child(h)
	await frames(2)
	ok(h.skeleton != null, "la persona realista se arma")
	h.free()
	Estilo.poner(true)
	ok("#define ANIME" in m.shader.code and avisos[0] == 2, "y Anime lo devuelve")
	for sexo: String in ["f", "m"]:
		for ropa: String in Look.ANIME_BODY_NAMES.keys().filter(func(k: String) -> bool: return k.begins_with(sexo)):
			var l := Look.default_look(sexo)
			l.a_body = ropa
			l.a_de = l.outfit if l.has("outfit") else ""
			l.acc = ["cap", "backpack", "glasses"]
			var p := Human.create(l)
			add_child(p)
			await frames(2)
			ok(p.skeleton != null and p.find_children("*", "MeshInstance3D", true, false).size() >= 4, "%s se viste con %s" % [sexo, ropa])
			p.free()
	for ropa: String in Look.ROPA:      # con modelo propio: tapa el cuerpo y la tela suelta se mueve al caminar
		var l := Look.default_look(Look.ROPA[ropa].sex)
		l.merge({"a_body": ropa, "a_de": l.get("outfit", "")}, true)
		ok(Look.anime(l).body == ropa and Look.ROPA.has(Look.anime(l).body) and not Look.ROPA.has(Look.towel(l).a_toalla), "%s vale como conjunto y se saca para la ducha" % ropa)
		var p := Human.create(l)
		add_child(p)
		p.locomote(1.4)
		await frames(20)
		var r := p.skeleton.get_node_or_null("Ropa_LOD0") as MeshInstance3D
		ok(r != null and p.skeleton.has_node("Ropa_LOD1") and p.skeleton.has_node("Body_LOD0"), "%s trae la prenda, de cerca y de lejos" % ropa)
		var con := FileAccess.file_exists(Prenda.DIR + ropa + ".bin")
		var paso: Variant = r.get_instance_shader_parameter("paso")
		ok(p.has_node("Prenda") == con and (not con or (paso is Vector4 and paso.w > 0.5 and paso.x >= Prenda.tela(ropa).desde[1])), "%s: la tela sigue la marcha" % ropa)
		p.play("sit" if p.knows("sit") else "sleep")
		await frames(30)
		var apoyada: bool = con and Prenda.tela(ropa).cuadros.size() > Prenda.MARCHAS.sit      # la pollera de Akari trae como se apoya en los muslos; las demas prendas van pegadas al cuerpo
		paso = r.get_instance_shader_parameter("paso")
		ok(not con or (paso.w > 0.9 and int(paso.x) == Prenda.tela(ropa).desde[Prenda.MARCHAS.sit] and paso.x == paso.y if apoyada else paso.w < 0.01), "%s: sentado, la tela queda quieta" % ropa)
		p.free()
	Estilo.poner(true, false)
	# El telefono cerro el juego de golpe: la vez siguiente arranca mas liviano
	Centinela.archivo = "user://test_centinela.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Centinela.archivo))
	Centinela.forzar = true
	var arranca := func() -> void:
		Centinela._leido = false
		Centinela.recien = false
		Centinela._d = {}
		Centinela._t = 0.0
		Centinela.leer("9.9")
	arranca.call()
	Centinela.latido(0.1, "shibuya", "9.9", GraphicsSettings._datos)
	Centinela.estado("fin")
	arranca.call()
	ok(Centinela.caidas == 0 and not Centinela.recien, "salir bien no cuenta como cierre")
	Centinela.latido(0.1, "shibuya", "9.9", GraphicsSettings._datos)
	Centinela.estado("fondo")
	arranca.call()
	ok(Centinela.caidas == 0, "que lo cierren en segundo plano tampoco")
	Centinela.latido(0.1, "shibuya", "9.9", GraphicsSettings._datos)
	arranca.call()
	SaveSystem.set_setting("quality", -1)
	Centinela.caidas = 1
	GraphicsSettings.apply()
	ok(Centinela.recien and Models.arbol_liviano, "se cerro de golpe: arboles livianos")
	ok("shibuya" in Centinela.informe() and "9.9" in Centinela.informe(), "y queda el informe: %s" % Centinela.informe())
	arranca.call()
	Centinela.latido(0.1, "", "9.9", GraphicsSettings._datos)
	arranca.call()
	GraphicsSettings.apply()
	ok(Centinela.caidas >= 1 and not Centinela.ultimo.is_empty(), "las caidas se acumulan")
	Centinela.caidas = 2
	GraphicsSettings.apply()
	ok(GraphicsSettings.level == 0, "dos caidas: calidad Bajo")
	SaveSystem.set_setting("quality", 1)
	ok(Centinela.caidas == 0 and GraphicsSettings.level == 1, "elegir la calidad a mano lo perdona")
	Centinela.forzar = false
	SaveSystem.set_setting("quality", -1)
	SettingsPanel.first = 0
	var sp := SettingsPanel.new()
	add_child(sp)
	sp.build(func() -> void: pass)
	await frames(3)
	var era := [Estilo.anime, Estilo.mundo]
	find_button(sp, "Realista").pressed.emit()
	await frames(2)
	ok(not SaveSystem.setting("anime") and SaveSystem.setting("mundo_elegido"), "Ajustes: el boton Realista se guarda")
	ok(sp.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return "vuelvas a abrir" in l.text), "y avisa que se aplica al volver a abrir")
	find_button(sp, "Animé").pressed.emit()
	await frames(2)
	ok(SaveSystem.setting("anime") and not SaveSystem.setting("mundo_real"), "Ajustes: el boton Anime se guarda")
	ok(era == [Estilo.anime, Estilo.mundo], "elegir un estilo no toca los sombreadores en marcha")
	find_button(sp, "Mundo real").pressed.emit()
	await frames(2)
	ok(SaveSystem.setting("anime") and SaveSystem.setting("mundo_real"), "Ajustes: el boton Mundo real se guarda")
	sp.free()

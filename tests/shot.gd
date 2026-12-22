extends Node
## Capturas de una carrera real: godot --path . res://tests/shot.tscn -- track time weather car salida.png [segundos] [camara] [calidad] [s_inicio]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_viewport().disable_3d = true
	SaveSystem.path = "user://shot.json"
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	SaveSystem.data.settings.quality = int(a[7]) if a.size() > 7 else 2
	SaveSystem.data.settings.dynamic_resolution = false
	SaveSystem.data.settings.camera = int(a[6]) if a.size() > 6 else 0
	GraphicsSettings.apply()
	TrackRuntime.probe_limit = int(OS.get_environment("PROBES")) if OS.has_environment("PROBES") else 5
	if TrackRuntime.probe_limit == 0:
		GraphicsSettings.profile.probes = false
	Game.race_config.merge({"mode": "race", "track": a[0], "time": a[1], "weather": a[2], "car": a[3], "laps": 2, "rivals": 5, "difficulty": 1}, true)
	var race: Node3D = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(race)
	await race.ready_to_show
	race._intro = 0.01
	var secs := float(a[5]) if a.size() > 5 else 8.0
	var auto := AIDriver.new()
	race.player.add_child(auto)
	auto.setup(race.player, race.track.data, 1, 0)
	auto.rivals = race.cars
	race.input.enabled = false
	# Salta la espera: larga ya y corre la fisica sin dibujar
	await get_tree().process_frame
	await get_tree().process_frame
	race.manager._count = 2.8
	var s0 := float(a[8]) if a.size() > 8 else -1.0
	if s0 >= 0.0:
		var k := 0
		for c: Vehicle in race.cars:
			c.place_on_track(s0 + (18.0 - 9.0 * k if c != race.player else 0.0) + (6.0 if k > 1 else 0.0), -1.8 if k % 2 else 1.8, 32.0)
			k += 1
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	var t := 0.0
	while t < secs:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	if OS.has_environment("NOHUD"):   # Fotos de circuito para el menu
		race.hud.visible = false
		race.controls.visible = false
	var over := OS.get_environment("OVERLAY")
	if over == "pause":
		race.pause()
	elif over == "results":
		for e: Entrant in race.manager.entrants:
			e.total_time = 130.0 + e.position * 1.37
			e.best_lap = 61.0 + e.position * 0.4
			e.finished = e.position < 5
		race._show_results()
	elif over == "replay":
		race._show_results()
		race.start_replay()
		race.replay.time = 3.0
		for k in int(OS.get_environment("SHOT")):
			race.replay._next_shot()
	if over != "":
		for k in 25:
			await get_tree().process_frame
	race.process_mode = Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d = false
	for i in 4:
		await get_tree().process_frame
		if race.replay == null:
			race.camera._process(0.0001)   # La escena esta congelada: la camara tiene que alcanzar al auto
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[4])
	print("ok ", a[4], " kmh=", int(race.player.kmh()), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

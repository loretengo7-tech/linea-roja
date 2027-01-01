extends Node
## Tomas de video de una carrera de verdad, cuadro por cuadro: maneja la misma IA de los rivales y la camara es libre.
## -- <carpeta> <archivo.json>   (con --fixed-fps 24; PRUEBA=1 saca tres cuadros por toma)
## El archivo: {track, time, weather, car, laps, rivals, difficulty, color, tomas: [{n, t: segundos desde la largada, segs, a: 0 el jugador, 1 y mas los rivales segun como van,
##  cam/cam2: [derecha, alto, adelante], mira/mira2, fov, quieta: la camara queda clavada donde va a pasar el auto, juego: true con la camara y los indicadores del juego}]}, en orden de t
const FPS := 24.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
	SaveSystem.path = "user://test_cv_%d.json" % OS.get_process_id()
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	SaveSystem.data.settings.quality = 3
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	seed(int(d.get("semilla", 7)))
	Game.race_config.merge({"mode": "race", "track": d.track, "time": d.get("time", "day"), "weather": d.get("weather", "clear"), "car": d.car, "laps": 3, "rivals": int(d.get("rivals", 5)), "difficulty": int(d.get("difficulty", 2))}, true)
	get_viewport().disable_3d = true
	var race: Node3D = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	if not race.is_ready_to_show: await race.ready_to_show
	GraphicsSettings.adaptive = false
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_4X
	race._intro = 0.01
	race.input.enabled = false
	var ia := AIDriver.new()
	race.player.add_child(ia)
	ia.setup(race.player, race.track.data, int(d.get("difficulty", 2)), 0)
	ia.rivals = race.cars
	var cam := Camera3D.new(); cam.far = 2600.0; cam.near = 0.1; add_child(cam)
	var prueba := OS.has_environment("PRUEBA")
	while race.manager.state != RaceManager.State.RACING: await get_tree().process_frame
	var t := 0.0
	for f: Dictionary in d.tomas:
		while t < float(f.t):
			await get_tree().process_frame
			t += 1.0 / FPS
		var orden: Array = race.manager.ranking().map(func(e: Entrant) -> Vehicle: return e.vehicle)
		var v: Vehicle = race.player if int(f.get("a", 0)) == 0 else orden[mini(int(f.a) - 1, orden.size() - 1)]
		var juego: bool = f.get("juego", false)
		var v3 := func(k: String, o: Array) -> Vector3: return Vector3(f.get(k, o)[0], f.get(k, o)[1], -f.get(k, o)[2])
		var c0: Vector3 = v3.call("cam", [2.5, 1.2, 5.0]); var c1: Vector3 = v3.call("cam2", f.get("cam", [2.5, 1.2, 5.0]))
		var m0: Vector3 = v3.call("mira", [0, 0.6, 0]); var m1: Vector3 = v3.call("mira2", f.get("mira", [0, 0.6, 0]))
		race.hud.visible = juego
		race.controls.visible = false
		if juego: race.camera.make_current()
		else: cam.make_current()
		race.post.camera = race.camera if juego else cam
		var n := int(float(f.segs) * FPS)
		var dir := a[0].path_join(f.n)
		DirAccess.make_dir_recursive_absolute(dir)
		var fija := Transform3D()
		var suave := -v.global_basis.z
		for i in n:
			var b := v.get_global_transform_interpolated()
			suave = suave.lerp(-b.basis.z, 0.25).normalized()
			var base := Transform3D(Basis.looking_at(suave.slide(Vector3.UP).normalized(), Vector3.UP), b.origin)
			if i == 0: fija = base
			var x := float(i) / maxf(n - 1, 1)
			if not juego:
				cam.fov = lerpf(f.get("fov", 42.0), f.get("fov2", f.get("fov", 42.0)), x)
				cam.look_at_from_position((fija if f.get("quieta", false) else base) * c0.lerp(c1, x), base * m0.lerp(m1, x))
			var va := not prueba or i in [0, n / 2, n - 1]
			get_viewport().disable_3d = not va
			await get_tree().process_frame
			t += 1.0 / FPS
			if va:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [dir, i], 0.96)
		get_viewport().disable_3d = true
		print("#toma ", f.n, " ", v.config.id, " %d km/h, puesto %d, suelo %s" % [v.kmh(), race.manager.player.position, v.global_position])
	get_tree().quit()

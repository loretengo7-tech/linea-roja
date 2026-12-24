extends Node3D
## Arma una carrera a partir de Game.race_config y coordina sus modulos. La logica vive en cada modulo.

signal ready_to_show

const PILOTS := ["Vega", "Moretti", "Tanaka", "Keller", "Duarte", "Lindqvist", "Okafor", "Marchand", "Novak", "Sato"]

var is_ready_to_show := false
var cfg: Dictionary
var track: TrackRuntime
var weather: WeatherSystem
var manager: RaceManager
var camera: RaceCamera
var hud: HUD
var controls: TouchControls
var input: PlayerInput
var recorder: RaceRecorder
var post: PostFX
var player: Vehicle
var cars: Array[Vehicle] = []
var ghost: Ghost
var replay: ReplayPlayer
var overlay: RaceOverlay
var _intro := 0.0
var _autopilot: AIDriver
var _finish_wait := 0.0
var _results_shown := false
var _start_dist := 0.0
var _flip := 0.0
var _lap_mark := 0
var _drift := 0.0
var life: Dictionary = {}          ## carrera iniciada desde el mundo abierto (copia de Life.race_return)
var life_result: Dictionary = {}
var _drift_total := 0.0
var _damage := 0.0


func _ready() -> void:
	cfg = Game.race_config.duplicate()
	life = Life.race_return.duplicate()
	GraphicsSettings.adaptive = false
	var info := TrackRegistry.info(cfg.track)
	weather = WeatherSystem.new()
	add_child(weather)
	track = TrackRuntime.new()
	add_child(track)
	var theme: String = JSON.parse_string(FileAccess.get_file_as_string("res://tracks/%s/layout.json" % cfg.track)).theme if FileAccess.file_exists("res://tracks/%s/layout.json" % cfg.track) else info.get("theme", "")
	weather.setup(cfg.time, cfg.weather, theme)
	track.sky_light = weather.sky_light
	track.sky_energy = weather.env.ambient_light_energy
	track.setup(cfg.track, weather.is_night)
	manager = RaceManager.new()
	add_child(manager)
	manager.setup(track.data, cfg.mode, cfg.laps)
	_spawn_cars()
	camera = RaceCamera.new()
	add_child(camera)
	camera.current = true
	post = PostFX.new()
	add_child(post)
	post.camera = camera
	post.target = player
	post.sun = weather.sun
	post.sun_power = 0.0 if weather.is_night or weather.rain_amount > 0.0 or cfg.weather != "clear" else 1.0
	post.car_size = player.config.size
	post.heat = 1.0 if theme == "desert" and cfg.time != "night" and cfg.weather == "clear" else 0.0
	var skid := SkidMarks.new()
	add_child(skid)
	skid.setup(cars)
	recorder = RaceRecorder.new()
	add_child(recorder)
	recorder.setup(cars)
	_build_ui()
	if cfg.mode == "time_trial":
		ghost = Ghost.new()
		add_child(ghost)
		if not ghost.load_for(cfg.track):
			ghost.queue_free()
			ghost = null
	manager.finished.connect(_on_finished)
	manager.lap_done.connect(_on_lap)
	manager.state_changed.connect(_on_state)
	AudioManager.play_ambient(info.get("ambient", "coast"))
	AudioManager.set_rain(weather.rain_amount)
	AudioManager.play_music("music_race" if SaveSystem.setting("music_race") else "")
	camera.attach(player)
	restart()
	# Un par de cuadros detras del telon: compila pipelines y actualiza las sondas de reflexion
	for i in 6:
		await get_tree().process_frame
	is_ready_to_show = true
	GraphicsSettings.adaptive = true
	ready_to_show.emit()


func _spawn_cars() -> void:
	var n: int = cfg.rivals if cfg.mode in ["race", "quick", "free"] else 0
	var base := VehicleRegistry.config(cfg.car)
	var pool := Array(VehicleRegistry.ids())
	pool.erase(cfg.car)
	if not life.is_empty():
		# En el mundo se corre contra autos de la misma categoria que el propio
		var ratio := func(id: String) -> float:
			var q := VehicleRegistry.config(id)
			return absf(log((q.power_kw / q.mass) / (base.power_kw / base.mass)))
		pool = Life.data.vehicles.keys().filter(func(id: String) -> bool: return id != cfg.car and VehicleRegistry.has(id) and not Life.garage.spec(id).get("work", false) and Life.garage.spec(id).fuel != "eléctrico")
		pool.sort_custom(func(x: String, y: String) -> bool: return ratio.call(x) < ratio.call(y))
		pool.resize(mini(pool.size(), maxi(n, 7)))
	pool.shuffle()
	var names := PILOTS.duplicate()
	names.shuffle()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var own := Life.garage.car(life.car) if life.has("car") else {}
	# Un auto gastado enfrenta rivales parejos; las mejoras, en cambio, son ventaja propia
	var worn := {"power": 1.0, "grip": 1.0, "brake": 1.0}
	if not own.is_empty():
		var now := Life.garage.factors(own)
		for k: String in worn:
			worn[k] = clampf(now[k], 0.6, 1.0)
	for i in n:
		var c := VehicleRegistry.config(pool[i % pool.size()])
		var custom := {}
		if not c.has_livery:
			custom = {"paint": GaragePalette.PAINTS[rng.randi() % GaragePalette.PAINTS.size()].to_html(false), "metallic": rng.randf_range(0.2, 0.8), "gloss": 0.9}
		var v := _add_car(c, custom)
		v.display_name = names[i]
		# Balance de rendimiento: acerca potencia/peso y agarre a los del auto del jugador, para que haya carrera
		var pw := (base.power_kw / base.mass) / (c.power_kw / c.mass)
		v.power_scale = lerpf(1.0, pw, 0.85 if life.is_empty() else 0.95) * [0.90, 0.97, 1.0][cfg.difficulty] * float(worn.power)
		v.grip_scale = lerpf(1.0, (base.grip + base.downforce * 0.06) / (c.grip + c.downforce * 0.06), 0.85) * float(worn.grip)
		v.brake_scale = worn.brake
		var ai := AIDriver.new()
		v.add_child(ai)
		ai.setup(v, track.data, cfg.difficulty, i)
		manager.add(v, names[i], false, ai)
	player = _add_car(base, own.custom if not own.is_empty() else SaveSystem.car_custom(base.id))
	if not own.is_empty():
		var f := Life.garage.factors(own)
		player.power_scale = f.power
		player.grip_scale = f.grip
		player.brake_scale = f.brake
		player.visual.set_wear(float(own.dirt), clampf(1.0 - float(own.body) / 100.0, 0.0, 1.0))
	player.is_player = true
	player.assist_steer = SaveSystem.setting("steer_assist")
	player.assist_tc = SaveSystem.setting("traction_control")
	player.assist_abs = SaveSystem.setting("abs")
	player.nitro_recharge = float(SaveSystem.setting("nitro_recharge")) * (4.0 if cfg.mode == "free" else 1.0)
	manager.add(player, "Vos", true, null)
	for e in manager.entrants:
		if e.ai:
			e.ai.rivals = cars
		var night := weather.is_night
		if weather.needs_headlights:
			e.vehicle.visual.set_headlights(true, e.is_player)
		e.vehicle.visual.set_wetness(weather.wetness)
		var fx := VehicleFX.new()
		e.vehicle.add_child(fx)
		fx.setup(e.vehicle, e.is_player, night)
		var au := VehicleAudio.new()
		e.vehicle.add_child(au)
		au.setup(e.vehicle, e.is_player)
	player.impact.connect(func(s: float, _p: Vector3, _n: Vector3) -> void:
		_damage += clampf(s / 20.0, 0.0, 0.6)
		if s > 2.0:
			Haptics.pulse(int(clampf(s * 9.0, 15, 90)), clampf(s / 9.0, 0.3, 1.0), 120)
		if s > 6.0:
			SaveSystem.add_stat("crashes", 1))
	player.drive_train.shifted.connect(func(_up: bool) -> void: Haptics.pulse(7, 0.22))


func _add_car(c: VehicleConfig, custom: Dictionary) -> Vehicle:
	var v := Vehicle.create(c, custom)
	v.track = track.data
	v.wetness = weather.wetness
	add_child(v)
	cars.append(v)
	return v


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	hud = HUD.new()
	layer.add_child(hud)
	hud.setup(manager, player, track.data)
	controls = TouchControls.new()
	layer.add_child(controls)
	controls.theme = UITheme.get_theme()
	input = PlayerInput.new()
	add_child(input)
	input.vehicle = player
	input.touch = controls
	overlay = RaceOverlay.new()
	add_child(overlay)
	overlay.setup(self)
	controls.pause_pressed.connect(pause)
	input.pause_pressed.connect(pause)
	for src: Object in [controls, input]:
		src.camera_pressed.connect(_next_camera)
		src.reset_pressed.connect(_recover_player)


func _next_camera() -> void:
	camera.next()
	hud.message(RaceCamera.NAMES[camera.mode], "", 1.0)


func _recover_player() -> void:
	if manager.state == RaceManager.State.RACING:
		player.recover()


func pause() -> void:
	if get_tree().paused or _results_shown or replay:
		return
	overlay.show_pause()


func restart() -> void:
	_results_shown = false
	_finish_wait = 0.0
	if _autopilot:
		_autopilot.queue_free()
		_autopilot = null
	input.enabled = true
	recorder.recording = false
	recorder.clear()
	_lap_mark = 0
	manager.place_grid()
	hud.visible = true
	hud.modulate.a = 0.0
	controls.visible = false
	camera.orbit = 0.0
	camera.set_mode(camera.mode)
	_intro = 3.4
	GraphicsSettings.settle()


func _on_state(s: RaceManager.State) -> void:
	if s == RaceManager.State.RACING:
		recorder.recording = true
		_start_dist = 0.0


func _unhandled_input(e: InputEvent) -> void:
	if _intro > 0.3 and is_ready_to_show and (e is InputEventScreenTouch or e is InputEventKey) and e.is_pressed():
		_intro = 0.3


func _process(dt: float) -> void:
	if not is_ready_to_show:
		return
	if _intro > 0.0:
		_intro -= dt
		camera.orbit = smoothstep(0.0, 3.4, _intro) * -2.7
		if _intro <= 0.0:
			camera.orbit = 0.0
			controls.visible = true
			create_tween().tween_property(hud, "modulate:a", 1.0, 0.3)
			manager.start_countdown()
			if String(SaveSystem.setting("steering")) == "tilt":
				input.calibrate_tilt()
	controls.nitro_level = player.nitro
	var active: Camera3D = get_viewport().get_camera_3d()
	if active:
		var in_tunnel := track.data.kind[player.track_index] == 1
		weather.follow(active.global_transform, player.linear_velocity if replay == null else Vector3.ZERO, player.global_transform, in_tunnel, dt)
		AudioManager.set_tunnel(1.0 if in_tunnel else 0.0)
		track.follow(player.global_position, dt)
	if ghost:
		ghost.visible = manager.state == RaceManager.State.RACING
		if ghost.visible:
			ghost.pose(manager.clock - manager.player.lap_start, dt)
	if manager.state == RaceManager.State.FINISHED and not _results_shown:
		camera.orbit += dt * 0.35
		_finish_wait += dt
		if _finish_wait > 2.6 and manager.player_result_settled():
			_show_results()


func _physics_process(dt: float) -> void:
	_update_draft()
	if manager.state != RaceManager.State.RACING:
		return
	var sp := absf(player.speed)
	_start_dist += sp * dt
	SaveSystem.max_stat("top_speed", player.kmh())
	if player.nitro_active:
		SaveSystem.add_stat("nitro_time", dt)
		Haptics.pulse(10, 0.2, 90)
	if player.is_drifting():
		_drift += dt * sp
		_drift_total += dt * sp
		SaveSystem.max_stat("best_drift", _drift)
	else:
		_drift = 0.0
	# Volcado: vuelve solo a la pista
	_flip = _flip + dt if player.upside_down() or absf(player.track_coord.z) > 8.0 else 0.0
	if _flip > 1.6:
		_flip = 0.0
		player.recover()


## Rebufo: menos resistencia detras de otro auto.
func _update_draft() -> void:
	for a in cars:
		var d := 0.0
		for b in cars:
			if a == b:
				continue
			var ds := fposmod(b.track_coord.x - a.track_coord.x, track.data.length)
			if ds > 3.0 and ds < 26.0 and absf(b.track_coord.y - a.track_coord.y) < 1.7 and a.speed > 22.0:
				d = maxf(d, 1.0 - ds / 26.0)
		a.draft = lerpf(a.draft, d, 0.08)


func _on_lap(e: Entrant, t: float, valid: bool, rec: bool) -> void:
	if not e.is_player:
		return
	if cfg.mode == "time_trial" and e.lap >= 1:
		var from := int(e.lap_start * RaceRecorder.RATE) * RaceRecorder.F
		var seg := recorder.tracks[cars.find(player)].slice(from)
		var old := Ghost.time_of(cfg.track)
		if valid and (old <= 0.0 or t < old):
			Ghost.save(cfg.track, player.config.id, seg, t)
			if ghost == null:
				ghost = Ghost.new()
				add_child(ghost)
			ghost.load_for(cfg.track)


func _on_finished(e: Entrant) -> void:
	if not e.is_player:
		return
	# Despues de la bandera un piloto automatico lleva el auto; asi la meta no termina en un choque
	input.enabled = false
	controls.visible = false
	_autopilot = AIDriver.new()
	player.add_child(_autopilot)
	_autopilot.setup(player, track.data, 0, 0)
	_autopilot.rivals = cars
	hud.message("Bandera a cuadros", Game.format_time(e.total_time), 2.4)
	AudioManager.ui("checkpoint", -6.0)
	camera.orbit = 0.0
	if camera.mode > RaceCamera.Mode.CHASE_FAR:
		camera.set_mode(RaceCamera.Mode.CHASE)
	SaveSystem.add_stat("races", 1)
	SaveSystem.touch()


func _show_results() -> void:
	_results_shown = true
	controls.visible = false
	recorder.recording = false
	var p := manager.player
	if cars.size() > 1:
		if p.position == 1:
			SaveSystem.add_stat("wins", 1)
		if p.position <= 3:
			SaveSystem.add_stat("podiums", 1)
	create_tween().tween_property(hud, "modulate:a", 0.0, 0.3)
	settle_life(p.position)
	overlay.show_results()


## Cierra la carrera del modo vida: premio, desgaste, experiencia y reputacion. Solo cuenta una vez.
func settle_life(place: int) -> void:
	if life.is_empty() or not life_result.is_empty():
		return
	var type: String = Life.data.races[life.id].type
	var v := _drift_total if type == "drift" else manager.player.total_time
	life_result = Life.events.finish_race(place, v, _start_dist / 1000.0, _damage)


func start_replay() -> void:
	overlay.hide_all()
	hud.visible = false
	replay = ReplayPlayer.new()
	add_child(replay)
	replay.setup(self)
	replay.ended.connect(stop_replay)


func stop_replay() -> void:
	if replay == null:
		return
	replay.finish()
	replay.queue_free()
	replay = null
	camera.current = true
	post.camera = camera
	hud.visible = true
	overlay.show_results()


func _exit_tree() -> void:
	SaveSystem.add_stat("distance", _start_dist / 1000.0)
	SaveSystem.add_stat("time", manager.clock if manager else 0.0)
	AudioManager.set_tunnel(0.0)
	AudioManager.set_rain(0.0)
	RenderingServer.global_shader_parameter_set("wetness", 0.0)
	RenderingServer.global_shader_parameter_set("rain_amount", 0.0)
	RenderingServer.global_shader_parameter_set("night", 0.0)
	RenderingServer.global_shader_parameter_set("city_k", 0.0)
	RenderingServer.global_shader_parameter_set("sky_at", Vector4.ZERO)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_ready_to_show:
		pause()

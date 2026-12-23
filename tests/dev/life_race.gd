extends Node
## Ritmo de una carrera del mundo abierto con un auto propio gastado. godot --headless --path . --fixed-fps 60 res://tests/dev/life_race.tscn -- <carrera> <auto> <desgaste 0-100> <nivel del piloto>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://test_lr_%d.json" % OS.get_process_id()
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	Life.dir = "user://lr%d_" % OS.get_process_id()
	Life.new_game(1, {"name": "A", "surname": "B", "look": Look.default_look()}, "vida")
	var c: Dictionary = Life.garage.make(a[1])
	for k in ["engine", "tyres", "brakes", "susp"]:
		c[k] = float(a[2])
	Life.s.cars.append(c)
	var r: Dictionary = Life.data.races[a[0]]
	Life.race_return = {"id": a[0], "car": str(int(c.uid))}
	Game.race_config.merge({"mode": "race", "track": r.track, "time": "day", "weather": "clear", "car": a[1], "laps": int(r.laps), "rivals": int(r.rivals), "difficulty": int(r.diff)}, true)
	var race: Node3D = load("res://scenes/race.tscn").instantiate()
	get_tree().root.add_child.call_deferred(race)
	await race.ready_to_show
	race._intro = 0.01
	race.input.enabled = false
	var d := AIDriver.new()
	race.player.add_child(d)
	d.setup(race.player, race.track.data, int(a[3]), 0)
	d.rivals = race.cars
	var t := 0.0
	race.player.respawned.connect(func() -> void: print("  RESCATE s=%.0f" % race.player.track_coord.x))
	var slide := 0
	var hits := [0]
	race.player.impact.connect(func(v: float, _p: Vector3, _n: Vector3) -> void: 
		if v > 3.0:
			hits[0] += 1
			var q: Vehicle = race.player
			var near: Array = race.cars.filter(func(o: Vehicle) -> bool: return o != q and o.global_position.distance_to(q.global_position) < 7.0).map(func(o: Vehicle) -> String: return o.config.id)
			print("  GOLPE %.1f en s=%.0f lat=%.1f a %.0f km/h cerca=%s" % [v, q.track_coord.x, q.track_coord.y, q.kmh(), near]))
	while t < 420.0 and not race.manager.player.finished:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var p: Vehicle = race.player
		slide += 1 if absf(p.slip_angle) > 0.35 and p.kmh() > 30.0 else 0
		if OS.has_environment("TRACE") and int(t * 60) % 30 == 0 and absf(p.slip_angle) > 0.2 and p.kmh() > 30.0:
			print("  %.1f s=%.0f lat=%.1f v=%.0f marcha=%d acel=%.1f fren=%.1f vol=%.2f desl=%.2f" % [t, p.track_coord.x, p.track_coord.y, p.kmh(), p.drive_train.gear, p.throttle, p.brake, p.steer, p.slip_angle])
	print("RITMO %s puesto %d/%d  %s golpes %d derrape %.1fs" % [" ".join(a), race.manager.player.position, race.cars.size(), Game.format_time(race.manager.player.total_time), hits[0], slide / 60.0])
	for e: Entrant in race.manager.ranking(): print("  ", e.vehicle.config.id, " ", e.finished, " ", Game.format_time(e.total_time), " pot %.2f" % e.vehicle.power_scale)
	Life.delete_game(1)
	get_tree().quit()

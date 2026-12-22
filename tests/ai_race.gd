extends Node
## Carrera completa sin pantalla, con seis autos manejados por la IA (tambien el del jugador).
## godot --headless --path . --fixed-fps 60 res://tests/ai_race.tscn -- <circuito> <dificultad> <clima> <auto> [vueltas]

var respawns := 0
var hits := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://test_ai_%s.json" % a[0]
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	Game.race_config.merge({"mode": "race", "track": a[0], "time": "day", "weather": a[2], "car": a[3], "laps": int(a[4]) if a.size() > 4 else 1, "rivals": 5, "difficulty": int(a[1])}, true)
	var race: Node3D = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(race)
	await race.ready_to_show
	race._intro = 0.01
	race.input.enabled = false
	var auto := AIDriver.new()
	race.player.add_child(auto)
	auto.setup(race.player, race.track.data, int(a[1]), 0)
	auto.rivals = race.cars
	for c: Vehicle in race.cars:
		c.respawned.connect(func() -> void: respawns += 1)
		c.impact.connect(func(s: float, _p: Vector3, _n: Vector3) -> void: hits += 1 if s > 3.0 else 0)
	var mgr: RaceManager = race.manager
	var t := 0.0
	var top := 0.0
	var trace := OS.has_environment("TRACE")
	while t < 420.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		top = maxf(top, race.player.kmh())
		if trace and int(t * 60) % 60 == 0:
			var p: Vehicle = race.cars[int(OS.get_environment("TRACE"))]
			print("%.0f s=%.0f lat=%.1f z=%.2f v=%.0f gear=%d thr=%.1f brk=%.1f st=%.2f slip=%.2f" % [t, p.track_coord.x, p.track_coord.y, p.track_coord.z, p.kmh(), p.drive_train.gear, p.throttle, p.brake, p.steer, p.slip_angle])
		if mgr.entrants.all(func(e: Entrant) -> bool: return e.finished):
			break
	var done := mgr.entrants.filter(func(e: Entrant) -> bool: return e.finished).size()
	print("AI %s dif=%s %s: terminaron %d/%d, rescates=%d, golpes>3m/s=%d, sanciones=%d, max jugador=%d km/h" % [a[0], a[1], a[2], done, mgr.entrants.size(), respawns, hits, mgr.entrants.reduce(func(x: int, e: Entrant) -> int: return x + e.missed, 0), int(top)])
	for e in mgr.ranking():
		print("   %d %-10s %-14s total=%s mejor=%s" % [e.position, e.name, e.vehicle.config.id, Game.format_time(e.total_time), Game.format_time(e.best_lap)])
	get_tree().quit(0 if done == mgr.entrants.size() else 1)

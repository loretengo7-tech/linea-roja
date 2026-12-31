extends "res://tests/dev/cpu.gd"
## Un viaje entero por etapas: cuanto tarda cada cuadro, que guion hace los cuadros lentos y cuanta memoria queda.
## godot --headless --path . --fixed-fps 60 res://tests/dev/viaje_medido.tscn -- [de] [a]
## con `lluvia`: por Shibuya con tormenta, a pie y en auto, y salir de la ciudad por la ruta
var _antes := 0
var _etapa := ""
var _cu := []
var _lentos := []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # tambien mide mientras se arma algo con el juego en pausa
	process_priority = -1000
	process_physics_priority = -1000
	var a := OS.get_cmdline_user_args() + PackedStringArray(["haneda", "chitose"]).slice(OS.get_cmdline_user_args().size())
	SaveSystem.path = "user://viaje_medido_%d.json" % OS.get_process_id()
	Life.dir = "user://viaje_medido_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.bank.earn(90000.0, "prueba")
	w = load("res://scenes/open_world.tscn").instantiate()
	w.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	_va("ciudad")
	await _seg(4.0)
	if a[0] == "lluvia":
		await _lluvia()
		return
	_va("llegar a " + a[0])
	w.teleport(Aeropuerto.llegada(Aeropuerto.de(a[0])))
	await _seg(3.0)
	_va("hall")
	await _seg(8.0)
	var r := w.ride.air
	r.buy(a[0], a[1])
	w.walker.place(Aeropuerto.embarque(Aeropuerto.de(a[0])) + Vector3.UP * 0.3, 0.0)
	await _seg(1.0)
	_va("embarcar")
	r.use_gate()
	while not r.volando(): await get_tree().process_frame
	await _seg(2.0)
	_va("despegar")
	while r.volando() and r._u < float(r._vuelo.despega) + 1500.0: await get_tree().process_frame
	_va("crucero")
	while r.volando() and r._u < float(r._vuelo.toca) - 2600.0: await get_tree().process_frame
	_va("bajar")
	while r.volando() and r._u < float(r._vuelo.toca) + 300.0: await get_tree().process_frame
	_va("aterrizar y salir")
	while w.ride.on: await get_tree().process_frame
	await _seg(4.0)
	_va("hall de llegada")
	await _seg(8.0)
	_va("volver a la ciudad")
	w.teleport(Vector3(60, 0.2, 13))
	await _seg(8.0)
	_va("")
	on = false
	nodes.clear()
	Life.delete_game(0)
	get_tree().quit()


func _lluvia() -> void:
	Life.s["clima_fijo"] = "storm"
	_va("llegar a Shibuya")
	w.teleport(ShibuyaPlan.at(-20, -25, 0.3))
	await _seg(4.0)
	w.sky.snap(20.0, "storm")
	Life.s.minutes = floorf(Life.s.minutes / 1440.0) * 1440.0 + 1200.0
	var way := PackedVector3Array()
	for s: Dictionary in ShibuyaPlan.streets:
		if s.name.begins_with("Meiji") or s.name.begins_with("Dogen"): way.append_array(s.pts)
	_va("a pie con lluvia")
	for i in 900:
		w.sky.state["rain"] = 1.0
		w.walker.global_position = way[int(i * 0.05) % way.size()] + Vector3.UP * 0.1
		await get_tree().process_frame
	_va("en auto con lluvia")
	for i in 900:
		w.sky.state["rain"] = 1.0
		w.walker.global_position = way[int(i * 0.45) % way.size()] + Vector3.UP * 0.1
		await get_tree().process_frame
	_va("salir a la ruta")
	var q: Vector3 = ShibuyaPlan.wards.pais.nearest_street(way[0])[1]
	var g := PaisGps.route(way[0], "shibuya", Vector3(-9507, 0, -4434), "pais", w)
	print("ruta ", g.size(), q)
	var i := 0.0
	var k := 0
	while k < g.size() - 1 and i < 1500:
		i += 1
		var falta := 0.42
		while k < g.size() - 1 and falta > 0.0:
			falta -= maxf(g[k].distance_to(g[k + 1]), 0.01)
			if falta > 0.0 or falta > -0.4: k += 1
			else: break
		w.walker.global_position = g[k] + Vector3.UP * 0.3
		await get_tree().process_frame
	_va("")
	on = false
	nodes.clear()
	Life.delete_game(0)
	get_tree().quit()


func _seg(s: float) -> void:
	for i in int(s * 60.0): await get_tree().process_frame


func _va(k: String) -> void:
	on = false
	if _etapa != "":
		_cu.sort()
		var s := 0
		for q: int in _cu: s += q
		var m := _cu.size()
		printerr("VIAJE %-20s %5d cuadros  medio %5.1f ms  p99 %5.1f  peor %6.1f  de mas de 16 ms: %d  memoria %4d MB (pico %d)  nodos %d" % [_etapa, m, s / 1000.0 / m, _cu[int(m * 0.99)] / 1000.0, _cu[-1] / 1000.0, _cu.filter(func(q: int) -> bool: return q > 16000).size(), OS.get_static_memory_usage() / 1048576, OS.get_static_memory_peak_usage() / 1048576, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		var ks := acc.keys()
		ks.sort_custom(func(p: String, q: String) -> bool: return acc[p][0] > acc[q][0])
		for x: String in ks.slice(0, 7): printerr("      %-30s medio %6.0f us  pico %7d us" % [x, float(acc[x][0]) / m, acc[x][1]])
		_lentos.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
		for e: Array in _lentos.slice(0, 4):
			var fk: Array = e[1].keys()
			fk.sort_custom(func(p: String, q: String) -> bool: return e[1][p] > e[1][q])
			printerr("      lento %6.1f ms al cuadro %d: " % [e[0] / 1000.0, e[2]], ", ".join(fk.slice(0, 3).map(func(x: String) -> String: return "%s %.1f" % [x, e[1][x] / 1000.0])))
	_etapa = k
	_cu.clear()
	_lentos.clear()
	acc.clear()
	frame.clear()
	_antes = 0
	n = 0
	on = k != ""


func _process(dt: float) -> void:
	if not on: return
	var ya := Time.get_ticks_usec()
	if _antes:
		_cu.append(ya - _antes)
		if ya - _antes > 9000: _lentos.append([ya - _antes, frame.duplicate(), n])
	frame.clear()
	if n % 30 == 0: _scan()
	n += 1
	_antes = Time.get_ticks_usec()
	_call_all("_process", 1, dt)

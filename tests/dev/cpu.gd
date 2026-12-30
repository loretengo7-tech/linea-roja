extends Node
## Perfil de procesador manejando por la ciudad: cuanto tarda cada script por cuadro y sus picos.
## godot --headless --path . --fixed-fps 60 res://tests/dev/cpu.tscn -- [segundos] [hora] [pie|barrio|barrio_pie|lugar:osaka]
var w: OpenWorld
var acc := {}          ## script -> [suma, pico, llamadas]
var frame := {}
var nodes: Array = []  ## [nodo, proceso, fisica, clave]
var peaks: Array = []
var n := 0
var on := false


func _ready() -> void:
	process_priority = -1000
	process_physics_priority = -1000
	var a := OS.get_cmdline_user_args() + PackedStringArray(["12", "18", ""]).slice(OS.get_cmdline_user_args().size())
	Life.dir = "user://cpu_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	Life.s.minutes = float(a[1]) * 60.0
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var jp := String(a[2]).begins_with("barrio")
	var foot := String(a[2]).ends_with("pie")
	var far := String(a[2]).trim_prefix("lugar:") if String(a[2]).begins_with("lugar:") else ""
	if far != "":
		jp = true
		foot = true
		ShibuyaPlan.use(far)
	w.teleport(ShibuyaPlan.arrival(far) if far != "" else Vector3(-300, 0.3, -103) if not jp else ShibuyaPlan.at(-20, -25, 0.3), PI * 0.5)
	await get_tree().create_timer(2.0).timeout
	var z := -300.0
	var way := PackedVector3Array()
	if jp:
		for s: Dictionary in ShibuyaPlan.streets:
			if s.name.begins_with("Meiji") or s.name.begins_with("Dogen"): way.append_array(s.pts)
	if far != "":
		way = w.shib.graph.route(w.focus(), w.focus() + Vector3(150, 0, 150))
	if not foot:
		w.jobs.kind = ""
		var id := w.fleet.cars.keys()
		if id.is_empty():
			w.jobs._van("aurora_sedan", "808080")
			await get_tree().create_timer(0.5).timeout
			id = w.fleet.cars.keys()
		w.fleet.enter(id[0])
		await get_tree().create_timer(1.0).timeout
	w.set_target("Marina", Vector3(400, 0, 300))
	on = true
	var total := float(a[0])
	var t := 0.0
	var worst: Array = []
	while t < total:
		await get_tree().process_frame
		t += 1.0 / 60.0
		if w.fleet.driving:
			z += 25.0 / 60.0
			w.fleet.driving.global_position = Vector3(z, 0.45, -102.4) if not jp else way[int((z + 300.0) / 2.0) % way.size()] + Vector3.UP * 0.4
			w.fleet.driving.linear_velocity = Vector3(25, 0, 0)
			w.cam.current = false
		elif jp:
			z += 5.0 / 60.0
			w.walker.global_position = way[int((z + 300.0) / 2.0) % way.size()] + Vector3.UP * 0.1
		var sum := 0
		for k: String in frame: sum += frame[k]
		worst.append([sum, frame.duplicate()])
		frame.clear()
		n += 1
		if n % 20 == 0: _scan()
	worst.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	var ks := acc.keys()
	ks.sort_custom(func(p: String, q: String) -> bool: return acc[p][0] > acc[q][0])
	var all := 0.0
	for k: String in ks: all += acc[k][0]
	printerr("CPU guiones: %.2f ms por cuadro en %d cuadros" % [all / n / 1000.0, n])
	for k: String in ks.slice(0, 24):
		printerr("  %-34s medio %7.0f us  pico %7d us" % [k, float(acc[k][0]) / n, acc[k][1]])
	for i in 8:
		var f: Dictionary = worst[i][1]
		var fk := f.keys()
		fk.sort_custom(func(p: String, q: String) -> bool: return f[p] > f[q])
		printerr("  cuadro lento %6d us: " % worst[i][0], ", ".join(fk.slice(0, 3).map(func(k: String) -> String: return "%s %d" % [k, f[k]])))
	on = false
	nodes.clear()
	Life.delete_game(0)
	get_tree().quit()


func _scan() -> void:
	for x: Node in get_tree().root.find_children("*", "", true, false):
		if x == self or x.get_script() == null: continue
		var p := x.is_processing()
		var q := x.is_physics_processing()
		if p or q:
			x.set_process(false)
			x.set_physics_process(false)
			nodes.append([x, p, q, (x.get_script() as Script).resource_path.get_file()])


func _call_all(m: String, i: int, dt: float) -> void:
	for e: Array in nodes:
		if not is_instance_valid(e[0]) or not e[i] or not e[0].is_inside_tree() or not e[0].can_process(): continue
		var t := Time.get_ticks_usec()
		e[0].call(m, dt)
		t = Time.get_ticks_usec() - t
		var k: String = e[3] + (" fisica" if i == 2 else "")
		if not acc.has(k): acc[k] = [0, 0]
		acc[k][0] += t
		acc[k][1] = maxi(acc[k][1], t)
		frame[k] = frame.get(k, 0) + t


func _process(dt: float) -> void:
	if not on: return
	var p := w.focus()      # lo mas pesado de OpenWorld por separado: al repetirlo adentro ya no cuesta
	if w.in_tokyo():
		_time("barrio: moblaje", w.shib.street.field.update.bind(p))
		_time("barrio: colisiones", w.shib.street.update.bind(p))
		_time("barrio: multitud", w.shib.folk.tick.bind(0.0, w.shib.folk.clock, p, 0.0))
		if w.shib.rail: _time("barrio: trenes", w.shib.rail.move.bind(w.shib.folk.clock, p))
	else:
		_time("mundo: moblaje", w.sectors.field.update.bind(p))
	_time("mundo: colisiones", w.sectors.update.bind(p))
	_time("mundo: afueras", w.outskirts.update.bind(p))
	_time("mundo: interiores", w.insides.update.bind(p, dt))
	_time("mundo: autos", w.fleet.update.bind(p, dt))
	if n % 15 == 0:
		_time("mundo: ambiente", w._environment.bind(p))
		_time("mundo: buscar", w._find)
		_time("mundo: ruta", w._reroute.bind(p))
		_time("mundo: obstaculos", w.obstacles)
	_call_all("_process", 1, dt)


func _time(k: String, f: Callable) -> void:
	var t := Time.get_ticks_usec()
	f.call()
	t = Time.get_ticks_usec() - t
	if not acc.has(k): acc[k] = [0, 0]
	acc[k][0] += t
	acc[k][1] = maxi(acc[k][1], t)
	frame[k] = frame.get(k, 0) + t
func _physics_process(dt: float) -> void:
	if on: _call_all("_physics_process", 2, dt)

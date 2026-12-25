extends Node
## Busca microtirones: camina por un barrio y anota los cuadros que tardan mucho mas que la mediana, y cada cuanto se repiten.
## Uso: godot --headless --path . res://tests/tirones_test.tscn -- shibuya|akihabara|tokio|ciudad [segundos]

var w: OpenWorld


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var z: String = a[0] if a.size() else "shibuya"
	var secs := float(a[1]) if a.size() > 1 else 20.0
	SaveSystem.path = "user://test_tirones_%d.json" % OS.get_process_id()
	Life.dir = "user://tirones_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var from := Vector3(60, 0.2, 13) if z == "ciudad" else ShibuyaPlan.arrival(z)
	w.teleport(from)
	for i in 240:
		await get_tree().process_frame
	var g := w.graph_of("" if z == "ciudad" else z)
	var way := g.route(from, from + Vector3(-160, 0, -160))
	var u := 0.0
	var i := 0
	var ms := PackedFloat32Array()
	var t0 := Time.get_ticks_usec()
	var start := t0
	var last := t0
	while (last - start) / 1e6 < secs:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		var dt := (now - last) / 1e6
		last = now
		u += dt * 4.0
		while i < way.size() - 1 and u > way[i].distance_to(way[i + 1]):
			u -= way[i].distance_to(way[i + 1])
			i += 1
		if i < way.size() - 1:
			var q := way[i].lerp(way[i + 1], u / maxf(way[i].distance_to(way[i + 1]), 0.01))
			w.walker.global_position = q + Vector3.UP * 0.2
	var o := Array(ms)
	o.sort()
	var mid: float = o[o.size() / 2]
	print("%s: %d cuadros, mediana %.2f ms, p95 %.2f, p99 %.2f, peor %.2f" % [z, o.size(), mid, o[int(o.size() * 0.95)], o[int(o.size() * 0.99)], o[-1]])
	get_tree().quit()

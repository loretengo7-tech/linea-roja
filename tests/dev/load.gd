extends Node
## Tiempos de carga y costo de CPU por cuadro, sin pantalla.
func _ready() -> void:
	SaveSystem.path = "user://dev_world.json"
	get_viewport().disable_3d = true
	var t := Time.get_ticks_msec()
	var lap := func(n: String) -> void:
		print("#%-12s %5d ms" % [n, Time.get_ticks_msec() - t])
		print("     tex %d MB  buf %d MB  total %d MB  ram %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)/1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576, OS.get_static_memory_usage()/1048576])
		t = Time.get_ticks_msec()
	CityPlan.ensure(); lap.call("plan")
	StreetGraph.new(); lap.call("calles")
	var c := CityBuilder.new(); add_child(c); c.build(); lap.call("ciudad")
	Models.street("bench"); Models.tree("oak") if false else null; lap.call("modelos")
	var s := CitySectors.new(); add_child(s); s.build(); lap.call("sectores")
	for e: Array in s.parked:
		s.field.add("p_" + e[0], TrafficKit.mesh(e[0]), e[1], 1, e[2])
	lap.call("estacionados")
	s.build_now(Vector3(-90, 0, 12)); lap.call("cerca")
	var o := Outskirts.new(); add_child(o); o.build_now(Vector3(-90, 0, 12)); lap.call("afueras")
	s.queue_free(); c.queue_free(); o.queue_free()
	await get_tree().process_frame
	t = Time.get_ticks_msec()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "vida")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	lap.call("mundo")
	w.teleport(Vector3(-90, 0.3, 12))
	lap.call("teleport")
	print("loop ", RenderingServer.render_loop_enabled)
	for i in 40:
		await get_tree().process_frame
	lap.call("60 cuadros")
	t = Time.get_ticks_usec()
	var pm := 0.0
	for i in 200:
		await get_tree().process_frame
		pm += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("#cuadro CPU %.2f ms (fisica %.2f)" % [(Time.get_ticks_usec() - t) / 200000.0, pm * 5.0])
	get_tree().quit()

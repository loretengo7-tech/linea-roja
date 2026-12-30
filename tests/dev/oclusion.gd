extends Node
## Dibujos, triangulos y procesador con y sin las paredes que tapan (src/world/oclusores.gd), en el mismo cuadro congelado. Guarda las dos fotos para compararlas.
## xvfb-run godot --path . --resolution 480x270 --rendering-method mobile --fixed-fps 60 res://tests/dev/oclusion.tscn -- <barrio> <carpeta> [hora] [clima]
var w: OpenWorld


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://ocl_%d.json" % OS.get_process_id()
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	SaveSystem.data.settings.dynamic_resolution = false
	SaveSystem.data.settings.quality = 0
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	Life.dir = "user://ocl_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	Life.s.minutes = (float(a[2]) if a.size() > 2 else 13.0) * 60.0
	Life.s.weather = a[3] if a.size() > 3 else "clear"
	get_viewport().disable_3d = true
	RenderingServer.render_loop_enabled = false      # solo con --fixed-fps: se dibuja unicamente para medir
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var rid := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	printerr("OCL listo")
	w.teleport(ShibuyaPlan.arrival(a[0]))
	for i in 60: await get_tree().process_frame
	printerr("OCL llego")
	var calles: Array = ShibuyaPlan.cur.streets
	for k in 6:
		var s: Dictionary = calles[calles.size() * k / 6]
		var i: int = s.pts.size() / 2
		var d: Vector3 = (s.pts[i] - s.pts[i - 1]) * (1 if k % 2 else -1)
		var yaw := atan2(-d.x, -d.z)
		w.teleport(s.pts[i] + Vector3.UP * 0.2, yaw)
		w.cam.yaw = yaw
		w.cam.pitch = deg_to_rad(-3.0)
		for q in 70: await get_tree().process_frame
		w.process_mode = Node.PROCESS_MODE_DISABLED
		get_viewport().disable_3d = false
		RenderingServer.render_loop_enabled = true
		var o := []
		for si: bool in [false, true, false]:
			get_tree().root.use_occlusion_culling = si
			for q in 4: await RenderingServer.frame_post_draw
			var cs: Array = []
			for q in 9:
				await RenderingServer.frame_post_draw
				cs.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
			cs.sort()
			var vis := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
			o.append("%d tandas %dk tri %.2f ms" % [RenderingServer.viewport_get_render_info(rid, vis, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(rid, vis, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, cs[4]])
			get_viewport().get_texture().get_image().save_png("%s/%s_%d_%d.png" % [a[1], a[0], k, o.size() - 1])
		RenderingServer.render_loop_enabled = false
		get_viewport().disable_3d = true
		w.process_mode = Node.PROCESS_MODE_INHERIT
		printerr("OCL %s %d sin: %s | con: %s | sin: %s" % [a[0], k, o[0], o[1], o[2]])
	Life.delete_game(0)
	get_tree().quit()

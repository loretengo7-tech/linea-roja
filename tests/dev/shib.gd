extends Node3D
## -- carpeta "nombre,hora,x,z,alto,mirax,miraz,miraalto[,fov[,clima]];..."   Capturas del barrio solo (alturas sobre la calle).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	CityPlan.ensure()
	var t0 := Time.get_ticks_msec()
	var z := Shibuya.new()
	add_child(z)
	z.build()
	print("#build ms ", Time.get_ticks_msec() - t0)
	var s := WorldSky.new()
	add_child(s)
	var post := PostFX.new()
	add_child(post)
	post.sun = s.sun
	var cam := Camera3D.new()
	cam.far = 4500.0
	add_child(cam)
	post.camera = cam
	RenderingServer.global_shader_parameter_set("city_k", 0.0)
	for q: String in a[1].split(";"):
		var p := q.split(",")
		s.snap(float(p[1]), p[9] if p.size() > 9 else "clear")
		cam.fov = float(p[8]) if p.size() > 8 else 65.0
		cam.look_at_from_position(ShibuyaPlan.at(float(p[2]), float(p[3]), float(p[4])), ShibuyaPlan.at(float(p[5]), float(p[6]), float(p[7])))
		s.spot = cam.position
		z.wet(s.wetness)
		z.update(cam.position)
		if z.has_method("tick"): z.call("tick", cam.position, 0.1)
		for i in 8:
			s.follow(cam.global_transform, Vector3.ZERO, Vector3(cam.position.x, ShibuyaPlan.height(cam.position.x, cam.position.z), cam.position.z))
			await get_tree().process_frame
		print("#", p[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + p[0] + ".png")
	get_tree().quit()

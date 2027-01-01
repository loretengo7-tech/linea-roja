extends Node3D
## Un aeropuerto solo, para mirarlo rapido. -- <carpeta> <hora> "nombre,x,y,z,mirax,miray,miraz[,fov];..."   (en el marco del aeropuerto: -z hacia la pista)
## SITIO=chitose  CLIMA=snow  CUADROS=8  GENTE=1
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	var s: Dictionary = {}
	Pais.ensure()
	s = Aeropuerto.de(OS.get_environment("SITIO") if OS.has_environment("SITIO") else "chitose")
	Life.new_game(3, {"name": "Prueba", "surname": "", "look": Look.default_look("f")}, "libre")
	Life.running = false
	Life.s["minutes"] = float(a[1]) * 60.0
	var m := Aeropuerto.marco(s)
	var sky := WorldSky.new()
	add_child(sky)
	sky.open = 1.0
	sky.env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var nieva := OS.get_environment("CLIMA") == "snow"
	sky.frio = 1.0 if nieva else 0.0
	sky.spot = m.origin
	sky.snap(float(a[1]), OS.get_environment("CLIMA") if OS.has_environment("CLIMA") else "clear")
	var post := PostFX.new()
	add_child(post)
	post.sun = sky.sun
	var cam := Camera3D.new()
	cam.far = 4000.0
	add_child(cam)
	cam.make_current()
	post.camera = cam
	Oclusion.attach(cam)
	var suelo := MeshInstance3D.new()
	suelo.mesh = PlaneMesh.new()
	(suelo.mesh as PlaneMesh).size = Vector2(1600, 1600)
	suelo.position = m.origin - Vector3.UP * 0.6
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.85, 0.88, 0.92) if nieva else Color(0.30, 0.38, 0.22)
	suelo.material_override = sm
	add_child(suelo)
	var t0 := Time.get_ticks_usec()
	var n := Aeropuerto.new()
	n.sitio = s
	add_child(n)
	await n.armar()
	print("#arma ms ", (Time.get_ticks_usec() - t0) / 1000)
	for v: String in a[2].split(";"):
		var q := v.split(",")
		cam.fov = float(q[7]) if q.size() > 7 else 65.0
		cam.look_at_from_position(m * Vector3(float(q[1]), float(q[2]), float(q[3])), m * Vector3(float(q[4]), float(q[5]), float(q[6])))
		for i in int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 8:
			sky.follow(cam.global_transform, Vector3.ZERO, cam.position - Vector3.UP * 1.6)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("#", q[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + q[0] + ".png")
	get_tree().quit()

extends Node3D
## -- carpeta "nombre,hora,x,z,alto,mirax,miraz,miraalto[,fov[,clima]];..."   Capturas del barrio solo (alturas sobre la calle).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	CityPlan.ensure()
	if OS.has_environment("ZONA"):
		ShibuyaPlan.use(OS.get_environment("ZONA"))
	var t0 := Time.get_ticks_msec()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	Life.running = false
	var z := ShibZone.new()
	add_child(z)
	z.build(self, false)
	var clock := 4.0
	print("#build ms ", Time.get_ticks_msec() - t0)
	var s := WorldSky.new()
	add_child(s)
	s.env.sky.process_mode = Sky.PROCESS_MODE_QUALITY      # el del juego reparte la luz del cielo en muchos cuadros
	var post := PostFX.new()
	add_child(post)
	post.sun = s.sun
	var cam := Camera3D.new()
	cam.far = 4500.0
	add_child(cam)
	post.camera = cam
	Oclusion.attach(cam)
	RenderingServer.global_shader_parameter_set("city_k", 1.0)
	if OS.has_environment("FOCO"):      # FOCO=1.6: desenfoque de fondo como en los dialogos, con el foco a esa distancia
		var d := float(OS.get_environment("FOCO"))
		DepthOfField.attach(cam).focus(d + 0.45 + d * 0.25, 2.0 + d * 3.0, clampf(0.0075 - d * 0.0011, 0.003, 0.0065))
	var cables := Cables.new()
	var aleros := Aleros.new()
	var pasto := Hierba.new()
	add_child(pasto)
	add_child(aleros)
	add_child(cables)
	var bichos := Bichos.new()
	add_child(bichos)
	var hojas := Hojarasca.new()
	add_child(hojas)
	if OS.has_environment("ESPEJO"): add_child(EspejoCalle.new())      # ESPEJO=1: los espejos de las esquinas reflejan
	for q: String in a[1].split(";"):
		var p := q.split(",")
		s.snap(float(p[1]), p[9] if p.size() > 9 else "clear")
		cam.fov = float(p[8]) if p.size() > 8 else 65.0
		cam.look_at_from_position(ShibuyaPlan.at(float(p[2]), float(p[3]), float(p[4])), ShibuyaPlan.at(float(p[5]), float(p[6]), float(p[7])))
		if p[0].begins_with("cable"):      # de cerca, mirando a lo largo del cable mas cercano a ese punto
			var l := Cables.cerca(cam.position, 90.0).filter(func(v: Array) -> bool: return not v[4] and v[0].distance_to(v[1]) > 14.0)
			l.sort_custom(func(x: Array, y: Array) -> bool: return Cables._lejos(x, cam.position) < Cables._lejos(y, cam.position))
			var d: Vector3 = (l[0][1] - l[0][0]).normalized()
			cam.look_at_from_position(Cables.punto(l[0], 0.3) + Vector3(-d.z, 0, d.x) * 0.9 - Vector3(0, 0.45, 0), Cables.punto(l[0], 0.3) + d * 3.0)
		s.spot = cam.position
		if p.size() > 11:      # ,parte a oscuras,semilla: corte de luz
			Corriente.poner(Vector2(float(p[10]), float(p[11])))
		if p.size() > 12:      # ,tifon 0 a 1: gente, viento y calles anegadas
			s.tifon = float(p[12])
			z.folk.tifon = s.tifon
			Riada.poner(float(p[12]))
			Viento.fuerza = 1.45 * s.tifon
		z.wet(s.wetness)
		z.world_hour(float(p[1]))
		z.noche = s.night
		if OS.has_environment("DIA") and z.obras: z.obras.dia(int(OS.get_environment("DIA")) + 7 * a[1].split(";").find(q))
		if OS.has_environment("FIESTA") and get_node_or_null("fiesta") == null:      # FIESTA=cultura: lo que se arma en la escuela del lugar
			var e: Dictionary = CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.type == "school" and v.front.distance_to(cam.position) < 80.0)[0]
			var ca := CampusWorld.new()
			var f := FiestaEscolar.new()
			f.name = "fiesta"
			add_child(f)
			ca.door = e.front
			ca.out = -Vector3(sin(e.yaw), 0, cos(e.yaw))
			for i in 4: await get_tree().physics_frame
			f.armar(OS.get_environment("FIESTA"), true, func(x: float, y: float) -> Vector3:
				var q2 := ca._lado(x, y)
				var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q2 + Vector3.UP * 1.4, q2 + Vector3.DOWN * 3.0, 1))
				return h.position if not h.is_empty() else q2)
			ca.free()
		if OS.has_environment("VERANO") and z.goteo:
			z.goteo.hora(2, 0.85)
			Models.aires(0.85)
		z.load_around(cam.position)
		z.folk.prime(cam.position, float(s.state.rain))
		Life.s.minutes = float(p[1]) * 60.0
		if z.paseadores == null:
			z.paseadores = Paseadores.new()
			z.add_child(z.paseadores)
			z.paseadores.setup(z.ward, z.graph)
		z.paseadores.llena(cam.position, float(s.state.rain))
		for i in 6 if p.size() < 10 or p[9] == "clear" else 16:
			get_viewport().disable_3d = i < 4
			clock += 1.0 if i < 4 else 0.02
			z.tick(0.05, clock, cam.position, float(s.state.rain))
			hojas.tick(0.05, cam.position, Vector3.INF, null, true, s.wetness, true)
			cables.tick(4.0, cam.position, s)
			pasto.lugar(ShibuyaPlan.cur.id, ShibuyaPlan.cur.origin)
			pasto.tick(cam.position, true, true)

			aleros.tick(9.0, cam.position, s, true)
			bichos.tick(0.6, cam.position, Vector3.ZERO, s, false, z.street.lamps(cam.position).map(func(x: Array) -> Array: return [x[1], 5.0]))
			s.follow(cam.global_transform, Vector3.ZERO, Vector3(cam.position.x, ShibuyaPlan.height(cam.position.x, cam.position.z), cam.position.z))
			await get_tree().process_frame
		print("#", p[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + p[0] + ".png")
		for i in int(OS.get_environment("TOMAS")):      # TOMAS=30: sigue filmando ese lugar, un cuadro por paso fijo
			clock += get_process_delta_time()
			z.tick(get_process_delta_time(), clock, cam.position, 0.0)
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_jpg(a[0] + "/%s_%03d.jpg" % [p[0], i], 0.93)
	get_tree().quit()

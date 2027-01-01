extends Node3D
## Vistas del pais sin el resto del mundo: -- <salida> <hora> x,z,alto,rumbo[,inclinacion] ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "contar":
		_contar(a[1].split_floats(","))
		return
	if OS.has_environment("Q"):      # Q=3: con oclusion, reflejo del agua y el aire del campo
		SaveSystem.data.settings.quality = int(OS.get_environment("Q"))
		GraphicsSettings.adaptive = false
		GraphicsSettings.apply()
	GraphicsSettings.level = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	if OS.has_environment("TOMA"): get_viewport().msaa_3d = Viewport.MSAA_4X
	var sky := WorldSky.new()
	add_child(sky)
	sky.set_process(false)
	sky.open = 1.0
	sky.env.sky.process_mode = Sky.PROCESS_MODE_QUALITY      # el del juego reparte la luz del cielo en muchos cuadros: con pocos, las sombras salen negras
	if OS.has_environment("LUNA"): sky.days = WorldSky.MOON_DAYS * 0.5 - 3.0      # luna llena, y la camara mira hacia ella
	sky.snap(float(a[1]), OS.get_environment("CLIMA") if OS.has_environment("CLIMA") else "clear")
	if not Life.s.has("index"): Life.new_game(3, {"name": "Prueba", "surname": "", "look": Look.default_look("f")}, "libre")
	Life.s["minutes"] = float(a[1]) * 60.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 7000.0
	cam.fov = 62
	cam.make_current()
	Oclusion.attach(cam)
	var aire := Ambiente.new()
	add_child(aire)
	aire.todo = true
	var cables := Cables.new()
	add_child(cables)
	var bichos := Bichos.new()
	add_child(bichos)
	var espejo := ReflejoAgua.new()
	espejo.env = sky.env
	espejo.agua = load("res://assets/materials/water.tres")
	add_child(espejo)
	var t0 := Time.get_ticks_msec()
	var m := PaisMundo.new()
	add_child(m)
	m.build()
	if OS.has_environment("BARRIO"):      # con ese lugar puesto, para ver como empalma con el campo
		CityPlan.ensure()
		ShibuyaPlan.use(OS.get_environment("BARRIO"))
		var zona := ShibZone.new()
		add_child(zona)
		zona.begin(self, false)
		zona.map.unido = true      # sin el horizonte de utileria, que tapa el campo
		zona.work(INF)
		m.cargados([OS.get_environment("BARRIO")])
	print("datos ", Time.get_ticks_msec() - t0, " ms")
	for i in range(2, a.size()):
		var q := a[i].split_floats(",")
		var p := Vector3(q[0], 0, q[1])
		if a[i].begins_with("@"):      # @sitio,adelante,costado,alto,giro,inclinacion : en el marco del sitio
			var e := a[i].substr(1).split(",")
			for s: Dictionary in Pais.sitios + Paradores.lista:
				if s.id == e[0]:
					var f := Vector2(s.f[0], s.f[1])
					var l := Vector2(s.o[0], s.o[2]) + f * float(e[1]) + Vector2(-f.y, f.x) * float(e[2])
					q = PackedFloat64Array([l.x, l.y, float(e[3]), rad_to_deg(atan2(f.x, -f.y)) + float(e[4]), float(e[5])])
					p = Vector3(l.x, 0, l.y)
		p.y = maxf(Pais.suelo(p.x, p.z), Pais.nivel(p.x, p.z) if Pais.hay_agua(p.x, p.z) else -999.0) + q[2]
		t0 = Time.get_ticks_msec()
		get_viewport().disable_3d = true      # mientras se arma no hace falta dibujar
		m.build_now(p)
		var t1 := Time.get_ticks_msec()
		while not m._tapa_hilo.is_empty() or not m._hilo.is_empty():
			m._recoger(1000)
			await get_tree().process_frame
		m._relevo()
		cam.position = p
		cam.rotation = Vector3(deg_to_rad(q[4] if q.size() > 4 else -4.0), deg_to_rad(-q[3]), 0)
		if OS.has_environment("LUNA"): cam.rotation.y = atan2(-sky.moon_dir.x, -sky.moon_dir.z)
		sky.follow(cam.global_transform, Vector3.ZERO, p)
		sky.refresh()
		get_viewport().disable_3d = false
		for k in int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 9:
			aire.tick(1.0, cam.global_transform, sky, true)
			cables.tick(4.0, cam.position, sky)
			bichos.tick(0.6, cam.position, Vector3.ZERO, sky, true, [])
			sky.follow(cam.global_transform, Vector3.ZERO, p)
			await get_tree().process_frame
		Arroyo._t = 0.0      # piedras que desvian la corriente; CRECIDA=1: despues de un temporal
		if OS.has_environment("CRECIDA"): Arroyo.crecida = float(OS.get_environment("CRECIDA"))
		Arroyo.tick(0.0, p, 0.0)
		await get_tree().process_frame
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		if DisplayServer.get_name() != "headless": get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i - 2])
		if OS.has_environment("CERCA"):      # que hay a menos de tantos metros: CERCA=12
			for n: Node in m.find_children("*", "GeometryInstance3D", true, false):
				if n is MultiMeshInstance3D and n.multimesh:
					for u in n.multimesh.instance_count:
						var w: Vector3 = n.global_transform * n.multimesh.get_instance_transform(u).origin
						if Vector2(w.x - p.x, w.z - p.z).length() < float(OS.get_environment("CERCA")): print("CERCA ", n.get_path(), " ", w.snapped(Vector3.ONE * 0.1), " ", (n.multimesh.mesh.get_aabb().size).snapped(Vector3.ONE * 0.1))
		if OS.has_environment("OLA"):      # pisadas hacia el agua y la ola que va y viene: OLA=cuadros
			var hu := Huellas.new()
			add_child(hu)
			var ad := -cam.global_basis.z
			ad = Vector3(ad.x, 0, ad.z).normalized().rotated(Vector3.UP, -0.05)
			for k in 34:
				var w := p + ad * (1.6 + k * 0.62)
				var g := Vector2(w.x - Pais.x0, w.z - Pais.z0) / 4.0      # la altura de la malla del suelo, que va cada 4 m
				var e := g.floor()
				var al := func(i: int, j: int) -> float: return Pais.height(Pais.x0 + (e.x + i) * 4.0, Pais.z0 + (e.y + j) * 4.0, 4.0)
				g -= e
				w.y = lerpf(lerpf(al.call(0, 0), al.call(1, 0), g.x), lerpf(al.call(0, 1), al.call(1, 1), g.x), g.y) + 0.01
				if w.y > Pais.nivel(w.x, w.z): hu.pisada(w, atan2(ad.x, ad.z) + PI, Vector3.UP, "sand", 0.0, false, 1.2)
			for f in int(OS.get_environment("OLA")):
				for u in 6: hu.tick(0.125, 0.0) if u % 2 else Oleaje.tick(0.25, 0.0)      # tres cuartos de segundo por cuadro
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_ola_%03d.jpg" % [a[0], f], 0.9)
		if OS.has_environment("FAUNA"):      # garzas, libelulas, peces y alguien parado tres metros adelante
			var fa := Fauna.new()
			add_child(fa)
			var ad2 := Vector3(-cam.global_basis.z.x, 0, -cam.global_basis.z.z).normalized()
			Life.s["minutes"] = 1440.0 * 100.0 + float(a[1]) * 60.0
			while Life.season() != 3: Life.s.minutes += 1440.0
			var hu2 := Human.create(StoryRun.look_of("akari").duplicate(true))
			add_child(hu2)
			hu2.position = p + ad2 * 4.2 + ad2.cross(Vector3.UP) * 0.7
			hu2.position.y = Pais.suelo(hu2.position.x, hu2.position.z)
			hu2.rotation.y = atan2(ad2.x, ad2.z) + 0.5
			hu2.play("walk")
			GraphicsSettings.look = 2
			if q.size() > 5: cam.fov = q[5]
			fa.tick(0.6, cam.position, hu2.position, 0.45, 1.4, sky, true)
			fa._garzas.clear()
			for u in 80:
				var l2 := p + ad2.rotated(Vector3.UP, sin(u * 7.0) * 0.45) * (20.0 + u * 0.3)
				var g2 := Fauna.sirve(l2.x, l2.z)
				if g2.is_finite() and fa._garzas.size() < 3 and fa._garzas.all(func(z: Array) -> bool: return z[0].distance_to(g2) > 3.0): fa._garzas.append([g2, u * 1.3, u * 0.17, -1.0, Vector3.ZERO, 0.0, 0.5 * u])
			print("garzas ", fa._garzas.size(), " peces ", fa._peces.size(), " agua ", Pais.mojado(hu2.position.x, hu2.position.z))
			for f in 12:
				fa.tick(0.12, cam.position, hu2.position, 0.45, 1.4, sky, true)
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_fauna_%d.jpg" % [a[0], i - 2], 0.93)
			fa.queue_free()
			hu2.queue_free()
		if OS.has_environment("ESTELA"):      # un camion que pasa a 80 km/h, tres metros adelante de la camara: antes y durante
			for q2 in 2:
				var ad := -cam.global_basis.z
				var la := cam.global_basis.x
				var c2 := p + ad * 4.5
				if q2 == 1: aire._pasto.estela([Vector4(c2.x - la.x * 1.5, Pais.suelo(c2.x, c2.z), c2.z - la.z * 1.5, 4.5), Vector4(la.x, la.z, 1.8, 1.2), Vector4.ZERO, Vector4.ZERO])
				for f in 2: await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_estela_%d.jpg" % [a[0], q2], 0.92)
		var cu := {}
		for c: Vector3i in m._nodos:
			var ky := "%d%s%s" % [c.z, "v" if m._nodos[c].node.visible else "-", "*" if m._viejos.has(c) else ""]
			cu[ky] = cu.get(ky, 0) + 1
		print(cu)
		print("vista ", i - 2, " armado ", t1 - t0, " ms  casilleros ", m._nodos.size(), " dibujos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


## Cuanto se siembra y cuanto tarda cada tamaño de casillero: -- contar x,z
func _contar(q: PackedFloat64Array) -> void:
	Pais.ensure()
	for u in range(200, 900, 60):      # a lo largo de la mirada de la vista alta
		var x := q[0] + u * sin(deg_to_rad(60.0))
		var y := q[1] - u * cos(deg_to_rad(60.0))
		print(u, " ", Pais.bioma(x, y), " alto ", snappedf(Pais.height(x, y), 0.1), " nivel ", snappedf(Pais.nivel(x, y), 0.1), " agua ", Pais.hay_agua(x, y), " orilla ", Pais.orilla(x, y), " placa ", (Pais.placa(x, y, 7.0) as Dictionary).id if Pais.placa(x, y, 7.0) != null else "", " ruta ", snappedf(Pais.ruta(x, y).x, 0.1))
	var d := PaisDetalle.new()
	d.preparar()
	for id: String in d.mallas:
		var m: Mesh = d.mallas[id]
		var n := 0
		for s in m.get_surface_count():
			n += m.surface_get_array_index_len(s) / 3
		print("malla ", id, " ", n, " tri  ", m.get_surface_count(), " sup  ", m.get_aabb().size.snapped(Vector3.ONE * 0.1))
	for z in 4:
		var s: float = PaisMundo.LADO[z]
		var c := Vector2(floorf((q[0] - Pais.x0) / s), floorf((q[1] - Pais.z0) / s))
		var e := {}
		var t := Time.get_ticks_usec()
		d.sembrar(Rect2(Pais.x0 + c.x * s, Pais.z0 + c.y * s, s, s), z, e)
		var n := {}
		for id: String in e.lejos:
			n[id] = e.lejos[id].size() / 16
		print("tam ", s, "  ", (Time.get_ticks_usec() - t) / 1000, " ms  ", n)
	get_tree().quit()

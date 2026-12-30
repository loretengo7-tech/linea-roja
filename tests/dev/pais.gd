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
	sky.snap(float(a[1]), OS.get_environment("CLIMA") if OS.has_environment("CLIMA") else "clear")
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
	print("datos ", Time.get_ticks_msec() - t0, " ms")
	for i in range(2, a.size()):
		var q := a[i].split_floats(",")
		var p := Vector3(q[0], 0, q[1])
		if a[i].begins_with("@"):      # @sitio,adelante,costado,alto,giro,inclinacion : en el marco del sitio
			var e := a[i].substr(1).split(",")
			for s: Dictionary in Pais.sitios:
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
		sky.follow(cam.global_transform, Vector3.ZERO, p)
		sky.refresh()
		get_viewport().disable_3d = false
		for k in int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 9:
			aire.tick(1.0, cam.global_transform, sky, true)
			cables.tick(4.0, cam.position, sky)
			bichos.tick(0.6, cam.position, Vector3.ZERO, sky, true, [])
			sky.follow(cam.global_transform, Vector3.ZERO, p)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i - 2])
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

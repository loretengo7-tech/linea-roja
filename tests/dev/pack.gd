extends Node
## Fondos del pack: el muelle del menu con distintos personajes, lunas y cantidad de luces. -- carpeta archivo.json   (con --fixed-fps 24)
## {n, luces, cam: [x,y,z], mira: [x,y,z], fov, gente: [[id, x, z, giro en grados, gesto, cara, mira: 0 camara 1 mar 2 frente]], lunas: {nombre: 0..1}, video: segundos}
func _ready() -> void:
	RenderingServer.render_loop_enabled = false      # va con --fixed-fps
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 3
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(a[1])):
		var m := MenuStage.new()
		m.parado = true
		m.luces = int(e.get("luces", 6))
		add_child(m)
		m.set_process(false)
		m.akari.visible = false
		m.akari.position.x = 60.0
		for g: Array in e.gente:
			var h := Human.create((StoryRun.look_of("akari") if g[0] == "akari" else Gente.look(g[0])).duplicate(true), true)
			m.add_child(h)
			h.position = Vector3(g[1], 0, g[2])
			h.rotation.y = deg_to_rad(g[3])
			var r := Rostro.en(h)
			r.poner(g[5], 1.0, 0.01)
			r.mira = [m.cam, Vector3(-9.0, 3.5, -60.0), null][int(g[6])]
			Cuerpo.en(h).fuerza = 1.0
			var v := Vuelo.en(h)
			v.fuerza = 1.6
			v.viento = Vector3(-2.1, 0.12, 0.5)
			if g[4] != "": h.knows(g[4])
			h.play(g[4] if g[4] != "" else "idle", 1.0, 0.0)
		var luz := DirectionalLight3D.new()      # solo para la gente: el resto de la escena queda como en el menu
		luz.light_cull_mask = 2
		luz.light_energy = float(e.get("luz", 0.55))
		luz.light_color = Color(1.0, 0.93, 0.88)
		m.add_child(luz)
		luz.look_at_from_position(Vector3(-3.0, 4.0, 6.0), Vector3.ZERO)
		for h: Node in m.find_children("*", "GeometryInstance3D", true, false):
			var q := h
			while q and not q is Human: q = q.get_parent()
			if q: h.layers |= 2
		m.cam.fov = e.fov
		m.cam.look_at_from_position(Vector3(e.cam[0], e.cam[1], e.cam[2]), Vector3(e.mira[0], e.mira[1], e.mira[2]))
		for i in int(e.get("espera", 60)): await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		if e.has("video"):
			m.roja(e.lunas.values()[0])
			for i in int(float(e.video) * 24.0):
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [a[0], e.n, i], 0.96)
		else:
			for i in 4: await get_tree().process_frame
			get_tree().paused = true
			for k: String in e.lunas:
				m.roja(e.lunas[k])
				for i in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [a[0], e.n, k])
			get_tree().paused = false
		RenderingServer.render_loop_enabled = false
		print("#listo ", e.n)
		m.queue_free()
		await get_tree().process_frame
	get_tree().quit()

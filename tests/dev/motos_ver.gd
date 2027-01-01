extends Node3D
## Motos de cerca: -- archivo.png columnas vista id,id,...   (vista: lado, tres, atras, arriba, calle, frente). GIRO=radianes QUIEN=akari ESTILO=... ; con QUIEN tambien: mano, cola, ojo, casco, casco2; CASCO=1 se lo pone
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	var s := WorldSky.new()
	add_child(s)
	var post := PostFX.new()
	add_child(post)
	post.sun = s.sun
	var cam := Camera3D.new()
	add_child(cam)
	post.camera = cam
	cam.near = 0.04
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	(piso.mesh as PlaneMesh).size = Vector2(400, 400)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.42, 0.42, 0.43)
	piso.material_override = g
	add_child(piso)
	s.snap(float(OS.get_environment("HORA")) if OS.has_environment("HORA") else 10.0, "clear")
	var hoja: Image
	var azar := RandomNumberGenerator.new()
	var ids := a[3].split(",")
	var col := int(a[1])
	for i in ids.size():
		var n: Node3D
		if a[2].begins_with("calle") or OS.has_environment("CALLE"):
			var m := MeshInstance3D.new()
			m.mesh = TrafficKit.mesh(ids[i])
			n = m
			m.lod_bias = 4.0
			add_child(n)
			m.set_instance_shader_parameter("paint", TrafficKit.paint(i + 1))
			if OS.has_environment("QUIEN"):      # como la lleva alguien del transito
				var q := Node3D.new()
				n.add_child(q)
				var h := Human.create(Look.de_moto(azar), true)
				q.add_child(h)
				h.wear_helmet(Color(0.6, 0.04, 0.03) if i % 2 == 0 else Color(0.02, 0.02, 0.025))
				TrafficKit.monta(h, ids[i], Transform3D.IDENTITY)
		else:
			var v := VehicleVisual.new()
			add_child(v)
			v.setup(VehicleRegistry.config(ids[i]))
			v.apply_custom({})
			n = v
			if OS.has_environment("QUIEN"): v.seat_driver(Human.create(_quien(OS.get_environment("QUIEN")), false))
			if OS.has_environment("CASCO"): v.driver.wear_helmet(Color(0.6, 0.04, 0.03))      # como lo lleva quien juega
			if OS.has_environment("GIRO"):
				for k in 2: v.pose_wheel(k, 0.0, float(OS.get_environment("GIRO")), 0.0)
		var H := 0.62 if not OS.has_environment("QUIEN") else 0.8
		var p: Array = {"lado": [Vector3(6, H, 0), Vector3(0, H, 0)], "tres": [Vector3(3.0, 1.7, -3.4), Vector3(0, H - 0.05, 0)], "atras": [Vector3(-2.6, 1.6, 3.6), Vector3(0, H, 0)], "arriba": [Vector3(0.01, 6.5, 0), Vector3(0, 0, 0)], "calle": [Vector3(3.0, 1.7, -3.4), Vector3(0, H, 0)], "frente": [Vector3(0.0, 1.0, -6.0), Vector3(0, H, 0)], "mano": [Vector3(1.5, 1.75, -0.9), Vector3(0.28, 0.95, -0.25)], "cola": [Vector3(0.9, 1.0, 3.2), Vector3(0, 0.95, 0.2)], "ojo": [Vector3.ZERO, Vector3.FORWARD], "casco": [Vector3(2.2, 1.6, -0.9), Vector3(0, 1.3, -0.15)], "casco2": [Vector3(-1.5, 1.9, 1.9), Vector3(0, 1.3, -0.15)]}[a[2]]
		cam.fov = 76.0 if a[2] == "ojo" else float(OS.get_environment("FOV")) if OS.has_environment("FOV") else (21.0 if not OS.has_environment("QUIEN") else 28.0)
		cam.look_at_from_position(p[0], p[1], Vector3.UP if a[2] != "arriba" else Vector3.FORWARD)
		if a[2] == "ojo": (n as VehicleVisual).set_interior_view(true)
		for f in (14 if not OS.has_environment("QUIEN") else 60):
			s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			if a[2] == "ojo": cam.transform = Transform3D(Basis(Vector3.RIGHT, -(n as VehicleVisual).baja_vista()), (n as VehicleVisual).ojo())
			RenderingServer.render_loop_enabled = f > (9 if not OS.has_environment("QUIEN") else 55)
			await get_tree().process_frame
		var im := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		im.convert(Image.FORMAT_RGB8)
		if hoja == null: hoja = Image.create(im.get_width() * col, im.get_height() * ceili(float(ids.size()) / col), false, Image.FORMAT_RGB8)
		hoja.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i % col * im.get_width(), i / col * im.get_height()))
		remove_child(n)
		n.queue_free()
	hoja.save_png(a[0])
	get_tree().quit()


## Un personaje por nombre: los de Gente.LISTA o los de la historia. PELO=largo_b le cambia el peinado, ROPA=f_urbana el conjunto.
func _quien(id: String) -> Dictionary:
	var l: Dictionary = Gente.look(id) if Gente.LISTA.has(id) else StoryRun.look_of(id).duplicate(true)
	if OS.has_environment("PELO"): l.a_hair = OS.get_environment("PELO")
	if OS.has_environment("ROPA"): l.a_body = OS.get_environment("ROPA")
	return l

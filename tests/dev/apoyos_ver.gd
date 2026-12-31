extends Node3D
## La mano que roza la pared y el sofa que se hunde: -- <carpeta>. Tambien mide si la palma queda en la pared.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false      # se dibuja solo para la foto; necesita --fixed-fps 60
	var dir: String = OS.get_cmdline_user_args()[0]
	Life.new_game(3, {"name": "Akari", "surname": "Vega", "look": Look.default_look("f")}, "libre")
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	var s := WorldSky.new()
	add_child(s)
	s.set_process(false)
	s.snap(10.5, "clear")
	for q: Array in [[Vector3(0, -0.5, 0), Vector3(60, 1, 60), "8a8074"], [Vector3(0.62, 1.5, 0), Vector3(0.2, 3, 40), "c8b8a0"]]:
		var b := StaticBody3D.new()
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		f.shape.size = q[1]
		b.add_child(f)
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.mesh.size = q[1]
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(q[2])
		m.material_override = mt
		b.add_child(m)
		add_child(b)
		b.position = q[0]
	var w := Walker.new()
	add_child(w)
	w.set_look(Life.s.look)
	w.place(Vector3(0.05, 0.05, 8), 0.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 45.0
	cam.current = true
	var peor := 0.0
	var mano: Mano = Mano.en(w.human)
	for i in 330:
		w.move = Vector2(0, 0.45)
		w.view_yaw = 0.0
		await get_tree().process_frame
		if i > 90 and mano._k >= 1.0:
			var sk := w.human.skeleton
			sk.force_update_all_bone_transforms()
		if i in [180, 200, 220]:
			var p := w.global_position
			cam.look_at_from_position(p + Vector3(-0.75, 1.35, -1.15), p + Vector3(0.25, 1.05, 0))
			await _foto("%s/mano_%d.png" % [dir, i])
	print("RES k ", mano._k, " lado ", mano._lado, " pared ", mano._pared, " vel ", w.speed, " anim ", w.human.current)
	var sofa := MeshInstance3D.new()
	sofa.mesh = Models.furn("sofa_3")
	add_child(sofa)
	sofa.position = Vector3(-5, 0, 0)
	var hu := Hundido.new()
	cam.look_at_from_position(Vector3(-4.0, 1.35, 2.0), Vector3(-5, 0.5, 0.1))
	w.visible = false
	await _foto(dir + "/sofa_0.png")
	w.visible = true
	w.pose("sit_relax", Vector3(-5, 0.46 - Doing.SEAT_Y, 0.12), PI)
	for i in 90:
		await get_tree().process_frame
		hu.tick(1.0 / 60.0, w)
	print("RES hundido ", hu.cuanto, " cadera ", hu._p)
	await _foto(dir + "/sofa_1.png")
	w.human.visible = false
	hu.cuanto = 0.05
	RenderingServer.global_shader_parameter_set("hunde", Vector4(hu._p.x, hu._p.y, hu._p.z, 0.085))
	await _foto(dir + "/sofa_2.png")
	get_tree().quit()


func _foto(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	get_tree().paused = true
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(n)
	get_tree().paused = false
	RenderingServer.render_loop_enabled = false

extends Node3D
## Un parador de ruta suelto, con su pedazo de campo y la ruta: -- <salida> <hora> <cual> x,z,alto,mirax,miraz,miray ... (en el marco del parador)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Prueba", "surname": "", "look": Look.default_look("f")}, "libre")
	Life.s["minutes"] = float(a[1]) * 60.0
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	Pais.ensure()
	var s := WorldSky.new()
	add_child(s)
	s.set_process(false)
	s.snap(float(a[1]), "clear")
	var d: Dictionary = Paradores.lista[int(a[2])]
	var m := Paradores.marco(d)
	var b := MeshBuffer.new()
	var c := Vector3(snappedf(d.o[0], 4.0), 0, snappedf(d.o[2], 4.0))
	for j in range(-24, 24):
		for i in range(-24, 24):
			var q: Array = []
			for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x := c.x + (i + e.x) * 4.0
				var z := c.z + (j + e.y) * 4.0
				q.append(Vector3(x, Pais.height(x, z), z))
			b.quad_pts(q[3], q[2], q[1], q[0], Vector2.ONE, Color("6f8f4c").srgb_to_linear())
	for i in Pais.pts.size() - 1:
		if Pais.sig[i] == 0 or Pais.pts[i].distance_to(c) > 140.0: continue
		var r := Pais.rumbo(i)
		var r2 := Pais.rumbo(i + 1)
		var n := Vector3(-r.z, 0, r.x).normalized() * Pais.ANCHO
		var n2 := Vector3(-r2.z, 0, r2.x).normalized() * Pais.ANCHO
		b.quad_pts(Pais.pts[i] - n, Pais.pts[i] + n, Pais.pts[i + 1] + n2, Pais.pts[i + 1] - n2, Vector2.ONE, Color("35373d").srgb_to_linear())
	var g := MeshInstance3D.new()
	g.mesh = ArrayMesh.new()
	(g.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.material_override = mt
	add_child(g)
	var p := Parador.new()
	p.sitio = d
	add_child(p)
	var t0 := Time.get_ticks_msec()
	await p.armar()
	print("RES armado ", Time.get_ticks_msec() - t0, " ms, nodos ", p.get_child_count())
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 60.0
	cam.current = true
	for l in p._luces: l.visible = float(a[1]) > 17.8 or float(a[1]) < 6.0
	for i in range(3, a.size()):
		var q := a[i].split_floats(",")
		cam.look_at_from_position(m * Vector3(q[0], q[2], q[1]), m * Vector3(q[3], q[5], q[4]))
		s.follow(cam.global_transform, Vector3.ZERO, cam.position)
		for k in 60: await get_tree().process_frame      # que lleguen los que atienden
		RenderingServer.render_loop_enabled = true
		for k in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i - 3])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

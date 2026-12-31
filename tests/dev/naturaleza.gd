extends Node3D
## Petalos sobre un auto, un banco y la ropa, o copos: -- <salida.png> <petalos|nieve|hojas> [cerca]. Con ESTILO=...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	Life.new_game(3, {"name": "Prueba", "surname": "Uno", "look": Look.default_look()}, "libre")
	Life.running = false
	var nieve := a[1] == "nieve"
	Life.s.minutes = 1440.0 * (5 if a[1] == "petalos" else 65) + 720.0
	for d in 120:
		if Life.season() == {"petalos": 1, "nieve": 0, "hojas": 3}[a[1]]: break
		Life.s.minutes += 1440.0
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	GraphicsSettings.look = 2
	var sky := WorldSky.new()
	add_child(sky)
	sky.snap(10.5, "snow" if nieve else "clear")
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	if a.size() > 2: cam.look_at_from_position(Vector3(0.75, 1.75, 2.7), Vector3(0.15, 1.42, 1.35))
	else: cam.look_at_from_position(Vector3(0.9, 2.0, 4.9), Vector3(0.55, 0.85, 0))
	for q: Array in [[Vector3(0, -0.1, 0), Vector3(60, 0.2, 60), Color(0.32, 0.32, 0.33)], [Vector3(-1.7, 0.225, 0.9), Vector3(1.7, 0.45, 0.5), Color(0.50, 0.33, 0.20)]]:
		var b := StaticBody3D.new()
		var m := MeshInstance3D.new()
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		(f.shape as BoxShape3D).size = q[1]
		m.mesh = BoxMesh.new()
		(m.mesh as BoxMesh).size = q[1]
		m.material_override = StandardMaterial3D.new()
		(m.material_override as StandardMaterial3D).albedo_color = q[2]
		b.add_child(f)
		b.add_child(m)
		add_child(b)
		b.position = q[0]
	add_child(Models.multi(Models.tree("sakura")[0], [Transform3D(Basis.IDENTITY, Vector3(-0.4, 0, -1.2))]))
	var auto := ["tsuki_coupe", Transform3D(Basis(Vector3.UP, 0.7), Vector3(2.6, 0, 0.2)), Color(0.05, 0.10, 0.30)]
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.use_colors = true
	mi.multimesh.use_custom_data = true
	mi.multimesh.mesh = TrafficKit.mesh(auto[0])
	mi.multimesh.instance_count = 1
	mi.multimesh.set_instance_transform(0, auto[1])
	mi.multimesh.set_instance_color(0, auto[2])
	add_child(mi)
	var hu := Human.create(StoryRun.look_of(OS.get_environment("QUIEN") if OS.has_environment("QUIEN") else "akari").duplicate(true))
	add_child(hu)
	hu.position = Vector3(0.15, 0, 1.35)
	hu.rotation.y = 0.35 + PI
	hu.play("idle")
	for k in 4: await get_tree().physics_frame
	var ho := Hojarasca.new()
	add_child(ho)
	Hojarasca.anota(Vector3(-0.4, 0, -1.2), "sakura", 1.0)
	ho.quietos = [auto]
	var po := Posado.new()
	add_child(po)
	for i in 420:
		if not nieve: ho.tick(0.016, cam.position, Vector3.INF, null, true, 0.0, true)
		po.tick(0.05 if nieve else 0.15, hu, [] if nieve else ho.copa(hu.position), 1.0 if nieve else 0.0, 1.0, 0.0)
		if i % 3 == 0: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		sky.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
		po.tick(0.016, hu, [], 0.0, 1.0, 0.0)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	print("posados ", po._q.size(), "  sitios ", po._sitios.size())
	get_tree().quit()

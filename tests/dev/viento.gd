extends Node3D
## Una hilera de arboles con ropa tendida y pasto, sin ciudad: -- <carpeta> <clima> [cuadros]. Con ESTILO=... Saca un cuadro cada 1/30 s para ver pasar las rafagas.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	var sky := WorldSky.new()
	add_child(sky)
	sky.snap(15.5, a[1])
	if OS.has_environment("NIEVE"): RenderingServer.global_shader_parameter_set("shib_snow", float(OS.get_environment("NIEVE")))
	var cam := Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	cam.look_at_from_position(Vector3(-6.5, 2.3, 9.0), Vector3(4.5, 3.4, -5.0))
	for q: Array in [[Vector3(0, -0.1, 0), Vector3(160, 0.2, 120), Color(0.30, 0.31, 0.30)], [Vector3(10, 4, -9.5), Vector3(90, 8, 1), Color(0.78, 0.74, 0.68)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[1]
		var t := StandardMaterial3D.new()
		t.albedo_color = q[2]
		b.material = t
		m.mesh = b
		m.position = q[0]
		add_child(m)
	var xs := {}
	var ids := ["zelkova", "ginkgo", "sakura", "momiji"]
	for i in 14:
		for k in 2:
			var id: String = ids[(i / 2) % ids.size()]
			if not xs.has(id): xs[id] = []
			xs[id].append(Transform3D(Basis(Vector3.UP, i * 2.1 + k).scaled(Vector3.ONE * (0.9 + 0.05 * (i % 3))), Vector3(-9 + i * 7.0, 0, -5.0 - k * 15.0)))
	for id: String in xs:
		for me: Mesh in [Models.tree(id)[0]]: add_child(Models.multi(me, xs[id]))
	var ropa := []
	for i in 6: ropa.append(Transform3D(Basis.IDENTITY, Vector3(-4.5 + i * 3.4, 3.2 if i % 2 else 5.4, -9.0)))
	ropa.append(Transform3D(Basis.IDENTITY, Vector3(-3.2, 2.3, 3.0)))
	add_child(Models.multi(Models.roji("ropa"), ropa))
	for f in 40: await get_tree().process_frame
	for f in int(a[2]) if a.size() > 2 else 150:
		sky.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], f], 0.92)
	get_tree().quit()

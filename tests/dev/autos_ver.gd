extends Node3D
## -- carpeta hora clima nombre "x,y,z,hx,hy,hz,fov;C3;..."   (C3: sentado en el tercero de los propios) Autos con la luz del juego: el transito en z = 0 (cada 4 m) y los que se manejan en z = 12.
func _ready() -> void:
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
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	(piso.mesh as PlaneMesh).size = Vector2(400, 400)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.13, 0.13, 0.135)
	g.roughness = 0.9
	piso.material_override = g
	add_child(piso)
	var luz := 1.0 if float(a[1]) > 18.5 or float(a[1]) < 6.0 else 0.0
	var i := 0
	TrafficKit.mesh("koto_kei")
	for id: String in TrafficKit._m:
		var xf := Transform3D(Basis(Vector3.UP, 0.35), Vector3(i * 4.2, 0, 0))
		add_child(Models.multi(TrafficKit.mesh(id), [xf], [TrafficKit.paint(i)], [Color(0.0, luz, 0.0, 0.1)]))
		if TrafficKit.seat(id) != null:
			add_child(Models.multi(TrafficKit.driver(i % 4), [xf * (TrafficKit.seat(id) as Transform3D)]))
		print("TRANSITO ", i, " ", id)
		i += 1
	i = 0
	var mios := []
	for id: String in VehicleRegistry.all_ids():
		var v := VehicleVisual.new()
		add_child(v)
		v.setup(VehicleRegistry.config(id))
		v.position = Vector3(i * 4.6, 0, 12)
		v.rotation.y = 0.35
		mios.append(v)
		v.set_headlights(luz > 0.5, false)
		print("PROPIO ", i, " ", id)
		i += 1
	s.snap(float(a[1]), a[2])
	var n := 0
	if OS.has_environment("NIVEL"): GraphicsSettings.level = int(OS.get_environment("NIVEL"))
	for v: String in a[4].split(";"):
		if v.begins_with("C"):
			var u: VehicleVisual = mios[int(v.substr(1))]
			u.set_interior_view(true)
			cam.fov = 62.0
			cam.global_transform = u.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.055), u.config.cockpit_camera)
		else:
			var q := v.split_floats(",")
			cam.fov = q[6]
			cam.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
		for f in 5:
			s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			if OS.has_environment("RAYO"):      # un relampago quieto delante de la camara
				s._flash = 0.95
				s._rayo = Vector3(-cam.global_basis.z.x, -cam.global_basis.z.z, float(OS.get_environment("RAYO")))
				s.refresh()
				s._destello()
				s._t = 9.0
				s._flash = 0.0
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s%d.png" % [a[0], a[3], n])
		n += 1
	get_tree().quit()

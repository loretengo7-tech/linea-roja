extends Node3D
## Un auto de cerca: -- carpeta nombre id hora clima vista;vista...   (vista: C = desde adentro, C+giro, o x,y,z,mx,my,mz,fov). GOLPES="x,z,fuerza;..." GIRO=radianes HOJAS=0..1 QUIEN=1
func _ready() -> void:
	RenderingServer.render_loop_enabled = false      # solo se dibujan los cuadros de cada foto (necesita --fixed-fps)
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("NIVEL")) if OS.has_environment("NIVEL") else 2
	SaveSystem.data.settings.mirrors = true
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
	g.albedo_color = Color(0.16, 0.16, 0.165)
	piso.material_override = g
	add_child(piso)
	for i in (5 if a[5].contains("C") else 0):
		var otro := VehicleVisual.new()
		add_child(otro)
		otro.setup(VehicleRegistry.config(["taxi_neo", "hana_5", "nido_van", "fuji_22", "titan_truck"][i]))
		otro.position = Vector3([-3.4, 3.4, -3.6, 3.6, 0.0][i], 0, [9.0, 13.0, 19.0, 8.0, 26.0][i])
	var v := VehicleVisual.new()
	v.hojas_vidrio = float(OS.get_environment("HOJAS")) if OS.has_environment("HOJAS") else 0.0
	add_child(v)
	v.setup(VehicleRegistry.config(a[2]))
	if OS.has_environment("QUIEN"): v.seat_driver(Human.create(StoryRun.look_of(OS.get_environment("QUIEN") if OS.get_environment("QUIEN").length() > 1 else "akari").duplicate(true), false))
	if v.driver: print("GOLPE manos ", v._manos, " huesos ", v.driver.skeleton.get_bone_count(), " ve ", v.driver.is_visible_in_tree(), v.driver.position)
	if OS.has_environment("GOLPES"):
		for q: String in OS.get_environment("GOLPES").split(";"):
			var d := q.split_floats(",")
			seed(3)
			print("GOLPE ", v.golpear(Vector3(-d[0], 0, -d[1]), d[2]))
	var giro := float(OS.get_environment("GIRO")) if OS.has_environment("GIRO") else 0.0
	s.snap(float(a[3]), a[4])
	var n := 0
	for q: String in a[5].split(";"):
		if q.contains("@"):
			giro = float(q.get_slice("@", 1))
			q = q.get_slice("@", 0)
		var dentro := q.begins_with("C")
		v.set_interior_view(dentro)
		if dentro:
			cam.fov = 64.0
			cam.global_transform = v.global_transform * Transform3D(Basis(Vector3.UP, float(q.substr(1))) * Basis(Vector3.RIGHT, -0.055), CabinaPropia.ojo(v.config))
		else:
			var p := q.split_floats(",")
			cam.fov = p[6]
			cam.look_at_from_position(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]))
		if dentro and OS.has_environment("ZOOM"):      # de cerca, a las manos
			var z := OS.get_environment("ZOOM").split_floats(",")
			cam.fov = z[2]
			cam.rotate_object_local(Vector3.UP, z[0])
			cam.rotate_object_local(Vector3.RIGHT, z[1])
		if is_instance_valid(v._manos): v._manos.giro = giro
		if v._column: v._column.basis = Basis(v._axis, giro)
		if v._puesto and dentro and v._puesto.volante: v._puesto.volante.basis = Basis(Vector3.RIGHT, -0.42) * Basis(Vector3.BACK, giro)
		if v._puesto and dentro:
			v._puesto.sopla(0.0, 6.0, s.wetness)
			v._puesto.marca(27.8, 4300, 7500, 4, false)
		if OS.has_environment("SOLO"):      # sin carroceria: la cabina y quien maneja
			for m: Node3D in v.get_node("Body").get_children(): m.visible = m.get_index() >= v._primera_cabina
		for f in 40:
			s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			RenderingServer.render_loop_enabled = f > 34
			await get_tree().process_frame
		if is_instance_valid(v._manos): print("GOLPE corto ", v._manos.corto, " hundido ", v._manos.hundido, " piernas ", v._manos._piernas, " k ", v.driver.scale.y)
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], a[1], n])
		RenderingServer.render_loop_enabled = false
		n += 1
	get_tree().quit()

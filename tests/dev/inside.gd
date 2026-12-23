extends Node3D
## -- salida plantilla[:estilo[:semilla]]|tipo x,y,z x,y,z hora [fov] [x,y,z x,y,z ...]   (cada par extra suma una captura: salida_2.png, ...)
func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.apply()
	CityPlan.ensure()
	ShibuyaPlan.ensure()
	var id := a[1]
	var w := a[1].split(":")
	var p := {}
	var recs := []
	if HomePlans.has(w[0]):
		p = HomePlans.plan(w[0], w[1] if w.size() > 1 else "", int(w[2]) if w.size() > 2 else 1)
		var t := Time.get_ticks_usec()
		recs = HomeFurnish.make(p.grid, p.style, p.seed)
		print("#amueblar ", (Time.get_ticks_usec() - t) / 1000, " ms, ", recs.size(), " muebles, ", p.grid.area(), " m2")
	elif w[0] == "shib":      # shib:<tema o nombre>
		var key := a[1].substr(5)
		for v: Dictionary in ShibuyaPlan.data.venues:
			if v.tema == key or v.nombre == key:
				p = ShibShops.plan(v)
				print("#", v.nombre, " ", v.w, "x", v.d)
				break
		recs = Interior.to_records(p.base)
	else:
		for v: Dictionary in CityPlan.venues.values():
			if v.type == a[1]:
				p = InteriorPlans.shop(v)
				id = v.id
				break
		recs = Interior.to_records(p.base)
	var n := Interior.new()
	add_child(n)
	var t0 := Time.get_ticks_usec()
	n.setup(id, p, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)))
	var t1 := Time.get_ticks_usec()
	n.furnish(recs)
	var t2 := Time.get_ticks_usec()
	n.settle()
	print("#setup %d ms, furnish %d ms, armado %d ms" % [(t1 - t0) / 1000, (t2 - t1) / 1000, (Time.get_ticks_usec() - t2) / 1000])
	for e: Array in p.get("staff", []) + p.get("guests", []):
		var r := RandomNumberGenerator.new()
		r.seed = hash(e)
		var h := Human.create(Look.random_look(r, e[3] if e in p.get("staff", []) else ""), true)
		add_child(h)
		var gu: bool = e in p.get("guests", [])
		h.position = Vector3(e[0], 0.15 + (float(e[4]) if gu and e.size() > 4 else 0.0), e[1])
		h.rotation_degrees.y = float(e[2]) + 180.0
		h.play(e[3] if gu else e[4])
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(120, 120)
	g.mesh = pm
	g.material_override = StandardMaterial3D.new()
	g.material_override.albedo_color = Color(0.12, 0.14, 0.1)
	if not p.get("flat", false): add_child(g)
	var s := WorldSky.new()
	add_child(s)
	s.snap(float(a[4]), "clear")
	var cam := Camera3D.new()
	cam.fov = float(a[5]) if a.size() > 5 else 68.0
	add_child(cam)
	var k := 1
	for i in [2] + range(6, a.size() - 1, 2):
		cam.look_at_from_position(_v(a[i]), _v(a[i + 1]), Vector3.UP if absf((_v(a[i + 1]) - _v(a[i])).normalized().y) < 0.98 else Vector3.FORWARD)
		s.indoor = n.covered(cam.position)
		s.indoor_light = 1.0 if s.indoor else 0.0
		n.animate(cam.position, 0.3)
		for q in 14:
			s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			await get_tree().process_frame
		print("#draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_png(a[0] if k == 1 else a[0].replace(".png", "_%d.png" % k))
		k += 1
	get_tree().quit()

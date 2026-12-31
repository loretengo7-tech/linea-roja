extends Node3D
## -- salida plantilla[:estilo[:semilla]]|tipo x,y,z x,y,z hora [fov] [x,y,z x,y,z ...]   (cada par extra suma una captura: salida_2.png, ...)
func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
## "@living 0": desde la esquina 0-3 del primer ambiente de ese tipo ("@bed#1": el segundo) hacia la opuesta. O dos puntos x,y,z.
func _pair(p: Dictionary, a: String, b: String) -> Array:
	if not a.begins_with("@"):
		return [_v(a), _v(b)]
	var g: HomeGrid = p.grid
	var n := int(a.get_slice("#", 1)) if "#" in a else 0
	for r: Dictionary in g.rooms:
		if r.k == a.substr(1).get_slice("#", 0):
			if n > 0:
				n -= 1
				continue
			var c := Rect2(g.x0 + r.rect.position.x, g.z0 + r.rect.position.y, r.rect.size.x, r.rect.size.y)
			var u := c.grow(-0.45)
			var k := int(b)
			var q := [u.position, Vector2(u.end.x, u.position.y), u.end, Vector2(u.position.x, u.end.y)]
			var o: Vector2 = q[k % 4].lerp(q[(k + 2) % 4], 0.62)
			var y := g.floor_y(r.l) + 0.15
			return [Vector3(q[k % 4].x, y + 1.75, q[k % 4].y), Vector3(o.x, y + 0.75, o.y)]
	return [Vector3(0, 1.6, 0), Vector3(1, 1.5, 0)]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.apply()
	CityPlan.ensure()
	ShibuyaPlan.ensure()
	if OS.has_environment("ZONA"): ShibuyaPlan.use(OS.get_environment("ZONA"))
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
		for v: Dictionary in ShibuyaPlan.wards.shibuya.data.venues + ShibuyaPlan.wards.akihabara.data.venues + ShibuyaPlan.wards.tokio.data.venues + (ShibuyaPlan.data.venues if OS.has_environment("ZONA") else []):
			if v.tema == key or v.nombre == key:
				p = ShibShops.plan(v)
				print("#", v.nombre, " ", v.w, "x", v.d)
				break
		recs = Interior.to_records(p.base)
	else:
		for v: Dictionary in CityPlan.venues.values():
			if v.type == a[1] or v.id == a[1]:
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
	for e: Array in (p.get("staff", []) + p.get("guests", []) if not OS.has_environment("SOLO") else []):
		var r := RandomNumberGenerator.new()
		r.seed = hash(e)
		var h := Human.create(Look.random_look(r, e[3] if e in p.get("staff", []) else ""), true)
		n.add_child(h)
		var gu: bool = e in p.get("guests", [])
		h.position = Vector3(e[0], float(e[4]) if gu and e.size() > 4 else (float(e[5]) if not gu and e.size() > 5 else 0.0), e[1])
		h.rotation_degrees.y = float(e[2]) + 180.0
		if gu and e[3] == "run_slow":
			var cerca := 5.0
			for f: Dictionary in recs:
				var x := Interior.xf_of(f)
				if f.id == "treadmill" and x.origin.distance_to(Vector3(e[0], 0, e[1])) < cerca:
					cerca = x.origin.distance_to(Vector3(e[0], 0, e[1]))
					h.position = x * Vector3(0, 0.19, 0.12)
					h.rotation.y = x.basis.get_euler().y
					print("#cinta ", x.origin, " ", x.basis.get_euler().y)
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
	if OS.has_environment("BRISA"): Viento.brisa = float(OS.get_environment("BRISA"))
	var cam := Camera3D.new()
	cam.fov = float(a[5]) if a.size() > 5 else 68.0
	add_child(cam)
	var k := 1
	for i in [2] + range(6, a.size() - 1, 2):
		var pq := _pair(p, a[i], a[i + 1])
		if a[i] == "@cortina":      # de frente a una cortina, desde adentro (BRISA=0 a 1)
			for f: Dictionary in recs:
				if f.id == "curtain_open":
					var x := Interior.xf_of(f)
					pq = [x * Vector3(float(a[i + 1]), 1.5, 2.9), x * Vector3(0.0, 1.15, 0.0)]
					break
		cam.look_at_from_position(pq[0], pq[1], Vector3.UP if absf((pq[1] - pq[0]).normalized().y) < 0.98 else Vector3.FORWARD)
		s.indoor = n.covered(cam.position)
		s.indoor_light = 1.0 if s.indoor else 0.0
		n.animate(cam.position, 0.3)
		for q in (int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 14):
			s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			await get_tree().process_frame
		print("#draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_png(a[0] if k == 1 else a[0].replace(".png", "_%d.png" % k))
		k += 1
	if OS.has_environment("SOLO"):      # cuanto aporta cada parte
		for q: Node in n.find_children("*", "GeometryInstance3D", true, false) + find_children("*", "GeometryInstance3D", false, false) + s.find_children("*", "GeometryInstance3D", true, false):
			var was := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			(q as Node3D).visible = false
			for i in 2:
				await get_tree().process_frame
			var now := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			if was - now > 6000:
				print("#pesa ", was - now, " ", q.name, " ", q.get_parent().name, " ", (q as MeshInstance3D).mesh.get_faces().size() / 3 if q is MeshInstance3D and (q as MeshInstance3D).mesh else -1)
	get_tree().quit()

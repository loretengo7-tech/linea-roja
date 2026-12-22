extends Node3D
## -- salida plantilla|tipo x,y,z x,y,z hora [fov]
func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	CityPlan.ensure()
	var p := InteriorPlans.home(a[1])
	var id := a[1]
	if p.is_empty():
		for v: Dictionary in CityPlan.venues.values():
			if v.type == a[1]:
				p = InteriorPlans.shop(v)
				id = v.id
				break
	var n := Interior.new()
	add_child(n)
	n.setup(id, p, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)))
	n.furnish(Interior.to_records(p.base + p.extra))
	for e: Array in p.get("staff", []) + p.get("guests", []):
		var r := RandomNumberGenerator.new()
		r.seed = hash(e)
		var h := Human.create(Look.random_look(r, e[3] if e in p.get("staff", []) else ""), true)
		add_child(h)
		h.position = Vector3(e[0], 0.15, e[1])
		h.rotation_degrees.y = float(e[2]) + 180.0
		h.play(e[4] if e.size() > 4 else e[3])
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
	cam.look_at_from_position(_v(a[2]), _v(a[3]))
	s.indoor = n.contains(cam.position)
	for i in 14:
		s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
		await get_tree().process_frame
	print("#draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

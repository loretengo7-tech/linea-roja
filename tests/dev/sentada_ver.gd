extends Node3D
## Como queda sentada la gente en cada sofa, de costado: -- <carpeta> [corrimiento]. Mide cuanto se meten las pantorrillas en la malla.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Akari", "surname": "Vega", "look": Look.default_look("f")}, "libre")
	var s := WorldSky.new()
	add_child(s)
	s.set_process(false)
	s.snap(10.5, "clear")
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	var n := 0
	for id: String in Doing.SOFT.filter(func(q: String) -> bool: return a.size() < 2 or q in a[1].split(",")):
		if not Models.has_furn(id): continue
		var m := MeshInstance3D.new()
		m.mesh = Models.furn(id)
		add_child(m)
		var x := (n % 6) * 3.6
		var y := -(n / 6) * 2.2
		m.position = Vector3(x, y, 0)
		m.rotation.y = -0.9
		var q: Array = Doing.SEATS.get(id, [Doing.SEAT_Y, 0.12, [0.0]])
		var h := Human.create(Life.s.look, true)
		add_child(h)
		h.transform = Transform3D(Basis(Vector3.UP, m.rotation.y + PI), m.transform * Vector3(q[2][0], q[0] - Doing.SEAT_Y, q[1]))
		h.play("sit_relax")
		h.set_meta("sofa", id)
		n += 1
	if a.size() > 1: cam.look_at_from_position(Vector3(5.4, 1.4, 8.5), Vector3(5.4, -0.6, 0))
	else: cam.look_at_from_position(Vector3(9, 0.8 - (n / 6) * 1.1 + 1.5, 24), Vector3(9, 0.5 - (n / 6) * 1.1, 0))
	for i in 12: await get_tree().process_frame
	for h: Node in get_children():
		if not h is Human: continue
		var sk: Skeleton3D = h.skeleton
		var m := Models.furn(h.get_meta("sofa"))
		var tm := m.generate_triangle_mesh()
		var peor := 0.0
		var q: Array = Doing.SEATS.get(h.get_meta("sofa"), [Doing.SEAT_Y, 0.12, [0.0]])
		var xf: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3(q[2][0], q[0] - Doing.SEAT_Y, q[1])) * h.global_transform.affine_inverse()
		var t := ""
		for l: String in ["L", "R"]:
			for u: float in [0.25, 0.5, 0.75, 1.0]:
				var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 %s Calf" % l)).origin.lerp(sk.get_bone_global_pose(sk.find_bone("Bip01 %s Foot" % l)).origin, u)
				p = xf * p
				var r := tm.intersect_ray(p + Vector3(0, 0, 1.0), Vector3(0, 0, -1))      # desde adelante: hasta donde llega el sofa a esa altura
				if not r.is_empty(): peor = maxf(peor, (r.position as Vector3).z - p.z + 0.055)
			t += " %s z %.2f" % [l, (xf * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 %s Foot" % l)).origin)).z]
		print("RES %-18s se mete %.3f  asiento %s %s" % [h.get_meta("sofa"), peor, q, t])
	get_viewport().get_texture().get_image().save_png(a[0] + "/sentada.png")
	get_tree().quit()

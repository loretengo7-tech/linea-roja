extends Node3D
## Cuanto se va de lado a lado (y de adelante a atras) cada parte al avanzar derecho, en centimetros y grados. -- quien velocidad anim...
@onready var PASO := maxi(1, int(OS.get_environment("CADA")))      # cuadros entre fotos
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var v := float(a[1])
	var fotos := OS.get_environment("FOTOS")      # carpeta: de atras y de costado, de cerca, cada 4 cuadros
	var cam := Camera3D.new()
	if fotos != "":
		cam.fov = 32.0
		add_child(cam)
		cam.current = true
		var e := WorldEnvironment.new()
		e.environment = Environment.new()
		e.environment.background_mode = Environment.BG_COLOR
		e.environment.background_color = Color("6f86a3")
		e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
		add_child(e)
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = Vector3(-50, 150, 0)
		add_child(sol)
	for n: String in a.slice(2):
		var h := Human.create(StoryRun.look_of(a[0]).duplicate(true), false)
		add_child(h)
		Vuelo.en(h)
		var mel: Array = h.find_children("Melena", "", true, false)
		for q: String in OS.get_environment("PELO").split(",", false):      # para probar: rigidez y freno de las cadenas largas
			var sim: SpringBoneSimulator3D = mel[0].sim
			for c in sim.setting_count:
				if c < 2: sim.call("set_" + q.get_slice("=", 0), c, float(q.get_slice("=", 1)))
		if OS.get_environment("TOPES") != "":      # solo estos topes, por numero; los demas lejos
			for i in mel[0]._cuerpos.size():
				if not str(i) in OS.get_environment("TOPES"): mel[0]._cuerpos[i][0].radius = 0.001
		h.play(n, v / float(h.gait.get(n, 1.0)), 0.0)
		var sk := h.skeleton
		var pelo: Skeleton3D = null
		for s: Node in h.find_children("*", "Skeleton3D", true, false):
			if s.name == "Pelo": pelo = s
		var punta := {}
		if pelo:      # las colitas (cadenas largas), leidas despues de la fisica
			pelo.skeleton_updated.connect(func() -> void:
				for c in 60:
					var u := pelo.find_bone("p%d_5" % c)
					if u < 0: continue
					while pelo.get_bone_children(u).size() > 0: u = pelo.get_bone_children(u)[0]
					punta["pelo%d" % c] = h.global_transform.affine_inverse() * pelo.global_transform * pelo.get_bone_global_pose(u) * Vector3(0, -0.12, 0)
					punta["medio%d" % c] = h.global_transform.affine_inverse() * pelo.global_transform * pelo.get_bone_global_pose(pelo.find_bone("p%d_3" % c)).origin)
		var entra := {}      # cuanto se mete el eje de la colita en la manga (6 cm de radio, mas 2 de mechon), por cuadro
		var d := {}
		for f in 620:
			await get_tree().process_frame
			h.position.z -= v / 60.0
			if cam.is_inside_tree(): cam.global_position = h.global_position + [Vector3(0, 1.35, 1.9), Vector3(1.9, 1.35, 0.1), Vector3(-1.3, 1.45, 1.4), Vector3(0, 1.5, 3.6), Vector3(3.6, 1.1, 0)][int(OS.get_environment("VISTA"))]
			if cam.is_inside_tree(): cam.look_at(h.global_position + Vector3(0, 1.15 if OS.get_environment("VISTA") < "3" else 0.8, 0.05))
			if fotos != "" and f >= 239 and f < 239 + maxi(16, int(OS.get_environment("FOTOS_N"))) * PASO and (f - 239) % PASO == 0:
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [fotos, n, (f - 239) / PASO], 0.93)
				RenderingServer.render_loop_enabled = false
			if f < 240: continue
			var pt := {}
			if pelo:
				for l: String in ["L", "R"]:
					var ps := []
					for b: String in ["UpperArm", "Forearm", "Hand"]: ps.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 " + l + " " + b)).origin)
					var peor := 0.0
					for k: String in punta:
						var q: Vector3 = h.global_transform * punta[k]
						for i in 2: peor = maxf(peor, 0.08 - q.distance_to(Geometry3D.get_closest_point_to_segment(q, ps[i], ps[i + 1])))
					entra.get_or_add(l, []).append(peor * 100.0)
			for b: String in ["Pelvis", "Spine2", "Head"]:
				var g := h.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 " + b))
				pt[b] = g.origin
				var r := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 " + b))).basis * sk.get_bone_global_rest(sk.find_bone("Bip01 " + b)).basis.inverse()
				d.get_or_add("ladea " + b, []).append(rad_to_deg(atan2(r.y.x, r.y.y)))
				d.get_or_add("gira " + b, []).append(rad_to_deg(atan2(-r.z.x, -r.z.z)))
			if pelo:
				for k: String in punta: pt[k] = punta[k] - pt.Head
			for k: String in pt:
				d.get_or_add(k + " x", []).append(pt[k].x * 100.0)
				if k[0] in "pm": d.get_or_add(k + " z", []).append(pt[k].z * 100.0)
		var o := n + ": "
		for k: String in d: o += "%s %.1f (%.0f) | " % [k, d[k].max() - d[k].min(), d[k].reduce(func(x: float, y: float) -> float: return x + y) / d[k].size()]
		for l: String in entra: o += "manga %s: hasta %.1f cm, %d de %d cuadros | " % [l, entra[l].max(), entra[l].filter(func(x: float) -> bool: return x > 1.0).size(), entra[l].size()]
		print(o)
		if OS.get_environment("SERIE") != "":
			for k: String in ["Head x", "Spine2 x", "medio0 x", "pelo0 x", "pelo1 x", "medio0 z", "pelo0 z", "pelo1 z"]:
				var t := "  %-9s" % k
				for i in range(0, 63, 4): t += "%6.1f" % d[k][i]
				print(t)
		h.free()
	Life.delete_game(3)
	get_tree().quit()

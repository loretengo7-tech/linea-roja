extends Node3D
## Los pies en cuestas y escalones: cuanto se hunden o flotan con y sin Pies. -- [foto carpeta]
var bien := 0
var mal := 0
func ver(q: String, si: bool) -> void:
	if si: bien += 1
	else: mal += 1
	print("  ok    " if si else "  FALLA ", q)


func _caja(t: Transform3D, s: Vector3, c := "8a8d92") -> void:
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	(f.shape as BoxShape3D).size = s
	b.add_child(f)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = s
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(c)
	m.material_override = mt
	b.add_child(m)
	add_child(b)
	b.global_transform = t


func _suela(h: Human, l: String) -> float:      ## alto del pie sobre el piso que tiene debajo, menos lo que tiene parado en lo plano
	var p: Vector3 = h.get_meta(l, Vector3.INF)
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 1.2, 1))
	return p.y - r.position.y if r else 9.0


func _ready() -> void:
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var a := OS.get_cmdline_user_args()
	_caja(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), Vector3(4, 1, 6))
	_caja(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(16.0)), Vector3(6, -0.5, 0)), Vector3(4, 1, 6))
	_caja(Transform3D(Basis(Vector3.BACK, deg_to_rad(16.0)), Vector3(12, -0.5, 0)), Vector3(4, 1, 6))
	for i in 6: _caja(Transform3D(Basis.IDENTITY, Vector3(18, -0.5 + i * 0.16, 1.0 - i * 0.32)), Vector3(3, 1, 0.32), "b0a890" if i % 2 else "8a8d92")
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	l.shadow_enabled = true
	add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("5b7ea6")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("c8d4f0")
	add_child(we)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 32.0
	var alto := 0.0
	var punta := 0.0
	var casos := [["plano", Vector3(0, 0, 0)], ["cuesta de frente", Vector3(6, 0, 0)], ["cuesta de costado", Vector3(12, 0, 0)], ["escalera", Vector3(18, 0.48, -0.16)]]
	for q: Array in casos:
		var gente: Array[Human] = []
		var plano := 0.0
		for con in 2:
			var h := Human.create(StoryRun.look_of("akari"), true)
			add_child(h)
			await get_tree().physics_frame
			var p: Vector3 = q[1] + Vector3(con * 0.9 - 0.45, 0, 0)
			var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 2.0, 1))
			h.global_position = r.position
			Cuerpo.en(h).fuerza = 0.0
			if con: Pies.en(h).lejos = 99.0
			h.play("idle", 1.0, 0.0)
			var fin: SkeletonModifier3D = Cuerpo.en(h)      # la pose con los huesos ya corregidos solo se ve desde adentro
			fin.modification_processed.connect(func() -> void:
				h.set_meta("rodilla", h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 L Calf")).basis.get_rotation_quaternion())
				for s: String in ["L", "R"]:
					h.set_meta(s, h.skeleton.global_transform * h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 %s Foot" % s)).origin)
					h.set_meta(s + "p", h.skeleton.global_transform * h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 %s Toe0" % s)).origin))
			gente.append(h)
		c.position = q[1] + Vector3(-2.6, 1.7, -2.4) if q[0] == "cuesta de frente" else q[1] + Vector3(-1.4, 0.75, -3.2)
		c.look_at(q[1] + Vector3(0, 0.45, 0))
		for i in 60: await get_tree().physics_frame
		var e := [0.0, 0.0]
		if q[0] == "plano": alto = (_suela(gente[0], "L") + _suela(gente[0], "R")) * 0.5
		if q[0] == "plano": punta = (_suela(gente[0], "Lp") + _suela(gente[0], "Rp")) * 0.5
		for con in 2:
			for s: String in ["L", "R"]: e[con] = maxf(e[con], minf(absf(_suela(gente[con], s) - alto), absf(_suela(gente[con], s + "p") - punta)))
		if q[0] == "plano": ver("en lo plano no cambia nada (%.3f y %.3f)" % e, absf(e[0] - e[1]) < 0.004)
		else: ver("%s: de %.0f mm a %.0f mm" % [q[0], e[0] * 1000.0, e[1] * 1000.0], e[1] < 0.030 and e[1] <= e[0] + 0.004)
		if a.size():
			for i in 2: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], q[0].replace(" ", "_")])
		# caminando: que la rodilla no salte
		if q[0] != "plano":
			var h := gente[1]
			var ant := Quaternion.IDENTITY
			var peor := 0.0
			var hundido := 0.0
			var flota := 0.0
			var cuantos := 0
			var salto := 0
			var z0 := h.global_position.z
			for i in 200:
				h.play("n_walk")
				var p := h.global_position + Vector3(0, 0, -1.2 / 60.0)
				if absf(p.z - z0) > 1.0:
					p.z = z0 + 0.9
					salto = i      # vuelve a empezar la cuesta: esos cuadros no cuentan
				var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 2.0, 1))
				if r: h.global_position = Vector3(p.x, lerpf(h.global_position.y, r.position.y, 0.25), p.z)
				await get_tree().physics_frame
				var k: Quaternion = h.get_meta("rodilla")
				if i > 25 and i > salto + 12:
					var bajo := 9.0      # el que apoya es el mas bajo de los dos respecto de su piso
					for s: String in ["L", "R"]:
						var su := _suela(h, s) - alto
						hundido = maxf(hundido, -su)
						bajo = minf(bajo, absf(su))
						bajo = minf(bajo, absf(_suela(h, s + "p") - punta))      # o apoya la punta en el escalon de arriba
					flota += bajo
					cuantos += 1
				if i > 25 and i > salto + 12: peor = maxf(peor, ant.angle_to(k) * 60.0)
				ant = k
				if a.size() and i in [40, 55, 70]:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s_anda%d.png" % [a[0], q[0].replace(" ", "_"), i])
			ver("%s, caminando apoya: a %.0f mm del piso en promedio, se hunde %.0f mm como mucho" % [q[0], flota / cuantos * 1000.0, hundido * 1000.0], flota / cuantos < (0.045 if q[0] == "escalera" else 0.015) and hundido < 0.075)
			ver("%s, caminando la rodilla no salta (%.1f rad/s)" % [q[0], peor], peor < 16.0)
		for h in gente: h.queue_free()
	print("RESULTADO pies: %d bien, %d mal" % [bien, mal])
	get_tree().quit(1 if mal else 0)

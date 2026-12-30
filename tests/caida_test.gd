extends Node3D
## Gente que cae con fisica: contra el piso, contra una pared y sobre un cordon. -- carpeta [quien] ; sin pantalla solo mide.
var out := ""
var hs: Array[Human] = []

func _caja(p: Vector3, s: Vector3, c: Color) -> void:
	var b := StaticBody3D.new(); var f := CollisionShape3D.new(); f.shape = BoxShape3D.new(); f.shape.size = s; b.add_child(f)
	var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = s; m.material_override = StandardMaterial3D.new(); m.material_override.albedo_color = c; b.add_child(m)
	b.position = p; add_child(b)

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() else ""
	var w := WorldEnvironment.new(); w.environment = Environment.new(); w.environment.background_mode = Environment.BG_COLOR; w.environment.background_color = Color("b9c8de")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; w.environment.ambient_light_color = Color.WHITE; w.environment.ambient_light_energy = 0.6; add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 30, 0); l.shadow_enabled = true; add_child(l)
	var c := Camera3D.new(); c.fov = 42; add_child(c); c.position = Vector3(-5.4, 3.0, 6.6); c.look_at(Vector3(0, 0.4, 1.8)); c.current = true
	_caja(Vector3(0, -0.1, 0), Vector3(30, 0.2, 30), Color("8d939c")); _caja(Vector3(1.6, 0.6, 3.6), Vector3(2.0, 1.4, 0.3), Color("b07a5a")); _caja(Vector3(-2, 0.08, 3.0), Vector3(1.6, 0.16, 1.4), Color("a8adb5"))
	for i in 3:
		var h := Human.create(StoryRun.look_of(a[1]) if a.size() > 1 and i == 1 else Gente.look(["suzu", "momo", "ryo"][i]), true)
		add_child(h); h.position = Vector3(-2 + i * 1.8, 0, -1.5); h.play("u_walk", 1.0, 0.0); hs.append(h)
	await get_tree().create_timer(0.6).timeout
	var bien := 0; var mal := 0
	for i in 3:
		var ok := Caida.en(hs[i], Vector3(0.4 * (i - 1), 0, [5.0, 8.0, 7.0][i])); hs[i].play("u_knock", 1.0, 0.1)
		if ok: bien += 1
		else: mal += 1; printerr("FALLA no cae ", i)
	var min_y := 9.0; var dobla := 0.0; var estira := 0.0; var cadera := 0.0
	for n in 330:
		await get_tree().process_frame
		if out != "" and n in [3, 10, 20, 32, 50, 90, 215, 235, 255, 290]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/c%03d.png" % [out, n])
		for h in hs:
			var k := Caida.de(h)
			if k and k.suelta:
				for i in k._cu.size():
					min_y = minf(min_y, k._cu[i].global_position.y)
					var e: Array = Caida.PARTES[i]
					if e[2] >= 0:
						var sk := h.skeleton; var u := sk.get_bone_global_rest(k._hu[i]).origin - sk.get_bone_global_rest(k._hu[e[2]]).origin
						estira = maxf(estira, absf(k._cu[i].global_position.distance_to(k._cu[e[2]].global_position) - u.length()))
					if e[6] is Array:
						var p := (k._cu[e[2]].get_child(0) as Node3D).global_basis.y; var q := (k._cu[i].get_child(0) as Node3D).global_basis.y
						var x := k._cu[e[2]].global_basis * (h.skeleton.get_bone_global_rest(k._hu[e[2]]).basis.orthonormalized().inverse() * (Vector3.BACK if String(e[0]).ends_with("Forearm") else Vector3.FORWARD))
						if q.dot(x) - p.dot(x) < -0.30: dobla = maxf(dobla, -(q.dot(x) - p.dot(x)))
				if n > 210:
					cadera = maxf(cadera, k._cu[0].global_position.y - k.piso().y)
					if not k.lista(): mal += 1; printerr("FALLA no se quedo quieto ", k.t)
					var p := k.piso(); h.rotation.y = k.levanta(); h.global_position = p; h.play("u_up", 1.0, 0.0)
	var pasos: Array = [["ninguna pieza bajo el piso (%.2f)" % min_y, min_y > -0.02], ["codos y rodillas no doblan al reves (%.2f)" % dobla, dobla < 0.25], ["las piezas no se separan (%.3f)" % estira, estira < 0.12], ["queda acostado, con la cadera en el piso (%.2f m)" % cadera, cadera < 0.24], ["al levantarse no quedan piezas", Caida.vivas.is_empty()]]
	if out == "": pasos.append_array(await _quien_juega())
	for q: Array in pasos:
		if q[1]: bien += 1
		else: mal += 1
		print("  ok    " if q[1] else "  FALLA ", q[0])
	print("RESULTADO caida: %d bien, %d mal" % [bien, mal]); get_tree().quit(1 if mal else 0)


## Quien juega: un auto en marcha lo embiste, cae sin cruzar la pared, se levanta ahi y vuelve a caminar. Un auto que apenas se mueve no lo tira.
func _quien_juega() -> Array:
	for h in hs: h.queue_free()
	_caja(Vector3(10, 1.0, -6.0), Vector3(5, 2, 0.3), Color.GRAY)
	var w := Walker.new(); add_child(w); w.set_look(Gente.look("ryo")); w.place(Vector3(10, 0.05, 0))
	w.atropellado.connect(func(v: Vector3) -> void: w.knock(v * 0.8))
	var a := AnimatableBody3D.new(); a.sync_to_physics = false; a.collision_layer = 2; a.collision_mask = 0
	var f := CollisionShape3D.new(); f.shape = BoxShape3D.new(); f.shape.size = Vector3(1.8, 1.3, 4.2); f.position.y = 0.75; a.add_child(f); add_child(a)
	var r := []
	for vel: float in [1.5, 9.0]:
		w.place(Vector3(10, 0.05, 0)); a.position = Vector3(10, 0, 4.0); a.constant_linear_velocity = Vector3(0, 0, -vel)
		var cayo := false; var fuera := 0.0
		for n in 420:
			await get_tree().physics_frame
			if a.position.z > 0.4: a.position.z -= vel / 60.0
			else: a.constant_linear_velocity = Vector3.ZERO
			var c := Caida.de(w.human)
			if c and c.suelta: cayo = true
			fuera = minf(fuera, w.global_position.z)
			if cayo and not w.busy() and c == null: break
		if vel < 4.0: r.append(["un auto casi parado no lo tira", not cayo])
		else:
			r.append(["un auto en marcha lo tira", cayo])
			r.append(["cae hacia adelante y no cruza la pared (%.1f)" % fuera, fuera < -1.0 and fuera > -5.9])
			r.append(["se levanta y queda libre", not w.busy() and Caida.de(w.human) == null and absf(w.global_position.y) < 0.2])
			var z := w.global_position; w.view_yaw = PI; w.move = Vector2(0, 1)
			for n in 60: await get_tree().physics_frame
			r.append(["despues camina (%.1f m)" % w.global_position.distance_to(z), w.global_position.distance_to(z) > 1.0])
	return r

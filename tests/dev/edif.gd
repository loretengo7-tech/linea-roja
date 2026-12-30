extends Node3D
## -- carpeta hora clima nombre "x,y,z,hx,hy,hz,fov;..."   Los edificios de las afueras (Edificios) en fila, con su caja de lejos al lado.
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
	piso.position.y = -0.1
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.25, 0.25, 0.26)
	piso.material_override = g
	add_child(piso)
	var pd := PaisDetalle.new()
	pd.preparar_casas()
	var i := 0
	for id: String in Edificios.MODELOS:
		var l := {}
		var alto := Edificios.alto(id)
		var cu := Color(0.45 + 0.1 * int(Edificios.MODELOS[id][0]), (20.0 + i % 12 + 0.5) / 32.0, fmod(i * 0.377 + 0.13, 1.0), 900.0)
		PaisDetalle._mete(l, id, Vector3(i * 17.0, -0.02, 0), 0.0, Vector3.ONE, cu)
		cu.a = 1.0
		PaisDetalle._mete(l, "caja", Vector3(i * 17.0, 0, 40), 0.0, Vector3(12, alto, 12), cu)
		for k: String in l:
			pd._mm(k, l[k], self)
		if i < 12:
			print(id, " alto ", alto, " tri ", pd.mallas[id].surface_get_array_index_len(0) / 3)
		i += 1
	for k in Edificios.LOTES.size():
		var l := {}
		PaisDetalle._mete(l, Edificios.LOTES[k], Vector3([68, 17, 153, 0, 204][k], 0.0 if k < 3 else 0.0, 0 if k < 3 else -40), 0.0, Vector3.ONE, Color(0.5, 0.7, 0.3 * k + 0.1, 900.0))
		for q: String in l:
			pd._mm(q, l[q], self)
	s.snap(float(a[1]), a[2])
	var n := 0
	for v: String in a[4].split(";"):
		var q := v.split_floats(",")
		cam.fov = q[6]
		cam.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
		for f in 8:
			s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s%d.png" % [a[0], a[3], n])
		n += 1
	get_tree().quit()

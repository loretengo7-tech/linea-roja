extends Node3D
## Espejo de esquina de cerca, de frente, de costado y de atras: -- salida.png [hora]   ESTILO=anime ... Arma una calle de mentira con cajas de colores.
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
	RenderingServer.global_shader_parameter_set("city_k", 1.0)
	_caja(Vector3(0, -0.1, 0), Vector3(200, 0.2, 200), Color(0.42, 0.43, 0.46))
	for i in 8:      # roja a la izquierda del espejo, azul a la derecha, verde al fondo
		_caja(Vector3(-9, 3, 4 + i * 9), Vector3(6, 6, 7), Color(0.8, 0.2 + 0.05 * i, 0.15))
		_caja(Vector3(9, 4, 4 + i * 9), Vector3(6, 8, 7), Color(0.15, 0.3 + 0.05 * i, 0.8))
	_caja(Vector3(0, 0.7, 12), Vector3(1.8, 1.4, 4.2), Color(0.95, 0.8, 0.1))
	_caja(Vector3(0, 5, 78), Vector3(14, 10, 4), Color(0.2, 0.6, 0.25))
	var n := MeshInstance3D.new()
	n.mesh = Models.roji("espejo")
	add_child(n)
	var calle := ShibStreet.new()
	calle.espejos = [Transform3D.IDENTITY]
	add_child(calle)
	calle.add_to_group("calles_con_espejo")
	var e := EspejoCalle.new()
	add_child(e)
	s.snap(float(a[1]) if a.size() > 1 else 14.0, "clear")
	var tiras: Array[Image] = []
	for v: Array in [[Vector3(0.4, 1.7, 4.5), 40.0], [Vector3(2.2, 2.2, 2.4), 40.0], [Vector3(-0.8, 1.9, -2.2), 50.0], [Vector3(0.5, 1.7, 16.0), 20.0]]:
		cam.fov = v[1]
		cam.look_at_from_position(v[0], Vector3(0, 2.6, 0.2))
		e._t = 0.0
		for i in 40:
			s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			e._process(0.05)
			await get_tree().process_frame
		tiras.append(get_viewport().get_texture().get_image())
		print("prendido ", e.prendido, " a ", v[0].distance_to(EspejoCalle.DISCO), " m")
	var t := tiras[0].get_size()
	var o := Image.create(t.x * 2, t.y * 2, false, tiras[0].get_format())
	for i in 4: o.blit_rect(tiras[i], Rect2i(Vector2i.ZERO, t), Vector2i(i % 2, i / 2) * t)
	o.save_png(a[0])
	get_tree().quit()


func _caja(p: Vector3, t: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = t
	var g := StandardMaterial3D.new()
	g.albedo_color = c
	m.material_override = g
	m.position = p
	add_child(m)

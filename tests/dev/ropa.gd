extends Node3D
## Conjuntos de cerca, de frente, de espalda y caminando. -- out.png cuerpo,cuerpo... peinado,peinado...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.68, 0.82)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.74, 0.85)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 200, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24
	var b := a[1].split(",")
	var hs := a[2].split(",")
	var n := 0
	for i in b.size():
		for k in 3:
			var l := Look.default_look(b[i][0])
			l.a_body = b[i]
			l.a_de = l.outfit
			l.a_hair = hs[i % hs.size()]
			l.hair = [1, 5, 0, 4, 2, 6][i % 6]
			l.face = i * 3
			var h := Human.create(l)
			add_child(h)
			h.position = Vector3((n - (b.size() * 3 - 1) * 0.5) * 0.95, 0, 0)
			h.rotation.y = [PI, 0.0, PI - 0.9][k]
			h.play("walk" if k == 2 else "idle")
			n += 1
	cam.position = Vector3(0, 0.95, -n * 1.18)
	cam.look_at(Vector3(0, 0.86, 0))
	for i in 24: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

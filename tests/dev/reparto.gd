extends Node3D
## El reparto de la historia de frente, de a seis, con el nombre. -- carpeta/prefijo [quien,quien...]   (con --fixed-fps 60: solo dibuja al sacar la foto)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	SaveSystem.path = "user://dev_rep.json"
	Life.dir = "user://rep_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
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
	var elenco: Dictionary = Life.story.book().cast
	var todos: Array = Array(a[1].split(",")) if a.size() > 1 else elenco.keys().filter(func(k: String) -> bool: return not elenco[k].get("gato", false))
	var por := 6
	for f in ceili(todos.size() / float(por)):
		var g := Node3D.new()
		add_child(g)
		for i in por:
			var j := f * por + i
			if j >= todos.size(): break
			var h := Human.create(StoryRun.look_of(todos[j]))
			g.add_child(h)
			h.position = Vector3(((por - 1) * 0.5 - i) * 0.72, 0, 0)
			h.play("idle")
			Rostro.en(h)
			var l := Label3D.new()
			l.text = elenco[todos[j]].get("name", todos[j])
			l.font_size = 48
			l.pixel_size = 0.0022
			l.outline_size = 14
			l.position = h.position + Vector3(0, -0.12, -0.1)
			l.rotation.y = PI
			g.add_child(l)
		cam.position = Vector3(0, 0.95, -5.1)
		cam.look_at(Vector3(0, 0.82, 0))
		for i in 20: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 5: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(a[0] + "_%d.png" % f)
		RenderingServer.render_loop_enabled = false
		g.queue_free()
	Life.delete_game(0)
	get_tree().quit()

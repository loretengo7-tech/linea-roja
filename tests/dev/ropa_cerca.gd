extends Node3D
## Cada conjunto de cerca, desde tres lados, en una o varias poses. Con --fixed-fps 60. -- carpeta conjunto,conjunto pose,pose [pelo]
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
	cam.fov = 22
	add_child(cam)
	var gente := []
	RenderingServer.render_loop_enabled = false      # con --fixed-fps 60; sacarlo si aca hubiera particulas
	for b in a[1].split(","):
		for k in 3:
			var l := Look.default_look(b[0])
			l.merge({"a_body": b, "a_de": l.outfit, "a_hair": a[3] if a.size() > 3 else "bob", "hair": 0, "acc": []}, true)
			if a.size() > 3 and a[3] == "akari":
				l = StoryRun.look_of("akari").duplicate(true)
				l.merge({"a_body": b, "a_de": l.outfit}, true)
				if b == "f_akari":
					l.merge({"hair": 0, "eyes": 13, "skin": 0, "a_hair": a[4] if a.size() > 4 else "shino", "acc": []}, true)
			if Look.HEROES.has(b): l = Look.hero_look(b)
			var h := Human.create(l)
			add_child(h)
			h.position = Vector3((gente.size() % 3 - 1) * 0.95, 0, 0)
			h.rotation.y = [PI, 0.0, PI - 1.2][k]
			h.visible = false
			gente.append(h)
	cam.position = Vector3(0, 0.95, -5.0)
	cam.look_at(Vector3(0, 0.84, 0))
	var bs := a[1].split(",")
	for i in bs.size():
		for h: Human in gente:
			h.visible = gente.find(h) / 3 == i
		for pose: String in a[2].split(","):
			for h: Human in gente.slice(i * 3, i * 3 + 3):
				h.play(pose if h.knows(pose) else pose + "_f")
			for z in 47: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for z in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/c_%s_%s.png" % [a[0], bs[i], pose])
			RenderingServer.render_loop_enabled = false
	get_tree().quit()

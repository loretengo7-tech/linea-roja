extends Node3D
## Fila de personas para revisar. -- out.png modo
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.28, 0.33)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 210, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var fl := MeshInstance3D.new()
	fl.mesh = PlaneMesh.new()
	fl.mesh.size = Vector2(40, 40)
	add_child(fl)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 28
	var mode: String = a[1]
	var clips := ["idle", "walk", "run", "sprint", "crouch", "sit", "sit_table", "drink", "work", "work_mid", "phone", "dance", "wave", "walk_slow", "hold", "talk", "sit_down", "hurt", "stroll", "clap", "eat", "sip", "cook", "lift", "lift_walk", "drive", "ride", "pet", "fix", "door", "press", "sleep", "swim", "tread", "jump", "stretch", "press_up", "down"]
	if a.size() > 2 and "," in a[2]:      # lista de acciones, repetida en varios momentos: -- out.png anim "squat,curl" x
		await _grid(a[2].split(","), a[0], cam, a[3] if a.size() > 3 else "m")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 11:
		var l := Look.default_look("m" if mode in ["m", "anim"] else "f")
		match mode:
			"m", "f":
				l.face = i
				l.outfit = Look.faces(l.sex)[i]
				l.skin = [1, 4, 0, 1, 1, 5, 3, 1, 2, 1, 1][i]
			"nuevos":
				var b: String = ["f_colegio", "f_blusa", "f_yukata", "f_yukata", "m_colegio", "m_cardigan", "m_yukata", "f_yukata", "m_yukata", "f_colegio", "f_blusa"][i]
				l = Look.default_look(b[0])
				l.a_body = b
				l.a_de = l.outfit
				l.hair = [1, 5, 0, 4, 2, 0, 1, 3, 4, 6, 7][i]
				l.face = i
				l.eyes = i % 6
				l.a_hair = ["lacio", "hongo", "alta", "capas", "revuelto", "lado", "corto", "rodetes", "revuelto", "mechon", "alta"][i]
			"hero":
				l = Look.hero_look(Look.HEROES.keys()[i % Look.HEROES.size()])
				if i > 7:
					l.merge({"h_top": "2468c0", "h_bottom": "7a5a20", "h_shoes": "20a060", "h_hair": "e0c060", "h_extra": false, "acc": ["glasses"]}, true)
			"frieren":
				l = Look.hero_look("frieren")
				l.h_home = i in [3, 7, 9]
				l.h_cape = i != 2
				if i == 5:
					l.merge({"h_top": "c45a94", "h_shoes": "2a2b30"}, true)
			"kid":
				l = Look.default_look("f" if i % 2 else "m")
				l.face = i
				l.outfit = Look.FACES_M[[4, 0, 2, 3, 4, 5, 6, 0, 2, 3, 4][i]]
				l.skin = i % 7
				l.hair = [1, 3, 4, 6, 2, 0, 1, 4, 3, 9, 2][i]
				l.eyes = i % 6
				l["kid"] = i / 10.0
				l.height = lerpf(0.53, 0.80, i / 10.0)
				l.build = 0.4
				l.hair_style = i % 6
			"mix":
				l = Look.random_look(rng)
			"style":
				l.sex = "m" if i < 6 else "f"
				l.face = 3
				l.outfit = Look.faces(l.sex)[3]
				l.hair_style = i % 8
				l.hair = [0, 2, 4, 8, 9, 10, 6, 3, 1, 5, 7][i]
				l.beard = i / 6.0 if i < 6 else 0.0
				l.eyes = i % 8
				l.acc = [["glasses"], ["cap"], ["visor"], ["headphones"], ["beanie"], ["backpack", "watch"], [], [], ["glasses", "backpack"], ["visor", "headphones"], ["cap"]][i]
		var h := Human.create(l)
		add_child(h)
		h.position = Vector3((i - 5) * (0.75 if mode != "anim" else 0.95), 0, 0)
		h.rotation.y = PI if not (mode == "anim") else PI * 0.72
		if mode == "frieren":
			h.play(["idle", "idle", "idle", "idle", "walk", "wave", "run", "walk", "drive", "sit", "dance"][i])
			h.rotation.y = [PI, 0.0, PI, PI, PI * 0.6, PI, PI * 0.6, PI * 0.6, PI * 0.6, PI * 0.6, PI][i]
		if mode in ["anim", "hero"]:
			h.play(clips[(i * (1 if mode == "anim" else 5) + int(a[2] if a.size() > 2 else "0")) % clips.size()])
	var close := a.size() > 3
	cam.position = Vector3(0, 1.62 if close else 1.25, 4.4 if close else 9.6 if mode != "anim" else 11.0)
	if close:
		cam.fov = 14 if a[3] == "x" else 24
	if a.size() > 3 and a[3] == "b":      # cuerpo entero de cerca, corrido con el quinto dato
		cam.fov = 26
		cam.position = Vector3(float(a[4]), float(a[5]) if a.size() > 5 else 0.85, float(a[6]) if a.size() > 6 else 5.2)
	await get_tree().create_timer(0.6).timeout
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()


## Una fila por accion y cinco momentos por fila.
func _grid(l: PackedStringArray, out: String, cam: Camera3D, sex: String) -> void:
	var t0 := Time.get_ticks_usec()
	var im: Image = null
	for i in l.size():
		var hs := []
		for j in 5:
			var h := Human.create(Look.default_look(sex))
			add_child(h)
			h.position = Vector3((j - 2) * 1.15, 0, 0)
			h.rotation.y = PI * 0.78
			t0 = Time.get_ticks_usec()
			h.play(l[i])
			if j == 0: print("#", l[i], " ", (Time.get_ticks_usec() - t0) / 1000, " ms -> ", h.current)
			var an := h.anim.get_animation(h.current)
			h.anim.play(h.current, 0.0)
			h.anim.seek(an.length * j / 5.0, true)
			h.anim.pause()
			hs.append(h)
		cam.position = Vector3(0, 1.0, 9.0)
		cam.fov = 17
		for k in 3: await get_tree().process_frame
		var g := get_viewport().get_texture().get_image()
		g.resize(700, int(700.0 * g.get_height() / g.get_width()))
		if im == null:
			im = Image.create(1400, g.get_height() * ((l.size() + 1) / 2), false, g.get_format())
		im.blit_rect(g, Rect2i(0, 0, 700, g.get_height()), Vector2i(700 * (i % 2), g.get_height() * (i / 2)))
		for h: Node in hs: h.queue_free()
	im.save_png(out)
	get_tree().quit()

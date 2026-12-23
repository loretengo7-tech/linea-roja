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
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 11:
		var l := Look.default_look("m" if mode in ["m", "anim"] else "f")
		match mode:
			"m", "f":
				l.face = i
				l.outfit = Look.faces(l.sex)[i]
				l.skin = [1, 4, 0, 1, 1, 5, 3, 1, 2, 1, 1][i]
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
		cam.position = Vector3(float(a[4]), 0.85, 5.2)
	await get_tree().create_timer(0.6).timeout
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

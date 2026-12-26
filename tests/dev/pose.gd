extends Node3D
## Un gesto de cerca. -- quien gesto,gesto... salida [alto de la mira] [distancia]
func _ready() -> void:
	var g := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("5b7ea6")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("c8d4f0")
	w.environment.ambient_light_energy = 0.7
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	add_child(l)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 26.0
	var k := 0
	for q: String in g[0].split(","):
		var lk: Dictionary = (Life.s.look if q == "yo" else StoryRun.look_of(q)).duplicate(true)
		if q == "yo": lk.acc = ["hilo"]
		var h := Human.create(lk, true)
		add_child(h)
		Rostro.en(h)
		Cuerpo.en(h).fuerza = 0.5
		h.play("idle", 1.0, 0.0)
		for p: String in g[1].split(","):
			h.knows(p)
			h.play(p, 1.0, 0.1)
			await get_tree().create_timer(1.6).timeout
			var m := h.skeleton.global_transform * h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 L Hand"))
			var y := float(g[3]) if g.size() > 3 and float(g[3]) > 0.0 else m.origin.y
			var r := float(g[4]) if g.size() > 4 else 1.3
			for a: float in [0.0, 0.7, -0.7]:
				c.position = Vector3(sin(a) * -r, y + 0.12, cos(a) * -r)
				c.look_at(Vector3(0, y, 0))
				for z in 2: await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [g[2], k])
				k += 1
		h.queue_free()
	get_tree().quit()

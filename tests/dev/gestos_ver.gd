extends Node3D
## Un gesto en el tiempo, de frente y de costado. -- quien gesto salida [cuadros]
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
	c.fov = 30.0
	var n := int(g[3]) if g.size() > 3 else 5
	for q: String in g[0].split(","):
		var lk: Dictionary = (Life.s.look if q == "yo" else Look.random_look(RandomNumberGenerator.new()) if q == "vecino" else StoryRun.look_of(q)).duplicate(true)
		var h := Human.create(lk, true)
		add_child(h)
		Rostro.en(h)
		Cuerpo.en(h).fuerza = 0.5
		h.play("idle", 1.0, 0.0)
		await get_tree().create_timer(0.5).timeout
		for p: String in g[1].split(","):
			h.knows(p)
			h.play(p, 1.0, 0.15)
			var lar := h.anim.get_animation(p).length
			for i in n:
				await get_tree().create_timer(lar / n).timeout
				for a: float in [0.0, 1.2]:
					c.position = Vector3(sin(a) * -3.0, 1.35, cos(a) * -3.0)
					c.look_at(Vector3(0, 1.15, 0))
					for z in 2: await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d_%d.png" % [g[2], q, p, int(a > 0.0), i])
		h.queue_free()
	get_tree().quit()

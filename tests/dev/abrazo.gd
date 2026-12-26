extends Node3D
## Dos personas abrazandose, de cuatro lados y en el tiempo. -- a b salida
func _ready() -> void:
	var g := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("9fc4e8")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("c8d4f0")
	w.environment.ambient_light_energy = 0.8
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	add_child(l)
	var n: Array[Human] = []
	for q: String in [g[0], g[1]]:
		var h := Human.create(Life.s.look if q == "yo" else StoryRun.look_of(q), true)
		add_child(h)
		Rostro.en(h).poner("llanto_cerrado", 1.0, 0.01)
		Cuerpo.en(h).fuerza = 0.3
		h.play("idle", 1.0, 0.0)
		n.append(h)
	var d := Abrazo.juntar(n[0], n[1])
	n[0].position = Vector3(0, 0, 0)      # mira a -z
	n[1].rotation.y = PI
	var c := Camera3D.new()
	add_child(c)
	c.fov = 30.0
	var t := 0.0
	var k := 0
	for p: Array in [[0.35, 1.57, 2.6], [0.7, 1.57, 2.6], [1.0, 1.57, 2.6], [1.5, 1.57, 2.6], [1.7, -1.57, 2.6], [1.9, 0.0, 2.6], [2.1, PI, 2.6], [2.3, 0.8, 2.0], [2.5, PI + 0.8, 2.0], [2.7, -0.8, 2.0], [2.9, 2.3, 2.0], [3.0, 0.6, 3.4]]:
		while t < p[0]:
			await get_tree().process_frame
			t += get_process_delta_time()
			var u := Abrazo.de(n[0]).u
			n[1].position = Vector3(0, 0, -d - 0.28 * (1.0 - smoothstep(0.2, 0.9, u)))
		c.position = Vector3(sin(p[1]) * p[2], 1.35, -d * 0.5 + cos(p[1]) * p[2])
		c.look_at(Vector3(0, 1.18, -d * 0.5))
		for z in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [g[2], k])
		k += 1
	print("distancia ", d, " alto ", Abrazo.de(n[0]).alto)
	get_tree().quit()

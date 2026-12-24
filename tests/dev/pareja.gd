extends Node3D
## Dos personas de la mano, de frente y de atras, para ver que las manos se junten: -- salida.png [velocidad]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.75, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.95)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 215, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	var l1 := Look.default_look()
	l1.merge({"sex": "m"}, true)
	var l2 := Look.default_look()
	l2.merge({"sex": "f", "hair": 3, "face": 4, "outfit": Look.faces("f")[4]}, true)
	var h1 := Human.new()
	add_child(h1)
	h1.apply(l1)
	h1.hand = "R"
	var h2 := Human.new()
	add_child(h2)
	h2.apply(l2)
	h2.hand = "L"
	h2.position.x = 0.56
	var v := float(a[1]) if a.size() > 1 else 1.4
	var im: Image = null
	for i in 4:
		for k in 14:
			h1.locomote(v if i < 3 else 0.0)
			h2.locomote(v if i < 3 else 0.0)
			await get_tree().process_frame
			h2.position.x = h1.hand_out() + h2.hand_out()
		var d := -1.0 if i != 2 else 1.0
		cam.look_at_from_position(Vector3(0.28 + 0.6 * d * float(i == 1), 1.25, 3.9 * d), Vector3(0.28, 0.9, 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var g := get_viewport().get_texture().get_image()
		if im == null: im = Image.create(g.get_width() * 4, g.get_height(), false, g.get_format())
		im.blit_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(g.get_width() * i, 0))
	im.save_png(a[0])
	get_tree().quit()

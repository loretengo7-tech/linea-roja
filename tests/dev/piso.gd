extends Node3D
## El remate al que esta en el piso y el policia apuntando, cuadro a cuadro. -- salida.png
func _ready() -> void:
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
	c.position = Vector3(3.2, 1.6, 3.6)
	c.look_at(Vector3(0, 0.75, -0.4))
	var o := Image.create(480 * 6, 400, false, Image.FORMAT_RGB8)
	var a := Human.create(Life.s.look, true)
	add_child(a)
	var v := Human.create(Look.random_look(RandomNumberGenerator.new()), true)
	add_child(v)
	v.rotation.y = PI      # cae alejandose del que pega
	v.play("u_knock", 1.0, 0.0)
	for i in 70: await get_tree().process_frame
	var sk := v.skeleton
	var pecho := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 Spine2")).origin
	print("pecho a ", pecho, " de los pies")
	a.position = Vector3(pecho.x + 0.46, 0, pecho.z)
	a.rotation.y = PI * 0.5
	a.play("pisoton", 1.0, 0.0)
	for i in 5:
		a.anim.seek([0.05, 0.15, 0.22, 0.28, 0.42][i], true)
		a.anim.pause()
		for q in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		o.blit_rect(_foto(), Rect2i(0, 0, 480, 400), Vector2i(480 * i, 0))
	a.visible = false
	v.visible = false
	var p := Human.create(Extras.cop_look(0), true)
	add_child(p)
	p.rotation.y = 0.5
	p.play("idle", 1.0, 0.0)
	var up := Upper.of(p)
	up.wield("pistola")
	up.goal = 1.0
	for q in 40: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	o.blit_rect(_foto(), Rect2i(0, 0, 480, 400), Vector2i(2400, 0))
	o.save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()


func _foto() -> Image:
	var i := get_viewport().get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i

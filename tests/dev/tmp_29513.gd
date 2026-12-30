extends Node3D
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Estilo.poner(true, false)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); var e := we.environment
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.72, 0.78, 0.86); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.78, 0.88); e.ambient_light_energy = 0.7; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 200, 0); sun.light_energy = 1.3; add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.75; cam.position = Vector3(0, 1.4, -6); add_child(cam); cam.look_at(Vector3(0, 0.82, 0))
	var pi := MeshInstance3D.new(); pi.mesh = PlaneMesh.new(); pi.mesh.size = Vector2(9, 9); var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.6, 0.66, 0.74); pi.material_override = pm; add_child(pi)
	var l: Dictionary = StoryRun.look_of(a[2] if a.size() > 2 else "akari").duplicate(true)
	if a.size() <= 2:
		l.merge({"a_body": "f_tejido", "a_de": l.get("outfit", 0), "hair": 7, "a_hair": "akai", "acc": []}, true); l.erase("top")
	if a.size() > 3: l.a_body = a[3]
	var h := Human.create(l); add_child(h); h.rotation.y = 0.45
	if a.size() > 4: Rostro.en(h).poner(a[4])
	var ns := a[1].split(","); var co := 5
	var w := 540; var al := 675
	var o := Image.create(w * co, al * ceili(ns.size() / float(co)), false, Image.FORMAT_RGB8)
	for i in ns.size():
		var q := ns[i].split(":")
		if not h.knows(q[0]): print("res:// falta ", q[0])
		h.play(q[0], 1.0, 0.0)
		if q.size() > 2: h.rotation.y = float(q[2])
		else: h.rotation.y = 0.45
		h.anim.seek(h.anim.get_animation(q[0]).length * (float(q[1]) if q.size() > 1 else 0.4), true); h.anim.speed_scale = 0.02
		RenderingServer.render_loop_enabled = false      # con --fixed-fps 60
		for z in 45: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for z in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); o.blit_rect(im, Rect2i(0, 0, w, al), Vector2i(i % co * w, i / co * al))
	o.save_png(a[0]); get_tree().quit()

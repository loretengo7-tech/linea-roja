extends Node3D
## Todas las formas de la cara de alguien, una por una. -- salida.png quien [forma=valor+forma=valor ...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	GraphicsSettings.level = 3
	var h := Human.create(StoryRun.look_of(a[1]).duplicate(true), false)
	add_child(h)
	h.play("idle", 1.0, 0.0)
	var r := Rostro.en(h)
	r._guino = 1e9
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("8fb4d8")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.74, 0.70, 0.98)
	e.environment.ambient_light_energy = 0.62
	add_child(e)
	var d := DirectionalLight3D.new()
	d.rotation = Vector3(-0.6, PI + 0.6, 0)
	add_child(d)
	var c := Camera3D.new()
	c.fov = 20.0
	add_child(c)
	for i in 20: await get_tree().process_frame
	var o := h.skeleton.global_transform * h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 Head")).origin
	c.look_at_from_position(o + Vector3(0, 0.07, -1.0), o + Vector3(0, 0.06, 0))
	var l: Array = Array(a.slice(2)) if a.size() > 2 else [""] + r._indices.keys()
	var cols := 8
	var w := Vector2i(250, 250)
	var out := Image.create(w.x * cols, w.y * ceili(l.size() / float(cols)), false, Image.FORMAT_RGB8)
	r.set_process(false)
	for i in l.size():
		for g: String in r._indices: r.cara.set_blend_shape_value(r._indices[g], 0.0)
		for q: String in String(l[i]).split("+", false): r.cara.set_blend_shape_value(r._indices[q.get_slice("=", 0)], float(q.get_slice("=", 1)) if "=" in q else 1.0)
		for k in 2: await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(w.x, w.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, w), Vector2i(i % cols, i / cols) * w)
		print(i, " ", l[i])
	out.save_png(a[0])
	Life.delete_game(3)
	get_tree().quit()

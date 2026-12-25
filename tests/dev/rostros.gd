extends Node
## Planilla de personas y gestos. -- salida.png '[{"look":{...},"animo":"risa","pose":"idle","t":0.6,"cam":"cara|busto|cuerpo","giro":0}, ...]' [columnas]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	GraphicsSettings.level = 3
	var l: Array = JSON.parse_string(FileAccess.get_file_as_string(a[1]) if a[1].ends_with(".json") else a[1])
	var cols := int(a[2]) if a.size() > 2 else 6
	var w := Vector2i(300, 380) * (int(a[3]) if a.size() > 3 else 1)
	var out := Image.create(w.x * cols, w.y * ceili(float(l.size()) / cols), false, Image.FORMAT_RGB8)
	var vs := []
	for q: Dictionary in l:
		var v := SubViewport.new()
		v.size = w
		v.own_world_3d = true
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(q.get("fondo", "8fb4d8"))
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.74, 0.70, 0.98)
		env.ambient_light_energy = 0.62
		var d := DirectionalLight3D.new()
		d.light_color = Color(1.0, 0.92, 0.82)
		d.light_energy = 1.10
		d.rotation = Vector3(-0.6, PI + 0.6, 0)
		v.add_child(d)
		var we := WorldEnvironment.new()
		we.environment = env
		v.add_child(we)
		if q.has("gato"):
			var g: Node3D
			if String(q.gato).ends_with(".glb"):      # modelo a prueba, sin importar
				var doc := GLTFDocument.new()
				var st := GLTFState.new()
				doc.append_from_file(q.gato, st)
				g = doc.generate_scene(st)
				for n: AnimationPlayer in g.find_children("*", "AnimationPlayer", true, false):
					n.play(n.get_animation_list()[0])
				for n: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
					print(n.name, n.get_aabb(), n.global_transform if n.is_inside_tree() else n.transform)
			else:
				g = PetModel.create("cat", q.gato)
				g.state = q.get("pose", "sit")
			v.add_child(g)
			g.rotation.y = deg_to_rad(q.get("giro", 0.0))
			g.scale = Vector3.ONE * float(q.get("k", 1.0))
			var cg := Camera3D.new()
			v.add_child(cg)
			cg.fov = 26.0
			cg.look_at_from_position(Vector3(0, 0.42, -float(q.get("lejos", 1.5))), Vector3(0, float(q.get("alto", 0.17)), 0))
			vs.append([v, null])
			continue
		var sex: String = q.look.get("sex", "f")
		var look := Look.default_look(sex)
		look.merge(q.look, true)
		look["a_de"] = look.outfit
		if q.has("quien"):
			look = StoryRun.look_of(q.quien)
		var h := Human.create(look)
		v.add_child(h)
		h.rotation.y = deg_to_rad(q.get("giro", 0.0))
		h.play(q.get("pose", "idle"), 1.0, 0.0)
		var r := Rostro.en(h)
		if r:
			r.poner(q.get("animo", "sereno"), 1.0, 0.05)
			r._guino = 99.0
		var cu := Cuerpo.en(h)
		if cu:
			cu.poner(q.get("animo", "sereno"))
		var cam := Camera3D.new()
		v.add_child(cam)
		var hd := (h.skeleton.get_bone_global_rest(h.skeleton.find_bone("Bip01 Head")).origin.y + 0.06) * h.scale.y * float(look.get("height", 1.0))
		var c: String = q.get("cam", "cara")
		cam.fov = 26.0
		var y: float = {"cara": hd, "busto": hd - 0.16, "cuerpo": hd * 0.55}[c]
		cam.look_at_from_position(Vector3(0, y + 0.02, -{"cara": 0.95, "busto": 1.7, "cuerpo": 4.1}[c]), Vector3(0, y, 0))
		vs.append([v, h])
	await get_tree().create_timer(0.9).timeout
	for i in vs.size():
		await RenderingServer.frame_post_draw
		var im: Image = vs[i][0].get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, w), Vector2i(i % cols * w.x, i / cols * w.y))
	out.save_jpg(a[0], 0.92)
	get_tree().quit()

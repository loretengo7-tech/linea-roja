extends Node3D
## El salto de verdad (Walker + piso), cuadro por cuadro y de costado. -- quien modo salida.png [cada cuantos cuadros] [giro de camara]
## quien: yo, Akari... modo: quieto, trote, carrera, alto (desde un borde de 3 m). Correr con --fixed-fps 60.
var foto := []
func _ready() -> void:
	var g := OS.get_cmdline_user_args()
	Estilo.anime = true
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	Life.s.look = StoryRun.look_of(g[0]).duplicate(true) if g[0] != "yo" else Life.s.look
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("8fa6c4")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)
	for e: Array in [[Vector3(200, 1, 200), Vector3(0, -0.5, 0)], [Vector3(6, 3, 6), Vector3(0, 1.5, 60)]]:
		var b := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = e[0]
		s.shape = x
		b.add_child(s)
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.mesh.size = e[0]
		mi.material_override = StandardMaterial3D.new()
		mi.material_override.albedo_color = Color("6d7a70")
		b.add_child(mi)
		add_child(b)
		b.position = e[1]
	var q := Walker.new()
	add_child(q)
	var alto: bool = g[1] == "alto"
	q.place(Vector3(0, 3.05 if alto else 0.05, 60 if alto else 0))
	var v := int(g[3]) if g.size() > 3 else 4
	var az := deg_to_rad(float(g[4])) if g.size() > 4 else deg_to_rad(80)
	get_window().size = Vector2i(300, 380)
	var c := Camera3D.new()
	c.fov = 32
	add_child(c)
	for i in 40: await get_tree().physics_frame
	if g[1] != "quieto":
		q.move = Vector2(0, 1 if g[1] != "alto" else 1)
		q.sprint = g[1] == "carrera"
		for i in (70 if not alto else 24): await get_tree().physics_frame
	if g[1] == "trote":
		for a in ["u_walk", "u_jog", "u_sprint"]:
			q.human.play(a, 0.0, 0.0)
			for x in [0.44, 0.94]:
				q.human.anim.seek(q.human.anim.get_animation(a).length * x, true)
				print("  t pisa %s %.2f izquierda adelante: %s" % [a, x, q.human.lead()])
	q.want_jump = true
	var n := 0
	while foto.size() < 24:
		await get_tree().physics_frame
		await get_tree().process_frame
		n += 1
		if n % v != 1 % v: continue
		var p := q.global_position
		var y := 1.35 if not alto else maxf(1.35, p.y + 0.6)
		c.position = Vector3(p.x, y, p.z) + Vector3(sin(az), 0.12, -cos(az)) * 4.9
		c.look_at(Vector3(p.x, y, p.z))
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		foto.append(im)
		print("%2d t %.2f y %.2f v %.1f  %s @%.2f  mv %s" % [foto.size(), n / 60.0, p.y, q.velocity.y, q.human.current, q.human.anim.current_animation_position if q.human.anim.is_playing() else -1.0, q._mv if q._mv_t > 0.0 else "-"])
	var w: int = foto[0].get_width()
	var h: int = foto[0].get_height()
	var r := Image.create(w * 8, h * 3, false, Image.FORMAT_RGB8)
	for i in foto.size(): r.blit_rect(foto[i], Rect2i(0, 0, w, h), Vector2i(i % 8 * w, i / 8 * h))
	r.save_png(g[2])
	get_tree().quit()

extends Node
## Hornea los arboles lejanos (dos triangulos que miran a la camara): xvfb-run godot --path . res://tools/estilo/lejos.tscn
## -> assets/anime/plantas/lejos.png, celdas de 256 x 256 (medidas de cada una en Models.LEJOS)
## Con -- real: los realistas (tools/arboles_real.py) -> assets/real/lejos.png (medidas en Models.REAL_LEJOS)
## Con -- bosque: los arboles de tools/bosque.py -> assets/anime/bosque/lejos.png (medidas en Models.LEJOS_B)
var IDS := ["broad_a", "broad_b", "sakura", "ginkgo", "momiji", "bush_a", "pine_a", "pine_b"]

func _ready() -> void:
	var b2 := "bosque" in OS.get_cmdline_user_args()
	if b2:
		IDS = ["sugi", "sugi_b", "cipres", "haya", "zelkova", "arbolito", "kaki", "karamatsu", "pino_rojo", "pino_joven", "abeto", "abedul", "abedul_b", "abedul_o", "roble_o", "seco"]
	var real := "real" in OS.get_cmdline_user_args()
	if real:
		Estilo.arboles = true
		IDS = Models.REAL_LEJOS.keys()
	var out := Image.create(1024, 1536 if real else 1024 if b2 else 512, false, Image.FORMAT_RGBA8)
	var med := {}
	for i in IDS.size():
		var v := SubViewport.new()
		v.size = Vector2i(1024, 1024)
		v.transparent_bg = true
		v.own_world_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0, 0, 0, 0)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color.WHITE
		e.ambient_light_energy = 1.0
		e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		var w := WorldEnvironment.new()
		w.environment = e
		v.add_child(w)
		var m := MeshInstance3D.new()
		m.mesh = Models._real(IDS[i]) if real else Models.bosque(IDS[i]) if b2 else Models.tree(IDS[i])[0]
		v.add_child(m)
		var b := m.mesh.get_aabb()
		var lado := maxf(b.size.y, maxf(b.size.x, b.size.z)) * 1.04
		med[IDS[i]] = snappedf(lado, 0.01)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = lado
		c.far = 80.0
		v.add_child(c)
		c.position = Vector3(0, lado * 0.5 + 0.0, 40)
		c.current = true
		for k in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		im.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(0, 0, 256, 256), Vector2i(i % 4 * 256, i / 4 * 256))
		v.queue_free()
	out.save_png("res://assets/real/lejos.png" if real else "res://assets/anime/%s/lejos.png" % ("bosque" if b2 else "plantas"))
	print("LEJOS ", med)
	get_tree().quit()

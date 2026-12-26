extends Node
## Fotos de la apertura en segundos sueltos: -- <salida> 5,12,15.5 [antes] [final]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://test_apertura.json"
	Life.dir = "user://apertura_"
	SaveSystem.data.settings.quality = 3
	GraphicsSettings.apply()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look().merged(Gente.LISTA.nagi_f, true)}, "vida")
	if "final" in a:      # fotos de muestra en el album
		for i in 32:
			var id := "a%02d" % (i + 1)
			Life.story.rec().fotos.append({"id": id, "pie": ["Shibuya, el cruce", "Yokohama, los mil faroles", "Miyama, olor a yuzu"][i % 3], "n": i + 1})
			Image.load_from_file(OS.get_environment("MUESTRA") if i % 2 == 0 else OS.get_environment("MUESTRA2")).save_jpg(StoryRun.foto_de(id))
	var s: Apertura = load("res://scenes/%s.tscn" % ("final" if "final" in a else "apertura")).instantiate()
	add_child(s)
	if not s.is_ready_to_show:
		await s.ready_to_show
	s.quieta = true
	for q: String in a[1].split(","):
		var meta := float(q)
		var x := maxf(0.0, meta - (float(a[2]) if a.size() > 2 else 1.6))      # un rato antes, para que gestos y pelo lleguen como en vivo
		for p: Array in s.planos:
			if float(p[0]) <= meta and float(p[0]) > x: x = p[0]
		while x < meta:
			s._a(x)
			await get_tree().process_frame
			x += 1.0 / 20.0
		s._a(meta)
		if s is Final and meta >= Final.CREDITOS:
			s._y = (meta - Final.CREDITOS) * Final.VELOCIDAD
			for i in 2: s._rodar(0.001)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%05.1f.png" % [a[0], meta])
		print("#%s draws %d prim %d" % [q, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()

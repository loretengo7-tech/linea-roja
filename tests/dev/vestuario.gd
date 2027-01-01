extends Node3D
## Una persona de la historia con distintas ropas y peinados.  -- salida.png quien "cuerpo:pelo:vista:animacion[:animo[:segundos]];..." columnas
## vista: frente, tres, lado, atras, cara, cara3, nuca.  Vacio = lo suyo.
const V := {"moto": [145.0, 0.8, 4.6], "moto_atras": [60.0, 0.9, 4.6], "detras": [30.0, 0.35, 1.5], "piernas": [145.0, 0.35, 1.3], "frente": [180.0, 0.86, 3.3], "tres": [145.0, 0.86, 3.3], "lado": [90.0, 0.86, 3.3], "atras": [0.0, 0.86, 3.3], "cara": [180.0, 1.44, 0.95], "cara3": [140.0, 1.44, 0.95], "nuca": [20.0, 1.35, 1.5], "boca": [140.0, 1.56, 0.42], "cuello": [165.0, 1.46, 0.5]}

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var col := int(a[3]) if a.size() > 3 else 4
	if OS.get_environment("ESTILO") != "": Estilo.set("anime", OS.get_environment("ESTILO") != "realista")
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 205, 0); l.light_energy = 1.15; l.shadow_enabled = true; add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.62, 0.66, 0.72)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.85, 0.88, 0.95); e.environment.ambient_light_energy = 0.55; add_child(e)
	var p := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(20, 20); p.mesh = q; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.5, 0.52, 0.56); p.material_override = mt; add_child(p)
	var c := Camera3D.new(); c.fov = 32; add_child(c); c.make_current()
	var fotos: Array[Image] = []
	for s: String in a[2].split(";"):
		var k := s.split(":")
		var look: Dictionary = (Insides.npc_look(a[1]) if Life.data.npcs.has(a[1]) else Gente.look(a[1]) if Gente.LISTA.has(a[1]) else StoryRun.look_of(a[1])).duplicate(true)
		if OS.get_environment("ACC") != "": look.acc = Array(OS.get_environment("ACC").split(","))
		if k[0] != "": look.a_body = k[0]
		if k.size() > 1 and k[1] != "": look.a_hair = k[1]
		var h := Human.create(look, false); add_child(h)
		var v: VehicleVisual
		if "moto" in k[2]:      # como en su carrera (road_rival.gd)
			v = VehicleVisual.new(); add_child(v); v.setup(VehicleRegistry.config(RoadRace.LIST.estrellas[5][0][1]), {})
			h.get_parent().remove_child(h); v.seat_driver(h); h.wear_helmet(Color(0.55, 0.05, 0.06))
		var r := Rostro.en(h)
		if r and k.size() > 4 and k[4] != "": r.poner(k[4], 1.0, 0.1)
		if k.size() > 3 and k[3] != "": h.play(k[3], 1.0, 0.0)
		RenderingServer.render_loop_enabled = false      # va con --fixed-fps; sin particulas de GPU
		for i in int(float(k[5]) * 60.0) if k.size() > 5 else 55: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		var w: Array = V[k[2]] if k.size() > 2 else V.frente
		var g := deg_to_rad(w[0]); c.position = Vector3(sin(g) * w[2], w[1], cos(g) * w[2]); c.look_at(Vector3(0, w[1], 0))
		for i in 4: await get_tree().process_frame
		fotos.append(get_viewport().get_texture().get_image()); (v if v else h).queue_free()
	var t := fotos[0].get_size(); var o := Image.create(t.x * col, t.y * ceili(fotos.size() / float(col)), false, fotos[0].get_format())
	for i in fotos.size(): o.blit_rect(fotos[i], Rect2i(Vector2i.ZERO, t), Vector2i(i % col * t.x, i / col * t.y))
	o.save_png(a[0]); get_tree().quit()

extends Node2D
## El dibujo del mapa, sin el mundo: -- <salida> <lugar:x:z:escala>,... (metros del lugar; "-" = del pais; escala = pixeles por metro)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Pais.ensure()
	ShibuyaPlan.ensure()
	var b := CityMap.Base.new()
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(b)
	var l := CityMap.Lejos.new()
	b.add_child(l)
	var n := 0
	for q: String in a[1].split(","):
		var p := q.split(":")
		var o := Vector2(float(p[1]), float(p[2]))
		if p[0] != "-":
			var g: Vector3 = ShibuyaPlan.wards[p[0]].origin
			o += Vector2(g.x, g.z)
			if ShibuyaPlan.is_far(p[0]) and not b.has_node(p[0]):
				var w: Dictionary = ShibuyaPlan.infos[p[0]]
				var s := Sprite2D.new()
				s.name = p[0]
				s.texture = load("res://assets/%s/mapa.png" % p[0])
				s.centered = false
				s.position = Vector2(w.origin.x + w.map.position.x, w.origin.z + w.map.position.y)
				s.scale = w.map.size / s.texture.get_size()
				b.add_child(s)
		var e := float(p[3])
		b.scale = Vector2.ONE * e
		b.position = get_viewport_rect().size * 0.5 - o * e
		l.visible = e < 0.17
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("DIBUJOS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], n])
		n += 1
	get_tree().quit()

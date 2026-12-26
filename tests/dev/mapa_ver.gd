extends Node
## El mapa grande con sus iconos, sin el mundo: -- <salida> zona,escala[,filtro] ...   (zona "-" = todo el pais)
class Capa extends Control:
	var m: CityMap
	func _draw() -> void:
		m._used.clear()
		m._iconos(self, clampf(m.scale_px * 26.0, 14.0, 26.0))


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://test_mv.json"
	Life.dir = "user://mv/"
	DirAccess.make_dir_recursive_absolute(Life.dir)
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	Pais.ensure()
	ShibuyaPlan.ensure()
	var m := CityMap.new()
	m.mini = false
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(m)
	var c := Capa.new()
	c.m = m
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(c)
	for i in range(1, a.size()):
		var q := a[i].split(",")
		if q[0] != "-":
			var p := ShibuyaPlan.arrival(q[0])
			m.center = Vector2(p.x, p.z)
		m.scale_px = float(q[1])
		m.filter = q[2] if q.size() > 2 else ""
		await get_tree().process_frame
		m._far_art()
		m._base.scale = Vector2.ONE * m.scale_px
		m._lejos.visible = m.scale_px < 0.17
		m._base.position = m.size * 0.5 - m.center * m.scale_px
		c.queue_redraw()
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i - 1])
	get_tree().quit()

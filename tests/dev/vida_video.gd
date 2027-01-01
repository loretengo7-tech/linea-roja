extends "res://tests/dev/world.gd"
## Tomas de video del mundo abierto jugandose: telefono, ropero, radio. Los mismos pasos de world.gd y ademas:
## filma nombre segundos {"cuadro": "paso de world.gd", ...}: saca cuadro por cuadro y dispara cada paso sin esperarlo cuando llega su cuadro   (con --fixed-fps 24; PRUEBA=1 saca uno de cada 12)
## baja <pixeles> <segundos>: desliza la lista abierta, con frenado, como un dedo
## aprieta <texto> [n]: toca el n-esimo boton visible con ese texto
const FPS := 24.0


func step(s: String) -> void:
	var p := s.split(" ", false)
	match p[0]:
		"filma":
			var k := s.find("{")
			var cosas: Dictionary = JSON.parse_string(s.substr(k)) if k > 0 else {}
			var n := int(float(p[2]) * FPS)
			var dir := out.path_join(p[1])
			DirAccess.make_dir_recursive_absolute(dir)
			get_viewport().disable_3d = false
			get_viewport().scaling_3d_scale = 1.0
			RenderingServer.render_loop_enabled = true
			for i in 3: await get_tree().process_frame
			for i in n:
				if cosas.has(str(i)): step(cosas[str(i)])
				await get_tree().process_frame
				if OS.has_environment("PRUEBA") and i % 12: continue
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [dir, i], 0.96)
			get_viewport().disable_3d = true
			RenderingServer.render_loop_enabled = false
			print("#toma ", p[1], " ", n)
		"baja":
			var c := _lista()
			if c: create_tween().set_process_mode(Tween.TWEEN_PROCESS_IDLE).tween_property(c, "scroll_vertical", c.scroll_vertical + int(p[1]), float(p[2])).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		"aprieta":
			var q := p[1].replace("_", " ")
			var l := w.ui.find_children("*", "BaseButton", true, false).filter(func(c: BaseButton) -> bool: return c.is_visible_in_tree() and "text" in c and c.text == q)
			print("#botones '%s': %d" % [q, l.size()])
			var j := int(p[2]) if p.size() > 2 else 0
			if j < l.size(): (l[j] as BaseButton).pressed.emit()
		"radio": w.ui.hud.cambia_radio()      # toca el boton Radio
		"maneja":      # maneja <acelerador> <segundos> [velocidad inicial]
			w.ui.input.enabled = false
			var v := w.fleet.driving
			if p.size() > 3: v.linear_velocity = -v.global_basis.z * float(p[3])
			v.throttle = float(p[1])
			for i in int(float(p[2]) * FPS):
				await get_tree().process_frame
				v.throttle = float(p[1])
		_: await super(s)


## La lista que corre: la mas larga de las que se ven.
func _lista() -> ScrollContainer:
	var m: ScrollContainer = null
	for c: ScrollContainer in w.ui.find_children("*", "ScrollContainer", true, false):
		if c.is_visible_in_tree() and (m == null or c.get_v_scroll_bar().max_value - c.size.y > m.get_v_scroll_bar().max_value - m.size.y): m = c
	return m

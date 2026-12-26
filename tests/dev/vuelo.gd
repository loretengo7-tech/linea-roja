extends Node3D
## Fisica del pelo y la pollera. -- quien salida: quieta, gira de golpe, camina, frena, y una mano que le pasa por el pelo. Imprime cuanto se mueve y cuanto cuesta.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("7a93b5")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("c8d4f0")
	w.environment.ambient_light_energy = 0.7
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	add_child(l)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 30.0
	var h := Human.create(StoryRun.look_of(a[0]).duplicate(true), true)
	add_child(h)
	Rostro.en(h)
	Cuerpo.en(h)
	var v := Vuelo.en(h)
	var mano := Human.create(StoryRun.look_of("ren").duplicate(true), true)
	mano.position = Vector3(30, 0, 0)
	add_child(mano)
	Cuerpo.en(mano)
	h.play("idle", 1.0, 0.0)
	print("#mechones ", v._g.map(func(g: Dictionary) -> Array: return [g.k, g.f.y0, g.f.paso]))
	var k := 0
	var t := 0.0
	var fotos := [3.72, 3.80, 3.86, 3.92, 4.0, 4.06, 4.12, 4.2, 4.26, 4.30, 4.34, 4.40]
	var malo := 0
	while k < fotos.size():
		var dt := get_process_delta_time()
		t += dt
		if t > 1.45 and t < 1.75: h.rotation.y += dt * 9.0      # media vuelta de golpe
		if t > 2.6 and t < 4.65:
			h.position += -h.global_basis.z * dt * (1.4 if t < 3.6 else 4.6)
			h.locomote(1.4 if t < 3.6 else 4.6)
		elif t > 4.65: h.play("idle", 1.0, 0.15)
		if t > 5.3:
			mano.global_position = h.global_position + h.global_basis * Vector3(0.12, 0, 0.42)
			mano.rotation.y = h.rotation.y
			mano.play("mano_hombro", 1.0, 0.1)
		for g: Dictionary in v._g:
			for q: Vector3 in g.d:
				if not q.is_finite() or q.length() > 0.5: malo += 1
		var r := h.global_position
		var ang := h.rotation.y + ((PI * 0.5 if k % 2 else PI * 1.22) if t < 5.0 else 0.6)
		c.position = r + Vector3(sin(ang) * 3.4, 1.15, cos(ang) * 3.4)
		c.look_at(r + Vector3.UP * 0.98)
		if t >= fotos[k]:
			var m := ""
			for g: Dictionary in v._g:
				var s := 0.0
				for q: Vector3 in g.d: s = maxf(s, q.length())
				m += " %.3f" % s
			print("#%.2f corrimiento%s" % [t, m])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [a[1], k])
			k += 1
		await get_tree().process_frame
	var u := Time.get_ticks_usec()
	for i in 200: v._process_modification_with_delta(0.016)
	print("#costo %.3f ms por cuadro; malos %d" % [(Time.get_ticks_usec() - u) / 200000.0, malo])
	get_tree().quit()

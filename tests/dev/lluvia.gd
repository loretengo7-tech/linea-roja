extends Node3D
## Lluvia contra un techo, sin ciudad: -- <salida.png> [clima]. Cuenta las gotas que se ven afuera y las que se ven debajo del techo (tienen que ser cero).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.7, 12), Vector3(0, 2.4, 0))
	var sky := WorldSky.new()
	add_child(sky)
	var total := [0, 0]
	for q: Array in [[Vector3(0, -0.1, 0), Vector3(80, 0.2, 80), Color(0.25, 0.25, 0.27)], [Vector3(10.5, 4.2, 2.5), Vector3(20, 0.2, 25), Color(0.1, 0.02, 0.02)], [Vector3(0, 6, -9), Vector3(60, 12, 0.3), Color(0.02, 0.02, 0.02)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[1]
		var t := StandardMaterial3D.new()
		t.albedo_color = q[2]
		t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.material = t
		m.mesh = b
		m.position = q[0]
		add_child(m)
	sky.snap(15.0, "clear")
	var fotos := []
	for clima: String in ["clear", a[1] if a.size() > 1 else "rain"]:
		sky.snap(15.0, clima)
		for i in 40:
			sky.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
			await get_tree().process_frame
	for i in 12:
		sky.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
		await get_tree().process_frame
		var con := get_viewport().get_texture().get_image()
		sky._rain.visible = false
		sky._splash.visible = false
		RenderingServer.force_draw(false, 0.0)
		var sin_ := get_viewport().get_texture().get_image()
		sky._rain.visible = true
		sky._splash.visible = true
		if i == 11: con.save_png(a[0])
		# la pared del fondo se ve a la izquierda al aire libre y a la derecha solo por debajo del techo
		for e: Array in [[0, Rect2(0.05, 0.2, 0.35, 0.3)], [1, Rect2(0.58, 0.40, 0.2, 0.12)]]:
			var r: Rect2 = e[1]
			for y in range(int(r.position.y * con.get_height()), int(r.end.y * con.get_height())):
				for x in range(int(r.position.x * con.get_width()), int(r.end.x * con.get_width())):
					if absf(con.get_pixel(x, y).g - sin_.get_pixel(x, y).g) > 0.02: total[e[0]] += 1
	print("rain ", sky.state.rain, " emite ", sky._rain.emitting, " ratio ", sky._rain.amount_ratio, " techo ", sky._techo.visible, " ", sky._techo.global_position, " gotas ", sky._rain.global_position, " fps ", Engine.get_frames_per_second(), " cielo quieto ", sky.is_processing())
	print("RESULTADO lluvia: ", total[0], " puntos de gota afuera, ", total[1], " bajo techo")
	get_tree().quit()

extends Node3D
## Hoja con las animaciones libres: godot --path . res://tests/dev/libre.tscn -- salida.png sexo anim anim...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Estilo.anime = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.62, 0.7)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	const N := 6
	var names := a.slice(2)
	var hs := []
	for r in names.size():
		for c in N:
			var l := Look.default_look(a[1])
			var h := Human.create(l)
			add_child(h)
			h.position = Vector3(c * 1.5, -r * 2.15, 0)
			h.rotation.y = 0.95 + PI
			hs.append([h, names[r], (c + 0.5) / N])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = names.size() * 2.15 + 0.1
	if OS.has_environment("BAJO"):
		cam.rotation.x = 0.7
	cam.position = Vector3((N - 1) * 0.75, 1.05 - (names.size() - 1) * 1.075, 10)
	add_child(cam)
	if OS.has_environment("BAJO"):
		cam.position = Vector3(cam.position.x, cam.position.y - 6.0, 7.5)
	await get_tree().process_frame
	for e: Array in hs:
		if e[0].knows(e[1]):
			e[0].anim.stop()
			e[0].anim.play(e[1], 0.0, 0.0001)
			e[0].anim.seek(e[0].anim.get_animation(e[1]).length * e[2], true)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

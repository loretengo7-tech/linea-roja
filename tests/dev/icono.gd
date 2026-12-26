extends Node
## Fondos en 3D para el icono. -- salida
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	SaveSystem.data.settings.quality = 3
	GraphicsSettings.apply()
	var m := MenuStage.new()
	m.luces = 12
	m._luna = Vector3(0.0, 0.10, -1.0)
	add_child(m)
	m.set_process(false)
	var h := m.akari
	var yo := Human.create(StoryRun.look_of("ren").duplicate(true), true)
	m.add_child(yo)
	yo.position = Vector3(50, 0, 0)
	Vuelo.en(yo)
	var c := m.cam
	var foto := func(n: String) -> void:
		for i in 26: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], n])
	for n in get_tree().root.find_children("*", "StaticBody3D", true, false): pass
	# de cerca, con la luna detras de la cabeza
	h.position = Vector3(1.35, 0, -4.2)
	h.rotation.y = PI - 0.45
	h.play("idle", 1.0, 0.0)
	Rostro.en(h).poner("dulce", 1.0, 0.01)
	c.fov = 24.0
	c.position = Vector3(1.35, 1.30, -2.35)
	c.look_at(Vector3(1.35, 1.42, -4.2))
	await foto.call("cara")
	h.rotation.y = PI + 0.7
	Rostro.en(h).poner("sonrisa_llorosa", 1.0, 0.01)
	c.fov = 21.0
	await foto.call("cara2")
	# de espaldas las dos personas, mirando la luna
	h.position = Vector3(0.75, 0, -5.4)
	h.rotation.y = 0.0
	yo.position = Vector3(1.95, 0, -5.4)
	yo.play("idle", 1.0, 0.0)
	c.fov = 34.0
	c.position = Vector3(1.35, 0.75, 0.6)
	c.look_at(Vector3(1.35, 1.75, -5.4))
	await foto.call("dos")
	yo.position.x = 60.0
	h.position = Vector3(1.35, 0, -5.4)
	h.rotation.y = 0.35
	c.fov = 27.0
	c.position = Vector3(1.35, 0.55, -0.6)
	c.look_at(Vector3(1.35, 1.35, -5.4))
	await foto.call("sola")
	get_tree().quit()

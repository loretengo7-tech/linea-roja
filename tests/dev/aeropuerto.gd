extends Node3D
## La terminal sola, con su gente: -- <carpeta> <id> <hora> "nombre,x,y,z,mirax,miray,miraz;..." en el marco del aeropuerto (z negativa hacia adentro).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	Pais.ensure()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	Life.running = false
	Life.s.minutes = 1440.0 * 40 + float(a[2]) * 60.0
	var sky := WorldSky.new()
	add_child(sky)
	sky.set_process(false)
	sky.snap(float(a[2]), "clear")
	var o := Aeropuerto.new()
	o.sitio = Aeropuerto.de(a[1])
	add_child(o)
	o.armar()
	var m := Aeropuerto.marco(o.sitio)
	var f := ShibFolk.new()
	add_child(f)
	f.setup(PaisSitios.Senda.de(o))
	o.pasajeros(f)
	var medio := m * Vector3(0, 0, -60)
	f.prime(medio)
	var cam := Camera3D.new()
	cam.fov = 66
	cam.far = 1500.0
	add_child(cam)
	cam.make_current()
	RenderingServer.render_loop_enabled = false      # se dibujan solo los ultimos cuadros de cada foto; pide --fixed-fps
	var t := 4.0
	for v: String in a[3].split(";"):
		var q := v.split(",")
		cam.look_at_from_position(m * Vector3(float(q[1]), float(q[2]), float(q[3])), m * Vector3(float(q[4]), float(q[5]), float(q[6])))
		for i in 170:
			if i == 164: RenderingServer.render_loop_enabled = true
			t += 0.05
			f.tick(0.05, t, medio, 0.0)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], q[0]])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

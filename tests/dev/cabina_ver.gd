extends Node3D
## La cabina del avion con el carrito, el cartel y los pasajeros: -- <carpeta>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var s := WorldSky.new()
	add_child(s)
	s.set_process(false)
	s.snap(15.0, "clear")
	add_child(Models.avion(["cabina"]))
	var fila := 6
	var z: float = AirRide.CZ + AirRide.Z0 + (fila + 0.62) * AirRide.PASO_FILA
	var l := OmniLight3D.new()
	l.position = Vector3(0, AirRide.PISO + 1.7, z)
	l.omni_range = 7.0
	l.light_energy = 1.5
	l.light_color = Color(1.0, 0.93, 0.84)
	add_child(l)
	var c := Cabina.new()
	add_child(c)
	c.armar(AirRide.PISO, z, AirRide.CZ + AirRide.Z0 - 0.2, AirRide.CZ + AirRide.Z0 + 11.6, 5)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for e: Array in [[4, 1.18], [5, -0.65], [6, 1.18], [3, -1.18], [3, 0.65]]:
		var h := Human.create(Look.random_look(r), true)
		add_child(h)
		h.position = Vector3(e[1], AirRide.PISO, AirRide.CZ + AirRide.Z0 + (int(e[0]) + 0.62) * AirRide.PASO_FILA)
		h.play("sit")
	c.sacude = 0.0
	c._aviso(false, false)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 66.0
	var n := 0
	for q: Array in [[Vector3(-0.68, 1.18, z - 0.17), Vector3(0.0, 0.95, z - 1.6), 1.7], [Vector3(-0.68, 1.18, z - 0.17), Vector3(0.3, 1.0, z - 0.5), 0.32], [Vector3(-1.74, 1.18, z - 0.17), Vector3(0.0, 1.5, z - 2.2), 1.2]]:
		c._z = z - float(q[2])
		c._pone()
		c._azafata.play("idle")
		c._aviso(n == 2, false)
		cam.look_at_from_position(q[0] + Vector3.UP * AirRide.PISO, q[1] + Vector3.UP * AirRide.PISO)
		s.follow(cam.global_transform, Vector3.ZERO, cam.position)
		for i in 10: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/cab_%d.png" % [a[0], n])
		n += 1
	get_tree().quit()

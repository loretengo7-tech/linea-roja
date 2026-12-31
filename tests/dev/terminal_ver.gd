extends Node3D
## -- <carpeta> "nombre,u,y,v,haciau,haciay,haciav;..." [hora]    Fotos de la terminal de Haneda en su propio marco. Antes prueba que las escaleras lleven a alguien.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(9, {"name": "Prueba", "surname": "", "look": Look.default_look()}, "vida")
	CityPlan.ensure()
	Pais.ensure()
	var hora := float(a[2]) if a.size() > 2 else 15.0
	Life.s.minutes = 1440.0 + hora * 60.0
	var sky := WorldSky.new()
	add_child(sky)
	sky.set_process(false)
	sky.open = 1.0
	sky.env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.snap(hora, "clear")
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000.0
	cam.fov = 66
	cam.make_current()
	GraphicsSettings.adaptive = false
	GraphicsSettings.level = 2
	var s := Aeropuerto.de("haneda")
	var o := Aeropuerto.new()
	o.sitio = s
	add_child(o)
	o.armar()
	var m := Aeropuerto.marco(s)
	# alguien quieto en cada escalera: tiene que llegar solo al otro piso; el balcon y el puente se caminan hasta la terraza
	RenderingServer.render_loop_enabled = false      # necesita --fixed-fps
	cam.global_position = m * Vector3(65, 2, -50)
	var mal := 0
	for e: Array in [["sube", Vector3(TerminalMov.SUBE_U, 0.3, -TerminalMov.V0 - 0.95), 1.0], ["baja", Vector3(TerminalMov.BAJA_U, 4.3, -TerminalMov.V1 + 0.95), -1.0]]:
		var c := _cuerpo(m * (e[1] as Vector3))
		var llego := -1.0
		for f in 60 * 26:
			await get_tree().physics_frame
			c.velocity = Vector3(0, c.velocity.y - 9.8 / 60.0 if not c.is_on_floor() else -0.5, 0)
			c.move_and_slide()
			var q := m.affine_inverse() * c.global_position
			if (q.y > 4.0 if e[2] > 0.0 else q.y < 0.35) and llego < 0.0:
				llego = f / 60.0
				break
		print("ESCALERA ", e[0], " llega en %.1f s" % llego, " queda en ", m.affine_inverse() * c.global_position)
		mal += int(llego < 5.0)
		c.queue_free()
	var p := _cuerpo(m * Vector3(70.7, 4.3, -72.0))
	for f in 60 * 12:
		await get_tree().physics_frame
		p.velocity = m.basis * Vector3(1.4, 0, 0) + Vector3(0, p.velocity.y - 9.8 / 60.0 if not p.is_on_floor() else -0.5, 0)
		p.move_and_slide()
	var fin := m.affine_inverse() * p.global_position
	print("PUENTE hasta ", fin)
	mal += int(fin.x < 84.0 or absf(fin.y - 4.2) > 0.3)
	print("RESULTADO terminal: %d mal" % mal)
	print("GENTE ", o._gente.map(func(h: Human) -> String: return "%s %s %s" % [m.affine_inverse() * h.global_position, h.visible, h.get_child_count()]))
	RenderingServer.render_loop_enabled = true
	if a.size() < 2 or a[1] == "":
		get_tree().quit(mal)
		return
	for l: String in a[1].split(";"):
		var q := l.split(",")
		var de := Vector3(float(q[1]), float(q[2]), -float(q[3]))
		var hacia := Vector3(float(q[4]), float(q[5]), -float(q[6]))
		cam.look_at_from_position(m * de, m * hacia)
		RenderingServer.render_loop_enabled = false
		for i in 260: await get_tree().process_frame      # que aparezca la gente
		RenderingServer.render_loop_enabled = true
		for i in 5: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/%s.png" % q[0])
	get_tree().quit(mal)


func _cuerpo(p: Vector3) -> CharacterBody3D:
	var c := CharacterBody3D.new()
	var k := CollisionShape3D.new()
	k.shape = CapsuleShape3D.new()
	k.shape.radius = 0.28
	k.shape.height = 1.7
	k.position.y = 0.85
	c.add_child(k)
	c.floor_snap_length = 0.3
	add_child(c)
	c.global_position = p
	return c

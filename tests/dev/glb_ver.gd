extends Node3D
## Mira un .glb de cualquier carpeta: -- <salida> <archivo> <hora> giro,alto,distancia,fov ... (o @x,y,z,mx,my,mz)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	var s := WorldSky.new()
	add_child(s)
	s.set_process(false)
	s.snap(float(a[2]), "clear")
	var g := GLTFDocument.new()
	var e := GLTFState.new()
	g.append_from_file(a[1], e)
	var n := g.generate_scene(e) as Node3D
	add_child(n)
	var c := AABB()
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		c = b if c.size == Vector3.ZERO else c.merge(b)
		if a.size() < 5: print("RES ", m.name, " ", b.position.snapped(Vector3.ONE * 0.1), " ", b.size.snapped(Vector3.ONE * 0.1))
	print("RES caja ", c)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for i in range(3, a.size()):
		var q := a[i].trim_prefix("@").split_floats(",")
		if a[i][0] == "@": cam.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
		else:
			cam.fov = q[3]
			cam.look_at_from_position(c.get_center() + Vector3(sin(deg_to_rad(q[0])), q[1], cos(deg_to_rad(q[0]))) * q[2] * c.size.length(), c.get_center())
		s.follow(cam.global_transform, Vector3.ZERO, cam.position)
		RenderingServer.render_loop_enabled = true
		for k in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i - 3])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

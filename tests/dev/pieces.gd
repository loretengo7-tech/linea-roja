extends Node3D
## Hojas de muebles: -- carpeta prefijo[,prefijo|=id...] [desde] [columnas]   12 x 5 por hoja (o columnas x 2 bien grandes), cada uno llevado al mismo tamaño y con su nombre.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GraphicsSettings.adaptive = false
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	var ids := Models.furn_ids().filter(func(id: String) -> bool:
		for q: String in a[1].split(","):
			if id.begins_with(q) or "=" + id == q: return true
		return false)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.32, 0.35)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 1.0)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.0
	add_child(cam)
	cam.position = Vector3(5.8, -3.1, 20)
	var page := 0
	var nc := int(a[3]) if a.size() > 3 else 12
	var per := nc * 2 if nc < 12 else 60
	if nc < 12:
		cam.size = 2.62
		cam.position = Vector3((nc - 1) * 0.525, -0.78, 20)
	for from in range(int(a[2]) if a.size() > 2 else 0, ids.size(), per):
		var root := Node3D.new()
		add_child(root)
		for i in mini(per, ids.size() - from):
			var id: String = ids[from + i]
			var m := MeshInstance3D.new()
			m.mesh = Models.furn(id)
			var b := Models.furn_box(id)
			var k := 0.86 / maxf(b.size.y, Vector2(b.size.x, b.size.z).length() * 0.92)
			var piv := Node3D.new()
			root.add_child(piv)
			piv.position = Vector3(i % nc * 1.05, -(i / nc) * 1.4, 0)
			piv.rotation_degrees = Vector3(18, 0, 0)
			var q := Node3D.new()
			piv.add_child(q)
			q.rotation_degrees.y = -28
			q.scale = Vector3.ONE * k
			q.add_child(m)
			m.position = -b.get_center()
			var t := Label3D.new()
			t.text = id
			t.font_size = 24
			t.pixel_size = 0.0042
			t.no_depth_test = true
			root.add_child(t)
			t.position = piv.position + Vector3(0, -0.60, 1)
		for i in 5: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/h%d.png" % [a[0], page])
		page += 1
		root.queue_free()
	print("#", ids.size(), " piezas, ", page, " hojas")
	get_tree().quit()

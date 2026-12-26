extends Node3D
## Muestrario del bosque: todas las piezas en fila con su nombre.  -- salida.png [ancho de celda] [columnas] [ids separados por coma]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Models.bosque("sugi")
	var ids: Array = Array(String(a[3]).split(",")) if a.size() > 3 else Models._bosque.keys()
	var w := float(a[1]) if a.size() > 1 else 3.0
	var cols := int(a[2]) if a.size() > 2 else 10
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a9cfe8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("aebfe0")
	e.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-48, 35, 0)
	l.shadow_enabled = true
	add_child(l)
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	(g.mesh as PlaneMesh).size = Vector2(400, 400)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("6f8f52")
	g.material_override = gm
	add_child(g)
	for i in ids.size():
		var m := MeshInstance3D.new()
		m.mesh = Models.bosque(ids[i])
		m.position = Vector3((i % cols) * w, 0, (i / cols) * w * 1.3)
		add_child(m)
		var t := Label3D.new()
		t.text = "%s %d" % [ids[i], (m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3]
		t.pixel_size = w * 0.0024
		t.font_size = 48
		t.modulate = Color.BLACK
		t.outline_size = 0
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.position = m.position + Vector3(0, 0.05 * w, w * 0.42)
		add_child(t)
	var f := ceili(ids.size() / float(cols))
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = maxf(cols * w * 0.62, f * w * 1.3 * 0.75)
	c.far = 900.0
	add_child(c)
	var q := Vector3((cols - 1) * w * 0.5, w * 0.3, (f - 1) * w * 0.65)
	c.position = q + Vector3(0, 0.62, 1).normalized() * 300.0
	c.look_at(q)
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

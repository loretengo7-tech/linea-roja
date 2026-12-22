extends Node3D
## Vista de catalogo: -- out.png modelo.glb desde cantidad [ancho de celda]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.26)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment.glow_enabled = true
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	var root := (load("res://assets/models/" + a[1] + ".glb") as PackedScene).instantiate()
	var ms := root.find_children("*", "MeshInstance3D", true, false)
	var from := int(a[2])
	var n := int(a[3])
	var cols := int(ceilf(sqrt(n * 2.0)))
	var rows := int(ceilf(float(n) / cols))
	var names := ""
	for i in n:
		if from + i >= ms.size(): break
		var src: MeshInstance3D = ms[from + i]
		names += "%d:%s " % [i, src.name]
		var mi := MeshInstance3D.new()
		mi.mesh = src.mesh
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, WorldMaterials.for_slot(mi.mesh.surface_get_material(s)))
		var bb := mi.mesh.get_aabb()
		var k := 1.0 / maxf(bb.size.length(), 0.01)
		var piv := Node3D.new()
		add_child(piv)
		piv.position = Vector3((i % cols - (cols - 1) * 0.5), ((rows - 1) * 0.5 - i / cols), 0)
		piv.rotation_degrees = Vector3(18, -32, 0)
		piv.scale = Vector3.ONE * k
		piv.add_child(mi)
		mi.position = -bb.get_center()
	print("#", names)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 1.02
	cam.position.z = 5
	if cols / float(rows) > 2.16: cam.size = cols / 2.16
	await get_tree().create_timer(0.3).timeout
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

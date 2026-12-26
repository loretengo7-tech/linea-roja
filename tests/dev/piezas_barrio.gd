extends Node3D
## -- salida.png hora "id,id,..."   Fila de piezas de barrio (Models.roji) sobre asfalto, para mirarlas de cerca.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	var s := WorldSky.new()
	add_child(s)
	var post := PostFX.new()
	add_child(post)
	post.sun = s.sun
	var cam := Camera3D.new()
	add_child(cam)
	post.camera = cam
	RenderingServer.global_shader_parameter_set("city_k", 1.0)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	(piso.mesh as PlaneMesh).size = Vector2(60, 60)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.32, 0.33, 0.37)
	piso.material_override = g
	add_child(piso)
	var x := 0.0
	var alto := 2.0
	for id: String in a[2].split(","):
		var n := MeshInstance3D.new()
		n.mesh = Models.roji(id)
		var b := n.mesh.get_aabb()
		n.position.x = x - b.position.x
		x += b.size.x + 0.25
		alto = maxf(alto, b.end.y)
		add_child(n)
	s.snap(float(a[1]), "clear")
	cam.fov = 40.0
	var c := Vector3(x * 0.5, alto * 0.42, 0)
	cam.look_at_from_position(c + Vector3(-x * 0.12, 0.9, maxf(x * 0.80, alto * 1.7)), c)
	for i in 8:
		s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

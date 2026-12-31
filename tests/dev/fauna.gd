extends Node3D
## Animales y plantas de cerca, sin el pais: -- <salida> <aves|matas|agua>. Con ESTILO=... Escribe <salida>_0.png, _1.png...
var cam := Camera3D.new()
var sky := WorldSky.new()
var f := Fauna.new()
var a := OS.get_cmdline_user_args()


func _pon(m: MultiMeshInstance3D, l: Array) -> void:
	for i in l.size():
		m.multimesh.set_instance_transform(i, l[i][0])
		m.multimesh.set_instance_custom_data(i, l[i][1])
	f._listo(m, l.size(), Vector3.ZERO, 60.0)


func _foto(i: int, de: Vector3, a_: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(de, a_)
	sky.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
	for k in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i])


func _plano(t: Vector2, y: float, m: Material) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		s.set_color(Color(0.05, 0, 0))
		s.set_normal(Vector3.UP)
		s.set_uv(q * t * 0.5)
		s.add_vertex(Vector3(q.x * t.x * 0.5, y, q.y * t.y * 0.5))
	var n := MeshInstance3D.new()
	n.mesh = s.commit()
	n.material_override = m
	add_child(n)


func _ready() -> void:
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	add_child(sky)
	sky.set_process(false)
	sky.snap(16.0 if a[1] == "aves" else 11.0, "clear")
	add_child(cam)
	add_child(f)
	var piso := StandardMaterial3D.new()
	piso.albedo_color = Color(0.20, 0.27, 0.10) if a[1] != "agua" else Color(0.34, 0.29, 0.22)
	piso.roughness = 1.0
	_plano(Vector2(80, 80), 0.0 if a[1] != "agua" else -0.4, piso)
	for k in 3: await get_tree().process_frame
	match a[1]:
		"aves":
			_pon(f._ga, [[Transform3D(Basis(Vector3.UP, 1.2), Vector3(-0.9, 0, 0)), Color(0.3, 0, 0, 1)], [Transform3D(Basis(Vector3.UP, 1.4), Vector3(0.25, 0, 0)), Color(0.6, 0, 1, 1)], [Transform3D(Basis(Vector3.UP, 0.9), Vector3(1.5, 0.7, 0)), Color(0.9, 1, 0, 1)]])
			await _foto(0, Vector3(0.3, 1.0, 4.2), Vector3(0.3, 0.75, 0), 40)
			f._ga.visible = false
			_pon(f._mi, [[Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.42), Vector3(-0.9, 6, -4)), Color(0.3, 1, 0, 1)], [Transform3D(Basis(Vector3.UP, 2.5) * Basis(Vector3.BACK, -0.3), Vector3(1.5, 6.5, -4)), Color(0.8, 1, 0, 1)]])
			await _foto(1, Vector3(0, 1.6, 2), Vector3(0.2, 6.2, -4), 30)
			f._mi.visible = false
			var l := []
			for i in 5: l.append([Transform3D(Basis.IDENTITY, Vector3(-0.3 + i * 0.15, 1.3, 0)), Color(0.13 + i * 0.19, 0.12, 500.0, 0.045)])
			_pon(f._li, l)
			await _foto(2, Vector3(0, 1.45, 0.75), Vector3(0, 1.3, 0), 40)
		"matas":
			var i := 0
			for id: String in ["matorral", "sombra", "juncal"]:
				add_child(Models.multi(Models.mancha(id), [Transform3D(Basis.IDENTITY, Vector3(-3.4 + i * 3.4, 0, 0))]))
				i += 1
			var hu := Human.create(StoryRun.look_of("akari").duplicate(true))
			add_child(hu)
			hu.position = Vector3(0.75, 0, -0.75) if a.size() > 2 else Vector3(-2.45, 0, -0.45)
			hu.rotation.y = 0.4
			hu.play("walk")
			await _foto(0, Vector3(hu.position.x - 0.3, 2.3, 4.2), hu.position + Vector3(0, 0.6, 0), 42)
			RenderingServer.global_shader_parameter_set("quien", Vector4(hu.position.x, 0, hu.position.z, 0.45))
			await _foto(1, Vector3(hu.position.x - 0.3, 2.3, 4.2), hu.position + Vector3(0, 0.6, 0), 42)
		"agua":
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/arroyo.gdshader")
			m.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
			_plano(Vector2(6, 40), 0.0, m)
			var l := []
			for i in 7: l.append([Transform3D(Basis(Vector3.UP, 0.4 * sin(i * 3.0)).scaled(Vector3.ONE * (0.22 + 0.02 * i)), Vector3(-1.9 + 0.55 * (i % 4), -0.015, 0.7 - 0.6 * (i / 3))), Color(i * 0.14, 0, 0.1, 0.62)])
			_pon(f._pe, l)
			var hu := Human.create(StoryRun.look_of("akari").duplicate(true))
			add_child(hu)
			hu.position = Vector3(1.2, -0.25, -0.2)
			hu.play("walk")
			RenderingServer.global_shader_parameter_set("pisa_agua", Vector4(1.2, -0.2, 0.8, 1.35))
			await _foto(0, Vector3(-0.4, 2.3, 3.6), Vector3(0.1, 0.1, -0.2), 45)
	get_tree().quit()

extends Node3D
## -- carpeta hora nombre  Pisadas y ruedas sobre nieve, arena, tierra y piso mojado, con la luz del juego.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	var s := WorldSky.new()
	add_child(s)
	var cam := Camera3D.new()
	add_child(cam)
	var c := [Color(0.80, 0.84, 0.90), Color(0.66, 0.56, 0.40), Color(0.27, 0.20, 0.13), Color(0.42, 0.40, 0.38)]
	var h := Huellas.new()
	add_child(h)
	for i in 4:
		var m := MeshInstance3D.new()
		m.mesh = PlaneMesh.new()
		(m.mesh as PlaneMesh).size = Vector2(2.6, 14)
		m.position = Vector3(i * 2.6 - 3.9, 0, -5)
		var g := StandardMaterial3D.new()
		g.albedo_color = c[i]
		g.roughness = 0.9
		m.material_override = g
		add_child(m)
		for k in 14:
			h._gotas = 1.0 - k * 0.06
			h.pisada(Vector3(m.position.x - 0.6, 0, 1.0 - k * 0.72), 0.0, Vector3.UP, ["grass", "sand", "dirt", "sidewalk"][i], 1.0 if i == 0 else 0.0, i == 3, 1.4)
		for l: float in [0.1, 0.9]:
			for k in 24:
				if i < 3: h._pon(Vector3(m.position.x + l, 0, 1.0 - k * 0.42), Basis.IDENTITY, Vector3.UP, Vector2(0.20, 0.44), i + 4, 1.0)
	h.tick(0.1, 0.0)
	s.snap(float(a[1]), "clear")
	cam.fov = 62.0
	cam.look_at_from_position(Vector3(0, 2.3, 3.6), Vector3(0, 0, -1.6))
	for f in 6:
		s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], a[2]])
	get_tree().quit()

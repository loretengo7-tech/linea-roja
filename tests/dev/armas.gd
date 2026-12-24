extends Node3D
## Hoja de armas en la mano: godot --path . res://tests/dev/armas.tscn -- salida.png  (arriba quieto, en el medio apuntando, abajo corriendo y apuntando de costado)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Estilo.anime = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.62, 0.7)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var ids := ["pistola", "sub", "escopeta", "rifle", "bate", "katana"]
	for r in 3:
		for c in ids.size():
			var h := Human.create(Look.default_look("f" if (c + r) % 2 else "m") if not (r == 1 and c >= 4) else Look.hero_look("toji" if c == 5 else "frieren"))
			add_child(h)
			h.position = Vector3(c * 1.7, -r * 2.15, 0)
			h.rotation.y = 0.9 + PI if r < 2 else PI * 0.75
			var u := Upper.of(h)
			u.wield(ids[c])
			h.play(["idle", "u_walk", "u_jog"][r] if c < 4 else ["idle", "u_slash_a", "u_slash_b"][r])
			if r > 0 and c < 4:
				u.goal = 1.0
				u.weight = 1.0
				u.pitch = [0.0, 0.3, -0.2, 0.0][c]
				u.yaw = 0.0 if r == 1 else 0.9
			h.anim.seek(0.18, true)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.6
	cam.position = Vector3(4.25, -1.1, 10)
	add_child(cam)
	if a.size() > 2:      # x y tamaño: acercar
		cam.position = Vector3(float(a[1]), float(a[2]), 10)
		cam.size = float(a[3])
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()

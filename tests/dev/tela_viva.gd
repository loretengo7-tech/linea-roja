extends Node3D
## La ropa en un recorrido: camina, trota, frena en seco, gira, saluda. -- carpeta [quien] [cada cuantos cuadros] [solo estas posturas, con comas]      Exige --fixed-fps 60.
## [segundos, velocidad, rumbo en grados, animacion fija]
const TRAMOS := [[1.3, 1.55, 0, ""], [1.9, 4.3, 0, ""], [1.2, 0.0, 0, "idle"], [0.9, 0.0, 180, "idle"], [1.4, 1.55, 180, ""], [0.8, 0.0, 90, "idle"], [1.5, 0.0, 0, "wave"]]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var cada := int(a[2]) if a.size() > 2 else 2
	GraphicsSettings.level = 3
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("5c6f8c")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.75, 0.75, 0.86)
	e.environment.ambient_light_energy = 0.8
	add_child(e)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 145, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 28.0
	add_child(cam)
	var h := Human.create(StoryRun.look_of(a[1] if a.size() > 1 else "akari").duplicate(true), false)
	add_child(h)
	RenderingServer.render_loop_enabled = false      # exige --fixed-fps
	h.play("idle", 1.0, 0.0)
	for i in 90: await get_tree().process_frame
	var v := 0.0
	var f := 0
	var n := 0
	var tramos := TRAMOS if a.size() < 4 else Array(a[3].split(",")).map(func(q: String) -> Array: return [1.0, 0.0, 0, q])
	for t: Array in tramos:
		for i in int(t[0] * 60.0):
			v = move_toward(v, t[1], (9.0 if t[1] < v else 6.0) / 60.0)
			h.rotation.y += clampf(angle_difference(h.rotation.y, deg_to_rad(t[2])), -0.11, 0.11)
			h.position -= h.global_basis.z * v / 60.0
			if v > 0.05:
				var q := "n_walk" if v < 2.6 else "n_jog"
				h.play(q, v / float(h.gait.get(q, 1.0)), 0.25)
			else:
				h.play(t[3] if t[3] != "" else "idle", 1.0, 0.25)
			cam.look_at_from_position(h.position + Vector3(1.9, 1.15, -2.6), h.position + Vector3(0, 0.88, 0))
			if OS.get_environment("CERCA") != "":      # el cuello y los hombros
				var g := float(OS.get_environment("CERCA"))
				var alto: float = (h.skeleton.global_transform * h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 Neck"))).origin.y - h.position.y
				cam.look_at_from_position(h.position + Vector3(sin(g), 0.0, -cos(g)) * 1.25 + Vector3(0, alto + 0.05, 0), h.position + Vector3(0, alto - 0.18, 0))
			var foto := f % cada == 0
			RenderingServer.render_loop_enabled = foto
			await get_tree().process_frame
			if foto:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [a[0], n], 0.92)
				n += 1
			f += 1
	print("LISTO ", n)
	get_tree().quit()

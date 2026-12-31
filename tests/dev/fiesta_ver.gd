extends Node3D
## Lo que se arma en la escuela en los dias de fiesta, sobre un patio liso con chicos: -- <carpeta>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var s := WorldSky.new()
	add_child(s)
	s.set_process(false)
	s.snap(10.5, "clear")
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(80, 80)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.52, 0.45, 0.35)
	piso.mesh.material = m
	add_child(piso)
	var casa := MeshInstance3D.new()
	casa.mesh = BoxMesh.new()
	casa.mesh.size = Vector3(40, 8, 6)
	casa.position = Vector3(0, 4, -3.0)
	casa.mesh.material = m.duplicate()
	casa.mesh.material.albedo_color = Color(0.78, 0.75, 0.68)
	add_child(casa)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 60.0
	var campus := CampusWorld.new()
	var hs: Array = []
	for i in 8:
		var h := Human.create(campus._uniform(i), true)
		add_child(h)
		hs.append(h)
	for q: Array in [["ingreso", Vector3(2.5, 1.7, 8.5), Vector3(-0.2, 1.4, 0)], ["cultura", Vector3(4.0, 1.9, 15.5), Vector3(-1.0, 1.4, 6.0)], ["deportes", Vector3(9.0, 3.2, 24.0), Vector3(-3.0, 1.4, 8.0)]]:
		var f := FiestaEscolar.new()
		add_child(f)
		f.armar(q[0], false, func(x: float, z: float) -> Vector3: return Vector3(x, 0, z))
		for i in 8:
			var p := Vector3((i % 4 - 1.5) * 1.0, 0, 3.2 + (i / 4) * 1.1)
			var y := 0.0
			var g := "clap" if i % 3 == 1 else "idle"
			if q[0] == "cultura":
				p = f.puestos[i / 3] + Vector3((i % 3) * 0.8 - 0.8, 0, 0.3)
				g = ["idle", "talk", "eat"][i % 3]
			if q[0] == "deportes":
				p = Vector3(-7.0 + i * 1.35, 0, 17.0) if i > 1 else Vector3(-1.0 + i * 1.6, 0, 14.25 + i * 1.5)
				g = ["cheer", "clap", "idle2"][i % 3]
				y = 0.0 if i > 1 else -PI * 0.5
			hs[i].position = p
			hs[i].rotation.y = y
			if i < 2 and q[0] == "deportes": hs[i].locomote(4.8)
			else: hs[i].play(g)
		cam.look_at_from_position(q[1], q[2])
		s.follow(cam.global_transform, Vector3.ZERO, cam.position)
		for i in 18:
			if q[0] == "deportes": for j in 2: hs[j].locomote(4.8)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/fie_%s.png" % [a[0], q[0]])
		f.free()
	campus.free()
	get_tree().quit()

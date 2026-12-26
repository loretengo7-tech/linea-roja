extends "res://tests/dev/stage.gd"
## Todas las puestas de la historia, una foto de cada una:  -- carpeta/ultima.png [nombre,nombre...]
func shot(a: PackedStringArray) -> void:
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var quien := {}
	var con := {}
	var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/story.json"))
	for k: String in h:
		if h[k] is Array:
			for e: Variant in h[k]:
				if e is Dictionary:
					for p: Variant in e.get("steps", []):
						if p is Dictionary and p.has("puesta"):
							quien[p.puesta] = p.who
							con[p.puesta] = p.get("con", [])
	cam.fov = 34
	var carpeta := a[0].get_base_dir()
	for que: String in (a[1].split(",") if a.size() > 1 else PackedStringArray(Utileria.PUESTAS.keys())):
		var r := Node3D.new()
		add_child(r)
		r.add_child(Utileria.montar(que, Vector3.ZERO, Vector3(0, 0, 1), func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z)))
		var pos := {quien.get(que, "akari"): Vector2.ZERO, "yo": Vector2(0, 1.75), "akari": Vector2(1.15, 1.35)}
		if quien.get(que, "akari") == "akari":
			pos.akari = Vector2.ZERO
		for c: Array in con.get(que, []):
			pos[c[0]] = Vector2(c[1], c[2])
		for w: String in pos:
			var lk: Dictionary = (Life.s.look if w == "yo" else StoryRun.look_of(w)).duplicate(true)
			var n := Human.create(lk, true)
			r.add_child(n)
			Rostro.en(n)
			var s := Utileria.asiento(que, w)
			var g := "idle"
			if s.is_empty():
				n.position = Vector3(-pos[w].x, 0, pos[w].y)
				n.rotation.y = PI if w == quien.get(que, "akari") else atan2(-(0.0 - n.position.x), -(0.0 - n.position.z))
			else:
				n.position = Vector3(-float(s[0]), float(s[3]) - Doing.SEAT_Y * n.skeleton.global_basis.get_scale().y if s[3] > 0.0 and s[4] == "sit" else float(s[3]), s[1])
				n.rotation.y = PI - deg_to_rad(float(s[2]))
				g = Sentado.gesto(n, s[4], g)
			if not "_con_" in g: n.knows(g)
			n.play(g, 1.0, 0.0)
		cam.position = Vector3(3.4, 2.0, 5.2)
		cam.look_at(Vector3(0.25, 0.75, 0.35))
		await get_tree().create_timer(0.35).timeout
		for i in 2: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [carpeta, que], 0.9)
		print("PUESTA ", que)
		r.queue_free()

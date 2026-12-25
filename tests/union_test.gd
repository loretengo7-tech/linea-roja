extends "res://tests/viajes_test.gd"
## Los tres barrios de Tokio en un solo mapa: se cruza de uno a otro sin corte, sin agujeros ni choques, y el GPS y el taxi tambien.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/union_test.tscn -- suelo|cruce|taxi


func _run(k: String) -> void:
	match k:
		"suelo": await _suelo()
		"cruce": await _cruce()
		"taxi":
			await _taxi(_at("akihabara", -10, -78), _at("shibuya", 78, -300), "de Akihabara a Shibuya")
			await _taxi(_at("shibuya", 307, 252), _at("tokio", 76, -330), "de Shibuya a Tokio")


func _ready() -> void:
	SaveSystem.path = "user://test_union_%d.json" % OS.get_process_id()
	Life.dir = "user://union_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.bank.earn(5000.0, "prueba")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var a := OS.get_cmdline_user_args()
	for k: String in (a if a.size() else PackedStringArray(["suelo", "cruce"])):
		await _run(k)
	print("RESULTADO union: %d mal" % bad)
	get_tree().quit(bad)


func _at(z: String, x: float, n: float) -> Vector3:
	var o: Vector3 = ShibuyaPlan.WARDS[z].origin
	return Vector3(o.x + x, ShibuyaPlan.height(o.x + x, o.z + n) + 0.2, o.z + n)


func _wait_side(z: String) -> bool:
	var s := 0.0
	while not (w.side and w.side.ward.id == z and w.side.done) and s < 60.0:
		await _sec(0.2)
		s += 0.2
	return w.side != null and w.side.done and w.side.ward.id == z


## Por el medio de cada avenida y de cada union: hay piso a la altura que dice el plano y pasa un auto.
func _suelo() -> void:
	for c: Array in [["akihabara", "shibuya"], ["tokio", "shibuya"]]:
		var l: Array = ShibuyaPlan.links(c[0], c[1])
		w.teleport(l[0][0] + Vector3.UP * 0.3)
		t("%s: queda %s al lado" % c, await _wait_side(c[1]))
		var lines: Array = l.duplicate()
		for s: Dictionary in ShibuyaPlan.wards[c[0]].streets:
			if s.name in ["Kyōkai-dori", "Shin-Meiji-dori"]:
				lines.append(s.pts)
		var sp := w.get_world_3d().direct_space_state
		var hole := 0
		var hit := 0
		var n := 0
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 1.2, 2.0)
		for p: PackedVector3Array in lines:
			for i in p.size() - 1:
				var k := maxi(1, int(p[i].distance_to(p[i + 1]) / 2.0))
				for j in k:
					var q := p[i].lerp(p[i + 1], j / float(k))
					var h := ShibuyaPlan.height(q.x, q.z)
					n += 1
					var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, h + 3.0, q.z), Vector3(q.x, h - 4.0, q.z), 1))
					if r.is_empty() or absf(r.position.y - h) > 0.35:
						hole += 1
						if hole < 6:
							print("    piso en (%.0f, %.0f): plano %.2f, choque %s" % [q.x - 3400.0, q.z, h, "nada" if r.is_empty() else "%.2f" % r.position.y])
					var s := PhysicsShapeQueryParameters3D.new()
					s.shape = box
					s.transform.origin = Vector3(q.x, h + 1.1, q.z)
					s.collision_mask = 1
					for x: Dictionary in sp.intersect_shape(s, 2):
						if x.collider is StaticBody3D:
							hit += 1
							if hit < 6:
								print("    choca en (%.0f, %.0f) con %s" % [q.x - 3400.0, q.z, x.collider.get_path()])
							break
		t("%s–%s: %d puntos con piso, %d sin" % [c[0], c[1], n, hole], hole == 0)
		t("%s–%s: libre de punta a punta (%d choques)" % [c[0], c[1], hit], hit == 0)


## Caminando a paso de auto de un barrio al otro y vuelta.
func _cruce() -> void:
	for c: Array in [["akihabara", "shibuya", Vector2(-60, 60), Vector2(78, -300)], ["shibuya", "tokio", Vector2(250, 230), Vector2(76, -330)], ["tokio", "akihabara", Vector2(76, -330), Vector2(-60, 60)]]:
		var a := _at(c[0], c[2].x, c[2].y)
		var b := _at(c[1], c[3].x, c[3].y)
		w.teleport(a)
		await _sec(1.0)
		var way := w.find_route(a, b)
		var len := StreetGraph.length(way)
		t("GPS de %s a %s: %.0f m (en linea recta %.0f)" % [c[0], c[1], len, a.distance_to(b)], len < a.distance_to(b) * 2.6)
		var seen := [w.zone]
		var empty := 0
		var slow := 0.0
		var u := 0.0
		var i := 0
		while i < way.size() - 1:
			var d := way[i].distance_to(way[i + 1])
			u += 20.0 / 60.0
			while i < way.size() - 1 and u > d:
				u -= d
				i += 1
				if i < way.size() - 1:
					d = way[i].distance_to(way[i + 1])
			if i >= way.size() - 1:
				break
			var q := way[i].lerp(way[i + 1], u / maxf(d, 0.01))
			q.y = ShibuyaPlan.height(q.x, q.z) + 0.15
			w.walker.global_position = q
			w.walker.velocity = Vector3.ZERO
			var t0 := Time.get_ticks_usec()
			await get_tree().physics_frame
			if w.zone != seen[-1]:
				seen.append(w.zone)
				slow = maxf(slow, (Time.get_ticks_usec() - t0) / 1000.0)
				empty += int(w.side == null or not w.side.visible)
		print("    zonas ", seen, ", cuadro mas largo al cambiar %.0f ms" % slow)
		t("%s → %s: llega al otro barrio" % [c[0], c[1]], seen[-1] == c[1])
		t("   sin ir y venir", seen.size() == absi(["akihabara", "shibuya", "tokio"].find(c[0]) - ["akihabara", "shibuya", "tokio"].find(c[1])) + 1)
		t("   el barrio que se deja sigue a la vista", empty == 0)
		await _sec(1.0)
		t("   hay gente y autos del nuevo barrio", w.traffic == w.shib.traffic and w.crowd == w.shib.crowd and w.traffic.list.size() > 3)

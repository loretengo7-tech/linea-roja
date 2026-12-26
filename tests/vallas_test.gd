extends Node
## Vallas blancas de vereda: filas empalmadas, sin montarse una sobre otra, y solidas para el jugador.
var bad := 0


func t(q: String, ok: bool) -> void:
	print("%s %s" % ["  ok   " if ok else "FALLA", q])
	if not ok: bad += 1


func _ready() -> void:
	ShibuyaPlan.ensure()
	for z: String in ShibuyaPlan.wards:
		var w: Ward = ShibuyaPlan.wards[z]
		if z == "pais" or not w.data.props.has("rail"): continue
		var l: Array = w.data.props.rail
		var pan: Array = []
		var largo := [9.0, 0.0]
		for f: PackedVector2Array in ShibStreet.filas(l):
			for i in range(1, f.size()):
				pan.append([(f[i] + f[i - 1]) * 0.5, (f[i] - f[i - 1]).normalized()])
				largo = [minf(largo[0], f[i].distance_to(f[i - 1])), maxf(largo[1], f[i].distance_to(f[i - 1]))]
		var montadas := 0
		var g := {}
		for i in pan.size():
			var c := Vector2i((pan[i][0] / 2.0).floor())
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					for j: int in g.get(c + Vector2i(dx, dz), []):
						if pan[i][0].distance_to(pan[j][0]) < 1.1: montadas += 1
			if not g.has(c): g[c] = []
			g[c].append(i)
		t("%s: %d puntos, %d paneles de %.2f a %.2f m, %d montados" % [z, l.size() / 4, pan.size(), largo[0], largo[1], montadas], montadas == 0 and (pan.is_empty() or largo[0] > 0.9 and largo[1] < 2.7))
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.needs_on = false
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	for z: String in ["fukuoka", "shibuya"]:
		var wd: Ward = ShibuyaPlan.wards[z]
		var paso := 0
		var cerca := 0
		var n := 0
		var F := ShibStreet.filas(wd.data.props.rail)
		w.teleport(wd.at(F[0][2].x, F[0][2].y, 0.3), 0.0)
		for i in 200: await get_tree().process_frame
		for f: PackedVector2Array in F.slice(0, 6):
			for i in [2, f.size() / 2]:
				var m := (f[i] + f[i - 1]) * 0.5
				var d := (f[i] - f[i - 1]).normalized().orthogonal()
				var de := wd.at(m.x + d.x * 1.2, m.y + d.y * 1.2, 0.3)
				if w.walker.global_position.distance_to(de) > 40.0:
					w.teleport(de, 0.0)
					for k in 40: await get_tree().process_frame
				w.walker.place(de, 0.0)
				for k in 12: await get_tree().physics_frame
				w.cam.yaw = atan2(d.x, d.y)
				for k in 60:
					w.walker.move = Vector2(0, 1)
					await get_tree().physics_frame
				w.walker.move = Vector2.ZERO
				var q := w.walker.global_position - wd.origin
				n += 1
				cerca += 1 if absf((Vector2(q.x, q.z) - m).dot(d)) < 0.6 else 0
				if (Vector2(q.x, q.z) - m).dot(d) < 0.0 and absf((Vector2(q.x, q.z) - m).dot(d.orthogonal())) < 0.9: paso += 1
		t("%s: camina contra la valla %d veces y la atraviesa %d (llega a tocarla %d)" % [z, n, paso, cerca], paso == 0 and cerca > n / 2)
	print("RESULTADO vallas: %d mal" % bad)
	Life.running = false
	Life.active = false
	get_tree().quit(1 if bad else 0)

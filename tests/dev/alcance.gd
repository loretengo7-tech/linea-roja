extends Node
## Cuanto se puede caminar desde el encuentro de cada barrio hacia cada lado (para elegir lugares p: del guion).
func _ready() -> void:
	ShibuyaPlan.ensure()
	Life.dir = "user://alcance/"
	DirAccess.make_dir_recursive_absolute(Life.dir)
	Life.new_game(0, {"name": "A", "surname": "B", "look": Look.default_look("f")}, "libre")
	for z: String in ShibuyaPlan.wards:
		if z == "pais": continue
		LifeStory._vereda(z, 10, 0)
		var w: Ward = ShibuyaPlan.wards[z]
		var g := ShibGraph.of(w)
		var ds: PackedFloat32Array = LifeStory._pasos[z]
		var m := PackedFloat32Array()
		m.resize(12)
		var o := Vector2(w.info.meet.x, w.info.meet.z)
		var n := 0
		for i in ds.size():
			if ds[i] >= 0.0:
				n += 1
				var a := int(fposmod(rad_to_deg((g.ped[i] - o).angle()) + 15.0, 360.0) / 30.0)
				m[a] = maxf(m[a], ds[i])
		var l := []
		for a in 12: l.append("%d:%d" % [a * 30, m[a]])
		var mk := []
		var cu := {}
		for q: Array in ShibMarks.spots(w):
			var c: int = cu.get(q[2], 0)
			cu[q[2]] = c + 1
			var np := g.nearest_ped(q[0])
			var p := g.spot(np)
			mk.append("%s%s d%d v%d%s" % [q[2], ":%d" % c if c else "", Vector2(q[0].x, q[0].z).distance_to(Vector2(w.at(o.x, o.y, 0).x, w.at(o.x, o.y, 0).z)), p.distance_to(q[0]), "" if ds[np] >= 0 else "!"])
		print("ALC ", z, " (", n, "/", ds.size(), ") ", " ".join(l), " | ", ", ".join(mk))
	get_tree().quit()

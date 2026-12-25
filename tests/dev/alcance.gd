extends Node
## Cuanto se puede caminar desde el encuentro de cada barrio hacia cada lado (para elegir lugares p: del guion).
func _ready() -> void:
	ShibuyaPlan.ensure()
	Life.dir = "user://alcance/"
	DirAccess.make_dir_recursive_absolute(Life.dir)
	Life.new_game(0, {"name": "A", "surname": "B", "look": Look.default_look("f")}, "libre")
	for z: String in ShibuyaPlan.wards:
		if z == "pais": continue
		var us := Time.get_ticks_usec()
		LifeStory._vereda(z, 10, 0)
		us = Time.get_ticks_usec() - us
		var w: Ward = ShibuyaPlan.wards[z]
		var s := ShibGraph.of(w).astar
		var ds: Dictionary = LifeStory._pasos[z]
		var m := PackedFloat32Array()
		m.resize(12)
		var o := w.at(w.info.meet.x, w.info.meet.z)
		for i: int in ds:
			var p := s.get_point_position(i) - o
			var a := int(fposmod(rad_to_deg(Vector2(p.x, p.z).angle()) + 15.0, 360.0) / 30.0)
			m[a] = maxf(m[a], ds[i])
		var l := []
		for a in 12: l.append("%d:%d" % [a * 30, m[a]])
		var mk := []
		var cu := {}
		for q: Array in ShibMarks.spots(w):
			var c: int = cu.get(q[2], 0)
			cu[q[2]] = c + 1
			var n := w.nearest_street(q[0])
			mk.append("%s%s d%d v%d" % [q[2], ":%d" % c if c else "", Vector2(q[0].x - o.x, q[0].z - o.z).length(), n[2]])
		print("ALC ", z, " ", us / 1000, "ms (", ds.size(), "/", s.get_point_count(), ") ", " ".join(l), " | ", ", ".join(mk))
	get_tree().quit()

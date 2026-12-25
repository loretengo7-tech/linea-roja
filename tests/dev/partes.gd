extends Node
func _ready() -> void:
	Pais.ensure()
	for id in OS.get_cmdline_user_args():
		var p: ShibPack = load("res://assets/%s/mallas.res" % id)
		var r: Rect2 = Pais.placas[id].r
		var o := r.get_center()
		var by := {}
		for k: String in p.parts:
			var kd := k.get_slice("_", 0)
			var m: Variant = p.parts[k]
			if m is Mesh:
				var a: AABB = m.get_aabb()
				if not by.has(kd): by[kd] = [a, 0, 0]
				by[kd][0] = (by[kd][0] as AABB).merge(a)
				by[kd][1] += 1
				for s in m.get_surface_count(): by[kd][2] += m.surface_get_array_index_len(s) / 3
		print(id, " placa ", r, " origen ", ShibuyaPlan.WARDS.get(id, {}).get("origin", ""))
		for kd: String in by: print("   ", kd, " n=", by[kd][1], " tri=", by[kd][2], "  ", by[kd][0].position.snapped(Vector3.ONE), " -> ", by[kd][0].end.snapped(Vector3.ONE))
	get_tree().quit()

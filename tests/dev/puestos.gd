extends Node3D
## Puestos de comida de todos los lugares: que no esten metidos en un edificio, tapados por otra cosa ni en el aire.
func _ready() -> void:
	ShibuyaPlan.ensure()
	var a := OS.get_cmdline_user_args()
	for id: String in a if a.size() else PackedStringArray(ShibuyaPlan.wards.keys()):
		var w: Ward = ShibuyaPlan.wards[id]
		if w.data.get("yatai", []).is_empty() or not ResourceLoader.exists("res://assets/%s/mallas.res" % id):
			continue
		ShibuyaPlan.use(id)
		var s := Shibuya.new()
		s.prepare()
		add_child(s)
		for k: String in s.pack.parts:
			if k.begins_with("solido"):
				s._solid(k)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var sp := get_world_3d().direct_space_state
		var bad := []
		for i in w.data.yatai.size():
			var v: Array = w.data.yatai[i]
			var at := w.at(float(v[0]), float(v[1]), 0.14)
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(2.4, 1.2, 1.2)
			q.shape = b
			q.transform = Transform3D(Basis(Vector3.UP, atan2(cos(v[2]), sin(v[2]))), at + Vector3.UP * 1.2)
			var hit := sp.intersect_shape(q, 4).size()
			var dh := 0.0
			for d in [Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 0.9), Vector2(0, -0.9)]:
				var p: Vector3 = at + q.transform.basis * Vector3(d.x, 0, d.y)
				dh = maxf(dh, absf(w.at(float(v[0]) + p.x - at.x, float(v[1]) + p.z - at.z, 0.14).y - at.y))
			if hit or dh > 0.35:
				bad.append("%d%s%s" % [i, " EDIFICIO" if hit else "", " desnivel %.2f" % dh if dh > 0.35 else ""])
		print(id, " ", w.data.yatai.size(), " mal ", bad.size(), " ", bad)
		s.free()
	get_tree().quit()

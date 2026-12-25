extends Node
## Huecos en el piso firme de cada lugar comparado con su malla `suelo`: godot --headless res://tests/dev/pisos.tscn -- id...
func _ready() -> void:
	for id: String in OS.get_cmdline_user_args():
		ShibuyaPlan.ensure()
		ShibuyaPlan.use(id)
		var m := Shibuya.new()
		m.ward = ShibuyaPlan.cur
		add_child(m)
		m.prepare()
		m.raise(0, 1)
		var suelo := StaticBody3D.new()
		suelo.collision_layer = 8
		m.add_child(suelo)
		for k: String in m.pack.parts:
			if k.get_slice("_", 0) == "suelo":
				var c := CollisionShape3D.new()
				c.shape = m.pack.parts[k].create_trimesh_shape()
				suelo.add_child(c)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var sp := suelo.get_world_3d().direct_space_state
		var r: Rect2 = ShibuyaPlan.placas[id]
		var malo := {}
		var tot := 0
		ShibuyaPlan.cur.build_streets()
		for s: Dictionary in ShibuyaPlan.cur.streets:
			for i in range(0, s.pts.size(), 2):
				var p: Vector3 = s.pts[i]
				if not r.has_point(Vector2(p.x, p.z)):
					continue
				tot += 1
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.8, p + Vector3.DOWN * 1.2, 1))
				if h.is_empty():
					var k := "%s%s" % [s.name, " (principal)" if s.main else ""]
					if not malo.has(k):
						malo[k] = []
					malo[k].append((p - ShibuyaPlan.cur.origin).round())
		var n := 0
		for v: Array in malo.values():
			n += v.size()
		print("PISO %s: %d de %d puntos de calle sin piso" % [id, n, tot])
		for k: String in malo:
			print("  %s: %d  %s" % [k, malo[k].size(), malo[k].slice(0, 3)])
		m.queue_free()

		await get_tree().process_frame
	get_tree().quit()

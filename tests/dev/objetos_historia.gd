extends "res://tests/dev/stage.gd"
## Los objetos de la historia en fila: -- <salida.png> [prefijo]
func shot(a: PackedStringArray) -> void:
	var pre := a[1] if a.size() > 1 else "hs_"
	var ids := Models.furn_ids().filter(func(q: String) -> bool: return q.begins_with(pre))
	for i in ids.size():
		var m := MeshInstance3D.new()
		m.mesh = Models.furn(ids[i])
		for s in m.mesh.get_surface_count():
			m.set_surface_override_material(s, WorldMaterials.for_slot(m.mesh.surface_get_material(s)))
		var b := Models.furn_box(ids[i])
		m.scale = Vector3.ONE * (0.24 / maxf(b.size.x, maxf(b.size.y, b.size.z)))
		m.position = Vector3((i % 9 - 4) * 0.32, 1.2 - (i / 9) * 0.36, 0)
		m.rotation.y = -0.35
		add_child(m)
	cam.fov = 26
	cam.position = Vector3(0, 0.95, 4.2)
	cam.look_at(Vector3(0, 0.62, 0))

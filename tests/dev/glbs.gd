extends "res://tests/dev/stage.gd"
## Mira modelos sueltos del disco: -- <salida> <columnas> a.glb b.glb ...
func shot(a: PackedStringArray) -> void:
	var n := a.size() - 2
	var cols := int(a[1])
	for i in n:
		var d := GLTFDocument.new()
		var st := GLTFState.new()
		if d.append_from_file(a[i + 2], st) != OK:
			print("no abre ", a[i + 2])
			continue
		var r := d.generate_scene(st)
		add_child(r)
		var b := AABB()
		var tri := 0
		var mats := {}
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var x := m.global_transform * m.get_aabb()
			b = x if b.size == Vector3.ZERO else b.merge(x)
			for s in m.mesh.get_surface_count():
				tri += m.mesh.surface_get_array_index_len(s) / 3
				mats[m.mesh.surface_get_material(s)] = true
		print(i, " ", a[i + 2].get_file().get_basename(), " ", a[i + 2].get_base_dir().get_file(), " tam ", b.size.snapped(Vector3.ONE * 0.01), " tri ", tri, " mats ", mats.size(), " mallas ", r.find_children("*", "MeshInstance3D", true, false).size())
		var s := 8.0 / maxf(maxf(b.size.x, b.size.z), 0.01)
		r.scale *= s
		r.position = Vector3((i % cols - (cols - 1) * 0.5) * 11.0, 0, (i / cols) * -13.0) - Vector3(b.get_center().x, b.position.y, b.get_center().z) * s
	var rows := ceili(float(n) / cols)
	cam.fov = 32
	cam.position = Vector3(cols * 3.0, 17.0 + rows * 4.0, cols * 11.0 + 12)
	cam.look_at(Vector3(0, 2, -(rows - 1) * 6.0))

extends "res://tests/dev/stage.gd"
## Las casas del campo de frente y de espaldas: -- <salida> id...
func shot(a: PackedStringArray) -> void:
	var n := a.size() - 1
	for i in n:
		for k in 2:
			var m := MeshInstance3D.new()
			m.mesh = Models.pueblo(a[i + 1])
			m.position = Vector3((i - (n - 1) * 0.5) * 14.5, 0, -k * 26.0)
			m.rotation.y = PI * k
			add_child(m)
	cam.fov = 58
	cam.position = Vector3(0, 7, n * 6.0 + 8)
	cam.look_at(Vector3(0, 3, -10))

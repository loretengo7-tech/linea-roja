extends "res://tests/dev/stage.gd"
func shot(_a: PackedStringArray) -> void:
	var i := 0
	for id: String in ["broad_a", "sakura", "ginkgo", "broad_b", "bush_a", "pine_a", "palm_a"]:
		for q in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = Models.tree(id)[q]
			mi.position = Vector3((i - 3) * 9.5, 0, -q * 26)
			add_child(mi)
		i += 1
	cam.position = Vector3(0, 9, 34)
	cam.fov = 48
	cam.look_at(Vector3(0, 4, 0))

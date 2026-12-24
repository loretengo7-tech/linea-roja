extends "res://tests/dev/stage.gd"
## Edificios con textura del pueblito. Argumentos: salida.png [id x y z  ax ay az]
func shot(a: PackedStringArray) -> void:
	if a.size() > 7:
		var mi := MeshInstance3D.new()
		mi.mesh = Models.pueblo(a[1])
		add_child(mi)
		cam.position = Vector3(float(a[2]), float(a[3]), float(a[4]))
		cam.fov = 58
		cam.look_at(Vector3(float(a[5]), float(a[6]), float(a[7])))
		return
	var i := 0
	for id: String in ["inakaya", "panaderia", "callecita", "expendedora"]:
		var mi := MeshInstance3D.new()
		mi.mesh = Models.pueblo(id)
		mi.position = Vector3([-13, 0, 16, 5][i], 0, 0)
		add_child(mi)
		i += 1
	cam.position = Vector3(3, 6, 27)
	cam.fov = 50
	cam.look_at(Vector3(2, 2.5, 0))

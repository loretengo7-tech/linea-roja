extends "res://tests/dev/stage.gd"
func shot(a: PackedStringArray) -> void:
	var ids: Array = Array(VehicleRegistry.all_ids()).filter(func(i): return VehicleRegistry.config(i).category != "race")
	var i := 0
	for id: String in ids:
		var v := VehicleVisual.new()
		add_child(v)
		v.setup(VehicleRegistry.config(id))
		v.position = Vector3((i % 4 - 1.5) * 4.6, 0, -(i / 4) * 9.5)
		v.rotation.y = deg_to_rad(float(a[1]))
		if a.size() > 3: v.set_headlights(true, false)
		i += 1
	cam.position = Vector3(0, 7.5, 13)
	cam.fov = 48
	cam.look_at(Vector3(0, 0, -8.5))
	if a.size() > 2 and a[2] != "":
		var k := ids.find(a[2])
		var c := Vector3((k % 4 - 1.5) * 4.6, 0.8, -(k / 4) * 9.5)
		cam.position = c + Vector3(1.0, 1.0, 5.2)
		cam.look_at(c)

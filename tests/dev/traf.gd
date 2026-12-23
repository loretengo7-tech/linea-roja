extends "res://tests/dev/stage.gd"
## Autos del transito de cerca: -- salida.png ids(,) giro fase direccion [cerca|jugador|solo]   (jugador: los modelos que se manejan)
func shot(a: PackedStringArray) -> void:
	var i := 0
	var ids := a[1].split(",")
	var cols := mini(ids.size(), 4)
	var mode := a[5] if a.size() > 5 else ""
	for id: String in ids:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(a[2]))), Vector3((i % cols - (cols - 1) * 0.5) * 4.4, 0, -(i / cols) * 6.5))
		var at: Variant = TrafficKit.seat(id)
		if mode == "jugador":
			var v := VehicleVisual.new()
			add_child(v)
			v.setup(VehicleRegistry.config(id), {})
			v.transform = xf
			v.seat_driver(Human.create(Look.default_look("m" if i % 2 == 0 else "f")))
		else:
			if mode != "solo":
				add_child(Models.multi(TrafficKit.mesh(id), [xf], [Color(0.55, 0.06, 0.05, float(a[3]))], [Color(0, 0.4 * float(a[4]), 0, 0)]))
			if at != null:
				add_child(Models.multi(TrafficKit.driver(i % 4), [xf * (at as Transform3D)]))
		i += 1
	cam.fov = 40
	cam.position = Vector3(0, 2.6 + (i / cols) * 0.9, 5.0 + cols * 2.2)
	cam.look_at(Vector3(0, 0.5, -(i / cols) * 1.6))
	if mode in ["cerca", "solo"]:
		cam.position = Vector3(0, 1.9, 5.6)
		cam.look_at(Vector3(0, 0.8, 0))

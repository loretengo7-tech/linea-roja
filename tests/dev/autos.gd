extends "res://tests/dev/stage.gd"
## Autos comunes del estilo anime, como los dibuja el transito. -- out.png grados luces("1" o "") [id para verlo de cerca]
func shot(a: PackedStringArray) -> void:
	var ids := ["koto_kei", "mori_mini", "akane_hatch", "sora_hatch", "kumo_hatch", "tsuki_coupe", "hako_kei", "miyako_bus"] if not (a.size() > 4 or (a.size() > 3 and a[3] == "toon")) else TrafficKit.TOON
	var luz := 1.0 if a.size() > 2 and a[2] == "1" else 0.0
	var i := 0
	for id: String in ids:
		var at := Vector3((i % 4 - 1.5) * 3.6, 0, -(i / 4) * 7.5)
		if id == "miyako_bus": at += Vector3(0.8, 0, -3)
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(a[1]))), at)
		var pc := TrafficKit.paint([6, 8, 3, 5, 1, 0, 2, 3, 4, 7, 9, 1, 6][i]) if id != "miyako_bus" else Color(0.02, 0.42, 0.16)
		var mi := Models.multi(TrafficKit.mesh(id), [xf], [pc], [Color(luz, 0.0, luz, 0.0)])
		add_child(mi)
		add_child(Models.multi(TrafficKit.driver(i % 4), [xf * (TrafficKit.seat(id) as Transform3D)]))
		if a.size() > 3 and a[3] == id:
			cam.position = at + Vector3(1.2, 1.5, 6.4)
			cam.fov = 45
			cam.look_at(at + Vector3.UP * 0.8)
			set_meta("cerca", true)
		i += 1
	if not has_meta("cerca"):
		cam.position = Vector3(0, 6.0, 12)
		cam.fov = 46
		cam.look_at(Vector3(0, 0.2, -4.5))

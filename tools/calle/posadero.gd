extends Node
## Donde se apoya lo que cae sobre un auto estacionado: puntos del techo, el capo y los vidrios inclinados, sacados de la malla de cada modelo.
## Guarda assets/calle/posadero.json: por modelo, x y z y la normal, de corrido.
## godot --headless --path . res://tools/calle/posadero.tscn
func _ready() -> void:
	var o := {}
	var az := RandomNumberGenerator.new()
	az.seed = 7
	for id: String in JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/traffic.json")):
		var m := TrafficKit.mesh(id)
		if m == null: continue
		var t := m.generate_triangle_mesh()
		var c := m.get_aabb()
		var l := []
		for k in 400:
			if l.size() >= 60 * 6: break
			var p := Vector3(az.randf_range(c.position.x, c.end.x), c.end.y + 0.5, az.randf_range(c.position.z, c.end.z))
			var h := t.intersect_ray(p, Vector3.DOWN)
			if h.is_empty(): continue
			var n: Vector3 = h.normal if h.normal.y > 0.0 else -h.normal
			if n.y < 0.82 or h.position.y < 0.45: continue
			for v: float in [h.position.x, h.position.y, h.position.z, n.x, n.y, n.z]: l.append(snappedf(v, 0.001))
		o[id] = l
		print(id, " ", l.size() / 6)
	FileAccess.open("res://assets/calle/posadero.json", FileAccess.WRITE).store_string(JSON.stringify(o))
	get_tree().quit()

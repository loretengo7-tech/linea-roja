extends Node3D
## Paredes de toda la ciudad: lo que se ve tiene que frenar. Tira rayos a la altura del pecho contra cada frente.
func _ready() -> void:
	var c := CityBuilder.new()
	add_child(c)
	c.build()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state
	var bad := {}
	var n := [0]
	var ray := func(tag: String, p: Vector3, d: Vector3, reach: float) -> void:
		n[0] += 1
		var q := PhysicsRayQueryParameters3D.create(p, p + d * reach, 1)
		if sp.intersect_ray(q).is_empty():
			if not bad.has(tag):
				bad[tag] = []
			bad[tag].append(p)
	for bd: Dictionary in CityPlan.buildings:
		for t: Dictionary in bd.tiers:
			var lo: float = t.c.y - t.s.y * 0.5
			var y := maxf(lo, 0.0) + 1.2
			if y > t.c.y + t.s.y * 0.5:
				continue
			for side in 4:
				var o := CityPlan.side_dir(side)
				var half: float = (t.s.z if side % 2 == 0 else t.s.x) * 0.5
				var w: float = t.s.x if side % 2 == 0 else t.s.z
				var lat := Vector3(-o.z, 0, o.x)
				for k in range(1, int(w)):
					ray.call("edificio %d estilo %d" % [bd.id, t.style], Vector3(t.c.x, y, t.c.z) + o * (half + 1.0) + lat * (k - w * 0.5), -o, 1.5)
	for v: Dictionary in CityPlan.venues.values():
		if v.has("zone"):
			continue
		var o := CityPlan.side_dir(v.side)
		var lat := Vector3(-o.z, 0, o.x)
		for k in range(1, int(v.w)):
			ray.call("local " + v.id, v.front + Vector3(0, 1.2, 0) + o + lat * (k - v.w * 0.5), -o, 1.6)
	print("#rayos ", n[0], " sin frenar: ", bad.size())
	for t: String in bad:
		print("#  ", t, " ", bad[t].size(), " ", bad[t][0])
	get_tree().quit()

extends Node
## Busca choques frontales sobre la calzada: rayos hacia adelante a varias distancias del centro. -- <pista> [desde hasta]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://test_probe_%d.json" % OS.get_process_id()
	Game.race_config.merge({"mode": "race", "track": a[0], "time": "day", "weather": "clear", "car": "aurora_sedan", "laps": 1, "rivals": 0, "difficulty": 0}, true)
	var race: Node3D = load("res://scenes/race.tscn").instantiate()
	get_tree().root.add_child.call_deferred(race)
	await race.ready_to_show
	var d: TrackData = race.track.data
	var sp := race.get_world_3d().direct_space_state
	var bad := 0
	var box := BoxShape3D.new()
	box.size = Vector3(0.35, 0.9, TrackData.STEP * 1.1)
	var seen := {}
	for i in d.count:
		if race.track._city and i % 5 == 0:
			race.track._city.update(d.pos[i])
			await get_tree().physics_frame
			await get_tree().physics_frame
		var f := d.forward(i)
		for k in range(-16, 17):
			var edge: float = d.half_width[i] + (d.shoulder_r[i] if k > 0 else d.shoulder_l[i]) - 0.45
			var lat := edge * k / 16.0
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = box
			q.collision_mask = 1
			q.transform = Transform3D(Basis(d.right[i], d.up[i], -f).orthonormalized(), d.pos[i] + d.right[i] * lat + d.up[i] * 0.72 + f * TrackData.STEP * 0.5)
			for h: Dictionary in sp.intersect_shape(q, 6):
				var c: Node3D = h.collider
				if c.has_meta("muro"):      # el muro de la propia pista
					continue
				var own := c.shape_owner_get_owner(c.shape_find_owner(h.shape)) as Node3D
				var key := "%d/%d" % [h.collider_id, h.shape]
				if not seen.has(key):
					seen[key] = true
					bad += 1
					if bad < 40: print("  TRABA %s s=%d lat=%.1f de %.1f %s forma %s en %s" % [a[0], i * 4, lat, edge, c.get_path(), (own.shape if own is CollisionShape3D else own), own.global_position])
	if a.size() > 1:
		for i in range(int(a[1]) / 4, int(a[2]) / 4):
			print("  %d hw=%.1f sl=%.1f sr=%.1f curv=%.3f linea=%.1f pos=%s" % [i * 4, d.half_width[i], d.shoulder_l[i], d.shoulder_r[i], d.curvature[i], d.line[i], d.pos[i]])
	print("PISTA %s puntos=%d trabas=%d" % [a[0], d.count, bad])
	get_tree().quit(1 if bad else 0)

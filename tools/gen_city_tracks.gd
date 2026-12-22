extends SceneTree
## Recorridos sobre las calles de la ciudad -> tracks/<id>/data.res. Uso: godot --headless -s tools/gen_city_tracks.gd

func _init() -> void:
	for id in ["city_neon", "city_core"]:
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracks/%s/layout.json" % id))
		var t: TrackData = load("res://src/track/bake/layout_builder.gd").build(j)
		var bad := 0
		for i in t.count:
			var p := t.pos[i]
			var x := absf(p.x - roundf(p.x / 100.0) * 100.0)
			var z := absf(p.z - roundf(p.z / 100.0) * 100.0)
			if minf(x, z) > 5.5:
				bad += 1
		print(id, " ", t.length, " m, fuera de calle: ", bad, " guardado ", ResourceSaver.save(t, "res://tracks/%s/data.res" % id, ResourceSaver.FLAG_COMPRESS))
	quit()

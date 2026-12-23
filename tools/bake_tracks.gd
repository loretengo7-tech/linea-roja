extends SceneTree
## Hornea los circuitos: xvfb-run -a godot --path . --rendering-method mobile -s tools/bake_tracks.gd [-- id ...]
## Necesita un driver grafico real (sirve lavapipe): en --headless Godot no conserva los MultiMesh y la escena queda sin arboles ni edificios.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Hornear requiere pantalla o xvfb-run, no --headless")
		quit(1)
		return
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty():
		for id in TrackRegistry.ids():
			if not TrackRegistry.info(id).has("zone"):      # los de un barrio usan sus calles: no tienen escena propia
				ids.append(id)
	for id in ids:
		var t0 := Time.get_ticks_msec()
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracks/%s/layout.json" % id))
		var data := LayoutBuilder.build(j)
		_validate(data)
		var root := Node3D.new()
		root.name = "Track"
		get_root().add_child(root)
		var mats := TrackMaterials.make(j.theme, j)
		var group := func(n: String) -> Node3D:
			var g := Node3D.new()
			g.name = n
			root.add_child(g)
			g.owner = root
			return g
		var tb := TerrainBuilder.new(data, j.theme)
		tb.build(group.call("Terrain"), root, mats.ground)
		var cb := CorridorBuilder.new(data, tb, j, mats)
		cb.build(group.call("Corridor"), root)
		cb.build_collision(root, root)
		var sb := SceneryBuilder.new(data, tb, cb, mats, group.call("Scenery"), root)
		sb.build()
		root.set_meta("lamps", sb.lamps)
		root.set_meta("theme", j.theme)
		ResourceSaver.save(data, "res://tracks/%s/data.res" % id, ResourceSaver.FLAG_COMPRESS)
		var ps := PackedScene.new()
		ps.pack(root)
		var err := ResourceSaver.save(ps, "res://tracks/%s/track.scn" % id, ResourceSaver.FLAG_COMPRESS)
		var minr := 1e9
		for i in data.count:
			minr = minf(minr, 1.0 / maxf(absf(LayoutBuilder._curv(data.pos, i, 3)), 0.0001))
		print("%s: %.0f m, %d nodos, radio minimo %.1f m, %d checkpoints, %d ms, err %d" % [id, data.length, root.find_children("*", "", true, false).size(), minr, data.checkpoints.size(), Time.get_ticks_msec() - t0, err])
		root.free()
	quit()


func _validate(t: TrackData) -> void:
	for i in t.count:
		for k in range(i + 25, t.count):
			if (i + t.count - k) < 25:
				continue
			var d := Vector2(t.pos[i].x - t.pos[k].x, t.pos[i].z - t.pos[k].z).length()
			if d < 34.0 and absf(t.pos[i].y - t.pos[k].y) < 6.0:
				push_warning("%s: tramos %d y %d a %.0f m" % [t.id, i, k, d])
				return

extends SceneTree
## Paredes que tapan lo que hay detras (src/world/oclusores.gd): saca de la sombra de cada barrio los paños parados y grandes y los guarda en
## assets/<barrio>/oclusores.res. Hay que correrlo despues de hornear, despejar o ejes: la pieza que no coincide no se usa.
## Uso: godot --headless --path . -s tools/oclusores.gd -- [barrio ...]

func _init() -> void:
	ShibuyaPlan.ensure()
	var pide := OS.get_cmdline_user_args()
	for id: String in ShibuyaPlan.wards:
		var dir := "res://assets/%s/" % id
		if pide.size() > 0 and id not in pide or not ResourceLoader.exists(dir + "mallas.res"):
			continue
		var parts: Dictionary = load(dir + "mallas.res").parts.duplicate()
		for f: String in ["despejado.res", "rayas.res"]:
			if ResourceLoader.exists(dir + f):
				parts.merge(load(dir + f).parts, true)
		var puertas: Array = []      # de la vereda al mostrador no puede quedar pared: detras esta el local
		for q: Dictionary in ShibuyaPlan.wards[id].data.venues:
			for alto: float in [0.4, 1.3, 2.0]:
				var y: float = ShibuyaPlan.wards[id].height(q.out[0] + ShibuyaPlan.wards[id].origin.x, q.out[1] + ShibuyaPlan.wards[id].origin.z) + alto if not q.has("oy") else float(q.oy) + alto
				puertas.append([Vector3(q.out[0], y, q.out[1]), Vector3(float(q.x) - float(q.ox) * float(q.d) * 0.5, y, float(q.z) - float(q.oz) * float(q.d) * 0.5)])
		var out := {}
		var antes := 0
		var n := 0
		for k: String in parts:
			if k.get_slice("_", 0) != "sombra":
				continue
			var a: Array = (parts[k] as Mesh).surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			var vs := PackedVector3Array()
			var o := PackedInt32Array()
			var ya := {}
			for i in range(0, ix.size(), 3):
				var c := (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]])
				var area := c.length() * 0.5
				if area < Oclusores.AREA or absf(c.y) > area * 0.6:
					continue
				if puertas.any(func(d: Array) -> bool: return Geometry3D.segment_intersects_triangle(d[0], d[1], v[ix[i]], v[ix[i + 1]], v[ix[i + 2]]) != null):
					continue
				for q in 3:
					var p := v[ix[i + q]]
					if not ya.has(p):
						ya[p] = vs.size()
						vs.append(p)
					o.append(ya[p])
			antes += ix.size() / 3
			n += o.size() / 3
			if o.is_empty():
				continue
			var oc := ArrayOccluder3D.new()
			oc.set_arrays(vs, o)
			out[k] = [oc, Oclusores.firma(parts[k])]
		var r := ShibPack.new()
		r.parts = out
		ResourceSaver.save(r, dir + "oclusores.res", ResourceSaver.FLAG_COMPRESS)
		print("%s: %d paños de %d, %d KB" % [id, n, antes, FileAccess.get_file_as_bytes(dir + "oclusores.res").size() >> 10])
	quit()

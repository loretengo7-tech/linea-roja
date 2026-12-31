extends SceneTree
## Luces rojas de obstaculo de cada barrio: las esquinas del techo de los edificios de 60 m o mas (en Japon es obligatorio desde esa altura).
## Las lee de las mallas ya horneadas y las guarda en assets/calle/balizas.json, en coordenadas del barrio.
## godot --headless --path . -s tools/calle/balizas.gd
const DESDE := 60.0
func _init() -> void:
	var o := {}
	for d in DirAccess.get_directories_at("res://assets"):
		var f := "res://assets/%s/mallas.res" % d
		if not ResourceLoader.exists(f): continue
		var parts: Dictionary = load(f).parts
		var por := {}      # semilla del edificio -> vertices de arriba
		for k: String in parts:
			if not k.begins_with("edif"): continue
			var m: ArrayMesh = parts[k]
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var h: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
				var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var c: Variant = a[Mesh.ARRAY_CUSTOM0]
				if h.is_empty() or c == null: continue
				var n: int = c.size() / v.size()
				for i in v.size():
					if h[i].y < DESDE or u[i].y < h[i].y - 1.0: continue      # solo el borde de arriba
					var id := [snappedf(c[i * n], 0.001) if n > 1 else c[i], snappedf(h[i].y, 0.1), Vector2i(roundi(v[i].x / 160.0), roundi(v[i].z / 160.0))]
					if not por.has(id): por[id] = []
					por[id].append(v[i])
		var l := []
		for id: Array in por:
			var top := -INF
			for q: Vector3 in por[id]: top = maxf(top, q.y)
			var arriba: Array = por[id].filter(func(q: Vector3) -> bool: return q.y > top - 0.5)
			var ya := []
			for g in 4:      # la esquina mas lejana en cada diagonal
				var dir := Vector3(1 if g % 2 else -1, 0, 1 if g / 2 else -1)
				var mejor: Vector3 = arriba[0]
				for q: Vector3 in arriba:
					if q.dot(dir) > mejor.dot(dir): mejor = q
				if ya.any(func(e: Vector3) -> bool: return e.distance_to(mejor) < 9.0): continue
				ya.append(mejor)
			for q: Vector3 in ya:
				if q.y > 50.0 and not l.any(func(e: Array) -> bool: return Vector3(e[0], e[1], e[2]).distance_to(q) < 9.0): l.append([snappedf(q.x, 0.1), snappedf(q.y + 0.6, 0.1), snappedf(q.z, 0.1)])
		if not l.is_empty(): o[d] = l
		print("#", d, " edificios ", por.size(), " luces ", l.size())
	var w := FileAccess.open("res://assets/calle/balizas.json", FileAccess.WRITE)
	w.store_string(JSON.stringify(o))
	quit()

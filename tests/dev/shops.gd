extends Node
## godot --headless --path . res://tests/dev/shops.tscn [-- tema | ciudad]  : revisa los planos de todos los locales de Shibuya (o los de la ciudad).
func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	ShibuyaPlan.ensure()
	var bad := 0
	var n := 0
	var tot := 0
	var big := [0, ""]
	var city := "ciudad" in only
	if city:
		CityPlan.ensure()
	for v: Dictionary in (CityPlan.venues.values() if city else ShibuyaPlan.data.venues):
		if city and not v.type in ShopPlans.TYPES or not city and not only.is_empty() and not (v.tema in only or v.nombre in only):
			continue
		var p := InteriorPlans.shop(v) if city else ShibShops.plan(v)
		if city:
			v = v.merged({"nombre": v.id, "tema": v.name})
			p.base = p.base.map(func(f: Array) -> Array: return f if f.size() > 4 else f + [0.0])
		n += 1
		var msg := []
		var verts := 0
		for f: Array in p.base:
			if not Models.has_furn(f[0]):
				msg.append("falta " + f[0])
			else:
				for s: Array in Models.furn_data(f[0]):
					verts += (s[1] as PackedVector3Array).size()
		tot += verts
		if verts > big[0]:
			big = [verts, v.nombre]
		# Camino desde la puerta a cada accion, con un cuerpo de 0.25 m de radio
		var g := {}
		var c := 0.1
		var nx := int(p.w / c)
		var nz := int(p.d / c)
		var block := func(a: AABB, f: Array) -> void:
			var r := ShibShops.Room.foot(f[0], f[1], f[2], f[3]).grow(0.22)
			for i in range(maxi(0, int((r.position.x + p.w * 0.5) / c)), mini(nx, int((r.end.x + p.w * 0.5) / c) + 1)):
				for j in range(maxi(0, int(r.position.y / c)), mini(nz, int(r.end.y / c) + 1)):
					g[Vector2i(i, j)] = true
		var in_n := 0
		var foot := 0.0
		for f: Array in p.base:
			if not Models.has_furn(f[0]): continue
			var a := Models.furn_box(f[0])
			if f[2] > 0.0:
				in_n += 1
				if a.position.y + f[4] < 0.9: foot += a.size.x * a.size.z
			if a.position.y + f[4] < 1.7 and a.size.y > 0.12 and a.end.y + f[4] > 0.2:
				block.call(a, f)
		var door := 0.0
		for o: Array in p.walls[0][4]:
			if o[2] == "slide": door = o[0]
		var seen := {}
		var q: Array[Vector2i] = [Vector2i(int(door / c), 4)]
		while not q.is_empty():
			var k: Vector2i = q.pop_back()
			if seen.has(k) or g.has(k) or k.x < 3 or k.y < 2 or k.x > nx - 4 or k.y > nz - 4: continue
			seen[k] = true
			for dd: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: q.append(k + dd)
		for e: Array in p.do:
			var ok := false
			for k: Vector2i in seen:
				if Vector2(k.x * c - p.w * 0.5, k.y * c).distance_to(Vector2(e[1], e[2])) < 1.5: ok = true; break
			if not ok: msg.append("no se llega a '%s' (%.1f, %.1f)" % [e[3], e[1], e[2]])
		if p.do.is_empty(): msg.append("sin acciones")
		if seen.size() < 200: msg.append("encierro: %d" % seen.size())
		if in_n < 10: msg.append("vacio: %d" % in_n)
		var free: float = seen.size() * c * c / (p.w * p.d)
		if not msg.is_empty(): bad += 1
		if not msg.is_empty() or not only.is_empty() or OS.has_environment("TODO"):
			print("#%s (%s) %.1fx%.1f: %d muebles, %dk vert, ocupa %d%%, libre %d%% %s" % [v.nombre, v.tema, v.w, v.d, in_n, verts / 1000, foot / (p.w * p.d) * 100, free * 100, "; ".join(msg)])
	print("#%d locales, %d con problemas, prom %dk vert, max %dk (%s)" % [n, bad, tot / maxi(n, 1) / 1000, big[0] / 1000, big[1]])
	get_tree().quit()

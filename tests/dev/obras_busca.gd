extends Node3D
## ZONA=barrio -- salida.json   Busca terrenos vacios junto a una vereda donde entre una casa de 7,3 x 6,6 m, para las obras (src/shibuya/obras.gd).
const ANCHO := 8.6
const FONDO := 8.4
func _ready() -> void:
	SaveSystem.data.settings.quality = 0
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	CityPlan.ensure()
	var id := OS.get_environment("ZONA")
	ShibuyaPlan.use(id)
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	Life.running = false
	var z := ShibZone.new()
	add_child(z)
	z.build(self, false)
	for i in 4: await get_tree().physics_frame
	var w := z.ward
	var esp := get_world_3d().direct_space_state
	var ped: Array = w.data.ped
	var todos := PackedVector2Array()
	for i in range(0, ped.size(), 2 if ped.size() > 3000 else 1):
		var q: Variant = ped[i]
		if q is Array: todos.append(Vector2(q[0], q[1]))
	if todos.is_empty():
		for i in ped.size() / 2: todos.append(Vector2(ped[i * 2], ped[i * 2 + 1]))
	var f := BoxShape3D.new()
	f.size = Vector3(ANCHO, 7.0, FONDO)
	var par := PhysicsShapeQueryParameters3D.new()
	par.shape = f
	par.collision_mask = 0xffffffff
	var ok := []
	var cu := [0, 0, 0, 0, 0]
	for i in range(0, todos.size(), 2):
		var c := todos[i]
		var p := w.at(c.x, c.y)
		var near: Array = w.nearest_street(p)
		var calle: Vector3 = near[1] if near.size() > 1 and near[1] is Vector3 else Vector3.INF
		if calle == Vector3.INF:
			if i == 0: print("# calle ", near)
			continue
		var d := Vector2(p.x - calle.x, p.z - calle.z)
		cu[0] += 1
		if d.length() < 1.5 or d.length() > 14.0: continue
		cu[1] += 1
		d = d.normalized()
		var m := c + d * (FONDO * 0.5 + 2.2)
		var lo := 1e9; var hi := -1e9; var verde := true
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
			var q := m + Vector2(-d.y, d.x) * e.x * ANCHO * 0.5 + d * e.y * FONDO * 0.5
			var h := w.at(q.x, q.y)
			lo = minf(lo, h.y); hi = maxf(hi, h.y)
			if w.surface(h) != "sidewalk" or not w.inside(h, 12.0): verde = false
		if not verde or hi - lo > 1.0: continue
		cu[2] += 1
		var g := w.at(m.x, m.y)
		par.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(g.x, hi + 0.45 + 3.5, g.z))
		if not esp.intersect_shape(par, 1).is_empty(): continue
		cu[3] += 1
		var lejos := 99.0
		for q in todos:
			var r := q - m
			lejos = minf(lejos, maxf(absf(r.dot(Vector2(-d.y, d.x))) - ANCHO * 0.5, absf(r.dot(d)) - FONDO * 0.5))
		if lejos < 0.6: continue
		var techo := false      # los edificios son huecos por dentro: se mira desde arriba
		for e: Vector2 in [Vector2.ZERO, Vector2(-0.9, -0.9), Vector2(0.9, -0.9), Vector2(-0.9, 0.9), Vector2(0.9, 0.9)]:
			var q := m + Vector2(-d.y, d.x) * e.x * ANCHO * 0.5 + d * e.y * FONDO * 0.5
			var a := w.at(q.x, q.y)
			var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0.13, 260, 0.07), a + Vector3(0.13, -3, 0.07)))
			if not r.is_empty() and r.position.y > hi + 0.8: techo = true
		for l: float in [-0.45, 0.0, 0.45]:      # y desde la vereda se entra sin cruzar una pared
			var de := c - d * 0.5 + Vector2(-d.y, d.x) * l * ANCHO
			var a := Vector3(w.origin.x + de.x, hi + 1.7, w.origin.z + de.y)
			for ida in 2:
				var b := Vector3(g.x, hi + 1.7, g.z)
				var rr := PhysicsRayQueryParameters3D.create(b if ida else a, a if ida else b)
				rr.hit_back_faces = true
				if not esp.intersect_ray(rr).is_empty(): techo = true
		if techo: continue
		var vecinos := 0
		for l: float in [-1.0, 1.0]:      # con casas a los costados: un terreno de verdad y no una plaza
			var v := Vector3(-d.y * l, 0, d.x * l)
			var o := Vector3(g.x, hi + 2.2, g.z)
			if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + v * 16.0)).is_empty(): vecinos += 1
		if vecinos == 0: continue
		if ok.any(func(o: Array) -> bool: return Vector2(o[0], o[1]).distance_to(m) < 60.0): continue
		ok.append([snappedf(m.x, 0.01), snappedf(m.y, 0.01), snappedf(atan2(-d.x, -d.y), 0.001), snappedf(lo, 0.01), snappedf(hi, 0.01), vecinos])
	print("OBRAS ", cu, id, " ", ok.size(), " ", ok.slice(0, 12))
	var puertas: Array = (w.data.venues + w.data.houses + w.data.homes).filter(func(v: Variant) -> bool: return v is Dictionary and v.has("out"))
	ok = ok.filter(func(o: Array) -> bool: return puertas.all(func(v: Dictionary) -> bool: return Vector2(v.out[0] - o[0], v.out[1] - o[1]).length() > 9.0))
	ok.sort_custom(func(a: Array, b: Array) -> bool: return a[5] > b[5])
	FileAccess.open(OS.get_cmdline_user_args()[0] + "/" + id + ".json", FileAccess.WRITE).store_string(JSON.stringify(ok))
	get_tree().quit()

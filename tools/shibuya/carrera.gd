extends Node3D
## Circuito nocturno por las calles de Shibuya -> tracks/shibuya_loop/{layout.json,data.res}. Comprueba con la fisica del barrio que nada invada la pista.
## godot --headless --path . res://tools/shibuya/carrera.tscn

const LOOP := ["A", "B", "O", "M", "U", "K", "J", "G", "H", "F", "E", "D", "C"]
const WALL := 0.6         ## del borde de la pista al muro
const MAX_W := 6.6
## Tramos de la 246, con la autopista por el medio: se corre por la calzada de la izquierda. [corrimiento, medio ancho]
const SIDE := {"MU": [13.6, 3.3], "UK": [13.6, 3.3], "KJ": [7.6, 5.6]}


func _ready() -> void:
	CityPlan.ensure()
	var z := ShibZone.new()
	add_child(z)
	z.build(self, false)
	z.map.hold_all()
	for i in 4: await get_tree().physics_frame
	var d: Dictionary = ShibuyaPlan.data
	var names: Array = d.names
	var legs: Array = []
	for i in LOOP.size():
		var a := names.find(LOOP[i])
		var b := names.find(LOOP[(i + 1) % LOOP.size()])
		for e: Dictionary in d.edges:
			if (int(e.a) == a and int(e.b) == b) or (int(e.a) == b and int(e.b) == a):
				var p := PackedVector2Array()
				for q: Array in e.p: p.append(Vector2(q[0], q[1]))
				if int(e.a) != a: p.reverse()
				var leg: String = names[a] + names[b]
				if SIDE.has(leg): p = _shift(p, SIDE[leg][0])
				legs.append([p, SIDE[leg][1] if SIDE.has(leg) else minf(float(e.w) * 0.5 - WALL - 0.25, MAX_W), leg])
	for i in legs.size():      # recorta donde dos tramos se cruzan antes de la esquina
		_trim(legs[i], legs[(i + 1) % legs.size()])
	print("tramos ", legs.size())
	var pts: Array = []      # [x, z, y, medio ancho]
	for i in legs.size():
		var here: Array = legs[i]
		var next: Array = legs[(i + 1) % legs.size()]
		var p: PackedVector2Array = here[0]
		var q: PackedVector2Array = next[0]
		var cut := _cut(legs[(i - 1 + legs.size()) % legs.size()][0], p)
		var end := _cut(p, q)
		var l := _len(p)
		var u := cut
		while u < l - end:
			var v := _at(p, u)
			pts.append([v.x, v.y, 0.0, here[1]])
			u += 12.0
		# la esquina: curva suave entre los dos tramos
		var a := _at(p, l - end)
		var b := _at(q, end)
		var ta := (_at(p, l - end + 0.5) - _at(p, l - end - 2.0)).normalized()
		var tb := (_at(q, end + 2.0) - _at(q, end - 0.5)).normalized()
		var k := a.distance_to(b) * 0.40
		for s in [0.0, 0.25, 0.5, 0.75]:
			var v := a.bezier_interpolate(a + ta * k, b - tb * k, b, s)
			pts.append([v.x, v.y, 0.0, minf(here[1], next[1])])
	var sp := get_viewport().get_world_3d().direct_space_state
	for v: Array in pts:
		v[0] = snappedf(v[0] + ShibuyaPlan.ORIGIN.x, 0.01)
		v[1] = snappedf(v[1] + ShibuyaPlan.ORIGIN.z, 0.01)
		v[2] = snappedf(_ground(sp, v[0], v[1]), 0.01)
		v[3] = snappedf(v[3], 0.01)
	var j := {"theme": "city", "half_width": 5.0, "smooth": 1, "surface": "sidewalk", "lamp": 0, "bank": 0, "barrier": "none", "shoulder": [WALL, WALL], "style": 1, "tunnels": [], "bridges": [], "id": "shibuya_loop", "points": pts}
	var t: TrackData = LayoutBuilder.build(j)
	# altura real de la calle en cada muestra
	for i in t.count: t.pos[i].y = _ground(sp, t.pos[i].x, t.pos[i].z)
	for k in 3:
		var y := PackedFloat32Array()
		for i in t.count: y.append((t.pos[posmod(i - 1, t.count)].y + t.pos[i].y * 2.0 + t.pos[(i + 1) % t.count].y) / 4.0)
		for i in t.count: t.pos[i].y = y[i]
	# La pista toma la inclinacion lateral de la calle
	var side := PackedVector3Array()
	for i in t.count:
		var f := t.forward(i)
		var r := f.cross(Vector3.UP).normalized() * 2.5
		var a := t.pos[i] - r
		var b := t.pos[i] + r
		side.append(Vector3(b.x - a.x, _ground(sp, b.x, b.z) - _ground(sp, a.x, a.z), b.z - a.z).normalized())
	for i in t.count:
		var r := Vector3.ZERO
		for k in range(-2, 3): r += side[posmod(i + k, t.count)]
		var f := t.forward(i)
		t.right[i] = (r - f * r.dot(f)).normalized()
		t.up[i] = t.right[i].cross(f).normalized()
	# Donde una pared toca el borde, la pista se angosta un poco
	for k in 6:
		var tight := {}
		for i in t.count:
			if not _hits(sp, t, i, 7.0).is_empty() or not _hits(sp, t, i, 7.0, 0.9, 0.72).is_empty():
				for q in range(-3, 4): tight[posmod(i + q, t.count)] = true
		if tight.is_empty(): break
		print("angosta ", tight.size(), " muestras")
		for i: int in tight: t.half_width[i] -= 0.2
	# Nada solido dentro de la pista
	var bad := {}
	var minr := INF
	for i in t.count:
		minr = minf(minr, 1.0 / maxf(absf(LayoutBuilder._curv(t.pos, i, 3)), 0.0001))
		var h := _hits(sp, t, i, 3.6)
		if not h.is_empty(): bad[i] = h
	var out := 0
	var wide := 0
	for i in t.count:
		for s in [-1.0, 1.0]:
			var e: Vector3 = t.pos[i] + t.right[i] * float(s) * (t.half_width[i] + WALL)
			out += int(ShibuyaPlan.surface(e) == "sidewalk")
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t.pos[i] + Vector3.UP * 1.2, t.pos[i] + Vector3.UP * 1.2 + t.right[i] * float(s) * 40.0, 1))
			wide += int(not r.is_empty())
	print("bordes sobre la vereda: %d de %d; rayos laterales que encuentran pared: %d" % [out, t.count * 2, wide])
	for i: int in bad:
		var line := ""      # corte transversal cada metro, de -15 a 15: . libre, # algo mas alto que la calle, v mas bajo
		for o in range(-15, 16):
			var c: Vector3 = t.pos[i] + t.right[i] * float(o)
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 3.2, c + Vector3.DOWN * 4.0, 1))
			var e: float = r.position.y - t.pos[i].y if not r.is_empty() else -9.0
			line += "|" if o == 0 else "" 
			line += "." if absf(e - t.right[i].y * o) < 0.45 else "v" if e < 0.0 else str(mini(int(e * 2.0), 9))
		print("  choca en ", i, " ", (t.pos[i] - ShibuyaPlan.ORIGIN).round(), " ancho %.1f  %s %s" % [t.half_width[i], line, bad[i]])
	print("largo %.0f m, %d muestras, radio minimo %.1f, choques %d, alturas %.1f a %.1f" % [t.length, t.count, minr, bad.size(), Array(t.pos).map(func(p: Vector3) -> float: return p.y).min(), Array(t.pos).map(func(p: Vector3) -> float: return p.y).max()])
	DirAccess.make_dir_recursive_absolute("res://tracks/shibuya_loop")
	var f := FileAccess.open("res://tracks/shibuya_loop/layout.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(j))
	f.close()
	print("guardado ", ResourceSaver.save(t, "res://tracks/shibuya_loop/data.res", ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()


## Puntos de contacto [lateral, altura] de lo solido que entra en el corredor de la pista.
func _hits(sp: PhysicsDirectSpaceState3D, t: TrackData, i: int, long: float, high := 1.6, up := 1.35) -> Array:
	var box := BoxShape3D.new()
	box.size = Vector3((t.half_width[i] + WALL) * 2.0, high, long)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	q.transform = Transform3D(Basis(t.right[i], t.up[i], -t.forward(i)), t.pos[i] + t.up[i] * up)
	var o := []
	if not sp.intersect_shape(q, 1).is_empty():
		for c: Vector3 in sp.collide_shape(q, 8):
			var l := c - t.pos[i]
			o.append("%.1f,%.1f" % [l.dot(t.right[i]), l.dot(t.up[i])])
	return o


func _shift(p: PackedVector2Array, o: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var f := (p[mini(i + 2, p.size() - 1)] - p[maxi(i - 2, 0)]).normalized()
		out.append(p[i] + Vector2(f.y, -f.x) * o)
	return out


func _trim(a: Array, b: Array) -> void:
	var p: PackedVector2Array = a[0]
	var q: PackedVector2Array = b[0]
	for i in range(p.size() - 2, maxi(p.size() - 25, 0), -1):
		for k in mini(q.size() - 1, 25):
			var x: Variant = Geometry2D.segment_intersects_segment(p[i], p[i + 1], q[k], q[k + 1])
			if x != null:
				a[0] = p.slice(0, i + 1)
				(a[0] as PackedVector2Array).append(x)
				var r := PackedVector2Array([x])
				r.append_array(q.slice(k + 1))
				b[0] = r
				return


func _ground(sp: PhysicsDirectSpaceState3D, x: float, z: float) -> float:
	var h := ShibuyaPlan.height(x, z)
	var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, h + 2.5, z), Vector3(x, h - 3.0, z), 1))
	return r.position.y if not r.is_empty() else h


## Cuanto se recorta cada tramo antes de la esquina: mas en las cerradas.
func _cut(p: PackedVector2Array, q: PackedVector2Array) -> float:
	var a := (p[-1] - _at(p, _len(p) - 25.0)).normalized()
	var b := (_at(q, 25.0) - q[0]).normalized()
	return clampf(8.0 + absf(a.angle_to(b)) * 13.0, 10.0, 34.0)


func _len(p: PackedVector2Array) -> float:
	var l := 0.0
	for i in p.size() - 1: l += p[i].distance_to(p[i + 1])
	return l


func _at(p: PackedVector2Array, u: float) -> Vector2:
	for i in p.size() - 1:
		var l := p[i].distance_to(p[i + 1])
		if u <= l or i == p.size() - 2:
			return p[i].lerp(p[i + 1], u / maxf(l, 0.001))
		u -= l
	return p[-1]

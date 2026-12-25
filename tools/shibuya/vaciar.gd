extends Node
## Penultima etapa. Vacia el volumen de cada local y su puerta: recorta las paredes, el suelo y las colisiones del barrio que quedaron adentro
## (edificios con muros internos, terreno que sube). Solo toca las celdas que hacen falta. Es seguro repetirlo.
## Uso: godot --headless --path . res://tools/shibuya/vaciar.tscn -- <zona> [ver]
const H := preload("res://tools/shibuya/hornear.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	CityPlan.ensure()
	var ward: Ward = ShibuyaPlan.wards[a[0]]
	var path := "res://assets/%s/mallas.res" % a[0]
	var pack: ShibPack = load(path)
	var vols: Array = []            # [transform a coordenadas del barrio invertido, caja, nombre, caja del suelo]
	for v: Dictionary in CityPlan.venues.values():
		if v.get("zone", "") != a[0] or v.raw.get("nombre", "").begins_with("Torre Akai · "): continue
		var pl := InteriorPlans.shop(v)
		var xf := Transform3D(Basis(Vector3.UP, v.yaw), v.front - ward.origin).affine_inverse()
		var w: float = v.w
		var h: float = minf(pl.h, 4.2)
		vols.append([xf, AABB(Vector3(-w * 0.5 + 0.12, -0.6, 0.3), Vector3(w - 0.24, h + 0.55, float(v.d) - 0.45)), v.name, 0.0])
		for wl: Array in pl.walls:
			if absf(float(wl[1])) < 0.05 and absf(float(wl[3])) < 0.05:
				for o: Array in wl[4]:
					if o[2] in ["slide", "door", "front", "gap"]:
						var x: float = minf(wl[0], wl[2]) + float(o[0]) if wl[0] <= wl[2] else float(wl[0]) - float(o[0])
						var dw: float = float(o[1]) + 0.1
						vols.append([xf, AABB(Vector3(x - dw * 0.5, 0.1, -0.9), Vector3(dw, 2.3, 1.4)), v.name + " (puerta)", 0.0])
	var done := {}
	var n := 0
	for k: String in pack.parts:
		var kind := k.get_slice("_", 0)
		if not kind in ["edif", "solido", "suelo"]: continue
		var p: Resource = pack.parts[k]
		var box: AABB = (p as ArrayMesh).get_aabb() if p is ArrayMesh else _bounds((p as ConcavePolygonShape3D).get_faces())
		var mine := vols.filter(func(q: Array) -> bool: return ((q[0] as Transform3D).affine_inverse() * (q[1] as AABB)).intersects(box))
		if mine.is_empty(): continue
		if p is ConcavePolygonShape3D:
			var f := (p as ConcavePolygonShape3D).get_faces()
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = f
			arr[Mesh.ARRAY_INDEX] = PackedInt32Array(range(f.size()))
			var hit := _cut(arr, mine, done, k, true)
			if hit > 0:
				n += hit
				var g := PackedVector3Array()
				for i: int in arr[Mesh.ARRAY_INDEX]: g.append(arr[Mesh.ARRAY_VERTEX][i])
				(p as ConcavePolygonShape3D).set_faces(g)
		else:
			var m := p as ArrayMesh
			var arr := m.surface_get_arrays(0)
			var hit := _cut(arr, mine, done, k, kind == "suelo")
			if hit > 0:
				n += hit
				var flags := 0
				if kind != "suelo":
					flags = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
					if arr[Mesh.ARRAY_CUSTOM1] != null: flags |= Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
				if arr[Mesh.ARRAY_TANGENT] != null:
					arr[Mesh.ARRAY_TANGENT] = H._tangents(arr[Mesh.ARRAY_NORMAL])
				var o := ArrayMesh.new()
				o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
				pack.parts[k] = o
				if kind == "edif": pack.parts["sombra" + k.trim_prefix("edif")] = H._shade(arr)
	print(a[0], ": ", n, " triangulos recortados en ", done.size(), " locales")
	for q: String in done: print("   ", q, " ", done[q])
	if n > 0 and not "ver" in a:
		print(error_string(ResourceSaver.save(pack, path, ResourceSaver.FLAG_COMPRESS)))
	get_tree().quit()


func _bounds(f: PackedVector3Array) -> AABB:
	var b := AABB(f[0], Vector3.ZERO)
	for q in f: b = b.expand(q)
	return b


## Recorta de `arr` lo que cae adentro de los volumenes. `ground`: el piso queda; solo molesta lo que sobresale por encima del piso del local.
func _cut(arr: Array, mine: Array, done: Dictionary, k: String, ground: bool) -> int:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	var hits := 0
	var world: Array = mine.map(func(q: Array) -> AABB: return ((q[0] as Transform3D).affine_inverse() * (q[1] as AABB)).grow(0.05))
	for t in range(0, ix.size(), 3):
		var wb := AABB(v[ix[t]], Vector3.ZERO).expand(v[ix[t + 1]]).expand(v[ix[t + 2]])
		var touch := false
		for q: AABB in world:
			if q.intersects(wb):
				touch = true
				break
		if not touch:
			out.append(ix[t]); out.append(ix[t + 1]); out.append(ix[t + 2])
			continue
		var polys: Array = [[ix[t], ix[t + 1], ix[t + 2]]]      # poligonos de indices
		var nr := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]])
		var flat := absf(nr.normalized().y) > 0.6
		for q: Array in mine:
			var b: AABB = q[1]
			var xf: Transform3D = q[0]
			if flat and ground:
				if b.position.z < 0.0: continue      # la vereda de la puerta no se toca
				b = AABB(Vector3(b.position.x, 0.12, b.position.z), Vector3(b.size.x, b.end.y - 0.12, b.size.z))      # el piso del local esta a 15 cm
			v = arr[Mesh.ARRAY_VERTEX]
			var tb := AABB(xf * v[ix[t]], Vector3.ZERO).expand(xf * v[ix[t + 1]]).expand(xf * v[ix[t + 2]])
			if not tb.grow(0.001).intersects(b): continue
			var next := []
			var cut := false
			for poly: Array in polys:
				var rest := poly
				var bits := []
				for s in 6:
					v = PackedVector3Array()
					var r := _split(arr, rest, xf, b, s)
					if r[1].size() > 2: bits.append(r[1])
					rest = r[0]
					if rest.size() < 3: break
				v = PackedVector3Array()
				if rest.size() >= 3 and _area(arr[Mesh.ARRAY_VERTEX], rest) > 0.0004:
					cut = true
					next.append_array(bits)
				else:
					next.append(poly)
			if cut:
				hits += 1
				done[q[2]] = done.get(q[2], {})
				done[q[2]][k.get_slice("_", 0)] = done[q[2]].get(k.get_slice("_", 0), 0) + 1
				polys = next
			v = arr[Mesh.ARRAY_VERTEX]
		for p: Array in polys:
			for i in range(1, p.size() - 1): out.append_array([p[0], p[i], p[i + 1]])
	if hits > 0: arr[Mesh.ARRAY_INDEX] = out
	return hits


func _area(v: PackedVector3Array, p: Array) -> float:
	var s := Vector3.ZERO
	for i in range(1, p.size() - 1): s += (v[p[i]] - v[p[0]]).cross(v[p[i + 1]] - v[p[0]])
	return s.length() * 0.5


## Parte un poligono por la cara `s` de la caja: [adentro, afuera].
func _split(arr: Array, p: Array, xf: Transform3D, b: AABB, s: int) -> Array:
	var ax := s / 2
	var lim: float = b.position[ax] if s % 2 == 0 else b.end[ax]
	var sg := 1.0 if s % 2 == 0 else -1.0
	var a := []
	var o := []
	for i in p.size():
		var i0: int = p[i]
		var i1: int = p[(i + 1) % p.size()]
		var d0: float = ((xf * arr[Mesh.ARRAY_VERTEX][i0])[ax] - lim) * sg
		var d1: float = ((xf * arr[Mesh.ARRAY_VERTEX][i1])[ax] - lim) * sg
		if d0 >= 0.0: a.append(i0)
		if d0 <= 0.0: o.append(i0)
		if d0 * d1 < 0.0:
			var m := _mix(arr, i0, i1, d0 / (d0 - d1))
			a.append(m)
			o.append(m)
	return [a, o]


func _mix(arr: Array, i: int, j: int, k: float) -> int:
	for c in Mesh.ARRAY_MAX:
		if arr[c] == null or c == Mesh.ARRAY_INDEX or c == Mesh.ARRAY_TANGENT: continue
		var l: Variant = arr[c]
		arr[c] = null           # con una sola referencia, agregar no copia toda la lista
		if l is PackedByteArray:
			var w: int = l.size() / arr[Mesh.ARRAY_VERTEX].size() if c != Mesh.ARRAY_VERTEX else 0
			w = 4
			for q in w: l.append(l[i * w + q])
		elif l is PackedFloat32Array:
			for q in 2: l.append(lerpf(l[i * 2 + q], l[j * 2 + q], k))      # CUSTOM1: lugar en el atlas de fachadas
		else: l.append(l[i].lerp(l[j], k))
		arr[c] = l
	return arr[Mesh.ARRAY_VERTEX].size() - 1

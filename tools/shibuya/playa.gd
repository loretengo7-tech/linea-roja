extends Node
## Hornea la playa de los barrios de Playa.BOCAS: assets/<barrio>/playa.res con la arena, el mar, el choque, y las piezas de suelo y de choque sin el muro.
## Se corre despues de rehacer mallas.res o despejado.res. Uso: godot --headless --path . res://tools/shibuya/playa.tscn
const CORTE := 400.0      # el muro queda mas alla


func _ready() -> void:
	CityPlan.ensure()
	ShibuyaPlan.ensure()
	for id: String in Playa.BOCAS:
		var w: Ward = ShibuyaPlan.wards[id]
		var partes: Dictionary = load("res://assets/%s/mallas.res" % id).parts.duplicate()
		var d := "res://assets/%s/despejado.res" % id
		if ResourceLoader.exists(d): partes.merge(load(d).parts, true)
		var o: Resource = load("res://src/shibuya/shib_pack.gd").new()
		for k: String in partes:
			if k.begins_with("suelo"): _suelo(w, k, partes[k], o.parts)
			elif k.begins_with("solido"): _choque(w, k, partes[k], o.parts)
		o.parts["arena"] = _arena(w, false)
		o.parts["arena_borde"] = _arena(w, true)
		o.parts["mar"] = _mar(w)
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces((o.parts.arena as Mesh).get_faces() + (o.parts.arena_borde as Mesh).get_faces())
		o.parts["piso"] = s
		print(id, " ", o.parts.keys(), " ", error_string(ResourceSaver.save(o, "res://assets/%s/playa.res" % id, ResourceSaver.FLAG_COMPRESS)))
	get_tree().quit()


## Un triangulo que se va: el agua vieja, o el muro delante de la playa.
func _sobra(w: Ward, a: Vector3, b: Vector3, c: Vector3, muro: bool) -> bool:
	var m := (a + b + c) / 3.0
	if m.z < 50.0: return false
	var d := Playa.mar_adentro(w, m.x, m.z)
	var parado := absf((b - a).cross(c - a).normalized().y) < 0.5
	if d > 0.75 and not parado: return true
	return muro and absf(m.x) < CORTE and absf(d) < 0.95 and not (d < -0.45 and Playa.BOCAS[w.id].any(func(e: Array) -> bool: return absf(m.x - float(e[0])) < float(e[1]) + 1.0))


func _suelo(w: Ward, k: String, m: ArrayMesh, o: Dictionary) -> void:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var q := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if not _sobra(w, v[ix[i]], v[ix[i + 1]], v[ix[i + 2]], roundi(u[ix[i]].x) == 13): q.append_array([ix[i], ix[i + 1], ix[i + 2]])
	if q.size() == ix.size(): return
	print(k, " ", ix.size() / 3, " -> ", q.size() / 3)
	var n := ArrayMesh.new()
	if not q.is_empty():
		a[Mesh.ARRAY_INDEX] = q
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	else:      # siempre queda algo: el barrio espera la pieza
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 0, 0])
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	o[k] = n


func _choque(w: Ward, k: String, s: ConcavePolygonShape3D, o: Dictionary) -> void:
	var f := s.get_faces()
	var q := PackedVector3Array()
	for i in range(0, f.size(), 3):
		if not _sobra(w, f[i], f[i + 1], f[i + 2], absf((f[i + 1] - f[i]).cross(f[i + 2] - f[i]).normalized().y) < 0.5 or absf(f[i].y - f[i + 1].y) + absf(f[i].y - f[i + 2].y) < 1.0 and f[i].y > w.height(w.origin.x + f[i].x, w.origin.z + f[i].z) + 0.15): q.append_array([f[i], f[i + 1], f[i + 2]])
	if q.size() == f.size(): return
	print(k, " ", f.size() / 3, " -> ", q.size() / 3)
	var n := ConcavePolygonShape3D.new()
	n.backface_collision = s.backface_collision      # sin esto el parque quedaba sin piso
	n.set_faces(q if not q.is_empty() else PackedVector3Array([Vector3(0, -90, 0), Vector3(0.1, -90, 0), Vector3(0, -90, 0.1)]))
	o[k] = n


func _columnas(w: Ward, paso: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var x := -480.0
	while x < 480.0:
		o.append(x)
		var fino: bool = Playa.BOCAS[w.id].any(func(b: Array) -> bool: return absf(x - float(b[0])) < 8.0)
		x += 0.5 if fino else paso
	o.append(480.0)
	return o


## Malla por columnas de x y filas de metros mar adentro; `f` da la altura y el color de cada punto.
func _tejido(w: Ward, xs: PackedFloat32Array, filas: Callable, f: Callable, seco := false) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var nf := 0
	for x in xs:
		var zc := -Playa.mar_adentro(w, x, 0.0)
		var l: Array = filas.call(x)
		nf = l.size()
		for d: float in l:
			var z := minf(zc + d, 420.0)
			var e: Array = f.call(x, z)
			v.append(Vector3(x, e[0], z))
			c.append(e[1])
	var ix := PackedInt32Array()
	for i in xs.size() - 1:
		for j in nf - 1:
			var a := i * nf + j
			if absf(v[a].z - v[a + 1].z) + absf(v[a + nf].z - v[a + nf + 1].z) < 0.01: continue
			for q: Array in [[a, a + nf, a + 1], [a + nf, a + nf + 1, a + 1]]:
				var c3 := (v[q[0]] + v[q[1]] + v[q[2]]) / 3.0
				if seco and Playa.mar_adentro(w, c3.x, c3.z) < 0.0 and Playa.canal(w, c3.x, c3.z): continue
				ix.append_array(q)
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, ix.size(), 3):
		var g := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
		if g.y < 0.0:
			g = -g
		for k in 3: n[ix[i + k]] += g
	for i in n.size(): n[i] = n[i].normalized() if n[i].length() > 0.0 else Vector3.UP
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _arena(w: Ward, borde: bool) -> ArrayMesh:
	var filas := func(x: float) -> Array:
		if borde: return [-4.6, -3.4, -2.2, -1.1, 0.0, 1.0, 2.0]
		var a := Playa.ancho(x)
		var o := [2.0, 3.0, 4.0]
		for i in 10: o.append(4.0 + (a + 6.0 - 4.0) * (i + 1) / 10.0)
		return o + [a + 10.0, a + 16.0, a + 26.0, a + 45.0, a + 75.0, a + 120.0, a + 190.0, a + 260.0, 420.0]
	return _tejido(w, _columnas(w, 4.0), filas, func(x: float, z: float) -> Array:
		var d := Playa.mar_adentro(w, x, z)
		return [_pasto(w, x, z) if d < 0.0 else Playa.arena(w, x, z), Color(clampf((d + 5.0) / 10.0, 0.0, 1.0), 0, 0)], true)


## Apenas por encima del parque; pasando las puntas no hay parque que tapar.
func _pasto(w: Ward, x: float, z: float) -> float:
	return w.height(w.origin.x + x, w.origin.z + z) + (-1.5 if absf(x) > CORTE else 0.135)


func _mar(w: Ward) -> ArrayMesh:
	var filas := func(x: float) -> Array:
		var a := Playa.ancho(x)
		var o := []
		var d0 := lerpf(0.3, a - 14.0, smoothstep(0.5, 1.0, Playa._punta(x)))      # en las puntas no hay arena: el agua llega hasta el muro
		for i in 22: o.append(lerpf(d0, a + 17.5, i / 21.0))
		return o + [a + 23.0, a + 30.0, a + 40.0, a + 55.0, a + 80.0, a + 120.0, a + 180.0, a + 250.0, 420.0]
	var f := func(x: float, z: float) -> Array:
		var l := Playa.nivel(w, x, z)
		var h := l - Playa.arena(w, x, z)
		return [l, Color(clampf(1.0 - h / 4.0, 0.0, 1.0), clampf(h * 0.3, 0.0, 0.7) if Playa.mar_adentro(w, x, z) < Playa.ancho(x) + 26.0 else 0.0, clampf(-h, 0.0, 1.0))]
	var m := _tejido(w, _columnas(w, 4.0), filas, f)
	for b: Array in Playa.BOCAS[w.id]:      # y entra por las bocas hasta la salida del canal, mas quieta y oscura cuanto mas adentro
		var xs := PackedFloat32Array()
		for i in 25: xs.append(float(b[0]) - 6.0 + i * 0.5)
		var t := _tejido(w, xs, func(x: float) -> Array:
			var a := Playa.ancho(x) - 14.0
			var o := []
			for i in 9: o.append(lerpf(-0.9, a, i / 8.0))
			return o, func(x: float, z: float) -> Array:
				var d := Playa.mar_adentro(w, x, z)
				var h := Playa.nivel(w, x, z) - Playa.arena(w, x, z)
				var k := smoothstep(0.0, 14.0, d)
				return [Playa.nivel(w, x, z), Color(lerpf(0.66, clampf(1.0 - h / 4.0, 0.0, 1.0), k), 0.0, clampf(-h, 0.0, 1.0) * k)])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t.surface_get_arrays(0))
	return m

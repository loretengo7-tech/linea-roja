extends SceneTree
## Casas del barrio que quedaron paradas en la calzada de una ruta del campo (las rutas se trazaron despues que los barrios). Las busca en las mallas
## horneadas, por pedazos conectados, y guarda en assets/<barrio>/despejado.res las piezas tocadas sin esas casas, sin su sombra y sin su choque.
## Las que se recorren por dentro (locales, departamentos, casas) no se tocan.
## Uso: godot --headless --path . -s tools/shibuya/despejar.gd -- [barrio ...]

const ANCHO_MAX := 30.0        # mas grande que esto es una manzana entera: se informa y no se toca


func _init() -> void:
	Pais.ensure()
	ShibuyaPlan.ensure()
	var pide := OS.get_cmdline_user_args()
	for id: String in ShibuyaPlan.wards:
		if pide.size() > 0 and id not in pide or not ResourceLoader.exists("res://assets/%s/mallas.res" % id):
			continue
		var w: Ward = ShibuyaPlan.wards[id]
		var pack: Resource = load("res://assets/%s/mallas.res" % id)
		var plano: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/plano.json" % id))
		var usos := PackedVector3Array()      # puertas y fondos de lo que se recorre por dentro
		for q: Dictionary in plano.venues + plano.houses:
			for d: float in [0.0, -3.0, -6.0, -9.0]:
				usos.append(Vector3(q.x + q.ox * d, 0, q.z + q.oz * d))
		var cajas: Array[AABB] = []
		for k: String in pack.parts:
			if not (k.begins_with("solido_") or k.begins_with("replica_") or k.begins_with("edif_")):
				continue
			for c: Array in _tapan(pack.parts[k].get_faces(), w.origin):
				var b: AABB = c[0]
				if c[1] < 12:
					continue
				var g := b.grow(0.25)
				var por := ""
				if maxf(b.size.x, b.size.z) > ANCHO_MAX: por = "grande"
				for u in usos:
					if AABB(Vector3(g.position.x, -1.0, g.position.z), Vector3(g.size.x, 2.0, g.size.z)).has_point(u): por = "tiene interior"
				print("%s %s: %s de %s, %d puntos en la calzada %s" % [id, k, b.get_center().round(), b.size.snappedf(0.1), c[1], "" if por == "" else "QUEDA: " + por])
				if por == "":
					cajas.append(g)
		var o: Resource = load("res://src/shibuya/shib_pack.gd").new()
		for k: String in pack.parts if not cajas.is_empty() else {}:
			var m: Variant = _sin(k.get_slice("_", 0), pack.parts[k], cajas)
			if m != null:
				o.parts[k] = m
		var to := "res://assets/%s/despejado.res" % id
		if o.parts.is_empty():
			if FileAccess.file_exists(to): DirAccess.remove_absolute(to)
			print("listo ", id, " sin cambios")
		else:
			print("listo ", id, " ", o.parts.keys(), " ", error_string(ResourceSaver.save(o, to, ResourceSaver.FLAG_COMPRESS)))
	quit()


## La pieza sin los triangulos que caen enteros en una de las cajas; null si no cambia.
func _sin(kind: String, p: Variant, cajas: Array[AABB]) -> Variant:
	if p is ConcavePolygonShape3D:
		var t: PackedVector3Array = p.get_faces()
		var o := PackedVector3Array()
		var fuera := _fuera(t, cajas)
		for i in range(0, t.size(), 3):
			if fuera[i / 3] == 0:
				o.append_array([t[i], t[i + 1], t[i + 2]])
		if o.size() == t.size() or o.is_empty():
			return null
		var n := ConcavePolygonShape3D.new()
		n.backface_collision = true
		n.set_faces(o)
		return n
	if not p is ArrayMesh or kind not in ["edif", "sombra", "replica", "cartel", "anim"]:
		return null
	var m: ArrayMesh = p
	var ab := m.get_aabb()
	if not cajas.any(func(c: AABB) -> bool: return c.intersects(ab)):
		return null
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var o := PackedInt32Array()
	var caras := PackedVector3Array()
	for i in ix:
		caras.append(v[i])
	var fuera := _fuera(caras, cajas)
	for i in range(0, ix.size(), 3):
		if fuera[i / 3] == 0:
			o.append_array([ix[i], ix[i + 1], ix[i + 2]])
	if o.size() == ix.size() or o.is_empty():
		return null
	a[Mesh.ARRAY_INDEX] = o
	var n := ArrayMesh.new()
	n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(0) & ((0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	return n


## Que triangulos se van: los de los pedazos que caen enteros en una caja. El piso de abajo (chato, o en cuesta pero sin paredes) se queda: sin eso habia agujeros.
static func _fuera(t: PackedVector3Array, cajas: Array[AABB]) -> PackedByteArray:
	var de := _pedazos(t)
	var c := {}
	var area := {}
	var pared := {}
	for i in t.size():
		c[de[i]] = c[de[i]].expand(t[i]) if c.has(de[i]) else AABB(t[i], Vector3.ZERO)
	for i in range(0, t.size(), 3):
		var n := (t[i + 1] - t[i]).cross(t[i + 2] - t[i])
		area[de[i]] = area.get(de[i], 0.0) + n.length()
		if absf(n.y) < 0.4 * n.length(): pared[de[i]] = pared.get(de[i], 0.0) + n.length()
	var va := {}
	for k: int in c:
		var b: AABB = c[k]
		va[k] = cajas.any(func(q: AABB) -> bool: return q.encloses(b) and not ((b.size.y < 0.35 or pared.get(k, 0.0) < 0.12 * area[k]) and b.position.y < q.position.y + 1.0))
	var o := PackedByteArray()
	o.resize(t.size() / 3)
	for i in o.size():
		o[i] = 1 if va[de[i * 3]] else 0
	return o


## Pedazos conectados con algun punto sobre la calzada, entre las rodillas y el techo de un auto: [[caja, puntos], ...]
func _tapan(t: PackedVector3Array, o: Vector3) -> Array:
	var toca := {}
	for i in range(0, t.size(), 3):
		if (t[i] - t[i + 1]).length_squared() > 3600.0:
			continue
		var c := (t[i] + t[i + 1] + t[i + 2]) / 3.0 + o
		if Pais.ruta(c.x, c.z).x > 30.0:
			continue
		for q: Vector3 in _muestras(t[i] + o, t[i + 1] + o, t[i + 2] + o):
			var r := Pais.ruta(q.x, q.z)
			if r.z < 0.0 or r.x > Pais.ANCHO - Pais.ver[int(r.z)] - 0.55 or q.y < r.y + 0.5 or q.y > r.y + 2.4:
				continue
			toca[i] = toca.get(i, 0) + 1
	if toca.is_empty():
		return []
	var de := _pedazos(t)
	var cajas := {}
	var cuenta := {}
	for i: int in toca:
		var a: int = de[i]
		cuenta[a] = cuenta.get(a, 0) + toca[i]
	for i in t.size():
		var a: int = de[i]
		cajas[a] = cajas[a].expand(t[i]) if cajas.has(a) else AABB(t[i], Vector3.ZERO)
	var l := []
	for a: int in cuenta:      # paredes, techo y piso son pedazos sueltos: se van juntos los que estan encima unos de otros
		var c: AABB = cajas[a]
		if maxf(c.size.x, c.size.z) < ANCHO_MAX:
			for vuelta in 2:
				var base := c
				for b: int in cajas:
					var d: AABB = cajas[b]
					var m := d.get_center()
					if maxf(d.size.x, d.size.z) < ANCHO_MAX and m.x > base.position.x and m.x < base.end.x and m.z > base.position.z and m.z < base.end.z and d.position.y < base.end.y + 1.5 and d.end.y > base.position.y - 1.5:
						c = c.merge(d)
		l.append([c, cuenta[a]])
	return l


## A que pedazo conectado pertenece cada vertice.
static func _pedazos(t: PackedVector3Array) -> PackedInt32Array:
	var id := {}
	var de := PackedInt32Array()
	de.resize(t.size())
	for i in t.size():
		var k := Vector3i((t[i] * 50.0).round())
		if not id.has(k):
			id[k] = id.size()
		de[i] = id[k]
	var padre := PackedInt32Array(range(id.size()))
	var raiz := func(a: int) -> int:
		while padre[a] != a:
			padre[a] = padre[padre[a]]
			a = padre[a]
		return a
	for i in range(0, t.size(), 3):
		var a: int = raiz.call(de[i])
		for j in [1, 2]:
			var b: int = raiz.call(de[i + j])
			if a != b: padre[b] = a
	for i in t.size():
		de[i] = raiz.call(de[i])
	return de


static func _muestras(a: Vector3, b: Vector3, c: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array()
	var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.8), 1, 40)
	for i in n + 1:
		for j in n + 1 - i:
			o.append(a + (b - a) * float(i) / n + (c - a) * float(j) / n)
	return o

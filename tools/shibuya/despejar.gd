extends SceneTree
## Casas del barrio que quedaron paradas en la calzada de una ruta del campo (las rutas se trazaron despues que los barrios). Las busca en las mallas
## horneadas, por pedazos conectados, y guarda en assets/<barrio>/despejado.res las piezas tocadas sin esas casas, sin su sombra y sin su choque.
## Las que se recorren por dentro (locales, departamentos, casas) no se tocan. A los edificios de mas de 30 m se les corta la esquina que pisa la calzada.
## Uso: godot --headless --path . -s tools/shibuya/despejar.gd -- [barrio ...]

const ANCHO_MAX := 30.0        # mas grande que esto es una manzana entera: se informa y no se toca


## Autopista elevada que el modelo de la ciudad trae maciza hasta el piso y tapaba la avenida: [donde, piso viejo, piso nuevo, pilares cada tantos metros].
const VIADUCTOS := {"shibuya": [AABB(Vector3(410.4, 5.0, 112.0), Vector3(292.2, 12.0, 45.0)), 5.59, 13.43, 30.0]}
var viaducto := []
var elevado := {}
var esquinas: Array[AABB] = []
var origen := Vector3.ZERO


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
		# Este ajuste manual se limita a fachadas sin interior. Rechazar el
		# plano si el área de alguno de los retiros alcanza una entrada o fondo.
		for r: Array in plano.get("retiros", []):
			var centro := Vector3(r[0], 0, r[1])
			var radio := Vector2(r[4], maxf(r[5], r[6]) + 4.0).length()
			for u in usos:
				if u.distance_to(centro) <= radio + 4.0:
					push_error("Retiro junto a un interior de %s en %s" % [id, centro])
					quit(1)
					return
		var cajas: Array[AABB] = []
		esquinas = []
		origen = w.origin
		viaducto = VIADUCTOS.get(id, [])
		elevado = {}
		if not viaducto.is_empty():
			pack = pack.duplicate()
			pack.parts = pack.parts.duplicate()
			var kk: Array = pack.parts.keys()
			kk.sort_custom(func(a: String, b: String) -> bool: return a.begins_with("solido") and not b.begins_with("solido"))      # el solido primero: de ahi salen los pilares
			for k: String in kk:
				var m: Variant = _eleva(k, pack.parts[k])
				if m != null:
					pack.parts[k] = m
					elevado[k] = m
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
				elif por == "grande" and c[2] > 0.3:
					esquinas.append(g)
		var o: Resource = load("res://src/shibuya/shib_pack.gd").new()
		for k: String in pack.parts if not cajas.is_empty() or not esquinas.is_empty() or not elevado.is_empty() else {}:
			var m: Variant = _sin(k.get_slice("_", 0), pack.parts[k], cajas)
			if m != null or elevado.has(k):
				o.parts[k] = m if m != null else elevado[k]
		_retiros(w, pack.parts, o.parts, plano)
		_nivelar(w, pack.parts, o.parts)
		if plano.has("retiros"):
			_relleno(w, o.parts, plano.retiros)
		var to := "res://assets/%s/despejado.res" % id
		if o.parts.is_empty():
			if FileAccess.file_exists(to): DirAccess.remove_absolute(to)
			print("listo ", id, " sin cambios")
		else:
			print("listo ", id, " ", o.parts.keys(), " ", error_string(ResourceSaver.save(o, to, ResourceSaver.FLAG_COMPRESS)))
	quit()


## Sube el piso del bloque para que quede un tablero y le pone pilares fuera de las calzadas. null si la pieza no tiene nada de eso.
func _eleva(k: String, p: Variant) -> Variant:
	var kind := k.get_slice("_", 0)
	if kind not in ["edif", "sombra", "solido"]:
		return null
	var ar := []
	var t := PackedVector3Array()
	if p is ConcavePolygonShape3D: t = p.get_faces()
	else:
		ar = (p as ArrayMesh).surface_get_arrays(0)
		for i: int in ar[Mesh.ARRAY_INDEX]: t.append(ar[Mesh.ARRAY_VERTEX][i])
	var de := _pedazos(t)
	var c := {}
	for i in t.size(): c[de[i]] = c[de[i]].expand(t[i]) if c.has(de[i]) else AABB(t[i], Vector3.ZERO)
	var mio := {}
	for d: int in c:
		var b: AABB = c[d]
		if b.size.x > 100.0 and absf(b.position.y - viaducto[1]) < 0.06 and (viaducto[0] as AABB).encloses(b): mio[d] = b
	if mio.is_empty():
		return null
	var zona: AABB = mio.values()[0]
	for b: AABB in mio.values(): zona = zona.merge(b)
	var muestra := -1
	var alza := func(q: Vector3) -> Vector3: return Vector3(q.x, viaducto[2], q.z) if q.y < viaducto[1] + 0.08 else q
	for i in t.size():
		if mio.has(de[i]):
			if muestra < 0 and i % 3 == 0 and absf((t[i + 1] - t[i]).cross(t[i + 2] - t[i]).normalized().y) < 0.1: muestra = i
			t[i] = alza.call(t[i])
	var pil := PackedVector3Array()
	var arr: Array = _pilares(t, de, mio) if kind == "solido" else _pilares_de(k)
	for q: Vector3 in arr: pil.append_array(_columna(q))
	if kind == "solido":
		t.append_array(pil)
		var n := ConcavePolygonShape3D.new()
		n.backface_collision = true
		n.set_faces(t)
		return n
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	for i in ix.size():
		if mio.has(de[i]): v[ix[i]] = t[i]
	var base := ix[maxi(muestra, 0)]
	var antes := v.size()
	for i in pil.size():
		ix.append(v.size())
		v.append(pil[i])
	for a in range(1, Mesh.ARRAY_INDEX):
		if ar[a] == null: continue
		var l: Variant = ar[a]
		var por: int = l.size() / antes
		for i in pil.size():
			if a == Mesh.ARRAY_NORMAL:
				var g := i / 3 * 3
				l.append(-(pil[g + 1] - pil[g]).cross(pil[g + 2] - pil[g]).normalized())
			elif a == Mesh.ARRAY_TEX_UV:
				l.append(Vector2(pil[i].x + pil[i].z, pil[i].y))
			else: l.append_array(l.slice(base * por, base * por + por))
		ar[a] = l
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_INDEX] = ix
	var n := ArrayMesh.new()
	n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, (p as ArrayMesh).surface_get_format(0) & ((0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	return n


## Donde van los pilares: por el medio del tablero, o corridos al costado que deje libre la calzada.
var pilares := PackedVector3Array()
func _pilares(t: PackedVector3Array, de: PackedInt32Array, mio: Dictionary) -> PackedVector3Array:
	pilares.clear()
	var x: float = (viaducto[0] as AABB).position.x + 8.0
	while x < (viaducto[0] as AABB).end.x:
		var lo := INF
		var hi := -INF
		for i in range(0, t.size(), 3):
			if not mio.has(de[i]): continue
			for k in 3:
				var a := t[i + k]
				var b := t[i + (k + 1) % 3]
				if (a.x - x) * (b.x - x) < 0.0:
					var z := a.lerp(b, (x - a.x) / (b.x - a.x)).z
					lo = minf(lo, z)
					hi = maxf(hi, z)
		if hi > lo:
			for u: float in [0.5, 0.35, 0.65, 0.2, 0.8, 0.1, 0.9]:
				var q := Vector3(x, 0, lerpf(lo, hi, u))
				var r := Pais.ruta(q.x + origen.x, q.z + origen.z)
				if r.x > Pais.ANCHO + 1.8:
					pilares.append(q)
					break
		x += viaducto[3]
	print("pilares ", pilares.size(), " ", pilares)
	return pilares


func _pilares_de(k: String) -> PackedVector3Array:
	if pilares.is_empty():      # las mallas se miran antes que los solidos: se calculan con el solido
		return PackedVector3Array()
	var o := PackedVector3Array()
	var col := k.get_slice("_", 1).to_int()
	for q in pilares:
		if (11 if q.x < 480.0 else 12 if q.x < 590.0 else 13) == col: o.append(q)
	return o


func _columna(q: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array()
	for c: Array in [[1.1, 1.1, 0.0, viaducto[2] - 1.4], [1.3, 4.2, viaducto[2] - 1.4, viaducto[2] + 0.1]]:      # fuste y cabezal
		var e := [Vector3(-c[0], 0, -c[1]), Vector3(c[0], 0, -c[1]), Vector3(c[0], 0, c[1]), Vector3(-c[0], 0, c[1])]
		var y0 := Vector3.UP * float(c[2])
		var y1 := Vector3.UP * float(c[3])
		for i in 4:
			var a: Vector3 = q + e[i]
			var b: Vector3 = q + e[(i + 1) % 4]
			o.append_array([a + y0, b + y0, b + y1, a + y0, b + y1, a + y1])
		o.append_array([q + e[0] + y0, q + e[2] + y0, q + e[1] + y0, q + e[0] + y0, q + e[3] + y0, q + e[2] + y0])
	return o


## La pieza sin los triangulos que caen enteros en una de las cajas; null si no cambia.
func _sin(kind: String, p: Variant, cajas: Array[AABB]) -> Variant:
	if p is ConcavePolygonShape3D:
		var t: PackedVector3Array = p.get_faces()
		var o := PackedVector3Array()
		var fuera := _fuera(t, cajas)
		for i in range(0, t.size(), 3):
			if fuera[i / 3] == 0:
				o.append_array([t[i], t[i + 1], t[i + 2]])
		var movidos := _recorta(o, _pisos(o))
		if o.size() == t.size() and movidos == 0 or o.is_empty():
			return null
		var n := ConcavePolygonShape3D.new()
		n.backface_collision = true
		n.set_faces(o)
		return n
	if not p is ArrayMesh or kind not in ["edif", "sombra", "replica", "cartel", "anim"]:
		return null
	var m: ArrayMesh = p
	var ab := m.get_aabb()
	if not (cajas + esquinas).any(func(c: AABB) -> bool: return c.intersects(ab)):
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
	var movidos := _recorta(v, PackedByteArray())
	if o.size() == ix.size() and movidos == 0 or o.is_empty():
		return null
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = o
	var n := ArrayMesh.new()
	n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(0) & ((0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	return n


## Corre hasta el borde de la calzada los puntos de los edificios grandes que quedaron adentro. Devuelve cuantos movio (cambia `v`).
func _recorta(v: PackedVector3Array, piso: PackedByteArray) -> int:
	var n := 0
	for i in v.size():
		if not piso.is_empty() and piso[i / 3] == 1:
			continue
		for q in esquinas:
			if not q.has_point(v[i]):
				continue
			var p := v[i] + origen
			var r := Pais.ruta(p.x, p.z)
			if r.z < 0.0:
				continue
			var falta := r.x - (Pais.ANCHO - Pais.ver[int(r.z)] + 0.35)      # negativo: adentro de la calzada
			if falta >= 0.0 or p.y < r.y - 14.0:      # los cimientos estan enterrados y tienen que correrse con la pared
				continue
			var e := Pais.pts[int(r.z)].lerp(Pais.pts[int(r.z) + 1], r.w)
			var hacia := (Pais.pts[int(r.z) + 1] - Pais.pts[int(r.z)]) * Vector3(1, 0, 1)
			var lado := Vector3(hacia.z, 0, -hacia.x).normalized()
			lado *= signf(lado.dot(q.get_center() + origen - e))      # siempre para el lado del edificio
			var d := (p - e).dot(lado)
			var medio := absf(d) - falta      # medio ancho libre en ese punto
			if medio - d < 9.0:
				v[i] += lado * (medio - d)
				n += 1
			break
	return n


## 1 en los triangulos del piso (pedazos chatos o sin paredes).
func _pisos(t: PackedVector3Array) -> PackedByteArray:
	var de := _pedazos(t)
	var area := {}
	var pared := {}
	for i in range(0, t.size(), 3):
		var n := (t[i + 1] - t[i]).cross(t[i + 2] - t[i])
		area[de[i]] = area.get(de[i], 0.0) + n.length()
		if absf(n.y) < 0.4 * n.length(): pared[de[i]] = pared.get(de[i], 0.0) + n.length()
	var o := PackedByteArray()
	o.resize(t.size() / 3)
	for i in o.size():
		o[i] = 1 if pared.get(de[i * 3], 0.0) < 0.12 * area[de[i * 3]] else 0
	return o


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
		var todo := 0.0
		var pared := 0.0
		for i in range(0, t.size(), 3):
			if de[i] == a:
				var n := (t[i + 1] - t[i]).cross(t[i + 2] - t[i])
				todo += n.length()
				if absf(n.y) < 0.4 * n.length(): pared += n.length()
		l.append([c, cuenta[a], pared / maxf(todo, 0.01)])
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


## nivelar.py conserva las cotas originales que se cambiaron. Aplicar la misma
## diferencia al suelo visible, su pintura y los triángulos de piso del choque.
func _nivelar(w: Ward, piezas: Dictionary, cambios: Dictionary) -> void:
	var r: Dictionary = w.data.relief
	if not r.has("anterior"):
		return
	var antes := Ward.new(w.id, w.info)
	antes.height(w.origin.x, w.origin.z)
	var zona := Rect2()
	for q: Array in r.anterior:
		var i := int(q[0])
		antes._h[i] = q[1]
		var p := Vector2(r.x + (i % int(r.nx)) * r.g, -r.n - (i / int(r.nx)) * r.g)
		zona = zona.expand(p) if zona.size != Vector2.ZERO else Rect2(p, Vector2.ONE)
	zona = zona.grow(r.g)
	for k: String in piezas:
		if not (k.begins_with("suelo_") or k.begins_with("solido_")):
			continue
		var m: Resource = cambios.get(k, piezas[k])
		var fisica := m is ConcavePolygonShape3D
		if not fisica:
			var b: AABB = m.get_aabb()
			if not zona.intersects(Rect2(b.position.x, b.position.z, b.size.x, b.size.z)):
				continue
		var a: Array = [] if fisica else m.surface_get_arrays(0)
		var v: PackedVector3Array = m.get_faces() if fisica else a[Mesh.ARRAY_VERTEX]
		var tocado := false
		for i in v.size():
			var q := v[i]
			if not zona.has_point(Vector2(q.x, q.z)):
				continue
			var x := q.x + w.origin.x
			var z := q.z + w.origin.z
			var h := antes.height(x, z)
			if absf(q.y - h) > 0.18:
				continue
			var d := w.height(x, z) - h
			if absf(d) > 0.0001:
				v[i].y += d
				tocado = true
		if not tocado:
			continue
		cambios[k] = _pieza(m, v, a)


func _pieza(m: Resource, v: PackedVector3Array, a: Array) -> Resource:
	if m is ConcavePolygonShape3D:
		var forma := ConcavePolygonShape3D.new()
		forma.backface_collision = m.backface_collision
		forma.set_faces(v)
		return forma
	a[Mesh.ARRAY_VERTEX] = v
	var nuevo := ArrayMesh.new()
	nuevo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(0) & ((0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	return nuevo


## Retiros cortos de la fachada a cada lado de una calle local. El plano
## indica el origen y la dirección de la cuadra, semilargo y retiro por lado.
func _retiros(w: Ward, piezas: Dictionary, cambios: Dictionary, plano: Dictionary) -> void:
	if not plano.has("retiros"):
		return
	for k: String in piezas:
		var tipo := k.get_slice("_", 0)
		if tipo not in ["solido", "edif", "sombra", "replica", "cartel", "anim"]:
			continue
		var m: Resource = cambios.get(k, piezas[k])
		var fisica := m is ConcavePolygonShape3D
		var a: Array = [] if fisica else m.surface_get_arrays(0)
		var v: PackedVector3Array = m.get_faces() if fisica else a[Mesh.ARRAY_VERTEX]
		var tocado := false
		for r: Array in plano.retiros:
			var o := Vector2(r[0], r[1])
			var f := Vector2(r[2], r[3]).normalized()
			var n := Vector2(-f.y, f.x)
			if not fisica:
				var b: AABB = m.get_aabb()
				if not Rect2(b.position.x, b.position.z, b.size.x, b.size.z).grow(r[4] + 10).has_point(o):
					continue
			for i in v.size():
				var u := Vector2(v[i].x, v[i].z) - o
				if absf(u.dot(f)) > r[4]: continue
				var x := u.dot(n)
				var retiro: float = r[5] if x < 0 else r[6]
				if retiro <= 0 or absf(x) >= retiro + 4.0: continue
				# Los aleros y los porches son piezas planas, pero pertenecen
				# a la fachada. Conservar solo el suelo a la cota de la calle.
				if fisica and absf(v[i].y - w.height(v[i].x + w.origin.x, v[i].z + w.origin.z)) < 0.18:
					continue
				var d := maxf(0.0, (retiro + 4.0 - absf(x)) * retiro / (retiro + 4.0))
				v[i] += Vector3(n.x, 0, n.y) * signf(x) * d
				tocado = true
		if tocado:
			cambios[k] = _pieza(m, v, a)


## La huella de algunos edificios era un hueco en el terreno. Extender el
## suelo debajo del retiro, con su colisión y sin tapar la pintura existente.
func _relleno(w: Ward, cambios: Dictionary, retiros: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Array in retiros:
		var origen_local := Vector2(r[0], r[1])
		var f := Vector2(r[2], r[3]).normalized()
		var n := Vector2(-f.y, f.x)
		var izq := ceili(r[5] + 4.0) if r[5] else 0
		var der := ceili(r[6] + 4.0) if r[6] else 0
		var largo := ceili(r[4])
		for i in range(-largo, largo):
			for j in range(-izq, der):
				var pts := PackedVector3Array()
				for d: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
					var q := origen_local + f * (i + d.x) + n * (j + d.y)
					var h := w.height(q.x + w.origin.x, q.y + w.origin.z)
					pts.append(Vector3(q.x, h - 0.035, q.y))
				for a: int in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(1 if absf(j + 0.5) < 3 else 2, 0))
					st.add_vertex(pts[a])
	st.index()
	var suelo := st.commit()
	cambios["suelo_retiros"] = suelo
	cambios["solido_retiros"] = suelo.create_trimesh_shape()

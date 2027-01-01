extends SceneTree
## Edificios de cada lugar que sobresalen de su borde: ahi el campo no tiene que poner sus casas ni sus arboles (quedaban unos adentro de otros).
## Lee las fachadas horneadas y guarda en assets/pais/asomados.bin {lugar: un bit por casillero de Pais.ASOMA metros},
## por filas, del rectangulo del lugar agrandado Pais.ASOMA_M metros.
## Hay que correrlo de nuevo si cambian las mallas de un lugar. Uso: godot --headless --path . -s tools/pais/asomados.gd

func _init() -> void:
	Pais.ensure()
	ShibuyaPlan.ensure()
	var o := {}
	var ids := Pais.placas.keys()
	for n in ids.size():
		var k: String = ids[n]
		if not ResourceLoader.exists("res://assets/%s/mallas.res" % k): continue
		var partes: Dictionary = load("res://assets/%s/mallas.res" % k).parts.duplicate()
		for f: String in ["despejado", "rayas"]:
			if ResourceLoader.exists("res://assets/%s/%s.res" % [k, f]): partes.merge(load("res://assets/%s/%s.res" % [k, f]).parts, true)
		var w: Ward = ShibuyaPlan.wards[k]
		var de := Vector2(w.origin.x, w.origin.z)
		var r: Rect2 = Pais.placas[k].r
		var t := {}
		for q: String in partes:
			if q.get_slice("_", 0) not in ["edif", "replica"]: continue
			var m: ArrayMesh = partes[q]
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ix: Variant = a[Mesh.ARRAY_INDEX]
				var c: int = ix.size() if ix else v.size()
				for i in range(0, c, 3):
					var p := Vector2.INF
					var e := -Vector2.INF
					var l: Array[Vector2] = []
					for d in 3:
						var x: Vector3 = v[ix[i + d]] if ix else v[i + d]
						l.append(Vector2(x.x, x.z) + de)
						p = p.min(l[d])
						e = e.max(l[d])
					if r.has_point(p) and r.has_point(e): continue
					_pinta(l, r, t)
		if t.size():
			var ancho := Pais.asoma_ancho(r)
			var z := PackedByteArray()
			z.resize((ancho * ceili((r.size.y + 2.0 * Pais.ASOMA_M) / Pais.ASOMA) + 7) / 8)
			for c: Vector2i in t:
				var i := c.y * ancho + c.x
				z[i >> 3] |= 1 << (i & 7)
			o[k] = z
		print(k, " ", t.size())
	var f := FileAccess.open(Pais.DIR + "asomados.bin", FileAccess.WRITE)
	f.store_var(o)
	f.close()
	quit()


## Los casilleros de afuera que toca un triangulo visto desde arriba.
func _pinta(l: Array[Vector2], r: Rect2, t: Dictionary) -> void:
	var pasos := ceili(maxf(l[0].distance_to(l[1]), l[0].distance_to(l[2])) / 1.5) + 1
	for i in pasos + 1:
		for j in pasos + 1 - i:
			var p := l[0] + (l[1] - l[0]) * i / pasos + (l[2] - l[0]) * j / pasos
			if not r.has_point(p) and r.grow(Pais.ASOMA_M - 1.0).has_point(p): t[Vector2i((p - r.position + Vector2.ONE * Pais.ASOMA_M) / Pais.ASOMA)] = true

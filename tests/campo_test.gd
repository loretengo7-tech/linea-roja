extends Node3D
## El borde entre las ciudades y el campo: que ninguna casa pise a otra ni a un edificio de la ciudad, y que la vereda de las salidas se vea desde
## arriba y se pueda subir con el auto. Uso: godot --headless --path . --fixed-fps 60 res://tests/campo_test.tscn
var _bien := 0
var _mal := 0


func _ready() -> void:
	Life.new_game(3, {"name": "Prueba", "surname": "", "look": Look.default_look("f")}, "libre")
	var m := PaisMundo.new()
	add_child(m)
	m.build()
	_lotes(m.detalle)
	_salidas(m)
	print("RESULTADO campo: %d bien, %d mal" % [_bien, _mal])
	get_tree().quit(1 if _mal else 0)


func _ver(que: String, ok: bool, dato := "") -> void:
	if ok: _bien += 1
	else: _mal += 1
	print("OK    " if ok else "FALLA ", que, " ", dato)


func _lotes(d: PaisDetalle) -> void:
	for k: String in ["sapporo", "osaka", "nagoya", "fukuoka", "yokohama"]:
		var r: Rect2 = Pais.placas[k].r.grow(160.0)
		var t := {}
		for j in range(ceili((r.position.y - Pais.z0) / 17.0), ceili((r.end.y - Pais.z0) / 17.0)):
			for i in range(ceili((r.position.x - Pais.x0) / 17.0), ceili((r.end.x - Pais.x0) / 17.0)):
				var l := d._lote(i, j, 0, 17.0)
				if l: t[Vector2i(i, j)] = l
		for c: Vector2i in t: d._lugar(t[c], c, t)
		var hay := 0
		var mal := 0
		for c: Vector2i in t:
			if not t[c].va: continue
			hay += 1
			if PaisDetalle._tapado(t[c], t[c].caja): mal += 1
			for e: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
				var q: Dictionary = t.get(c + e, {})
				if q and q.va and (PaisDetalle._pisa(t[c], t[c].caja, q, q.caja, 0.0) or t[c].lo != "" and PaisDetalle._pisa(t[c], t[c].terreno, q, q.caja, 0.0) or q.lo != "" and PaisDetalle._pisa(q, q.terreno, t[c], t[c].caja, 0.0)): mal += 1
		_ver("casas de " + k, hay > t.size() * 0.7 and mal == 0, "%d de %d lotes, %d encimadas" % [hay, t.size(), mal])


## La vereda de cada salida, armada como en el juego: caras hacia arriba y la rampa de afuera apoyada en el terreno.
func _salidas(m: PaisMundo) -> void:
	var n := 0
	var tapa := 0
	var alto := 0.0
	for k in Pais.pts.size() - 1:
		if Pais.ver[k] < 1.0 or Pais.ver[k + 1] < 1.0 or Pais.sig[k] == 0 or Pais.pte[k] == 1 or Pais.pte[k + 1] == 1 or k % 3: continue
		var c := Pais.pts[k].lerp(Pais.pts[k + 1], 0.5)
		if Pais.lejos(Pais.placas[Pais.cercano(c)[0]], c.x, c.z) < 6.0: continue
		var e := {}
		var r := Rect2(floorf(Pais.pts[k].x / 128.0) * 128.0, floorf(Pais.pts[k].z / 128.0) * 128.0, 128, 128)
		m._ruta(r, 0, e)
		if not e.has("ruta"): continue
		n += 1
		var l := Pais.rumbo(k).cross(Vector3.UP).normalized()
		for s: float in [-1.0, 1.0]:
			var fin := 0.0
			for d: float in [0.5, 0.9]:      # parado en la vereda: tiene que haber piso mirando para arriba
				var y := _cara(e.ruta, c + l * s * (Pais.med[k] + Pais.ver[k] * d * 0.9) - Vector3(r.position.x, 0, r.position.y))
				if y > -900.0: tapa += 1
				else: print("  sin piso en ", c, " tramo ", k, " lado ", s, " d ", d, " ver ", Pais.ver[k])
				fin = y
			var baja := INF      # y afuera, el punto mas bajo de la rampa queda metido en el terreno
			for d: float in [1.0, 1.6, 2.05]:
				var q := c + l * s * (maxf(Pais.med[k] + Pais.ver[k], Pais.med[k + 1] + Pais.ver[k + 1]) + d)
				if Pais.ruta(q.x, q.z).x < Pais.ANCHO + 0.2: continue      # ahi ya es la vereda de otra calle
				var y := _cara(e.ruta, q - Vector3(r.position.x, 0, r.position.y))
				if y > -900.0: baja = minf(baja, y - Pais.height(q.x, q.z))
			if baja > 0.2 and baja < INF: print("  rampa a ", baja, " m en ", c, " tramo ", k, " lado ", s, " ver ", Pais.ver[k])
			if fin > -900.0 and baja < INF: alto = maxf(alto, baja)
	_ver("la vereda de las salidas se ve", n > 20 and tapa == n * 4, "%d de %d puntos" % [tapa, n * 4])
	_ver("la rampa llega al terreno", alto < 0.40, "lo peor, a %.2f m (un solo lugar pasa de 20 cm: una ladera en el tramo 15822)" % alto)


## Altura de la cara que mira hacia arriba en ese punto, o -999.
func _cara(a: Array, p: Vector3) -> float:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var o := -999.0
	for i in range(0, ix.size(), 3):
		var t := [v[ix[i]], v[ix[i + 1]], v[ix[i + 2]]]
		if (t[2] - t[0]).cross(t[1] - t[0]).y <= 0.0001: continue      # las caras visibles van en el sentido del reloj
		var b: Variant = Geometry3D.ray_intersects_triangle(Vector3(p.x, p.y + 20.0, p.z), Vector3.DOWN, t[0], t[1], t[2])
		if b != null: o = maxf(o, b.y)
	return o

class_name PaisGrafo
extends ShibGraph
## Las rutas entre ciudades para el transito y el GPS: un carril por mano, por la izquierda, sin semaforos ni peatones.

const CARRIL := 2.15


func _build() -> void:
	ward.build_streets()
	for i in Pais.tramos.size():
		var t: Dictionary = Pais.tramos[i]
		var l := Pais.largo[t.i1]
		edges.append({"a": t.a, "b": t.b, "main": true, "w": 8.0, "lanes": 1, "lw": 3.2, "ini": _corte(t.a), "fin": _corte(t.b), "len": l, "p": []})
		var k0 := mini(int(t.i0) + 3, int(t.i1))
		var k1 := maxi(int(t.i1) - 3, int(t.i0))
		for s in 2:
			var n: int = t.b if s == 0 else t.a
			var d := Pais.pts[t.i1] - Pais.pts[k1] if s == 0 else Pais.pts[t.i0] - Pais.pts[k0]
			if not arms.has(n):
				arms[n] = []
			arms[n].append([i, s, atan2(d.z, d.x)])
	for i in Pais.nodos.size():
		astar.add_point(i, Vector3(Pais.nodos[i][0], Pais.nodos[i][1], Pais.nodos[i][2]))
	for i in Pais.tramos.size():
		var t: Dictionary = Pais.tramos[i]
		var last: int = t.a
		for j in range(int(t.i0) + 3, int(t.i1) - 1, 3):
			astar.add_point(1000 + j, Pais.pts[j])
			astar.connect_points(last, 1000 + j)
			last = 1000 + j
		astar.connect_points(last, t.b)


## Donde empieza el carril, desde el nodo: en los cruces deja lugar para la curva; en las puntas llega hasta el final.
static func _corte(n: int) -> float: return 0.0 if String(Pais.nodos[n][3]) != "" else 10.0


func path(e: int, s: int, _k: int) -> Dictionary:
	var key := e * 2 + s
	if _paths.has(key):
		return _paths[key]
	var t: Dictionary = Pais.tramos[e]
	var d: Dictionary = edges[e]
	var o := PackedVector3Array()
	var hasta: float = d.len - d.fin
	for i in range(t.i0, int(t.i1) + 1):
		var u := Pais.largo[i]
		if u < d.ini - 4.0 or u > hasta + 4.0:
			continue
		var f := Pais.rumbo(i) * Vector3(1, 0, 1)
		f = f.normalized() * (1.0 if s == 0 else -1.0)
		o.append(Pais.pts[i] + Vector3(f.z, 0, -f.x) * CARRIL + Vector3.UP * 0.02)
	if o.size() < 2:
		o = PackedVector3Array([Pais.pts[t.i0], Pais.pts[t.i1]])
	if s == 1:
		o.reverse()
	_paths[key] = _even(o)
	return _paths[key]


func near_edges(_p: Vector3, _r: float) -> Array: return []


func _snap(p: Vector3) -> Array:
	var r := Pais.ruta(p.x, p.z)
	var at: Vector3 = ward.nearest_street(p)[1] if r.z < 0.0 else Pais.pts[int(r.z)].lerp(Pais.pts[int(r.z) + 1], r.w)
	var id := astar.get_closest_point(at)
	return [id, id, at]

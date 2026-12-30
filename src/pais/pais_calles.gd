class_name PaisCalles
extends RefCounted
## Calles de los lugares que no estan en memoria (tools/pais/calles.py): alcanzan para que el GPS los cruce como corresponde.

static var _d: Dictionary = {}
static var _sectores: Dictionary = {}
static var _red: Dictionary = {}      ## lugar -> AStar3D


static func _de(g: String) -> AStar3D:
	if _red.has(g):
		return _red[g]
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pais/calles.json"))
	var a := AStar3D.new()
	var o: Dictionary = _d[g]
	var id := 0
	for i in range(0, o.p.size(), 3):
		a.add_point(id, Vector3(o.p[i], o.p[i + 1], o.p[i + 2]))
		id += 1
	for c: Array in o.c:
		var last := int(c[0])
		var q: Array[Vector3] = [a.get_point_position(last)]
		for i in range(2, c.size(), 3):
			q.append(Vector3(c[i], c[i + 1], c[i + 2]))
		q.append(a.get_point_position(int(c[1])))
		for i in q.size() - 1:      # un punto cada 16 metros como mucho
			var n := ceili(q[i].distance_to(q[i + 1]) / 16.0)
			for k in range(0 if i > 0 else 1, n):
				a.add_point(id, q[i].lerp(q[i + 1], float(k) / n))
				a.connect_points(last, id)
				last = id
				id += 1
		a.connect_points(last, int(c[1]))
	_red[g] = a
	return a


## Dos salidas del mismo lugar pueden estar en calles aisladas (e_31 de Onomichi).
## Numerar una sola vez las componentes del mismo grafo que recorre el GPS.
static func sector(g: String, p: Vector3) -> int:
	var r := _de(g)
	if not _sectores.has(g):
		var ids := PackedInt32Array()
		ids.resize(r.get_point_count())
		ids.fill(-1)
		for i in ids.size():
			if ids[i] >= 0: continue
			ids[i] = i
			var pila: Array[int] = [i]
			while not pila.is_empty():
				for j in r.get_point_connections(pila.pop_back()):
					if ids[j] < 0:
						ids[j] = i
						pila.append(j)
		_sectores[g] = ids
	return _sectores[g][r.get_closest_point(r.get_closest_position_in_segment(p))]


static func route(g: String, a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := _de(g)
	var o := PackedVector3Array([a])
	var p := r.get_closest_position_in_segment(a)
	var q := r.get_closest_position_in_segment(b)
	var m := r.get_point_path(r.get_closest_point(p), r.get_closest_point(q))
	# sin volver atras al salir ni al llegar
	if m.size() > 1 and p.distance_to(m[1]) < m[0].distance_to(m[1]):
		m.remove_at(0)
	if m.size() > 1 and q.distance_to(m[m.size() - 2]) < m[m.size() - 1].distance_to(m[m.size() - 2]):
		m.remove_at(m.size() - 1)
	o.append(p)
	o.append_array(m)
	o.append_array([q, b])
	return o

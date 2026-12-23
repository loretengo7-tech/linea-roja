class_name StreetGraph
extends RefCounted
## Grafo de calles: esquinas de la ciudad mas la ruta de las sierras. Lo usan el GPS, el trafico y los trabajos.

var nodes: Dictionary = {}       ## Vector2i -> [Vector2i vecinos]
var astar := AStar3D.new()
var _ids: Dictionary = {}
var _road0 := 0


func _init() -> void:
	_build()


func _build() -> void:
	CityPlan.ensure()
	Terrain.ensure()
	for j in CityPlan.NZ + 1:
		for i in CityPlan.NX + 1:
			var a := Vector2i(i, j)
			var nb: Array = []
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				if CityPlan.has_road(a, a + d):
					nb.append(a + d)
			if nb.is_empty():
				continue
			nodes[a] = nb
			_ids[a] = _ids.size()
			astar.add_point(_ids[a], CityPlan.node(i, j))
	for a: Vector2i in nodes:
		for b: Vector2i in nodes[a]:
			astar.connect_points(_ids[a], _ids[b])
	_road0 = 1000
	var last := -1
	var k := 0
	for i in range(0, Terrain.road.size(), 6):
		astar.add_point(_road0 + k, Terrain.road[i])
		if last >= 0:
			astar.connect_points(last, _road0 + k)
		last = _road0 + k
		k += 1
	var e := Terrain.road[Terrain.road.size() - 1]
	astar.connect_points(_road0, astar_nearest_city(Terrain.road[0]))
	astar.connect_points(last, astar_nearest_city(e))


func astar_nearest_city(p: Vector3) -> int:
	var b := -1
	var bd := INF
	for a: Vector2i in nodes:
		var d := CityPlan.node(a.x, a.y).distance_squared_to(p)
		if d < bd:
			bd = d
			b = _ids[a]
	return b


## Tramos cercanos a un punto: [[a, b], ...]
func near_edges(p: Vector3, r: float) -> Array:
	var o := []
	var c := Vector2i(roundi((p.x - CityPlan.X0) / 100.0), roundi((p.z - CityPlan.Z0) / 100.0))
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var a := c + Vector2i(dx, dz)
			for b: Vector2i in nodes.get(a, []):
				if b.x < a.x or b.y < a.y:
					continue
				var m := (CityPlan.node(a.x, a.y) + CityPlan.node(b.x, b.y)) * 0.5
				if m.distance_to(Vector3(p.x, 0, p.z)) < r:
					o.append([a, b])
	return o


## Punto del grafo mas cercano sobre un tramo: [id1, id2, punto]
func _snap(p: Vector3) -> Array:
	if CityPlan.in_city(p, 20.0) or p.z > 380.0:
		var best := []
		var bd := INF
		for e: Array in near_edges(Vector3(p.x, 0, minf(p.z, 398.0)), 160.0):
			var a := CityPlan.node(e[0].x, e[0].y)
			var b := CityPlan.node(e[1].x, e[1].y)
			var q := Geometry3D.get_closest_point_to_segment(p, a, b)
			if q.distance_squared_to(p) < bd:
				bd = q.distance_squared_to(p)
				best = [_ids[e[0]], _ids[e[1]], q]
		if not best.is_empty():
			return best
	var id := astar.get_closest_point(p)
	return [id, id, astar.get_point_position(id)]


## Camino por calles. Devuelve los puntos, con inicio y destino incluidos.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var s := _snap(from)
	var t := _snap(to)
	var out := PackedVector3Array([from])
	if s[0] == t[0] and s[1] == t[1]:
		out.append_array([s[2], t[2], to])
		return out
	var best := PackedVector3Array()
	var bl := INF
	for i in 2:
		for j in 2:
			var p := astar.get_point_path(s[i], t[j])
			if p.is_empty():
				continue
			var l: float = p[0].distance_to(s[2]) + p[p.size() - 1].distance_to(t[2]) + length(p)
			if l < bl:
				bl = l
				best = p
	out.append(s[2])
	out.append_array(best)
	out.append(t[2])
	out.append(to)
	return out


static func length(p: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, p.size()):
		l += p[i].distance_to(p[i - 1])
	return l


## Fase de los semaforos: 0-1 verde para el eje X, 2-3 para el eje Z; con amarillo al final de cada una.
static func light(node: Vector2i, axis: int, t: float) -> int:      ## 0 rojo, 1 amarillo, 2 verde
	var f := fposmod(t + (node.x * 7 + node.y * 11) % 5 * 2.0, 22.0)
	var u := f if axis == 0 else fposmod(f + 11.0, 22.0)
	return 2 if u < 8.0 else 1 if u < 9.6 else 0


static func has_light(n: Vector2i) -> bool:
	var a := CityPlan.node(n.x, n.y)
	return n.x > 0 and n.y > 0 and n.x < CityPlan.NX and n.y < CityPlan.NZ and not (a.x > 290 and a.z < -190)

class_name Cab
extends RoadRival
## Taxi: sigue el camino del GPS por su mano, tranquilo, para en los semaforos y detras de los autos, y se detiene al final.

const SOFT := 3.2                  ## frenada comoda
const NOSE := 2.4                  ## del centro a la trompa

var stops: Array = []              ## [u, funcion que dice si hay que parar] de los cruces con semaforo
var end := 0.0                     ## donde se detiene
var stopped := false
var _stuck := 0.0
static var _lines: Dictionary = {}  ## barrio -> celda -> [[punto, rumbo, nodo, calle, sentido]]


## `from_here`: arranca desde donde esta el auto y se acomoda al carril sin saltos.
func take(route: PackedVector3Array, to: Vector3, from_here := false) -> void:
	var o := route
	if from_here:
		o = _join(route)
	line = lane(o)
	if from_here:
		_glue()
	_caps = PackedFloat32Array()
	var n := int(line.len / 2.0) + 1
	for i in n:
		var p := ShibGraph.along(line, i * 2.0).origin
		var a := ShibGraph.along(line, i * 2.0 - 4.0).basis.z
		var b := ShibGraph.along(line, i * 2.0 + 4.0).basis.z
		var bend := a.angle_to(b)
		var top := 27.0 if ViaPlan.on(p) else 19.0 if ShibuyaPlan.zone(p) == "pais" else 10.0 if ShibuyaPlan.here(p) else 14.0
		_caps.append(clampf(sqrt(2.8 * 8.0 / maxf(bend, 0.001)), 3.2, top))
	end = line.len - 1.0
	var best := INF
	for i in range(n - 1, maxi(0, n - 60), -1):
		var d := ShibGraph.along(line, i * 2.0).origin.distance_to(to)
		if d < best:
			best = d
			end = minf(i * 2.0, line.len - 1.0)
	for i in range(n - 2, -1, -1):
		_caps[i] = minf(_caps[i], sqrt(_caps[i + 1] * _caps[i + 1] + 2.0 * SOFT * 2.0))
	_find_stops()
	u = 0.0
	running = true
	finished = false
	stopped = false
	if not from_here:
		v = 9.0
		_side = 0.0
		_pose(0.0, true)


func rest() -> float: return maxf(0.0, end - u)


## Si el camino nuevo arranca para atras, primero da la vuelta en la calle.
func _join(route: PackedVector3Array) -> PackedVector3Array:
	var o := route.duplicate()
	while o.size() > 2 and o[0].distance_to(global_position) < 9.0 and o[1].distance_to(global_position) < 9.0:
		o.remove_at(0)
	return o


func _glue() -> void:
	var p := global_position
	var f := global_basis.z * Vector3(1, 0, 1)
	f = f.normalized()
	var k := 0                    # primer punto del carril que queda adelante
	var pts: PackedVector3Array = line.pts
	var near := INF
	for i in mini(pts.size(), 30):
		var d := pts[i].distance_to(p)
		if d < near:
			near = d
			k = i
	var g := (pts[mini(k + 2, pts.size() - 1)] - pts[k]).normalized()
	var far := k
	while far < pts.size() - 2 and pts[far].distance_to(pts[k]) < (13.0 if f.dot(g) > 0.2 else 10.0):
		far += 1
	var q := PackedVector3Array()
	var z := pts[far]
	var h := (pts[far + 1] - z).normalized()
	var arm := maxf(6.0, p.distance_to(z) * 0.45)
	for i in 12:
		q.append(p.bezier_interpolate(p + f * arm, z - h * arm, z, i / 12.0))
	q.append_array(pts.slice(far))
	line = ShibGraph._even(q)


# --------------------------------------------------------------- semaforos

func _find_stops() -> void:
	stops = []
	var was := -99.0
	var u_ := 4.0
	while u_ < line.len:
		var t: Transform3D = ShibGraph.along(line, u_)
		var f := -t.basis.z
		if ShibuyaPlan.here(t.origin) and not ViaPlan.on(t.origin):
			var g: ShibGraph = ShibGraph.of(ShibuyaPlan.of(t.origin))
			for e: Array in _ward_lines(g).get(_cell(t.origin), []):
				if u_ - was > 12.0 and f.dot(e[1]) > 0.8 and (e[0] as Vector3).distance_to(t.origin) < 3.4:
					was = u_
					stops.append([u_, func() -> int: return g.signal_of(e[2], e[3], e[4], world.traffic.clock)])
		elif CityPlan.in_city(t.origin):
			var n := Vector2i(roundi((t.origin.x - CityPlan.X0) / 100.0), roundi((t.origin.z - CityPlan.Z0) / 100.0))
			var d := CityPlan.node(n.x, n.y) - t.origin
			var al := d.dot(f)
			if u_ - was > 30.0 and al > 12.0 and al <= Traffic.IN + 1.0 and absf(d.dot(Vector3(-f.z, 0, f.x))) < 6.0 and maxf(absf(f.x), absf(f.z)) > 0.95 and StreetGraph.has_light(n):
				was = u_
				var ax := 0 if absf(f.x) > 0.5 else 1
				stops.append([u_, func() -> int: return StreetGraph.light(n, ax, world.traffic.clock)])
		u_ += 2.0


static func _cell(p: Vector3) -> Vector2i: return Vector2i((Vector2(p.x, p.z) / 12.0).round())


static func _ward_lines(g: ShibGraph) -> Dictionary:
	if _lines.has(g.ward.id):
		return _lines[g.ward.id]
	var o := {}
	for i in g.edges.size():
		for s in 2:
			var n: int = g.edges[i].b if s == 0 else g.edges[i].a
			if not g.lit.has(n) or (s == 1 and g.edges[i].get("one", false)):
				continue
			var q: PackedVector3Array = g.path(i, s, 0).pts
			var p := q[q.size() - 1]
			var e := [p, (p - q[q.size() - 2]).normalized(), n, i, s]
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var c := _cell(p) + Vector2i(dx, dz)
					if not o.has(c):
						o[c] = []
					o[c].append(e)
	_lines[g.ward.id] = o
	return o


# --------------------------------------------------------------- marcha

func go(dt: float) -> void:
	if not running:
		_pose(dt)
		return
	var cap := _caps[clampi(int(u / 2.0), 0, _caps.size() - 1)]
	var room := end - u                # metros libres hasta donde hay que quedar parado
	if room < 0.4:
		v = 0.0
		running = false
		stopped = true
		_pose(dt)
		return
	for s: Array in stops:
		var d: float = s[0] - NOSE - u
		if d < -0.8 or d > 60.0:
			continue
		var l: int = s[1].call()
		if l == 0 or l == 1 and d > v * v / (2.0 * 4.5):
			room = minf(room, d)
	var car_ := _front()
	if car_ < 0.6 and _stuck > 5.0:     # el de adelante no se mueve hace rato: lo pasa
		_want = -2.9 if ViaPlan.on(global_position) or not ShibuyaPlan.here(global_position) else 2.9
		cap = minf(cap, 4.0)
	else:
		room = minf(room, car_)
		if car_ > 25.0:
			_want = 0.0
	_stuck = _stuck + dt if car_ < 3.0 and v < 0.5 else maxf(0.0, _stuck - dt * 0.6)
	cap = minf(cap, sqrt(2.0 * SOFT * maxf(room, 0.0)))
	v = minf(v + 2.6 * dt, cap) if v < cap else maxf(v - 6.0 * dt, cap)
	u += v * dt
	_side = move_toward(_side, _want, dt * minf(v * 0.4, 2.4))
	_pose(dt)


## Metros libres hasta el auto o la persona que tenga adelante.
func _front() -> float:
	var f := global_basis.z
	var r := Vector3(-f.z, 0, f.x)
	var near := INF
	var hits: Array = []
	for l: Array in [world.traffic.list, world.via.traffic.list]:
		for c: Dictionary in l:
			hits.append([c.xf.origin, 1.1, float(c.len) * 0.5])
	for o: Array in world.obstacles():
		if (o[0] as Vector3).distance_squared_to(global_position) > 1.0:
			hits.append(o)
	for h: Array in hits:
		var d: Vector3 = h[0] - global_position
		if absf(d.y) > 3.0:
			continue
		var al := d.dot(f)
		if al < 1.0 or al > 45.0 or absf(d.dot(r)) > 1.0 + float(h[1]) + 0.1:
			continue
		near = minf(near, al - float(h[2]) - NOSE - 1.6)
	return near

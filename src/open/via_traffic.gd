class_name ViaTraffic
extends Traffic
## Transito de la autopista: dos carriles por mano, mas rapido que en la calle. En las puntas los autos pasan al transito de la
## ciudad o del barrio, asi nadie aparece ni desaparece a la vista.

const FAST := 25.0            ## 90 km/h
var lines: Array = []         ## recorridos completos: {pts, len, from, to, k}


func setup(w: Node3D) -> void:
	super(w)
	streets = w.streets
	for id: String in ViaPlan.ARMS:
		if ViaPlan.roads.has(id + "_in"):
			for k in 2:
				_line("", id, k)
				_line(id, "", k)
	enabled = false
	reach = 320.0


## Puntos de un tramo corridos al carril: `side` metros a la derecha del sentido de marcha.
static func _lane(p: PackedVector3Array, side: Callable, from: int, to: int) -> PackedVector3Array:
	var o := PackedVector3Array()
	var s := 1 if to > from else -1
	for i in range(from, to + s, s):
		var f := Expressway._dir(p, i) * float(s)
		o.append(p[i] + Vector3(-f.z, 0, f.x) * float(side.call(i)))
	return o


func _line(from: String, to: String, k: int) -> void:
	var br: PackedVector3Array = ViaPlan.roads.puente.pts
	var on_bridge := func(_i: int) -> float: return 2.7 if k == 0 else 6.4
	var w := from if from != "" else to
	var t: Dictionary = ViaPlan.roads[w + ("_in" if to != "" else "_out")]
	# En el tubo de una mano los carriles van a cada lado del eje; hacia la boca del barrio se juntan en uno
	var in_tube := func(i: int) -> float:
		var h: float = t.half[i]
		return (-1.0 if k == 0 else 1.0) * h * 0.5 * smoothstep(3.0, 4.4, h)
	var tube := _lane(t.pts, in_tube, 0, t.pts.size() - 1)
	var pts := PackedVector3Array()
	var hub := ViaPlan.HUB
	var rr := ViaPlan.RING - (1.9 if k == 0 else -1.9)
	if to != "":
		pts = _lane(br, on_bridge, 2, br.size() - 2)
		_ring(pts, rr, PI, _ang(tube[1] - hub))
		pts.append_array(tube.slice(1))
	else:
		pts = tube.slice(0, tube.size() - 1)
		_ring(pts, rr, _ang(tube[tube.size() - 2] - hub), PI)
		pts.append_array(_lane(br, on_bridge, br.size() - 2, 2))
	var e := ShibGraph._even(_soft(pts))
	e["from"] = from
	e["to"] = to
	e["k"] = k
	lines.append(e)


static func _ang(d: Vector3) -> float: return atan2(d.z, d.x)


## Vuelta por la rotonda, en sentido antihorario visto de arriba (se maneja por la derecha hasta los tubos).
static func _ring(o: PackedVector3Array, r: float, a: float, b: float) -> void:
	var d := fposmod(a - b, TAU)
	var n := maxi(2, int(d * r / 3.0))
	for i in range(1, n):
		var t := a - d * i / n
		o.append(ViaPlan.HUB + Vector3(cos(t), 0, sin(t)) * r)


static func _soft(p: PackedVector3Array) -> PackedVector3Array:
	for k in 2:
		var o := p.duplicate()
		for i in range(1, p.size() - 1):
			o[i] = (p[i - 1] + p[i] * 2.0 + p[i + 1]) * 0.25
		p = o
	return p


func stop() -> void:
	enabled = false
	list.clear()


func target_count() -> int:
	if not enabled:
		return 0
	var h := Life.hour()
	var k := 0.4 if h < 5.5 else 1.0
	return int([6, 10, 14, 18][GraphicsSettings.level] * [0.0, 1.0, 1.5][clampi(int(SaveSystem.setting("traffic")), 0, 2)] * k * density)


func _somewhere(p: Vector3) -> Dictionary:
	var l: Dictionary = lines[_rng.randi() % lines.size()]
	var c := _make(Vector2i.ZERO, Vector2i.ZERO, _rng.randf_range(60.0, l.len - 60.0))
	c["l"] = l
	c.limit = FAST * _rng.randf_range(0.82, 1.1) * (1.1 if l.k == 0 else 0.86) * (0.8 if c.m in ["metro_bus", "titan_truck", "miyako_bus", "hako_kei"] else 1.0)
	c.v = c.limit * 0.8
	return c


func _pose(c: Dictionary, u: float) -> Transform3D: return ShibGraph.along(c.l, u)


func _ahead(c: Dictionary) -> Array:
	var want: float = c.limit
	c.turn = 0.0
	# Frena para la rotonda y para las bocas: mira la curva y la punta que vienen
	var here := ShibGraph.along(c.l, c.u + 4.0).basis.z
	var next := ShibGraph.along(c.l, c.u + 34.0).basis.z
	var bend := here.angle_to(next)
	if bend > 0.12:
		want = minf(want, lerpf(17.0, 7.5, clampf(bend / 1.1, 0.0, 1.0)))
	var left: float = c.l.len - c.u
	if left < 90.0:
		want = minf(want, lerpf(8.0, 18.0, left / 90.0))
	return [want, INF]


## Al llegar a una punta pasa al transito que sigue, si ese lado esta funcionando.
func _advance(c: Dictionary) -> void:
	if c.u < c.l.len - 1.0:
		return
	c["gone"] = true
	if c.l.to == "":
		var t: Traffic = world._own[2] if not world._own.is_empty() else world.traffic
		if t.process_mode != Node.PROCESS_MODE_DISABLED and t.list.size() < 40:
			var d: Dictionary = c.duplicate()
			d.a = ViaPlan.CITY_NODE
			d.b = ViaPlan.CITY_NODE + Vector2i(-1, 0)
			d.n = t._pick_next(d.a, d.b)
			d.u = ViaPlan.CITY.x - Traffic.IN - c.xf.origin.x      # todavia no llego a la bocacalle: arranca antes del cero
			d.limit = Traffic.LIMIT
			d.erase("gone")
			d.erase("l")
			t.list.append(d)
	elif world.in_tokyo() and ShibuyaPlan.cur.id == c.l.to:
		(world.shib.traffic as ShibTraffic).enter(c)


## Entran a la autopista autos que venian por la ciudad o por el barrio.
func take(c: Dictionary, from: String) -> bool:
	if not enabled or list.size() > 24:
		return false
	var l: Array = lines.filter(func(q: Dictionary) -> bool: return q.from == from)
	if l.is_empty():
		return false
	var d: Dictionary = c.duplicate()
	d["l"] = l[_rng.randi() % l.size()]
	d.u = 0.0
	var best := INF
	for i in 14:
		var q := ShibGraph.along(d.l, i * 2.0).origin.distance_squared_to(c.xf.origin)
		if q < best:
			best = q
			d.u = i * 2.0
	if best > 60.0:
		return false
	d.limit = FAST * _rng.randf_range(0.8, 1.05)
	list.append(d)
	return true



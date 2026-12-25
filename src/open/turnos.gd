class_name Turnos
extends Node
## La hora de cerrar y la de abrir: la gente sale del local caminando, el ultimo baja la persiana y los empleados se van a su casa
## (los sigue Crowd). A la mañana llegan a pie hasta su puesto.

const CERCA := 45.0
const PASO := 1.35
const CELDA := 0.3

var world: Node3D
var going: Array = []      ## [{h, id, pts, i, wait, end}] gente dentro de un local, en camino a la puerta o a su puesto
var _abre := {}
var _maps := {}            ## plano transitable por local: id -> {n, m, w, busy}


func setup(w: Node3D) -> void: world = w


func watching(v: Dictionary) -> bool: return world.ready_ok and world.focus().distance_to(v.out) < CERCA and not world.insides.is_flat()
func leaving(id: String) -> bool: return going.any(func(g: Dictionary) -> bool: return g.id == id and g.end.is_empty())


## Cierra: primero los clientes, despues los empleados.
func close(v: Dictionary, it: Interior, list: Array) -> void:
	_abre[v.id] = true
	var n := 0
	for h: Human in list:
		if not is_instance_valid(h) or h.position.y > 0.6:      # los de otro piso ya bajaron
			if is_instance_valid(h):
				h.queue_free()
			continue
		going = going.filter(func(g: Dictionary) -> bool: return g.h != h)
		var pts := way(it, Vector2(h.position.x, h.position.z), Vector2(0, 0.4))
		going.append({"h": h, "id": v.id, "v": v, "pts": pts, "i": 0, "wait": n * 0.9 + (3.0 if h.get_meta("staff", false) else 0.0), "end": []})
		n += 1


## Abre: cada uno entra y va a su puesto; `end` = [posicion, giro, animacion].
func enter(v: Dictionary, it: Interior, h: Human, wait: float) -> void:
	_abre[v.id] = true
	var end := [h.position, h.rotation.y, h.current]
	var pts := way(it, Vector2(h.position.x, h.position.z), Vector2(0, 0.4))
	pts.reverse()
	h.position = Vector3(0, 0, -1.2)
	h.visible = false
	going.append({"h": h, "id": v.id, "v": v, "pts": pts, "i": 0, "wait": wait, "end": end})


func _process(dt: float) -> void:
	for id: String in _abre.keys():      # la puerta se queda abierta mientras pasan
		if world.insides.live.has(id):
			var hay := going.any(func(g: Dictionary) -> bool: return g.id == id and g.wait <= 0.0 and is_instance_valid(g.h) and absf(g.h.position.z) < 2.0)
			if hay != world.insides.live[id].has_meta("pasan"):
				if hay:
					world.insides.live[id].set_meta("pasan", true)
				else:
					world.insides.live[id].remove_meta("pasan")
		if not going.any(func(g: Dictionary) -> bool: return g.id == id):
			_abre.erase(id)
	for g: Dictionary in going.duplicate():
		if not is_instance_valid(g.h):
			going.erase(g)
			continue
		g.wait -= dt
		if g.wait > 0.0:
			continue
		var h: Human = g.h
		h.visible = true
		if g.i < g.pts.size():
			var to: Vector2 = g.pts[g.i] - Vector2(h.position.x, h.position.z)
			if to.length() < PASO * dt + 0.05:
				g.i += 1
				continue
			var d := to.normalized()
			h.rotation.y = lerp_angle(h.rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-dt * 9.0))
			h.position += Vector3(d.x, 0, d.y) * PASO * dt
			h.position.y = move_toward(h.position.y, 0.0, dt)
			h.locomote(PASO)
		elif not g.end.is_empty():
			h.position = g.end[0]
			h.rotation.y = g.end[1]
			h.play(g.end[2])
			going.erase(g)
		else:
			going.erase(g)
			_street(h, g.v)
			if not leaving(g.id):
				world.insides.shut(g.id)


## Ya en la vereda: camino a casa.
func _street(h: Human, v: Dictionary) -> void:
	var at := h.global_position
	h.get_parent().remove_child(h)
	world.crowd.adopt(h, at, v)


# ------------------------------------------------------------ recorrido por adentro

## Puntos (locales) desde `a` hasta la puerta por donde no hay muebles; el ultimo queda afuera.
func way(it: Interior, a: Vector2, door: Vector2) -> Array:
	var m := _map(it)
	var o := _search(m, a, door)
	if o.is_empty():      # detras de un mostrador angosto: se vuelve a buscar con los muebles a su medida justa
		m = m.merged({"busy": m.fino}, true)
		o = _search(m, a, door)
	return _straight(m, o) + [door, Vector2(0, -1.2)]


func _search(m: Dictionary, a: Vector2, door: Vector2) -> Array:
	var n: int = m.n
	var s := _free(m, a)
	var e := _free(m, door)
	var o := []
	if s >= 0 and e >= 0:
		var prev := {e: e}      # desde la puerta hacia adentro: el camino sale ya en orden
		var q := [e]
		var k := 0
		while k < q.size() and not prev.has(s):
			var c: int = q[k]
			k += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var x := c % n + d.x
				var z := c / n + d.y
				if x < 0 or z < 0 or x >= n or z >= int(m.m) or m.busy[z * n + x] or prev.has(z * n + x):
					continue
				prev[z * n + x] = c
				q.append(z * n + x)
		if prev.has(s):
			var c := s
			while c != e:
				o.append(_at(m, c))
				c = prev[c]
			o.append(_at(m, e))
	return o


## Quita los puntos de mas: en linea recta hasta el ultimo que se ve.
func _straight(m: Dictionary, p: Array) -> Array:
	var o := []
	var i := 0
	while i < p.size():
		o.append(p[i])
		var j := mini(i + 14, p.size() - 1)
		while j > i + 1 and not _clear(m, p[i], p[j]):
			j -= 1
		i = maxi(j, i + 1)
	return o


func _clear(m: Dictionary, a: Vector2, b: Vector2) -> bool:
	var s := ceili(a.distance_to(b) / 0.12)
	for i in s:
		if m.busy[_cell(m, a.lerp(b, float(i) / s))]:
			return false
	return true


func _at(m: Dictionary, c: int) -> Vector2: return Vector2((c % int(m.n) + 0.5) * CELDA - m.w * 0.5, (c / int(m.n) + 0.5) * CELDA)


func _cell(m: Dictionary, p: Vector2) -> int:
	return clampi(int(p.y / CELDA), 0, int(m.m) - 1) * int(m.n) + clampi(int((p.x + m.w * 0.5) / CELDA), 0, int(m.n) - 1)


func _free(m: Dictionary, p: Vector2) -> int:
	var c := _cell(m, p)
	var best := -1
	var bd := 9.0
	for z in range(-5, 6):
		for x in range(-5, 6):
			var i := c + z * int(m.n) + x
			if i < 0 or i >= m.busy.size() or m.busy[i]:
				continue
			var d := _at(m, i).distance_squared_to(p)
			if d < bd:
				bd = d
				best = i
	return best


func _map(it: Interior) -> Dictionary:
	if _maps.has(it.id):
		return _maps[it.id]
	var w := float(it.plan.w)
	var n := maxi(1, int(w / CELDA))
	var m := maxi(1, int(float(it.plan.d) / CELDA))
	var b := PackedByteArray()
	b.resize(n * m)
	var fino := b.duplicate()
	for f: Dictionary in it.records:
		var a := Models.furn_box(f.id)
		var y := float(f.y) + a.position.y
		if a.size.y < 0.12 or y > 1.6 or y < -0.5:
			continue
		var r := HomeFurnish.rect(f.id, f.x, f.z, f.rot).grow(0.16)
		for z in range(maxi(0, int(r.position.y / CELDA)), mini(m, int(r.end.y / CELDA) + 1)):
			for x in range(maxi(0, int((r.position.x + w * 0.5) / CELDA)), mini(n, int((r.end.x + w * 0.5) / CELDA) + 1)):
				if r.has_point(Vector2((x + 0.5) * CELDA - w * 0.5, (z + 0.5) * CELDA)):
					b[z * n + x] = 1
					fino[z * n + x] = int(fino[z * n + x] or r.grow(-0.15).has_point(Vector2((x + 0.5) * CELDA - w * 0.5, (z + 0.5) * CELDA)))
	if _maps.size() > 12:
		_maps.clear()
	_maps[it.id] = {"n": n, "m": m, "w": w, "busy": b, "fino": fino}
	return _maps[it.id]

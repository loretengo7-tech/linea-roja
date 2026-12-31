class_name InstanceField
extends Node3D
## Miles de objetos repetidos con un puñado de draw calls. Cada modelo tiene dos MultiMesh: los cercanos, con sombra, y los
## lejanos, sin sombra y con menos detalle. Solo entran las celdas que mira la camara, y el armado se reparte en varios cuadros.
## Cada instancia crece desde el piso al llegar a su distancia (ver grow.gdshaderinc): nada aparece de golpe.

const REACH := [90.0, 150.0, 260.0, 380.0, 480.0, 600.0]      ## alcance en metros segun `radius`
const PARTS := 5                 ## cuadros en los que se reparte una actualizacion
const MARGIN := deg_to_rad(15.0) ## lo que se arma de mas a cada lado de la vista, para poder girar mientras tanto

## Hacia donde esta la luz que da sombra (cero si no hay): lo que queda fuera de cuadro pero tapa el sol tambien se arma
static var sun := Vector3.ZERO

var cell := 50.0
var _items: Dictionary = {}      ## modelo -> {mesh, reach, cells: {Vector2i: PackedFloat32Array}, xf, n, tinted, shadow, near, far}
var _keys: Array = []
var _cells: Array = []           ## celdas elegidas en la ultima vista: [clave, distancia], de cerca a lejos
var _ring: Array = []            ## desplazamientos de celda ordenados por distancia
var _o := Vector3(99999, 0, 0)
var _yaw := 0.0
var _half := 0.0
var _next := 0
var _left := 0
var _dirty := true
var _shade := 60.0
var _far := 0.0


func _init() -> void:
	# Interpolar un MultiMesh mezcla la posicion vieja del objeto i con la nueva de otro: al cambiar de zona todo volaba un instante
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	GraphicsSettings.profile_changed.connect(func() -> void:      # el alcance va escrito en cada instancia
		for e: Dictionary in _items.values():
			e.cells.clear()
		_dirty = true)


func add(id: String, mesh: Mesh, xf: Transform3D, radius := 1, color := Color(0, 0, 0, 0), shadow := true) -> void:
	if not _items.has(id):
		_items[id] = {"mesh": mesh, "reach": float(REACH[radius]), "from": 0.0, "cells": {}, "xf": {}, "n": 0, "shadow": shadow, "tinted": color.a > 0.0, "near": null, "far": null, "lo": INF, "hi": -INF, "size": 0.0}
		_keys.append(id)
		_far = maxf(_far, REACH[radius])
		_ring = []
	var e: Dictionary = _items[id]
	var c := key(xf.origin)
	if not e.xf.has(c):
		e.xf[c] = []
	e.xf[c].append([xf, color] if e.tinted else [xf])
	e.cells.erase(c)
	e.n += 1
	var s := xf.basis.get_scale()
	var bb := mesh.get_aabb()
	e.lo = minf(e.lo, xf.origin.y + bb.position.y * s.y - 1.0)
	e.hi = maxf(e.hi, xf.origin.y + bb.end.y * s.y + 1.0)
	e.size = maxf(e.size, bb.size.length() * maxf(s.x, s.z))
	_dirty = true


## Quita una instancia (un auto estacionado que se llevan).
func drop(id: String, at: Vector3) -> void:
	if _items.has(id):
		var c := key(at)
		var l: Array = _items[id].xf.get(c, [])
		for i in l.size():
			if (l[i][0] as Transform3D).origin.distance_squared_to(at) < 0.04:
				l.remove_at(i)
				_items[id].n -= 1
				_items[id].cells.erase(c)
				_dirty = true
				return


## Saca todo lo que este a menos de `r` y que `ok(modelo)` acepte: [[modelo, lugar, ficha], ...]. Los arboles se van con su version lejana.
func take(at: Vector3, r: float, ok: Callable) -> Array:
	var out: Array = []
	var c := key(at)
	var n := ceili(r / cell)
	for id: String in _keys:
		if not ok.call(id) or _items[id].get("guardado", false):
			continue
		var twin := "lejos_" + id.trim_prefix("arbol_") if id.begins_with("arbol_") else ""
		for dz in range(-n, n + 1):
			for dx in range(-n, n + 1):
				var k := c + Vector2i(dx, dz)
				var l: Array = _items[id].xf.get(k, [])
				for i in range(l.size() - 1, -1, -1):
					var o: Vector3 = l[i][0].origin
					if absf(o.y - at.y) > 5.0 or Vector2(o.x - at.x, o.z - at.z).length() > r:
						continue
					out.append([id, l[i][0], l[i]])
					l.remove_at(i)
					_items[id].n -= 1
					_items[id].cells.erase(k)
					if twin != "" and _items.has(twin):
						var m: Array = _items[twin].xf.get(k, [])
						for j in m.size():
							if m[j][0].origin.distance_squared_to(o) < 0.04:
								out.append([twin, m[j][0], m[j]])
								m.remove_at(j)
								_items[twin].n -= 1
								_items[twin].cells.erase(k)
								break
	if not out.is_empty():
		_dirty = true
	return out


func malla(id: String) -> Mesh: return _items[id].mesh


## Devuelve algo que se saco con `take`.
func give(id: String, e: Array) -> void:
	if _items.has(id):
		var c := key(e[0].origin)
		if not _items[id].xf.has(c):
			_items[id].xf[c] = []
		_items[id].xf[c].append(e)
		_items[id].cells.erase(c)
		_items[id].n += 1
		_dirty = true


## Distancia minima a la que se ve un modelo (la version plana de un arbol empieza donde termina la malla).
func reach_at(id: String, meters: float) -> void:      ## alcance propio, para lo muy chico
	if _items.has(id):
		_items[id].reach = meters


func start_at(id: String, meters: float) -> void:
	if _items.has(id):
		_items[id].from = meters


## Guarda o vuelve a sacar todo lo de un modelo, sin perder sus lugares (la ropa tendida cuando llueve).
func guardar(id: String, si: bool) -> void:
	if _items.has(id) and _items[id].get("guardado", false) != si:
		_items[id]["guardado"] = si
		_dirty = true


## Quita de esas celdas las instancias que `ok(posicion, celda)` rechace.
func keep(cells: Array, ok: Callable) -> void:
	for e: Dictionary in _items.values():
		for c: Vector2i in cells:
			if e.xf.has(c):
				e.xf[c] = e.xf[c].filter(func(q: Array) -> bool: return ok.call(q[0].origin, c))
				e.cells.erase(c)
	_dirty = true


func key(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - CityPlan.X0) / cell), floori((p.z - CityPlan.Z0) / cell))


## Transformaciones de un modelo en la celda del punto (para ocultar una instancia o buscar la mas cercana).
func near(id: String, p: Vector3, r := 1) -> Array:
	var out: Array = []
	if _items.has(id) and not _items[id].get("guardado", false):
		var k := key(p)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				for q: Array in _items[id].xf.get(k + Vector2i(dx, dz), []):
					out.append(q[0])
	return out


## `now` arma todo en el acto y en redondo: al cargar y despues de un traslado.
func update(p: Vector3, now := false) -> void:
	var o := p
	var yaw := 0.0
	var half := PI
	var cam := get_viewport().get_camera_3d() if is_inside_tree() and not now else null
	if cam and cam.global_position.distance_squared_to(p) < 3600.0:
		o = cam.global_position
		var f := -cam.global_basis.z
		if absf(f.y) < 0.78:
			var s := get_viewport().get_visible_rect().size
			yaw = atan2(f.x, f.z)
			half = atan(tan(deg_to_rad(cam.fov) * 0.5) * maxf(s.x / maxf(s.y, 1.0), 1.0)) + MARGIN
	var turned := absf(angle_difference(yaw, _yaw))
	var moved := Vector2(o.x - _o.x, o.z - _o.z).length()
	if _dirty or moved > 9.0 or half < PI and turned > MARGIN * 0.25 or absf(half - _half) > MARGIN * 0.5:
		if moved > 45.0 or half < PI and turned > MARGIN * 2.0 or half >= PI and _half < PI:      # corte de camara o traslado
			now = true
		_o = o
		_yaw = yaw
		_half = half
		_dirty = false
		_choose()
		_left = _keys.size()
	if _left <= 0:
		return
	var n := _left if now else mini(_left, ceili(_keys.size() / float(PARTS)))
	for i in n:
		_fill(_items[_keys[_next % _keys.size()]])
		_next += 1
	_left -= n


func _choose() -> void:
	if _ring.is_empty():
		var r := ceili(_far / cell) + 1
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d := Vector2(dx, dz).length() * cell
				if d < _far + cell:
					_ring.append([Vector2i(dx, dz), d])
		_ring.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	_shade = clampf(GraphicsSettings.profile.shadow_dist, 40.0, 150.0)
	_cells = []
	var k := key(_o)
	var rad := cell * 0.7072
	var dir := Vector2(sin(_yaw), cos(_yaw))
	var ox := _o.x - CityPlan.X0 - (k.x + 0.5) * cell
	var oz := _o.z - CityPlan.Z0 - (k.y + 0.5) * cell
	# Sombra de algo de 9 m: por eso se corre cada celda antes de decidir que no se ve
	var flat := Vector2(sun.x, sun.z)
	var cast := -flat.normalized() * clampf(9.0 * flat.length() / maxf(sun.y, 0.08), 0.0, 45.0) if sun.y > 0.02 else Vector2.ZERO
	for e: Array in _ring:
		var q: Vector2i = e[0]
		var v := Vector2(q.x * cell - ox, q.y * cell - oz)
		var d := v.length()
		if d > rad + 14.0 and _half < PI and absf(dir.angle_to(v)) > _half + asin(minf(rad / d, 1.0)):
			var w := v + cast
			var dw := w.length()
			if cast == Vector2.ZERO or d - rad > _shade or dw > rad and absf(dir.angle_to(w)) > _half + asin(minf(rad / dw, 1.0)):
				continue
		_cells.append([k + q, maxf(d - rad, 0.0)])


func _pack(e: Dictionary, c: Vector2i) -> PackedFloat32Array:
	var l: Array = e.xf[c]
	var stride := 20 if e.tinted else 16
	var buf := PackedFloat32Array()
	buf.resize(l.size() * stride)
	var w: float = _reach(e) + floorf(e.from) * 1000.0
	for i in l.size():
		var t: Transform3D = l[i][0]
		var o := i * stride
		buf[o] = t.basis.x.x; buf[o + 1] = t.basis.y.x; buf[o + 2] = t.basis.z.x; buf[o + 3] = t.origin.x
		buf[o + 4] = t.basis.x.y; buf[o + 5] = t.basis.y.y; buf[o + 6] = t.basis.z.y; buf[o + 7] = t.origin.y
		buf[o + 8] = t.basis.x.z; buf[o + 9] = t.basis.y.z; buf[o + 10] = t.basis.z.z; buf[o + 11] = t.origin.z
		if e.tinted:
			var q: Color = l[i][1]
			buf[o + 12] = q.r; buf[o + 13] = q.g; buf[o + 14] = q.b; buf[o + 15] = q.a
		buf[o + stride - 1] = w
	e.cells[c] = buf
	return buf


## Lo chico se deja de ver antes en los telefonos modestos; lo que marca el horizonte, no.
func _reach(e: Dictionary) -> float:
	return e.reach * (float(GraphicsSettings.profile.get("view", 1.0)) if e.reach < 300.0 and e.from == 0.0 and e.reach > 100.0 else 1.0)


func _fill(e: Dictionary) -> void:
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	var ra := Rect2()
	var rb := Rect2()
	var xf: Dictionary = e.xf
	var ready: Dictionary = e.cells
	var reach := _reach(e)
	var from: float = e.from - cell * 1.5
	for q: Array in _cells:
		var d: float = q[1]
		if d > reach:
			if d > reach + cell * 1.5:
				break
			continue
		var c: Vector2i = q[0]
		if not xf.has(c) or d < from:
			continue
		var buf: PackedFloat32Array = ready[c] if ready.has(c) else _pack(e, c)
		var r := Rect2(CityPlan.X0 + c.x * cell, CityPlan.Z0 + c.y * cell, cell, cell)
		if d < _shade:
			ra = r if a.is_empty() else ra.merge(r)
			a.append_array(buf)
		else:
			rb = r if b.is_empty() else rb.merge(r)
			b.append_array(buf)
	e["view"] = _cells
	_show(e, "near", a, ra)
	_show(e, "far", b, rb)


func _show(e: Dictionary, part: String, buf: PackedFloat32Array, r: Rect2) -> void:
	var node: MultiMeshInstance3D = e[part]
	if buf.is_empty() or e.get("guardado", false):
		if node:
			node.visible = false
		return
	var stride := 20 if e.tinted else 16
	var n := buf.size() / stride
	if node == null:
		node = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = e.tinted
		mm.use_custom_data = true
		mm.mesh = Lod.of(e.mesh)
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e.shadow and part == "near" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part == "far":      # la distancia se mide a la caja del conjunto, que siempre empieza mas cerca que los objetos
			node.lod_bias = 0.4
		e[part] = node
		add_child(node, false)
		node.name = _keys[_next % _keys.size()] + ("" if part == "near" else "_lejos")
	node.visible = true
	var m := node.multimesh
	if m.instance_count < n:
		m.instance_count = maxi(n + 8, m.instance_count * 3 / 2)
	m.visible_instance_count = n
	if DisplayServer.get_name() != "headless":
		buf.resize(m.instance_count * stride)
		m.buffer = buf
		var g: float = e.size
		m.custom_aabb = AABB(Vector3(r.position.x - g, e.lo, r.position.y - g), Vector3(r.size.x + g * 2.0, e.hi - e.lo, r.size.y + g * 2.0))

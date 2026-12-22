class_name CorridorBuilder
extends RefCounted
## Calzada, pianos, banquinas, barreras, tuneles y puentes. Un MeshInstance por tramo de 96 m (culling eficiente).

const ROWS := 24
const CURB := 1.1
const TUNNEL_H := 6.2

var t: TrackData
var tb: TerrainBuilder
var theme: String
var barrier: String
var mats: Dictionary
var solid := PackedVector3Array()   ## triangulos de colision


func _init(track: TrackData, terrain: TerrainBuilder, j: Dictionary, materials: Dictionary) -> void:
	t = track
	tb = terrain
	theme = j.theme
	barrier = j.barrier
	mats = materials


func at(i: int, lat: float, h: float) -> Vector3:
	i = t.wrap_index(i)
	return t.pos[i] + t.right[i] * lat + t.up[i] * h


func fwd(i: int) -> Vector3:
	return (t.pos[t.wrap_index(i + 1)] - t.pos[t.wrap_index(i - 1)]).normalized()


## Tira longitudinal: `cols(i)` devuelve [[lateral, altura, color, u], ...] de izquierda a derecha.
func strip(mb: MeshBuffer, i0: int, i1: int, cols: Callable, flat_up := true, flip := false) -> void:
	var prev := -1
	for i in range(i0, i1 + 1):
		var cs: Array = cols.call(i)
		var w := t.wrap_index(i)
		var first := mb.v.size()
		for k in cs.size():
			var c: Array = cs[k]
			var p := at(i, c[0], c[1]) if c.size() < 5 else (c[4] as Vector3)
			var nr := t.up[w]
			if not flat_up:
				var a: Array = cs[maxi(k - 1, 0)]
				var b: Array = cs[mini(k + 1, cs.size() - 1)]
				var dv: Vector3 = t.right[w] * (b[0] - a[0]) + t.up[w] * (b[1] - a[1])
				nr = dv.cross(fwd(i)).normalized() * (-1.0 if flip else 1.0)
			mb.vert(p, nr, Vector2(c[3], i * TrackData.STEP), c[2], Vector2(t.half_width[w], t.line[w]), t.right[w])
		if prev >= 0:
			for k in cs.size() - 1:
				if flip:
					mb.quad(prev + k + 1, prev + k, first + k, first + k + 1)
				else:
					mb.quad(prev + k, prev + k + 1, first + k + 1, first + k)
		prev = first


func build(parent: Node3D, root: Node) -> void:
	var i := 0
	while i < t.count:
		var e := mini(i + ROWS, t.count)
		_chunk(parent, root, i, e)
		i = e
	_portals(parent, root)


func _chunk(parent: Node3D, root: Node, i0: int, i1: int) -> void:
	var b := {}
	for k in ["road", "curb", "ground", "rail", "concrete", "tunnel", "strip", "boards", "paint", "tyre", "post"]:
		b[k] = MeshBuffer.new()
	strip(b.road, i0, i1, func(i: int) -> Array:
		var w := t.wrap_index(i)
		var hw := t.half_width[w]
		var open := 0.0 if t.kind[w] == 1 else 1.0
		var out := []
		for k in 9:
			var u := (k / 4.0 - 1.0)
			out.append([u * hw, -0.045 * u * u, Color(open, 1, 1), u * hw])
		return out)
	for side: float in [-1.0, 1.0]:
		_edge(b, i0, i1, side)
		_barrier(b, i0, i1, side)
	for i in range(i0, i1):
		if t.kind[i] == 1:
			_tunnel_row(b, i)
		elif t.kind[i] == 2:
			_bridge_row(b, i)
	var mesh := ArrayMesh.new()
	for k: String in b:
		var mb: MeshBuffer = b[k]
		if mb.empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mb.arrays())
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[k])
		mesh.surface_set_name(mesh.get_surface_count() - 1, k)
	var mi := MeshInstance3D.new()
	mi.name = "Corridor_%03d" % (i0 / ROWS)
	mi.mesh = mesh
	for i in range(i0, i1):   # El tunel se ve desde adentro pero tiene que tapar el sol desde afuera
		if t.kind[i] == 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(mi)
	mi.owner = root


func _shoulder(i: int, side: float) -> float:
	return t.shoulder_l[i] if side < 0.0 else t.shoulder_r[i]


## Limite para que el lado interno de una horquilla no se pliegue sobre si mismo.
func _max_lat(i: int, side: float) -> float:
	var k := LayoutBuilder._curv(t.pos, i, 3)
	if k * side > 0.002:
		return 0.86 / absf(k)
	return 1000.0


func _edge(b: Dictionary, i0: int, i1: int, side: float) -> void:
	var racing := barrier == "race"
	var run := func(kind_ok: Callable, buf: MeshBuffer, cols: Callable) -> void:
		var a := i0
		while a < i1:
			while a < i1 and not kind_ok.call(t.wrap_index(a)):
				a += 1
			var e := a
			while e < i1 and kind_ok.call(t.wrap_index(e)):
				e += 1
			if e > a:
				strip(buf, a, e, func(i: int) -> Array:
					var c: Array = cols.call(i)
					if side < 0.0:
						c.reverse()
					return c)
			a = e
	# Pianos en curva (autodromo) o borde pavimentado (ruta)
	run.call(func(_i: int) -> bool: return true, b.curb, func(i: int) -> Array:
		var w := t.wrap_index(i)
		var hw := t.half_width[w]
		var kerb := smoothstep(0.0025, 0.005, absf(t.curvature[w])) if racing else 0.0
		var c := Color(kerb, 0.0 if t.kind[w] == 1 else 1.0, 1)
		return [[side * hw, -0.045, c, 0.0], [side * (hw + CURB * 0.7), -0.045 + 0.065 * kerb, c, 0.7], [side * (hw + CURB), -0.05 - 0.03 * (1.0 - kerb), c, 1.1]])
	# Banquina + talud que se hunde en el terreno
	run.call(func(i: int) -> bool: return t.kind[i] == 0, b.ground, func(i: int) -> Array:
		var w := t.wrap_index(i)
		var hw := t.half_width[w]
		var sw := _shoulder(w, side)
		var lim := _max_lat(w, side)
		var e := hw + sw
		var ds := [hw + CURB, lerpf(hw + CURB, e, 0.5), e, e + 2.6, e + 6.0, e + 10.0, e + 12.0]
		var out := []
		for k in ds.size():
			var d: float = minf(ds[k], maxf(lim, e))
			var h := -0.08 - 0.02 * k
			var p := at(i, side * d, h)
			var rock := 0.0
			if k >= 3:
				var y := tb.height_at(p.x, p.z, w, d)
				p.y = lerpf(p.y, y + 0.12, [0, 0, 0, 0.35, 0.9, 1.0, 1.0][k])
				if theme == "city":
					p.y = maxf(p.y, 0.02)
				rock = clampf((absf(p.y - t.pos[w].y) - 1.5) / 5.0, 0.0, 0.8)
				if k == 6:
					p.y -= 3.0
			var dirt := 0.75 if k < 3 and theme != "raceway" else 0.25
			out.append([side * d, h, Color(rock, dirt, 0.92 if k != 2 else 0.6, 1), 0.0, p])
		return out)
	# Los UV del suelo son coordenadas de mundo
	var g: MeshBuffer = b.ground
	for k in g.v.size():
		g.uv[k] = Vector2(g.v[k].x, g.v[k].z)
	# Colision: piso y muro
	for i in range(i0, i1):
		var w := t.wrap_index(i)
		var j := t.wrap_index(i + 1)
		var e0 := t.half_width[w] + _shoulder(w, side)
		var e1 := t.half_width[j] + _shoulder(j, side)
		var p := [at(w, 0, 0), at(w, side * t.half_width[w], -0.045), at(w, side * (e0 + 0.6), -0.1), at(j, 0, 0), at(j, side * t.half_width[j], -0.045), at(j, side * (e1 + 0.6), -0.1)]
		for q: Array in [[0, 1, 4, 3], [1, 2, 5, 4]]:
			_solid_quad(p[q[0]], p[q[1]], p[q[2]], p[q[3]])
		_solid_quad(at(w, side * e0, -0.5), at(j, side * e1, -0.5), at(j, side * e1, 4.5), at(w, side * e0, 4.5))


func _solid_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	solid.append_array([a, b, c, a, c, d])


func _barrier(b: Dictionary, i0: int, i1: int, side: float) -> void:
	for i in range(i0, i1):
		var j := i + 1
		var w := t.wrap_index(i)
		var wj := t.wrap_index(j)
		if t.kind[w] == 1:
			continue
		var e0 := side * (t.half_width[w] + _shoulder(w, side))
		var e1 := side * (t.half_width[wj] + _shoulder(wj, side))
		var type := barrier
		if t.kind[w] == 2:
			type = "parapet"
		elif type == "posts" and absf(t.curvature[w]) > 0.004:
			type = "rail"
		match type:
			"rail":
				_profile(b.rail, i, j, e0, e1, side, [[0.0, 0.42], [-0.05, 0.47], [0.03, 0.56], [-0.05, 0.65], [0.03, 0.72], [0.0, 0.77]])
				if i % 1 == 0:
					b.rail.box(_frame(i, e0 + side * 0.1, 0.36), Vector3(0.1, 0.84, 0.14), Color(0.75, 0.75, 0.75))
			"wall", "parapet":
				var top := 1.0 if type == "wall" else 0.88
				_profile(b.concrete, i, j, e0, e1, side, [[-0.12, -0.15], [-0.10, 0.10], [0.06, 0.32], [0.12, top], [0.34, top], [0.42, -0.15]])
				if type == "parapet":
					_profile(b.rail, i, j, e0 + side * 0.22, e1 + side * 0.22, side, [[-0.03, 1.12], [-0.05, 1.17], [0.0, 1.22], [0.05, 1.17], [0.03, 1.12]])
					b.rail.box(_frame(i, e0 + side * 0.22, 1.0), Vector3(0.06, 0.3, 0.06))
			"race":
				_profile(b.concrete, i, j, e0, e1, side, [[-0.02, -0.15], [0.0, 1.05], [0.25, 1.05], [0.27, -0.15]])
				var k := absf(t.curvature[w])
				if k > 0.0045 and signf(t.curvature[w]) != side:   # Gomas en el lado externo de las curvas
					for q in 3:
						_tyres(b.tyre, _frame(i, e0 - side * 0.42, 0.0).translated_local(Vector3(0, 0, -q * 1.33)))
				elif i % 3 != 0 or i % 48 > 40:
					pass
				if k < 0.003 and (i / 3) % 4 < 3:
					var row := (i / 3 * 7 + (0 if side > 0.0 else 5)) % 12
					_board(b.boards, i, j, e0 - side * 0.03, e1 - side * 0.03, side, row, (i % 3) / 3.0)
			"posts":
				if i % 6 == 0:
					b.post.box(_frame(i, e0, 0.45), Vector3(0.1, 1.0, 0.1), Color(0.86, 0.86, 0.84))
					b.post.box(_frame(i, e0 - side * 0.055, 0.78), Vector3(0.02, 0.14, 0.09), Color(0.9, 0.12, 0.04))


func _frame(i: int, lat: float, h: float) -> Transform3D:
	var f := fwd(i)
	var r := f.cross(Vector3.UP).normalized()
	return Transform3D(Basis(r, Vector3.UP, -f), at(i, lat, h))


## Extruye un perfil [hacia afuera, altura] entre dos muestras.
func _profile(mb: MeshBuffer, i: int, j: int, e0: float, e1: float, side: float, prof: Array) -> void:
	var s0 := i * TrackData.STEP
	var s1 := j * TrackData.STEP
	var u := 0.0
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var c: Array = prof[k + 1]
		var du := Vector2(c[0] - a[0], c[1] - a[1]).length()
		var p0 := at(i, e0 + side * a[0], a[1])
		var p1 := at(j, e1 + side * a[0], a[1])
		var p2 := at(j, e1 + side * c[0], c[1])
		var p3 := at(i, e0 + side * c[0], c[1])
		var nr := (p1 - p0).cross(p3 - p0).normalized() * side
		var ao := clampf(0.45 + a[1] * 0.8, 0.4, 1.0)
		var ao2 := clampf(0.45 + c[1] * 0.8, 0.4, 1.0)
		var q := mb.vert(p0, nr, Vector2(s0, u), Color(ao, ao, ao))
		mb.vert(p1, nr, Vector2(s1, u), Color(ao, ao, ao))
		mb.vert(p2, nr, Vector2(s1, u + du), Color(ao2, ao2, ao2))
		mb.vert(p3, nr, Vector2(s0, u + du), Color(ao2, ao2, ao2))
		if side > 0.0:
			mb.quad(q, q + 1, q + 2, q + 3)
		else:
			mb.quad(q + 1, q, q + 3, q + 2)
		u += du


func _tyres(mb: MeshBuffer, xf: Transform3D) -> void:
	var sides := 9
	for lv in 3:
		var col := Color(0.03, 0.03, 0.032) if lv != 1 else Color(0.55, 0.03, 0.03)
		var y0 := lv * 0.33
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var d0 := Vector3(cos(a0), 0, -sin(a0))
			var d1 := Vector3(cos(a1), 0, -sin(a1))
			for seg: Array in [[0.32, 0.02, 0.4, 0.1], [0.4, 0.1, 0.4, 0.23], [0.4, 0.23, 0.32, 0.31]]:
				var q := mb.v.size()
				for p: Array in [[d0, seg[0], seg[1]], [d1, seg[0], seg[1]], [d1, seg[2], seg[3]], [d0, seg[2], seg[3]]]:
					mb.vert(xf * (p[0] * p[1] + Vector3(0, y0 + p[2], 0)), (xf.basis * p[0]).normalized(), Vector2.ZERO, col)
				mb.quad(q, q + 1, q + 2, q + 3)


func _board(mb: MeshBuffer, i: int, j: int, e0: float, e1: float, side: float, item: int, part: float) -> void:
	var u0 := (item % 2) * 0.5 + part * 0.5
	var u1 := u0 + 0.5 / 3.0
	var v0 := (item / 2) * 0.125
	var p := [at(i, e0, 0.12), at(j, e1, 0.12), at(j, e1, 1.02), at(i, e0, 1.02)]
	var nr := t.right[t.wrap_index(i)] * -side
	if side > 0.0:   # Se lee de izquierda a derecha avanzando
		var q := mb.vert(p[0], nr, Vector2(u0, v0 + 0.122))
		mb.vert(p[1], nr, Vector2(u1, v0 + 0.122)); mb.vert(p[2], nr, Vector2(u1, v0 + 0.003)); mb.vert(p[3], nr, Vector2(u0, v0 + 0.003))
		mb.quad(q, q + 1, q + 2, q + 3)
	else:
		u0 = (item % 2) * 0.5 + (2.0 / 3.0 - part) * 0.5
		u1 = u0 + 0.5 / 3.0
		var q := mb.vert(p[1], nr, Vector2(u0, v0 + 0.122))
		mb.vert(p[0], nr, Vector2(u1, v0 + 0.122)); mb.vert(p[3], nr, Vector2(u1, v0 + 0.003)); mb.vert(p[2], nr, Vector2(u0, v0 + 0.003))
		mb.quad(q, q + 1, q + 2, q + 3)


func _tunnel_prof(i: int) -> Array:
	var w := t.half_width[t.wrap_index(i)] + 1.05
	return [[-w, -0.3], [-w, 1.2], [-w, 4.1], [-w * 0.78, 5.5], [-w * 0.42, TUNNEL_H - 0.1], [0.0, TUNNEL_H + 0.1], [w * 0.42, TUNNEL_H - 0.1], [w * 0.78, 5.5], [w, 4.1], [w, 1.2], [w, -0.3]]


func _tunnel_row(b: Dictionary, i: int) -> void:
	var p0 := _tunnel_prof(i)
	var p1 := _tunnel_prof(i + 1)
	var mb: MeshBuffer = b.tunnel
	var u := 0.0
	for k in p0.size() - 1:
		var du := Vector2(p0[k + 1][0] - p0[k][0], p0[k + 1][1] - p0[k][1]).length()
		var a := at(i, p0[k][0], p0[k][1])
		var bb := at(i, p0[k + 1][0], p0[k + 1][1])
		var c := at(i + 1, p1[k + 1][0], p1[k + 1][1])
		var d := at(i + 1, p1[k][0], p1[k][1])
		var nr := (d - a).cross(bb - a).normalized()
		var q := mb.vert(a, nr, Vector2(i * 4.0, u), Color(p0[k][1] / 6.0, 0, 0))
		mb.vert(d, nr, Vector2(i * 4.0 + 4.0, u), Color(p0[k][1] / 6.0, 0, 0))
		mb.vert(c, nr, Vector2(i * 4.0 + 4.0, u + du), Color(p0[k + 1][1] / 6.0, 0, 0))
		mb.vert(bb, nr, Vector2(i * 4.0, u + du), Color(p0[k + 1][1] / 6.0, 0, 0))
		mb.quad(q, q + 1, q + 2, q + 3)
		u += du
	if i % 2 == 0:
		for s: float in [-1.0, 1.0]:
			b.strip.box(_frame(i, s * (t.half_width[t.wrap_index(i)] + 1.0) * 0.62, 5.62), Vector3(0.28, 0.12, 2.6), Color.WHITE, true)
	if theme == "city":   # Cubierta exterior visible
		var w := t.half_width[t.wrap_index(i)] + 1.6
		_profile(b.concrete, i, i + 1, 0.0, 0.0, 1.0, [[-w, 0.0], [-w, 7.2], [w, 7.2], [w, 0.0]])


func _bridge_row(b: Dictionary, i: int) -> void:
	var w := t.half_width[t.wrap_index(i)] + 1.5
	for s: float in [-1.0, 1.0]:
		_profile(b.concrete, i, i + 1, s * (w - 0.1), s * (w - 0.1), -s, [[0.0, -0.1], [0.0, -0.9], [1.2, -1.5]])
	_profile(b.concrete, i, i + 1, 0.0, 0.0, -1.0, [[w - 1.3, -1.5], [-w + 1.3, -1.5]])
	if i % 8 == 0:
		var p := at(i, 0, -1.5)
		var y := -0.3 if theme == "city" else tb.natural(p.x, p.z, 0.0) - 1.0
		y = minf(y, p.y - 2.0)
		var h := p.y - y
		b.concrete.box(Transform3D(_frame(i, 0, 0).basis, p + Vector3.DOWN * h * 0.5), Vector3(w * 1.1, h, 1.5), Color(0.8, 0.8, 0.8))
		b.concrete.box(Transform3D(_frame(i, 0, 0).basis, p + Vector3.DOWN * 0.45), Vector3(w * 1.75, 0.9, 1.9), Color(0.7, 0.7, 0.7), true)


## Muro de boca de tunel en cada extremo.
func _portals(parent: Node3D, root: Node) -> void:
	var mb := MeshBuffer.new()
	for i in t.count:
		var p := t.wrap_index(i - 1)
		var enter := t.kind[i] == 1 and t.kind[p] != 1
		var leave := t.kind[i] != 1 and t.kind[p] == 1
		if not (enter or leave):
			continue
		var prof := _tunnel_prof(i)
		var ow := (t.half_width[i] + 2.4) if theme == "city" else 27.0
		var oh := 7.9 if theme == "city" else 15.5
		var outer := []
		for q: Array in prof:   # Proyecta cada punto del arco sobre el rectangulo exterior
			var x: float = q[0]
			var y: float = q[1]
			if y <= 1.3:
				outer.append([signf(x) * ow, y if y < 0.0 else 4.0])
			elif y < 5.0:
				outer.append([signf(x) * ow, oh])
			else:
				outer.append([x * 1.2, oh])
		for face: float in [-1.0, 1.0]:   # Cara visible hacia afuera y su reverso
			var push := (-0.25 if enter else 0.25) * (1.0 if face < 0.0 else 0.0)
			var off := fwd(i) * push
			for k in prof.size() - 1:
				var a := at(i, prof[k][0], prof[k][1]) + off
				var bb := at(i, prof[k + 1][0], prof[k + 1][1]) + off
				var c := at(i, outer[k + 1][0], outer[k + 1][1]) + off
				var d := at(i, outer[k][0], outer[k][1]) + off
				var nr := fwd(i) * (-1.0 if enter else 1.0) * (1.0 if face < 0.0 else -1.0)
				var base := mb.v.size()
				for v: Vector3 in [a, bb, c, d]:
					var lp := v - t.pos[i]
					mb.vert(v, nr, Vector2(lp.dot(t.right[i]), lp.y), Color(0.85, 0.85, 0.85))
				if (bb - a).cross(d - a).dot(nr) > 0.0:
					mb.quad(base, base + 1, base + 2, base + 3)
				else:
					mb.quad(base + 1, base, base + 3, base + 2)
	if mb.empty():
		return
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mb.arrays())
	mesh.surface_set_material(0, mats.concrete)
	var mi := MeshInstance3D.new()
	mi.name = "Portals"
	mi.mesh = mesh
	parent.add_child(mi)
	mi.owner = root


func build_collision(parent: Node3D, root: Node) -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.1
	body.physics_material_override = pm
	parent.add_child(body)
	body.owner = root
	# Por tramos: el arbol de colisiones de cada uno es chico y rapido
	var per := 6 * 6 * ROWS * 2
	var a := 0
	while a < solid.size():
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(solid.slice(a, mini(a + per, solid.size())))
		var c := CollisionShape3D.new()
		c.shape = sh
		body.add_child(c)
		c.owner = root
		a += per

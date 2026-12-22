class_name SceneryBuilder
extends RefCounted
## Vegetacion, rocas, edificios, luminarias, carteles y estructuras del autodromo.

const TREE_CHUNK := 120.0
const GRASS_CHUNK := 40.0
const TREE_NEAR := 95.0

var t: TrackData
var tb: TerrainBuilder
var cb: CorridorBuilder
var theme: String
var mats: Dictionary
var props: Dictionary = {}     ## nombre -> Mesh
var imps: Dictionary = {}      ## nombre -> Mesh impostor
var rng := RandomNumberGenerator.new()
var lamps := PackedVector3Array()
var parent: Node3D
var root: Node


var _keep_out: Array[Vector3] = []   ## centros de boxes y tribunas


func _init(track: TrackData, terrain: TerrainBuilder, corridor: CorridorBuilder, materials: Dictionary, p: Node3D, r: Node) -> void:
	t = track
	tb = terrain
	cb = corridor
	theme = tb.theme
	mats = materials
	parent = p
	root = r
	rng.seed = hash(t.id)
	var scn: Node = (load("res://assets/models/props.glb") as PackedScene).instantiate()
	for n: MeshInstance3D in scn.find_children("*", "MeshInstance3D", true, false):
		var m: ArrayMesh = n.mesh.duplicate()
		for s in m.get_surface_count():
			var mn := m.surface_get_material(s).resource_name.trim_prefix("LR_")
			m.surface_set_material(s, mats[mn])
		props[String(n.name)] = m
	scn.free()
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/trees.json"))
	for k: String in info:
		imps[k] = _impostor(k, info[k].w, info[k].h)


func _impostor(k: String, w: float, h: float) -> Mesh:
	var mb := MeshBuffer.new()
	for d: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for s: float in [1.0, -1.0]:
			var a := d * s * w * 0.5
			var i := mb.v.size()
			for q: Array in [[-1, 0], [1, 0], [1, 1], [-1, 1]]:
				var p: Vector3 = a * q[0] + Vector3.UP * h * q[1]
				mb.vert(p, (p - Vector3(0, h * 0.35, 0)).normalized() + Vector3.UP * 0.4, Vector2((q[0] * s + 1) * 0.5, 1 - q[1]), Color(0.9, 0.9, 0.9))
			mb.quad(i, i + 1, i + 2, i + 3)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mb.arrays())
	m.surface_set_material(0, mats["imp_" + k])
	return m


func build() -> void:
	match theme:
		"coastal":
			_trees([["palm_a", 0.30], ["broad_b", 0.35], ["bush_a", 0.35]], 3400, 0.55)
			_scatter(["rock_a", "rock_b", "rock_c"], 420, 0.6, 3.4, 60.0)
			_tufts("dry_a", 7000)
			_lighthouse()
		"mountain":
			_trees([["pine_a", 0.45], ["pine_b", 0.42], ["bush_a", 0.13]], 9500, 0.25)
			_scatter(["rock_a", "rock_b", "rock_c"], 380, 0.5, 2.8, 50.0)
			_tufts("grass_a", 8000)
		"desert":
			_trees([["bush_a", 1.0]], 1100, 0.6)
			_scatter(["rock_a", "rock_b", "rock_c"], 1100, 0.5, 5.0, 130.0)
			_tufts("dry_a", 7000)
		"raceway":
			_raceway()      # Primero: marca donde no puede haber arboles
			_trees([["broad_a", 0.6], ["broad_b", 0.4]], 3000, 0.1)
			_tufts("grass_a", 5000)
		"city":
			_city()
	if t.lamp_spacing > 0.0:
		_street_lamps()
	if theme != "city":
		_chevrons()
	if theme in ["coastal", "desert", "mountain"]:
		_billboards()
	_start_line()
	if theme == "coastal":
		_water()


func _add_mm(mesh: Mesh, xfs: Array, name: String, begin: float, end: float, shadow: bool, custom: Array = [], group := "") -> void:
	if xfs.is_empty():
		return
	var c := Vector3.ZERO
	for x: Transform3D in xfs:
		c += x.origin
	c /= xfs.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.use_colors = true      # Sin esto COLOR llega en negro al shader; de paso da variacion de tono
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		var x: Transform3D = xfs[i]
		x.origin -= c
		mm.set_instance_transform(i, x)
		var tone := 0.82 + 0.36 * fposmod(sin(x.origin.x * 12.9 + x.origin.z * 78.2) * 4375.8, 1.0)
		mm.set_instance_color(i, Color(tone, tone * lerpf(0.94, 1.04, fposmod(tone * 37.0, 1.0)), tone * 0.96) if custom.is_empty() else Color.WHITE)
		if not custom.is_empty():
			mm.set_instance_custom_data(i, custom[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = name
	mi.multimesh = mm
	mi.position = c
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if group != "":
		mi.add_to_group(group, true)
	parent.add_child(mi, true)
	mi.owner = root


func _key(p: Vector3, size: float) -> Vector2i:
	return Vector2i(floori(p.x / size), floori(p.z / size))


func _trees(kinds: Array, count: int, open: float) -> void:
	var near := {}
	var mask := FastNoiseLite.new()
	mask.seed = 77
	mask.frequency = 1.0 / 90.0
	var placed := 0
	var guard := 0
	while placed < count and guard < count * 12:
		guard += 1
		# La mayoria cerca del trazado: es lo que se ve corriendo
		var i := rng.randi() % t.count
		var far := rng.randf() < 0.42
		var d := rng.randf_range(0.0, 1.0)
		d = lerpf(90.0, 430.0, d) if far else lerpf(5.5, 95.0, d * d)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var p := t.pos[i] + t.right[i] * side * (tb.edge(i) + d)
		if mask.get_noise_2d(p.x, p.z) < -0.35 + open * 0.6 and rng.randf() < 0.85:
			continue
		var rd := tb.road_dist(p.x, p.z)
		var k := int(rd.x)
		if rd.y < tb.edge(k) + (5.0 if t.kind[k] != 2 else 9.0):
			continue
		if _keep_out.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < 27.0):
			continue
		p.y = tb.height_at(p.x, p.z, k, rd.y)
		if theme == "coastal" and p.y < 4.5:
			continue
		var gx := tb.height(p.x + 5.0, p.z) - p.y
		var gz := tb.height(p.x, p.z + 5.0) - p.y
		if Vector2(gx, gz).length() > 5.0:
			continue
		var r := rng.randf()
		var kind: String = kinds[0][0]
		for q: Array in kinds:
			if r < q[1]:
				kind = q[0]
				break
			r -= q[1]
		var s := rng.randf_range(0.72, 1.28)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.12), s)), p - Vector3.UP * 0.25)
		var key := [kind, _key(p, TREE_CHUNK), rd.y > 170.0]
		if not near.has(key):
			near[key] = []
		near[key].append(xf)
		placed += 1
	for key: Array in near:
		var nm := "T_%s_%d_%d" % [key[0], key[1].x, key[1].y]
		if key[2]:
			_add_mm(imps[key[0]], near[key], nm + "_far", 0.0, 0.0, false)
		else:
			_add_mm(props[key[0]], near[key], nm, 0.0, TREE_NEAR, true)
			_add_mm(imps[key[0]], near[key], nm + "_imp", TREE_NEAR, 1100.0, false)


func _scatter(kinds: Array, count: int, smin: float, smax: float, reach: float) -> void:
	var g := {}
	for n in count:
		var i := rng.randi() % t.count
		var u := rng.randf()
		var d := lerpf(3.5, reach, u * u)
		var p := t.pos[i] + t.right[i] * (-1.0 if rng.randf() < 0.5 else 1.0) * (tb.edge(i) + d)
		var rd := tb.road_dist(p.x, p.z)
		var s := lerpf(smin, smax, pow(rng.randf(), 3.0)) * lerpf(0.5, 1.0, clampf(d / 20.0, 0.0, 1.0))
		if rd.y < tb.edge(int(rd.x)) + s + 1.5 or t.kind[int(rd.x)] != 0:
			continue
		p.y = tb.height_at(p.x, p.z, int(rd.x), rd.y) - s * 0.25
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * s)
		var key := [kinds.pick_random() if false else kinds[rng.randi() % kinds.size()], _key(p, TREE_CHUNK)]
		if not g.has(key):
			g[key] = []
		g[key].append(Transform3D(b, p))
	for key: Array in g:
		_add_mm(props[key[0]], g[key], "R_%s_%d_%d" % [key[0], key[1].x, key[1].y], 0.0, 420.0, true)


func _tufts(kind: String, count: int) -> void:
	var g := {}
	for n in count:
		var i := rng.randi() % t.count
		if t.kind[i] != 0:
			continue
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var d := tb.edge(i) + (rng.randf_range(0.3, 9.0) if theme != "raceway" else rng.randf_range(0.6, 14.0))
		if d > cb._max_lat(i, side):
			continue
		var p := t.pos[i] + t.right[i] * side * d + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
		var rd := tb.road_dist(p.x, p.z)
		if rd.y < tb.edge(int(rd.x)) + 0.25:
			continue
		p.y = maxf(tb.height_at(p.x, p.z, int(rd.x), rd.y), lerpf(t.pos[i].y - 0.15, -100.0, smoothstep(2.0, 3.5, rd.y - tb.edge(int(rd.x)))))
		var s := rng.randf_range(0.5, 1.15)
		var key := _key(p, GRASS_CHUNK)
		if not g.has(key):
			g[key] = []
		g[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.2, s, s * 1.2)), p))
	for key: Vector2i in g:
		_add_mm(props[kind], g[key], "G_%d_%d" % [key.x, key.y], 0.0, 62.0, false, [], "grass")


func _mesh_node(mb: MeshBuffer, mat: Material, name: String, end := 0.0, shadow := true) -> MeshInstance3D:
	if mb.empty():
		return null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mb.arrays())
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = m
	mi.visibility_range_end = end
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi, true)
	mi.owner = root
	return mi


# --- Ciudad -----------------------------------------------------------------

func _city() -> void:
	var placed: Array[Dictionary] = []
	var unit := BoxMesh.new()
	unit.material = mats.facade
	for row in 3:
		for side: float in [-1.0, 1.0]:
			var s := 0.0
			while s < t.length:
				var w := rng.randf_range(13.0, 26.0) * (1.0 + row * 0.35)
				var dep := rng.randf_range(13.0, 22.0) * (1.0 + row * 0.3)
				var i := t.wrap_index(int((s + w * 0.5) / TrackData.STEP))
				s += w + rng.randf_range(0.6, 3.0)
				var gap: float = 4.6 + dep * 0.5 + [0.0, 26.0, 66.0][row]
				var lat: float = side * (tb.edge(i) + gap)
				var f := t.forward(i)
				f.y = 0
				f = f.normalized()
				var r := f.cross(Vector3.UP)
				var c: Vector3 = t.pos[i] + r * lat
				c.y = 0
				var h := rng.randf_range(14.0, 46.0) if row == 0 else rng.randf_range(34.0, 118.0)
				_try_building(placed, c, f, w, dep, h, 3.6)
	# Horizonte lejano
	var ctr := Vector3(330, 0, -80)
	for n in 420:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(300.0, 950.0)
		var c := ctr + Vector3(cos(a), 0, sin(a)) * rr
		_try_building(placed, c, Vector3(cos(a), 0, sin(a)), rng.randf_range(22, 48), rng.randf_range(22, 44), rng.randf_range(40, 190) * smoothstep(1200.0, 300.0, rr) + 25.0, 14.0)
	var g := {}
	for b in placed:
		var k := _key(b.c, 150.0)
		if not g.has(k):
			g[k] = [[], []]
		g[k][0].append(Transform3D(Basis(b.r * b.w, Vector3.UP * b.h, -b.f * b.d) if false else Basis(b.f * b.w, Vector3.UP * b.h, b.r * b.d), b.c + Vector3.UP * b.h * 0.5))
		g[k][1].append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	for k: Vector2i in g:
		_add_mm(unit, g[k][0], "City_%d_%d" % [k.x, k.y], 0.0, 0.0, false, g[k][1])
		_occluder(g[k][0], "Occ_%d_%d" % [k.x, k.y])
	_signs(placed)
	_sidewalks()


func _try_building(placed: Array[Dictionary], c: Vector3, f: Vector3, w: float, d: float, h: float, clear: float) -> void:
	var r := f.cross(Vector3.UP).normalized()
	for a: float in [-0.5, 0.0, 0.5]:
		for b: float in [-0.5, 0.0, 0.5]:
			var p := c + f * w * a + r * d * b
			var rd := tb.road_dist(p.x, p.z)
			if rd.y < tb.edge(int(rd.x)) + clear:
				return
	var rad := maxf(w, d) * 0.5
	for q in placed:
		var o: Vector3 = q.c - c
		if absf(o.x) + absf(o.z) > 90.0:
			continue
		# Separacion en los ejes de ambos rectangulos
		var hit := true
		for ax: Vector3 in [f, r, q.f, q.r]:
			var ra := absf(f.dot(ax)) * w * 0.5 + absf(r.dot(ax)) * d * 0.5
			var rb: float = absf(q.f.dot(ax)) * q.w * 0.5 + absf(q.r.dot(ax)) * q.d * 0.5
			if absf(o.dot(ax)) > ra + rb - 0.2:
				hit = false
				break
		if hit:
			return
	placed.append({"c": c, "f": f, "r": r, "w": w, "d": d, "h": h, "rad": rad})


func _occluder(xfs: Array, name: String) -> void:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for x: Transform3D in xfs:
		var o := v.size()
		for y: float in [-0.5, 0.42]:
			for q: Array in [[-0.45, -0.45], [0.45, -0.45], [0.45, 0.45], [-0.45, 0.45]]:
				v.append(x * Vector3(q[0], y, q[1]))
		for k in 4:
			var a := o + k
			var b := o + (k + 1) % 4
			idx.append_array([a, b, b + 4, a, b + 4, a + 4])
		idx.append_array([o + 4, o + 5, o + 6, o + 4, o + 6, o + 7])
	var oc := ArrayOccluder3D.new()
	oc.set_arrays(v, idx)
	var oi := OccluderInstance3D.new()
	oi.name = name
	oi.occluder = oc
	parent.add_child(oi, true)
	oi.owner = root


## Carteles luminosos en las fachadas que dan a la pista.
func _signs(placed: Array[Dictionary]) -> void:
	var g := {}
	for b in placed:
		var rd := tb.road_dist(b.c.x, b.c.z)
		if rd.y > 46.0 or rng.randf() < 0.12:
			continue
		var i := int(rd.x)
		var to: Vector3 = t.pos[i] - b.c
		to.y = 0
		var n: Vector3 = b.r if absf(b.r.dot(to)) > absf(b.f.dot(to)) else b.f
		n *= signf(n.dot(to))
		var half: float = b.d * 0.5 if absf(n.dot(b.r)) > 0.7 else b.w * 0.5
		var span: float = b.w if absf(n.dot(b.r)) > 0.7 else b.d
		var tg := Vector3.UP.cross(n)
		var k := _key(b.c, 150.0)
		if not g.has(k):
			g[k] = MeshBuffer.new()
		var mb: MeshBuffer = g[k]
		var face: Vector3 = b.c + n * half
		for q in rng.randi_range(1, 3):   # Verticales, perpendiculares a la fachada
			var hh := rng.randf_range(4.5, 9.0)
			var ww := hh * 0.24
			var y := rng.randf_range(4.5, maxf(5.0, minf(b.h - hh, 20.0)))
			var p := face + tg * rng.randf_range(-span * 0.42, span * 0.42) + Vector3.UP * y + n * (ww * 0.5 + 0.25)
			var item := rng.randi() % 8
			_sign_quad(mb, p, n, tg, ww, hh, Rect2(item / 8.0, 0, 0.125, 0.5))
			_sign_quad(mb, p, -n, -tg, ww, hh, Rect2(item / 8.0, 0, 0.125, 0.5))
		if rng.randf() < 0.75:   # Horizontales sobre la planta baja
			var ww := minf(span * 0.8, rng.randf_range(6.0, 13.0))
			var it := rng.randi() % 8
			_sign_quad(mb, face + n * 0.22 + Vector3.UP * rng.randf_range(3.8, 5.0), tg, n, ww, ww * 0.25, Rect2((it % 2) * 0.5, 0.5 + (it / 2) * 0.125, 0.5, 0.125))
		if b.h > 40.0 and rng.randf() < 0.6:   # Gigantes en altura
			var ww: float = span * 0.7
			var it := rng.randi() % 8
			_sign_quad(mb, face + n * 0.3 + Vector3.UP * (b.h * rng.randf_range(0.6, 0.85)), tg, n, ww, ww * 0.25, Rect2((it % 2) * 0.5, 0.5 + (it / 2) * 0.125, 0.5, 0.125))
	for k: Vector2i in g:
		_mesh_node(g[k], mats.signs, "Signs_%d_%d" % [k.x, k.y], 420.0, false)


func _sign_quad(mb: MeshBuffer, c: Vector3, x: Vector3, n: Vector3, w: float, h: float, uv: Rect2) -> void:
	if Vector3.UP.cross(n).dot(x) < 0.0:   # Siempre legible desde el lado de la normal
		x = -x
	var a := c - x * w * 0.5 - Vector3.UP * h * 0.5
	var q := mb.vert(a, n, Vector2(uv.position.x, uv.end.y))
	mb.vert(a + x * w, n, uv.end)
	mb.vert(a + x * w + Vector3.UP * h, n, Vector2(uv.end.x, uv.position.y))
	mb.vert(a + Vector3.UP * h, n, uv.position)
	if x.cross(Vector3.UP).dot(n) > 0.0:
		mb.quad(q, q + 1, q + 2, q + 3)
	else:
		mb.quad(q + 1, q, q + 3, q + 2)


func _sidewalks() -> void:
	var i := 0
	while i < t.count:
		var mb := MeshBuffer.new()
		for side: float in [-1.0, 1.0]:
			for k in range(i, mini(i + 24, t.count)):
				if t.kind[k] != 0 or t.kind[t.wrap_index(k + 1)] != 0:
					continue
				var e := t.half_width[k] + 1.3 + 0.42
				var lim := maxf(cb._max_lat(k, side), e)
				cb._profile(mb, k, k + 1, side * e, side * e, side, [[0.0, 0.0], [0.0, 0.18], [minf(5.5, lim - e), 0.18]])
		_mesh_node(mb, mats.sidewalk, "Walk_%d" % (i / 24), 260.0, false)
		i += 24


func _street_lamps() -> void:
	var xfs := []
	var s := t.lamp_spacing * 0.5
	var side := 1.0
	while s < t.length:
		var i := t.wrap_index(int(s / TrackData.STEP))
		if t.kind[i] != 1:
			var lat := side * (t.half_width[i] + 1.75)
			var xf := cb._frame(i, lat, 0.0)
			xf.origin = t.sample(s, lat)
			if side > 0.0:
				xf.basis = xf.basis.rotated(Vector3.UP, PI)
			xfs.append(xf)
			lamps.append(t.sample(s, side * (t.half_width[i] - 0.4)) + Vector3.UP * 8.0)
		side = -side
		s += t.lamp_spacing
	var mb := MeshBuffer.new()   # Brazo hacia +X (hacia la calzada)
	mb.box(Transform3D(Basis(), Vector3(0, 4.0, 0)), Vector3(0.16, 8.0, 0.16), Color(0.25, 0.25, 0.27))
	mb.box(Transform3D(Basis(Vector3.BACK, 0.06), Vector3(1.1, 8.05, 0)), Vector3(2.3, 0.1, 0.12), Color(0.25, 0.25, 0.27))
	var hd := MeshBuffer.new()
	hd.box(Transform3D(Basis(), Vector3(2.1, 8.06, 0)), Vector3(0.8, 0.09, 0.3), Color.WHITE, true)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mb.arrays())
	m.surface_set_material(0, mats.post)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, hd.arrays())
	m.surface_set_material(1, mats.lamp_head)
	var i := 0
	while i < xfs.size():
		_add_mm(m, xfs.slice(i, i + 6), "Lamps_%d" % i, 0.0, 380.0, false)
		i += 6


# --- Ruta y autodromo --------------------------------------------------------

## Paneles de flechas en la parte externa de las curvas cerradas.
func _chevrons() -> void:
	var mb := MeshBuffer.new()
	for i in range(0, t.count, 4):
		var k := t.curvature[i]
		if absf(k) < 0.011 or t.kind[i] == 1:
			continue
		var side := -signf(k)
		var p := cb.at(i, side * (tb.edge(i) + 0.7), 1.25)
		var n := (t.right[i] * -side - t.forward(i) * 0.8)
		n.y = 0
		n = n.normalized()
		var x := Vector3.UP.cross(n)
		var right_turn := k > 0.0
		var uv := Rect2(0.0, 0.75, 0.25, 0.122)
		if not right_turn:
			uv = Rect2(0.25, 0.75, -0.25, 0.122)
		_sign_quad(mb, p, x, n, 1.7, 0.85, uv)
		_sign_quad(mb, p - n * 0.03, -x, -n, 1.7, 0.85, Rect2(0.63, 0.78, 0.01, 0.01))
	_mesh_node(mb, mats.boards, "Chevrons", 0.0, false)


func _billboards() -> void:
	var mb := MeshBuffer.new()
	var st := MeshBuffer.new()
	var s := 180.0
	while s < t.length:
		var i := t.wrap_index(int(s / TrackData.STEP))
		s += rng.randf_range(210.0, 380.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		if t.kind[i] != 0 or absf(t.curvature[i]) > 0.006:
			continue
		var p := cb.at(i, side * (tb.edge(i) + 8.0), 0)
		var rd := tb.road_dist(p.x, p.z)
		if rd.y < tb.edge(int(rd.x)) + 5.0:
			continue
		var y := tb.height_at(p.x, p.z, int(rd.x), rd.y)
		if y < t.pos[i].y - 6.0 or y > t.pos[i].y + 4.0:
			continue
		p.y = y + 4.4
		var n := (-t.forward(i) - t.right[i] * side * 0.35)
		n.y = 0
		n = n.normalized()
		var x := Vector3.UP.cross(n)
		var it := rng.randi() % 12
		_sign_quad(mb, p + n * 0.12, x, n, 9.0, 2.6, Rect2((it % 2) * 0.5, (it / 2) * 0.125 + 0.002, 0.5, 0.121))
		var b := Basis(x, Vector3.UP, n)
		st.box(Transform3D(b, p), Vector3(9.2, 2.8, 0.18), Color(0.4, 0.4, 0.42))
		for q: float in [-3.2, 3.2]:
			st.box(Transform3D(b, p + x * q - Vector3.UP * 3.2 - n * 0.1), Vector3(0.26, 5.0, 0.26), Color(0.35, 0.35, 0.37))
	_mesh_node(mb, mats.boards, "Billboards", 0.0, false)
	_mesh_node(st, mats.post, "BillboardFrames")


## Portico de largada, linea a cuadros y casilleros de la grilla.
func _start_line() -> void:
	var st := MeshBuffer.new()
	var bd := MeshBuffer.new()
	var hw := tb.edge(0) + 0.6
	var f := cb._frame(0, 0, 0)
	for s: float in [-1.0, 1.0]:
		st.box(f.translated_local(Vector3(s * hw, 3.3, 0)), Vector3(0.5, 6.9, 0.5), Color(0.12, 0.12, 0.13))
	st.box(f.translated_local(Vector3(0, 6.6, 0)), Vector3(hw * 2.0, 1.5, 0.7), Color(0.12, 0.12, 0.13), true)
	var o := f.origin + Vector3.UP * 6.6
	for face: float in [1.0, -1.0]:
		var n := f.basis.z * face
		var x := Vector3.UP.cross(n)
		_sign_quad(bd, o + n * 0.37, x, n, 6.0, 1.36, Rect2(0, 0.002, 0.5, 0.121))
		for s: float in [-1.0, 1.0]:
			_sign_quad(bd, o + n * 0.37 + x * s * (3.0 + (hw - 3.0) * 0.5), x, n, hw - 3.2, 1.36, Rect2(0, 0.875, 0.5 * clampf((hw - 3.2) / 6.0, 0.2, 1.0), 0.125))
	_mesh_node(st, mats.post, "Gantry")
	_mesh_node(bd, mats.boards, "GantryBoards", 0.0, false)
	var pt := MeshBuffer.new()
	var w := t.half_width[0] - 0.3
	var n := 14
	for a in n:
		for b in 3:
			var c := Color(0.85, 0.85, 0.83) if (a + b) % 2 == 0 else Color(0.02, 0.02, 0.02)
			var x0 := lerpf(-w, w, float(a) / n)
			var x1 := lerpf(-w, w, float(a + 1) / n)
			_decal(pt, 0.0, x0, x1, b * 0.7 - 1.0, b * 0.7 - 0.3, c)
	for k in 6:
		var s := -RaceGrid.slot_distance(k)
		var lat := RaceGrid.slot_lateral(k, t.half_width[0])
		var c := Color(0.8, 0.8, 0.78)
		_decal(pt, s, lat - 1.25, lat + 1.25, 2.7, 2.85, c)
		_decal(pt, s, lat - 1.25, lat - 1.1, 1.2, 2.7, c)
		_decal(pt, s, lat + 1.1, lat + 1.25, 1.2, 2.7, c)
	_mesh_node(pt, mats.paint, "StartPaint", 220.0, false)


func _decal(mb: MeshBuffer, s: float, x0: float, x1: float, z0: float, z1: float, c: Color) -> void:
	var p := func(ss: float, x: float) -> Vector3: return t.sample(s + ss, x) + Vector3.UP * (0.014 - 0.045 * pow(x / t.half_width[0], 2.0))
	var i := mb.vert(p.call(z0, x0), Vector3.UP, Vector2.ZERO, c)
	mb.vert(p.call(z0, x1), Vector3.UP, Vector2.ZERO, c)
	mb.vert(p.call(z1, x1), Vector3.UP, Vector2.ZERO, c)
	mb.vert(p.call(z1, x0), Vector3.UP, Vector2.ZERO, c)
	mb.quad(i, i + 1, i + 2, i + 3)


func _raceway() -> void:
	# Recta principal: boxes a la derecha, tribunas a la izquierda
	var side := t.pit_side
	var conc := MeshBuffer.new()
	var dark := MeshBuffer.new()
	var glass := MeshBuffer.new()
	var people := []
	var cols := []
	var bd := MeshBuffer.new()
	for k in 9:
		var s := 40.0 + k * 26.0
		var i := int(s / 4.0)
		var f := cb._frame(i, side * (tb.edge(i) + 13.0), 0.0)
		_keep_out.append(f.origin)
		var inn := -side   # hacia la pista en X local
		conc.box(f.translated_local(Vector3(0, 5.2, 0)), Vector3(14, 1.0, 26.0), Color(0.95, 0.95, 0.95), true)
		conc.box(f.translated_local(Vector3(side * 1.0, 2.3, 0)), Vector3(12, 4.8, 26.0), Color(0.8, 0.8, 0.8))
		conc.box(f.translated_local(Vector3(0, 9.6, 0)), Vector3(15, 0.5, 26.0), Color(0.95, 0.95, 0.95), true)
		glass.box(f.translated_local(Vector3(side * 0.6, 7.6, 0)), Vector3(12, 3.8, 26.0))
		for q: float in [-6.4, 6.4]:
			dark.box(f.translated_local(Vector3(inn * 5.04, 1.9, q)), Vector3(0.12, 3.6, 10.6), Color(0.05, 0.05, 0.055))
			dark.box(f.translated_local(Vector3(inn * 7.0, 7.4, q)), Vector3(0.1, 4.2, 0.1), Color(0.3, 0.3, 0.3))
		var n := f.basis.x * inn
		_sign_quad(bd, f * Vector3(inn * 7.06, 5.2, 0), Vector3.UP.cross(n), n, 9.0, 0.92, Rect2((k % 2) * 0.5, (k * 3 % 6) * 0.125 + 0.002, 0.5, 0.121))
	var stands := [[20.0, 11, -side]]
	# Una tribuna en la curva mas cerrada despues de la recta
	var worst := 160
	for i in range(150, 330):
		if absf(t.curvature[i]) > absf(t.curvature[worst]):
			worst = i
	stands.append([(worst - 12) * 4.0, 4, -signf(t.curvature[worst])])
	stands.append([t.length - 260.0, 5, -side])
	for sd: Array in stands:
		for k in int(sd[1]):
			var i := t.wrap_index(int((sd[0] + k * 22.0) / 4.0))
			var ss: float = sd[2]
			var f := cb._frame(i, ss * (tb.edge(i) + 7.0), 0.0)
			var chk := f * Vector3(ss * 14.0, 0, 0)
			var rd := tb.road_dist(chk.x, chk.z)
			if rd.y < tb.edge(int(rd.x)) + 5.0:
				continue
			_keep_out.append(f.origin)
			for r in 12:
				conc.box(f.translated_local(Vector3(ss * r * 0.95, 0.9 + r * 0.55 - 0.6, 0)), Vector3(0.96, 1.6 + r * 0.55, 21.6), Color(0.78, 0.78, 0.8))
				for q in 30:
					if rng.randf() < 0.2:
						continue
					var h := rng.randf_range(0.85, 1.05)
					people.append(f.translated_local(Vector3(ss * r * 0.95 + rng.randf_range(-0.15, 0.15), 1.72 + r * 0.825 + h * 0.32, -10.4 + q * 0.7 + rng.randf_range(-0.1, 0.1))) * Transform3D(Basis().scaled(Vector3(0.46, h * 0.75, 0.34)), Vector3.ZERO))
					cols.append(Color.from_hsv(rng.randf(), rng.randf_range(0.1, 0.75), rng.randf_range(0.25, 0.95)))
			dark.box(f.translated_local(Vector3(ss * 5.5, 14.2, 0)) * Transform3D(Basis(Vector3.BACK, ss * 0.1), Vector3.ZERO), Vector3(15.0, 0.25, 21.8), Color(0.75, 0.75, 0.77), true)
			for q: float in [-10.0, 10.0]:
				dark.box(f.translated_local(Vector3(ss * 11.2, 7.5, q)), Vector3(0.35, 14.0, 0.35), Color(0.3, 0.3, 0.32))
	_mesh_node(conc, mats.concrete, "PitAndStands")
	_mesh_node(dark, mats.post, "StructureDark")
	_mesh_node(glass, mats.glass, "PitGlass")
	_mesh_node(bd, mats.boards, "PitBoards", 0.0, false)
	var person := MeshBuffer.new()   # Torso y cabeza
	person.box(Transform3D(Basis(), Vector3(0, -0.1, 0)), Vector3(1, 0.75, 1), Color(1, 1, 1))
	person.box(Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.46, 0.33, 0.6), Color(0.62, 0.42, 0.32, 0.0))
	var pm := ArrayMesh.new()
	pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, person.arrays())
	pm.surface_set_material(0, mats.crowd)
	var a := 0
	while a < people.size():
		_add_mm(pm, people.slice(a, a + 600), "Crowd_%d" % a, 0.0, 190.0, false, cols.slice(a, a + 600), "crowd")
		a += 600
	# Carteles de distancia de frenada
	var mb := MeshBuffer.new()
	var i := 0
	while i < t.count:
		if absf(t.curvature[i]) > 0.012 and absf(t.curvature[t.wrap_index(i - 30)]) < 0.003:
			for q in 3:
				var j := t.wrap_index(i - [37, 25, 12][q])
				var p := cb.at(j, -signf(t.curvature[i]) * (t.half_width[j] + 3.0), 0.9)
				var n := -t.forward(j)
				_sign_quad(mb, p, Vector3.UP.cross(n), n, 1.0, 1.0, Rect2(0.5 + q * 0.125, 0.875, 0.125, 0.125))
			i += 30
		i += 1
	_mesh_node(mb, mats.boards, "BrakeBoards", 0.0, false)


func _lighthouse() -> void:
	var mb := MeshBuffer.new()
	var z := -1010.0
	var x := tb.coast(z) + 22.0
	var y := tb.height(x, z) - 1.0
	var o := Vector3(x, y, z)
	var seg := 16
	for lv in 6:
		var y0 := lv * 3.6
		var y1 := y0 + 3.6
		var r0 := lerpf(3.0, 1.9, lv / 6.0)
		var r1 := lerpf(3.0, 1.9, (lv + 1) / 6.0)
		var c := Color(0.92, 0.92, 0.9) if lv % 2 == 0 else Color(0.6, 0.05, 0.04)
		for k in seg:
			var a0 := TAU * k / seg
			var a1 := TAU * (k + 1) / seg
			var d0 := Vector3(cos(a0), 0, -sin(a0))
			var d1 := Vector3(cos(a1), 0, -sin(a1))
			var q := mb.vert(o + d0 * r0 + Vector3.UP * y0, d0, Vector2.ZERO, c)
			mb.vert(o + d1 * r0 + Vector3.UP * y0, d1, Vector2.ZERO, c)
			mb.vert(o + d1 * r1 + Vector3.UP * y1, d1, Vector2.ZERO, c)
			mb.vert(o + d0 * r1 + Vector3.UP * y1, d0, Vector2.ZERO, c)
			mb.quad(q, q + 1, q + 2, q + 3)
	mb.box(Transform3D(Basis(), o + Vector3.UP * 21.8), Vector3(5.2, 0.4, 5.2), Color(0.15, 0.15, 0.16), true)
	mb.box(Transform3D(Basis(), o + Vector3.UP * 25.0), Vector3(3.4, 0.7, 3.4), Color(0.6, 0.05, 0.04), true)
	_mesh_node(mb, mats.post, "Lighthouse")
	var l := MeshBuffer.new()
	l.box(Transform3D(Basis(), o + Vector3.UP * 23.3), Vector3(2.4, 2.6, 2.4))
	_mesh_node(l, mats.lamp_head, "LighthouseLamp", 0.0, false)


func _water() -> void:
	var mb := MeshBuffer.new()
	# Malla concentrica: densa cerca de la costa, hasta el horizonte
	var xs := [-6000.0, -2600.0, -1200.0, -700.0, -450.0, -300.0, -200.0, -120.0, -40.0, 60.0, 260.0]
	var zs := [-6000.0, -3200.0, -2000.0, -1500.0]
	for k in 26:
		zs.append(-1300.0 + k * 80.0)
	zs.append_array([1000.0, 1600.0, 3000.0, 6000.0])
	for a in zs.size():
		for b in xs.size():
			mb.vert(Vector3(xs[b], 0, zs[a]), Vector3.UP, Vector2(xs[b], zs[a]), Color(smoothstep(110.0, 0.0, tb.coast(zs[a]) - xs[b]), 0, 0))
	var w := xs.size()
	for a in zs.size() - 1:
		for b in w - 1:
			var q := a * w + b
			mb.idx.append_array([q, q + 1, q + w + 1, q, q + w + 1, q + w])
	var mi := _mesh_node(mb, mats.water, "Water", 0.0, false)
	mi.add_to_group("water", true)

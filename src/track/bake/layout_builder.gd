class_name LayoutBuilder
extends RefCounted
## Puntos de control (layout.json) -> TrackData muestreado cada STEP metros, con peralte y linea de carrera.

const STEP := TrackData.STEP


static func build(j: Dictionary) -> TrackData:
	var ctrl := PackedVector3Array()
	for p: Array in j.points:
		ctrl.append(Vector3(p[0], p[2], p[1]))
	var dense := _catmull(ctrl)
	var pts := _resample(dense)
	pts = _smooth(pts, int(j.smooth))
	pts = _resample(pts)
	var t := TrackData.new()
	t.id = j.id
	t.count = pts.size()
	t.length = t.count * STEP
	t.pos = pts
	t.shoulder_surface = j.surface
	t.lamp_spacing = j.lamp
	var n := t.count
	var hw: float = j.half_width
	var curv := PackedFloat32Array()
	for i in n:
		curv.append(_curv(pts, i, 3))
	curv = _blur(curv, 3)
	for i in n:
		var f := (pts[(i + 1) % n] - pts[i]).normalized()
		var flat_r := f.cross(Vector3.UP).normalized()
		var bank := clampf(curv[i] * 30.0, -1.0, 1.0) * float(j.bank)
		var r := (flat_r - Vector3.UP * bank).normalized()
		t.right.append(r)
		t.up.append(r.cross(f).normalized())
		t.half_width.append(_width(j.points, pts[i]) if j.points[0].size() > 3 else hw)
		t.shoulder_l.append(j.shoulder[0])
		t.shoulder_r.append(j.shoulder[1])
		t.kind.append(0)
	_mark(t, j.tunnels, 1)
	_mark(t, j.bridges, 2)
	for i in n:   # Tuneles y puentes: sin banquina
		if t.kind[i] != 0:
			t.shoulder_l[i] = 1.0
			t.shoulder_r[i] = 1.0
	t.shoulder_l = _blur(t.shoulder_l, 5)
	t.shoulder_r = _blur(t.shoulder_r, 5)
	t.line = _racing_line(t)
	var lp := PackedVector3Array()
	for i in n:
		lp.append(pts[i] + t.right[i] * t.line[i])
	var lc := PackedFloat32Array()
	for i in n:
		lc.append(_curv(lp, i, 3))
	t.curvature = _blur(lc, 2)
	var cps := maxi(8, int(t.length / 260.0))
	for k in cps:
		t.checkpoints.append(t.length * k / cps)
	return t


static func _catmull(c: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := c.size()
	for i in n:
		for k in 60:
			out.append(c[i].cubic_interpolate(c[(i + 1) % n], c[(i - 1 + n) % n], c[(i + 2) % n], k / 60.0))
	return out


static func _resample(p: PackedVector3Array) -> PackedVector3Array:
	var n := p.size()
	var total := 0.0
	for i in n:
		total += p[i].distance_to(p[(i + 1) % n])
	var count := int(round(total / STEP))
	var step := total / count
	var out := PackedVector3Array()
	var acc := 0.0
	var i := 0
	var seg := p[0].distance_to(p[1])
	for k in count:
		var d := k * step
		while acc + seg < d:
			acc += seg
			i += 1
			seg = p[i % n].distance_to(p[(i + 1) % n])
		out.append(p[i % n].lerp(p[(i + 1) % n], (d - acc) / maxf(seg, 0.0001)))
	return out


static func _smooth(p: PackedVector3Array, it: int) -> PackedVector3Array:
	var n := p.size()
	for pass_i in it * 3:
		var q := p.duplicate()
		for i in n:
			var a := p[(i - 1 + n) % n]
			var b := p[(i + 1) % n]
			q[i] = p[i].lerp((a + b) * 0.5, 0.5)
		p = q
	for pass_i in 90:   # La altura se suaviza mas: sin saltos ni crestas bruscas
		var q := p.duplicate()
		for i in n:
			q[i].y = lerpf(p[i].y, (p[(i - 2 + n) % n].y + p[(i + 2) % n].y) * 0.5, 0.5)
		p = q
	return p


static func _curv(p: PackedVector3Array, i: int, k: int) -> float:
	var n := p.size()
	var a := p[(i - k + n) % n]
	var b := p[i]
	var c := p[(i + k) % n]
	var u := Vector2(b.x - a.x, b.z - a.z)
	var v := Vector2(c.x - b.x, c.z - b.z)
	return u.angle_to(v) / ((u.length() + v.length()) * 0.5)


static func _blur(a: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var n := a.size()
	var out := PackedFloat32Array()
	for i in n:
		var s := 0.0
		for k in range(-r, r + 1):
			s += a[(i + k + n) % n]
		out.append(s / (2 * r + 1))
	return out


## Ancho propio de cada punto de control (cuarto valor): el del tramo mas cercano.
static func _width(c: Array, p: Vector3) -> float:
	var best := INF
	var w := 5.0
	for i in c.size():
		var a := Vector2(c[i][0], c[i][1])
		var b := Vector2(c[(i + 1) % c.size()][0], c[(i + 1) % c.size()][1])
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b)
		var d := q.distance_squared_to(Vector2(p.x, p.z))
		if d < best:
			best = d
			w = lerpf(c[i][3], c[(i + 1) % c.size()][3], a.distance_to(q) / maxf(a.distance_to(b), 0.01))
	return w


static func _mark(t: TrackData, spans: Array, kind: int) -> void:
	for sp: Array in spans:
		var a := _nearest2d(t, sp[0])
		var b := _nearest2d(t, sp[1])
		var i := a
		while i != b:
			t.kind[i] = kind
			i = (i + 1) % t.count


static func _nearest2d(t: TrackData, p: Array) -> int:
	var best := 0
	var bd := INF
	for i in t.count:
		var d := Vector2(t.pos[i].x - p[0], t.pos[i].z - p[1]).length_squared()
		if d < bd:
			bd = d
			best = i
	return best


## Relajacion: minimiza la curvatura moviendo cada punto dentro del ancho util.
static func _racing_line(t: TrackData) -> PackedFloat32Array:
	var n := t.count
	var o := PackedFloat32Array()
	o.resize(n)
	var margin := 1.7
	for stride: int in [12, 6, 3, 1]:
		for it in 260:
			for i in n:
				var a := (i - stride + n) % n
				var b := (i + stride) % n
				var pa := t.pos[a] + t.right[a] * o[a]
				var pb := t.pos[b] + t.right[b] * o[b]
				var mid := (pa + pb) * 0.5
				var want := (mid - t.pos[i]).dot(t.right[i])
				var lim := t.half_width[i] - margin
				o[i] = clampf(lerpf(o[i], want, 0.45), -lim, lim)
	return _blur(o, 4)

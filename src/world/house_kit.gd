class_name HouseKit
extends RefCounted
## Casas vecinas (solo exterior): tres de barrio y tres modernas, generadas por codigo. El frente mira a -Z.

static var _m: Dictionary = {}
static var _s: Dictionary = {}


static func mesh(v: int) -> ArrayMesh:
	if not _m.has(v):
		_build(v)
	return _m[v]


static func solids(v: int) -> Array:
	mesh(v)
	return _s[v]


static func _build(v: int) -> void:
	var w := MeshBuffer.new()
	var g := MeshBuffer.new()
	var d := MeshBuffer.new()
	var e := MeshBuffer.new()
	var sol: Array = []
	var box := func(b: MeshBuffer, s: Vector3, p: Vector3, c: Color, solid := false) -> void:
		b.box(Transform3D(Basis.IDENTITY, p), s, c, true)
		if solid:
			sol.append([s, p - Vector3(0, s.y * 0.5, 0)])
	var win := func(p: Vector3, sx: float, sy: float, side := false) -> void:
		var s := Vector3(sx, sy, 0.1) if not side else Vector3(0.1, sy, sx)
		box.call(g, s, p, Color.WHITE)
		var f := Color(0.05, 0.05, 0.055)
		for k in [-1, 1]:
			box.call(d, Vector3(sx + 0.16, 0.08, 0.16) if not side else Vector3(0.16, 0.08, sx + 0.16), p + Vector3(0, k * sy * 0.5, 0), f)
			box.call(d, Vector3(0.08, sy, 0.16) if not side else Vector3(0.16, sy, 0.08), p + (Vector3(k * sx * 0.5, 0, 0) if not side else Vector3(0, 0, k * sx * 0.5)), f)
	if v < 3:
		var wall: Color = [Color(0.62, 0.58, 0.50), Color(0.36, 0.42, 0.46), Color(0.55, 0.40, 0.33)][v]
		box.call(w, Vector3(13, 3.2, 10), Vector3(0, 1.6, -1), wall, true)
		box.call(w, Vector3(6, 2.8, 7), Vector3(-0.5 + 9.0, 1.4, -0.5), wall.darkened(0.12), true)
		if v == 1:
			box.call(w, Vector3(11, 2.9, 8), Vector3(-0.6, 4.65, -0.6), wall.lightened(0.1), true)
		var y := 3.2 if v != 1 else 6.1
		# Techo a dos aguas
		var rw := 7.2 if v != 1 else 6.2
		var rd := 5.9 if v != 1 else 4.9
		var cz := -1.0 if v != 1 else -0.6
		var rc: Color = [Color(0.22, 0.10, 0.08), Color(0.08, 0.09, 0.11), Color(0.13, 0.12, 0.11)][v]
		var a := Vector3(-rw, y, cz + rd); var b := Vector3(rw, y, cz + rd); var c := Vector3(rw, y + 2.6, cz); var f := Vector3(-rw, y + 2.6, cz)
		var a2 := Vector3(rw, y, cz - rd); var b2 := Vector3(-rw, y, cz - rd)
		d.quad_pts(a, b, c, f, Vector2(13, 6), rc)
		d.quad_pts(a2, b2, f, c, Vector2(13, 6), rc)
		d.quad_pts(b, a, Vector3(-rw, y - 0.12, cz + rd - 0.4), Vector3(rw, y - 0.12, cz + rd - 0.4), Vector2.ONE, rc)
		for s in [-1, 1]:   # Timpanos
			var p := Vector3(s * (rw - 0.5), y, cz + rd - 0.6); var q := Vector3(s * (rw - 0.5), y, cz - rd + 0.6); var t := Vector3(s * (rw - 0.5), y + 2.35, cz)
			var i := w.vert(p, Vector3(s, 0, 0), Vector2.ZERO, wall)
			w.vert(q, Vector3(s, 0, 0), Vector2(1, 0), wall)
			w.vert(t, Vector3(s, 0, 0), Vector2(0, 1), wall)
			w.idx.append_array([i, i + 2, i + 1] if s > 0 else [i, i + 1, i + 2])
		box.call(d, Vector3(6.4, 0.25, 7.4), Vector3(8.5, 2.95, -0.5), rc)
		box.call(d, Vector3(4.6, 2.3, 0.1), Vector3(8.5, 1.2, -4.06), Color(0.42, 0.42, 0.41))
		for k in 4:
			box.call(d, Vector3(4.5, 0.03, 0.12), Vector3(8.5, 0.4 + k * 0.55, -4.09), Color(0.2, 0.2, 0.2))
		box.call(d, Vector3(1.05, 2.15, 0.12), Vector3(0, 1.1, -6.04), Color(0.24, 0.10, 0.05))
		box.call(d, Vector3(3.2, 0.16, 1.8), Vector3(0, 2.6, -6.8), rc)
		for s in [-1, 1]:
			box.call(d, Vector3(0.14, 2.5, 0.14), Vector3(1.4 * s, 1.25, -7.5), Color(0.7, 0.7, 0.68))
			win.call(Vector3(4.0 * s, 1.65, -6.04), 2.0, 1.3)
			win.call(Vector3(6.54 * s, 1.65, -2.0), 1.6, 1.2, true)
			if v == 1:
				win.call(Vector3(3.0 * s, 4.8, -4.64), 1.9, 1.3)
		box.call(e, Vector3(0.18, 0.28, 0.12), Vector3(0.9, 2.1, -6.1), Color(1.0, 0.8, 0.5))
	else:
		var white: Color = [Color(0.66, 0.66, 0.65), Color(0.30, 0.31, 0.33), Color(0.60, 0.55, 0.48)][v - 3]
		box.call(w, Vector3(17, 3.3, 12), Vector3(-2, 1.65, 0), white, true)
		box.call(w, Vector3(13, 3.1, 11), Vector3([2.0, -4.0, 0.0][v - 3], 5.15, -1.6), white.darkened(0.15) if v != 4 else Color(0.62, 0.62, 0.60), true)
		box.call(d, Vector3(18, 0.3, 13.4), Vector3(-2, 3.45, -0.3), Color(0.07, 0.07, 0.075))
		box.call(d, Vector3(14, 0.3, 12.4), Vector3([2.0, -4.0, 0.0][v - 3], 6.85, -1.6), Color(0.07, 0.07, 0.075))
		box.call(d, Vector3(3.5, 3.2, 0.2), Vector3(4.2, 1.7, -6.05), Color(0.26, 0.15, 0.08))
		win.call(Vector3(-4.5, 1.7, -6.04), 7.4, 2.7)
		win.call(Vector3([2.0, -4.0, 0.0][v - 3], 5.2, -7.13), 9.5, 2.2)
		win.call(Vector3(-10.54, 1.7, 0), 7.0, 2.5, true)
		box.call(e, Vector3(17.6, 0.06, 0.06), Vector3(-2, 3.28, -6.85), Color(0.3, 0.8, 1.0))
		box.call(e, Vector3(13.6, 0.06, 0.06), Vector3([2.0, -4.0, 0.0][v - 3], 6.68, -7.6), Color(1.0, 0.7, 0.4))
	# Sendero y entrada de autos
	box.call(d, Vector3(1.6, 0.05, 13), Vector3(0, 0.03, -13), Color(0.36, 0.35, 0.34))
	box.call(d, Vector3(5.0, 0.05, 17), Vector3(8.5, 0.03, -12.5), Color(0.24, 0.24, 0.245))
	_m[v] = Models.mesh_from({WorldMaterials.get_role("matte"): w, WorldMaterials.get_role("glassdark"): g, WorldMaterials.get_role("tint"): d, WorldMaterials.get_role("emit"): e})
	_s[v] = sol

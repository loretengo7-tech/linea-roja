class_name StoryProps
extends RefCounted
## Cosas que se buscan en la historia (pinturas, carteles, antenas, faroles, cajas...) y el camino de quien se sigue a pie.

static var _tex: Dictionary = {}


static func make(what: String) -> Node3D:
	var n := Node3D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	match what:
		"hilo":      # un nudo de hilo rojo que flota, con las puntas al viento
			var s := MeshInstance3D.new()
			var im := ImmediateMesh.new()
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in 121:
				var u := i / 120.0
				var a := u * TAU * 4.0
				var r := 0.05 + 0.16 * sin(u * PI)
				var p := Vector3(cos(a) * r, 0.75 + u * 0.85, sin(a) * r)
				im.surface_add_vertex(p)
				im.surface_add_vertex(p + Vector3.UP * 0.035)
			im.surface_end()
			s.mesh = im
			var m := _mat(Color("ff1f2a"), 4.0)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.material_override = m
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(s)
			var t := s.create_tween().set_loops()
			t.tween_property(s, "rotation:y", TAU, 3.2).from(0.0)
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.16, 0.18)
			o.light_energy = 1.4
			o.omni_range = 4.0
			o.position.y = 1.2
			n.add_child(o)
		"luna": n.add_child(_decal("luna", 2.0, 1.6))
		"huella": n.add_child(_decal("huella", 1.1, 0.4))
		"cartel":
			_box(n, Vector3(0.08, 1.7, 0.08), Vector3(-0.42, 0.85, 0), Color("22242a"))
			_box(n, Vector3(0.08, 1.7, 0.08), Vector3(0.42, 0.85, 0), Color("22242a"))
			_box(n, Vector3(0.96, 1.30, 0.05), Vector3(0, 1.20, 0), Color("15161a"))
			for s in [1.0, -1.0]:
				var q := _quad("cartel", Vector2(0.88, 1.22), 1.5)
				q.position = Vector3(0, 1.20, 0.032 * s)
				q.rotation.y = 0.0 if s > 0.0 else PI
				n.add_child(q)
		"antena":
			_box(n, Vector3(0.34, 0.12, 0.34), Vector3(0, 0.06, 0), Color("3a3f48"))
			_tube(n, 0.035, 0.05, 2.3, Vector3(0, 1.2, 0), Color("aab0ba"))
			var h := Node3D.new()
			h.name = "Plato"
			h.position = Vector3(0, 2.25, 0)
			h.rotation = Vector3(0.6, 1.9, 0)
			n.add_child(h)
			_tube(h, 0.50, 0.10, 0.22, Vector3(0, 0, 0.1), Color("d8dce4"), Vector3(PI / 2.0, 0, 0))
			_tube(h, 0.015, 0.015, 0.42, Vector3(0, 0, 0.30), Color("5a606a"), Vector3(PI / 2.0, 0, 0))
			_box(h, Vector3(0.07, 0.07, 0.07), Vector3(0, 0, 0.52), Color("ff3a1a"), 3.0)
		"farol":
			_box(n, Vector3(0.62, 0.22, 0.62), Vector3(0, 0.11, 0), Color("8d8a84"))
			_tube(n, 0.15, 0.20, 0.95, Vector3(0, 0.68, 0), Color("96938c"))
			_box(n, Vector3(0.56, 0.14, 0.56), Vector3(0, 1.20, 0), Color("8d8a84"))
			var l := _box(n, Vector3(0.36, 0.36, 0.36), Vector3(0, 1.45, 0), Color("4a3a24"))
			l.name = "Luz"
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				_box(n, Vector3(0.09, 0.38, 0.09), Vector3(q.x * 0.21, 1.45, q.y * 0.21), Color("8d8a84"))
			_tube(n, 0.10, 0.52, 0.26, Vector3(0, 1.76, 0), Color("827f79"))
			_tube(n, 0.02, 0.09, 0.18, Vector3(0, 1.97, 0), Color("827f79"))
		"caja":
			_box(n, Vector3(0.62, 0.42, 0.46), Vector3(0, 0.21, 0), Color("b08455"))
			_box(n, Vector3(0.63, 0.425, 0.09), Vector3(0, 0.21, 0), Color("d8c08a"))
			var q := _quad("luna", Vector2(0.26, 0.26), 0.5)
			q.position = Vector3(0.0, 0.24, 0.236)
			n.add_child(q)
	return n


## Que se note que ya esta: el farol prende, la antena gira, el resto se va.
static func taken(n: Node3D, what: String) -> void:
	match what:
		"farol":
			var l: MeshInstance3D = n.get_node("Luz")
			l.material_override = _mat(Color("ffb35a"), 5.0)
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.66, 0.32)
			o.light_energy = 2.2
			o.omni_range = 7.0
			o.position.y = 1.5
			n.add_child(o)
		"antena":
			var t := n.create_tween()
			t.tween_property(n.get_node("Plato"), "rotation", Vector3(-0.7, 0.2, 0), 1.2).set_trans(Tween.TRANS_BACK)
		"foto": pass
		_:
			var t := n.create_tween()
			t.tween_interval(0.8)
			t.tween_property(n, "scale", Vector3.ONE * 0.01, 0.5)
			t.tween_callback(func() -> void: n.visible = false)


## Lona sobre un auto: techo, capot y caida hasta el piso.
static func cover(s: Vector3) -> Node3D:
	var b := MeshBuffer.new()
	var w := s.x * 0.5 + 0.10
	var l := s.z * 0.5 + 0.12
	var prof := [[-l, 0.0], [-l + 0.05, 0.52], [-l + 0.9, 0.80], [-0.55, 0.92], [-0.05, s.y + 0.06], [0.95, s.y + 0.05], [1.45, 1.0], [l - 0.1, 0.86], [l, 0.0]]
	var g := Color(0.33, 0.35, 0.33)
	var rows: Array = []
	for e: Array in prof:
		var r: Array = []
		for k in 9:
			var u := k / 8.0 * 2.0 - 1.0
			var drop := pow(absf(u), 5.0)
			var fold := 0.035 * sin(float(e[0]) * 9.0 + k * 2.1) * drop
			r.append(Vector3((w + fold) * signf(u) * pow(absf(u), 0.62), lerpf(float(e[1]), 0.02, drop), float(e[0]) + 0.03 * sin(k * 3.7)))
		rows.append(r)
	for i in rows.size() - 1:
		for k in 8:
			var c := g * (0.86 + 0.14 * absf(sin(i * 1.7 + k * 0.9)))
			c.a = 1.0
			b.quad_pts(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector2(1, 1), c)
	var m := MeshInstance3D.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	m.mesh = am
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = 0.95
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mt
	return m


# ---------------------------------------------------------------- piezas

static func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


static func _box(p: Node3D, s: Vector3, at_: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	n.mesh = b
	n.material_override = _mat(c, glow)
	n.position = at_
	p.add_child(n)
	return n


static func _tube(p: Node3D, top: float, low: float, h: float, at_: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	var n := MeshInstance3D.new()
	var b := CylinderMesh.new()
	b.top_radius = top
	b.bottom_radius = low
	b.height = h
	b.radial_segments = 14
	n.mesh = b
	n.material_override = _mat(c)
	n.position = at_
	n.rotation = rot
	p.add_child(n)


static func _quad(what: String, s: Vector2, glow: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = s
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(what)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = glow
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _decal(what: String, s: float, glow: float) -> MeshInstance3D:
	var n := _quad(what, Vector2(s, s), glow)
	n.rotation.x = -PI / 2.0
	n.position.y = 0.03
	(n.material_override as StandardMaterial3D).render_priority = 1
	return n


## Dibujos hechos por cuentas: la luna roja, la huella y el cartel en clave.
static func texture(what: String) -> Texture2D:
	if _tex.has(what):
		return _tex[what]
	var k := 192
	var im := Image.create(k, k, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 36
	var dots: Array = []
	for i in 9:
		dots.append([Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)), rng.randf_range(0.07, 0.2)])
	for y in k:
		for x in k:
			var p := Vector2((x + 0.5) / k * 2.0 - 1.0, (y + 0.5) / k * 2.0 - 1.0)
			var c := Color(0, 0, 0, 0)
			match what:
				"luna":
					var r := p.length()
					var rough := 0.02 * sin(atan2(p.y, p.x) * 17.0) + 0.012 * sin(atan2(p.y, p.x) * 41.0)
					if r < 0.78 + rough:
						var v := 1.0
						for d: Array in dots:
							v -= 0.30 * smoothstep(d[1], d[1] * 0.6, p.distance_to(d[0]))
						c = Color(0.86 * v, 0.07 * v, 0.05 * v, 0.95)
					elif r > 0.86 + rough and r < 0.91 + rough:
						c = Color(0.86, 0.07, 0.05, 0.9)
				"huella":
					var h := p.distance_to(Vector2(0, 0.25)) < 0.34
					for e: Vector2 in [Vector2(-0.5, -0.1), Vector2(-0.2, -0.42), Vector2(0.2, -0.42), Vector2(0.5, -0.1)]:
						h = h or p.distance_to(e) < 0.17
					if h:
						c = Color(0.95, 0.80, 0.55, 0.9)
				"cartel":
					c = Color(0.05, 0.05, 0.06, 1.0)
					if p.distance_to(Vector2(0, -0.36)) < 0.42:
						c = Color(0.80, 0.06, 0.05, 1.0)
					var row := int((p.y - 0.28) / 0.17)
					if p.y > 0.28 and row < 4 and absf(p.x) < 0.8:      # puntos y rayas
						var cell := int((p.x + 0.8) / 0.16)
						var u := fposmod(p.x + 0.8, 0.16) / 0.16
						var w := fposmod(p.y - 0.28, 0.17) / 0.17
						var dash := (cell * 7 + row * 5) % 3 != 0
						if absf(w - 0.5) < 0.22 and absf(u - 0.5) < (0.42 if dash else 0.16):
							c = Color(0.95, 0.90, 0.82, 1.0)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	_tex[what] = ImageTexture.create_from_image(im)
	return _tex[what]


# ---------------------------------------------------------------- a pie

## Camino por las veredas del barrio entre dos puntos (el mas corto en pasos).
static func walk(g: ShibGraph, a: Vector3, b: Vector3) -> PackedVector3Array:
	var from := g.nearest_ped(a)
	var to := g.nearest_ped(b)
	var dist := {from: 0.0}
	var prev := {}
	var q: Array = [[0.0, from]]
	while not q.is_empty():
		var bi := 0
		for i in q.size():
			if q[i][0] < q[bi][0]:
				bi = i
		var e: Array = q.pop_at(bi)
		var n: int = e[1]
		if n == to:
			break
		if e[0] > dist[n]:
			continue
		var w: PackedInt32Array = g.ways[n]
		for k in range(0, w.size(), 2):
			var d: float = dist[n] + g.ped[n].distance_to(g.ped[w[k]])
			if d < dist.get(w[k], INF):
				dist[w[k]] = d
				prev[w[k]] = n
				q.append([d, w[k]])
	var o := PackedVector3Array()
	if not dist.has(to):
		return o
	var n := to
	while true:
		o.append(g.spot(n))
		if n == from:
			break
		n = prev[n]
	o.reverse()
	return o


static func at(p: PackedVector3Array, u: float) -> Vector3:
	var l := 0.0
	for i in p.size() - 1:
		var d := p[i].distance_to(p[i + 1])
		if l + d >= u:
			return p[i].lerp(p[i + 1], clampf((u - l) / maxf(d, 0.01), 0.0, 1.0))
		l += d
	return p[p.size() - 1] if not p.is_empty() else Vector3.ZERO

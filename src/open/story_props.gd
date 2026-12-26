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
		"luz":      # un recuerdo de Akari: una luz tibia que late y suelta chispas
			for e: Array in [[0.10, 6.0, 1.0], [0.24, 1.2, 0.28]]:
				var s := MeshInstance3D.new()
				var q := SphereMesh.new()
				q.radius = e[0]
				q.height = float(e[0]) * 2.0
				q.radial_segments = 16
				q.rings = 8
				s.mesh = q
				var m := _mat(Color(1.0, 0.78, 0.42, e[2]), e[1])
				if e[2] < 1.0:
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				s.material_override = m
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				s.position.y = 1.15
				n.add_child(s)
				var t := s.create_tween().set_loops()
				t.tween_property(s, "scale", Vector3.ONE * 1.25, 0.9).set_trans(Tween.TRANS_SINE)
				t.tween_property(s, "scale", Vector3.ONE * 0.9, 0.9).set_trans(Tween.TRANS_SINE)
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.74, 0.42)
			o.light_energy = 2.0
			o.omni_range = 6.0
			o.position.y = 1.2
			n.add_child(o)
			var c := motas(10, 0.5)
			c.position.y = 1.15
			n.add_child(c)
		"papel":      # carta, boleto o foto: una hoja que flota
			var q := _hoja(Vector2(0.24, 0.32), Color("fbf4e2"))
			q.position.y = 1.05
			n.add_child(q)
			_brilla(n, q)
		"boleto":
			var q := _hoja(Vector2(0.26, 0.13), Color("e9a0a8"))
			q.position.y = 1.0
			n.add_child(q)
			_brilla(n, q)
		"cinta":
			var q := _hoja(Vector2(0.09, 0.5), Color("e0263a"))
			q.position.y = 1.1
			n.add_child(q)
			_brilla(n, q)
		"grulla": n.add_child(_grulla(Color("f7d9df")))
		"flor":
			for i in 5:
				var q := _hoja(Vector2(0.13, 0.13), Color("ff9fb8"))
				q.position = Vector3(sin(i * TAU / 5.0) * 0.09, 1.0 + cos(i * TAU / 5.0) * 0.09, 0)
				q.rotation.z = -i * TAU / 5.0
				n.add_child(q)
			_tube(n, 0.04, 0.04, 0.03, Vector3(0, 1.0, 0), Color("ffd86a"), Vector3(PI / 2.0, 0, 0))
			_brilla(n, n.get_child(0))
		"luna": n.add_child(_decal("luna", 2.0, 1.6))
		"huella": n.add_child(_decal("huella", 1.1, 0.4))
		"zorro": n.add_child(zorro_hielo())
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


## Destello al aparecer o irse.
static func chispas() -> CPUParticles3D:
	var c := motas(46, 0.25)
	c.one_shot = true
	c.explosiveness = 0.85
	c.emitting = false
	c.lifetime = 1.6
	c.initial_velocity_min = 0.4
	c.initial_velocity_max = 1.7
	c.gravity = Vector3(0, 0.55, 0)
	return c


## Lucecitas tibias flotando.
static func motas(k := 26, r := 2.6) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = k
	c.lifetime = 4.0
	c.preprocess = 2.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = r
	c.direction = Vector3.UP
	c.spread = 70.0
	c.initial_velocity_min = 0.05
	c.initial_velocity_max = 0.22
	c.gravity = Vector3(0, 0.06, 0)
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.055)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.80, 0.46)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 32
	g.height = 32
	m.albedo_texture = g
	q.material = m
	c.mesh = q
	var cr := Gradient.new()
	cr.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	cr.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	c.color_ramp = cr
	return c


static func _hoja(s: Vector2, c: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = s
	n.mesh = q
	var m := _mat(c, 0.35)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	return n


## Flota, gira y tiene un brillo para verse de lejos.
static func _brilla(n: Node3D, q: Node3D) -> void:
	var t := q.create_tween().set_loops()
	t.tween_property(q, "rotation:y", TAU, 5.0).from(0.0)
	var c := motas(8, 0.4)
	c.position.y = 1.0
	n.add_child(c)


static func _grulla(c: Color) -> Node3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := {"c": Vector3(0, 0, 0), "a": Vector3(0, 0.03, 0.09), "b": Vector3(0, 0.03, -0.09), "l": Vector3(0.20, 0.13, 0), "r": Vector3(-0.20, 0.13, 0), "h": Vector3(0, 0.15, 0.17), "k": Vector3(0, 0.09, 0.22), "t": Vector3(0, 0.17, -0.19)}
	for f: String in ["cal", "clb", "car", "crb", "cah", "ahk", "cbt"]:
		var v := [p[f[0]], p[f[1]], p[f[2]]]
		im.surface_set_normal(((v[1] - v[0]) as Vector3).cross(v[2] - v[0]).normalized())
		for q: Vector3 in v:
			im.surface_add_vertex(q)
	im.surface_end()
	var n := MeshInstance3D.new()
	n.mesh = im
	var m := _mat(c, 0.35)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	n.position.y = 1.05
	var o := Node3D.new()
	o.add_child(n)
	_brilla(o, n)
	return o


static var _chochin: ArrayMesh


## Farol de papel japones: varillas, tapas de laca negra y el alambre de donde se agarra (origen = la mano; cuelga hacia abajo).
static func chochin() -> ArrayMesh:
	if _chochin:
		return _chochin
	var papel := SurfaceTool.new()
	var laca := SurfaceTool.new()
	papel.begin(Mesh.PRIMITIVE_TRIANGLES)
	laca.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil: Array = []      # [y, radio, color]
	const N := 18
	for i in N + 1:
		var u := float(i) / N
		var r := 0.058 + 0.052 * sqrt(maxf(0.0, 1.0 - pow(absf(u * 2.0 - 1.0), 2.6)))
		var vara := i % 2 == 0
		var luz := 0.62 + 0.38 * sin(PI * clampf(u * 0.92 + 0.04, 0.0, 1.0))      # la vela ilumina mas el medio
		var c := Color(1.0, 0.80, 0.50).lerp(Color(0.90, 0.42, 0.16), 1.0 - luz)
		perfil.append([-0.135 - u * 0.27, r + (0.0035 if vara else 0.0), c.darkened(0.34) if vara else c])
	_torno(papel, perfil)
	var negro := Color(0.07, 0.05, 0.06)
	var oro := Color(0.72, 0.50, 0.20)
	_torno(laca, [[-0.108, 0.0, negro], [-0.108, 0.046, negro], [-0.113, 0.064, oro], [-0.119, 0.064, negro], [-0.138, 0.062, negro], [-0.138, 0.0, negro]])
	_torno(laca, [[-0.402, 0.0, negro], [-0.402, 0.062, negro], [-0.421, 0.064, negro], [-0.426, 0.064, oro], [-0.432, 0.046, negro], [-0.432, 0.0, negro]])
	for i in 8:      # el alambre
		var a := PI * i / 8.0
		var b := PI * (i + 1) / 8.0
		_vara(laca, Vector3(cos(a) * 0.055, -0.112 + sin(a) * 0.112, 0), Vector3(cos(b) * 0.055, -0.112 + sin(b) * 0.112, 0), 0.0035, negro)
	_vara(laca, Vector3(0, -0.432, 0), Vector3(0, -0.475, 0), 0.004, Color(0.75, 0.10, 0.10))
	_torno(laca, [[-0.470, 0.0, Color(0.75, 0.10, 0.10)], [-0.476, 0.010, Color(0.80, 0.12, 0.12)], [-0.530, 0.015, Color(0.55, 0.05, 0.07)], [-0.530, 0.0, Color(0.4, 0.04, 0.05)]])
	var mp := StandardMaterial3D.new()
	mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mp.vertex_color_use_as_albedo = true
	mp.vertex_color_is_srgb = true
	mp.albedo_color = Color(1.25, 1.2, 1.12)
	papel.set_material(mp)
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	ml.vertex_color_is_srgb = true
	ml.roughness = 0.35
	laca.generate_normals()
	laca.set_material(ml)
	_chochin = papel.commit()
	laca.commit(_chochin)
	return _chochin


static func _torno(st: SurfaceTool, perfil: Array, lados := 16) -> void:
	for i in perfil.size() - 1:
		for k in lados:
			var q: Array = []
			for e: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a := TAU * float(e[1]) / lados
				var f: Array = perfil[e[0]]
				q.append([Vector3(cos(a) * f[1], f[0], sin(a) * f[1]), f[2]])
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(q[j][1])
				st.add_vertex(q[j][0])


static func _vara(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized() * r
	var z := d.cross(x).normalized() * r
	var e := [x + z, -x + z, -x - z, x - z]
	for k in 4:
		var p: Vector3 = e[k]
		var q: Vector3 = e[(k + 1) % 4]
		for v: Vector3 in [a + p, b + q, a + q, a + p, b + p, b + q]:
			st.set_color(c)
			st.add_vertex(v)


## Lo que un personaje lleva en la mano dentro de una escena.
static func mesh(que: String) -> Mesh:
	match que:
		"farol":
			return chochin()
		"luz":
			var s := SphereMesh.new()
			s.radius = 0.055
			s.height = 0.11
			s.radial_segments = 14
			s.rings = 7
			s.material = _mat(Color(1.0, 0.80, 0.45), 6.0)
			return s
	var b := BoxMesh.new()      # papel, foto, boleto
	b.size = Vector3(0.10, 0.002, 0.14) if que != "plato" else Vector3(0.18, 0.02, 0.18)
	b.material = _mat(Color("fbf4e2") if que != "boleto" else Color("e9a0a8"), 0.2)
	return b


static func agarre(que: String) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.05))


# ---------------------------------------------------------------- piezas

## Hielo: celeste claro, brillante en los bordes y un poco transparente.
static func hielo() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.70, 0.88, 1.0, 0.86)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.roughness = 0.08
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 1.0
	m.rim_tint = 0.2
	m.emission_enabled = true
	m.emission = Color(0.35, 0.62, 0.95)
	m.emission_energy_multiplier = 0.32
	return m


## Zorro sentado, tallado en hielo, sobre su bloque. Mira hacia +X, o hacia -X si `izq`.
static func zorro_hielo(izq := false) -> Node3D:
	var n := Node3D.new()
	var h := hielo()
	var z: Node3D = (load("res://assets/models/zorro_hielo.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in z.find_children("*", "MeshInstance3D", true, false):
		m.material_override = h
	z.scale = Vector3(1.5 if izq else -1.5, 1.5, 1.5)      # el modelo tuerce la cabeza: espejado, los dos miran al publico
	z.rotation.y = PI / 2.0 if izq else -PI / 2.0
	z.position.y = 0.42
	n.add_child(z)
	var b := _box(n, Vector3(1.05, 0.5, 0.75), Vector3(0, 0.25, 0), Color.WHITE)
	b.material_override = h
	_box(n, Vector3(1.35, 0.09, 1.0), Vector3(0, 0.045, 0), Color(0.93, 0.96, 1.0))
	return n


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
	var w := g.ward
	var na: int = g._snap(a)[0]
	var nb: int = g._snap(b)[0]
	var o := PackedVector3Array()
	var m := g.astar.get_point_path(na, nb)
	for i in m.size():      # siempre contra el mismo cordon, sin cortar las esquinas
		var d := ((m[mini(i + 1, m.size() - 1)] - m[maxi(i - 1, 0)]) * Vector3(1, 0, 1)).normalized()
		var st: Dictionary = w.streets[w.nearest_street(m[i])[0]]
		var q := m[i] + Vector3(-d.z, 0, d.x) * maxf(minf(float(st.w), 9.0) * 0.5 - 0.9, 0.0)
		q.y = w.height(q.x, q.z) + 0.05
		if o.is_empty() or o[-1].distance_to(q) > 1.5:
			o.append(q)
	return o


static func at(p: PackedVector3Array, u: float) -> Vector3:
	var l := 0.0
	for i in p.size() - 1:
		var d := p[i].distance_to(p[i + 1])
		if l + d >= u:
			return p[i].lerp(p[i + 1], clampf((u - l) / maxf(d, 0.01), 0.0, 1.0))
		l += d
	return p[p.size() - 1] if not p.is_empty() else Vector3.ZERO

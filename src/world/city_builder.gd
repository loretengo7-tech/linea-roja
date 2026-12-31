class_name CityBuilder
extends Node3D
## Parte permanente de la ciudad: suelo, volumenes de todos los edificios (instanciados), carteles, hologramas y colisiones.
## El detalle a nivel de calle vive en CitySectors y los interiores en Interiors.

const WALK_Y := 0.14
const ACCENTS := [Color(1.0, 0.12, 0.6), Color(0.05, 0.75, 1.0), Color(1.0, 0.36, 0.08), Color(0.5, 0.25, 1.0), Color(0.1, 1.0, 0.65), Color(1.0, 0.75, 0.2)]

var facade_mat: ShaderMaterial
var facade_far: ShaderMaterial      ## la misma sin interiores ni detalle fino, para las torres a mas de una cuadra
var ground_mat: ShaderMaterial
var walk_mat: ShaderMaterial
var body: StaticBody3D
var building_bodies: Dictionary = {}      ## id de edificio -> StaticBody3D
var _fronts: MultiMesh
var _front_idx: Dictionary = {}           ## local -> [indice, transform]
var _cube: ArrayMesh


func build() -> void:
	CityPlan.ensure()
	_materials()
	_cube = _unit_cube()
	body = StaticBody3D.new()
	body.name = "Suelo"
	add_child(body)
	_ground()
	_buildings()
	_shells()
	_signs()
	_holograms()
	_skyline()
	CityGlow.build()
	apply_quality()
	GraphicsSettings.profile_changed.connect(apply_quality)


func _exit_tree() -> void:
	GraphicsSettings.use_depth("ssr", false)
	RenderingServer.global_shader_parameter_set("city_k", 0.0)
	RenderingServer.global_shader_parameter_set("sky_at", Vector4.ZERO)


var _wet := false
## El trazado de reflejos lee la profundidad y eso obliga a apagar el suavizado: solo vale la pena con el piso mojado.
func wet(w: float) -> void:
	var on := w > 0.10 if not _wet else w > 0.04
	if on != _wet:
		_wet = on
		apply_quality()


func apply_quality() -> void:
	_seen_at = Vector3.INF
	GraphicsSettings.shade(facade_mat, "res://shaders/city_facade.gdshader" if GraphicsSettings.look > 1 else "res://shaders/city_facade_lite.gdshader")
	var ssr: bool = GraphicsSettings.profile.ssr > 0 and _wet
	var s := "res://shaders/city_ground%s.gdshader" % ("_ssr" if ssr else "_lite" if GraphicsSettings.look < 2 else "")
	for m: ShaderMaterial in [ground_mat, walk_mat]:
		GraphicsSettings.shade(m, s)
		if ssr:
			m.set_shader_parameter("steps", GraphicsSettings.profile.ssr)
	GraphicsSettings.use_depth("ssr", ssr)


func _materials() -> void:
	facade_mat = ShaderMaterial.new()
	facade_mat.shader = load("res://shaders/city_facade.gdshader")
	facade_mat.set_shader_parameter("concrete_tex", load("res://assets/textures/concrete_albedo.png"))
	facade_mat.set_shader_parameter("greeble_tex", load("res://assets/textures/greeble.png"))
	facade_mat.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	facade_mat.set_shader_parameter("shop_tex", load("res://assets/textures/vidrieras.webp"))
	facade_mat.set_shader_parameter("ads_tex", load("res://assets/textures/ads.png"))
	facade_far = facade_mat.duplicate()
	facade_far.shader = load("res://shaders/city_facade_far.gdshader")
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://shaders/city_ground.gdshader")
	for k: Array in [["albedo_tex", "asphalt_albedo"], ["nh_tex", "asphalt_nh"], ["noise_tex", "noise"], ["grass_tex", "grass_albedo"]]:
		ground_mat.set_shader_parameter(k[0], load("res://assets/textures/%s.png" % k[1]))
	walk_mat = ground_mat.duplicate()
	walk_mat.set_shader_parameter("walk", true)


static func _unit_cube() -> ArrayMesh:
	var b := MeshBuffer.new()
	b.box(Transform3D.IDENTITY, Vector3.ONE, Color.WHITE, true)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	return am


func _ground() -> void:
	# Calzada: una sola malla subdividida, dibujada por formula
	var g := MeshBuffer.new()
	var x0 := CityPlan.X0 - 14.0
	var z0 := CityPlan.Z0 - 14.0
	var nx := 12
	var nz := 8
	var sx := (1400.0 + 28.0) / nx
	var sz := (914.0 + 14.0) / nz
	for j in nz:
		for i in nx:
			var a := Vector3(x0 + i * sx, 0, z0 + j * sz)
			g.quad_pts(a + Vector3(0, 0, sz), a + Vector3(sx, 0, sz), a + Vector3(sx, 0, 0), a)
	_mesh(g, ground_mat, "Calzada")
	Models.box_shape(body, Vector3(1428, 4, 928), Transform3D(Basis.IDENTITY, Vector3(0, -2, z0 + 464)))
	# Veredas y manzanas
	var w := MeshBuffer.new()
	for b: Vector2i in CityPlan.blocks:
		var bl: Dictionary = CityPlan.blocks[b]
		if bl.kind == "airport":
			continue
		var kind := 0.0
		match bl.kind:
			"park", "villas", "houses", "school": kind = 1.0
			"towers": kind = 0.0
			"plaza": kind = 3.0
			"gas", "workshop", "dealer_new", "dealer_lux", "used_cars", "hospital": kind = 1.0      # el playon va aparte; alrededor, jardin
			_: kind = 2.0
		var c: Vector3 = bl.center
		var s := Vector3(82, WALK_Y, 82)
		if b == Vector2i(3, 4):
			c.z += 50
			s.z = 182
		elif b == Vector2i(3, 5):
			continue
		if Lots.drives(b).is_empty():
			_slab(w, c, s, kind)
		else:
			Lots.build(w, body, b, kind)
	# Vereda perimetral y rambla
	_slab(w, Vector3(-711.5, 0, -50), Vector3(5, WALK_Y, 882), 0)
	_slab(w, Vector3(711.5, 0, 54.5), Vector3(5, WALK_Y, 471), 0)      # cortada: por ahi sale la autopista
	_slab(w, Vector3(711.5, 0, 350.5), Vector3(5, WALK_Y, 81), 0)
	for r: Vector2 in [Vector2(-714, -409), Vector2(-391, 191), Vector2(209, 312)]:
		_slab(w, Vector3((r.x + r.y) * 0.5, 0, -511.5), Vector3(r.y - r.x, WALK_Y, 5), 0)
	_slab(w, Vector3(0, 0, 414.5), Vector3(1428, WALK_Y, 11), 3)
	# Aeropuerto: losa unica
	_slab(w, Vector3(513, 0, -362), Vector3(402, 0.05, 300), 2)
	Lots.bus_bays(w)
	_mesh(w, walk_mat, "Veredas")


func _slab(b: MeshBuffer, c: Vector3, s: Vector3, kind: float) -> void:
	b.box(Transform3D(Basis.IDENTITY, Vector3(c.x, s.y * 0.5, c.z)), s, Color(kind / 16.0, 0, 0))
	Models.box_shape(body, Vector3(s.x, 1.0, s.z), Transform3D(Basis.IDENTITY, Vector3(c.x, s.y - 0.5, c.z)))


func _mesh(b: MeshBuffer, m: Material, n: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh_from({m: b})
	mi.name = n
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func seed_of(bd: Dictionary) -> Color:
	return Color(bd.seed, 0, bd.seed2, bd.hue)


static func accent_of(bd: Dictionary) -> Color:
	var l := CityGlow.led_of(bd)
	return CityGlow.pack(l[0], l[2], l[4])


func _buildings() -> void:
	var groups: Dictionary = {}
	var fronts: Array = []
	var fcol: Array = []
	var fcus: Array = []
	var rojas: Array = []
	for bd: Dictionary in CityPlan.buildings:
		if bd.h < 60.0: continue
		var top: Dictionary = bd.tiers.back()
		for k in 4: rojas.append(Vector3(top.c.x + (top.s.x * 0.5 - 0.6) * (1 if k % 2 else -1), bd.h + 0.7, top.c.z + (top.s.z * 0.5 - 0.6) * (1 if k / 2 else -1)))
	var bz := Balizas.nodo(rojas)
	if bz: add_child(bz)
	for bd: Dictionary in CityPlan.buildings:
		var key := Vector2i(bd.block.x / 2, bd.block.y / 2)
		if not groups.has(key):
			groups[key] = [[], [], []]
		var g: Array = groups[key]
		var sb := StaticBody3D.new()
		add_child(sb)
		building_bodies[bd.id] = sb
		for t: Dictionary in bd.tiers:
			if t.style == 6:
				for r: Rect2 in _cells(bd):
					var c := Vector3(r.get_center().x, t.c.y, r.get_center().y)
					var s := Vector3(r.size.x, t.s.y, r.size.y)
					_volume(g, bd, c, s, 6)
					Models.box_shape(sb, s, Transform3D(Basis.IDENTITY, c))
				# Tapa sobre los huecos de los locales
				for v: Dictionary in bd.slots.values():
					var o := CityPlan.side_dir(v.side)
					var s := Vector3(v.w, 1.05, v.d) if v.side % 2 == 0 else Vector3(v.d, 1.05, v.w)
					_volume(g, bd, v.center + Vector3(0, 5.075, 0), s, 6)
					Models.box_shape(sb, s, Transform3D(Basis.IDENTITY, v.center + Vector3(0, 5.075, 0)))
					var fs := Vector3(v.w, 4.55, 0.3) if v.side % 2 == 0 else Vector3(0.3, 4.55, v.w)
					_front_idx[v.id] = [fronts.size(), Transform3D(Basis.from_scale(fs), v.front - o * 0.15 + Vector3(0, 2.275, 0))]
					fronts.append(_front_idx[v.id][1])
					fcol.append(accent_of(bd))
					fcus.append(Color(bd.seed, 6 / 8.0, bd.seed2, bd.hue))
			else:
				_volume(g, bd, t.c, t.s, t.style)
				Models.box_shape(sb, t.s, Transform3D(Basis.IDENTITY, t.c))
	for v: Dictionary in CityPlan.venues.values():
		if v.building < 0 and not v.has("zone"):
			var o := CityPlan.side_dir(v.side)
			var fs := Vector3(v.w, v.h, 0.3) if v.side % 2 == 0 else Vector3(0.3, v.h, v.w)
			_front_idx[v.id] = [fronts.size(), Transform3D(Basis.from_scale(fs), v.front - o * 0.15 + Vector3(0, v.h * 0.5 + 0.1, 0))]
			fronts.append(_front_idx[v.id][1])
			fcol.append(CityGlow.pack(ACCENTS[hash(v.id) % 6], CityGlow.Led.PLAIN, 0))
			fcus.append(Color(0.3, 6 / 8.0, 0.6, 0.4))
	for key: Vector2i in groups:
		var n := Models.multi(_cube, groups[key][0], groups[key][1], groups[key][2])
		n.material_override = facade_mat
		n.name = "Torres_%d_%d" % [key.x, key.y]
		_towers[key] = n
		add_child(n)
	var f := Models.multi(_cube, fronts, fcol, fcus)
	f.material_override = facade_mat
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fronts = f.multimesh
	add_child(f)
	_front_shapes()


func _volume(g: Array, bd: Dictionary, c: Vector3, s: Vector3, style: int) -> void:
	g[0].append(Transform3D(Basis.from_scale(s), c))
	g[1].append(accent_of(bd))
	g[2].append(Color(bd.seed, style / 8.0, bd.seed2, bd.hue))


## Planta baja menos los huecos de los locales, en rectangulos.
func _cells(bd: Dictionary) -> Array:
	var full := Rect2(bd.c.x - bd.w * 0.5, bd.c.z - bd.d * 0.5, bd.w, bd.d)
	var list: Array = [full]
	for v: Dictionary in bd.slots.values():
		var h := Rect2(v.center.x - (v.w if v.side % 2 == 0 else v.d) * 0.5, v.center.z - (v.d if v.side % 2 == 0 else v.w) * 0.5, v.w if v.side % 2 == 0 else v.d, v.d if v.side % 2 == 0 else v.w)
		var next: Array = []
		for r: Rect2 in list:
			if not r.intersects(h):
				next.append(r)
				continue
			var i := r.intersection(h)
			for q: Rect2 in [Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y), Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y), Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y), Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y)]:
				if q.size.x > 0.05 and q.size.y > 0.05:
					next.append(q)
		list = next
	return list


## Muestra u oculta el frente simulado de un local (se oculta cuando su interior real esta armado). Mientras se ve, frena.
var _front_body: Dictionary = {}
func _front_shapes() -> void:
	var sb := StaticBody3D.new()
	sb.name = "Frentes"
	add_child(sb)
	for id: String in _front_idx:
		var xf: Transform3D = _front_idx[id][1]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = xf.basis.get_scale()
		cs.shape = box
		cs.position = xf.origin
		sb.add_child(cs)
		_front_body[id] = cs


## Cada grupo de manzanas usa la fachada que corresponde a su distancia.
var _seen_at := Vector3.INF
func sight(eye: Vector3) -> void:
	if eye.distance_squared_to(_seen_at) < 25.0:
		return
	_seen_at = eye
	var near: float = [40.0, 90.0, 130.0, 200.0][GraphicsSettings.level]
	for k: Vector2i in _towers:
		var n: GeometryInstance3D = _towers[k]
		if n == _cut:
			continue
		var b := n.get_aabb()
		var d := (eye.clamp(b.position, b.end) - eye).length()
		var far := n.material_override == facade_far
		if far != (d > near + (0.0 if far else 12.0)):
			n.material_override = facade_mat if far else facade_far


## El volumen macizo de una torre deja pasar mientras se esta en uno de sus departamentos.
func tower_solid(b: int, on: bool) -> void:
	var sb: Variant = building_bodies.get(b)
	if is_instance_valid(sb):
		(sb as StaticBody3D).collision_layer = 1 if on else 0


func set_front(id: String, on: bool) -> void:
	if _front_idx.has(id):
		var e: Array = _front_idx[id]
		(_front_body[id] as CollisionShape3D).set_deferred("disabled", not on)
		_fronts.set_instance_transform(e[0], e[1] if on else Transform3D(Basis.from_scale(Vector3(0.001, 0.001, 0.001)), e[1].origin - Vector3.UP * 50.0))


## De noche los que cierran bajan la persiana (estilo 7 de la fachada).
func on_hour() -> void:
	var h := Life.hour() if Life.active else 21.0
	for id: String in _front_idx:
		var v: Dictionary = CityPlan.venues[id]
		var k := (6.0 if v.type == "lobby" or CityPlan.open_now(v, h) else 7.0) / 8.0
		var c := _fronts.get_instance_custom_data(_front_idx[id][0])
		if not is_equal_approx(c.g, k):
			c.g = k
			_fronts.set_instance_custom_data(_front_idx[id][0], c)


## Recorta la fachada de una torre a la altura de un departamento, para que desde su balcon se vea el interior. -1 la cierra.
var _towers: Dictionary = {}
var _cut: GeometryInstance3D
func open_facade(b: int, xf := Transform3D.IDENTITY, lo := Vector3.ZERO, hi := Vector3.ZERO) -> void:
	if is_instance_valid(_cut):
		_cut.material_override = facade_mat
	_cut = null
	_seen_at = Vector3.INF
	if b < 0 or b >= CityPlan.buildings.size():
		return
	var bk: Vector2i = CityPlan.buildings[b].block
	_cut = _towers.get(Vector2i(bk.x / 2, bk.y / 2))
	if _cut:
		var m := facade_mat.duplicate() as ShaderMaterial
		m.shader = load("res://shaders/city_facade_cut.gdshader")
		m.set_shader_parameter("cut_inv", Projection(xf.affine_inverse()))
		m.set_shader_parameter("cut_lo", lo)
		m.set_shader_parameter("cut_hi", hi)
		_cut.material_override = m


## Cascaras de los edificios de manzana propia (hospital, concesionarios, talleres, estaciones, aeropuerto) y galpones.
func _shells() -> void:
	var xf: Array = []
	var col: Array = []
	var cus: Array = []
	var sb := StaticBody3D.new()
	add_child(sb)
	var put := func(c: Vector3, s: Vector3, style: int, acc: int, sd: float, solid := true) -> void:
		xf.append(Transform3D(Basis.from_scale(s), c))
		col.append(CityGlow.pack(ACCENTS[acc % 6], CityGlow.Led.CROWN if s.y > 8.0 else CityGlow.Led.PLAIN, (acc + 1) % 8))
		cus.append(Color(sd, style / 8.0, fposmod(sd * 7.3, 1.0), fposmod(sd * 3.1, 1.0)))
		if solid:
			Models.box_shape(sb, s, Transform3D(Basis.IDENTITY, c))
	for v: Dictionary in CityPlan.venues.values():
		if v.building >= 0 or v.has("zone"):
			continue
		var c: Vector3 = v.center
		var sw: float = v.w if v.side % 2 == 0 else v.d
		var sd: float = v.d if v.side % 2 == 0 else v.w
		var o := CityPlan.side_dir(v.side)
		var h: float = v.h + 0.2
		var st: int = {"hospital": 5, "dealer_lux": 3, "airport": 5}.get(v.type, 2)
		var ac := hash(v.id) % 6
		put.call(c - o * (v.d * 0.5 + 0.2) + Vector3(0, h * 0.5, 0), Vector3(sw + 0.8, h, 0.4) if v.side % 2 == 0 else Vector3(0.4, h, sd + 0.8), st, ac, 0.31)
		var lat := Vector3(-o.z, 0, o.x)
		for k in [-1, 1]:
			put.call(c + lat * k * (v.w * 0.5 + 0.2) + Vector3(0, h * 0.5, 0), Vector3(0.4, h, sd) if v.side % 2 == 0 else Vector3(sw, h, 0.4), st, ac, 0.31)
		var top: float = {"hospital": 36.0, "airport": 4.0, "dealer_lux": 3.0, "school": 5.6}.get(v.type, 0.9)
		put.call(c + Vector3(0, h + top * 0.5, 0) + o * (0.6 if top < 5.0 else 0.0), Vector3(sw + (0.8 if v.type == "school" else 1.6), top, sd + (0.8 if v.type == "school" else 1.6)), 4 if v.type == "school" else st if top > 5.0 else 3, 1 if v.type == "school" else ac, 0.62)
		if v.type == "hospital":
			put.call(c + Vector3(-9, 48, -2), Vector3(22, 16, 18), 5, ac, 0.44)
	# Galpones, deposito y escuela
	for b: Vector2i in CityPlan.SPECIAL:
		var kind: String = CityPlan.SPECIAL[b]
		var c := CityPlan.center(b)
		var rng := CityPlan._rng(b.x, b.y, 9)
		if kind in ["warehouse", "port"]:
			for q in 2:
				var hh := rng.randf_range(9, 15)
				put.call(c + Vector3(-19 + q * 38, hh * 0.5 + 0.1, rng.randf_range(-14, -6)), Vector3(30, hh, 36), 2, q + b.x, rng.randf())
			for q in 3:
				put.call(c + Vector3(-26 + q * 22, 9, -28), Vector3(5, 24 + q * 6, 5), 2, q, rng.randf())
		elif kind == "school":
			for q: Array in [[Vector3(-18.4, 5.2, -15.9), Vector3(19.4, 10.2, 18)], [Vector3(22.4, 5.2, -15.9), Vector3(11.6, 10.2, 18)], [Vector3(4, 5.2, -22.1), Vector3(25.4, 10.2, 5.6)]]:
				put.call(c + q[0], q[1], 4, 1, 0.7)      # la planta baja del medio es el instituto de verdad
			put.call(c + Vector3(-21, 5.2, 4), Vector3(14, 10.2, 22), 4, 1, 0.7)
	# Torre de control
	put.call(Vector3(400, 18, -240), Vector3(8, 36, 8), 5, 1, 0.5)
	put.call(Vector3(400, 38.5, -240), Vector3(13, 5, 13), 0, 1, 0.5)
	for q in 3:
		put.call(Vector3(480 + q * 62, 9, -240), Vector3(52, 18, 34), 2, q, 0.2 + q * 0.2)
	var n := Models.multi(_cube, xf, col, cus)
	n.material_override = facade_mat
	add_child(n)


func _signs() -> void:
	var quad := MeshBuffer.new()
	var i := quad.vert(Vector3(-0.5, -0.5, 0), Vector3.BACK, Vector2(0, 1))
	quad.vert(Vector3(0.5, -0.5, 0), Vector3.BACK, Vector2(1, 1))
	quad.vert(Vector3(0.5, 0.5, 0), Vector3.BACK, Vector2(1, 0))
	quad.vert(Vector3(-0.5, 0.5, 0), Vector3.BACK, Vector2(0, 0))
	quad.quad(i, i + 1, i + 2, i + 3)
	var qm := ArrayMesh.new()
	qm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, quad.arrays())
	var neon := ShaderMaterial.new()
	neon.shader = load("res://shaders/neon.gdshader")
	var ads := neon.duplicate()
	neon.set_shader_parameter("atlas", load("res://assets/textures/neon_signs.png"))
	ads.set_shader_parameter("atlas", load("res://assets/textures/ads.png"))
	var g: Dictionary = {}
	var add := func(kind: String, c: Vector3, yaw: float, s: Vector2, cut: Color, par: Color) -> void:
		var key := "%s_%d_%d" % [kind, int((c.x + 700) / 280.0), int((c.z + 500) / 300.0)]
		if not g.has(key):
			g[key] = [[], [], [], kind]
		g[key][0].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(s.x, s.y, 1)), c))
		g[key][1].append(par)
		g[key][2].append(cut)
	var fronts: Array = CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return not v.has("zone")).map(func(v: Dictionary) -> Array: return [v.front * Vector3(1, 0, 1), v.w])
	for bd: Dictionary in CityPlan.buildings:
		var rng := RandomNumberGenerator.new()
		rng.seed = 991 + bd.id * 31
		var dens: float = {"N": 1.0, "C": 0.75, "D": 0.6, "R": 0.3, "H": 0.35}.get(bd.district, 0.2)
		for s: int in bd.streets:
			var o := CityPlan.side_dir(s)
			var lat := Vector3(-o.z, 0, o.x)
			var along: float = bd.w if s % 2 == 0 else bd.d
			var deep: float = bd.d if s % 2 == 0 else bd.w
			var face: Vector3 = bd.c + o * deep * 0.5
			var yaw := CityPlan.side_yaw(s) + PI
			# Banderas verticales perpendiculares a la fachada
			for k in int(along / 11.0):
				if rng.randf() < dens * 0.75:
					var hh := rng.randf_range(5.0, 9.5)
					var u := rng.randi() % 32
					add.call("n", face + lat * (-along * 0.5 + 4.0 + k * 11.0 + rng.randf() * 4.0) + o * (hh * 0.125 + 0.35) + Vector3(0, 6.6 + hh * 0.5 + rng.randf() * 7.0, 0), yaw + PI * 0.5, Vector2(hh * 0.25, hh), Color((u % 16) / 16.0, 0.5 + (u / 16) * 0.25, 1 / 16.0, 0.25), Color(0, rng.randf(), 0, 1.0 if rng.randf() < 0.15 else 0.0))
				if rng.randf() < dens * 0.5:
					var u := rng.randi() % 32
					var spot := face + lat * (-along * 0.5 + 5.5 + k * 11.0)
					if fronts.any(func(q: Array) -> bool: return q[0].distance_to(spot) < q[1] * 0.5 + 2.6):
						continue      # ahi va el rotulo del local
					add.call("n", face + lat * (-along * 0.5 + 5.5 + k * 11.0) + o * 0.12 + Vector3(0, 4.95, 0), yaw, Vector2(4.6, 1.15), Color((u % 4) / 4.0, (u / 4) / 16.0, 0.25, 1 / 16.0), Color(0, rng.randf(), 0, 1.0 if rng.randf() < 0.1 else 0.0))
			# Pantallas gigantes sobre el basamento
			if along > 26.0 and rng.randf() < dens * 0.75 and bd.h > 40.0:
				var sz := rng.randf_range(11.0, 19.0)
				var u := rng.randi() % 8
				var t: Dictionary = bd.tiers[1]
				var td: float = t.s.z if s % 2 == 0 else t.s.x
				add.call("a", t.c * Vector3(1, 0, 1) + o * (td * 0.5 + 0.55) + lat * rng.randf_range(-0.2, 0.2) * along + Vector3(0, 11.0 + sz * 0.5 + rng.randf() * 12.0, 0), yaw, Vector2(sz, sz), Color((u % 4) / 4.0, (u / 4) / 2.0, 0.25, 0.5), Color(1, rng.randf(), 0, 0.3 if rng.randf() < 0.2 else 0.0))
	for key: String in g:
		var e: Array = g[key]
		var n := Models.multi(qm, e[0], e[1], e[2])
		n.material_override = neon if e[3] == "n" else ads
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	# Rotulos de los locales con su nombre real
	var boards: Array = []
	for v: Dictionary in CityPlan.venues.values():
		if v.type == "lobby" or v.has("zone"):
			continue
		var tint := (ACCENTS[hash(v.id) % 6] as Color).lerp(Color.WHITE, 0.45)
		var at: Vector3 = v.front + CityPlan.side_dir(v.side) * 0.2 + Vector3(0, minf(v.h, 4.4) + 0.80, 0)
		if v.building < 0:
			at += CityPlan.side_dir(v.side) * 1.5 + Vector3(0, v.h - 4.0, 0)
		var wide := sign_pair(self, SIGNS.get(v.name, v.name), String(v.name).to_upper(), at, v.yaw + PI, v.w - 1.4, 0.95, tint * 2.0, Color(1.5, 1.45, 1.38), 120.0)
		boards.append(Transform3D(Basis(Vector3.UP, v.yaw + PI) * Basis.from_scale(Vector3(wide + 0.9, 1.56, 0.10)), at - CityPlan.side_dir(v.side) * 0.07 - Vector3(0, 0.04, 0)))
	var bm := StandardMaterial3D.new()      # tablero oscuro detras de cada rotulo
	bm.albedo_color = Color(0.018, 0.018, 0.024)
	bm.roughness = 0.35
	var bn := Models.multi(_cube, boards)
	bn.material_override = bm
	bn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bn)


static var SIGNS: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/signs.json"))
static var _jp: Font
## Rotulo en japones con la traduccion chica abajo. `wide` es el ancho disponible y `high` el alto del texto grande, en metros. Devuelve el ancho ocupado.
static func sign_pair(to: Node, jp: String, es: String, at: Vector3, yaw: float, wide: float, high: float, tint: Color, small: Color, reach: float) -> float:
	if _jp == null:
		_jp = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
	var used := 0.0
	for k in 2:
		var l := Label3D.new()
		l.text = jp if k == 0 else es
		l.font = _jp if k == 0 else UITheme.font("cond")
		l.font_size = 96 if k == 0 else 48
		l.outline_size = 0
		var px := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x
		l.pixel_size = minf(high * (1.0 if k == 0 else 0.36) / l.font_size, wide / maxf(px, 1.0))
		l.modulate = tint if k == 0 else small
		l.shaded = false
		l.double_sided = false
		used = maxf(used, px * l.pixel_size)
		l.position = at + Vector3(0, high * (0.24 if k == 0 else -0.55), 0)      # la fuente japonesa cae un poco debajo del centro
		l.rotation.y = yaw
		l.visibility_range_end = reach if k == 0 else reach * 0.55
		to.add_child(l)
	return used


func _holo_mat(tint: Color, cut := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/holo.gdshader")
	m.set_shader_parameter("tint", tint)
	if cut.a > 0.0:
		m.set_shader_parameter("textured", true)
		m.set_shader_parameter("atlas", load("res://assets/textures/ads.png"))
		m.set_shader_parameter("cut", Vector4(cut.r, cut.g, cut.b, cut.a))
	return m


## Hologramas gigantes sobre plazas y torres.
func _holograms() -> void:
	var add := func(m: Mesh, mat: Material, at: Vector3, spin: float) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.position = at
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("spin", spin)
		mi.add_to_group("holo")
		add_child(mi)
		return mi
	var cyl := CylinderMesh.new()
	cyl.top_radius = 9.0
	cyl.bottom_radius = 9.0
	cyl.height = 18.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	for e: Array in [[Vector3(50, 0, 50), 0], [Vector3(250, 0, -50), 4], [Vector3(-50, 0, -150), 6], [Vector3(350, 0, 150), 3]]:
		var top := 60.0
		for bd: Dictionary in CityPlan.blocks[CityPlan.block_at(e[0])].buildings:
			top = maxf(top, bd.h)
		add.call(cyl, _holo_mat(Color(0.3, 0.7, 1.0), Color((e[1] % 4) / 4.0, (e[1] / 4) / 2.0, 1.0, 0.5)), Vector3(e[0].x, top + 14.0, e[0].z), 0.25)
	var tor := TorusMesh.new()
	tor.inner_radius = 15.0
	tor.outer_radius = 16.2
	tor.rings = 48
	tor.ring_segments = 8
	for y in 3:
		(add.call(tor, _holo_mat([Color(1, 0.2, 0.6), Color(0.2, 0.8, 1), Color(0.6, 0.3, 1)][y]), Vector3(-150, 26.0 + y * 7.0, -350), 0.5 - y * 0.4) as MeshInstance3D).rotation.x = 0.2 * (y - 1)
	# Pez holografico sobre el parque: cuerpo de elipsoides
	var fish := Node3D.new()
	fish.name = "PezHolo"
	fish.add_to_group("holo_fish")
	add_child(fish)
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 20
	sp.rings = 10
	var fm := _holo_mat(Color(0.15, 0.75, 1.0))
	var fm2 := _holo_mat(Color(1.0, 0.25, 0.7))
	for k in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = sp
		mi.material_override = fm if k < 7 else fm2
		var r := [1.6, 2.6, 3.1, 2.9, 2.3, 1.6, 0.9, 0.3, 0.3][k] as float
		mi.position = Vector3(0, 0, -7.0 + k * 2.6)
		mi.scale = Vector3(r * 0.6, r if k < 7 else 3.4, 2.4)
		fish.add_child(mi)
	fish.position = Vector3(-350, 24, 0)


## Pasarelas elevadas entre torres y siluetas lejanas para cerrar el horizonte.
func _skyline() -> void:
	var xf: Array = []
	var col: Array = []
	var cus: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for e: Array in [[Vector2i(6, 4), Vector2i(7, 4)], [Vector2i(5, 3), Vector2i(6, 3)], [Vector2i(7, 5), Vector2i(8, 5)], [Vector2i(9, 4), Vector2i(10, 4)], [Vector2i(5, 5), Vector2i(6, 5)], [Vector2i(6, 6), Vector2i(7, 6)], [Vector2i(9, 3), Vector2i(10, 3)]]:
		var a := CityPlan.center(e[0])
		var b := CityPlan.center(e[1])
		for k in 2:
			var z := rng.randf_range(-24, 24)
			xf.append(Transform3D(Basis.from_scale(Vector3(44, 4.2, 4.4)), Vector3((a.x + b.x) * 0.5, 12.6 + k * 13.6, a.z + z)))
			col.append(CityGlow.pack(CityGlow.PAL[rng.randi() % 8], CityGlow.Led.WAVE, rng.randi() % 8))
			cus.append(Color(rng.randf(), 0, rng.randf(), rng.randf()))
	# Ciudad que sigue al este y al oeste, del otro lado de la bahia
	for k in 70:
		var x := rng.randf_range(-1900, 1900)
		var h := rng.randf_range(60, 260) * (0.5 + 0.5 * exp(-absf(x) / 1500.0))
		xf.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(24, 50), h, rng.randf_range(24, 50))), Vector3(x, h * 0.5 - 8, rng.randf_range(1650, 1950))))
		col.append(CityGlow.pack(CityGlow.PAL[rng.randi() % 8], [CityGlow.Led.CASCADE, CityGlow.Led.WAVE, CityGlow.Led.SCREEN, CityGlow.Led.EQUALIZER, CityGlow.Led.GOLD][rng.randi() % 5], rng.randi() % 8))
		cus.append(Color(rng.randf(), [0, 3, 5][rng.randi() % 3] / 8.0, rng.randf(), rng.randf()))
	var n := Models.multi(_cube, xf, col, cus)
	n.material_override = facade_far
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _process(dt: float) -> void:
	for n: Node3D in get_tree().get_nodes_in_group("holo"):
		n.rotate_y(float(n.get_meta("spin")) * dt)
	var t := Time.get_ticks_msec() * 0.001
	for f: Node3D in get_tree().get_nodes_in_group("holo_fish"):
		var a := t * 0.12
		f.position = Vector3(-350 + cos(a) * 34.0, 22.0 + sin(t * 0.4) * 3.0, sin(a) * 60.0)
		f.rotation.y = -a + PI + atan2(34.0 * sin(a), 60.0 * cos(a)) * 0.0
		for k in f.get_child_count():
			(f.get_child(k) as Node3D).position.x = sin(t * 2.0 - k * 0.55) * 0.16 * k

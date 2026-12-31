class_name Playa
extends Node3D
## La playa de un barrio que da al mar: la arena arranca donde estaba el muro y baja hasta el agua; el parque, las calles y las casas no se tocan.
## Las mallas las hornea tools/shibuya/playa.gd (assets/<barrio>/playa.res) y las cuentas de aca son las mismas: por donde se pisa y hasta donde moja.

const MAR := -1.6                      ## el del pais, y donde trepa la ola (water.gdshader)
const FIN := 395.0                     ## pasando esto la playa se afina y queda el muro
const BOCAS := {"kamakura": [[60.1, 1.3, 42.0, 77.0, 98.8], [349.2, 1.0, 346.8, 354.0, 148.5]]}      ## arroyos que desembocan: [x, medio ancho, desde, hasta, z de la boca]
const PASO := 2.0

static var _de := {}                   ## barrio -> {costa, h0} o null


static func hay(id: String) -> bool: return BOCAS.has(id)


## z de la costa en cada x: los puntos del poligono del mar, sin las entradas de los arroyos.
static func costa(w: Ward) -> PackedFloat32Array:
	if not _de.has(w.id):
		var l: Array = []
		for q: Array in w.data.agua[0]:
			if q[1] < 300.0 and absf(q[0]) < 479.9: l.append(Vector2(q[0], q[1]))
		l.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		for b: Array in BOCAS[w.id]:
			l = l.filter(func(q: Vector2) -> bool: return q.x < float(b[2]) or q.x > float(b[3]) or q.y > float(b[4]))
		var o := PackedFloat32Array()
		var k := 0
		for i in 481:
			var x := -480.0 + i * PASO
			while k < l.size() - 2 and l[k + 1].x < x: k += 1
			o.append(lerpf(l[k].y, l[k + 1].y, clampf((x - l[k].x) / maxf(l[k + 1].x - l[k].x, 0.01), 0.0, 1.0)))
		_de[w.id] = o
	return _de[w.id]


## Adentro del canal de un arroyo, antes de salir a la playa.
static func canal(w: Ward, x: float, z: float) -> bool:
	if not BOCAS[w.id].any(func(b: Array) -> bool: return x > float(b[2]) and x < float(b[3])): return false
	if not _de.has(w.id + "_mar"):
		var p := PackedVector2Array()
		for q: Array in w.data.agua[0]: p.append(Vector2(q[0], q[1]))
		_de[w.id + "_mar"] = p
	return mar_adentro(w, x, z) < 0.4 and Geometry2D.is_point_in_polygon(Vector2(x, z), _de[w.id + "_mar"])


## Metros hacia el mar desde la costa (negativo en tierra). Coordenadas del barrio.
static func mar_adentro(w: Ward, x: float, z: float) -> float:
	var c := costa(w)
	var u := clampf((x + 480.0) / PASO, 0.0, c.size() - 1.001)
	return z - lerpf(c[int(u)], c[int(u) + 1], u - int(u))


static func ancho(x: float) -> float: return 31.0 + 4.0 * sin(x * 0.021 + 1.0) + 2.5 * sin(x * 0.057)
static func _punta(x: float) -> float: return smoothstep(FIN + 62.0, FIN, absf(x))
static func _borde(x: float, z: float) -> float: return smoothstep(70.0, 2.0, minf(480.0 - absf(x), 420.0 - z))      # 1 en el limite del barrio


## El relieve del plano tal como vino: la calle, antes de cavar la playa.
static func _viejo(w: Ward, x: float, z: float) -> float:
	var r: Dictionary = w.data.relief
	var u := clampf((x - float(r.x)) / float(r.g), 0.0, r.nx - 1.001)
	var v := clampf((-z - float(r.n)) / float(r.g), 0.0, r.ny - 1.001)
	var k := int(v) * int(r.nx) + int(u)
	return lerpf(lerpf(r.h[k], r.h[k + 1], u - int(u)), lerpf(r.h[k + int(r.nx)], r.h[k + int(r.nx) + 1], u - int(u)), v - int(v))


## Nivel del mar. En el limite del barrio es el del agua del pais, asi empalman.
static func nivel(w: Ward, x: float, z: float) -> float:
	var b := _borde(x, z)
	if b <= 0.0: return MAR
	Pais.ensure()
	var o := Vector2(-480.6 if x < 0.0 else 480.6, z) if 480.0 - absf(x) < 420.0 - z else Vector2(x, 420.6)      # el punto de afuera mas cercano
	return lerpf(MAR, Pais.nivel(w.origin.x + o.x, w.origin.z + o.y), b)


## Altura de la arena y del fondo.
static func arena(w: Ward, x: float, z: float) -> float:
	var d := mar_adentro(w, x, z)
	var l := nivel(w, x, z)
	var a := ancho(x)
	var y := 0.0
	if d < a:
		var c := maxf(d, 0.0) / a
		var alto := _viejo(w, x, z - maxf(d, 0.0)) + 0.125      # el parque esta 10 cm sobre el relieve
		y = lerpf(alto, l, lerpf(c, 1.0 - (1.0 - c) * (1.0 - c), 0.45))
		y += sin(x * 0.11 + sin(z * 0.2)) * 0.10 * sin(c * PI) + minf(d, 0.0) * 0.03
	else:
		var s := d - a
		y = l - minf(0.045 * s + 0.0006 * s * s, 3.4)
	for b: Array in BOCAS[w.id]:      # el arroyo se abre paso hasta el mar
		var k := smoothstep(float(b[1]) + 0.3 + 3.2 * smoothstep(0.0, 9.0, d) + 0.05 * d, float(b[1]) + 0.05 * d, absf(x - float(b[0]) - sin(d * 0.12) * 2.0 * smoothstep(0.0, 12.0, d)))
		y = minf(y, lerpf(y, l - 0.35, k * smoothstep(-6.0, 0.0, d)))
	y = lerpf(l - 1.4, y, _punta(x))
	return lerpf(y, l - 1.4, _borde(x, z)) if d > a else y


## Donde hay arena o mar de esta playa (coordenadas del mundo).
static func pisa(w: Ward, x: float, z: float) -> bool:
	return hay(w.id) and absf(x - w.origin.x) < 480.0 and z - w.origin.z < 420.0 and z - w.origin.z > 50.0 and (mar_adentro(w, x - w.origin.x, z - w.origin.z) > 0.0 or canal(w, x - w.origin.x, z - w.origin.z))


## Nivel del agua en el mundo; -1000 donde no hay, tambien en la arena seca.
static func agua(w: Ward, x: float, z: float) -> float:
	if not pisa(w, x, z): return -1000.0
	var l := nivel(w, x - w.origin.x, z - w.origin.z)
	return l if arena(w, x - w.origin.x, z - w.origin.z) < l else -1000.0


static func archivos(id: String) -> Array: return ["res://assets/%s/playa.res" % id, "res://shaders/arena.gdshader", "res://shaders/arena_borde.gdshader"] if hay(id) else []


## Suma al plano de peatones dos paseos a lo largo de la playa. No se unen a las veredas: en el medio esta la ruta de la costa. Van al final: los puntos de antes conservan su numero.
static func sendas(g: ShibGraph) -> void:
	var w := g.ward
	var suma := func(x: float, d: float) -> int:
		g.ped.append(Vector2(x, d - mar_adentro(w, x, 0.0)))
		g.ways.append(PackedInt32Array())
		g._walk.append(48)
		return g.ped.size() - 1
	var une := func(a: int, b: int) -> void:
		g.ways[a] = g.ways[a] + PackedInt32Array([b, -1])
		g.ways[b] = g.ways[b] + PackedInt32Array([a, -1])
	var ult := [-1, -1]
	for i in 85:
		var x := -378.0 + i * 9.0
		if BOCAS[w.id].any(func(b: Array) -> bool: return absf(x - float(b[0])) < 10.0):
			ult = [-1, -1]
			continue
		var a: int = suma.call(x, 8.0 + sin(x * 0.05) * 1.5)
		var b: int = suma.call(x, ancho(x) - 5.5)
		if ult[0] >= 0:
			une.call(ult[0], a)
			une.call(ult[1], b)
		if i % 4 == 1: une.call(a, b)
		ult = [a, b]


# ---------------------------------------------------------------- en el mundo

var ward: Ward


## Cambia en `partes` los pedazos de suelo y de choque que tenian el muro. Antes de levantar el barrio.
static func quita_muro(id: String, partes: Dictionary) -> void:
	if not hay(id): return
	var p: Dictionary = load(archivos(id)[0]).parts
	for k: String in p:
		if k.begins_with("suelo") or k.begins_with("solido"): partes[k] = p[k]


func armar(w: Ward) -> void:
	name = "Playa"
	ward = w
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var p: Dictionary = load(archivos(w.id)[0]).parts
	var l := []
	for k: String in ["arena", "arena_borde"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % k)
		m.set_shader_parameter("sand_tex", load("res://assets/textures/sand_albedo.png"))
		m.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
		l.append([k, m])
	for e: Array in l + [["mar", load("res://assets/materials/water.tres")]]:
		var n := MeshInstance3D.new()
		n.mesh = p[e[0]]
		n.material_override = e[1]
		n.position = w.origin
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if e[0] == "mar": n.layers = ReflejoAgua.CAPA | 1
		add_child(n)
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	s.shape = p.piso
	b.add_child(s)
	b.position = w.origin
	_adornos(b)
	add_child(b)


func _en(x: float, d: float, giro: float, e: float, hunde := 0.0) -> Transform3D:
	var z := d - mar_adentro(ward, x, 0.0)
	return Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * e), ward.origin + Vector3(x, arena(ward, x, z) - hunde, z))


## Donde esta la sombrilla de ese x, medida desde el origen del barrio.
static func sombrilla(w: Ward, x: float) -> Transform3D:
	var z := 12.0 + 3.0 * sin(x) - mar_adentro(w, x, 0.0)
	return Transform3D(Basis(Vector3.UP, x), Vector3(x, arena(w, x, z), z))


## Rocas en las puntas, troncos que trajo el mar, sombrillas y tablas de surf clavadas. Nada tapa el paso.
func _adornos(b: StaticBody3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 41
	for lado: float in [-1.0, 1.0]:      # cada punta aparte: el alcance se mide desde el medio del monton
		var rocas := {"roca_b": [], "roca_d": [], "roca": []}
		for i in 26:
			var x := lado * r.randf_range(FIN - 6.0, FIN + 55.0)
			(rocas.values()[i % 3] as Array).append(_en(x, r.randf_range(1.5, 30.0), r.randf() * TAU, r.randf_range(0.9, 2.4), 0.25))
		for k: String in rocas:
			var m := Models.multi(Models.bosque(k), rocas[k])
			m.visibility_range_end = 420.0
			add_child(m)
			for t: Transform3D in rocas[k]: _dura(b, Models.bosque(k), t)
	var sueltas := []
	for i in 9: sueltas.append(_en(r.randf_range(-360.0, 360.0), r.randf_range(22.0, 38.0), r.randf() * TAU, r.randf_range(0.35, 0.8), 0.12))
	add_child(Models.multi(Models.bosque("roca"), sueltas))
	var ramas := []
	for i in 14: ramas.append(_en(r.randf_range(-370.0, 370.0), r.randf_range(9.0, 20.0), r.randf() * TAU, r.randf_range(0.5, 1.0), 0.02))
	add_child(Models.multi(Models.bosque("rama"), ramas))
	var so := []
	for x: float in [-212.0, -205.5, -96.0, 18.0, 128.0, 134.0, 246.0]: so.append(_en(x, 12.0 + 3.0 * sin(x), x, 1.0))
	add_child(Models.multi(Models.japon("sombrilla"), so))
	var t := []
	for x: float in [-102.0, -100.9, -99.7, 121.0, 122.2, 252.0]:
		var q := _en(x, 9.0, 0.25 * sin(x * 3.0), 1.0, 0.18)
		q.basis = q.basis * Basis(Vector3.RIGHT, 0.10 * sin(x * 5.0))
		t.append(q)
	add_child(Models.multi(tabla(), t))


## Una roca que frena: su propia forma, simplificada.
func _dura(b: StaticBody3D, m: Mesh, t: Transform3D) -> void:
	if not m.has_meta("dura"): m.set_meta("dura", m.create_convex_shape(true, true))
	var s: ConvexPolygonShape3D = (m.get_meta("dura") as ConvexPolygonShape3D).duplicate()
	var e := t.basis.get_scale().x
	var q := s.points
	for i in q.size(): q[i] *= e
	s.points = q
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = Transform3D(t.basis.orthonormalized(), t.origin - ward.origin)
	b.add_child(c)


## Tabla de surf de dos metros, parada sobre la cola.
static func tabla() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f := func(i: int) -> float: return 0.27 * pow(sin(PI * clampf(i / 14.0 * 0.90 + 0.08, 0.0, 1.0)), 0.6)
	for cara: float in [-1.0, 1.0]:
		for i in 14:
			for j in 6:
				var p := func(a: int, b: int) -> Vector3:
					var u := b / 3.0 - 1.0
					return Vector3(u * f.call(a), a / 14.0 * 2.0, cara * 0.028 * sqrt(maxf(1.0 - u * u, 0.0)) + 0.05 * pow(a / 14.0, 3.0))
				var l: Array = [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
				for v: Vector3 in l:
					var raya := absf(v.x) < 0.035 or v.y > 1.45 and v.y < 1.60
					s.set_color(Color("d8502e") if raya else Color("f2ead8"))
					s.set_normal(Vector3(v.x * 1.5, 0, cara).normalized())
					s.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.35
	s.set_material(m)
	return s.commit()

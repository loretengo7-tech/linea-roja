class_name PaisSitio
extends NatureMarks
## Un lugar famoso: se arma cuando uno se acerca y se suelta al irse. Los datos salen de tools/pais/sitios.py.

var sitio: Dictionary
var listo := false
var sendas: Array = []           ## caminos ya con su altura, para la gente
var _mar_nubes: MeshInstance3D


func armar(air: Pausa = null) -> void:
	await Models.arma_hojas(air)
	for c: Dictionary in sitio.caminos:
		if air and air.corto(): await air.sigue
		ward = SitioWard.new(sitio) if ward == null else ward
		var l := PackedVector2Array()
		for i in range(0, c.p.size(), 2):
			l.append(Vector2(c.p[i], c.p[i + 1]))
		sendas.append(camino(l, c.w, c.t, sendas))
	await setup(ward, air)
	name = "Sitio_" + String(sitio.id)
	listo = true


func _frame(h: Array) -> Transform3D:
	var t := super(h)
	t.origin.y -= 0.04
	return t


## Radio y otros datos que van en la "linea" del hito cuando no es una linea.
func _dato(i: int, si_no: float) -> float: return float(_h[7][i]) if _h[7].size() > i and not _h[7][i] is Array else si_no


func _one(h: Array) -> void:
	if h[7].size() > 0 and not h[7][0] is Array:      # linea de un solo punto: son medidas, no un recorrido
		var id: String = h[0]
		if not has_method("_" + id):
			return
		_b = MeshBuffer.new()
		_solid = []
		_here = _frame(h)
		_h = h
		_pied = [[], [], [], []]
		call("_" + id)
		_place(_here, float(LEJOS_SITIO.get(id, 460.0)))
		for q in 4:
			if not _pied[q].is_empty():
				_muchos(Acantilado.piedra(q), _pied[q], float(LEJOS_SITIO.get(id, 460.0)) * 0.5, true)
		return
	super(h)


var _pied: Array = [[], [], [], []]      ## piedras con relieve de este hito, por forma
const LEJOS_SITIO := {"muralla": 1100.0, "cascada_grande": 1400.0, "basalto": 700.0}


# --------------------------------------------------------------- lo de siempre

func _cartel_sitio() -> void:      ## cartel marron de lugar turistico
	var m := col("5b3a26", 1)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(1.5 * s, -0.3, 0), Vector3(1.5 * s, 3.2, 0), 0.07, 0.07, col("d8dade", 7), 8)
	_both(Vector3(0, 2.45, 0), Vector3(4.2, 1.5, 0.1), m)
	_box(Vector3(0, 2.45, 0.03), Vector3(4.05, 1.36, 0.08), col("f4efe2", 1))
	_box(Vector3(0, 2.45, 0.05), Vector3(3.95, 1.26, 0.08), m)
	_words(sitio.jp, Vector3(0, 2.72, 0.12), minf(0.52, 3.5 / String(sitio.jp).length()), "f8f4ea")
	_words(sitio.n, Vector3(0, 2.14, 0.12), minf(0.3, 6.2 / String(sitio.n).length()), "f8f4ea")


func _estacionar() -> void:      ## playita de asfalto al costado de la ruta
	var a := col("43454b", 1)
	var n := 11
	for i in n:
		for j in 3:
			var q: Array = []
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				q.append(_al_suelo((i + c.x) * 4.0 - n * 2.0, -4.5 + (j + c.y) * 3.4, 0.10))
			_b.quad_pts(q[3], q[2], q[1], q[0], Vector2.ONE, a)
	for i in 8:
		var x := -21.0 + i * 3.0 if i < 4 else 12.0 + (i - 4) * 3.0
		_beam(_al_suelo(x, -4.0, 0.13), _al_suelo(x, 0.5, 0.13), 0.12, col("f0efe8", 1), 0.02)


func _banco() -> void:
	var w := col("a5835c", 4)
	_both(Vector3(0, 0.44, 0), Vector3(1.9, 0.1, 0.5), w)
	_box(Vector3(0, 0.85, -0.26), Vector3(1.9, 0.4, 0.07), w)
	for s: float in [-0.75, 0.75]:
		_box(Vector3(s, 0.2, 0), Vector3(0.1, 0.44, 0.44), col("3c3a38", 7))


func _zorros() -> void:
	for s: float in [-1.0, 1.0]:
		_both(_al_suelo(2.7 * s, 0, 0.35), Vector3(1.1, 0.9, 1.3), col(STONE, 5))
		_modelo("kitsune", _here * Transform3D(Basis(Vector3.UP, PI * 0.12 * -s), _al_suelo(2.7 * s, 0, 0.8)), 170.0)


func _faroles_fila() -> void:
	var l := _senda(_h, 8.0)
	var xf: Array = []
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		for s: float in [-1.0, 1.0]:
			var q := l[i] + Vector2(-d.y, d.x) * (4.6 if ward.info.name != "Parque de Nara" else 6.2) * s
			xf.append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), ward.at(q.x, q.y, -0.05)))
	_muchos(_pieza(_stone_lamp.bind(Vector3.ZERO)), xf, 190.0)
	var c := PackedVector3Array()
	for t: Transform3D in xf:
		_solid.append([Transform3D(Basis.IDENTITY, t.origin - _here.origin + Vector3.UP), Vector3(0.6, 2.2, 0.6)])


# --------------------------------------------------------------- torii

func _un_torii(a: float, k: float) -> void:
	var r := col("e2461f", 1)
	var n := col("1c1816", 1)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3((a + 0.10) * s, -0.5, 0), Vector3(a * s, 3.0 * k, 0), 0.13, 0.12, r, 7)
		_tube(Vector3((a + 0.10) * s, -0.5, 0), Vector3((a + 0.09) * s, 0.32, 0), 0.17, 0.17, n, 7)
	_box(Vector3(0, 2.5 * k, 0), Vector3(a * 2.0 + 0.7, 0.16, 0.13), r)
	_box(Vector3(0, 3.06 * k, 0), Vector3(a * 2.0 + 1.1, 0.2, 0.23), r)
	_box(Vector3(0, 3.2 * k, 0), Vector3(a * 2.0 + 1.35, 0.1, 0.32), n)


## Un torii pegado al otro a lo largo del camino.
func _toriis_senda() -> void:
	var paso := 1.15 if sitio.id == "inari" else 1.45
	var l := _senda(_h, paso)
	var xf: Array = []
	var pat := PackedVector3Array()
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-d.y, d.x)
		var h := -INF
		for s: float in [-1.4, 0.0, 1.4]:
			h = maxf(h, ward.height(ward.origin.x + l[i].x + n.x * s, ward.origin.z + l[i].y + n.y * s))
		var b := Basis(Vector3.UP, atan2(d.x, d.y))
		var p := Vector3(ward.origin.x + l[i].x, h + 0.08, ward.origin.z + l[i].y)
		xf.append(Transform3D(b, p))
	var a := 1.72 if sitio.id == "inari" else 1.6
	for i in xf.size() - 1:      # los postes frenan: una pared baja continua de cada lado
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = xf[i] * Vector3(a * s, 0, 0)
			var q: Vector3 = xf[i + 1] * Vector3(a * s, 0, 0)
			pat.append_array([p, q, q + Vector3.UP * 2.4, p, q + Vector3.UP * 2.4, p + Vector3.UP * 2.4])
	_solido(pat)
	_muchos(_pieza(_un_torii.bind(a, 1.0)), xf, 420.0, true)


func _torii_buzon() -> void:      ## el torii con la caja de ofrendas arriba de todo: hay que embocar la moneda
	_torii()
	_box(Vector3(0, 6.35, 0.35), Vector3(1.4, 0.7, 0.6), col("7a4a2e", 4))
	_words("賽銭箱", Vector3(0, 6.35, 0.67), 0.34, "f4ead0")


# --------------------------------------------------------------- Nara

func _daibutsuden() -> void:      ## el salon del Gran Buda: dos techos, cuernos dorados y el Buda a la vista
	var blanco := col(WHITE, 1)
	var post := col("6b3a26", 4)
	var teja := col(TILE, 2)
	_both(Vector3(0, 0.4, 0), Vector3(58, 2.2, 42), col(STONE, 5))
	_stairs(14.0, 1.5, 21.0, 3.4)
	for i in 12:      # columnas del frente
		var x := (i / 11.0 - 0.5) * 50.0
		_tube(Vector3(x, 1.5, 15.0), Vector3(x, 13.0, 15.0), 0.62, 0.56, post, 12)
		_wall(Vector3(x, 6.0, 15.0), Vector3(1.2, 9.0, 1.2))
	for s: float in [-1.0, 1.0]:      # muros: el frente queda abierto en el medio
		_both(Vector3(16.5 * s, 7.0, 11.0), Vector3(17.0, 11.0, 0.8), blanco)
		_both(Vector3(25.0 * s, 7.0, -3.0), Vector3(0.8, 11.0, 28.0), blanco)
		for k in 4:
			_box(Vector3((10.0 + k * 4.4) * s, 7.0, 11.45), Vector3(0.5, 11.0, 0.2), post)
	_both(Vector3(0, 7.0, -17.0), Vector3(50, 11.0, 0.8), blanco)
	_box(Vector3(0, 11.6, 11.0), Vector3(16.4, 1.8, 0.8), post)
	_box(Vector3(0, 12.45, -3.0), Vector3(50, 0.3, 28.0), col("4c2c1e", 4))
	_roof(60.0, 42.0, 12.6, 6.0, 1.1, teja, Vector3.ZERO, 3.0, WOOD)
	_box(Vector3(0, 18.5, 0), Vector3(36, 5.0, 20), blanco)
	for i in 10:
		_box(Vector3((i / 9.0 - 0.5) * 36.0, 18.5, 10.1), Vector3(0.6, 5.0, 0.3), post)
	_roof(46.0, 30.0, 21.0, 9.5, 1.3, teja, Vector3.ZERO, 3.0, WOOD)
	for s: float in [-1.0, 1.0]:      # los shibi de oro
		_beam(Vector3(11.0 * s, 30.0, 0), Vector3(12.6 * s, 33.0, 0), 1.0, col(GOLD, 7))
	# El Buda sentado, de bronce, en su loto
	var br := col("5f7a62", 7)
	_tube(Vector3(0, 1.5, -4.0), Vector3(0, 3.0, -4.0), 5.6, 5.0, br, 18, true)
	for i in 14:
		var a := i * TAU / 14.0
		_beam(Vector3(cos(a) * 4.6, 1.6, -4.0 + sin(a) * 4.6), Vector3(cos(a) * 5.7, 3.2, -4.0 + sin(a) * 5.7), 1.3, br)
	_tube(Vector3(0, 3.0, -4.0), Vector3(0, 4.7, -4.0), 4.4, 3.4, br, 16, true)
	_tube(Vector3(0, 4.7, -4.2), Vector3(0, 8.0, -4.3), 2.4, 2.1, br, 16, true)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(2.0 * s, 7.6, -4.2), Vector3(2.7 * s, 5.2, -2.8), 0.7, 0.5, br, 10, true)
		_tube(Vector3(2.7 * s, 5.2, -2.8), Vector3(1.4 * s, 5.0, -1.2), 0.5, 0.36, br, 10, true)
	_tube(Vector3(0, 8.0, -4.3), Vector3(0, 8.6, -4.2), 0.8, 0.8, br, 12)
	_tube(Vector3(0, 8.5, -4.1), Vector3(0, 9.6, -4.1), 1.05, 1.25, br, 14, true)
	_tube(Vector3(0, 9.6, -4.1), Vector3(0, 10.8, -4.2), 1.25, 0.6, br, 14, true)
	_tube(Vector3(0, 8.0, -6.0), Vector3(0, 8.01, -5.7), 4.0, 4.0, col(GOLD, 7), 24, true)      # aureola
	_wall(Vector3(0, 5.0, -4.0), Vector3(9.0, 8.0, 9.0))
	_altar(Vector3(0, 1.5, 6.0), 3.0)


func _galletas() -> void:      ## puesto de galletas para ciervos
	_both(Vector3(0, 0.5, 0), Vector3(1.8, 1.0, 0.7), col("a5835c", 4))
	_box(Vector3(0, 1.1, 0), Vector3(1.6, 0.18, 0.5), col("e0b878", 1))
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.95 * s, 1.2, -0.3), Vector3(0.08, 2.4, 0.08), col("5b3a26", 4))
	_box(Vector3(0, 2.4, 0), Vector3(2.4, 0.08, 1.4), col("c8322c", 1))
	_words("鹿せんべい", Vector3(0, 2.1, 0.45), 0.3, "c8322c")


# --------------------------------------------------------------- cascadas

func _salto(ancho: float, alto: float, at: Vector3, sale := 1.6) -> void:
	if _mat_cascada == null:
		_mat_cascada = ShaderMaterial.new()
		_mat_cascada.shader = load("res://shaders/cascada.gdshader")
		_mat_cascada.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	var b := MeshBuffer.new()
	var n := 14
	for i in n:
		var a := float(i) / n
		var c := float(i + 1) / n
		var f := func(t: float) -> Vector3: return at + Vector3(0, -alto * t, sale * (1.0 - pow(1.0 - minf(t * 2.4, 1.0), 2.0)) + t * 1.2)
		var w0 := ancho * (0.42 + 0.14 * a)
		var w1 := ancho * (0.42 + 0.14 * c)
		var p: Vector3 = f.call(a)
		var q: Vector3 = f.call(c)
		var k := b.vert(p + Vector3(-w0, 0, 0), Vector3.BACK, Vector2(0, a))
		b.vert(p + Vector3(w0, 0, 0), Vector3.BACK, Vector2(1, a))
		b.vert(q + Vector3(w1, 0, 0), Vector3.BACK, Vector2(1, c))
		b.vert(q + Vector3(-w1, 0, 0), Vector3.BACK, Vector2(0, c))
		b.quad(k, k + 1, k + 2, k + 3)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	var mt := _mat_cascada.duplicate() as ShaderMaterial
	mt.set_shader_parameter("medida", Vector2(ancho, alto))
	m.surface_set_material(0, mt)
	var o := MeshInstance3D.new()
	o.mesh = m
	o.transform = _here
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	_vapor(_here * (at + Vector3(0, -alto + 1.0, sale + 1.5)), ancho * 0.5, 1.1)
	_rocio(at + Vector3(0, -alto + 0.4, sale + 1.2), ancho)
	var s := AudioStreamPlayer3D.new()
	s.stream = load("res://assets/audio/rain.wav") if ResourceLoader.exists("res://assets/audio/rain.wav") else null
	if s.stream:
		s.unit_size = 9.0
		s.max_distance = 140.0
		s.pitch_scale = 0.7
		s.volume_db = -4.0
		s.position = o.position
		s.autoplay = true
		add_child(s)


## Gotas que saltan donde pega el agua.
func _rocio(at: Vector3, ancho: float) -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(ancho * 0.45, 0.2, 0.7)
	m.direction = Vector3(0, 1, 0.45)
	m.spread = 38.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 5.5
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.5
	m.scale_max = 1.6
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.albedo_texture = _dot()
	mt.albedo_color = Color(0.90, 0.95, 1.0, 0.55)
	mt.billboard_keep_scale = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.11
	q.material = mt
	var p := GPUParticles3D.new()
	p.process_material = m
	p.draw_pass_1 = q
	p.amount = 160
	p.lifetime = 0.95
	p.preprocess = 1.0
	p.amount_ratio = clampf(GraphicsSettings.profile.particles, 0.3, 1.0)
	p.transform = _here * Transform3D(Basis.IDENTITY, at)
	p.visibility_range_end = 120.0
	p.visibility_aabb = AABB(Vector3(-ancho, -4, -6), Vector3(ancho * 2, 9, 14))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## Vapor o rocio: bocanadas blancas que suben despacio.
func _vapor(at: Vector3, r: float, fuerza: float) -> void:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = r
	m.direction = Vector3.UP
	m.spread = 40.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 1.1
	m.gravity = Vector3(0, 0.1, 0)
	m.scale_min = r * 0.5
	m.scale_max = r * 1.1
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.20 * fuerza))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	p.amount = 14 if fuerza <= 1.0 else 26
	p.lifetime = 4.5
	p.preprocess = 4.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.vertex_color_use_as_albedo = true
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.albedo_texture = _dot()
	mt.albedo_color = Color(0.86, 0.90, 0.95)
	mt.billboard_keep_scale = fuerza > 1.0      # bruma de cascada: bocanadas grandes
	q.material = mt
	p.draw_pass_1 = q
	p.position = at
	p.visibility_range_end = 160.0
	p.visibility_aabb = AABB(Vector3.ONE * -r * 3.0, Vector3.ONE * r * 6.0)
	add_child(p)


func _piedra(at: Vector3, s: Vector3, giro: float, c := "6f6d70") -> void:
	if not Estilo.mundo:
		_pied[posmod(int(giro * 7.0) + int(at.x * 3.0), 4)].append(_here * Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(s.x, s.y, s.z) * 1.08), at))
		return
	var b := Basis(Vector3.UP, giro)
	var n := 7
	var pr := PackedVector3Array()
	for k in 4:
		var y: float = [0.0, 0.35, 0.75, 1.0][k]
		var r: float = [1.0, 1.06, 0.72, 0.30][k]
		for i in n:
			var a := i * TAU / n
			var j := 1.0 + 0.16 * sin(i * 2.7 + k * 1.9 + giro * 5.0)
			pr.append(at + b * Vector3(cos(a) * s.x * r * j, y * s.y, sin(a) * s.z * r * j))
	for k in 3:
		for i in n:
			var j := (i + 1) % n
			_b.quad_pts(pr[k * n + j], pr[k * n + i], pr[(k + 1) * n + i], pr[(k + 1) * n + j], Vector2.ONE, col(c, 1))
	for i in range(1, n - 1):
		_b.quad_pts(pr[3 * n], pr[3 * n + i + 1], pr[3 * n + i], pr[3 * n], Vector2.ONE, col(c, 1))


func _cascada_grande() -> void:      ## Nachi: pared de roca de 55 m y el agua en una sola linea
	var pie := _suelo(0, 14.0)
	var alto := maxf(_dato(0, 56.0), 30.0)
	var az := _az(2)
	_here.origin.y += pie
	if Estilo.mundo:
		for i in 34:      # la pared
			var x := (i / 33.0 - 0.5) * 74.0
			var z := -4.0 - absf(x) * 0.05 + az.randf_range(-2.0, 2.0)
			var h := alto * (1.02 - 0.10 * absf(x) / 37.0) + az.randf_range(-3, 3)
			_b.box(Transform3D(Basis(Vector3.UP, az.randf_range(-0.4, 0.4)).rotated(Vector3.RIGHT, -0.06), Vector3(x, h * 0.5 - 6.0, z - 4.0)), Vector3(az.randf_range(3.2, 6.0), h + 12.0, 9.0), col(["5f5c60", "6c686a", "56545a"][i % 3], 1), false)
	else:
		_pared_roca(82.0, alto, _dato(1, 9.0))
	_solid.append([Transform3D(Basis.IDENTITY, Vector3(0, alto * 0.5, -7.0)), Vector3(76, alto, 8)])
	for i in 22:      # piedras al pie
		_piedra(_al_suelo(az.randf_range(-24, 24), az.randf_range(3.0, 24.0), -0.5), Vector3(az.randf_range(0.8, 2.6), az.randf_range(0.8, 2.4), az.randf_range(0.8, 2.4)), az.randf() * 6.0)
	_salto(_dato(1, 9.0), alto, Vector3(0, alto + 0.4, 1.4), 1.2)
	_tube(Vector3(-9.0, alto + 1.2, 1.2), Vector3(9.0, alto + 1.2, 1.2), 0.34, 0.34, col("d8c07a", 1), 8)      # la soga sagrada
	_espejo_agua(Vector3(0, 0.35, 12.0), 9.5)
	_espuma(Vector3(0, 0.40, 4.6), Vector3(0, 0, 12.0), 9.3, _dato(1, 9.0))


## La misma pared con relieve de verdad (Acantilado) y helechos en las cornisas.
func _pared_roca(ancho: float, alto: float, agua: float) -> void:
	var q := Acantilado.crear(ancho, alto, 7.0, 11, agua)
	var o := MeshInstance3D.new()
	o.mesh = q[0]
	o.transform = _here * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.6))
	add_child(o)
	var cor: Array[Vector3] = q[1]
	var az := _az(4)
	for id: String in ["helecho", "mata", "pasto_b"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Models.bosque(id)
		mm.instance_count = mini(cor.size(), {"helecho": 110, "mata": 46, "pasto_b": 80}[id])
		for i in mm.instance_count:
			var b := Basis(Vector3.UP, az.randf() * TAU).rotated(Vector3.RIGHT, 0.35).scaled(Vector3.ONE * az.randf_range(1.0, 2.3))
			mm.set_instance_transform(i, Transform3D(b, cor[az.randi() % cor.size()] - Vector3(0, 0.1, 0.1)))
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.transform = o.transform
		m.visibility_range_end = 260.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


## Lamina de espuma sobre un estanque redondo (centro `c`, radio `r`); `cae` = donde pega el agua.
func _espuma(cae: Vector3, c: Vector3, r: float, ancho: float) -> void:
	var v := PackedVector3Array()
	var k := PackedColorArray()
	var ix := PackedInt32Array()
	for j in 9:
		for i in 33:
			var a := i * TAU / 32
			var f := j / 8.0
			v.append(Vector3(c.x - cae.x + cos(a) * r * f * (1.0 + 0.08 * sin(a * 3.0)), 0, c.z - cae.z + sin(a) * r * f * (1.0 + 0.08 * sin(a * 3.0))))
			k.append(Color(1, 1, 1, clampf((1.0 - f) * 5.0, 0.0, 1.0)))
			if j < 8 and i < 32:
				var q := j * 33 + i
				ix.append_array([q, q + 1, q + 33, q + 1, q + 34, q + 33])
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = k
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/espuma.gdshader")
	mt.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	mt.set_shader_parameter("ancho", ancho)
	mt.render_priority = 1
	m.surface_set_material(0, mt)
	var o := MeshInstance3D.new()
	o.mesh = m
	o.transform = _here * Transform3D(Basis.IDENTITY, cae)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.visibility_range_end = 300.0
	o.layers = ReflejoAgua.CAPA
	add_child(o)


func _espejo_agua(at: Vector3, r: float) -> void:
	var b := MeshBuffer.new()
	var n := 22
	for i in n:
		var a := i * TAU / n
		var c := (i + 1) * TAU / n
		b.quad_pts(Vector3.ZERO, Vector3.ZERO, Vector3(cos(c), 0, sin(c)) * r * (1.0 + 0.08 * sin(c * 3.0)), Vector3(cos(a), 0, sin(a)) * r * (1.0 + 0.08 * sin(a * 3.0)), Vector2.ONE, Color(0.4, 0.0, 0))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	m.surface_set_material(0, load("res://assets/materials/water.tres"))
	var o := MeshInstance3D.new()
	o.mesh = m
	o.transform = _here * Transform3D(Basis.IDENTITY, at)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.visibility_range_end = 500.0
	o.layers = ReflejoAgua.CAPA
	if r > 2.0:
		o.add_to_group("espejo_agua")
	add_child(o)


func _cascada() -> void:
	var at := Vector3(0, 0.3, 0)
	_salto(_dato(1, 4.0), _dato(0, 24.0), at + Vector3(0, 0, 0), 2.4)
	for s: float in [-1.0, 1.0]:
		_piedra(Vector3(3.6 * s, -1.6, -1.0), Vector3(2.2, 2.6, 2.4), s)


func _altar_agua() -> void:
	_box(Vector3(0, 0.4, 0), Vector3(2.4, 1.0, 1.0), col(STONE, 5))
	_wall(Vector3(0, 0.4, 0), Vector3(2.4, 1.0, 1.0))
	for s: float in [-0.7, 0.7]:
		_box(Vector3(s, 1.3, 0), Vector3(0.05, 0.9, 0.05), col(GOLD, 7))
		_box(Vector3(s, 1.7, 0.03), Vector3(0.3, 0.5, 0.02), col("f8f5ea", 1))


func _basalto() -> void:      ## columnas de piedra negra a los dos lados del barranco
	var az := _az(6)
	for lado: float in [-1.0, 1.0]:
		var x := -_dato(0, 100.0)
		while x < _dato(0, 100.0):
			var w := az.randf_range(1.6, 3.0)
			var eje := 9.0 * sin(-x / 38.0)      # `u` crece hacia -x de este marco
			var z := -eje + lado * (17.0 + az.randf_range(-0.8, 1.0))
			var arriba := _suelo(x, z + lado * 5.0) + 0.3
			var h := 27.0 + az.randf_range(-1.0, 1.5)
			_tube(Vector3(x, arriba - h, z - lado * 1.5), Vector3(x + az.randf_range(-0.3, 0.3), arriba - az.randf_range(0.0, 2.6), z), w * 0.72, w * 0.66, col(["4a4b52", "56575f", "3f4048", "62646c"][az.randi() % 4], 1), 6, true)
			x += w * 0.92


func _botes_garganta() -> void:
	for i in 5:
		var x := -34.0 + i * 17.0
		var q := _here * Vector3(x, 0, -9.0 * sin(-x / 38.0))
		_barca("remo", q.x, q.z, _here.basis.get_euler().y + PI * 0.5 + 0.3 * (i % 3 - 1), 1.5)


# --------------------------------------------------------------- mar

func _rocas_casadas() -> void:
	var y := -1.6 - _here.origin.y
	_piedra(Vector3(-4.4, y - 2.5, 0), Vector3(4.6, 11.5, 4.0), 0.3, "7a6f66")
	_piedra(Vector3(6.2, y - 2.0, -0.6), Vector3(2.2, 6.2, 2.0), 1.4, "7a6f66")
	_wall(Vector3(-4.4, y + 2.0, 0), Vector3(7.0, 11.0, 6.0))
	_wall(Vector3(6.2, y + 1.0, -0.6), Vector3(3.4, 6.0, 3.0))
	for i in 8:      # soga
		var a := lerpf(-3.4, 5.6, i / 8.0)
		var b := lerpf(-3.4, 5.6, (i + 1) / 8.0)
		var f := func(x: float) -> Vector3: return Vector3(x, y + 6.6 - (x + 3.4) * 0.34 - sin((x + 3.4) / 9.0 * PI) * 0.9, 1.6)
		_tube(f.call(a), f.call(b), 0.30, 0.30, col("d8c07a", 1), 8)
		if i % 2 == 1:
			_box((f.call(b) as Vector3) + Vector3(0, -0.75, 0), Vector3(0.24, 1.1, 0.04), col("f8f5ea", 1))
	# el torii chiquito arriba de la roca grande
	for s: float in [-0.7, 0.7]:
		_tube(Vector3(-4.4 + s, y + 8.6, 0.4), Vector3(-4.4 + s, y + 10.8, 0.4), 0.09, 0.09, col("d8dade", 1), 6)
	_box(Vector3(-4.4, y + 10.9, 0.4), Vector3(2.2, 0.16, 0.2), col("d8dade", 1))
	var az := _az(3)
	for i in 9:
		_piedra(Vector3(az.randf_range(-24, 24), y - 1.4, az.randf_range(-12, 16)), Vector3(1.4, 2.2, 1.3), i * 1.3, "6a625c")


func _ranas() -> void:      ## ranitas de piedra: "kaeru" es rana y tambien volver
	for i in 5:
		var p := _al_suelo(i * 1.2 - 2.4, 0)
		_piedra(p, Vector3(0.5, 0.4, 0.5), i)
		_tube(p + Vector3(0, 0.36, 0), p + Vector3(0, 0.72, 0.06), 0.30, 0.20, col("8a9080", 5), 9, true)
		for s: float in [-1.0, 1.0]:
			_box(p + Vector3(0.13 * s, 0.76, 0.12), Vector3(0.12, 0.12, 0.12), col("9aa090", 5))
	_wall(Vector3(0, _suelo(0, 0) + 0.4, 0), Vector3(6.0, 0.9, 1.0))


func _estacion_mar() -> void:      ## un anden con techito, un banco y la via, justo frente al mar
	var g := col("c9c5ba", 5)
	_both(Vector3(0, 0.1, 0), Vector3(46, 1.5, 4.2), g)
	_solid.append([Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.25, -3.6)), Vector3(4.0, 0.25, 3.6)])
	for i in 5:
		_box(Vector3(0, 0.75 - i * 0.18, -2.2 - i * 0.34), Vector3(4.0, 0.18, 0.36), g)
	_box(Vector3(0, 0.862, 1.7), Vector3(46, 0.02, 0.35), col("e8c23a", 1))
	for x: float in [-3.0, 3.0]:      # el refugio
		for z: float in [-1.5, 0.6]:
			_box(Vector3(x, 2.2, z), Vector3(0.16, 2.7, 0.16), col("e8e4da", 1))
	_box(Vector3(0, 3.6, -0.3), Vector3(7.6, 0.14, 3.4), col("6f8a94", 2))
	_both(Vector3(0, 1.32, -0.9), Vector3(4.6, 0.1, 0.5), col("5a86a8", 1))
	for x: float in [-1.9, 1.9]:
		_box(Vector3(x, 1.08, -0.9), Vector3(0.12, 0.44, 0.44), col("6a6c70", 7))
	for s: float in [-1.0, 1.0]:      # cartel de la estacion
		_box(Vector3(10.0 + 0.9 * s, 1.7, 0.9), Vector3(0.1, 1.8, 0.1), col("e8e4da", 1))
	_box(Vector3(10.0, 2.35, 0.9), Vector3(2.4, 0.95, 0.08), col("f8f6ee", 1))
	_box(Vector3(10.0, 2.08, 0.95), Vector3(2.4, 0.1, 0.03), col("3a7ab8", 1))
	_words("下灘", Vector3(10.0, 2.5, 0.96), 0.42)
	_words("Shimonada", Vector3(10.0, 2.22, 0.97), 0.17)
	_words("下灘", Vector3(10.0, 2.45, 0.85), 0.42, "1c1210", PI)
	# la via
	for i in 90:
		_box(_al_suelo(-54.0 + i * 1.2, 4.4, 0.16), Vector3(0.28, 0.16, 2.2), col("5e4c3e", 4))
	for s: float in [-0.53, 0.53]:
		for i in 18:
			_beam(_al_suelo(-54.0 + i * 6.0, 4.4 + s, 0.34), _al_suelo(-48.0 + i * 6.0, 4.4 + s, 0.34), 0.09, col("8a7a70", 7))
	for x: float in [-20.0, 20.0]:      # faroles
		_tube(Vector3(x, 0.8, -1.7), Vector3(x, 4.6, -1.7), 0.07, 0.06, col("e8e4da", 1), 8)
		_box(Vector3(x, 4.6, -1.2), Vector3(0.3, 0.12, 1.0), col("ffe2a8", 3))


func _sombrillas() -> void:
	for i in 3:
		var p := _al_suelo(i * 4.0 - 4.0, 0)
		_modelo("sombrilla", _here * Transform3D(Basis(Vector3.UP, 0.4 * i), p), 200.0)


func _banderines() -> void:
	for i in 6:
		var p := _al_suelo(i * 14.0 - 35.0, 3.0 * sin(i * 1.7))
		_tube(p, p + Vector3.UP * 3.0, 0.04, 0.03, col("e8e4da", 1), 6)
		_box(p + Vector3(0.45, 2.6, 0), Vector3(0.9, 0.6, 0.02), col(["e04a30", "f0b83a", "3a8ac8"][i % 3], 1))


# --------------------------------------------------------------- castillos

func _del_castillo(id: String, e: float) -> void:
	var p := Vector3(0, -1.0, 0)
	_modelo(id, _here * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), p), 0.0)
	_wall(Vector3(0, 12.0 * e, 0), Vector3(22, 30, 22) * e)


func _castillo() -> void: _del_castillo("castillo", 1.45)
func _castillo_verde() -> void: _del_castillo("castillo_verde", 1.35)


func _muralla() -> void:      ## muralla blanca con aspilleras sobre base de piedra, y torrecitas en las esquinas
	var a := _dato(0, 60.0)
	for f in 4:
		var b := Basis(Vector3.UP, f * PI * 0.5)
		for i in 20:
			var x0 := -a + i * a * 0.1
			var x1 := x0 + a * 0.1
			if f == 0 and absf((x0 + x1) * 0.5) < 7.0:
				continue
			var p := b * Vector3(x0, 0, a)
			var q := b * Vector3(x1, 0, a)
			var h := maxf(_suelo(p.x, p.z), _suelo(q.x, q.z))
			var c := Vector3((p.x + q.x) * 0.5, h, (p.z + q.z) * 0.5)
			_box(c + Vector3(0, -0.8, 0), Vector3(a * 0.1, 4.2, 1.5), col("7d7a72", 5), f * PI * 0.5)
			_box(c + Vector3(0, 2.4, 0), Vector3(a * 0.1, 2.2, 0.5), col("f4f1e8", 1), f * PI * 0.5)
			_box(c + Vector3(0, 3.62, 0), Vector3(a * 0.1 + 0.05, 0.24, 1.3), col(TILE, 2), f * PI * 0.5)
			_wall(c + Vector3(0, 1.0, 0), Vector3(a * 0.1, 6.0, 1.0), f * PI * 0.5)
			for s: float in [-0.25, 0.25]:
				_box(c + b * Vector3(a * 0.1 * s, 2.5, 0.26), Vector3(0.24, 0.5, 0.04), col("2a2624", 1), f * PI * 0.5)
		var e := b * Vector3(a, 0, a)
		var y := _suelo(e.x, e.z)
		_both(Vector3(e.x, y + 0.6, e.z), Vector3(8.6, 5.4, 8.6), col("7d7a72", 5))
		_both(Vector3(e.x, y + 5.2, e.z), Vector3(7.2, 4.2, 7.2), col("f4f1e8", 1))
		_roof(9.6, 9.6, y + 7.2, 2.4, 0.4, col(TILE, 2), Vector3(e.x, 0, e.z), 1.0, "f4f1e8")
	_h[7] = [a]


func _puerta_castillo() -> void:
	var w := col("4a3022", 4)
	for s: float in [-1.0, 1.0]:
		_both(Vector3(5.4 * s, 2.0, 0), Vector3(3.2, 7.0, 5.4), col("7d7a72", 5))
		_box(Vector3(3.5 * s, 2.5, 0), Vector3(0.7, 5.6, 0.7), w)
		_box(Vector3(3.0 * s, 2.3, -1.8), Vector3(0.3, 4.6, 3.0), w)
	_box(Vector3(0, 5.3, 0), Vector3(14.0, 0.9, 5.2), w)
	_both(Vector3(0, 7.2, 0), Vector3(13.4, 3.0, 4.6), col("f4f1e8", 1))
	for i in 5:
		_box(Vector3(-4.8 + i * 2.4, 7.3, 2.34), Vector3(0.9, 1.2, 0.06), col("2a2624", 1))
	_roof(16.4, 7.8, 8.7, 2.6, 0.45, col(TILE, 2), Vector3.ZERO, 1.2, "f4f1e8")


func _cerezos() -> void:
	var r := _dato(0, 107.0)
	var az := _az(9)
	var xf: Array = []
	for i in 72:
		var u := i / 72.0 * 4.0
		var f := int(u)
		var q := Basis(Vector3.UP, f * PI * 0.5) * Vector3((fposmod(u, 1.0) * 2.0 - 1.0) * r, 0, r + az.randf_range(0, 4))
		var p := _here * q
		if Pais.hay_agua(p.x, p.z) or Pais.ruta(p.x, p.z).x < 14.0 or f == 0 and absf(q.x) < 12.0:
			continue
		p.y = Pais.height(p.x, p.z) - 0.15
		xf.append(Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3.ONE * az.randf_range(0.8, 1.15)), p))
	_arbol("sakura", xf)


func _pisa_senda(p: Vector3, m: float) -> bool:
	for l: PackedVector3Array in sendas:
		for q in l:
			if Vector2(q.x - p.x, q.z - p.z).length_squared() < m * m:
				return true
	return false


func _ruinas() -> void:      ## muros de piedra del castillo del cielo
	var az := _az(4)
	for q: Array in [[0.0, 0.0, 26.0, 20.0, 3.2], [-26.0, 8.0, 18.0, 14.0, 2.2], [24.0, 4.0, 16.0, 16.0, 2.0], [4.0, 24.0, 20.0, 12.0, 1.6]]:
		var c := Vector3(q[0], 0, q[1])
		var y := _suelo(c.x, c.z)
		for f in 4:
			var b := Basis(Vector3.UP, f * PI * 0.5)
			var l: float = q[2] if f % 2 == 0 else q[3]
			var d: float = (q[3] if f % 2 == 0 else q[2]) * 0.5
			var n := int(l / 1.7)
			for i in n:
				var x := (i + 0.5) / n * l - l * 0.5
				if f == 2 and absf(x) < 2.0:      # se entra por el lado del camino
					continue
				var p := c + b * Vector3(x, 0, d)
				var h: float = q[4] * az.randf_range(0.7, 1.05)
				if _pisa_senda(_here * p, 2.4):
					continue
				_box(Vector3(p.x, _suelo(p.x, p.z) + h * 0.5 - 0.5, p.z), Vector3(l / n + 0.06, h + 1.0, az.randf_range(1.0, 1.4)), col(["8b877c", "7c796f", "97938a"][az.randi() % 3], 5), f * PI * 0.5)
				_wall(Vector3(p.x, y + h * 0.5 - 0.5, p.z), Vector3(l / n + 0.1, h + 1.0, 1.2), f * PI * 0.5)
	var xf: Array = []
	for i in 3:
		xf.append(Transform3D(Basis.IDENTITY, ward.origin * 0.0 + _here * _al_suelo(-30.0 + i * 34.0, -16.0 + 7.0 * i, -0.1)))
	_arbol("sakura", xf)



func _nubes() -> void:      ## el mar de nubes que tapa el valle al amanecer
	var b := MeshBuffer.new()
	var n := 30
	var l := 900.0
	var base := ward.origin.y + 27.0 - _here.origin.y
	for j in n:
		for i in n:
			var q: Array = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var x := ((i + c.x) / float(n) - 0.5) * l
				var z := ((j + c.y) / float(n) - 0.5) * l
				var o := 4.0 * sin(x * 0.031 + z * 0.017) + 3.5 * sin(z * 0.043 - x * 0.02) + 2.5 * sin(x * 0.083 + z * 0.061)
				q.append([Vector3(x, base + o, z), clampf(1.5 - Vector2(x, z).length() / (l * 0.33), 0.0, 1.0), smoothstep(-8.0, 8.0, o)])
			var k := b.v.size()
			for e: Array in q:
				b.vert(e[0], Vector3.UP, Vector2.ZERO, Color(lerpf(0.62, 1.0, e[2]), lerpf(0.60, 0.95, e[2]), lerpf(0.78, 0.98, e[2]), e[1]))
			b.quad(k + 3, k + 2, k + 1, k)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	var mt := StandardMaterial3D.new()
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.vertex_color_use_as_albedo = true
	mt.albedo_color = Color(0.95, 0.94, 0.97, 0.94)
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mt)
	_mar_nubes = MeshInstance3D.new()
	_mar_nubes.mesh = m
	_mar_nubes.transform = _here
	_mar_nubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mar_nubes)
	_here_nubes = _here.origin


# --------------------------------------------------------------- flores y nieve

func _glicinas() -> void:      ## tunel de glicinas: arcos de hierro y racimos violetas que cuelgan
	var l := _senda(_h, 2.0)
	var arco: Array = []
	var flor: Array = []
	var az := _az(5)
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		var t := Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), ward.at(l[i].x, l[i].y, 0.0))
		arco.append(t)
		for k in 30:
			var a := lerpf(0.10, PI - 0.10, k / 29.0)
			var q := Vector3(cos(a) * 3.15, 1.7 + sin(a) * 1.75, az.randf_range(-1.0, 1.0))
			flor.append(t * Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3(1, az.randf_range(0.7, 1.35), 1)), q))
	_muchos(_pieza(_arco_hierro), arco, 200.0)
	_muchos(_pieza(_racimo.bind(["b07ad0", "cf9fe4", "ecd2f6"])), flor, 170.0)


func _arco_hierro() -> void:
	var c := col("4a5a4a", 7)
	for i in 10:
		var a := i * PI / 10.0
		var b := (i + 1) * PI / 10.0
		_beam(Vector3(cos(a) * 3.2, 1.75 + sin(a) * 1.8, 0), Vector3(cos(b) * 3.2, 1.75 + sin(b) * 1.8, 0), 0.07, c)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(3.2 * s, 0.8, 0), Vector3(0.07, 1.95, 0.07), c)
		for h: float in [0.9, 1.75]:
			_box(Vector3(3.2 * s, h, 0), Vector3(0.04, 0.04, 2.0), c)
		for k in 5:      # la enredadera
			_hojas(Vector3(3.2 * s, 0.35 + k * 0.42, -0.8 + k * 0.4), k + 3 * int(s), 0.42)
	for i in 9:
		var a := (i + 0.5) * PI / 9.0
		_hojas(Vector3(cos(a) * 3.3, 1.85 + sin(a) * 1.85, 0.7 * sin(i * 2.3)), i, 0.5)


## Ramito de hojas sueltas.
func _hojas(at: Vector3, n: int, r: float) -> void:
	for k in 7:
		var a := k * 2.4 + n
		var d := Vector3(cos(a), 0.6 * sin(k * 1.7 + n), sin(a)) * r
		var w := Vector3(-sin(a), 0.3, cos(a)) * 0.13
		var c := col(["4f8a3c", "6fa84c", "8cc05e"][(k + n) % 3], 1)
		_b.quad_pts(at + d * 0.2 - w * 0.3, at + d * 0.2 + w * 0.3, at + d * 0.7 + w, at + d - w * 0.2, Vector2.ONE, c)
		_b.quad_pts(at + d * 0.7 + w, at + d * 0.2 + w * 0.3, at + d * 0.2 - w * 0.3, at + d - w * 0.2, Vector2.ONE, c)


func _racimo(c: Array) -> void:
	for i in 6:
		var y := -i * 0.16
		var r := 0.13 * (1.0 - i / 6.6)
		_tube(Vector3(0, y, 0), Vector3(0, y - 0.17, 0), r, r * 0.86, col(c[mini(i / 2, 2)], 1), 5)
	_b.quad_pts(Vector3(-0.22, 0.05, -0.2), Vector3(0.22, 0.05, -0.2), Vector3(0.22, 0.02, 0.2), Vector3(-0.22, 0.02, 0.2), Vector2.ONE, col("7fae52", 1))


func _glicina_domo() -> void:      ## la glicina vieja: una sola planta que hace de techo
	_tube(Vector3(0, -0.4, 0), Vector3(0.5, 2.4, 0.2), 0.8, 0.5, col("6a5242", 4), 10)
	for i in 8:
		var a := i * TAU / 8.0
		_tube(Vector3(0.4, 2.2, 0.2), Vector3(cos(a) * 7.0, 3.9, sin(a) * 7.0), 0.26, 0.08, col("6a5242", 4), 7)
		_box(_al_suelo(cos(a) * 8.0, sin(a) * 8.0, 2.0), Vector3(0.14, 4.4, 0.14), col("8a7256", 4))
	_wall(Vector3(0, 1.0, 0), Vector3(1.4, 3.0, 1.4))
	var az := _az(7)
	var xf: Array = []
	for i in 520:
		var a := az.randf() * TAU
		var r := sqrt(az.randf()) * 9.5
		xf.append(_here * Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1.1, az.randf_range(0.8, 1.7), 1.1)), Vector3(cos(a) * r, 4.3 - r * 0.03, sin(a) * r)))
	_muchos(_pieza(_racimo.bind(["b884d8", "d6acea", "f2dcfa"])), xf, 200.0)


## Miles de flores: los lugares se calculan en otro hilo y las matas se suman de a unas pocas por cuadro.
var _hilos: Array[int] = []
## Otro hilo todavia esta calculando para este lugar: no se puede soltar (Barre pregunta).
func ocupado() -> bool: return _hilos.any(func(t: int) -> bool: return not WorkerThreadPool.is_task_completed(t))


func _exit_tree() -> void:
	for t in _hilos: Warm.esperar(t)
	_hilos.clear()


func _campo_flor(id: String, r: float, n: int) -> void:
	var m := _mata(id)
	var aca := _here
	_hilos.append(WorkerThreadPool.add_task(func() -> void: _poner_flores.call_deferred(m, _lugares_flor(id, r, n, aca))))


func _poner_flores(m: Mesh, xf: Array) -> void:
	var by := {}
	for t: Transform3D in xf:
		var c := Vector2i(floori(t.origin.x / 50.0), floori(t.origin.z / 50.0))
		if not by.has(c): by[c] = []
		by[c].append(t)
	for c: Vector2i in by:
		_muchos(m, by[c], 90.0)
		await get_tree().process_frame
		if not is_inside_tree(): return


func _lugares_flor(id: String, r: float, n: int, aca: Transform3D) -> Array:
	var az := _az(11)
	var xf: Array = []
	var sen := PackedVector2Array()
	for c: Dictionary in sitio.caminos:
		var l := PackedVector2Array()
		for i in range(0, c.p.size(), 2):
			l.append(Vector2(c.p[i], c.p[i + 1]))
		sen.append_array(_parejo(l, 3.0))
	for i in n:
		var a := az.randf() * TAU
		var d := sqrt(az.randf()) * r
		var q := aca * Vector3(cos(a) * d, 0, sin(a) * d)
		if id == "lavanda":      # en hileras
			var f: Vector3 = aca.basis.x
			var u := (q - aca.origin).dot(f)
			q += f * (roundf(u / 1.5) * 1.5 - u)
		var l := Vector2(q.x - ward.origin.x, q.z - ward.origin.z)
		var ok := true
		for s: Vector2 in sen:
			if s.distance_squared_to(l) < 7.5:
				ok = false
				break
		if ok:
			xf.append(Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3.ONE * az.randf_range(1.0, 1.6)), Vector3(q.x, ward.height(q.x, q.z) - 0.03, q.z)))
	return xf


func _flores_azules() -> void: _campo_flor("nemofila", _dato(0, 88.0), [2600, 4200, 6500, 9000][GraphicsSettings.level])
func _lavanda() -> void: _campo_flor("lavanda", _dato(0, 48.0), [1400, 2400, 3800, 5200][GraphicsSettings.level])


func _estanque_azul() -> void:      ## agua celeste lechosa con troncos blancos parados adentro
	var az := _az(12)
	var y := Pais.nivel(_here.origin.x, _here.origin.z) - _here.origin.y
	for i in 46:
		var a := az.randf() * TAU
		var r := sqrt(az.randf())
		var p := Vector3(cos(a) * r * _dato(0, 46.0) * 0.8, y - 1.6, sin(a) * r * _dato(1, 34.0) * 0.8)
		var h := az.randf_range(4.5, 9.0)
		var t := p + Vector3(az.randf_range(-0.4, 0.4), h, az.randf_range(-0.4, 0.4))
		_tube(p, t, 0.15, 0.05, col("ece8de", 1), 6)
		for k in 3:
			var o := p.lerp(t, 0.55 + 0.14 * k)
			var d := Vector3(cos(a + k * 2.1), 0.7, sin(a + k * 2.1)) * az.randf_range(0.6, 1.3)
			_beam(o, o + d, 0.05, col("ece8de", 1))
	var b := MeshBuffer.new()      # la lechosidad celeste, apenas arriba del agua
	var n := 40
	for i in n:
		var a := i * TAU / n
		var c := (i + 1) * TAU / n
		b.quad_pts(Vector3(0, y + 0.04, 0), Vector3(0, y + 0.04, 0), Vector3(cos(c) * 60.0, y + 0.04, sin(c) * 48.0), Vector3(cos(a) * 60.0, y + 0.04, sin(a) * 48.0), Vector2.ONE)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	var mt := StandardMaterial3D.new()
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.22, 0.66, 0.86, 0.72)
	mt.roughness = 0.12
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mt)
	var o := MeshInstance3D.new()
	o.mesh = m
	o.transform = _here
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)


func _puesto_helado() -> void:
	_modelo("kakigori", _here, 200.0, Vector3(2.4, 2.2, 1.6))
	_words("ラベンダーソフト", Vector3(0, 2.75, 0.5), 0.26, "6a3fb0")


func _onsen_monos() -> void:      ## la pileta termal con los monos adentro
	var y := _suelo(0, 0) + 0.55
	var az := _az(2)
	for i in 30:
		var a := i * TAU / 30.0
		var p := Vector3(cos(a) * 7.0, 0, sin(a) * 5.4)
		_piedra(_al_suelo(p.x, p.z, -0.5), Vector3(az.randf_range(0.7, 1.1), az.randf_range(1.2, 1.7), az.randf_range(0.7, 1.1)), a * 3.0, ["7a7674", "8c8885", "6c6966"][i % 3])
	_wall(Vector3(0, y - 0.8, 0), Vector3(12.0, 0.4, 9.0))
	_espejo_agua(Vector3(0, y, 0), 6.4)
	for i in 11:
		var a := az.randf() * TAU
		var r := az.randf_range(2.0, 6.0) if i < 7 else 7.2
		var p := Vector3(cos(a) * r, y - 0.34 if i < 7 else _suelo(cos(a) * 7.2, sin(a) * 5.8) + 0.9, sin(a) * r * 0.78)
		_modelo("macaco", _here * Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3.ONE * az.randf_range(0.9, 1.25)), p), 130.0)
	for i in 3:
		_vapor(_here * Vector3(i * 4.0 - 4.0, y + 0.4, 0), 3.4, 1.6)


# --------------------------------------------------------------- montaña

func _salon_colgado() -> void:      ## el mirador de Yamadera, colgado de la roca sobre pilotes
	var w := col("6a4a34", 4)
	var y := _suelo(0, 0) + 1.2
	for x: float in [-5.0, -1.7, 1.7, 5.0]:
		for z: float in [-3.4, 0.0, 3.4]:
			var g := _suelo(x, z) - 1.0
			_box(Vector3(x, (y + g) * 0.5, z), Vector3(0.32, y - g, 0.32), w)
			_box(Vector3(x, y + 1.6, z), Vector3(0.26, 3.2, 0.26), w)
	_both(Vector3(0, y, 0), Vector3(12.0, 0.3, 8.4), col("a5835c", 4))
	for s: Array in [[Vector3(-5.9, y, 4.1), Vector3(5.9, y, 4.1)], [Vector3(-5.9, y, -4.1), Vector3(-5.9, y, 4.1)], [Vector3(5.9, y, -4.1), Vector3(5.9, y, 4.1)]]:
		for h: float in [0.5, 0.95]:
			_beam(s[0] + Vector3(0, h, 0), s[1] + Vector3(0, h, 0), 0.1, w)
		_solid.append([Transform3D(Basis.looking_at((s[1] - s[0] as Vector3).normalized()), (s[0] + s[1]) * 0.5 + Vector3.UP * 0.6), Vector3(0.12, 1.2, (s[0] as Vector3).distance_to(s[1]))])
	_roof(15.0, 11.4, y + 3.2, 3.4, 0.5, col("6a4c36", 2), Vector3.ZERO, 1.4, WOOD)
	for s: float in [-1.0, 1.0]:      # la roca de atras
		_piedra(Vector3(9.0 * s, y - 9.0, -7.0), Vector3(6.5, 14.0, 5.0), s * 2.0, "8a8478")
	# pasarela hasta el camino
	var o := Vector3(0, y, -4.2)
	for k in 9:
		var q := Vector3(0, 0, -4.2 - k * 1.3)
		var g := _suelo(0, q.z - 1.3)
		if g > y - 0.4 or k == 8:
			q = Vector3(0, maxf(g, y - 4.0), q.z - 1.3)
			_beam(o, q, 2.4, col("a5835c", 4), 0.2)
			_solid.append([Transform3D(Basis.looking_at((q - o).normalized()), (o + q) * 0.5), Vector3(2.4, 0.2, o.distance_to(q) + 0.4)])
			break


func _jizos() -> void:
	var l := _senda(_h, 4.0)
	var xf: Array = []
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		var q := l[i] + Vector2(-d.y, d.x) * 2.3
		xf.append(Transform3D(Basis(Vector3.UP, atan2(-Vector2(-d.y, d.x).x, -Vector2(-d.y, d.x).y)), ward.at(q.x, q.y, -0.05)))
	_muchos(Models.japon("jizo"), xf, 110.0)


func _pagoda_vieja() -> void:      ## Haguro: cinco pisos de madera sin pintar, sola entre los cedros
	_tiers(5, 5.2, 0.34, 4.0, col("8a7a66", 4), col("5e5044", 4), col("7a6c5c", 2), 0.6)


func _salon_paja() -> void:      ## el salon de los tres dioses, con techo de paja de dos metros de espesor
	_hall(22.0, 15.0, 5.0, 1.4, col("7a6242", 4), col("c9b18a", 4), col("b8341f", 1), 8.5)
	_altar(Vector3(0, 1.4, 6.0), 3.0)
	_box(Vector3(0, 6.9, 8.4), Vector3(23.0, 0.8, 1.6), col("8a7048", 4))


func _cedros() -> void:      ## cedros gigantes a los dos lados de la escalera
	var l := _senda(_h, 6.4)
	var az := _az(13)
	var xf: Array = []
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		for s: float in [-1.0, 1.0]:
			for f in 2:
				var q := l[i] + Vector2(-d.y, d.x) * s * (6.6 + f * 6.2 + az.randf()) + d * az.randf_range(-1.5, 1.5)
				xf.append(Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3(1.05, az.randf_range(1.25, 1.6), 1.05)), ward.at(q.x, q.y, -0.2)))
	_arbol("pine_b", xf)


func _gatos() -> void:      ## los estantes con cientos de gatos que saludan
	var az := _az(3)
	for f in 5:
		_box(Vector3(0, 0.22 + f * 0.36, -f * 0.55), Vector3(7.2, 0.45 + f * 0.0, 0.55), col("a5835c", 4))
		_wall(Vector3(0, 0.2 + f * 0.36, -f * 0.55), Vector3(7.2, 0.5, 0.55))
	var xf: Array = []
	var m := Models.japon("neko")
	for f in 5:
		for i in 13:
			xf.append(_here * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * az.randf_range(0.17, 0.32)), Vector3(-3.3 + i * 0.55, 0.44 + f * 0.36, -f * 0.55)))
	_muchos(m, xf, 60.0)
	_modelo("neko", _here * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.4), Vector3(5.6, 0, 0.6)), 160.0, Vector3(1.4, 2.0, 1.2))


# --------------------------------------------------------------- el festival de verano

var _fuegos_: Fireworks
var _ronda: Array = []           ## los que bailan alrededor de la torre: [Human, angulo]
var _centro_ronda := Transform3D.IDENTITY


func _puesto_feria() -> void:
	_puestos.append([_here, null, _puestos.size()])
	var q: Array = PUESTOS[int(_dato(0, 0.0))]
	var n := int(_dato(0, 0.0))
	_modelo("puesto_a" if n % 2 == 0 else "puesto_b", _here, 240.0, Vector3(3.1, 2.6, 2.1))
	var c := col(q[4], 10)
	_both(Vector3(0, 2.32, 1.15), Vector3(3.24, 0.66, 0.05), c)
	for s: float in [-1.0, 1.0]:
		_both(Vector3(1.60 * s, 2.32, 0.05), Vector3(0.05, 0.66, 2.24), c)
	_box(Vector3(0, 2.69, 1.15), Vector3(3.34, 0.07, 0.09), col("5a3a24", 4))
	_words(q[0], Vector3(0, 2.32, 1.185), minf(0.52, 2.9 / String(q[0]).length()), q[5])
	for s: float in [-1.0, 1.0]:
		_words(q[0], Vector3(1.635 * s, 2.32, 0.05), minf(0.40, 2.0 / String(q[0]).length()), q[5], PI * 0.5 * s)
	for i in 4:
		_farolito(Vector3(-1.35 + i * 0.9, 1.74, 1.22), 0.13, "ff7a3a" if i % 2 else "fff0d0")
	match q[1]:
		"mascaras":
			var xf: Array = []
			for i in 15:
				xf.append(_here * Transform3D(Basis(Vector3.UP, 0.12 * sin(i * 2.3)), Vector3(-1.3 + (i % 5) * 0.65, 1.02 + int(i / 5.0) * 0.40, 1.16)))
			_muchos(Models.japon("mascara"), xf, 70.0)
			_box(Vector3(0, 1.45, 1.10), Vector3(3.0, 1.3, 0.03), col("8a6a44", 4))
		"peces":
			_box(Vector3(0, 0.30, 1.75), Vector3(2.5, 0.5, 1.1), col("2a78c8", 1))
			_espejo_agua(Vector3(0, 0.57, 1.75), 0.5)
			for i in 9:
				_box(Vector3(-1.0 + i * 0.25, 0.575, 1.75 + 0.3 * sin(i * 2.1)), Vector3(0.14, 0.03, 0.05), col("ff5a1a" if i % 3 else "fff0e8", 1), i * 1.3)
		"tiro":
			for f in 3:
				_box(Vector3(0, 1.08 + f * 0.28, 0.55 - f * 0.2), Vector3(2.7, 0.04, 0.2), col("8a6a44", 4))
				for i in 8:
					_box(Vector3(-1.2 + i * 0.34, 1.19 + f * 0.28, 0.55 - f * 0.2), Vector3(0.16, 0.18, 0.1), col(["e04a5a", "f0c030", "4a9ae0", "6ac070", "b070d0"][(i * 3 + f) % 5], 1))


func _farolito(at: Vector3, r: float, c: String) -> void:
	_tube(at, at + Vector3.UP * r * 1.2, r * 0.62, r, col(c, 10), 9)
	_tube(at + Vector3.UP * r * 1.2, at + Vector3.UP * r * 2.4, r, r * 0.62, col(c, 10), 9)
	_box(at + Vector3.UP * r * 2.45, Vector3(r, 0.03, r), col("1a1614", 1))


func _guirnalda(a: Vector3, z: Vector3, n: int) -> void:      ## soga con faroles que cuelga entre dos puntos
	var de := a
	for i in range(1, n + 1):
		var u := float(i) / n
		var p := a.lerp(z, u) - Vector3.UP * sin(u * PI) * a.distance_to(z) * 0.07
		_beam(de, p, 0.025, col("2a2420", 1))
		if i < n:
			_farolito(p - Vector3.UP * 0.62, 0.24, ["ff4a2a", "fff2dc", "ffb03a"][i % 3])
		de = p


func _farolitos() -> void:      ## faroles de papel que cruzan la calle de los puestos
	var l := _senda(_h, 12.5)
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		var s := Vector2(-d.y, d.x) * 6.1
		var q: Array = []
		for k: float in [-1.0, 1.0]:
			var p := l[i] + s * k + d * 6.2
			var g := ward.at(p.x, p.y, 0.0) - _here.origin
			g = _here.basis.inverse() * g
			_tube(g - Vector3.UP * 0.3, g + Vector3.UP * 4.6, 0.07, 0.06, col("a03020", 4), 7)
			q.append(g + Vector3.UP * 4.5)
		_guirnalda(q[0], q[1], 8)


func _yagura() -> void:      ## la torre del tambor: madera, telas rojas y blancas, y guirnaldas para todos lados
	var m := col("9a6a3c", 4)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_tube(Vector3(1.9 * sx, -0.4, 1.9 * sz), Vector3(1.7 * sx, 6.6, 1.7 * sz), 0.12, 0.10, m, 8)
			_wall(Vector3(1.8 * sx, 1.4, 1.8 * sz), Vector3(0.3, 2.8, 0.3))
	_both(Vector3(0, 2.9, 0), Vector3(4.4, 0.18, 4.4), m)
	for q: float in [0.0, 0.5, 1.0, 1.5]:
		var b := Basis(Vector3.UP, PI * q)
		_beam(b * Vector3(-1.8, 0.2, 1.8), b * Vector3(1.75, 2.8, 1.8), 0.07, m)
		_beam(b * Vector3(-1.9, 3.75, 1.85), b * Vector3(1.9, 3.75, 1.85), 0.08, m)
		for i in 10:      # tela a rayas rojas y blancas
			_box(b * Vector3(-1.98 + i * 0.44, 3.36, 2.16), Vector3(0.44, 0.74, 0.04), col("d8241c" if i % 2 else "fbf6ea", 1), PI * q)
			_box(b * Vector3(-1.98 + i * 0.44, 2.45, 2.16), Vector3(0.44, 0.66, 0.04), col("fbf6ea" if i % 2 else "d8241c", 1), PI * q)
		_words("祭", b * Vector3(0, 5.75, 2.32), 0.8, "fff4e0", PI * q)
		_box(b * Vector3(0, 5.75, 2.22), Vector3(1.3, 1.1, 0.06), col("c01c18", 1), PI * q)
		for i in 5:
			_farolito(b * Vector3(-1.8 + i * 0.9, 4.95, 2.25), 0.20, "ff5a30" if i % 2 else "fff2dc")
	_roof(5.0, 5.0, 6.5, 1.3, 0.35, col("3a4450", 3))
	_modelo("taiko", _here * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3(0, 2.99, 0.3)), 200.0)
	_modelo("taiko", _here * Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.4)), 120.0, Vector3(1.0, 1.2, 1.0))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := _al_suelo(cos(a) * 18.5, sin(a) * 18.5)
		_tube(p - Vector3.UP * 0.3, p + Vector3.UP * 5.0, 0.08, 0.07, col("a03020", 4), 7)
		_guirnalda(Vector3(cos(a) * 2.6, 6.7, sin(a) * 2.6), p + Vector3.UP * 4.9, 9)
	_centro_ronda = _here


func _carro_ramen() -> void: _modelo("carro_ramen", _here, 260.0, Vector3(2.6, 2.6, 2.0))
func _toro_musgo() -> void: _modelo("toro_musgo", _here, 200.0, Vector3(0.8, 2.4, 0.8))
func _banco_jp() -> void: _modelo("banco_jp", _here, 140.0, Vector3(1.8, 0.45, 0.5))


func _fuegos() -> void:
	_fuegos_ = Fireworks.new()
	add_child(_fuegos_)
	_fuegos_.global_position = _here.origin
	_fuegos_.scale = Vector3.ONE * 2.4      # grandes, como en los festivales de verano


static func hay_fuegos() -> bool: return Life.hour() >= 20.0 and Life.hour() < 21.5


## Quien atiende cada puesto: aparece cuando alguien anda cerca. Con menos calidad, menos puesteros a la vez.
var _puestos: Array = []
func _atienden() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null or Engine.get_process_frames() % 9 != 0:
		return
	var hay := 0
	for q: Array in _puestos:
		if q[1] != null and c.global_position.distance_to(q[0].origin) > 52.0:
			q[1].queue_free()
			q[1] = null
		hay += int(q[1] != null)
	if hay >= [3, 6, 10, 14][GraphicsSettings.level] or Life.hour() < 9.0:
		return
	var cual: Array = []
	var d := 40.0
	for q: Array in _puestos:
		var l := c.global_position.distance_to(q[0].origin)
		if q[1] == null and l < d:
			d = l
			cual = q
	if cual.is_empty():
		return
	var l := Look.random_look(_az(70 + int(cual[2])))
	l.a_body = "f_yukata" if l.sex == "f" else "m_yukata"
	l.a_de = l.outfit
	l.top = Look.YUKATA[(int(cual[2]) * 3) % Look.YUKATA.size()]
	var h := Human.create(l, true)
	add_child(h)
	h.global_transform = (cual[0] as Transform3D) * Transform3D(Basis(Vector3.UP, PI), Vector3(0.35 if int(cual[2]) % 2 else -0.4, 0.05, -0.55))
	h.play(["idle", "wave", "idle2", "cook", "talk"][int(cual[2]) % 5], 0.9)
	cual[1] = h


## Diez vecinos en yukata bailan bon odori de noche, solo cuando se los puede ver.
func _bailan(dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	var si := c != null and (Life.hour() > 17.5 or Life.hour() < 0.5) and c.global_position.distance_to(_centro_ronda.origin) < 75.0
	if si and _ronda.size() < [4, 6, 8, 10][GraphicsSettings.level] and Engine.get_process_frames() % 12 == 0:
		var r := _az(40 + _ronda.size())
		var l := Look.random_look(r)
		l.a_body = "f_yukata" if l.sex == "f" else "m_yukata"
		l.a_de = l.outfit
		l.top = Look.YUKATA[_ronda.size() % Look.YUKATA.size()]
		var h := Human.create(l, true)
		add_child(h)
		h.play("dance2" if _ronda.size() % 2 else "dance", 0.85)
		_ronda.append([h, TAU * _ronda.size() / 10.0])
	elif not si and not _ronda.is_empty():
		for q: Array in _ronda: q[0].queue_free()
		_ronda.clear()
	for q: Array in _ronda:
		q[1] += dt * 0.055
		var p := _centro_ronda * Vector3(cos(q[1]) * 7.4, 0, sin(q[1]) * 7.4)
		p.y = ward.height(p.x, p.z) + 0.06
		(q[0] as Human).global_transform = Transform3D(Basis.looking_at(((_centro_ronda.origin - p) * Vector3(1, 0, 1)).normalized()), p)


# --------------------------------------------------------------- por cuadro

func _process(dt: float) -> void:
	super(dt)
	if _centro_ronda != Transform3D.IDENTITY: _bailan(dt)
	if not _puestos.is_empty(): _atienden()
	if _fuegos_ and hay_fuegos(): _fuegos_.light()
	if _mar_nubes:
		var h := Life.hour()
		var k := smoothstep(3.6, 5.0, h) * smoothstep(9.0, 7.2, h)
		_mar_nubes.visible = k > 0.02
		(_mar_nubes.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = k * 0.94
		_mar_nubes.position.x = _here_nubes.x + sin(_t * 0.02) * 30.0
var _here_nubes := Vector3.ZERO

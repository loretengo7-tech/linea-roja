class_name Fauna
extends Node3D
## Los animales sueltos del campo y lo que hace el jugador al pasar: garzas en arrozales y arroyos, milanos que planean en circulos, libelulas rojas en
## otoño, peces que se escapan, y las variables `quien` (plantas que se apartan) y `pisa_agua` (ondas y barro en los arroyos). En Bajo no hay animales.

const GARZAS := 3
const MILANOS := 3
const LIBELULAS := 16
const PECES := 12
const SUSTO := 13.0
const LEJOS := 95.0

var _ga: MultiMeshInstance3D
var _mi: MultiMeshInstance3D
var _li: MultiMeshInstance3D
var _pe: MultiMeshInstance3D
var _garzas: Array = []               ## [lugar, giro, semilla, vuelo en segundos o -1, hacia donde, gesto, hasta cuando]
var _milanos: Array = []              ## [centro, radio, giro por segundo, fase, semilla]
var _peces: Array = []                ## [tramo, a lo largo 0-1, costado, sentido, rapidez, susto, semilla, fuerza al aparecer]
var _en := Vector3.INF
var _en_p := Vector3.INF
var _celda := Vector2i(1 << 20, 0)
var _reloj := 0.0
var _t := 0.0
var _turbio := Vector4.ZERO           ## x, z, cuanto (0 a 1), radio
var _az := RandomNumberGenerator.new()


func _init() -> void:
	name = "Fauna"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_ga = _muchos(garza(), _material("fauna"), GARZAS, true)
	var mm := _material("fauna")
	mm.set_shader_parameter("planea", 1.0)
	_mi = _muchos(milano(), mm, MILANOS, false)
	_li = _muchos(libelula(), _material("libelula"), LIBELULAS, false)
	var mp := _material("fauna")
	mp.set_shader_parameter("pez", 1.0)
	mp.render_priority = 1      # se dibujan despues del agua: se los ve como sombras bajo la superficie
	_pe = _muchos(pez(), mp, PECES, false)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("quien", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("pisa_agua", Vector4.ZERO)


## `quien` = el jugador, `radio` = lo que ocupa (0 si no esta), `rapidez` en m/s. `campo` = al aire libre en el pais.
func tick(dt: float, cam: Vector3, quien: Vector3, radio: float, rapidez: float, sky: WorldSky, campo: bool) -> void:
	RenderingServer.global_shader_parameter_set("quien", Vector4(quien.x, quien.y, quien.z, radio))
	_agua(dt, quien, radio, rapidez, campo)
	if campo: Arroyo.tick(dt, cam, float(sky.state.get("rain", 0.0)) if sky.nevando < 0.05 else 0.0)
	var vale: bool = campo and GraphicsSettings.look > 0 and not sky.indoor
	var llueve := float(sky.state.get("rain", 0.0))
	var dia: bool = vale and sky.night < 0.45 and llueve < 0.35 and sky.nevando < 0.05
	_reloj += dt
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		if not dia:
			_garzas = _garzas.filter(func(g: Array) -> bool: return g[3] >= 0.0)
			_milanos.clear()
			_en = Vector3.INF
		elif _en.distance_to(cam) > 30.0:
			_en = cam
			_garza_nueva(cam, quien)
			_milano_nuevo(cam)
		_libelulas(cam, dia and llueve < 0.05 and sky.frio < 0.2 and float(sky.state.get("wind", 0.0)) < 0.6 and epoca(Life.season(), sky.hour))
		if not vale or sky.frio > 0.6:
			_peces.clear()
			_en_p = Vector3.INF
		elif _en_p.distance_to(cam) > 5.0:
			_en_p = cam
			_pez_nuevo(cam)
	_volar_garzas(dt, quien, rapidez)
	_volar_milanos(cam)
	_nadar(dt, cam, quien)


## Akatombo: de fines de verano al otoño, mas al atardecer.
static func epoca(estacion: int, hora: float) -> bool: return estacion == 3 and hora > 8.0 and hora < 18.0 or estacion == 2 and hora > 15.5 and hora < 18.8


# ---------------------------------------------------------------- pisar el agua

## Barro que se levanta al caminar por un arroyo y se va aclarando.
func _agua(dt: float, q: Vector3, radio: float, rapidez: float, campo: bool) -> void:
	var hondo := Pais.mojado(q.x, q.z) if campo and radio > 0.0 else 0.0
	var pisa: bool = hondo > 0.03 and q.y < Pais.suelo(q.x, q.z) + 0.6
	if pisa:
		var k := 1.0 - exp(-dt * (2.0 if _turbio.z > 0.05 else 60.0))
		_turbio.x = lerpf(_turbio.x, q.x, k)
		_turbio.y = lerpf(_turbio.y, q.z, k)
		_turbio.z = move_toward(_turbio.z, clampf(rapidez / 2.2, 0.15, 1.0), dt * 1.4)
		_turbio.w = 0.8 + radio * 1.3
	else:
		_turbio.z = maxf(0.0, _turbio.z - dt * 0.22)
		_turbio.w += dt * 0.18
	RenderingServer.global_shader_parameter_set("pisa_agua", _turbio if _turbio.z > 0.0 else Vector4.ZERO)


# ---------------------------------------------------------------- garzas

## Un lugar para una garza: arrozal abierto u orilla de arroyo, lejos de la ruta y de las casas. INF si no sirve.
static func sirve(x: float, z: float) -> Vector3:
	var b := Pais.bioma(x, z)
	if b.b > 0.35 or b.a > 0.3 or b.r > 0.55 or Pais.ruta(x, z).x < 12.0 or Pais.hay_agua(x, z) or not Pais.libre(x, z, 2.0) or Pais.placa(x, z, 8.0) != null: return Vector3.INF
	var m := Pais.mojado(x, z)
	if m > 0.35 or m <= 0.0 and b.g < 0.42: return Vector3.INF
	var h := Pais.suelo(x, z)
	return Vector3(x, h, z) if absf(Pais.suelo(x + 1.0, z) - h) < 0.35 and absf(Pais.suelo(x, z + 1.0) - h) < 0.35 else Vector3.INF


func _garza_nueva(cam: Vector3, quien: Vector3) -> void:
	_garzas = _garzas.filter(func(g: Array) -> bool: return (g[0] as Vector3).distance_to(cam) < LEJOS + 25.0)
	for i in 40:
		if _garzas.size() >= GARZAS: break
		var p := cam + Vector3(1, 0, 0).rotated(Vector3.UP, _az.randf() * TAU) * _az.randf_range(24.0, LEJOS)
		var l := sirve(p.x, p.z)
		if l.is_finite() and Vector2(l.x - quien.x, l.z - quien.z).length() > SUSTO + 6.0 and _garzas.all(func(g: Array) -> bool: return (g[0] as Vector3).distance_to(l) > 9.0):
			_garzas.append([l, _az.randf() * TAU, _az.randf(), -1.0, Vector3.ZERO, 0.0, _reloj + _az.randf_range(2.0, 9.0)])


func _volar_garzas(dt: float, quien: Vector3, rapidez: float) -> void:
	var mm := _ga.multimesh
	var n := 0
	for g: Array in _garzas:
		var d := Vector2(g[0].x - quien.x, g[0].z - quien.z).length()
		if g[3] < 0.0 and d < SUSTO + minf(rapidez, 25.0) * 0.6:
			var h: Vector3 = ((g[0] - quien) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, _az.randf_range(-0.7, 0.7))
			g[4] = (h + Vector3(0, 0.42, 0)) * _az.randf_range(6.0, 7.5)
			g[3] = 0.0
		var y := 0.0
		if g[3] >= 0.0:
			g[3] += dt
			g[0] += g[4] * dt * smoothstep(0.1, 1.4, g[3]) + Vector3(0, 1.1, 0) * dt * smoothstep(0.0, 0.4, g[3]) * smoothstep(2.0, 0.8, g[3])
			g[1] = lerp_angle(g[1], atan2(-g[4].x, -g[4].z), 1.0 - exp(-dt * 3.5))
			g[5] = move_toward(g[5], 0.0, dt * 4.0)
			y = smoothstep(0.0, 0.7, g[3])
		elif _reloj > g[6]:      # cada tanto baja la cabeza a pescar, o da un paso
			g[5] = sin(clampf((_reloj - g[6]) / 1.6, 0.0, 1.0) * PI)
			if _reloj > g[6] + 1.6:
				g[5] = 0.0
				g[6] = _reloj + _az.randf_range(3.0, 11.0)
				g[1] += _az.randf_range(-0.7, 0.7)
		if n < GARZAS:
			mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, g[1]), g[0]))
			mm.set_instance_custom_data(n, Color(g[2], y, g[5], 1.0))
			n += 1
	_garzas = _garzas.filter(func(g: Array) -> bool: return g[3] < 14.0)
	_listo(_ga, n, quien, 160.0)


# ---------------------------------------------------------------- milanos

func _milano_nuevo(cam: Vector3) -> void:
	_milanos = _milanos.filter(func(m: Array) -> bool: return Vector2(m[0].x - cam.x, m[0].z - cam.z).length() < 240.0)
	for i in 6:
		if _milanos.size() >= MILANOS: break
		var p := cam + Vector3(1, 0, 0).rotated(Vector3.UP, _az.randf() * TAU) * _az.randf_range(40.0, 170.0)
		if Pais.bioma(p.x, p.z).b > 0.6: continue
		var alto := maxf(Pais.suelo(p.x, p.z), cam.y - 6.0) + _az.randf_range(32.0, 58.0)
		var r := _az.randf_range(16.0, 30.0)
		_milanos.append([Vector3(p.x, alto, p.z), r, _az.randf_range(7.5, 9.5) / r * (1.0 if _az.randf() < 0.5 else -1.0), _az.randf() * TAU, _az.randf()])


func _volar_milanos(cam: Vector3) -> void:
	var mm := _mi.multimesh
	var n := 0
	for m: Array in _milanos:
		var a: float = m[3] + _reloj * m[2]
		var s := signf(m[2])
		var c: Vector3 = m[0] + Vector3(sin(_reloj * 0.05 + m[4] * 9.0) * 14.0, sin(_reloj * 0.11 + m[4] * 5.0) * 5.0, cos(_reloj * 0.043 + m[4] * 7.0) * 14.0)
		var p := c + Vector3(cos(a), 0, sin(a)) * float(m[1])
		var ad := Vector3(-sin(a), 0, cos(a)) * s
		var b := Basis(Vector3.UP, atan2(-ad.x, -ad.z)) * Basis(Vector3.BACK, 0.42 * -s)      # vuela recostado hacia adentro de la vuelta
		mm.set_instance_transform(n, Transform3D(b, p))
		mm.set_instance_custom_data(n, Color(m[4], 1.0, 0.0, 1.0))
		n += 1
	_listo(_mi, n, cam, 320.0)


# ---------------------------------------------------------------- libelulas

func _libelulas(cam: Vector3, hay: bool) -> void:
	if not hay:
		_li.visible = false
		_celda = Vector2i(1 << 20, 0)
		return
	var c := Vector2i(floori(cam.x / 7.0), floori(cam.z / 7.0))
	if c == _celda: return
	_celda = c
	var mm := _li.multimesh
	var n := 0
	for j in range(-2, 3):
		for i in range(-2, 3):
			var x := (c.x + i + Ambiente._az(c.x + i, c.y + j, 31)) * 7.0
			var z := (c.y + j + Ambiente._az(c.x + i, c.y + j, 32)) * 7.0
			if n >= LIBELULAS or Ambiente._az(c.x + i, c.y + j, 33) > 0.7 or Pais.ruta(x, z).x < 6.5: continue
			var b := Pais.bioma(x, z)
			if b.a > 0.2 or b.b > 0.6 or b.g + b.r * 0.35 < 0.15 and Pais.arroyo(x, z).x > 12.0: continue
			var y := maxf(Pais.suelo(x, z), Pais.nivel(x, z) if Pais.hay_agua(x, z) else -1000.0)
			mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(x, y + 1.35 + 0.8 * Ambiente._az(c.x + i, c.y + j, 34), z)))
			mm.set_instance_custom_data(n, Color(Ambiente._az(c.x + i, c.y + j, 35), 1.5, 1.7 + 1.6 * Ambiente._az(c.x + i, c.y + j, 36), 0.045))
			n += 1
	_listo(_li, n, cam, 40.0)


# ---------------------------------------------------------------- peces

func _pez_nuevo(cam: Vector3) -> void:
	_peces = _peces.filter(func(q: Array) -> bool: return Vector2(Pais.ar[int(q[0]) * 4] - cam.x, Pais.ar[int(q[0]) * 4 + 1] - cam.z).length() < 26.0)
	var tramos: Array[int] = []      # los que estan cerca
	for j in range(-1, 2):
		for i in range(-1, 2):
			for k: int in Pais._ac.get(Vector2i(floori(cam.x / 32.0) + i, floori(cam.z / 32.0) + j), PackedInt32Array()):
				var a := k * 4
				if a + 7 >= Pais.ar.size() or tramos.has(k): continue
				if Pais.ar[a + 3] > 1.4 and absf(Pais.ar[a + 2] - Pais.ar[a + 6]) < 0.35 and Pais.bioma(Pais.ar[a], Pais.ar[a + 1]).a < 0.35 and Vector2(Pais.ar[a] - cam.x, Pais.ar[a + 1] - cam.z).length() < 17.0: tramos.append(k)
	if tramos.is_empty(): return
	for i in PECES * 2:
		if _peces.size() >= PECES: break
		var k := tramos[(i / 5) % tramos.size()]      # en cardumen: de a cinco por tramo
		_peces.append([k, clampf(0.3 + 0.4 * Ambiente._az(k, 0, 41) + _az.randf_range(-0.22, 0.22), 0.05, 0.95), clampf((Ambiente._az(k, 0, 42) - 0.5) * 0.3 + _az.randf_range(-0.12, 0.12), -0.28, 0.28), -1.0, _az.randf_range(0.05, 0.22), 0.0, _az.randf(), 0.0])


func _nadar(dt: float, cam: Vector3, quien: Vector3) -> void:
	var mm := _pe.multimesh
	var n := 0
	for q: Array in _peces:
		var a: int = int(q[0]) * 4
		var p0 := Vector2(Pais.ar[a], Pais.ar[a + 1])
		var p1 := Vector2(Pais.ar[a + 4], Pais.ar[a + 5])
		var largo := maxf(p0.distance_to(p1), 0.5)
		var d := (p1 - p0) / largo
		var l := Vector2(-d.y, d.x)
		var ancho := lerpf(Pais.ar[a + 3], Pais.ar[a + 7], q[1])
		var c := p0.lerp(p1, q[1]) + l * ancho * float(q[2])
		var r := Vector2(quien.x, quien.z)
		if q[5] <= 0.0 and c.distance_to(r) < 2.6 and quien.y < Pais.ar[a + 2] + 2.5:      # sale disparado para el otro lado
			q[5] = 1.0
			q[3] = 1.0 if (c - r).dot(d) > 0.0 else -1.0
		q[5] = maxf(0.0, q[5] - dt * 0.55)
		var v := float(q[4]) * (0.4 + 0.6 * sin(_reloj * 0.6 + q[6] * 40.0)) + 3.4 * float(q[5]) * float(q[5])
		q[1] += v * float(q[3]) * dt / largo
		if q[5] <= 0.0 and _az.randf() < dt * 0.05: q[3] = -q[3]
		if q[1] < 0.02 or q[1] > 0.98:      # no pasa de un tramo al otro: pega la vuelta contra la orilla
			q[1] = clampf(q[1], 0.02, 0.98)
			q[3] = -q[3]
		q[7] = move_toward(q[7], 1.0, dt * 1.2)
		var y := lerpf(Pais.ar[a + 2], Pais.ar[a + 6], q[1]) - 0.015
		var ad := d * float(q[3])
		q.resize(9)
		q[8] = lerp_angle(q[8] if q[8] != null else atan2(-ad.x, -ad.y), atan2(-ad.x, -ad.y) + 0.25 * sin(_reloj * 0.7 + q[6] * 20.0), 1.0 - exp(-dt * 6.0))
		mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, q[8]).scaled(Vector3.ONE * (0.28 + 0.18 * float(q[6]))), Vector3(c.x, y, c.y)))
		mm.set_instance_custom_data(n, Color(q[6], 0.0, clampf(v * 0.4, 0.0, 1.0), 0.62 * float(q[7])))
		n += 1
	_listo(_pe, n, cam, 60.0)


func _listo(o: MultiMeshInstance3D, n: int, en: Vector3, r: float) -> void:
	o.multimesh.visible_instance_count = n
	o.visible = n > 0
	if n > 0: o.custom_aabb = AABB(en - Vector3.ONE * r, Vector3.ONE * r * 2.0)


# ---------------------------------------------------------------- mallas

static func _material(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	return m


func _muchos(malla: ArrayMesh, m: Material, n: int, sombra: bool) -> MultiMeshInstance3D:
	malla.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla
	mm.instance_count = n
	mm.visible_instance_count = 0
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.layers = 4
	o.visible = false
	add_child(o)
	return o


## Un tubo por puntos [lugar, radio x, radio y], cerrado en las puntas.
static func _tubo(s: SurfaceTool, l: Array, c: Array, a: float, n := 7) -> void:
	for i in l.size() - 1:
		for j in n:
			for q: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var e: Array = l[q.x]
				var t: Vector3 = ((l[mini(q.x + 1, l.size() - 1)][0] as Vector3) - (l[maxi(q.x - 1, 0)][0] as Vector3)).normalized()
				var u := Vector3.RIGHT
				var w := t.cross(u).normalized()
				var g := TAU * q.y / n
				var k: Color = c[mini(q.x, c.size() - 1)]
				s.set_color(Color(k.r, k.g, k.b, a))
				s.set_normal((u * cos(g) + w * sin(g)).normalized())
				s.add_vertex((e[0] as Vector3) + u * cos(g) * float(e[1]) + w * sin(g) * float(e[2]))


## Ala por tiras: [x, borde de adelante, borde de atras], de un lado y del otro. Las puntas de las plumas van en `punta`.
static func _alas(s: SurfaceTool, l: Array, y: float, c: Color, punta: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		for i in l.size() - 1:
			var a: Array = l[i]
			var b: Array = l[i + 1]
			for f in 2:      # la parte de adelante y la de atras, que es la de las plumas largas
				var ca := [c, punta][f] as Color
				var m := func(e: Array, k: int) -> Vector3: return Vector3(float(e[0]) * lado, y, [e[1], lerpf(e[1], e[2], 0.45), e[2]][f + k])
				for v: Vector3 in [m.call(a, 0), m.call(b, 0), m.call(b, 1), m.call(a, 0), m.call(b, 1), m.call(a, 1)]:
					var col: Color = ca if i < l.size() - 2 else punta
					s.set_color(Color(col.r, col.g, col.b, 0.25))
					s.set_normal(Vector3.UP)
					s.add_vertex(v)


## Garza blanca de 95 cm: mira a -Z, los pies en el origen.
static func garza() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := Color(0.86, 0.88, 0.88)
	var g := Color(0.58, 0.62, 0.66)
	var o := Color(0.92, 0.62, 0.10)
	var n := Color(0.05, 0.05, 0.05)
	_tubo(s, [[Vector3(0, 0.56, -0.20), 0.01, 0.01], [Vector3(0, 0.55, -0.15), 0.050, 0.058], [Vector3(0, 0.52, -0.03), 0.076, 0.085], [Vector3(0, 0.48, 0.12), 0.058, 0.058], [Vector3(0, 0.44, 0.26), 0.032, 0.014], [Vector3(0, 0.42, 0.33), 0.004, 0.004]], [b, b, b, b, g, g], 1.0, 9)
	_tubo(s, [[Vector3(0, 0.53, -0.15), 0.042, 0.046], [Vector3(0, 0.60, -0.24), 0.026, 0.028], [Vector3(0, 0.68, -0.245), 0.019, 0.020], [Vector3(0, 0.76, -0.20), 0.016, 0.017], [Vector3(0, 0.84, -0.185), 0.015, 0.016], [Vector3(0, 0.905, -0.215), 0.018, 0.019], [Vector3(0, 0.925, -0.255), 0.023, 0.024], [Vector3(0, 0.915, -0.300), 0.013, 0.012]], [b], 0.75, 8)
	_tubo(s, [[Vector3(0, 0.915, -0.298), 0.012, 0.010], [Vector3(0, 0.900, -0.36), 0.007, 0.006], [Vector3(0, 0.885, -0.42), 0.001, 0.001]], [o, o, n], 0.75, 5)
	for l: float in [-1.0, 1.0]:
		_tubo(s, [[Vector3(0.022 * l, 0.925, -0.268), 0.0, 0.0], [Vector3(0.0245 * l, 0.925, -0.272), 0.004, 0.005], [Vector3(0.0235 * l, 0.925, -0.279), 0.0, 0.0]], [n], 0.75, 5)
		_tubo(s, [[Vector3(0.032 * l, 0.47, 0.02), 0.016, 0.018], [Vector3(0.032 * l, 0.38, 0.015), 0.009, 0.009], [Vector3(0.032 * l, 0.21, 0.035), 0.0065, 0.0065], [Vector3(0.032 * l, 0.01, 0.01), 0.006, 0.006], [Vector3(0.032 * l, 0.004, -0.065), 0.004, 0.003]], [b, n, n, n, n], 0.5, 5)
	_alas(s, [[0.0, -0.13, 0.13], [0.20, -0.17, 0.16], [0.42, -0.15, 0.16], [0.60, -0.08, 0.15], [0.72, 0.03, 0.10]], 0.56, b, g)
	return s.commit()


## Milano negro (tonbi), 1,6 m de punta a punta, con la cola en horquilla.
static func milano() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.062, 0.036, 0.020)
	var o := Color(0.020, 0.013, 0.010)
	_tubo(s, [[Vector3(0, 0, -0.30), 0.004, 0.004], [Vector3(0, 0.01, -0.25), 0.045, 0.045], [Vector3(0, 0, -0.10), 0.085, 0.078], [Vector3(0, 0, 0.10), 0.062, 0.056], [Vector3(0, 0, 0.24), 0.02, 0.012]], [Color(0.12, 0.10, 0.08), Color(0.10, 0.06, 0.035), c, c], 1.0, 8)
	for l: float in [-1.0, 1.0]:      # cola
		for v: Vector3 in [Vector3(0, 0, 0.16), Vector3(0.13 * l, 0, 0.46), Vector3(0, 0, 0.40)]:
			s.set_color(Color(c.r, c.g, c.b, 1.0))
			s.set_normal(Vector3.UP)
			s.add_vertex(v)
	_alas(s, [[0.0, -0.16, 0.12], [0.22, -0.23, 0.10], [0.42, -0.22, 0.09], [0.60, -0.14, 0.12], [0.80, -0.02, 0.10]], 0.02, c, o)
	return s.commit()


## Libelula de largo 1: abdomen fino y cuatro alas. COLOR.g = 1 en la punta.
static func libelula() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tubo(s, [[Vector3(0, 0, -0.42), 0.02, 0.02], [Vector3(0, 0, -0.36), 0.085, 0.07], [Vector3(0, 0, -0.27), 0.03, 0.03], [Vector3(0, 0.01, -0.18), 0.075, 0.085], [Vector3(0, 0, -0.04), 0.045, 0.045], [Vector3(0, -0.01, 0.30), 0.032, 0.032], [Vector3(0, -0.02, 0.60), 0.012, 0.012]], [Color(0, 1, 0), Color(0, 0.8, 0), Color(0, 0.5, 0), Color(0, 0.4, 0), Color(0, 0, 0)], 1.0, 5)
	for l: float in [-1.0, 1.0]:
		for a: Array in [[-0.18, -0.30, 0.055], [-0.06, 0.05, 0.075]]:
			var r := Vector3(0.03 * l, 0.06, a[0])
			var p := Vector3(0.74 * l, 0.08, a[1])
			var h := Vector3(0, 0, a[2])
			for q: Array in [[r, 0.0], [p - h, 0.92], [p + h, 0.9], [r, 0.0], [p + h, 0.9], [r.lerp(p, 0.45) + h * 1.5, 0.4]]:
				s.set_color(Color(1, q[1], 0))
				s.set_normal(Vector3.UP)
				s.add_vertex(q[0])
	return s.commit()


## Pez de largo 1 visto desde arriba: lomo oscuro, cola que se afina.
static func pez() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.035, 0.05, 0.045)
	var pts := [[-0.50, 0.0], [-0.44, 0.055], [-0.30, 0.095], [-0.10, 0.105], [0.10, 0.080], [0.28, 0.040], [0.36, 0.022], [0.44, 0.055], [0.52, 0.105]]
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		for v: Vector3 in [Vector3(-a[1], 0, a[0]), Vector3(b[1], 0, b[0]), Vector3(a[1], 0, a[0]), Vector3(-a[1], 0, a[0]), Vector3(-b[1], 0, b[0]), Vector3(b[1], 0, b[0])]:
			s.set_color(c)
			s.set_normal(Vector3.UP)
			s.add_vertex(v)
	for l: float in [-1.0, 1.0]:
		for v: Vector3 in [Vector3(0.09 * l, 0, -0.22), Vector3(0.21 * l, 0, -0.08), Vector3(0.09 * l, 0, -0.12)]:
			s.set_color(c)
			s.set_normal(Vector3.UP)
			s.add_vertex(v)
	return s.commit()

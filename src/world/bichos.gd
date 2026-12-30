class_name Bichos
extends Node3D
## Vida chica alrededor de la camara: mariposas de dia en el campo, polillas en los faroles de noche y pajaros posados en los cables, que levantan
## vuelo si alguien se acerca. Con lluvia se guardan. En Bajo no hay.

const MARIPOSAS := 12
const POLILLAS := 9                   ## por farol
const FAROLES := 4
const PAJAROS := 9
const SUSTO := 9.0

var _mar: MultiMeshInstance3D
var _pol: MultiMeshInstance3D
var _paj: MultiMeshInstance3D
var _m_mar: ShaderMaterial
var _celda := Vector2i(1 << 20, 0)
var _t := 0.0
var _en := Vector3.INF
var _aves: Array = []                 ## por pajaro: [lugar, giro, t, largo, semilla, vuelo en segundos o -1, hacia donde]


func _init() -> void:
	name = "Bichos"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_m_mar = _material("aleteo")
	_mar = _muchos(_alas(), _m_mar, MARIPOSAS)
	var mp := _material("aleteo")
	mp.set_shader_parameter("brilla", 0.9)
	_pol = _muchos(_alas(), mp, POLILLAS * FAROLES)
	_paj = _muchos(_pajaro(), _material("pajaro"), PAJAROS)


static func _material(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	return m


func _muchos(malla: ArrayMesh, m: Material, n: int) -> MultiMeshInstance3D:
	malla.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla
	mm.instance_count = n
	mm.visible_instance_count = 0
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.extra_cull_margin = 4.0
	o.layers = 4
	o.visible = false
	add_child(o)
	return o


## Cuatro alas en el plano, con la punta oscura.
static func _alas() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l: float in [-1.0, 1.0]:
		for a: Array in [[Vector2(0, 0.10), Vector2(0.55, 0.75), Vector2(1.0, 0.62), Vector2(0.80, 0.02), Vector2(0, -0.08)], [Vector2(0, -0.05), Vector2(0.72, -0.04), Vector2(0.66, -0.55), Vector2(0.30, -0.72), Vector2(0, -0.25)]]:
			for i in range(1, a.size() - 1):
				for q: Vector2 in [a[0], a[i], a[i + 1]]:
					s.set_color(Color(smoothstep(0.80, 1.0, q.length()), 0, 0))
					s.add_vertex(Vector3(q.x * l, 0, -q.y))
	return s.commit()


static func _bola(s: SurfaceTool, c: Vector3, r: Vector3, col: Color, n := 7) -> void:
	for j in n - 2:
		for i in n:
			var p := func(a: int, b: int) -> Vector3:
				var th := PI * b / (n - 2)
				var ph := TAU * a / n
				return Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var v: Vector3 = p.call(q.x, q.y)
				s.set_color(col)
				s.set_normal((v / r).normalized())
				s.add_vertex(c + v * r)


## Un gorrion de 14 cm que mira a -Z; los pies en el origen.
static func _pajaro() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bola(s, Vector3(0, 0.055, 0.005), Vector3(0.033, 0.040, 0.050), Color(0.33, 0.22, 0.13))
	_bola(s, Vector3(0, 0.047, -0.012), Vector3(0.029, 0.034, 0.040), Color(0.72, 0.66, 0.56))
	_bola(s, Vector3(0, 0.105, -0.045), Vector3(0.024, 0.022, 0.025), Color(0.36, 0.17, 0.09, 0.5))
	_bola(s, Vector3(0, 0.099, -0.052), Vector3(0.022, 0.016, 0.022), Color(0.80, 0.76, 0.68, 0.5), 6)
	_bola(s, Vector3(0, 0.103, -0.074), Vector3(0.005, 0.005, 0.012), Color(0.06, 0.05, 0.05, 0.5), 5)
	_bola(s, Vector3(0, 0.050, 0.072), Vector3(0.012, 0.006, 0.040), Color(0.20, 0.14, 0.09), 5)
	for l: float in [-1.0, 1.0]:
		for q: Vector3 in [Vector3(0.02, 0.07, -0.03), Vector3(0.13, 0.07, 0.0), Vector3(0.02, 0.07, 0.04)]:
			s.set_color(Color(0.30, 0.20, 0.12, 0.0))
			s.set_normal(Vector3.UP)
			s.add_vertex(Vector3(q.x * l, q.y, q.z))
	return s.commit()


## `quien` = donde esta la persona; `campo` = al aire libre en el pais; `faroles` = [lugar del foco, brillo] de los que alumbran.
func tick(dt: float, cam: Vector3, quien: Vector3, sky: WorldSky, campo: bool, faroles: Array) -> void:
	var seco: bool = GraphicsSettings.look > 0 and not sky.indoor and float(sky.state.get("rain", 0.0)) < 0.06 and sky.nevando < 0.05
	_mar.visible = seco and campo and sky.night < 0.35 and sky.frio < 0.2 and float(sky.state.wind) < 0.6
	if _mar.visible:
		_m_mar.set_shader_parameter("susto", Vector4(quien.x, quien.y, quien.z, 2.6))
		_mariposas(cam)
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		_polillas(cam, faroles if seco and sky.night > 0.6 and sky.frio < 0.3 else [])
		if not seco or sky.night > 0.7:
			_aves.clear()
			_en = Vector3.INF
		elif _en.distance_to(cam) > 18.0:
			_en = cam
			_posar(cam)
	_volar(dt, quien)


func _mariposas(cam: Vector3) -> void:
	var c := Vector2i(floori(cam.x / 9.0), floori(cam.z / 9.0))
	if c == _celda:
		return
	_celda = c
	var mm := _mar.multimesh
	var n := 0
	for j in range(-2, 3):
		for i in range(-2, 3):
			var x := (c.x + i + Ambiente._az(c.x + i, c.y + j, 11)) * 9.0
			var z := (c.y + j + Ambiente._az(c.x + i, c.y + j, 12)) * 9.0
			if n >= MARIPOSAS or Ambiente._az(c.x + i, c.y + j, 13) > 0.55 or Pais.hay_agua(x, z) or Pais.ruta(x, z).x < 7.0:
				continue
			var b := Pais.bioma(x, z)
			if b.a > 0.2 or b.r * 0.6 + b.g < 0.15:
				continue
			mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(x, Pais.height(x, z) + 0.75, z)))
			mm.set_instance_custom_data(n, Color(Ambiente._az(i + c.x, j + c.y, 14), 0.7, 0.9, 0.034))
			n += 1
	mm.visible_instance_count = n
	mm.custom_aabb = AABB(cam - Vector3.ONE * 30.0, Vector3.ONE * 60.0)


func _polillas(cam: Vector3, faroles: Array) -> void:
	var l := faroles.filter(func(f: Array) -> bool: return f[1] > 0.4 and (f[0] as Vector3).distance_to(cam) < 26.0)
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(cam) < b[0].distance_squared_to(cam))
	var mm := _pol.multimesh
	var n := 0
	for f: Array in l.slice(0, FAROLES):
		for i in POLILLAS:
			var s := fposmod(sin((f[0].x + f[0].z) * 3.1 + i * 78.2) * 43758.5, 1.0)
			mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, f[0] - Vector3(0, 0.12, 0)))
			mm.set_instance_custom_data(n, Color(s, 0.12 + 0.24 * fposmod(s * 7.0, 1.0), 2.4 + 2.2 * s, 0.014 + 0.010 * s))
			n += 1
	mm.visible_instance_count = n
	_pol.visible = n > 0
	mm.custom_aabb = AABB(cam - Vector3.ONE * 30.0, Vector3.ONE * 60.0)


## Bandaditas de dos o tres en algunos tramos de cable.
func _posar(cam: Vector3) -> void:
	_aves = _aves.filter(func(a: Array) -> bool: return (a[0] as Vector3).distance_to(cam) < 60.0)
	var l := Cables.cerca(cam, 46.0).filter(func(v: Array) -> bool: return not v[4] and v[0].distance_to(v[1]) > 12.0 and Cables._lejos(v, cam) > SUSTO + 3.0)
	l.shuffle()
	for v: Array in l:
		if _aves.size() >= PAJAROS:
			break
		var largo: float = v[0].distance_to(v[1])
		var d: Vector3 = (v[1] - v[0]).normalized()
		var t := randf_range(0.15, 0.85)
		for i in randi_range(1, 3):
			var u := t + i * randf_range(0.13, 0.4) / largo
			if _aves.size() < PAJAROS and u < 0.95:
				var s := 1.0 if randf() < 0.5 else -1.0      # de un lado o del otro del cable
				_aves.append([Cables.punto(v, u), atan2(-d.z, d.x) + (PI if s < 0.0 else 0.0), u, largo * s, randf(), -1.0, Vector3.ZERO])


func _volar(dt: float, quien: Vector3) -> void:
	var mm := _paj.multimesh
	var n := 0
	for a: Array in _aves:
		if a[5] == -1.0 and Vector2(a[0].x - quien.x, a[0].z - quien.z).length() < SUSTO:      # se vuelan todos los que estan cerca, no a la vez
			var h: Vector3 = (a[0] - quien) * Vector3(1, 0, 1)
			a[6] = (h.normalized() + Vector3(randf_range(-0.6, 0.6), 0.75, randf_range(-0.6, 0.6))).normalized() * randf_range(5.0, 7.0)
			a[5] = -0.4 * randf() - 0.01
		var vuela := 0.0
		if a[5] != -1.0:
			a[5] += dt
			if a[5] > 0.0:
				vuela = 1.0
				a[0] += a[6] * dt * smoothstep(0.0, 0.5, a[5])
				a[1] = lerp_angle(a[1], atan2(-a[6].x, -a[6].z), 1.0 - exp(-dt * 9.0))
	_aves = _aves.filter(func(a: Array) -> bool: return a[5] < 5.0)
	for a: Array in _aves:
		mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a[1]), a[0]))
		mm.set_instance_custom_data(n, Color(a[2], a[3], a[4], float(a[5] > 0.0)))
		n += 1
	mm.visible_instance_count = n
	_paj.visible = n > 0
	if n > 0:
		mm.custom_aabb = AABB(quien - Vector3.ONE * 90.0, Vector3.ONE * 180.0)

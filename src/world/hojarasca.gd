class_name Hojarasca
extends Node3D
## Hojas caidas al pie de los arboles, segun la estacion. Las ruedas y los pies corren las que tocan, el aire del auto las levanta y quedan donde caen
## mientras el lugar siga cerca. Mojadas pesan mas. Los barrios anotan cada arbol al armarlo; solo existen las que rodean a la camara.

const CELDA := 32.0
const CERCA := 26.0
const TOPE := [0, 260, 620, 1100]
const POR_ARBOL := [0, 14, 26, 40]
const VUELAN := 90                     ## cuantas se mueven a la vez

static var _hay := {}                  ## casillero -> {clave: [lugar, especie, escala]}
static var _cerrojo := Mutex.new()

var _mm: MultiMesh
var _nodo: MultiMeshInstance3D
var _pie := {}                         ## clave del arbol -> [lugar, [indices de sus hojas]]
var _hojas: Array = []                 ## [lugar, giro, velocidad, tinte, tamaño] o null si el lugar esta libre
var _libres: Array = []
var _vivas := {}                       ## indices que se estan moviendo
var _en := Vector3.INF
var _faltan: Array = []
var _racha := 0.0
var quietos: Array = []                ## autos estacionados del lugar: [cual, donde, pintura]; bajo un arbol juntan hojas en el techo y el capo
var _encima := {}                      ## lugar del auto -> indices de lo que tiene arriba
static var _techos := {}               ## modelo -> puntos de la carroceria (tools/calle/posadero.gd): x, y, z y normal, de corrido


## Se llama desde el hilo que arma el barrio.
static func anota(p: Vector3, especie: String, escala: float) -> void:
	_cerrojo.lock()
	var c := Vector2i(floori(p.x / CELDA), floori(p.z / CELDA))
	if not _hay.has(c):
		_hay[c] = {}
	_hay[c][Vector3i(p * 2.0)] = [p, especie, escala]
	_cerrojo.unlock()


static func arbol_cerca(p: Vector3, radio: float) -> bool:
	var si := false
	_cerrojo.lock()
	var c := Vector2i(floori(p.x / CELDA), floori(p.z / CELDA))
	for j in range(-1, 2):
		for i in range(-1, 2):
			for q: Array in _hay.get(c + Vector2i(i, j), {}).values():
				if Vector2(q[0].x - p.x, q[0].z - p.z).length() < radio: si = true
	_cerrojo.unlock()
	return si


func _init() -> void:
	name = "Hojarasca"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(0.075, 0.10)
	q.subdivide_width = 1
	q.subdivide_depth = 1
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hojarasca.gdshader")
	q.material = m
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = q
	_nodo = MultiMeshInstance3D.new()
	_nodo.multimesh = _mm
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_nodo.visible = false
	add_child(_nodo)


## `pie`: quien camina (INF si nadie). `auto`: el que maneja, o null.
func tick(dt: float, cam: Vector3, pie: Vector3, auto: Vehicle, afuera: bool, wetness: float, todo := false, transito: Array = []) -> void:
	var tope: int = TOPE[clampi(GraphicsSettings.look, 0, 3)]
	if tope == 0 or not afuera:
		_nodo.visible = false
		return
	if _hojas.size() != tope:
		_hojas.clear()
		_hojas.resize(tope)
		_libres = range(tope - 1, -1, -1)
		_pie.clear()
		_vivas.clear()
		_encima.clear()
		_faltan.clear()
		_mm.instance_count = tope
		for i in tope: _mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), cam))
		_en = Vector3.INF
	if _en.distance_to(cam) > 5.0:
		_en = cam
		_elegir(cam)
	_revisa_autos()
	while not _faltan.is_empty():      # de a un arbol por cuadro: cada hoja busca su piso
		_poner(_faltan.pop_front())
		if not todo: break
	_nodo.visible = not _pie.is_empty()
	if not _nodo.visible:
		return
	_mm.custom_aabb = AABB(cam - Vector3.ONE * 45.0, Vector3.ONE * 90.0)
	var pesa := lerpf(1.0, 0.35, clampf(wetness, 0.0, 1.0))
	if auto and auto.linear_velocity.length() > 1.5:
		_correr(auto.global_position, auto.linear_velocity, 1.25, 2.6, pesa)
	elif auto == null and pie.is_finite():
		_correr(pie, Vector3.ZERO, 0.26, 0.26, pesa * 0.45)
	for c: Dictionary in transito:      # el aire de los demas autos; el de un camion o un micro llega mas lejos
		if float(c.v) > 3.5 and (c.xf as Transform3D).origin.distance_squared_to(cam) < 900.0:
			var grande := smoothstep(5.5, 9.0, float(c.len))
			_correr(c.xf.origin, -(c.xf as Transform3D).basis.z.normalized() * float(c.v), float(c.w) * 0.5 + 0.35 + grande * 1.1, float(c.len) * 0.5 + 0.4 + grande, pesa * (0.8 + grande * 0.7))
	_soplar(minf(dt, 0.05), clampf(wetness, 0.0, 1.0))
	_mover(minf(dt, 0.05))


## La rafaga que pasa levanta algunas y las lleva unos metros; mojadas casi no se mueven.
func _soplar(dt: float, moja: float) -> void:
	_racha += dt * maxf(Viento.fuerza - 0.28, 0.0) * 260.0 * (1.0 - 0.92 * moja)
	while _racha >= 1.0:
		_racha -= 1.0
		var i := randi() % _hojas.size()
		if _hojas[i] == null or _vivas.has(i) or _vivas.size() >= VUELAN * 2 / 3: continue
		var h: Array = _hojas[i]
		var k := smoothstep(0.45, 0.95, Viento.rafaga(h[0])) * Viento.fuerza
		if randf() > k: continue
		h[2] = Viento.dir().rotated(Vector3.UP, randf_range(-0.5, 0.5)) * randf_range(1.2, 4.0) * k + Vector3.UP * randf_range(0.5, 2.2) * k
		_vivas[i] = true


## Lo que suelta el arbol que hay justo encima: [colores, cuanto, es petalo], o vacio.
func copa(p: Vector3) -> Array:
	for k: Vector3i in _pie:
		var a: Vector3 = _pie[k][0]
		if Vector2(a.x - p.x, a.z - p.z).length() < 3.6 and absf(a.y - p.y) < 2.5: return _pie[k][2]
	return []


func _elegir(cam: Vector3) -> void:
	for k: Vector3i in _pie.keys():
		if (_pie[k][0] as Vector3).distance_to(cam) > CERCA + 10.0:
			for i: int in _pie[k][1]:
				_hojas[i] = null
				_vivas.erase(i)
				_libres.append(i)
				_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), cam))
			for o: Vector3 in _encima.keys():
				if _encima[o][0] == k: _encima.erase(o)
			_pie.erase(k)
	_faltan.clear()
	var c := Vector2i(floori(cam.x / CELDA), floori(cam.z / CELDA))
	_cerrojo.lock()
	for x in range(-1, 2):
		for z in range(-1, 2):
			var l: Dictionary = _hay.get(c + Vector2i(x, z), {})
			for k: Vector3i in l:
				if not _pie.has(k) and (l[k][0] as Vector3).distance_to(cam) < CERCA:
					_faltan.append([k] + l[k])
	_cerrojo.unlock()
	_faltan.sort_custom(func(a: Array, b: Array) -> bool: return a[1].distance_squared_to(cam) < b[1].distance_squared_to(cam))


## Tinte y cantidad de las hojas de una especie en la estacion del dia: [colores, cuanto, es petalo].
static func _que(especie: String) -> Array:
	var cerezo := especie.begins_with("sakura") or especie.begins_with("cerezo")
	match Life.season():
		1: return [[Color(0.98, 0.78, 0.84), Color(1.0, 0.88, 0.91)], 1.0, true] if cerezo else [[Color(0.34, 0.40, 0.14)], 0.12, false]
		2: return [[Color(0.26, 0.36, 0.10), Color(0.48, 0.42, 0.14)], 0.14, false]
		3:
			if especie.begins_with("ginkgo"): return [[Color(0.93, 0.70, 0.08), Color(0.86, 0.60, 0.10)], 1.0, false]
			if especie.begins_with("momiji"): return [[Color(0.72, 0.10, 0.04), Color(0.82, 0.24, 0.06)], 1.0, false]
			return [[Color(0.60, 0.26, 0.06), Color(0.72, 0.42, 0.10), Color(0.42, 0.22, 0.09), Color(0.70, 0.18, 0.06)], 1.0, false]
	return [[Color(0.34, 0.22, 0.12), Color(0.44, 0.30, 0.16)], 0.35, false]


func _poner(e: Array) -> void:
	var az := RandomNumberGenerator.new()
	az.seed = hash(e[0])
	var q := _que(e[2])
	var n := roundi(POR_ARBOL[clampi(GraphicsSettings.look, 0, 3)] * float(q[1]) * clampf(float(e[3]) * 1.3, 0.5, 1.4))
	var l := []
	var sp := get_world_3d().direct_space_state
	var mas := 0
	var junta := Vector3.ZERO
	for k in 30:      # un banco o una maceta bajo la copa: ahi se juntan
		var a := az.randf() * TAU
		var p: Vector3 = e[1] + Vector3(cos(a), 0, sin(a)) * az.randf_range(0.7, 3.2)
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.UP * 0.28, 1))
		if not hit.is_empty() and hit.normal.y > 0.95 and hit.position.y - e[1].y < 0.9 and not _bajo_auto(hit.position):
			mas = n / 2
			junta = Vector3(hit.position.x, e[1].y, hit.position.z)
			break
	for k in n + mas:
		if _libres.is_empty():
			break
		var a := az.randf() * TAU
		var r := 0.35 + 3.4 * pow(az.randf(), 0.7) * clampf(float(e[3]) * 1.2, 0.6, 1.3)
		var p: Vector3 = e[1] + Vector3(cos(a) * r, 0, sin(a) * r)
		if k >= n: p = junta + Vector3(az.randf_range(-0.55, 0.55), 0.0, az.randf_range(-0.55, 0.55))
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 1.6, 1))
		if hit.is_empty() or hit.normal.y < 0.85 or _bajo_auto(hit.position):
			continue
		l.append(_una(az, q, hit.position, Vector3.UP, hit.position.y))
	for c: Array in quietos:      # los autos de abajo de la copa
		var x: Transform3D = c[1]
		var d := Vector2(x.origin.x - e[1].x, x.origin.z - e[1].z).length()
		if d > 5.5 or absf(x.origin.y - e[1].y) > 1.5 or _encima.has(x.origin): continue
		var s: Array = _spots(c[0])
		var suyas := []
		for j in roundi(n * 0.8 * smoothstep(5.5, 2.5, d)):
			if _libres.is_empty() or s.is_empty(): break
			var o := (az.randi() % (s.size() / 6)) * 6
			var nn := (x.basis * Vector3(s[o + 3], s[o + 4], s[o + 5])).normalized()
			suyas.append(_una(az, q, x * Vector3(s[o], s[o + 1], s[o + 2]) + Vector3(0, -0.004, 0), nn, x.origin.y))
		_encima[x.origin] = [e[0], suyas]
		l.append_array(suyas)
	_pie[e[0]] = [e[1], l, q]


func _una(az: RandomNumberGenerator, q: Array, p: Vector3, nn: Vector3, piso: float) -> int:
	var i: int = _libres.pop_back()
	var t: Color = q[0][az.randi() % q[0].size()]
	t = t.lightened(az.randf() * 0.12) if az.randf() < 0.5 else t.darkened(az.randf() * 0.25)
	t.a = 1.0 if q[2] else 0.0
	var g := Vector3(az.randf_range(-0.25, 0.25), az.randf() * TAU, az.randf_range(-0.25, 0.25))
	if nn.y < 0.999: g = (Basis(Quaternion(Vector3.UP, nn)) * Basis(Vector3.UP, g.y)).get_euler()
	_hojas[i] = [p + nn * (0.012 + az.randf() * 0.012), g, Vector3.ZERO, t, az.randf_range(0.75, 1.25) * (0.42 if q[2] else 1.0), piso]
	_mm.set_instance_color(i, t)
	_dibuja(i)
	return i


static func _spots(id: String) -> Array:
	if _techos.is_empty(): _techos = JSON.parse_string(FileAccess.get_file_as_string("res://assets/calle/posadero.json"))
	return _techos.get(id, [])


func _bajo_auto(p: Vector3) -> bool:
	for c: Array in quietos:
		var x: Transform3D = c[1]
		if x.origin.distance_squared_to(p) < 9.0:
			var q := x.affine_inverse() * p
			if absf(q.x) < 0.85 and absf(q.z) < 2.0 and q.y < 1.9: return true
	return false


## Si un auto estacionado se fue, lo que tenia arriba cae.
func _revisa_autos() -> void:
	for o: Vector3 in _encima.keys():
		if quietos.any(func(c: Array) -> bool: return (c[1] as Transform3D).origin == o): continue
		for i: int in _encima[o][1]:
			if _hojas[i] == null: continue
			_hojas[i][2] = Vector3(randf_range(-0.8, 0.8), randf_range(0.1, 0.9), randf_range(-0.8, 0.8))
			_vivas[i] = true
		_encima.erase(o)


func _dibuja(i: int) -> void:
	var h: Array = _hojas[i]
	_mm.set_instance_transform(i, Transform3D(Basis.from_euler(h[1]).scaled_local(Vector3.ONE * float(h[4])), h[0]))


## Empuja lo que haya en una huella de `ancho` por `largo` (medios lados) que se mueve a `v`.
func _correr(p: Vector3, v: Vector3, ancho: float, largo: float, k: float) -> void:
	var r := v.length()
	var f := v / r if r > 0.1 else Vector3.ZERO
	for a: Array in _pie.values():
		if (a[0] as Vector3).distance_squared_to(p) > 64.0:
			continue
		for i: int in a[1]:
			if _vivas.size() >= VUELAN:
				return
			var h: Array = _hojas[i]
			var d: Vector3 = h[0] - p
			if absf(d.y) > 1.2:
				continue
			d.y = 0.0
			if r > 0.1:
				var s := d - f * d.dot(f)
				if absf(d.dot(f)) > largo or s.length() > ancho + 0.5:
					continue
				var u := minf(r, 22.0)
				h[2] = (f * u * randf_range(0.10, 0.30) + s.normalized() * randf_range(0.3, 1.0) * (0.8 + u * 0.10) + Vector3.UP * randf_range(0.4, 1.0) * (0.6 + u * 0.14)) * k
			else:
				if d.length() > ancho:
					continue
				h[2] = (d.normalized() * randf_range(0.6, 1.4) + Vector3.UP * randf_range(0.5, 1.1)) * k
			_vivas[i] = true


func _mover(dt: float) -> void:
	for i: int in _vivas.keys():
		var h: Array = _hojas[i]
		var v: Vector3 = h[2]
		v = v * exp(-dt * 1.7) + Vector3(0, -3.2 * dt, 0)
		h[0] += v * dt
		h[1] += Vector3(v.z, v.length() * 0.8, -v.x) * dt * 3.0
		if h[0].y <= h[5] + 0.012 and v.y < 0.0:
			h[0].y = h[5] + 0.014
			h[1] = Vector3(randf_range(-0.2, 0.2), h[1].y, randf_range(-0.2, 0.2))
			v = Vector3.ZERO
			_vivas.erase(i)
		h[2] = v
		_dibuja(i)

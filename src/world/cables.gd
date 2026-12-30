class_name Cables
extends Node3D
## Lo que cuelga de los cables y de los aleros cerca de la camara: gotas cuando llueve (y un rato despues) y pajaros posados cuando no.
## Los barrios y las rutas anotan aca cada tramo al armarlo; de lejos no cuesta nada.

const CELDA := 32.0
const ALCANCE := 22.0
const CUANTAS := [0, 260, 520, 900]

static var _hay := {}                 ## casillero -> {clave: [desde, hasta, cuanto cuelga por metro, alto sobre el piso, es un alero]}
static var _cerrojo := Mutex.new()

var _mm: MultiMesh
var _nodo: MultiMeshInstance3D
var _mat: ShaderMaterial
var _t := 0.0
var _en := Vector3.INF
var _moja := 0.0


## Se llama desde el hilo que arma cada pedazo.
static func anota(a: Vector3, z: Vector3, cae: float, alto: float, alero := false) -> void:
	var clave := Vector3i((a + z) * 4.0)
	var v := [a, z, cae, alto, alero]
	_cerrojo.lock()
	for i in ceili(a.distance_to(z) / 16.0) + 1:
		var q := a.move_toward(z, i * 16.0)
		var c := Vector2i(floori(q.x / CELDA), floori(q.z / CELDA))
		if not _hay.has(c):
			_hay[c] = {}
		_hay[c][clave] = v
	_cerrojo.unlock()


## Tramos a menos de `r` metros, sin repetir.
static func cerca(p: Vector3, r: float) -> Array:
	var l := {}
	_cerrojo.lock()
	for j in range(floori((p.z - r) / CELDA), floori((p.z + r) / CELDA) + 1):
		for i in range(floori((p.x - r) / CELDA), floori((p.x + r) / CELDA) + 1):
			var c: Dictionary = _hay.get(Vector2i(i, j), {})
			for k: Vector3i in c:
				l[k] = c[k]
	_cerrojo.unlock()
	return l.values()


static func punto(v: Array, t: float) -> Vector3:
	var a: Vector3 = v[0]
	var z: Vector3 = v[1]
	return a.lerp(z, t) - Vector3(0, a.distance_to(z) * float(v[2]) * 4.0 * t * (1.0 - t), 0)


func _init() -> void:
	name = "Cables"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/gota.gdshader")
	var am := ArrayMesh.new()
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in 2:      # la gota y la onda que deja
		for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			v.append(Vector3(q.x, q.y, 0))
			u.append(Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
			u2.append(Vector2(k, 0))
		for i: int in [0, 1, 2, 0, 2, 3]:
			ix.append(k * 4 + i)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_TEX_UV] = u
	ar[Mesh.ARRAY_TEX_UV2] = u2
	ar[Mesh.ARRAY_INDEX] = ix
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	am.surface_set_material(0, _mat)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = am
	_nodo = MultiMeshInstance3D.new()
	_nodo.multimesh = _mm
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.layers = 4
	_nodo.visible = false
	add_child(_nodo)


func tick(dt: float, cam: Vector3, sky: WorldSky) -> void:
	# Con lluvia, enseguida; cuando escampa, gotea cada vez menos hasta que se seca la calle
	var quiere: float = 0.0 if GraphicsSettings.look == 0 or sky.indoor else maxf(clampf(sky.state.rain * 1.4, 0.0, 1.0), clampf(sky.wetness * 0.7 - 0.05, 0.0, 0.55))
	_moja = move_toward(_moja, quiere, dt * 0.25)
	_nodo.visible = _moja > 0.03
	if not _nodo.visible:
		_en = Vector3.INF
		return
	_mat.set_shader_parameter("moja", _moja)
	var brillo := CityGlow.at(cam)
	_mat.set_shader_parameter("luz", (Vector3(0.80, 0.86, 0.94) * lerpf(1.0, 0.62, float(sky.state.grey))).lerp(Vector3(0.20 + brillo.r * 0.7, 0.21 + brillo.g * 0.7, 0.26 + brillo.b * 0.7), sky.night))
	_t -= dt
	if _t <= 0.0 and (_en.distance_to(cam) > 3.0 or _t < -3.0):      # cada tanto igual: puede haber llegado un pedazo nuevo
		_t = 0.35
		_en = cam
		_sembrar(cam)


func _sembrar(cam: Vector3) -> void:
	var tope: int = CUANTAS[clampi(GraphicsSettings.look, 0, 3)]
	var b := PackedFloat32Array()
	var n := 0
	var l := cerca(cam, ALCANCE)
	l.sort_custom(func(x: Array, y: Array) -> bool: return _lejos(x, cam) < _lejos(y, cam))
	for v: Array in l:
		if n >= tope:
			break
		var a: Vector3 = v[0]
		var z: Vector3 = v[1]
		var largo := a.distance_to(z)
		if largo < 0.8 or _lejos(v, cam) > ALCANCE:
			continue
		var m := int(largo / 0.5)
		var u := Geometry3D.get_closest_point_to_segment(cam, a, z).distance_to(a) / largo
		var w := ALCANCE / largo
		for i in range(maxi(int((u - w) * m), 0), mini(int((u + w) * m) + 1, m)):
			var s := fposmod(sin(i * 12.9898 + largo * 78.233 + a.x * 0.37) * 43758.5453, 1.0)
			var t := (i + 0.15 + 0.7 * s) / m
			var p := punto(v, t)
			if p.distance_squared_to(cam) > ALCANCE * ALCANCE:
				continue
			var q := punto(v, clampf(t + (0.5 - t) * minf(0.5 / largo, 1.0) * 1.6, 0.0, 1.0)) - p      # resbala hacia donde mas cuelga
			var piso := p.y - lerpf(float(v[3]), float(v[3]) + z.y - a.y, 0.0)
			if absf(z.y - a.y) < 2.5 and not v[4]:
				piso = lerpf(a.y, z.y, t) - float(v[3])
			b.append_array([q.x, t, piso, p.x, q.y, -largo if v[4] else largo, 0.013 + 0.006 * s, p.y, q.z, s * 37.0, 0.0, p.z])
			n += 1
			if n >= tope:
				break
	if _mm.instance_count < n or _mm.instance_count == 0:
		_mm.instance_count = tope
	_mm.visible_instance_count = n
	b.resize(_mm.instance_count * 12)
	_mm.buffer = b
	_mm.custom_aabb = AABB(cam - Vector3.ONE * 40.0, Vector3.ONE * 80.0)


static func _lejos(v: Array, p: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(p, v[0], v[1]).distance_to(p)

class_name Huellas
extends MultiMeshInstance3D
## Marcas que quedan en el piso: pisadas y ruedas en nieve, arena y tierra, y pisadas mojadas al entrar a un lugar.
## Un anillo de cuadros de tamaño fijo; se borran solas, mas rapido si nieva o llueve. INSTANCE_CUSTOM: que es, cuando nacio, fuerza y azar.

const MAX := 700
const PASO := 0.42      ## largo de cada tramo de rueda

var _n := 0
var _mat: ShaderMaterial
var _t := 0.0
var _edad := 0.0
var _pie := 1.0
var _ultima := {}
var _barro := {}       ## barro que trae cada rueda (0 a 3) y las suelas (9)
var mojado := 0.0      ## cuanto esta mojado el piso: en seco la tierra no se pega
var _playa := {}       ## marcas al alcance de la ola: cual -> [lugar, metros sobre el mar]
var _tp := 0.0
var _gotas := 0.0      ## agua que todavia traen las suelas


func _init() -> void:
	name = "Huellas"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = MAX
	multimesh.custom_aabb = AABB(Vector3(-20000, -500, -20000), Vector3(40000, 3000, 40000))
	for i in MAX:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -400, 0)))
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/huella.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 0 nieve, 1 arena, 2 tierra; -1 si ahi no queda marca.
static func suelo(surf: String, p: Vector3, frio: float) -> int:
	if surf == "asphalt" or surf == "curb" or surf == "sidewalk":
		return -1
	if frio > 0.3 or surf != "sand" and ShibuyaPlan.here(p) and Pais.bioma(p.x, p.z).a > 0.45:
		return 0
	return 1 if surf == "sand" else 2 if surf == "dirt" or surf == "gravel" else -1


func tick(dt: float, borra: float) -> void:
	_t += dt
	_edad += dt * (1.0 + borra * 5.0)      # el reloj de las marcas corre mas rapido si nieva o llueve encima
	_mat.set_shader_parameter("ahora", _edad)
	_tp -= dt
	if _tp <= 0.0 and not _playa.is_empty():      # la ola que llega las alisa
		_tp = 0.1
		for i: int in _playa.keys():
			var e: Array = _playa[i]
			if Oleaje.sube(e[0].x, e[0].z) > e[1]:
				multimesh.set_instance_custom_data(i, Color(1, -1000000.0, 0, 0))
				_playa.erase(i)


func moja(k: float) -> void: _gotas = maxf(_gotas, k)


func pisada(p: Vector3, yaw: float, normal: Vector3, surf: String, frio: float, adentro: bool, rapido: float) -> void:
	_pie = -_pie
	var que := 3 if adentro else suelo(surf, p, frio)
	var k := 1.0
	if que == 3:
		if _gotas < 0.06: return
		k = _gotas
		_gotas *= 0.84
	else:
		if que == 2 and mojado > 0.35: _barro[9] = 1.0
		elif que < 0:
			k = _barro.get(9, 0.0)
			if k < 0.08: return
			_barro[9] = k * 0.86
			que = 10
	var b := Basis(Vector3.UP, yaw)
	var q := p + b.x * _pie * 0.095 - b.z * (0.06 + rapido * 0.03)
	_pon(q, b.rotated(Vector3.UP, -_pie * 0.12), normal, Vector2(0.115, 0.29), que, k * _pie)


func ruedas(v: Vehicle, frio: float) -> void:
	for k in 4:
		var w := v.wheels[k]
		var que := suelo(w.surface, w.contact, frio) if w.grounded else -1
		var k_ := 1.0
		if que == 2 and mojado > 0.35: _barro[k] = 1.0
		elif que < 0 and w.grounded and float(_barro.get(k, 0.0)) > 0.05:      # vuelve al asfalto: deja una marca cada vez mas floja
			k_ = _barro[k]
			que = 10
		if que < 0 or absf(v.speed) < 0.3:
			_ultima.erase(k)
			continue
		if not _ultima.has(k):
			_ultima[k] = w.contact
			continue
		var d: Vector3 = w.contact - _ultima[k]
		var l := d.length()
		if l < PASO: continue
		if l < 4.0:
			_pon(_ultima[k] + d * 0.5, Basis(Vector3.UP, atan2(d.x, d.z)), w.normal, Vector2(0.20, l * 1.04), que + 4, clampf(0.75 + w.slip * 0.5, 0.0, 1.0) * k_)
			if k_ < 1.0 or suelo(w.surface, w.contact, frio) < 0: _barro[k] = k_ * exp(-l / 9.0)
		_ultima[k] = w.contact


func suelta_ruedas() -> void:
	_ultima.clear()
	for k in 4: _barro.erase(k)


func _pon(p: Vector3, b: Basis, n: Vector3, tam: Vector2, que: int, k: float) -> void:
	if n.y < 0.3: n = Vector3.UP
	var g := Basis(Quaternion(Vector3.UP, n)) * b
	multimesh.set_instance_transform(_n, Transform3D(Basis(g.x * tam.x, g.y, g.z * tam.y), p + n * 0.022))
	multimesh.set_instance_custom_data(_n, Color(que, _edad, k, randf()))
	_playa.erase(_n)
	if que == 1 or que == 5:
		var a := p.y - (Pais.MAR if Pais.NEON.has_point(Vector2(p.x, p.z)) else Pais.nivel(p.x, p.z))
		if a < 0.4 and absf(p.y - a - Pais.MAR) < 0.5: _playa[_n] = [p, a]
	_n = (_n + 1) % MAX

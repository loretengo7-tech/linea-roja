class_name Volcables
extends Node3D
## Lo liviano de la vereda (bolsas de basura, bicis, macetas sueltas, darumas) reacciona al choque: se cae, rueda y queda donde termina. Al alejarse
## vuelve a su lugar, asi la ciudad no se vacia ni hay que guardar nada.

const PESO := {"roji_basura": 5.0, "jp_bici": 14.0, "jp_bonsai": 4.0, "jp_daruma": 1.5, "jp_neko": 2.0, "jp_sake": 9.0,
	"roji_macetas": 22.0, "jp_tanuki": 16.0, "jp_gacha": 28.0}      ## modelo -> kilos
const TOPE := 14
const VUELVE := 70.0

var _sueltos: Array = []               ## [cuerpo, calle, modelo, ficha, bloque solido]
var _t := 0.0


func _init() -> void:
	name = "Volcables"


## `quien`: [[lugar, velocidad, medio largo, medio ancho], ...] de lo que puede empujar.
func tick(dt: float, calle: CitySectors, quien: Array, ojo: Vector3) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.08
	for i in range(_sueltos.size() - 1, -1, -1):
		var e: Array = _sueltos[i]
		if not is_instance_valid(e[1]):
			e[0].queue_free()
			_sueltos.remove_at(i)
		elif (e[0] as RigidBody3D).global_position.distance_squared_to(ojo) > VUELVE * VUELVE:
			_guarda(i)
	if calle == null:
		return
	for q: Array in quien:
		var v: Vector3 = q[1]
		var r := Vector2(v.x, v.z).length()
		if r < 2.6:      # caminando se esquivan; corriendo o en auto, no
			continue
		var p: Vector3 = q[0] + v.normalized() * float(q[2]) + v * 0.06      # un poco antes de llegar: si no, el auto rebota contra su bloque
		for e: Array in calle.field.take(p, float(q[3]) + r * 0.06, func(id: String) -> bool: return PESO.has(id)):
			if absf((e[1] as Transform3D).origin.y - p.y) > 1.6:
				calle.field.give(e[0], e[2])
				continue
			if _sueltos.size() >= TOPE:
				_guarda(0)
			_suelta(calle, e, v)


func _suelta(calle: CitySectors, e: Array, v: Vector3) -> void:
	var malla := calle.field.malla(e[0])
	var t: Transform3D = e[1]
	var bb := malla.get_aabb()
	var b := RigidBody3D.new()
	b.mass = PESO[e[0]]
	b.collision_layer = 8      # no traba a nadie: se corre solo; entre ellos y con quien cae si chocan
	b.collision_mask = 1 | 8
	b.angular_damp = 1.2
	b.linear_damp = 0.25
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = bb.get_center()
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = bb.size.clampf(0.08, 3.0)
	c.shape = f
	c.position = bb.get_center()
	b.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	b.add_child(m)
	add_child(b)
	b.global_transform = Transform3D(t.basis.orthonormalized(), t.origin + Vector3(0, 0.03, 0))
	m.scale = t.basis.get_scale()
	var k := clampf(12.0 / b.mass, 0.35, 1.0)
	b.linear_velocity = v * k * 0.75 + Vector3(0, minf(v.length() * 0.16, 2.2), 0)
	b.angular_velocity = Vector3.UP.cross(v).normalized() * minf(v.length() * 0.7, 9.0) + Vector3(0, randf_range(-2.0, 2.0), 0)
	b.reset_physics_interpolation()
	_sueltos.append([b, calle, e[0], e[2], calle.saca_solido(t.origin)])
	AudioManager.at(self, "land", t.origin, -8.0 if v.length() < 8.0 else -2.0)


## Una explosion: lo liviano sale volando para afuera.
func estalla(calle: CitySectors, at: Vector3, r: float) -> void:
	if calle == null: return
	for e: Array in calle.field.take(at, r, func(id: String) -> bool: return PESO.has(id)):
		var d := (e[1] as Transform3D).origin - at
		if _sueltos.size() >= TOPE:
			_guarda(0)
		_suelta(calle, e, (d * Vector3(1, 0, 1)).normalized() * lerpf(13.0, 5.0, clampf(d.length() / r, 0.0, 1.0)))
		(_sueltos.back()[0] as RigidBody3D).linear_velocity.y += 3.5
	for s: Array in _sueltos:
		var b: RigidBody3D = s[0]
		var d := b.global_position - at
		if d.length() < r and b.linear_velocity.length() < 1.0:
			b.apply_central_impulse((d.normalized() + Vector3.UP * 0.6) * b.mass * 6.0)


func _guarda(i: int) -> void:
	var e: Array = _sueltos[i]
	if is_instance_valid(e[1]):
		e[1].field.give(e[2], e[3])
		e[1].pone_solido(e[4])
	e[0].queue_free()
	_sueltos.remove_at(i)

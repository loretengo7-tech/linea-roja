class_name Caida
extends SkeletonModifier3D
## Caida con fisica (Jolt): el cuerpo pasa a ser once piezas con articulaciones que chocan contra el piso, las paredes y los autos. Cuando queda quieto
## se vuelve a la animacion desde donde quedo, asi se levanta de ahi y no de otro lado. Los chicos nunca caen asi: siempre alcanzan a correrse.

## [hueso, hasta, pieza de la que cuelga, radio, kilos, estira, articulacion]; articulacion: abertura y giro en grados, o [desde, hasta] si dobla para un solo lado
const PARTES := [
	["Pelvis", "Spine1", -1, 0.105, 13.0, 0.0, null], ["Spine1", "Neck", 0, 0.110, 18.0, 0.0, Vector2(28, 22)], ["Head", "", 1, 0.095, 5.0, 0.11, Vector2(38, 40)],
	["L UpperArm", "L Forearm", 1, 0.040, 2.4, 0.0, Vector2(82, 45)], ["R UpperArm", "R Forearm", 1, 0.040, 2.4, 0.0, Vector2(82, 45)],
	["L Forearm", "L Hand", 3, 0.034, 1.8, 0.09, [-4.0, 138.0]], ["R Forearm", "R Hand", 4, 0.034, 1.8, 0.09, [-4.0, 138.0]],
	["L Thigh", "L Calf", 0, 0.064, 7.5, 0.0, Vector2(40, 18)], ["R Thigh", "R Calf", 0, 0.064, 7.5, 0.0, Vector2(40, 18)],
	["L Calf", "L Foot", 7, 0.046, 4.0, 0.07, [-3.0, 135.0]], ["R Calf", "R Foot", 8, 0.046, 4.0, 0.07, [-3.0, 135.0]]]
const TOPE := 4                    ## a la vez
const RAPIDO := 13.0               ## m/s: mas que eso atraviesa cosas
const VUELVE := 0.65               ## segundos que tarda en tomar la animacion

static var vivas: Array[Caida] = []

var human: Human
var suelta := true                 ## manda la fisica
var quieto := 0.0                  ## hace cuanto que no se mueve
var t := 0.0
var _k := 1.0
var _cu: Array[RigidBody3D] = []
var _hu := PackedInt32Array()
var _fin: Array[Transform3D] = []
var _raiz: Node3D
var _acostado := Vector3.ZERO      ## hacia donde queda la cabeza en la animacion acostada, en el espacio del esqueleto


static func i_tronco(n: String) -> bool: return n in ["Pelvis", "Spine1", "Head"]


## Empieza a caer con esa velocidad; `en`: altura del golpe desde los pies. Falso = no se pudo (muchos a la vez, muy lejos, o es un chico): vale la animacion.
static func en(h: Human, v: Vector3, alto := 0.8) -> bool:
	if h.look.has("kid") or h.skeleton == null or not h.is_inside_tree() or h.skeleton.find_bone("Bip01 Pelvis") < 0:
		return false
	var ojo := h.get_viewport().get_camera_3d()
	if ojo == null or ojo.global_position.distance_squared_to(h.global_position) > 1600.0:
		return false
	var c := de(h)
	if c and c.suelta:      # ya venia cayendo: otro empujon
		for b in c._cu: b.linear_velocity += v * 0.5
		c.quieto = 0.0
		return true
	if c: c.quitar()
	if vivas.size() >= TOPE:
		for o in vivas:
			if not o.suelta or o.quieto > 0.0: o.quitar(); break
		if vivas.size() >= TOPE: return false
	var q := PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP * 0.6, h.global_position + Vector3.DOWN * 0.8, 1)
	if h.get_world_3d().direct_space_state.intersect_ray(q).is_empty():      # sin piso que choque se iria para abajo
		return false
	c = Caida.new()
	c.name = "Caida"
	c.human = h
	h.skeleton.add_child(c)
	if not c._armar(v, alto):
		c.quitar()
		return false
	return true


static func de(h: Human) -> Caida:
	if not is_instance_valid(h) or h.skeleton == null: return null
	for c in h.skeleton.get_children():
		if c is Caida and not c.is_queued_for_deletion(): return c
	return null


static func soltar(h: Human) -> void:
	var c := de(h)
	if c: c.quitar()


func _enter_tree() -> void: vivas.append(self)
func _exit_tree() -> void:
	vivas.erase(self)
	if is_instance_valid(_raiz): _raiz.queue_free()


func quitar() -> void:
	vivas.erase(self)
	if is_instance_valid(_raiz): _raiz.queue_free()
	_raiz = null
	_cu.clear()
	active = false
	queue_free()


func _armar(v: Vector3, alto: float) -> bool:
	var sk := human.skeleton
	var mundo := sk.global_transform
	var esc := mundo.basis.get_scale().y
	var gira := mundo.basis.orthonormalized()
	_raiz = Node3D.new()
	_raiz.top_level = true
	human.get_parent().add_child(_raiz)
	var ahora: Array[Transform3D] = []
	for e: Array in PARTES:
		var i := sk.find_bone("Bip01 " + e[0])
		var j := sk.find_bone("Bip01 " + e[1]) if e[1] != "" else -1
		if i < 0: return false
		_hu.append(i)
		var r := sk.get_bone_global_rest(i)
		var hasta := sk.get_bone_global_rest(j).origin if j >= 0 else r.origin + Vector3(0, 0.10, 0.02)
		var largo := (hasta - r.origin) * esc
		largo += largo.normalized() * float(e[5]) * (0.0 if j < 0 else 1.0)
		var b := RigidBody3D.new()
		b.mass = e[4]
		b.collision_layer = 8      # la ven solo otros cuerpos sueltos: no traba a nadie ni frena autos
		b.collision_mask = 1 | 2 | 8
		b.linear_damp = 0.12
		b.angular_damp = 1.6
		b.continuous_cd = true
		var m := PhysicsMaterial.new()
		m.friction = 0.95 if i_tronco(e[0]) else 0.45      # manos y pies resbalan: el cuerpo termina de aplanarse
		m.bounce = 0.04
		b.physics_material_override = m
		# en reposo primero: ahi se miden los topes de las articulaciones
		var base := r.basis.orthonormalized()
		var f := CapsuleShape3D.new()
		f.radius = float(e[3]) * esc
		f.height = maxf(largo.length() + f.radius * 1.1, f.radius * 2.05)
		var c := CollisionShape3D.new()
		c.shape = f
		var d := largo.normalized()
		c.transform = Transform3D(base.inverse() * Basis(Quaternion(Vector3.UP, d) if d.y > -0.999 else Quaternion(Vector3.RIGHT, PI)), base.inverse() * (largo * 0.5))
		b.add_child(c)
		_raiz.add_child(b)
		b.global_transform = Transform3D(gira * base, mundo * r.origin)
		_cu.append(b)
		var a := sk.get_bone_global_pose(i)
		ahora.append(Transform3D(gira * a.basis.orthonormalized(), mundo * a.origin))
	for i in PARTES.size():
		var e: Array = PARTES[i]
		if e[2] < 0: continue
		var padre := _cu[e[2]]
		var hijo := _cu[i]
		var d := (gira.inverse() * (hijo.get_child(0) as Node3D).global_basis.y).normalized()
		var n: Joint3D
		if e[6] is Array:      # bisagra: codo y rodilla
			var s := HingeJoint3D.new()
			var eje := d.cross(Vector3.BACK if String(e[0]).ends_with("Forearm") else Vector3.FORWARD).normalized()
			s.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
			s.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(-float(e[6][1])))
			s.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(-float(e[6][0])))
			_raiz.add_child(s)
			s.global_transform = Transform3D(gira * Basis(Quaternion(Vector3.BACK, eje)), hijo.global_position)
			n = s
		else:      # hombro, cadera, cuello y cintura: cono
			var s := ConeTwistJoint3D.new()
			s.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad((e[6] as Vector2).x))
			s.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad((e[6] as Vector2).y))
			_raiz.add_child(s)
			var centro := d      # el medio del cono: los brazos y las piernas van mas para adelante que para atras
			if String(e[0]).ends_with("Thigh"): centro = (d + Vector3(0, 0, 0.55)).normalized()
			elif String(e[0]).ends_with("UpperArm"): centro = (d + Vector3(0, 0, 0.45)).normalized()
			s.global_transform = Transform3D(gira * Basis(Quaternion(Vector3.RIGHT, centro) if centro.x > -0.999 else Quaternion(Vector3.UP, PI)), hijo.global_position)
			n = s
		n.exclude_nodes_from_collision = true
		n.node_a = n.get_path_to(padre)
		n.node_b = n.get_path_to(hijo)
	for i in _cu.size():
		var b := _cu[i]
		b.global_transform = ahora[i]
		var h: float = ahora[i].origin.y - human.global_position.y
		b.linear_velocity = v * clampf(1.12 - absf(h - alto) * 0.45, 0.55, 1.12) + Vector3(0, minf(v.length() * 0.20, 2.4), 0)
		b.angular_velocity = Vector3.UP.cross(v).normalized() * minf(v.length() * 0.35, 4.0) * (1.0 if h > alto else -0.6)
		b.reset_physics_interpolation()
	return true


func _physics_process(dt: float) -> void:
	if not suelta or _cu.is_empty():
		return
	t += dt
	var mueve := 0.0
	for b in _cu:
		var l := b.linear_velocity.length()
		if l > RAPIDO: b.linear_velocity *= RAPIDO / l
		mueve = maxf(mueve, l)
	quieto = quieto + dt if mueve < 0.35 and t > 0.4 else 0.0
	if mueve < 3.0 and t > 0.5:      # ya en el piso: la ropa frena, no patina
		for b in _cu:
			b.linear_velocity *= Vector3.ONE - Vector3(1, 0, 1) * minf(dt * 2.5, 0.5)
			b.angular_velocity *= 1.0 - minf(dt * (1.0 + t * 2.0), 0.5)
	if _cu[0].global_position.y < human.global_position.y - 4.0:      # se cayo del mundo: vuelve la animacion
		quitar()


## Ya no se mueve (o paso mucho tiempo).
func lista() -> bool: return quieto > 0.35 or t > 5.0


## Donde quedo la cadera, a la altura del piso.
func piso() -> Vector3:
	if _cu.is_empty(): return human.global_position
	var p := _cu[0].global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.25, p + Vector3.DOWN * 1.6, 1)
	var g := human.get_world_3d().direct_space_state.intersect_ray(q)
	return g.position if not g.is_empty() else Vector3(p.x, human.global_position.y, p.z)


## Rumbo que hay que darle a la persona para que la animacion acostada tenga la cabeza del mismo lado.
func rumbo() -> float:
	var y := human.rotation.y
	if _cu.is_empty(): return y
	var f := (_cu[2].global_position - _cu[0].global_position) * Vector3(1, 0, 1)
	var a := _acostado * Vector3(1, 0, 1)
	if f.length() > 0.12 and a.length() > 0.12:
		y = atan2(f.x, f.z) - atan2(a.x, a.z)
	return y


## Deja la fisica y pasa a la animacion de levantarse, que ya tiene que estar en el lugar de `piso` y con el rumbo que devuelve.
func levanta() -> float:
	var y := rumbo()
	_fin.clear()
	for b in _cu: _fin.append(b.global_transform)
	suelta = false
	if is_instance_valid(_raiz): _raiz.queue_free()
	_raiz = null
	_cu.clear()
	return y


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(human) or suelta and _cu.is_empty():
		return
	if suelta:
		_acostado = sk.get_bone_global_pose(_hu[2]).origin - sk.get_bone_global_pose(_hu[0]).origin
	else:
		_k -= dt / VUELVE
		if _k <= 0.0:
			quitar.call_deferred()
			return
	var w := smoothstep(0.0, 1.0, _k) if not suelta else 1.0
	var mundo := sk.global_transform
	var gira := mundo.basis.orthonormalized().inverse()
	for i in _hu.size():
		var x: Transform3D = _cu[i].get_global_transform_interpolated() if suelta else _fin[i]
		var p := sk.get_bone_global_pose(_hu[i])
		var q := (gira * x.basis).get_rotation_quaternion()
		var o := mundo.affine_inverse() * x.origin if i == 0 else p.origin
		sk.set_bone_global_pose(_hu[i], Transform3D(Basis(p.basis.get_rotation_quaternion().slerp(q, w)).scaled(p.basis.get_scale()), p.origin.lerp(o, w)))

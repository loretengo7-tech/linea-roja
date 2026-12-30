class_name Upper
extends SkeletonModifier3D
## Segunda capa del cuerpo: de la cintura para arriba apunta, dispara o recarga mientras las piernas siguen caminando.
## Tambien sostiene el arma en la mano derecha y, con las largas, lleva las dos manos al arma.

const TOP := ["Bip01 Spine2", "Bip01 Neck", "Bip01 Head", "Bip01 L Clavicle", "Bip01 L UpperArm", "Bip01 L Forearm", "Bip01 L Hand", "Bip01 R Clavicle", "Bip01 R UpperArm", "Bip01 R Forearm", "Bip01 R Hand"]

var human: Human
var goal := 0.0                  ## 0 suelto, 1 apuntando
var weight := 0.0
var yaw := 0.0                   ## hacia donde apunta respecto del cuerpo
var pitch := 0.0
var id := ""                     ## arma en la mano
var kick := 0.0
var _long := false
var _blade := false
var _droop := 0.0                ## las de filo cuelgan hacia abajo cuando no se usan
var _hold := Transform3D.IDENTITY
var _once := ""
var _t := 0.0
var _speed := 1.0
var _s1 := -1
var _chain: Array[int] = []
var _bones: Array[int] = []
var _fing: Array[int] = []
var _tracks := {}                ## animacion -> {hueso: pista}
var _att: BoneAttachment3D
var _aim_r := Quaternion.IDENTITY
var _aim_l := Quaternion.IDENTITY
var _palm := Vector3.ZERO        ## de la muñeca a la palma, en el espacio del esqueleto al apuntar
var _s := Quaternion.IDENTITY    ## giro del esqueleto dentro del cuerpo
var _k := 1.0
var muzzle := Vector3(0, 0, -0.2)


static func of(h: Human) -> Upper:
	for c in h.skeleton.get_children():
		if c is Upper:
			return c
	var u := Upper.new()
	u.human = h
	h.skeleton.add_child(u)
	u._prepare()
	return u


func _prepare() -> void:
	var sk := human.skeleton
	_s1 = sk.find_bone("Bip01 Spine1")
	for n in ["Bip01 Pelvis", "Bip01 Spine", "Bip01 Spine1"]:
		_chain.append(sk.find_bone(n))
	for n: String in TOP:
		_bones.append(sk.find_bone(n))
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).contains("Finger"):
			(_fing if sk.get_bone_name(i).begins_with("Bip01 R") else _bones).append(i)
	_s = sk.transform.basis.get_rotation_quaternion()
	var a := human.anim.get_animation("u_aim")
	var r := _rest(a, "Bip01 R Hand")
	_aim_r = r.basis.get_rotation_quaternion()
	_aim_l = _rest(a, "Bip01 L Hand").basis.get_rotation_quaternion()
	var f := _rest(a, "Bip01 R Finger2")
	_k = sk.get_bone_global_rest(sk.find_bone("Bip01 Head")).origin.y / 1.55
	_palm = ((f.origin - r.origin).normalized() * 0.042 + r.basis.y.normalized() * 0.026) * _k


## Lugar de un hueso en la primera pose de una animacion, en el espacio del esqueleto.
func _rest(a: Animation, bone: String) -> Transform3D:
	var sk := human.skeleton
	var i := sk.find_bone(bone)
	var o := Transform3D.IDENTITY
	while i >= 0:
		var q := _sample(a, "u_aim", i, 0.0)
		o = Transform3D(Basis(q), sk.get_bone_rest(i).origin) * o
		i = sk.get_bone_parent(i)
	return o


func _sample(a: Animation, n: String, bone: int, t: float) -> Quaternion:
	if not _tracks.has(n):
		var m := {}
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				m[human.skeleton.find_bone(a.track_get_path(i).get_concatenated_subnames())] = i
		_tracks[n] = m
	var k: int = _tracks[n].get(bone, -1)
	return a.rotation_track_interpolate(k, t) if k >= 0 else human.skeleton.get_bone_pose_rotation(bone)


## Pone (o saca) un arma en la mano.
func wield(n: String) -> void:
	if n == id:
		return
	id = n
	if is_instance_valid(_att):
		_att.queue_free()
	_att = null
	if n == "" or not Arsenal.LIST.has(n) or Arsenal.LIST[n].get("mesh", "") == "":
		id = n if Arsenal.LIST.has(n) else ""
		return
	var d: Dictionary = Arsenal.LIST[n]
	_long = d.get("long", false)
	_blade = d.get("melee", false)
	var mi := MeshInstance3D.new()
	mi.name = "Arma"
	mi.mesh = Arsenal.mesh(d.mesh)
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for s in mi.mesh.get_surface_count():
		mi.set_surface_override_material(s, WorldMaterials.for_slot(mi.mesh.surface_get_material(s)))
	# Al apuntar, el caño mira al frente del esqueleto (+Z). Las de filo van a lo largo del puño, con el filo hacia los nudillos.
	var b := Basis(_s.inverse()) * Basis(Vector3.UP, PI)
	if d.get("melee", false):
		b = b * Basis(Vector3.RIGHT, PI * 0.5)
	mi.transform = Transform3D(Basis(_aim_r.inverse()) * b, _aim_r.inverse() * _palm).scaled_local(Vector3.ONE * _k)
	_hold = mi.transform
	_att = human.attach("Bip01 R Hand")
	_att.add_child(mi)
	muzzle = Vector3(0, mi.mesh.get_aabb().end.y * 0.72, mi.mesh.get_aabb().position.z)


func arm() -> MeshInstance3D: return _att.get_child(0) if is_instance_valid(_att) else null
func tip() -> Vector3:
	var a := arm()
	return a.global_transform * muzzle if a else human.global_transform * Vector3(0, 1.35, -0.5)


## Gesto de una sola vez con los brazos (disparar, recargar, lanzar).
func once(n: String, speed := 1.0, from := 0.0) -> void:
	_once = n
	_t = from
	_speed = speed


func doing() -> String: return _once


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	weight = move_toward(weight, 1.0 if _once != "" and _once != "u_shoot" else goal, dt * 7.0)
	kick = lerpf(kick, 0.0, 1.0 - exp(-dt * 13.0))
	if _blade and is_instance_valid(_att):
		var c := human.current
		_droop = move_toward(_droop, 0.0 if c.begins_with("u_slash") or c.begins_with("u_sword") else 0.85, dt * 9.0)
		(_att.get_child(0) as Node3D).transform = _hold * Transform3D(Basis(Vector3.RIGHT, -_droop), Vector3.ZERO)
	if _once != "":
		_t += dt * _speed
		if _t >= human.anim.get_animation(_once).length - 0.02:
			_once = ""
	if id != "" and _att:
		_grip()
	if weight < 0.002:
		return
	var n := _once if _once != "" and not (_long and _once == "u_shoot") else "u_aim"
	var a := human.anim.get_animation(n)
	var t := _t if n == _once else 0.0
	var w := smoothstep(0.0, 1.0, weight)
	var q := Quaternion.IDENTITY
	for i in _chain:
		q = q * _sample(a, n, i, t)
	var look := _s.inverse() * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, -pitch - kick) * _s
	var up := sk.get_bone_global_pose(sk.get_bone_parent(_s1)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(_s1, sk.get_bone_pose_rotation(_s1).slerp(up.inverse() * look * q, w))
	for i in _bones:
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(_sample(a, n, i, t), w))
	if _att == null:
		for i in _fing:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(_sample(a, n, i, t), w))
	if _long and _once in ["", "u_shoot"]:
		var f := look * _s.inverse()              # ejes: x izquierda, y arriba, z al frente
		var sh := sk.get_bone_global_pose(sk.find_bone("Bip01 R UpperArm")).origin
		var grip := sh + f * (Vector3(0.05, -0.06, 0.27 - kick * 0.4) * _k)
		_reach("R", grip - look * _palm, look * _aim_r, w)
		_reach("L", grip + f * (Vector3(0.03, 0.0, 0.33) * _k), look * _aim_l, w)


## El puño derecho siempre cerrado sobre el arma; con las de fuego, el indice queda en el gatillo.
func _grip() -> void:
	var sk := get_skeleton()
	for i in _fing:
		var n := sk.get_bone_name(i).trim_prefix("Bip01 R Finger")
		var c := 1.35 if n.length() == 1 else 1.5
		if n.begins_with("0"):
			c = 0.35 if n.length() == 1 else 0.9
		elif n.begins_with("1") and not _blade:
			c = 0.55 if n.length() == 1 else 0.8
		if n.length() == 2 and n.ends_with("2"):      # la punta, en los cuerpos que la tienen
			c *= 0.5
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, c))


## Lleva la mano a un punto doblando el codo (dos huesos).
func _reach(side: String, to: Vector3, rot: Quaternion, w: float) -> void:
	var sk := get_skeleton()
	var u := sk.find_bone("Bip01 %s UpperArm" % side)
	var f := sk.find_bone("Bip01 %s Forearm" % side)
	var h := sk.find_bone("Bip01 %s Hand" % side)
	var a := sk.get_bone_global_pose(u).origin
	var b := sk.get_bone_global_pose(f).origin
	var c := sk.get_bone_global_pose(h).origin
	to = c.lerp(to, w)
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var d := to - a
	var len_ := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.995)
	d = d.normalized()
	var x := (l1 * l1 - l2 * l2 + len_ * len_) / (2.0 * len_)
	var y := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pole := (_s.inverse() * Vector3(-0.5 if side == "R" else 0.5, -1.0, -0.15))
	pole = (pole - d * pole.dot(d)).normalized()
	var e := a + d * x + pole * y
	_swing(u, b - a, e - a)
	_swing(f, sk.get_bone_global_pose(h).origin - e, a + d * len_ - e)
	var p := sk.get_bone_global_pose(f).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(h, sk.get_bone_pose_rotation(h).slerp(p.inverse() * rot, w))


func _swing(bone: int, from: Vector3, to: Vector3) -> void:
	var sk := get_skeleton()
	if from.length() < 0.001 or to.length() < 0.001:
		return
	var g := sk.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	var p := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, p.inverse() * Quaternion(from.normalized(), to.normalized()) * g)

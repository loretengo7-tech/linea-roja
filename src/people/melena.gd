class_name Melena
extends Node
## Pelo largo con rebote: cadenas de huesos propias que cuelgan de la cabeza (SpringBoneSimulator3D), con cabeza, torso y brazos como topes.
## La malla trae los pesos (tools/estilo/pelo_akari.py) y las cadenas vienen en el json del peinado. Los de la multitud quedan rigidos.

const FRENO := 0.36      ## cuanto frena el aire a las colitas en cada paso de la simulacion
const VUELA := 7.5      ## a esta velocidad el aire pega entero
const LEJOS := 18.0      ## mas alla de esto no se simula
## [hueso, corrimiento en reposo, hasta que hueso, radio]: el torso son dos capsulas a los costados, del ancho de una campera suelta
const TOPES := [["Bip01 Head", Vector3(0, 0.085, 0.012), "", 0.093],
	["Bip01 Spine1", Vector3(0.062, 0, 0.0), "Bip01 Neck", 0.102], ["Bip01 Spine1", Vector3(-0.062, 0, 0.0), "Bip01 Neck", 0.102],
	["Bip01 Pelvis", Vector3(0.072, -0.03, 0.0), "Bip01 Spine1", 0.122], ["Bip01 Pelvis", Vector3(-0.072, -0.03, 0.0), "Bip01 Spine1", 0.122],
	["Bip01 L UpperArm", Vector3.ZERO, "Bip01 L Forearm", 0.042], ["Bip01 R UpperArm", Vector3.ZERO, "Bip01 R Forearm", 0.042], ["Bip01 L UpperArm", Vector3.ZERO, "Bip01 R UpperArm", 0.052]]

var humano: Human
var sim: SpringBoneSimulator3D
var _cuerpos: Array = []
var _antes := Vector3.INF
var _va := Vector3.ZERO      ## velocidad de la persona, suavizada


static func en(h: Human, att: Node3D, cadenas: Array) -> Melena:
	var partes := att.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with("Hair_LOD"))
	if partes.is_empty():
		return null
	var x: Transform3D = partes[0].transform
	var k := x.basis.get_scale()
	var sk := Skeleton3D.new()
	sk.name = "Pelo"
	sk.transform = Transform3D(x.basis.orthonormalized(), x.origin)
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
	sk.add_bone("raiz")
	var piel := Skin.new()
	piel.add_bind(0, Transform3D(Basis.from_scale(k), Vector3.ZERO))
	for c in cadenas.size():
		var antes := Vector3.ZERO
		for j in (cadenas[c] as Array).size() - 1:
			var p := Vector3(cadenas[c][j][0], cadenas[c][j][1], cadenas[c][j][2]) * k
			var b := sk.get_bone_count()
			sk.add_bone("p%d_%d" % [c, j])
			sk.set_bone_parent(b, 0 if j == 0 else b - 1)
			sk.set_bone_rest(b, Transform3D(Basis.IDENTITY, p - antes))
			piel.add_bind(b, Transform3D(Basis.from_scale(k), -p))
			antes = p
	sk.reset_bone_poses()
	att.add_child(sk)
	for n: MeshInstance3D in partes:
		n.reparent(sk, false)
		n.transform = Transform3D.IDENTITY
		n.skin = piel
		n.skeleton = NodePath("..")
	var m := Melena.new()
	m.name = "Melena"
	m.humano = h
	m.sim = SpringBoneSimulator3D.new()
	sk.add_child(m.sim)
	m.sim.setting_count = cadenas.size()
	for c in cadenas.size():
		m.sim.set_root_bone_name(c, "p%d_0" % c)
		m.sim.set_end_bone_name(c, "p%d_%d" % [c, cadenas[c].size() - 2])
		m.sim.set_extend_end_bone(c, true)
		m.sim.set_end_bone_direction(c, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		m.sim.set_end_bone_length(c, 0.03 if cadenas[c].size() < 6 else 0.07)
		m.sim.set_radius(c, 0.012)
		var corta: bool = cadenas[c].size() < 6      # flequillo: vuelve enseguida a su lugar
		m.sim.set_stiffness(c, 2.2 if corta else 0.7)
		m.sim.set_drag(c, 0.30 if corta else FRENO)
		m.sim.set_gravity(c, 0.15 if corta else 0.9)
		m.sim.set_enable_all_child_collisions(c, not corta)      # los topes de los hombros empujarian los mechones cortos hacia adelante
	for t: Array in TOPES:
		var s: SpringBoneCollision3D
		if t[2] == "":
			s = SpringBoneCollisionSphere3D.new()
		else:
			s = SpringBoneCollisionCapsule3D.new()
		s.radius = t[3]
		m.sim.add_child(s)
		m._cuerpos.append([s, h.skeleton.find_bone(t[0]), t[1], h.skeleton.find_bone(t[2]) if t[2] != "" else -1])
	sk.add_child(m)
	m._seguir()
	return m


## Los topes siguen a los huesos del cuerpo, que es otro esqueleto.
func _seguir() -> void:
	var sk := humano.skeleton
	var aca := sim.get_parent_node_3d()
	if not sk.is_inside_tree() or not aca.is_inside_tree():
		return
	var de := aca.global_transform.affine_inverse() * sk.global_transform
	for q: Array in _cuerpos:
		var a: Vector3 = de * _punto(sk, q[1], q[2])
		if q[3] < 0:
			q[0].transform = Transform3D(Basis.IDENTITY, q[2])      # la cabeza: mismo origen que el pelo
			continue
		var b: Vector3 = de * _punto(sk, q[3], q[2] * Vector3(0.8, 0, 1))
		var d := b - a
		q[0].height = d.length() + q[0].radius * 2.0
		q[0].transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5)


func _punto(sk: Skeleton3D, hueso: int, corre: Vector3) -> Vector3:
	var pose := sk.get_bone_global_pose(hueso)
	return pose.origin + pose.basis.orthonormalized() * (sk.get_bone_global_rest(hueso).basis.orthonormalized().inverse() * corre)


func _process(dt: float) -> void:
	if not is_instance_valid(humano) or humano.skeleton == null:
		return
	var cam := get_viewport().get_camera_3d()
	sim.active = cam == null or cam.global_position.distance_squared_to(humano.global_position) < LEJOS * LEJOS
	if sim.active:
		_seguir()
		_aire(dt)


## La simulacion frena el pelo contra el mundo, asi que caminando quedaba volando para atras como en una corrida. Se le devuelve lo que el aire no
## deberia frenar a esa velocidad: al paso cuelga, corriendo vuela. Arrancar, frenar y girar se siguen notando.
func _aire(dt: float) -> void:
	var p := humano.global_position
	var v := (p - _antes) / maxf(dt, 0.001) if _antes.is_finite() else Vector3.ZERO
	_antes = p
	if v.length() > 30.0:      # aparecio en otro lado
		v = Vector3.ZERO
	_va = _va.lerp(v, 1.0 - exp(-dt * 8.0))
	sim.external_force = _va * FRENO * (1.0 - minf(_va.length() / VUELA, 1.0))

class_name Melena
extends Node
## Pelo largo con rebote: cadenas de huesos propias que cuelgan de la cabeza (SpringBoneSimulator3D), con cabeza, torso y brazos como topes.
## La malla trae los pesos (tools/estilo/pelo_akari.py) y las cadenas vienen en el json del peinado. Los de la multitud quedan rigidos.

const LEJOS := 18.0      ## mas alla de esto no se simula
## [hueso, corrimiento en reposo, hasta que hueso, radio]: el torso son dos capsulas a los costados, del ancho de una campera suelta
const TOPES := [["Bip01 Head", Vector3(0, 0.085, 0.012), "", 0.093],
	["Bip01 Spine1", Vector3(0.062, 0, 0.0), "Bip01 Neck", 0.102], ["Bip01 Spine1", Vector3(-0.062, 0, 0.0), "Bip01 Neck", 0.102],
	["Bip01 Pelvis", Vector3(0.072, -0.03, 0.0), "Bip01 Spine1", 0.122], ["Bip01 Pelvis", Vector3(-0.072, -0.03, 0.0), "Bip01 Spine1", 0.122],
	["Bip01 L UpperArm", Vector3.ZERO, "Bip01 L Forearm", 0.042], ["Bip01 R UpperArm", Vector3.ZERO, "Bip01 R Forearm", 0.042], ["Bip01 L UpperArm", Vector3.ZERO, "Bip01 R UpperArm", 0.052]]
## Lo mismo por encima de un sueter ancho, medido sobre la prenda (la espalda queda a 11 cm del eje), mas medio mechon: sin esto la
## colita se hundia en la tela y asomaba un pedazo distinto en cada paso.
## Sin los brazos: la colita cuelga detras de ellos y al trotar el codo le daba un latigazo.
const TOPES_ANCHO := [["Bip01 Head", Vector3(0, 0.085, 0.012), "", 0.093],
	["Bip01 Spine1", Vector3(0.085, 0, 0.015), "Bip01 Neck", 0.118], ["Bip01 Spine1", Vector3(-0.085, 0, 0.015), "Bip01 Neck", 0.118],
	["Bip01 Pelvis", Vector3(0.085, -0.03, 0.0), "Bip01 Spine1", 0.150], ["Bip01 Pelvis", Vector3(-0.085, -0.03, 0.0), "Bip01 Spine1", 0.150],
	["Bip01 L UpperArm", Vector3.ZERO, "Bip01 R UpperArm", 0.078]]
const ANCHAS := ["f_tejido"]      ## conjuntos con la parte de arriba asi de suelta

var humano: Human
var sim: SpringBoneSimulator3D
var _cuerpos: Array = []


static func en(h: Human, att: Node3D, cadenas: Array, cortas := 0.0) -> Melena:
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
		var largo := 0.0
		for j in range(1, (cadenas[c] as Array).size()):
			largo += Vector3(cadenas[c][j][0], cadenas[c][j][1], cadenas[c][j][2]).distance_to(Vector3(cadenas[c][j - 1][0], cadenas[c][j - 1][1], cadenas[c][j - 1][2]))
		var corta: bool = largo < cortas if cortas > 0.0 else cadenas[c].size() < 6      # flequillo: vuelve enseguida a su lugar
		m.sim.set_stiffness(c, 2.2 if corta else 4.0)      # las colitas, firmes y pesadas: al paso cuelgan apenas atras, lejos de los brazos
		m.sim.set_drag(c, 0.30 if corta else 0.48)
		m.sim.set_gravity(c, 0.15 if corta else 1.8)
		m.sim.set_enable_all_child_collisions(c, not corta)      # los topes de los hombros empujarian los mechones cortos hacia adelante
	for t: Array in (TOPES_ANCHO if Look.anime(h.look).body in ANCHAS else TOPES):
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


func _process(_dt: float) -> void:
	if not is_instance_valid(humano) or humano.skeleton == null:
		return
	var cam := get_viewport().get_camera_3d()
	sim.active = cam == null or cam.global_position.distance_squared_to(humano.global_position) < LEJOS * LEJOS
	if sim.active:
		_seguir()


class_name Yoru
extends Node3D
## El gato negro de la historia. Camina con su animacion; quieto respira, mueve la cola y las orejas miran para todos lados.

const K := 0.00072
var _ap: AnimationPlayer
var _sk: Skeleton3D
var _cola: Array = []
var _cabeza := -1
var _t := 0.0
var _v := 0.0
var _ve := 0.0


func _ready() -> void:
	var m: Node3D = (load("res://assets/pets/yoru.glb") as PackedScene).instantiate()
	m.scale = Vector3.ONE * K
	m.rotation.y = PI      # el modelo mira hacia +Z
	add_child(m)
	for n: AnimationPlayer in m.find_children("*", "AnimationPlayer", true, false):
		_ap = n
		var a := n.get_animation(n.get_animation_list()[0])
		a.loop_mode = Animation.LOOP_LINEAR
		n.play(n.get_animation_list()[0])
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		n.extra_cull_margin = 1.0
		var tinta := Human._outline()
		if tinta:
			n.material_overlay = tinta
	_sk = m.find_children("*", "Skeleton3D", true, false)[0]
	for i in _sk.get_bone_count():
		var b := _sk.get_bone_name(i)
		if b.begins_with("tail"):
			_cola.append(i)
		elif b.begins_with("head"):
			_cabeza = i


func anda(v: float) -> void: _v = v


func _process(dt: float) -> void:
	_t += dt
	_ve = lerpf(_ve, _v, 1.0 - exp(-8.0 * dt))
	if _ap:
		_ap.speed_scale = _ve * 1.35
	if _ve < 0.4 and _sk:      # quieto: cola y cabeza
		var k := 1.0 - _ve / 0.4
		for j in _cola.size():
			_sk.set_bone_pose_rotation(_cola[j], _sk.get_bone_pose_rotation(_cola[j]).slerp(_sk.get_bone_rest(_cola[j]).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, 0.16 * sin(_t * 1.7 - j * 0.6)), k * 0.2))
		if _cabeza >= 0:
			_sk.set_bone_pose_rotation(_cabeza, _sk.get_bone_pose_rotation(_cabeza).slerp(_sk.get_bone_rest(_cabeza).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, 0.28 * sin(_t * 0.5) * maxf(sin(_t * 0.23), 0.0)), k * 0.1))

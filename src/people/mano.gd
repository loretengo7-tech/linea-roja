class_name Mano
extends SkeletonModifier3D
## Caminando despacio al lado de una pared, la mano de ese lado la va rozando. Solo quien juega, y solo si la pared es lisa y queda al alcance.

const CADA := 0.08              ## cada cuanto mira si hay pared
var human: Human
var _b := {}
var _t := 0.0
var _k := 0.0
var _lado := ""
var _pared := Vector3.INF       ## punto de la pared donde va la palma, en el mundo
var _n := Vector3.ZERO
var _hace := 0.0                ## cuanto hace que hay pared seguida


static func en(h: Human) -> Mano:
	for c in h.skeleton.get_children():
		if c is Mano: return c
	var m := Mano.new()
	m.human = h
	for l: String in ["L", "R"]:
		for n: String in ["UpperArm", "Forearm", "Hand"]:
			m._b[l + n] = h.skeleton.find_bone("Bip01 %s %s" % [l, n])
			if m._b[l + n] < 0:
				m.free()
				return null
	h.skeleton.add_child(m)
	h.skeleton.move_child(m, 0)      # antes que la ropa, que mira donde quedaron los brazos
	return m


func _vale() -> Walker:
	var w := human.get_parent() as Walker
	if w == null or not human.is_visible_in_tree() or w.mode != Walker.Mode.FOOT or w.first_person: return null
	if w.speed < 0.5 or w.speed > 2.6 or w.crouched or w.loaded or human.carry or w.hand_in_hand or w.busy() or not w.is_on_floor(): return null
	return w if human.current.begins_with("n_walk") or human.current.begins_with("u_walk") or human.current in ["walk", "stroll"] else null


func _physics_process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = CADA
		var w := _vale()
		var antes := _lado
		if w == null: _lado = ""
		else: _busca(w)
		_hace = _hace + CADA if _lado != "" and _lado == antes else 0.0
	if _lado != "" and _pared.is_finite():      # la pared sigue de largo entre una mirada y la otra
		var w := human.get_parent() as Walker
		if w: _pared += Plane(_n, 0.0).project(Vector3(w.velocity.x, 0, w.velocity.z)) * dt
	_k = move_toward(_k, 1.0 if _hace > 0.25 else 0.0, dt * 2.6)


func _busca(w: Walker) -> void:
	var s := human.get_world_3d().direct_space_state
	var b := Basis(Vector3.UP, w.facing)
	var p := w.global_position + Vector3.UP * 1.0
	var mejor := 0.62
	_lado = ""
	for l: float in [-1.0, 1.0]:
		var d := b.x * l
		var r := s.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + (d * 0.86 - b.z * 0.36).normalized() * 0.75, 1, [w.get_rid()]))
		if r.is_empty() or absf((r.normal as Vector3).y) > 0.2: continue
		var n: Vector3 = r.normal
		var lejos := (p - (r.position as Vector3)).dot(n)
		if lejos > mejor or lejos < 0.26 or absf(n.dot(b.z)) > 0.45 or r.collider is RigidBody3D or r.collider is CharacterBody3D: continue
		mejor = lejos
		_lado = "R" if l > 0.0 else "L"
		_n = n
		_pared = r.position


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or _k <= 0.0 or not _pared.is_finite(): return
	if _lado != "": _ult = _lado
	if _ult == "": return
	var g := sk.global_transform
	var inv := g.affine_inverse()
	var mano: int = _b[_ult + "Hand"]
	var t := sk.get_bone_global_pose(mano)
	var k := smoothstep(0.0, 1.0, _k)
	var meta := (g * t.origin).lerp(_pared + _n * 0.045, k)
	Pies.pierna(sk, _b[_ult + "UpperArm"], _b[_ult + "Forearm"], mano, Transform3D(t.basis, inv * meta))
	# La palma contra la pared y los dedos hacia adelante y arriba
	var dedos := sk.get_bone_children(mano)
	if dedos.is_empty(): return
	var h := sk.get_bone_global_pose(mano)
	var medio := Vector3.ZERO
	var c := 0
	for f in dedos:
		if String(sk.get_bone_name(f)).ends_with("Finger0"): continue
		medio += sk.get_bone_global_pose(f).origin
		c += 1
	if c == 0: return
	var va := (medio / c - h.origin).normalized()
	var w := human.get_parent() as Walker
	var frente := Vector3(-sin(w.facing), 0, -cos(w.facing)) if w else Vector3.FORWARD
	var quiere := (inv.basis * (Plane(_n, 0.0).project(frente) + Vector3.UP * 0.9 - _n * 0.12)).normalized()
	sk.set_bone_global_pose(mano, Transform3D(Basis(Quaternion.IDENTITY.slerp(Quaternion(va, quiere), k * 0.85)) * h.basis, h.origin))


var _ult := ""

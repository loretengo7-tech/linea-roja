class_name Pies
extends SkeletonModifier3D
## Los pies apoyan donde esta el piso de verdad: en una cuesta uno queda mas alto que el otro, en una escalera cada uno en su escalon, y la suela
## toma la inclinacion. La cadera baja lo que pida el pie mas bajo. En lo plano no toca nada. Para quien juega y los que tiene cerca.

const ANDA := ["idle", "walk", "run", "stroll", "n_", "u_walk", "u_jog", "u_sprint", "u_crouch", "talk", "listen", "think", "phone", "wait", "wave", "cradle", "lift", "stretch", "yawn", "hold", "camera"]
const TOPE := 0.34                ## mas que eso es un pozo o una pared, no un escalon
var human: Human
var lejos := 14.0                 ## a mas distancia de la camara no vale la pena
var _b := {}
var _pie := {"L": Vector3.INF, "R": Vector3.INF}      ## donde lo pone la animacion, en el mundo
var _alto := {"L": 0.0, "R": 0.0}
var _piso := {"L": INF, "R": INF}                    ## alto del piso debajo de cada pie, en el mundo: asi el pie apoyado queda clavado aunque el cuerpo suba
var _punta := {"L": Vector3.INF, "R": Vector3.INF}
var _normal := {"L": Vector3.UP, "R": Vector3.UP}
var _cadera := 0.0
var _k := 0.0


static func en(h: Human) -> Pies:
	for c in h.skeleton.get_children():
		if c is Pies: return c
	var p := Pies.new()
	p.human = h
	for l: String in ["L", "R"]:
		for n: String in ["Thigh", "Calf", "Foot"]:
			p._b[l + n] = h.skeleton.find_bone("Bip01 %s %s" % [l, n])
			if p._b[l + n] < 0:
				p.free()
				return null
		p._b[l + "Toe0"] = h.skeleton.find_bone("Bip01 %s Toe0" % l)
	p._b.Pelvis = h.skeleton.find_bone("Bip01 Pelvis")
	h.skeleton.add_child(p)
	h.skeleton.move_child(p, 0)      # antes que el cuerpo, la ropa y el pelo, que miran donde quedaron las piernas
	return p


func _vale() -> bool:
	if not human.is_visible_in_tree(): return false
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(human.global_position) > lejos * lejos: return false
	var w := human.get_parent() as Walker
	if w and (w.mode != Walker.Mode.FOOT or not w.is_on_floor() and w._air > 0.12): return false
	if Caida.de(human) != null: return false
	return ANDA.any(func(s: String) -> bool: return human.current.begins_with(s)) or PoseDrama.has(human.current) and PoseDrama.P[human.current][0] == "idle"


func _physics_process(dt: float) -> void:
	var si := _vale()
	_k = move_toward(_k, 1.0 if si else 0.0, dt * 5.0)
	if _k <= 0.0: return
	var s := human.get_world_3d().direct_space_state
	var y := human.global_position.y
	var va := {}
	for l: String in ["L", "R"]:
		var h := 0.0
		var n := Vector3.UP
		var p: Vector3 = _pie[l]
		if si and p.is_finite():
			var r := _rayo(s, p, y)
			if not r.is_empty():
				h = r.position.y - y
				n = r.normal
			var pu: Vector3 = _punta[l]
			if pu.is_finite():      # la punta ya esta sobre el escalon de arriba: el pie entero va a esa altura, no adentro del filo
				var r2 := _rayo(s, pu, y)
				if not r2.is_empty() and (r2.normal as Vector3).y > 0.985 and r2.position.y - y > h + 0.07:
					h = r2.position.y - y
					n = r2.normal
		va[l] = h
		_normal[l] = (_normal[l] as Vector3).lerp(n, 1.0 - exp(-12.0 * dt)).normalized()
		var q: float = _piso[l]
		if absf(q - y - h) > TOPE + 0.06 or not si: q = y + h      # recien aparece o lo movieron de lugar
		_piso[l] = move_toward(q, y + h, (3.4 if y + h > q else 2.2) * dt)      # una cuesta la sigue sin atraso; un escalon lo toma en un par de cuadros
		_alto[l] = clampf(_piso[l] - y, -TOPE, TOPE) if si else lerpf(_alto[l], 0.0, 1.0 - exp(-11.0 * dt))
	_cadera = lerpf(_cadera, clampf(minf(va.L, va.R), -0.30, 0.10), 1.0 - exp(-14.0 * dt))


func _rayo(s: PhysicsDirectSpaceState3D, p: Vector3, y: float) -> Dictionary:
	var r := s.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.60, p.z), Vector3(p.x, y - TOPE - 0.1, p.z), 1))
	return r if not r.is_empty() and (r.normal as Vector3).y > 0.6 and absf(r.position.y - y) < TOPE else {}


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null: return
	var g := sk.global_transform
	var pose := {}
	for l: String in ["L", "R"]:
		pose[l] = sk.get_bone_global_pose(_b[l + "Foot"])
		_pie[l] = g * (pose[l] as Transform3D).origin
		if _b[l + "Toe0"] >= 0: _punta[l] = g * sk.get_bone_global_pose(_b[l + "Toe0"]).origin
	if _k <= 0.0 or absf(_alto.L) < 0.008 and absf(_alto.R) < 0.008 and absf(_cadera) < 0.008: return
	var inv := g.affine_inverse()
	var arriba := inv.basis * Vector3.UP      # un metro del mundo, en las medidas del esqueleto
	var p := sk.get_bone_global_pose(_b.Pelvis)
	sk.set_bone_global_pose(_b.Pelvis, Transform3D(p.basis, p.origin + arriba * _cadera * _k))
	var piso := human.global_position.y
	for l: String in ["L", "R"]:
		var t: Transform3D = pose[l]
		var meta := t.origin + arriba * float(_alto[l]) * _k
		var apoya := 1.0 - smoothstep(0.13, 0.26, float(_pie[l].y) - piso)      # en el aire el pie sigue como en la animacion
		var gira := Quaternion(Vector3.UP, _normal[l]) if Vector3.UP.dot(_normal[l]) < 0.9999 else Quaternion.IDENTITY
		var b := (inv.basis.orthonormalized() * Basis(Quaternion.IDENTITY.slerp(gira, apoya * _k)) * g.basis.orthonormalized()) * t.basis
		pierna(sk, _b[l + "Thigh"], _b[l + "Calf"], _b[l + "Foot"], Transform3D(b, meta))


## Dobla cadera y rodilla para que el pie quede en `meta` (medidas del esqueleto). La rodilla sigue doblando para donde doblaba.
static func pierna(sk: Skeleton3D, muslo: int, canilla: int, pie: int, meta: Transform3D) -> void:
	var a := sk.get_bone_global_pose(muslo)
	var f := sk.get_bone_global_pose(canilla)
	var h := sk.get_bone_global_pose(pie)
	var l1 := a.origin.distance_to(f.origin)
	var l2 := f.origin.distance_to(h.origin)
	var d := clampf(a.origin.distance_to(meta.origin), absf(l1 - l2) + 0.02, (l1 + l2) * 0.9995)
	var eje := (f.origin - a.origin).cross(h.origin - f.origin)
	eje = eje.normalized() if eje.length() > 0.002 else Vector3.RIGHT
	var quiere := PI - acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
	var tiene := (f.origin - a.origin).angle_to(h.origin - f.origin)
	sk.set_bone_global_pose(canilla, Transform3D(Basis(eje, quiere - tiene) * f.basis, f.origin))
	var h2 := sk.get_bone_global_pose(pie).origin
	sk.set_bone_global_pose(muslo, Transform3D(Basis(Quaternion((h2 - a.origin).normalized(), (meta.origin - a.origin).normalized())) * a.basis, a.origin))
	sk.set_bone_global_pose(pie, Transform3D(meta.basis, sk.get_bone_global_pose(pie).origin))

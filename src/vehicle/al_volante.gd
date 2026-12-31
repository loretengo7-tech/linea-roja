class_name AlVolante
extends SkeletonModifier3D
## Las manos de quien maneja van agarradas al aro y giran con el. En la vista de adentro la cabeza se achica para no tapar la camara.

const CIERRA := [0.85, 0.95, 0.60]      ## radianes que dobla cada falange alrededor del aro
const PULGAR := [0.30, 0.35, 0.25]
const GRIP := 1.15              ## hasta donde acompaña la mano sin soltar; mas alla, el aro le resbala entre los dedos
var aro: Transform3D            ## centro del volante y su eje (z hacia quien maneja), en el espacio del auto
var radio := 0.178
var giro := 0.0                 ## radianes
var sin_cabeza := false
var cuello_en := Vector3.INF    ## donde tiene que quedar el cuello para que la camara este en los ojos
var auto: Node3D
var _b := {}
var _g := 0.0
var _acomoda := 0.8
var ultimo: Array = []          ## donde quedaron las dos manos, en el espacio del auto (para las pruebas)


static func en(h: Human, de: Node3D) -> AlVolante:
	var m := AlVolante.new()
	m.auto = de
	for l: String in ["L", "R"]:
		for n: String in ["UpperArm", "Forearm", "Hand"]:
			m._b[l + n] = h.skeleton.find_bone("Bip01 %s %s" % [l, n])
			if m._b[l + n] < 0:
				m.free()
				return null
		for n in 5:
			for z in 3: m._b[l + "Finger%d%s" % [n, str(z) if z else ""]] = h.skeleton.find_bone("Bip01 %s Finger%d%s" % [l, n, str(z) if z else ""])
		if m._b[l + "Finger1"] < 0 or m._b[l + "Finger4"] < 0:
			m.free()
			return null
	m._b.cuello = h.skeleton.find_bone("Bip01 Neck")
	m._b.cabeza = h.skeleton.find_bone("Bip01 Head")      # se achica la cabeza y no el cuello: los hombros cuelgan del cuello
	h.skeleton.add_child(m)
	h.skeleton.move_child(m, 0)
	return m


static func _marco(adelante: Vector3, costado: Vector3) -> Basis:
	var f := adelante.normalized()
	var s := (costado - f * costado.dot(f)).normalized()
	return Basis(f, s, f.cross(s))


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or auto == null or not auto.is_inside_tree(): return
	_g = lerpf(_g, clampf(giro, -GRIP, GRIP), 1.0 - exp(-dt * 14.0))
	if cuello_en.is_finite() and int(_b.cuello) >= 0:      # el cuerpo entero se corre, hasta que se acomoda
		var h := sk.global_transform * sk.get_bone_global_pose(_b.cuello).origin
		var va := auto.global_transform.affine_inverse() * h
		var quien := auto.get("driver") as Node3D
		if quien and va.distance_to(cuello_en) > 0.02: quien.set_deferred("position", quien.position + cuello_en - va)
		_acomoda -= dt
		if _acomoda <= 0.0:
			cuello_en = Vector3.INF
			_acomoda = 0.8
	var a := sk.global_transform.affine_inverse() * auto.global_transform * aro
	var eje := a.basis.z.normalized()
	var esc := a.basis.x.length()
	for l: String in ["L", "R"]:
		var mano: int = _b[l + "Hand"]
		var t := sk.get_bone_global_pose(mano)
		var base := (PI if l == "L" else 0.0) + (-0.12 if l == "L" else 0.12)      # a las nueve y cuarto
		var ang := base + _g
		var borde := a.origin + (a.basis.x.normalized() * cos(ang) + a.basis.y.normalized() * sin(ang)) * radio * esc
		var radial := (borde - a.origin).normalized()
		var arriba := eje.cross(radial) * (1.0 if l == "R" else -1.0)      # a lo largo del aro, del lado del indice
		# La palma mira al centro, los dedos pasan por detras del aro y los nudillos quedan a lo largo de el
		var f1 := sk.get_bone_global_pose(_b[l + "Finger1"]).origin
		var f4 := sk.get_bone_global_pose(_b[l + "Finger4"]).origin
		var va := ((f1 + f4) * 0.5 - t.origin)
		var tiene := _marco(va, f1 - f4)
		var quiere := _marco(-eje * 0.86 + radial * 0.10 + arriba * 0.22, arriba)
		var gi := Basis(Quaternion.IDENTITY.slerp((quiere * tiene.inverse()).get_rotation_quaternion(), 0.85))
		Pies.pierna(sk, _b[l + "UpperArm"], _b[l + "Forearm"], mano, Transform3D(gi * t.basis, borde - gi * va * 0.92 + eje * 0.012 * esc + radial * 0.016 * esc))
		var lado := (sk.get_bone_global_pose(_b[l + "Finger1"]).origin - sk.get_bone_global_pose(_b[l + "Finger4"]).origin).normalized() * (1.0 if l == "R" else -1.0)
		for n in 5:
			for z in 3:
				var h: int = _b.get(l + "Finger%d%s" % [n, str(z) if z else ""], -1)
				if h < 0: continue
				var p := sk.get_bone_global_pose(h)
				sk.set_bone_global_pose(h, Transform3D(Basis(lado, (CIERRA if n else PULGAR)[z]) * p.basis, p.origin))
	ultimo = [auto.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(_b.LHand).origin, auto.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(_b.RHand).origin]
	if sin_cabeza and int(_b.cabeza) >= 0:
		sk.set_bone_pose_scale(_b.cabeza, Vector3.ONE * 0.02)

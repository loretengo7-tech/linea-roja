class_name Separa
extends SkeletonModifier3D
## Cuerpos con mas cadera: cuando los brazos cuelgan, los abre unos grados para que las manos no se hundan en la pierna. Con el brazo levantado o al volante no hace nada.

var grados := 8.0
var cierra := 0.0      ## y cuanto vuelve el antebrazo hacia el cuerpo: el codo despega la manga y la mano cuelga al lado del muslo
var muslo := 0.0       ## pantalon ancho: sentado, la mano se apoya a esta distancia del hueso del muslo y no se hunde en la tela
var human: Human


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for l: Array in [["L", 1.0], ["R", -1.0]]:
		var a := sk.find_bone("Bip01 %s UpperArm" % l[0])
		var b := sk.find_bone("Bip01 %s Forearm" % l[0])
		if a < 0 or b < 0 or (is_instance_valid(human) and human.hand == l[0]):      # la mano tomada queda donde la espera la otra
			continue
		var p := sk.get_bone_global_pose(a)
		var d := (sk.get_bone_global_pose(b).origin - p.origin).normalized()
		var k := smoothstep(0.72, 0.96, -d.y)
		if k > 0.0 and grados > 0.0:
			sk.set_bone_global_pose(a, Transform3D(Basis(Vector3.BACK, deg_to_rad(grados) * k * l[1]) * p.basis, p.origin))
			if cierra > 0.0:
				var q := sk.get_bone_global_pose(b)
				sk.set_bone_global_pose(b, Transform3D(Basis(Vector3.BACK, deg_to_rad(-cierra) * k * l[1]) * q.basis, q.origin))
		if muslo > 0.0 and is_instance_valid(human) and human.current.begins_with("sit"):
			_apoya(sk, a, l[0])


## La palma descansa a mitad del muslo de ese lado, por arriba de la tela: hombro y codo la llevan hasta ahi.
func _apoya(sk: Skeleton3D, a: int, lado: String) -> void:
	var b := sk.find_bone("Bip01 %s Forearm" % lado)
	var w := sk.find_bone("Bip01 %s Hand" % lado)
	var t := sk.get_bone_global_pose(sk.find_bone("Bip01 %s Thigh" % lado)).origin
	var r := sk.get_bone_global_pose(sk.find_bone("Bip01 %s Calf" % lado)).origin
	var m := sk.get_bone_global_pose(w).origin
	if absf((r - t).normalized().y) > 0.65:
		return
	var c := Geometry3D.get_closest_point_to_segment(m, t, r)
	if c.distance_to(m) >= muslo + 0.03:      # escribe, habla con las manos: no estan en la falda
		return
	c = t.lerp(r, clampf((c - t).length() / (r - t).length(), 0.42, 0.85))
	var va := c + (Vector3.UP * 2.0 + ((m - c) * Vector3(1, 0, 0)).limit_length(0.5)).normalized() * muslo
	# dos huesos: el codo queda del lado donde estaba
	var h := sk.get_bone_global_pose(a).origin
	var e := sk.get_bone_global_pose(b).origin
	var l1 := h.distance_to(e)
	var l2 := e.distance_to(m)
	var d := clampf(h.distance_to(va), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var eje := (va - h).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var fuera := (e - h) - eje * (e - h).dot(eje)
	fuera = (fuera.normalized() + Vector3(0.35 if lado == "L" else -0.35, 0, -0.6)).slide(eje).normalized()
	var codo := h + eje * x + fuera * sqrt(maxf(l1 * l1 - x * x, 0.0))
	_gira(sk, a, e, codo)
	_gira(sk, b, sk.get_bone_global_pose(w).origin, h + eje * d)
	_gira(sk, w, sk.get_bone_global_pose(sk.find_bone("Bip01 %s Finger21" % lado)).origin, sk.get_bone_global_pose(w).origin + (r - t).normalized() + Vector3.UP * 0.06)


func _gira(sk: Skeleton3D, hueso: int, de: Vector3, a: Vector3) -> void:
	var g := sk.get_bone_global_pose(hueso)
	sk.set_bone_global_pose(hueso, Transform3D(Basis(Quaternion((de - g.origin).normalized(), (a - g.origin).normalized())) * g.basis, g.origin))

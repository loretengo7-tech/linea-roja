class_name Separa
extends SkeletonModifier3D
## Cuerpos con mas cadera: cuando los brazos cuelgan, los abre unos grados para que las manos no se hundan en la pierna. Con el brazo levantado o al volante no hace nada.

var grados := 8.0
var cierra := 0.0      ## y cuanto vuelve el antebrazo hacia el cuerpo: el codo despega la manga y la mano cuelga al lado del muslo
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
		if k > 0.0:
			sk.set_bone_global_pose(a, Transform3D(Basis(Vector3.BACK, deg_to_rad(grados) * k * l[1]) * p.basis, p.origin))
			if cierra > 0.0:
				var q := sk.get_bone_global_pose(b)
				sk.set_bone_global_pose(b, Transform3D(Basis(Vector3.BACK, deg_to_rad(-cierra) * k * l[1]) * q.basis, q.origin))

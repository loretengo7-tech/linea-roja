class_name Agarre
extends SkeletonModifier3D
## Lleva las manos a un punto fijo del mundo (el filo de una pared) por encima de la animacion, sea cual sea el largo de los brazos.

var punto := {"L": Vector3.ZERO, "R": Vector3.ZERO}      ## muñecas, en el mundo
var peso := {"L": 0.0, "R": 0.0}
var error := 0.0                                         ## lo que falto para llegar, la peor de las dos
var _h := {}


static func en(h: Human) -> Agarre:
	for c in h.skeleton.get_children():
		if c is Agarre: return c
	var a := Agarre.new()
	a.name = "Agarre"
	h.skeleton.add_child(a)
	h.skeleton.move_child(a, 0)      # antes que el pelo y la ropa
	for l: String in ["L", "R"]:
		a._h[l] = [h.skeleton.find_bone("Bip01 %s UpperArm" % l), h.skeleton.find_bone("Bip01 %s Forearm" % l), h.skeleton.find_bone("Bip01 %s Hand" % l)]
	return a


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null: return
	error = 0.0
	for l: String in peso:
		var w: float = peso[l]
		if w <= 0.001 or _h[l][0] < 0: continue
		var a := sk.get_bone_global_pose(_h[l][0])
		var b := sk.get_bone_global_pose(_h[l][1])
		var c := sk.get_bone_global_pose(_h[l][2])
		var meta: Vector3 = c.origin.lerp(sk.global_transform.affine_inverse() * (punto[l] as Vector3), w)
		var l1 := a.origin.distance_to(b.origin)
		var l2 := b.origin.distance_to(c.origin)
		var d := meta - a.origin
		var n := clampf(d.length(), 0.05, (l1 + l2) * 0.998)
		if w > 0.95: error = maxf(error, (d.length() - n) * sk.global_basis.get_scale().y)
		if d.length() < 0.001: continue
		d = d.normalized()
		var x := (l1 * l1 - l2 * l2 + n * n) / (2.0 * n)
		var codo := b.origin - a.origin
		codo = (codo - d * codo.dot(d)).normalized()
		var e := a.origin + d * x + codo * sqrt(maxf(l1 * l1 - x * x, 0.0))
		var qa := Quaternion((b.origin - a.origin).normalized(), (e - a.origin).normalized())
		sk.set_bone_global_pose(_h[l][0], Transform3D(Basis(qa) * a.basis, a.origin))
		b = sk.get_bone_global_pose(_h[l][1])
		c = sk.get_bone_global_pose(_h[l][2])
		var giro := c.basis
		var qb := Quaternion((c.origin - b.origin).normalized(), (a.origin + d * n - b.origin).normalized())
		sk.set_bone_global_pose(_h[l][1], Transform3D(Basis(qb) * b.basis, b.origin))
		sk.set_bone_global_pose(_h[l][2], Transform3D(giro, sk.get_bone_global_pose(_h[l][2]).origin))

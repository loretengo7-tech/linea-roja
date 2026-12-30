class_name PoseTrepa
extends RefCounted
## Colgarse de un borde, subirse a el y pasar por arriba de una valla. Se hornean como PoseMove; el camino del cuerpo lo lleva Borde con las mismas curvas,
## asi los pies y las manos quedan donde estan apoyados. Las manos las termina de poner Agarre sobre el filo de verdad.

const P := {"cuelga": ["idle", 2.6, 20, true], "trepa": ["idle", 1.15, 30, false], "valla": ["idle", 0.66, 20, false]}
const ALTO := 1.78      ## del pie al filo cuando cuelga una persona de tamaño 1
const LEJOS := 0.31     ## del eje del cuerpo a la pared

## Camino del cuerpo al subir desde colgado: [momento, altura, avance]
const SUBE := [[0.0, 0.0, 0.0], [0.12, 0.05, 0.0], [0.34, 0.62, -0.01], [0.52, 1.08, 0.03], [0.72, 1.40, 0.22], [0.88, 1.74, 0.44], [1.0, 1.92, 0.56]]
## Pie derecho (el que sube primero) y izquierdo, respecto del filo: [momento, altura, avance]
const PIE_D := [[0.0, -1.80, -0.24], [0.2, -1.30, -0.16], [0.40, -0.80, -0.20], [0.55, -0.10, -0.22], [0.66, 0.10, 0.20], [1.0, 0.09, 0.26]]
const PIE_I := [[0.0, -1.86, -0.28], [0.25, -1.62, -0.16], [0.45, -1.02, -0.16], [0.68, -0.72, -0.24], [0.82, -0.02, -0.20], [0.93, 0.13, 0.16], [1.0, 0.09, 0.24]]


static func has(n: String) -> bool: return P.has(n)


static func camino(u: float) -> Vector2:
	var c := PoseMove._curva(SUBE, u)
	return Vector2(c.x * ALTO / 1.92, c.y)


## En que momento de la subida el filo queda a esa altura de los pies (persona de tamaño 1): un muro bajo empieza por la mitad.
static func entra(alto: float) -> float:
	var u := 0.0
	while u < 0.70 and ALTO - camino(u).x > alto:
		u += 0.01
	return u


static func bake(lib: AnimationLibrary, skel: Skeleton3D, n: String) -> void:
	var s: Array = P[n]
	PoseBaker.new(skel).bake(lib, s[0], n, s[1], s[2], s[3], func(k: PoseBaker, u: float) -> void: _pose(k, n, u))


static func _pie(k: PoseBaker, side: String, p: Vector3, punta: float, open_ := 0.25) -> void:
	k.reach(side, true, p, Vector3(open_ if side == "L" else -open_, 0.15, 1))
	k.turn(side + " Foot", Vector3(punta, 0, 0))


static func _pose(k: PoseBaker, n: String, u: float) -> void:
	var a := u * TAU
	match n:
		"cuelga":
			var v := sin(a)
			k.move_root(Vector3(0.012 * v, -0.02, -0.02))
			k.turn("Pelvis", Vector3(0.05 + 0.02 * cos(a), 0, 0.03 * v))
			k.turn("Spine1", Vector3(-0.08, 0, -0.03 * v))
			k.turn("Neck", Vector3(-0.30, 0.05 * v, 0))
			var c := k.at("Pelvis")
			_pie(k, "L", c + Vector3(0.10, -0.80, -0.10 + 0.03 * v), 0.85)
			_pie(k, "R", c + Vector3(-0.09, -0.70, -0.02 - 0.03 * v), 0.80)
			for e: String in ["L", "R"]:
				var m := 1.0 if e == "L" else -1.0
				k.turn(e + " Clavicle", Vector3(0, 0, 0.42 * m))
				k.reach(e, false, Vector3(0.21 * m, ALTO - 0.05, LEJOS - 0.05), Vector3(0.8 * m, -0.3, -0.25))
				k.point_hand(e, Vector3(0, 0.8, 0.6))
				k.close_hand(e, 0.42)
		"trepa":
			var r := camino(u)
			var filo := Vector3(0, ALTO - r.x, LEJOS - r.y)
			# el tronco se vuelca sobre el borde y se endereza al pararse
			var dobla := PoseMove._curva([[0.0, 0.05], [0.3, 0.12], [0.52, 0.62], [0.72, 0.95], [0.88, 0.45], [1.0, 0.0]], u).x
			var baja := PoseMove._curva([[0.0, -0.02], [0.3, -0.02], [0.55, 0.0], [0.74, -0.30], [0.88, -0.24], [1.0, 0.0]], u).x
			k.move_root(Vector3(0, baja, -0.10 * dobla))
			k.turn("Pelvis", Vector3(dobla * 0.45, 0, 0))
			k.turn("Spine1", Vector3(dobla * 0.55, 0, 0))
			k.turn("Neck", Vector3(-0.25 * (1.0 - u) - dobla * 0.55, 0, 0))
			var d := PoseMove._curva(PIE_D, u)
			var i := PoseMove._curva(PIE_I, u)
			var p := lerpf(0.85, 0.0, smoothstep(0.50, 0.66, u))
			var q := lerpf(0.85, 0.0, smoothstep(0.80, 0.95, u))
			_pie(k, "R", filo + Vector3(-0.12, d.x, d.y), p, 0.45)
			_pie(k, "L", filo + Vector3(0.11, i.x, i.y), q, 0.35)
			var suelta := smoothstep(0.74, 0.92, u)
			var plana := smoothstep(0.30, 0.50, u)      # de colgar de los dedos a empujar con la palma
			for e: String in ["L", "R"]:
				var m := 1.0 if e == "L" else -1.0
				k.turn(e + " Clavicle", Vector3(0, 0, 0.42 * m * (1.0 - smoothstep(0.12, 0.45, u))))
				var libre := k.at(e + " Hand")
				var fijo := filo + Vector3(0.23 * m, lerpf(-0.05, 0.06, plana), lerpf(-0.05, 0.05, plana))
				k.reach(e, false, fijo.lerp(libre, suelta), Vector3(0.8 * m, lerpf(-0.3, 0.25, plana), -0.7))
				if suelta < 0.98:
					k.point_hand(e, Vector3(-0.1 * m, lerpf(0.8, -0.1, plana), lerpf(0.6, 1.0, plana)).lerp(Vector3(0, -1, 0.2), suelta))
				k.close_hand(e, 0.42 * (1.0 - plana))
		"valla":      # apoya la izquierda y pasa las piernas juntas por la derecha
			var w := smoothstep(0.0, 0.26, u) * (1.0 - smoothstep(0.66, 1.0, u))
			var c0 := PoseMove._curva([[0.0, -0.10], [0.16, 0.0], [0.5, 0.0], [0.86, -0.16], [1.0, -0.06]], u).x
			k.move_root(Vector3(-0.10 * w, c0, 0))
			k.turn("Pelvis", Vector3(0.30 * w, -0.25 * w, 0.55 * w))
			k.turn("Spine1", Vector3(0.25 * w, 0.20 * w, -0.35 * w))
			k.turn("Neck", Vector3(-0.35 * w, 0.05 * w, -0.15 * w))
			var c := k.at("Pelvis")
			var f := lerpf(-0.28, 0.42, smoothstep(0.15, 0.75, u))
			var l := k.at("L Foot")
			var r := k.at("R Foot")
			_pie(k, "R", Vector3(-0.10, r.y, 0.22 * smoothstep(0.7, 0.9, u)).lerp(c + Vector3(-0.52, -0.14, f + 0.06), w), 0.6 * w)
			_pie(k, "L", Vector3(0.10, l.y, -0.24 * smoothstep(0.7, 0.9, u)).lerp(c + Vector3(-0.42, -0.26, f - 0.08), w), 0.6 * w)
			k.reach("L", false, k.at("L Hand").lerp(c + Vector3(0.24, -0.22, 0.02), w), Vector3(0.8, 0.1, -0.6))
			k.reach("R", false, k.at("R Hand").lerp(k.at("Spine2") + Vector3(-0.50, 0.02, 0.12), w), Vector3(-0.7, -0.4, -0.5))

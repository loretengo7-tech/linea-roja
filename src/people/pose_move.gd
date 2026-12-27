class_name PoseMove
extends RefCounted
## Movimiento con aire de aventura animé, hecho desde cero sobre las capturas propias: carrera inclinada, saltos con impulso,
## caida, aterrizajes, derrape al frenar, media vuelta y rodada. Se hornean una vez (Human.warm) con PoseBaker.
## Espacio del modelo: +Z al frente, +X a la izquierda, Y arriba.

## nombre -> [base, segundos (0 = los de la base), cuadros, en bucle]
const P := {
	"a_run": ["run", 0.0, 20, true], "a_sprint": ["sprint", 0.0, 20, true],
	"jump_up": ["idle", 0.62, 20, false], "jump_run": ["idle", 0.62, 20, false], "jump_run_r": ["idle", 0.62, 20, false], "fall": ["idle", 0.9, 10, true],
	"land": ["idle", 0.46, 14, false], "land_hard": ["idle", 0.95, 14, false], "roll": ["idle", 0.70, 18, false],
	"skid": ["idle", 0.46, 12, false], "skid_fast": ["idle", 0.62, 14, false], "pivot": ["run", 0.34, 9, false],
	"pisoton": ["idle", 0.56, 18, false],
}
const ONCE := ["jump_up", "jump_run", "jump_run_r", "land", "land_run", "land_hard", "roll", "skid", "skid_fast", "pivot", "fall", "pisoton"]


## El salto entero, cuadro a cuadro: [momento, x, y, z]. Dura lo que dura el vuelo, asi las piernas llegan al piso cuando llega el cuerpo.
## Pies respecto de la cadera, manos respecto del pecho (x hacia afuera). `a` es la izquierda (en la zancada, la pierna de adelante).
const SALTO := {
	"cadera": [[0.0, -0.20], [0.10, -0.05], [0.18, 0.0], [1.0, 0.0]],
	"torso": [[0.0, 0.40, 0.0, -0.30], [0.16, -0.06, 0.0, -0.04], [0.48, 0.21, 0.08, -0.14], [0.8, 0.12, 0.0, 0.0], [1.0, 0.16, 0.0, -0.10]],
	"pie_a": [[0.0, 0.10, -0.66, 0.0], [0.16, 0.09, -0.89, -0.08], [0.48, 0.13, -0.43, 0.21], [0.78, 0.12, -0.76, 0.14], [1.0, 0.13, -0.84, 0.08]],
	"pie_b": [[0.0, 0.10, -0.66, -0.04], [0.16, 0.09, -0.86, -0.16], [0.54, 0.12, -0.50, -0.18], [0.78, 0.12, -0.82, -0.08], [1.0, 0.13, -0.84, -0.03]],
	"punta": [[0.0, 0.10, 0.10], [0.16, 0.95, 1.05], [0.5, 0.45, 0.85], [0.8, 0.30, 0.45], [1.0, 0.06, 0.10]],
	"mano_a": [[0.0, 0.34, -0.40, -0.26], [0.17, 0.36, -0.10, 0.26], [0.42, 0.25, 0.32, 0.34], [0.78, 0.50, 0.02, -0.04], [1.0, 0.42, -0.14, 0.02]],
	"mano_b": [[0.0, 0.34, -0.40, -0.26], [0.17, 0.38, -0.20, 0.16], [0.46, 0.32, 0.22, 0.35], [0.78, 0.50, -0.02, -0.08], [1.0, 0.42, -0.16, -0.02]],
}
const ZANCADA := {
	"cadera": [[0.0, -0.08], [0.14, 0.0], [1.0, 0.0]],
	"torso": [[0.0, 0.24, -0.10, -0.18], [0.2, 0.10, -0.24, -0.06], [0.48, 0.31, -0.26, -0.22], [1.0, 0.18, -0.06, -0.12]],
	"pie_a": [[0.0, 0.09, -0.60, 0.14], [0.2, 0.09, -0.48, 0.28], [0.46, 0.12, -0.42, 0.27], [0.8, 0.10, -0.72, 0.36], [1.0, 0.10, -0.82, 0.24]],
	"pie_b": [[0.0, 0.09, -0.80, -0.30], [0.2, 0.09, -0.74, -0.50], [0.54, 0.12, -0.45, -0.49], [0.8, 0.10, -0.55, -0.38], [1.0, 0.10, -0.60, -0.30]],
	"punta": [[0.0, 0.2, 0.8], [0.2, 0.35, 1.25], [0.52, 0.25, 1.35], [0.8, 0.0, 1.2], [1.0, -0.10, 1.1]],
	"mano_a": [[0.0, 0.30, -0.26, -0.20], [0.2, 0.36, -0.16, -0.36], [0.47, 0.29, -0.24, -0.36], [1.0, 0.32, -0.24, -0.22]],
	"mano_b": [[0.0, 0.24, -0.16, 0.20], [0.2, 0.17, 0.02, 0.30], [0.48, 0.19, 0.085, 0.37], [1.0, 0.24, -0.16, 0.20]],
}


## Curva suave (Catmull-Rom) por los puntos [momento, x, y, z].
static func _curva(p: Array, u: float) -> Vector3:
	var v := func(i: int) -> Vector3:
		var e: Array = p[clampi(i, 0, p.size() - 1)]
		return Vector3(e[1], e[2] if e.size() > 2 else 0.0, e[3] if e.size() > 3 else 0.0)
	var i := 0
	while i < p.size() - 2 and u > float(p[i + 1][0]):
		i += 1
	var t := func(j: int) -> float: return float(p[clampi(j, 0, p.size() - 1)][0])
	var t0: float = t.call(i)
	var t1: float = t.call(i + 1)
	var a: Vector3 = v.call(i)
	var b: Vector3 = v.call(i + 1)
	var ma: Vector3 = (b - v.call(i - 1)) / maxf(t1 - t.call(i - 1), 0.001) if i > 0 else Vector3.ZERO
	var mb: Vector3 = (v.call(i + 2) - a) / maxf(t.call(i + 2) - t0, 0.001) if i + 2 < p.size() else Vector3.ZERO
	return _hermite(a, b, ma * (t1 - t0), mb * (t1 - t0), clampf((u - t0) / (t1 - t0), 0.0, 1.0))


static func _hermite(a: Vector3, b: Vector3, ma: Vector3, mb: Vector3, x: float) -> Vector3:
	var x2 := x * x
	var x3 := x2 * x
	return a * (2.0 * x3 - 3.0 * x2 + 1.0) + ma * (x3 - 2.0 * x2 + x) + b * (3.0 * x2 - 2.0 * x3) + mb * (x3 - x2)


static func has(n: String) -> bool: return P.has(n)


static func bake(lib: AnimationLibrary, skel: Skeleton3D, n: String, girl: bool) -> void:
	var s: Array = P[n]
	var ln: float = s[1] if s[1] > 0.0 else lib.get_animation(s[0]).length
	PoseBaker.new(skel).bake(lib, s[0], n, ln, s[2], s[3], func(k: PoseBaker, u: float) -> void: _pose(k, n, u, girl))


const EL := Vector3(0.7, -0.5, -0.55)
const ER := Vector3(-0.7, -0.5, -0.55)


## Mezcla la mano desde donde la dejo la base hasta `p` (respecto del pecho; x hacia afuera).
static func _hand(k: PoseBaker, side: String, p: Vector3, w: float) -> void:
	var m := 1.0 if side == "L" else -1.0
	k.reach(side, false, k.at(side + " Hand").lerp(k.at("Spine2") + Vector3(p.x * m, p.y, p.z), w), EL if side == "L" else ER)


## Idem el pie, respecto de la cadera.
static func _foot(k: PoseBaker, side: String, p: Vector3, w: float, open_ := 0.12) -> void:
	var m := 1.0 if side == "L" else -1.0
	k.reach(side, true, k.at(side + " Foot").lerp(k.at("Pelvis") + Vector3(p.x * m, p.y, p.z), w), Vector3(open_ * m, 0.1, 1))


## Baja la cadera con los pies apoyados en `l` y `r` (x hacia afuera, z adelante) a la altura de la base.
static func _plant(k: PoseBaker, d: Vector3, l: Vector2, r: Vector2, w: float, open_ := 0.2) -> void:
	var fl := k.at("L Foot")
	var fr := k.at("R Foot")
	var ql := k.spin("L Foot")
	var qr := k.spin("R Foot")
	k.move_root(d * w)
	k.reach("L", true, fl.lerp(Vector3(l.x, fl.y, l.y), w), Vector3(open_, 0.05, 1))
	k.reach("R", true, fr.lerp(Vector3(-r.x, fr.y, r.y), w), Vector3(-open_, 0.05, 1))
	k.set_spin("L Foot", ql)
	k.set_spin("R Foot", qr)


static func _pose(k: PoseBaker, n: String, u: float, girl: bool) -> void:
	var a := u * TAU
	match n:
		"a_run", "a_sprint":
			var fast := n == "a_sprint"
			var f := clampf((k.at("L Foot").z - k.at("R Foot").z) / (0.95 if fast else 0.7), -1.0, 1.0)      # 1 = pie izquierdo adelante
			k.turn("Spine", Vector3(0.28 if fast else 0.10, -0.10 * f, 0))
			k.turn("Spine1", Vector3(0.20 if fast else 0.07, -0.10 * f, 0))
			k.turn("Neck", Vector3(-0.38 if fast else -0.14, 0.14 * f, 0))
			for e: Array in [["L", -f], ["R", f]]:
				var g: float = e[1]
				var up := maxf(g, 0.0)
				var p := Vector3(0.21 - 0.07 * up, -0.30 + 0.20 * up, 0.04 + 0.30 * g)
				if girl:      # codos mas sueltos y manos abiertas hacia afuera
					p = Vector3(0.27 - 0.08 * up, -0.31 + 0.15 * up, 0.02 + 0.27 * g)
				if fast:      # brazada larga, manos bajas y atras
					p = Vector3(0.27 - 0.10 * up, -0.34 + 0.28 * up, -0.04 + 0.40 * g)
				_hand(k, e[0], p, 0.85)
				k.point_hand(e[0], Vector3(0.12 if e[0] == "L" else -0.12, lerpf(-0.75, 0.55, up), 0.65))
		"jump_up", "jump_run", "jump_run_r":
			var t: Dictionary = SALTO if n == "jump_up" else ZANCADA
			var ql := k.spin("L Foot")
			var qr := k.spin("R Foot")
			var inv := n == "jump_run_r"      # la misma zancada con la otra pierna adelante
			k.move_root(Vector3(0, _curva(t.cadera, u).x, 0))
			var c := _curva(t.torso, u)       # inclinacion, giro, cabeza
			var lado := -1.0 if inv else 1.0
			k.turn("Spine", Vector3(c.x * 0.6, c.y * 0.6 * lado, 0))
			k.turn("Spine1", Vector3(c.x * 0.4, c.y * 0.4 * lado, 0))
			k.turn("Neck", Vector3(c.z, -c.y * 0.8 * lado, 0))
			for e: Array in [["L", "a" if not inv else "b", ql], ["R", "b" if not inv else "a", qr]]:
				_foot(k, e[0], _curva(t["pie_" + e[1]], u), 1.0)
				k.set_spin(e[0] + " Foot", e[2])
				k.turn(e[0] + " Foot", Vector3(_curva(t.punta, u).x if e[1] == "a" else _curva(t.punta, u).y, 0, 0))
				_hand(k, e[0], _curva(t["mano_" + e[1]], u), 1.0)
				var br := (k.at(e[0] + " Hand") - k.at(e[0] + " Forearm")).normalized()
				k.point_hand(e[0], br + Vector3(0, -0.35, 0))      # la muneca sigue al antebrazo, apenas caida
		"pisoton":      # levanta la rodilla y baja el pie con todo el peso sobre el que esta en el piso
			var w := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.70, 1.0, u))
			var ql := k.spin("L Foot")
			var qr := k.spin("R Foot")
			var fl := k.at("L Foot")
			var alto := _curva([[0.0, 0.0], [0.28, 1.0], [0.48, 0.0], [0.62, 0.0], [1.0, 0.0]], u).x
			k.move_root(Vector3(0.05, -0.05 - 0.11 * smoothstep(0.32, 0.48, u) * (1.0 - smoothstep(0.62, 1.0, u)), 0.07) * w)
			k.reach("L", true, fl.lerp(Vector3(0.13, fl.y, -0.10), w), Vector3(0.2, 0.05, 1))
			k.set_spin("L Foot", ql)
			k.reach("R", true, k.at("R Foot").lerp(Vector3(-0.08, fl.y + 0.16 + 0.42 * maxf(alto, 0.0), 0.42), w), Vector3(-0.15, 0.25, 1))
			k.set_spin("R Foot", qr)
			k.turn("R Foot", Vector3(0.35 * maxf(alto, 0.0) * w, 0, 0))
			k.turn("Spine", Vector3((0.10 + 0.22 * (1.0 - alto)) * w, 0.10 * w, 0))
			k.turn("Spine1", Vector3(0.12 * w, 0, 0))
			k.turn("Neck", Vector3(0.22 * w, 0, 0))
			_hand(k, "L", Vector3(0.40, -0.10 + 0.10 * alto, 0.10), w)
			_hand(k, "R", Vector3(0.40, -0.16 + 0.10 * alto, -0.16), w)
		"fall":
			k.turn("Spine", Vector3(0.10, 0, 0.03 * sin(a)))
			k.turn("Neck", Vector3(0.06, 0, 0))
			_foot(k, "L", Vector3(0.13, -0.79 + 0.03 * sin(a), 0.10), 1.0, 0.2)
			_foot(k, "R", Vector3(0.13, -0.76 - 0.03 * sin(a), -0.12), 1.0, 0.2)
			_hand(k, "L", Vector3(0.50, 0.12 + 0.05 * sin(a), 0.02 + 0.03 * cos(a)), 1.0)
			_hand(k, "R", Vector3(0.50, 0.08 - 0.05 * sin(a), -0.02 - 0.03 * cos(a)), 1.0)
		"land":      # sigue desde el ultimo cuadro del salto: las rodillas ceden y el cuerpo vuelve solo
			var fl := k.at("L Foot")
			var fr := k.at("R Foot")
			var ql := k.spin("L Foot")
			var qr := k.spin("R Foot")
			var w := 1.0 - smoothstep(0.45, 1.0, u)
			k.move_root(Vector3(0, _curva([[0.0, -0.05], [0.23, -0.22], [0.62, -0.06], [1.0, 0.0]], u).x, 0))
			k.reach("L", true, fl.lerp(Vector3(0.13, fl.y, 0.08), w), Vector3(0.2, 0.05, 1))
			k.reach("R", true, fr.lerp(Vector3(-0.13, fr.y, -0.03), w), Vector3(-0.2, 0.05, 1))
			k.set_spin("L Foot", ql)
			k.set_spin("R Foot", qr)
			var c := _curva([[0.0, 0.16, -0.10], [0.28, 0.34, -0.24], [0.65, 0.10, -0.06], [1.0, 0.0, 0.0]], u)
			k.turn("Spine", Vector3(c.x * 0.6, 0, 0))
			k.turn("Spine1", Vector3(c.x * 0.4, 0, 0))
			k.turn("Neck", Vector3(c.y, 0, 0))
			var h := _curva([[0.0, 0.42, -0.06, 0.06], [0.28, 0.36, -0.34, -0.02], [1.0, 0.30, -0.42, 0.02]], u)
			_hand(k, "L", h, w)
			_hand(k, "R", h, w)
		"land_hard":      # tres apoyos: rodilla, pie y mano; despues se incorpora
			var w := smoothstep(-0.05, 0.10, u) * (1.0 - smoothstep(0.42, 1.0, u))
			var fl := k.at("L Foot")
			var fr := k.at("R Foot")
			var ql := k.spin("L Foot")
			k.move_root(Vector3(0, -0.45, -0.02) * w)
			k.reach("L", true, fl.lerp(Vector3(0.18, fl.y, 0.32), w), Vector3(0.3, 0.9 * w, 1))
			k.reach("R", true, fr.lerp(Vector3(-0.14, fr.y + 0.05, -0.46), w), Vector3(-0.15, -0.5 * w, 1))
			k.set_spin("L Foot", ql)
			k.turn("Spine", Vector3(0.50 * w, -0.10 * w, 0))
			k.turn("Spine1", Vector3(0.22 * w, 0, 0))
			k.turn("Neck", Vector3(-0.42 * w, 0, 0))
			var hand := k.at("R Hand")
			k.reach("R", false, hand.lerp(Vector3(-0.20, 0.06, 0.42), w), Vector3(-0.9, 0.1, -0.2))
			k.point_hand("R", Vector3(-0.2, lerpf(-0.9, -0.15, w), lerpf(0.1, 1.0, w)))
			_hand(k, "L", Vector3(0.48, 0.05, -0.34), w)
			k.clear_floor(0.0)
		"roll":
			var w := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.72, 1.0, u))      # ovillado
			var t := smoothstep(0.04, 0.86, u)
			var rest := k.at("Pelvis")
			k.turn("Spine", Vector3(0.50 * w, 0, 0))
			k.turn("Spine1", Vector3(0.45 * w, 0, 0))
			k.turn("Neck", Vector3(0.50 * w, 0, 0))
			_foot(k, "L", Vector3(0.10, -0.34, 0.20), w, 0.3)
			_foot(k, "R", Vector3(0.10, -0.38, 0.14), w, 0.3)
			_hand(k, "L", Vector3(0.20, -0.26, 0.30), w)
			_hand(k, "R", Vector3(0.20, -0.22, 0.32), w)
			k.root_to(Vector3(rest.x, lerpf(rest.y, 0.42 - 0.11 * cos(TAU * t) + 0.13 * sin(TAU * t), w), rest.z))
			k.turn("Pelvis", Vector3(PI * t, 0, 0))
			k.turn("Pelvis", Vector3(PI * t, 0, 0))
			k.clear_floor(0.03 * w)
		"skid", "skid_fast":
			var fast := n == "skid_fast"
			var w := smoothstep(-0.08, 0.16, u) * (1.0 - smoothstep(0.46, 1.0, u))
			_plant(k, Vector3(0, -0.34, -0.16) if fast else Vector3(0, -0.17, -0.10), Vector2(0.12, 0.52 if fast else 0.36), Vector2(0.16, -0.30 if fast else -0.18), w, 0.3)
			k.turn("Spine", Vector3((0.10 if fast else -0.12) * w, (-0.50 if fast else -0.22) * w, 0))
			k.turn("Spine1", Vector3(0.06 * w, 0, 0))
			k.turn("Neck", Vector3(0, (0.42 if fast else 0.18) * w, 0))
			_hand(k, "L", Vector3(0.44, 0.02, 0.30) if fast else Vector3(0.40, -0.18, 0.22), w)
			_hand(k, "R", Vector3(0.40, -0.40, -0.16) if fast else Vector3(0.42, -0.14, -0.18), w)
		"pivot":
			var w := smoothstep(-0.1, 0.25, u) * (1.0 - smoothstep(0.45, 1.0, u))
			_plant(k, Vector3(0, -0.20, 0), Vector2(0.14, 0.22), Vector2(0.18, -0.26), w, 0.3)
			k.turn("Spine", Vector3(0.22 * w, 0.30 * w, 0))
			k.turn("Neck", Vector3(-0.1 * w, 0, 0))
			_hand(k, "L", Vector3(0.44, -0.10, 0.16), w)
			_hand(k, "R", Vector3(0.40, -0.24, -0.20), w)

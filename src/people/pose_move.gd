class_name PoseMove
extends RefCounted
## Movimiento con aire de aventura animé, hecho desde cero sobre las capturas propias: carrera inclinada, saltos con impulso,
## caida, aterrizajes, derrape al frenar, media vuelta y rodada. Se hornean una vez (Human.warm) con PoseBaker.
## Espacio del modelo: +Z al frente, +X a la izquierda, Y arriba.

## nombre -> [base, segundos (0 = los de la base), cuadros, en bucle]
const P := {
	"a_run": ["run", 0.0, 20, true], "a_sprint": ["sprint", 0.0, 20, true],
	"jump_up": ["idle", 0.50, 12, false], "jump_run": ["idle", 0.50, 12, false], "fall": ["idle", 0.9, 10, true],
	"land": ["idle", 0.42, 10, false], "land_run": ["run", 0.30, 8, false], "land_hard": ["idle", 0.95, 14, false], "roll": ["idle", 0.70, 18, false],
	"skid": ["idle", 0.46, 12, false], "skid_fast": ["idle", 0.62, 14, false], "pivot": ["run", 0.34, 9, false],
}
const ONCE := ["jump_up", "jump_run", "land", "land_run", "land_hard", "roll", "skid", "skid_fast", "pivot", "fall"]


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
		"jump_up":
			var go := smoothstep(0.0, 0.18, u)
			var tuck := smoothstep(0.45, 1.0, u)
			k.turn("Spine", Vector3(lerpf(0.30, -0.06, go) + 0.10 * tuck, 0, 0))
			k.turn("Neck", Vector3(-0.16 * go + 0.12 * tuck, 0, 0))
			_foot(k, "L", Vector3(0.09, lerpf(-0.86, -0.60, tuck), lerpf(-0.10, 0.12, tuck)), lerpf(0.4, 1.0, go))
			_foot(k, "R", Vector3(0.09, lerpf(-0.70, -0.72, tuck), lerpf(0.06, -0.16, tuck)), lerpf(0.4, 1.0, go))
			_hand(k, "L", Vector3(0.30, -0.42, -0.22).lerp(Vector3(0.36, 0.26, 0.22), go).lerp(Vector3(0.50, 0.16, 0.04), tuck), 1.0)
			_hand(k, "R", Vector3(0.30, -0.42, -0.22).lerp(Vector3(0.36, 0.22, 0.24), go).lerp(Vector3(0.50, 0.10, -0.04), tuck), 1.0)
		"jump_run":
			var go := smoothstep(0.0, 0.25, u)
			var tuck := smoothstep(0.55, 1.0, u)
			k.turn("Spine", Vector3(0.16, 0.22 * go * (1.0 - tuck), 0))
			k.turn("Neck", Vector3(-0.14, -0.18 * go * (1.0 - tuck), 0))
			_foot(k, "L", Vector3(0.09, -0.50, 0.36).lerp(Vector3(0.10, -0.62, 0.16), tuck), lerpf(0.5, 1.0, go))
			_foot(k, "R", Vector3(0.09, -0.62, -0.50).lerp(Vector3(0.10, -0.70, -0.24), tuck), lerpf(0.5, 1.0, go))
			_hand(k, "R", Vector3(0.20, 0.12, 0.42).lerp(Vector3(0.46, 0.10, 0.08), tuck), lerpf(0.4, 1.0, go))
			_hand(k, "L", Vector3(0.36, -0.14, -0.36).lerp(Vector3(0.50, 0.14, -0.06), tuck), lerpf(0.4, 1.0, go))
		"fall":
			k.turn("Spine", Vector3(0.12, 0, 0.03 * sin(a)))
			k.turn("Neck", Vector3(0.16, 0, 0))
			_foot(k, "L", Vector3(0.12, -0.60 + 0.03 * sin(a), 0.16), 1.0, 0.25)
			_foot(k, "R", Vector3(0.12, -0.70 - 0.03 * sin(a), -0.20), 1.0, 0.25)
			_hand(k, "L", Vector3(0.50, 0.20 + 0.05 * sin(a), -0.02 + 0.03 * cos(a)), 1.0)
			_hand(k, "R", Vector3(0.52, 0.12 - 0.05 * sin(a), 0.04 - 0.03 * cos(a)), 1.0)
		"land":
			var w := smoothstep(-0.12, 0.20, u) * (1.0 - smoothstep(0.24, 1.0, u))
			_plant(k, Vector3(0, -0.34, -0.06), Vector2(0.15, 0.10), Vector2(0.15, -0.08), w, 0.35)
			k.turn("Spine", Vector3(0.40 * w, 0, 0))
			k.turn("Neck", Vector3(-0.26 * w, 0, 0))
			_hand(k, "L", Vector3(0.46, -0.24, 0.02), w)
			_hand(k, "R", Vector3(0.44, -0.30, 0.10), w)
		"land_run":
			var w := 1.0 - smoothstep(0.1, 1.0, u)
			var l := k.at("L Foot")
			var r := k.at("R Foot")
			k.move_root(Vector3(0, -0.15 * w, 0))
			var ql := k.spin("L Foot")
			var qr := k.spin("R Foot")
			k.reach("L", true, l, Vector3(0.1, 0, 1))
			k.reach("R", true, r, Vector3(-0.1, 0, 1))
			k.set_spin("L Foot", ql)
			k.set_spin("R Foot", qr)
			k.turn("Spine", Vector3(0.26 * w + 0.12, 0, 0))
			k.turn("Neck", Vector3(-0.2 * w - 0.1, 0, 0))
			_hand(k, "L", Vector3(0.42, -0.16, -0.10), w * 0.8)
			_hand(k, "R", Vector3(0.42, -0.10, 0.10), w * 0.8)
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

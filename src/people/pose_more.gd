class_name PoseMore
extends RefCounted
## Acciones de la vida diaria hechas a mano sobre la captura: gimnasia, instrumentos, cocina, higiene, juegos, bailes de a dos, bebes...
## Se hornean la primera vez que alguien las usa (ver Human.play), asi no pesan al arrancar.

const TAU2 := TAU * 2.0
## nombre -> [base, segundos, cuadros, bucle]
const P := {
	"squat": ["idle", 2.4, 14, true], "curl": ["idle", 2.2, 14, true], "bench_lift": ["idle", 2.4, 12, true], "cycle": ["sit_table", 0.9, 12, true], "punch": ["idle", 0.9, 14, true], "yoga": ["idle", 9.0, 24, true], "pushup": ["idle", 1.7, 12, true], "situp": ["idle", 2.2, 14, true], "jacks": ["idle", 1.0, 12, true],
	"guitar": ["sit", 1.2, 12, true], "guitar_up": ["idle", 1.2, 12, true], "drums": ["sit", 0.8, 12, true], "piano": ["sit_table", 1.6, 14, true], "sing": ["idle", 3.0, 14, true], "dj": ["idle", 1.0, 12, true], "paint": ["idle", 2.4, 14, true], "scope": ["idle", 4.0, 10, true],
	"darts": ["idle", 1.4, 14, false], "paddle": ["idle", 1.3, 14, true], "foos": ["idle", 1.0, 12, true], "cue": ["idle", 1.8, 14, true], "arcade": ["idle", 1.1, 12, true], "gamepad": ["sit", 1.4, 12, true], "gamepad_up": ["idle", 1.4, 12, true], "type": ["sit_table", 1.0, 12, true], "scroll": ["sit_table", 2.6, 12, true], "scroll_up": ["idle", 2.6, 12, true],
	"wash": ["idle", 1.0, 12, true], "brush": ["idle", 0.7, 10, true], "scrub": ["idle", 1.6, 16, true], "bathe": ["idle", 4.0, 12, true], "comb": ["idle", 1.8, 12, true], "dress": ["idle", 2.2, 14, true], "wipe": ["idle", 1.3, 12, true], "sweep": ["idle", 1.6, 12, true], "fold": ["idle", 1.8, 12, true], "load": ["crouch", 1.8, 12, true],
	"chop": ["idle", 0.6, 10, true], "stir": ["idle", 1.1, 12, true], "pour": ["idle", 2.2, 12, false], "open": ["idle", 1.6, 12, false], "water": ["idle", 2.6, 12, true], "grill": ["idle", 2.0, 12, true], "sip_sit": ["sit_table", 2.6, 14, true], "eat_sit": ["sit_table", 2.4, 14, true], "cheers": ["idle", 1.8, 14, false],
	"read": ["idle", 4.0, 12, true], "read_sit": ["sit", 4.0, 12, true], "watch": ["sit_relax", 4.0, 10, true], "floor": ["idle", 4.0, 10, true], "warm": ["idle", 3.0, 12, true], "lounge": ["idle", 5.0, 10, true], "sway": ["idle", 3.4, 12, true], "swing": ["sit", 2.6, 14, true], "bounce": ["idle", 1.0, 14, true], "slide": ["sit", 1.6, 8, true],
	"offer": ["idle", 1.6, 14, false], "take": ["idle", 1.2, 12, false], "bag": ["idle", 3.0, 8, true], "bag_walk": ["walk", 0.0, 14, true], "fish": ["idle", 3.0, 14, true], "dig": ["idle", 1.5, 12, true], "plant": ["crouch", 1.8, 12, true], "hammer": ["idle", 0.8, 12, true], "spray": ["idle", 1.6, 12, true], "camera": ["idle", 3.0, 8, true], "write": ["idle", 1.4, 12, true],
	"cradle": ["idle", 3.0, 12, true], "cradle_walk": ["walk", 0.0, 14, true], "bottle": ["idle", 3.0, 12, true], "tickle": ["crouch", 0.9, 12, true], "kneel": ["crouch", 2.0, 8, true], "reach_up": ["idle", 1.2, 10, true],
	"kiss": ["idle", 2.2, 14, false], "slow_a": ["idle", 3.2, 16, true], "slow_b": ["idle", 3.2, 16, true], "heart": ["idle", 2.6, 14, false], "bow": ["idle", 2.2, 14, false], "salute": ["idle", 1.8, 12, false], "vsign": ["idle", 2.4, 12, false], "point": ["idle", 1.6, 12, false], "shy": ["idle", 2.8, 12, true], "cry": ["idle", 1.8, 12, true], "victory": ["idle", 1.6, 14, true], "pray": ["idle", 3.0, 10, true],
	"step_dance": ["idle", 1.9, 20, true], "wave_dance": ["idle", 2.0, 20, true], "robot": ["idle", 3.2, 24, true], "spin": ["idle", 2.4, 24, true], "clap_dance": ["idle", 1.9, 20, true],
}


static func has(n: String) -> bool: return P.has(n)


static func bake(lib: AnimationLibrary, skel: Skeleton3D, n: String) -> void:
	var s: Array = P[n]
	var ln: float = s[1] if s[1] > 0.0 else lib.get_animation(s[0]).length
	PoseBaker.new(skel).bake(lib, s[0], n, ln, s[2], s[3], func(k: PoseBaker, u: float) -> void: _pose(k, n, u))


## Envolvente: sube, se mantiene y baja.
static func _env(u: float, a := 0.25, b := 0.75) -> float: return smoothstep(0.0, a, u) * (1.0 - smoothstep(b, 1.0, u))


## Dos manos respecto del pecho: x hacia afuera, y arriba, z adelante.
static func _hands(k: PoseBaker, l: Vector3, r: Vector3, dl := Vector3.ZERO, dr := Vector3.ZERO) -> void:
	var c := k.at("Spine2")
	k.reach("L", false, c + l, Vector3(0.7, -0.6, -0.4))
	k.reach("R", false, c + Vector3(-r.x, r.y, r.z), Vector3(-0.7, -0.6, -0.4))
	if dl != Vector3.ZERO:
		k.point_hand("L", dl)
		k.point_hand("R", Vector3(-(dl if dr == Vector3.ZERO else dr).x, (dl if dr == Vector3.ZERO else dr).y, (dl if dr == Vector3.ZERO else dr).z))


static func _right(k: PoseBaker, p: Vector3, d := Vector3.ZERO, pole := Vector3(-0.7, -0.6, -0.4)) -> void:
	k.reach("R", false, k.at("Spine2") + p, pole)
	if d != Vector3.ZERO:
		k.point_hand("R", d)


static func _left(k: PoseBaker, p: Vector3, d := Vector3.ZERO, pole := Vector3(0.7, -0.6, -0.4)) -> void:
	k.reach("L", false, k.at("Spine2") + p, pole)
	if d != Vector3.ZERO:
		k.point_hand("L", d)


## Baja la cadera sin despegar los pies.
static func _dip(k: PoseBaker, d: Vector3, open_ := 0.25) -> void:
	var l := k.at("L Foot")
	var r := k.at("R Foot")
	k.move_root(d)
	k.reach("L", true, l, Vector3(open_, 0, 1))
	k.reach("R", true, r, Vector3(-open_, 0, 1))


## Boca arriba (cabeza hacia -Z).
static func _lie(k: PoseBaker, y: float) -> void:
	k.root_to(Vector3(0, y, 0.05))
	k.turn("Pelvis", Vector3(-PI * 0.5, 0, 0))


static func _pose(k: PoseBaker, n: String, u: float) -> void:
	var a := u * TAU
	var s := sin(a)
	var c := cos(a)
	var w := 0.5 - 0.5 * c
	match n:
		# ------------------------------------------------ gimnasio
		"squat":
			_dip(k, Vector3(0, -0.40 * w, -0.16 * w), 0.45)
			k.turn("Spine1", Vector3(0.42 * w, 0, 0))
			k.turn("Neck", Vector3(-0.3 * w, 0, 0))
			var h := k.at("Neck")
			k.reach("L", false, h + Vector3(0.34, -0.03, -0.02), Vector3(0.4, -1, -0.2))
			k.reach("R", false, h + Vector3(-0.34, -0.03, -0.02), Vector3(-0.4, -1, -0.2))
			k.point_hand("L", Vector3(0.1, 0.8, 0.3))
			k.point_hand("R", Vector3(-0.1, 0.8, 0.3))
		"curl":
			var l := 0.5 - 0.5 * cos(a + PI)
			_hands(k, Vector3(0.24, lerpf(-0.46, 0.04, l), lerpf(0.10, 0.24, l)), Vector3(0.24, lerpf(-0.46, 0.04, w), lerpf(0.10, 0.24, w)), Vector3(0, lerpf(-0.9, 0.9, l), 0.35), Vector3(0, lerpf(-0.9, 0.9, w), 0.35))
		"bench_lift":
			_lie(k, 0.52)
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				var p := k.at(e[0] + " UpperArm")
				k.reach(e[0], false, p + Vector3(e[1] * 0.16, lerpf(0.10, 0.50, w), 0.02), Vector3(e[1], -0.5, 0.1))
				k.point_hand(e[0], Vector3(-e[1] * 0.2, 0.8, -0.5))
				k.reach(e[0], true, Vector3(e[1] * 0.24, 0.09, 0.78), Vector3(e[1] * 0.3, 1, 0.3))
		"cycle":
			k.move_root(Vector3(0, 0.42, 0))
			k.turn("Spine1", Vector3(0.32, 0, 0.04 * s))
			var p := k.at("Pelvis")
			for e: Array in [["L", 1.0, 0.0], ["R", -1.0, PI]]:
				k.reach(e[0], true, p + Vector3(e[1] * 0.12, -0.64 + 0.15 * sin(a + e[2]), 0.20 + 0.15 * cos(a + e[2])), Vector3(e[1] * 0.1, 0.4, 1))
			_hands(k, Vector3(0.19, -0.20, 0.46), Vector3(0.19, -0.20, 0.46), Vector3(-0.2, 0.0, 1))
		"punch":
			var r := pow(maxf(0.0, s), 2.0)
			var l := pow(maxf(0.0, -s), 2.0)
			_dip(k, Vector3(0, -0.07, 0))
			k.turn("Spine1", Vector3(0.12, 0.35 * (r - l), 0))
			_hands(k, Vector3(lerpf(0.13, 0.03, l), lerpf(0.16, 0.10, l), lerpf(0.24, 0.58, l)), Vector3(lerpf(0.13, 0.03, r), lerpf(0.16, 0.10, r), lerpf(0.24, 0.58, r)), Vector3(-0.1, 0.5 * (1.0 - l), 1), Vector3(-0.1, 0.5 * (1.0 - r), 1))
		"yoga":
			var t := smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.8, 0.95, u))
			k.reach("R", true, k.at("R Foot").lerp(k.at("L Calf") + Vector3(-0.07, 0.02, 0.02), t), Vector3(-1, 0.1, lerpf(1.0, 0.25, t)))
			var h := k.at("Head")
			k.reach("L", false, k.at("L Hand").lerp(h + Vector3(0.03, 0.40, 0.04), t), Vector3(1, 0, -0.1))
			k.reach("R", false, k.at("R Hand").lerp(h + Vector3(-0.03, 0.40, 0.04), t), Vector3(-1, 0, -0.1))
			k.point_hand("L", Vector3(0, lerpf(-1, 1, t), 0.05))
			k.point_hand("R", Vector3(0, lerpf(-1, 1, t), 0.05))
		"pushup":
			k.root_to(Vector3(0, lerpf(0.44, 0.24, w), 0.0))
			k.turn("Pelvis", Vector3(PI * 0.5 - lerpf(0.24, 0.09, w), 0, 0))
			k.turn("Neck", Vector3(-0.25, 0, 0))
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], false, Vector3(e[1] * 0.27, 0.07, 0.42), Vector3(e[1], 0.5, -0.6))
				k.point_hand(e[0], Vector3(0, -0.15, 1))
				k.reach(e[0], true, Vector3(e[1] * 0.09, 0.12, -0.86), Vector3(0, -1, 0.2))
		"situp":
			_lie(k, 0.13)
			k.turn("Spine1", Vector3(0.75 * w, 0, 0))
			k.turn("Spine2", Vector3(0.35 * w, 0, 0))
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], true, Vector3(e[1] * 0.12, 0.09, 0.50), Vector3(0, 1, 0.3))
				k.reach(e[0], false, k.at("Head") + Vector3(e[1] * 0.13, 0.02, -0.02), Vector3(e[1], 0.1, -0.1))
		"jacks":
			var hop := absf(s) * 0.10
			k.move_root(Vector3(0, hop, 0))
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				var f := k.at(e[0] + " Foot")
				k.reach(e[0], true, Vector3(e[1] * lerpf(0.09, 0.34, w), f.y, f.z), Vector3(e[1] * 0.2, 0, 1))
				k.reach(e[0], false, k.at("Spine2") + Vector3(e[1] * lerpf(0.34, 0.16, w) + e[1] * 0.24 * s * s, lerpf(-0.42, 0.72, w), 0.04), Vector3(e[1], 0, -0.3))
		# ------------------------------------------------ musica y arte
		"guitar", "guitar_up":
			_left(k, Vector3(0.42, 0.02 + 0.05 * sin(a * 0.5) * 0.0, 0.26), Vector3(-0.2, 0.7, 0.3))
			_right(k, Vector3(-0.02, -0.30 + 0.06 * sin(a * 2.0), 0.24), Vector3(0.7, -0.4, 0.1), Vector3(-1, 0.1, -0.2))
			k.turn("Neck", Vector3(0.22, 0.22, 0.05 * s))
		"drums":
			_hands(k, Vector3(0.12 + 0.05 * s, -0.16 + 0.12 * maxf(0.0, sin(a * 2.0)), 0.40), Vector3(0.14, -0.16 + 0.12 * maxf(0.0, -sin(a * 2.0)), 0.40), Vector3(-0.2, 0.1, 1))
			k.turn("Neck", Vector3(0.12 + 0.10 * absf(s), 0, 0))
		"piano":
			_hands(k, Vector3(0.16 + 0.07 * s, -0.30 + 0.015 * sin(a * 4.0), 0.40), Vector3(0.14 - 0.08 * sin(a + 1.0), -0.30 + 0.015 * cos(a * 5.0), 0.40), Vector3(0, -0.15, 1))
			k.turn("Spine1", Vector3(0.06, 0, 0.04 * s))
			k.turn("Neck", Vector3(0.22, 0, 0))
		"sing":
			_right(k, Vector3(-0.04, 0.17, 0.16), Vector3(0.4, 0.8, 0.2))
			_left(k, Vector3(0.34 + 0.12 * s, -0.10 + 0.14 * w, 0.26 + 0.06 * c), Vector3(0.5, 0.2, 0.7))
			k.turn("Spine1", Vector3(0, 0, 0.05 * s))
			k.turn("Neck", Vector3(-0.12 * w, 0.1 * s, 0))
		"dj":
			_hands(k, Vector3(0.24, -0.24, 0.40 + 0.03 * s), Vector3(0.22, -0.24, 0.38 + 0.05 * sin(a * 2.0)), Vector3(0, -0.25, 1))
			_dip(k, Vector3(0, -0.035 * absf(s), 0))
			k.turn("Neck", Vector3(0.18 + 0.16 * absf(s), 0, 0))
		"paint":
			_right(k, Vector3(-0.10 + 0.09 * s, 0.05 + 0.10 * sin(a * 2.0), 0.46), Vector3(0.2, 0.3, 1))
			_left(k, Vector3(0.20, -0.20, 0.24), Vector3(-0.6, 0.1, 0.6))
			k.turn("Neck", Vector3(0.05, 0.10 * s, 0.05))
		"scope":
			k.turn("Spine1", Vector3(0.34, 0, 0))
			k.turn("Neck", Vector3(-0.10 + 0.02 * s, 0, 0))
			_hands(k, Vector3(0.09, 0.05, 0.36), Vector3(0.11, 0.05, 0.36), Vector3(-0.3, 0.3, 0.9))
		# ------------------------------------------------ juegos
		"darts":
			var t := smoothstep(0.42, 0.56, u)
			var e := _env(u, 0.22, 0.8)
			var tgt := Vector3(-0.14, 0.22, 0.12).lerp(Vector3(-0.08, 0.20, 0.56), t)
			_right(k, (k.at("R Hand") - k.at("Spine2")).lerp(tgt, e), Vector3(0.1, 1.0 - t, 0.3 + t))
			k.turn("Spine1", Vector3(0.10 * t * e, 0, 0))
		"paddle":
			_dip(k, Vector3(0.05 * s, -0.08, 0), 0.4)
			k.turn("Spine1", Vector3(0.22, 0.42 * s, 0))
			_right(k, Vector3(-0.30 - 0.14 * s, -0.16 + 0.08 * c, 0.38), Vector3(-0.2, 0.4, 0.9))
			_left(k, Vector3(0.26, -0.18, 0.22), Vector3(-0.2, 0, 1))
		"foos":
			_dip(k, Vector3(0, -0.05, 0))
			k.turn("Spine1", Vector3(0.20, 0, 0))
			_hands(k, Vector3(0.24, -0.36, 0.34 + 0.08 * s), Vector3(0.22, -0.36, 0.34 - 0.08 * sin(a * 2.0)), Vector3(0, -0.3, 1))
			k.turn("Neck", Vector3(0.25, 0.1 * s, 0))
		"cue":
			var t := pow(w, 2.0)
			k.turn("Spine1", Vector3(0.72, 0, 0))
			k.turn("Neck", Vector3(-0.55, 0, 0))
			_left(k, Vector3(0.05, -0.16, 0.56), Vector3(0, -0.4, 1))
			_right(k, Vector3(-0.24, -0.10, 0.04 + 0.18 * t), Vector3(0.1, -0.6, 0.6), Vector3(-0.5, 0.7, -0.6))
		"arcade":
			_hands(k, Vector3(0.13 + 0.03 * s, -0.24, 0.36 + 0.02 * c), Vector3(0.13, -0.24 + 0.02 * sin(a * 4.0), 0.36), Vector3(0, -0.2, 1))
			k.turn("Spine1", Vector3(0.10, 0.04 * s, 0))
			k.turn("Neck", Vector3(0.12, 0, 0))
		"gamepad", "gamepad_up":
			_hands(k, Vector3(0.075, -0.26 + 0.008 * s, 0.28), Vector3(0.075, -0.26 + 0.008 * c, 0.28), Vector3(-0.35, 0.3, 0.9))
			k.turn("Spine1", Vector3(0.10, 0, 0.04 * s))
		"type":
			_hands(k, Vector3(0.10 + 0.02 * s, -0.27 + 0.012 * sin(a * 3.0), 0.40), Vector3(0.10, -0.27 + 0.012 * cos(a * 4.0), 0.40), Vector3(-0.1, -0.12, 1))
			k.turn("Neck", Vector3(0.04, 0.05 * s, 0))
		"scroll", "scroll_up":
			_left(k, Vector3(0.12, -0.27, 0.38), Vector3(-0.1, -0.12, 1))
			_right(k, Vector3(-0.26 + 0.03 * s, -0.27, 0.40 + 0.03 * c), Vector3(0, -0.12, 1))
		# ------------------------------------------------ higiene y casa
		"wash":
			k.turn("Spine1", Vector3(0.20, 0, 0))
			_hands(k, Vector3(0.045 + 0.02 * s, -0.24 + 0.02 * c, 0.40), Vector3(0.045 - 0.02 * s, -0.24 - 0.02 * c, 0.41), Vector3(-0.5, -0.2, 0.8))
			k.turn("Neck", Vector3(0.25, 0, 0))
		"brush":
			var h := k.at("Head")
			k.reach("R", false, h + Vector3(-0.10 + 0.025 * s, -0.02, 0.16), Vector3(-1, -0.2, 0.1))
			k.point_hand("R", Vector3(0.9, 0.2, 0.1))
			_left(k, Vector3(0.20, -0.28, 0.32), Vector3(-0.2, -0.3, 0.9))
			k.turn("Neck", Vector3(0.12, 0, 0))
		"scrub":
			var t := smoothstep(0.42, 0.56, u) - smoothstep(0.90, 1.0, u)
			var h := k.at("Head")
			var q := a * 4.0
			k.reach("L", false, (h + Vector3(0.10 + 0.03 * sin(q), 0.10, 0.02 + 0.03 * cos(q))).lerp(k.at("Spine2") + Vector3(-0.04, -0.02 + 0.05 * sin(q), 0.18), t), Vector3(1, 0.1, 0.1))
			k.reach("R", false, (h + Vector3(-0.10 + 0.03 * cos(q), 0.10, 0.02 + 0.03 * sin(q))).lerp(k.at("Spine2") + Vector3(0.10, 0.06 - 0.05 * sin(q), 0.18), t), Vector3(-1, 0.1, 0.1))
			k.turn("Neck", Vector3(0.14, 0.08 * s, 0))
		"bathe":
			k.root_to(Vector3(0, 0.18, -0.35))
			k.turn("Pelvis", Vector3(-0.85, 0, 0))
			k.turn("Neck", Vector3(-0.05, 0.12 * s, 0))
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], true, Vector3(e[1] * 0.10, 0.16, 0.42), Vector3(e[1] * 0.2, 1, 0.1))
				k.reach(e[0], false, k.at("Spine2") + Vector3(e[1] * 0.36, 0.0 + 0.01 * s, 0.22), Vector3(e[1], -0.3, -0.2))
		"comb":
			var h := k.at("Head")
			k.reach("R", false, h + Vector3(-0.14, lerpf(0.14, -0.08, w), 0.03), Vector3(-1, 0.1, 0.1))
			_left(k, Vector3(0.12, 0.02, 0.24), Vector3(-0.5, 0.7, 0.1))
			k.turn("Neck", Vector3(0, 0.12 * s, 0.10))
		"dress":
			_hands(k, Vector3(0.07 + 0.05 * w, lerpf(0.10, -0.26, w), 0.18), Vector3(0.07 + 0.05 * w, lerpf(0.10, -0.26, w), 0.18), Vector3(-0.6, -0.2, 0.5))
			k.turn("Neck", Vector3(0.32 * w, 0, 0))
		"wipe":
			k.turn("Spine1", Vector3(0.26, 0, 0))
			_right(k, Vector3(-0.10 + 0.14 * c, -0.24, 0.44 + 0.08 * s), Vector3(0, -0.3, 1))
			_left(k, Vector3(0.24, -0.26, 0.34), Vector3(-0.1, -0.4, 0.9))
			k.turn("Neck", Vector3(0.2, 0, 0))
		"sweep":
			k.turn("Spine1", Vector3(0.20, 0.24 * s, 0))
			_left(k, Vector3(0.04 + 0.12 * s, -0.02, 0.30), Vector3(-0.8, 0, 0.4))
			_right(k, Vector3(-0.10 + 0.20 * s, -0.36, 0.34), Vector3(0.8, -0.1, 0.4))
			k.turn("Neck", Vector3(0.28, 0, 0))
		"fold":
			_hands(k, Vector3(lerpf(0.26, 0.06, w), -0.20 + 0.05 * s, 0.36), Vector3(lerpf(0.26, 0.10, w), -0.20 + 0.05 * s, 0.36), Vector3(-0.3, -0.1, 0.9))
			k.turn("Neck", Vector3(0.28, 0, 0))
		"load":
			_hands(k, Vector3(0.12, -0.20, lerpf(0.26, 0.52, w)), Vector3(0.12, -0.18, lerpf(0.26, 0.52, w)), Vector3(-0.2, -0.2, 0.9))
		# ------------------------------------------------ cocina
		"chop":
			k.turn("Spine1", Vector3(0.10, 0, 0))
			_right(k, Vector3(-0.09, -0.24 + 0.07 * absf(sin(a)), 0.38), Vector3(0.25, -0.35, 0.9))
			_left(k, Vector3(0.09, -0.28, 0.37), Vector3(-0.5, -0.3, 0.8))
			k.turn("Neck", Vector3(0.32, 0, 0))
		"stir":
			_right(k, Vector3(-0.08 + 0.06 * c, -0.20, 0.40 + 0.06 * s), Vector3(0.1, -0.7, 0.6))
			_left(k, Vector3(0.20, -0.27, 0.34), Vector3(-0.3, -0.2, 0.9))
			k.turn("Neck", Vector3(0.28, 0, 0))
		"grill":
			_right(k, Vector3(-0.08 + 0.10 * s, -0.24 + 0.05 * w, 0.48), Vector3(0.1, -0.4, 0.9))
			_left(k, Vector3(0.28, -0.34, 0.12), Vector3(0.1, -0.9, 0.3))
			k.turn("Neck", Vector3(0.28, 0.05 * s, 0))
		"pour":
			var e := _env(u)
			_right(k, (k.at("R Hand") - k.at("Spine2")).lerp(Vector3(-0.06, -0.08, 0.40), e), Vector3(0.9, -0.5 * e, 0.4))
			_left(k, (k.at("L Hand") - k.at("Spine2")).lerp(Vector3(0.10, -0.24, 0.38), e), Vector3(-0.5, 0.1, 0.8))
			k.turn("Neck", Vector3(0.28 * e, 0, 0))
		"open":
			var e := _env(u)
			_left(k, (k.at("L Hand") - k.at("Spine2")).lerp(Vector3(0.26, -0.02, lerpf(0.50, 0.30, u)), e), Vector3(-0.2, 0.2, 0.9))
			_right(k, (k.at("R Hand") - k.at("Spine2")).lerp(Vector3(-0.10, -0.12, lerpf(0.30, 0.54, _env(u, 0.55, 0.7))), e), Vector3(0.2, 0, 1))
		"water":
			_right(k, Vector3(-0.12 + 0.08 * s, -0.16, 0.42), Vector3(0.2, -0.5, 0.8))
			k.turn("Spine1", Vector3(0.12, 0.06 * s, 0))
			k.turn("Neck", Vector3(0.26, 0, 0))
		"sip_sit":
			var e := _env(u, 0.3, 0.68)
			var h := k.at("Head")
			k.reach("R", false, (k.at("Spine2") + Vector3(-0.18, -0.22, 0.34)).lerp(h + Vector3(-0.05, 0.03, 0.17), e), Vector3(-0.7, -0.6, -0.4))
			k.point_hand("R", Vector3(0.7, 0.3, 0.3))
			k.turn("Neck", Vector3(-0.22 * e, 0, 0))
		"eat_sit":
			var e := _env(u, 0.3, 0.62)
			var h := k.at("Head")
			k.reach("R", false, (k.at("Spine2") + Vector3(-0.12, -0.26, 0.36)).lerp(h + Vector3(-0.04, 0.0, 0.17), e), Vector3(-0.7, -0.6, -0.4))
			k.point_hand("R", Vector3(0.6, 0.2, 0.6))
			k.turn("Neck", Vector3(0.16 * (1.0 - e), 0, 0))
		"cheers":
			var e := _env(u, 0.3, 0.7)
			_right(k, (k.at("R Hand") - k.at("Spine2")).lerp(Vector3(-0.10, 0.18, 0.50), e), Vector3(0.6, 0.5, 0.4))
		# ------------------------------------------------ descanso
		"read", "read_sit":
			_hands(k, Vector3(0.10, -0.10, 0.31), Vector3(0.10 - 0.05 * _env(u, 0.06, 0.12) * float(u < 0.12), -0.10, 0.31), Vector3(-0.35, 0.65, 0.4))
			k.turn("Neck", Vector3(0.30, 0.06 * s, 0))
		"watch":
			k.turn("Neck", Vector3(-0.04, 0.05 * s, 0))
			_left(k, Vector3(0.42, -0.10, 0.08), Vector3(0.6, -0.2, 0.5))
			_right(k, Vector3(-0.16, -0.30, 0.26), Vector3(0.3, -0.1, 0.9))
		"floor", "warm":
			k.root_to(Vector3(0, 0.13, 0))
			k.turn("Spine1", Vector3(0.12, 0, 0.02 * s))
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], true, Vector3(-e[1] * 0.16, 0.07, 0.30 + 0.06 * e[1]), Vector3(e[1], 0.35, 0.5))
			if n == "warm":
				_hands(k, Vector3(0.12, -0.12, 0.40 + 0.02 * s), Vector3(0.12, -0.12, 0.40 + 0.02 * c), Vector3(0, 0.6, 0.8))
			else:
				_hands(k, Vector3(0.30, -0.34, 0.26), Vector3(0.30, -0.34, 0.26), Vector3(-0.2, -0.3, 0.9))
		"lounge", "sway":
			_lie(k, 0.13)
			k.turn("Spine1", Vector3(0.22 + 0.02 * s, 0, 0))
			k.turn("Neck", Vector3(0.25, 0, 0))
			var h := k.at("Head")
			k.reach("L", false, h + Vector3(0.12, -0.03, -0.08), Vector3(1, 0.1, -0.2))
			k.reach("R", false, h + Vector3(-0.12, -0.03, -0.08), Vector3(-1, 0.1, -0.2))
			k.reach("R", true, k.at("L Foot") + Vector3(-0.02, 0.09, 0), Vector3(0, 1, 0.2))
		"swing":
			k.turn("Spine1", Vector3(-0.14 * s, 0, 0))
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], false, k.at("Spine2") + Vector3(e[1] * 0.27, 0.16, 0.10), Vector3(e[1], -0.8, 0))
				k.reach(e[0], true, k.at("Pelvis") + Vector3(e[1] * 0.10, -0.40 + 0.10 * s, 0.50 + 0.10 * s), Vector3(0, 0.4, 1))
		"bounce":
			var y := 0.55 * sin(u * PI)
			k.move_root(Vector3(0, y, 0))
			var p := k.at("Pelvis")
			var b := sin(u * PI)
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], true, k.at(e[0] + " Foot") + Vector3(e[1] * 0.10 * b, 0.20 * b, -0.10 * b), Vector3(e[1] * 0.2, 0, 1))
				k.reach(e[0], false, k.at("Spine2") + Vector3(e[1] * 0.42, lerpf(-0.30, 0.30, b), 0.06), Vector3(e[1], -0.4, -0.3))
			p.y += 0.0
		"slide":
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], false, k.at("Head") + Vector3(e[1] * 0.30, 0.26, 0.02), Vector3(e[1], 0.2, -0.2))
				k.reach(e[0], true, k.at("Pelvis") + Vector3(e[1] * 0.12, -0.18, 0.70), Vector3(0, 1, 0.4))
		# ------------------------------------------------ trabajo y entregas
		"offer":
			var e := _env(u, 0.3, 0.72)
			var q := k.at("Spine2")
			k.reach("L", false, k.at("L Hand").lerp(q + Vector3(0.12, -0.10, 0.50), e), Vector3(0.7, -0.6, -0.4))
			k.reach("R", false, k.at("R Hand").lerp(q + Vector3(-0.12, -0.10, 0.50), e), Vector3(-0.7, -0.6, -0.4))
			k.turn("Spine1", Vector3(0.10 * e, 0, 0))
		"take":
			var e := _env(u, 0.4, 0.6)
			_right(k, (k.at("R Hand") - k.at("Spine2")).lerp(Vector3(-0.10, -0.12, 0.54), e), Vector3(0.1, 0, 1))
		"bag", "bag_walk":
			_right(k, Vector3(-0.20, -0.22, 0.34), Vector3(0.3, 0.1, 0.9))
			_left(k, Vector3(0.18, -0.24, 0.34), Vector3(-0.4, 0.1, 0.9))
		"fish":
			var t := exp(-pow((u - 0.72) * 14.0, 2.0))
			_hands(k, Vector3(0.05, -0.16 + 0.12 * t, 0.36), Vector3(0.12, -0.26 + 0.10 * t, 0.24), Vector3(-0.5, 0.3, 0.8))
			k.turn("Spine1", Vector3(-0.16 * t, 0, 0))
		"dig":
			k.turn("Spine1", Vector3(0.36 + 0.16 * s, 0.10 * c, 0))
			_left(k, Vector3(0.10, -0.32 - 0.10 * s, 0.42), Vector3(-0.6, -0.5, 0.4))
			_right(k, Vector3(-0.16, -0.06 - 0.10 * s, 0.26), Vector3(0.6, -0.5, 0.4))
		"plant":
			_hands(k, Vector3(0.08, -0.42 + 0.05 * s, 0.42), Vector3(0.08, -0.42 - 0.05 * s, 0.42), Vector3(-0.2, -0.7, 0.6))
			k.turn("Neck", Vector3(0.24, 0, 0))
		"hammer":
			var t := pow(w, 3.0)
			_right(k, Vector3(-0.14, lerpf(-0.06, 0.26, t), lerpf(0.46, 0.24, t)), Vector3(0.1, lerpf(0.1, 1, t), lerpf(0.9, 0.2, t)))
			_left(k, Vector3(0.12, -0.08, 0.42), Vector3(-0.4, 0.2, 0.8))
		"spray":
			_right(k, Vector3(-0.12 + 0.16 * s, 0.08 + 0.10 * c, 0.50), Vector3(0.1, 0.3, 1))
			_left(k, Vector3(0.26, -0.30, 0.10), Vector3(0, -0.9, 0.3))
			k.turn("Spine1", Vector3(0, 0.12 * s, 0))
		"camera":
			var h := k.at("Head")
			k.reach("L", false, h + Vector3(0.09, -0.03, 0.22), Vector3(1, -0.7, 0))
			k.reach("R", false, h + Vector3(-0.09, -0.02, 0.21), Vector3(-1, -0.7, 0))
			k.point_hand("L", Vector3(-0.5, 0.6, 0.3))
			k.point_hand("R", Vector3(0.5, 0.6, 0.3))
		"write":
			_left(k, Vector3(0.10, -0.14, 0.30), Vector3(-0.6, 0.2, 0.6))
			_right(k, Vector3(-0.02 + 0.03 * s, -0.08 + 0.01 * sin(a * 3.0), 0.33), Vector3(0.5, -0.3, 0.7))
			k.turn("Neck", Vector3(0.32, 0, 0))
		# ------------------------------------------------ familia
		"cradle", "cradle_walk", "bottle":
			if n != "cradle_walk":
				k.turn("Spine1", Vector3(-0.05, 0.07 * s, 0.04 * s))
			_left(k, Vector3(-0.08, -0.14, 0.26), Vector3(-1, 0.1, 0.2), Vector3(0.9, -0.6, 0.1))
			if n == "bottle":
				_right(k, Vector3(0.05, 0.04, 0.30), Vector3(0.7, -0.4, -0.1))
			else:
				_right(k, Vector3(0.06, -0.20, 0.27), Vector3(1, 0.1, 0.2), Vector3(-0.9, -0.6, 0.1))
			k.turn("Neck", Vector3(0.28, 0.16, 0.08))
		"tickle":
			_hands(k, Vector3(0.10 + 0.03 * s, -0.24, 0.44), Vector3(0.10 - 0.03 * s, -0.24, 0.44), Vector3(-0.2, -0.2, 0.9))
		"kneel":
			_hands(k, Vector3(0.22, -0.12, 0.34), Vector3(0.22, -0.12, 0.34), Vector3(-0.1, 0.1, 1))
		"reach_up":
			var h := k.at("Head")
			k.reach("L", false, h + Vector3(0.14, 0.36 + 0.03 * s, 0.16), Vector3(1, 0, -0.2))
			k.reach("R", false, h + Vector3(-0.14, 0.36 - 0.03 * s, 0.16), Vector3(-1, 0, -0.2))
			k.turn("Neck", Vector3(-0.35, 0, 0))
		# ------------------------------------------------ gestos y de a dos
		"kiss":
			var e := _env(u, 0.35, 0.7)
			k.turn("Spine1", Vector3(0.16 * e, 0, 0))
			k.turn("Neck", Vector3(0.0, -0.22 * e, 0.16 * e))
			var q := k.at("Spine2")
			k.reach("L", false, k.at("L Hand").lerp(q + Vector3(0.10, 0.02, 0.32), e), Vector3(1, -0.5, -0.2))
			k.reach("R", false, k.at("R Hand").lerp(q + Vector3(-0.14, -0.14, 0.32), e), Vector3(-1, -0.5, -0.2))
		"slow_a":      # guia: manos en la cintura
			_sway(k, s)
			_hands(k, Vector3(0.15, -0.20, 0.40), Vector3(0.15, -0.20, 0.40), Vector3(-0.5, 0.05, 0.8))
			k.turn("Neck", Vector3(0.14, 0, 0.06 * s))
		"slow_b":      # manos en los hombros
			_sway(k, -s)
			_hands(k, Vector3(0.14, 0.13, 0.38), Vector3(0.14, 0.13, 0.38), Vector3(-0.3, 0.2, 0.9))
			k.turn("Neck", Vector3(-0.10, 0, -0.06 * s))
		"heart":
			var e := _env(u)
			var h := k.at("Head")
			k.reach("L", false, k.at("L Hand").lerp(h + Vector3(0.02, 0.30, 0.03), e), Vector3(1, 0.35, 0))
			k.reach("R", false, k.at("R Hand").lerp(h + Vector3(-0.02, 0.30, 0.03), e), Vector3(-1, 0.35, 0))
			k.point_hand("L", Vector3(-0.5 * e, lerpf(-1, -0.6, e), 0.1))
			k.point_hand("R", Vector3(0.5 * e, lerpf(-1, -0.6, e), 0.1))
		"bow":
			var e := _env(u, 0.3, 0.7)
			k.turn("Spine1", Vector3(0.62 * e, 0, 0))
			k.turn("Neck", Vector3(0.22 * e, 0, 0))
			var p := k.at("Pelvis")
			k.reach("L", false, p + Vector3(0.14, lerpf(-0.10, -0.24, e), lerpf(0.04, 0.16, e)), Vector3(1, 0, -0.3))
			k.reach("R", false, p + Vector3(-0.14, lerpf(-0.10, -0.24, e), lerpf(0.04, 0.16, e)), Vector3(-1, 0, -0.3))
		"salute":
			var e := _env(u)
			k.reach("R", false, k.at("R Hand").lerp(k.at("Head") + Vector3(-0.13, 0.05, 0.10), e), Vector3(-1, -0.1, 0.1))
			k.point_hand("R", Vector3(0.2 + 0.6 * e, lerpf(-1, 0.45, e), 0.1))
		"vsign":
			var e := _env(u, 0.2, 0.8)
			k.reach("R", false, k.at("R Hand").lerp(k.at("Head") + Vector3(-0.17, 0.0, 0.18), e), Vector3(-0.8, -0.7, -0.1))
			k.point_hand("R", Vector3(0.05, lerpf(-1, 1, e), 0.1))
			k.turn("Spine1", Vector3(0, 0, 0.09 * e))
			k.turn("Neck", Vector3(0, 0, 0.14 * e))
		"point":
			var e := _env(u, 0.25, 0.75)
			_right(k, (k.at("R Hand") - k.at("Spine2")).lerp(Vector3(-0.12, 0.16, 0.58), e), Vector3(0, 0.1, 1))
		"shy":
			_hands(k, Vector3(0.03 + 0.01 * s, -0.40, 0.17), Vector3(0.03, -0.40, 0.18), Vector3(-0.4, -0.8, 0.2))
			k.turn("Spine1", Vector3(0, 0.16 * s, 0))
			k.turn("Neck", Vector3(0.24, 0.18 * s, 0.08))
		"cry":
			var h := k.at("Head")
			k.turn("Spine1", Vector3(0.16 + 0.02 * sin(a * 3.0), 0, 0))
			k.turn("Neck", Vector3(0.3, 0, 0))
			h = k.at("Head")
			k.reach("L", false, h + Vector3(0.05, 0.02 + 0.01 * s, 0.13), Vector3(1, -0.6, 0))
			k.reach("R", false, h + Vector3(-0.05, 0.02 - 0.01 * s, 0.13), Vector3(-1, -0.6, 0))
		"victory":
			k.move_root(Vector3(0, 0.16 * absf(s), 0))
			for e: Array in [["L", 1.0], ["R", -1.0]]:
				k.reach(e[0], false, k.at("Head") + Vector3(e[1] * 0.28, 0.28 + 0.05 * absf(s), 0.05), Vector3(e[1], -0.2, -0.2))
				k.point_hand(e[0], Vector3(0, 1, 0.1))
		"pray":
			_hands(k, Vector3(0.015, 0.03, 0.26), Vector3(0.015, 0.03, 0.26), Vector3(-0.05, 1, 0.1))
			k.turn("Neck", Vector3(0.32, 0, 0))
		# ------------------------------------------------ bailes con pasos
		"step_dance":
			var x := 0.16 * s
			var l := k.at("L Foot")
			var r := k.at("R Foot")
			k.move_root(Vector3(x, -0.05 - 0.03 * absf(sin(a * 2.0)), 0))
			var up := maxf(0.0, sin(a * 2.0)) * 0.10
			k.reach("L", true, l + Vector3(0.10 + x * 0.9 + 0.05, up if s > 0.0 else 0.0, 0), Vector3(0.3, 0, 1))
			k.reach("R", true, r + Vector3(-0.10 + x * 0.9 - 0.05, up if s <= 0.0 else 0.0, 0), Vector3(-0.3, 0, 1))
			k.turn("Spine1", Vector3(0.05, 0.30 * s, -0.10 * s))
			_hands(k, Vector3(0.24, 0.02 + 0.16 * s, 0.26), Vector3(0.24, 0.02 - 0.16 * s, 0.26), Vector3(-0.2, 0.8, 0.3))
		"wave_dance":
			_dip(k, Vector3(0.05 * s, -0.05 - 0.03 * c, 0))
			for e: Array in [["L", 1.0, 0.0], ["R", -1.0, PI]]:
				k.reach(e[0], false, k.at("Spine2") + Vector3(e[1] * 0.48, 0.10 + 0.24 * sin(a + e[2]), 0.10), Vector3(e[1] * 0.2, -1.0 * cos(a + e[2]) - 0.4, -0.3))
				k.point_hand(e[0], Vector3(e[1], 0.7 * cos(a + e[2]), 0.1))
			k.turn("Spine1", Vector3(0, 0, 0.12 * s))
		"robot":
			var q := floorf(u * 8.0)
			var f := smoothstep(0.0, 0.35, fposmod(u * 8.0, 1.0))
			var v := func(i: float) -> Array:
				var j := int(i) % 8
				return [Vector3(0.24, [-0.20, 0.10, -0.20, 0.10, 0.10, -0.20, 0.24, -0.30][j], [0.32, 0.30, 0.32, 0.12, 0.30, 0.32, 0.18, 0.20][j]), Vector3(0.24, [0.10, -0.20, 0.10, -0.20, 0.10, -0.20, 0.24, -0.30][j], [0.30, 0.32, 0.12, 0.32, 0.30, 0.32, 0.18, 0.20][j]), [0.35, -0.35, 0.2, -0.2, 0.0, 0.45, -0.45, 0.0][j]]
			var p0: Array = v.call(q + 7.0)
			var p1: Array = v.call(q)
			k.turn("Spine1", Vector3(0.04, lerpf(p0[2], p1[2], f), 0))
			_hands(k, p0[0].lerp(p1[0], f), p0[1].lerp(p1[1], f), Vector3(0, 0.3, 0.9))
			k.turn("Head", Vector3(0, -lerpf(p0[2], p1[2], f) * 1.4, 0))
		"spin":
			var t := smoothstep(0.35, 0.85, u)
			_dip(k, Vector3(0, -0.05 - 0.03 * sin(a * 2.0), 0))
			var h := k.at("Head")
			k.reach("R", false, h + Vector3(-0.05, 0.34, 0.05), Vector3(-1, 0.1, 0))
			_left(k, Vector3(0.40, -0.05 + 0.08 * sin(a * 2.0), 0.16), Vector3(0.7, 0.1, 0.4))
			k.turn("Pelvis", Vector3(0, TAU * t, 0))
		"clap_dance":
			_dip(k, Vector3(0.06 * s, -0.06 * absf(sin(a * 2.0)), 0))
			k.turn("Spine1", Vector3(0, 0.12 * s, 0))
			var g := 0.03 + 0.20 * absf(cos(a * 2.0))
			_hands(k, Vector3(g, 0.22 + 0.16 * s, 0.30), Vector3(g, 0.22 + 0.16 * s, 0.30), Vector3(-0.2, 0.9, 0.3))


static func _sway(k: PoseBaker, s: float) -> void:
	var l := k.at("L Foot")
	var r := k.at("R Foot")
	k.move_root(Vector3(0.06 * s, -0.02, 0))
	k.reach("L", true, l + Vector3(0, maxf(0.0, -s) * 0.04, 0), Vector3(0.2, 0, 1))
	k.reach("R", true, r + Vector3(0, maxf(0.0, s) * 0.04, 0), Vector3(-0.2, 0, 1))
	k.turn("Spine1", Vector3(0, 0, -0.05 * s))

class_name PoseDrama
extends RefCounted
## Gestos de las escenas de la historia: abrazos, llanto, vergüenza, mirar el hilo... Se hornean la primera vez que alguien los usa.

const TAU2 := TAU * 2.0
## nombre -> [base, segundos, cuadros, bucle]
const P := {
	"mano_pecho": ["idle", 4.0, 14, true], "tapa_boca": ["idle", 1.5, 14, true], "manos_atras": ["idle", 4.4, 16, true], "cruza_brazos": ["idle", 4.2, 12, true],
	"mira_cielo": ["idle", 5.0, 14, true], "estira_mano": ["idle", 3.4, 14, true], "llora_rodillas": ["crouch", 2.2, 14, true], "abraza_a": ["idle", 4.0, 16, true], "abraza_b": ["idle", 4.0, 16, true],
	"frio": ["idle", 1.6, 16, true], "negar": ["idle", 1.9, 18, false], "asentir": ["idle", 1.5, 14, false], "cabeza_baja": ["idle", 4.6, 14, true], "mano_hombro": ["idle", 3.6, 12, true],
	"seca_lagrima": ["idle", 2.6, 18, false], "mira_muneca": ["idle", 3.8, 14, true], "farol": ["idle", 4.2, 14, true], "saluda_dos": ["idle", 1.2, 14, true], "susurra": ["idle", 3.4, 14, true], "retrocede": ["idle", 1.6, 16, false], "llora": ["idle", 1.9, 14, true],
	"abre_manos": ["idle", 5.2, 20, true], "mano_nuca": ["idle", 3.8, 16, true], "aprieta_manos": ["idle", 4.0, 14, true], "aprieta_ropa": ["idle", 4.0, 14, true],
	"mano_cintura": ["idle", 4.6, 16, true], "se_inclina": ["idle", 4.2, 16, true], "manos_boca": ["idle", 3.6, 14, true], "abraza_sola": ["idle", 4.4, 14, true],
	"punos": ["idle", 3.6, 14, true], "mano_mejilla": ["idle", 4.2, 14, true], "mira_manos": ["idle", 4.6, 14, true],
	"estornuda": ["idle", 2.3, 28, false], "tapa_sol": ["idle", 4.2, 14, true], "sacude_agua": ["idle", 2.4, 34, false], "frota_manos": ["idle", 2.0, 20, true],
	"abanica": ["idle", 1.6, 18, true], "seca_frente": ["idle", 3.4, 28, false],
	"sostiene": ["idle", 4.4, 14, true], "muestra": ["idle", 3.6, 14, true], "tiene": ["idle", 4.6, 14, true],
}


static func has(n: String) -> bool: return P.has(n)


static func bake(lib: AnimationLibrary, skel: Skeleton3D, n: String) -> void:
	var s: Array = P[n]
	PoseBaker.new(skel).bake(lib, s[0], n, s[1], s[2], s[3], func(k: PoseBaker, u: float) -> void: _pose(k, n, u))


static func _arm(k: PoseBaker, side: String, p: Vector3, pole: Vector3, d := Vector3.ZERO) -> void:
	k.reach(side, false, p, pole)
	if d != Vector3.ZERO:
		k.point_hand(side, d)


static func _pose(k: PoseBaker, n: String, u: float) -> void:
	var a := u * TAU
	var s := sin(a)
	var e := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.75, 1.0, u))
	match n:
		"abre_manos":      # explica: las manos se abren de a una, despacio
			var c := k.at("Pelvis")
			for q: Array in [["L", 1.0, 0.0], ["R", -1.0, PI * 0.8]]:
				var o := 0.5 + 0.5 * sin(a + q[2])
				_arm(k, q[0], c + Vector3(q[1] * (0.17 + 0.07 * o), 0.10 + 0.07 * o, 0.22 + 0.04 * o), Vector3(q[1], -0.7, -0.6), Vector3(q[1] * (0.05 + 0.40 * o), 0.10 + 0.15 * o, 1))
		"estornuda":      # toma aire con la cabeza atras, la mano llega justo, y el envion dobla el cuerpo
			var toma := smoothstep(0.02, 0.34, u) * (1.0 - smoothstep(0.38, 0.45, u))
			var golpe := smoothstep(0.39, 0.46, u) * (1.0 - smoothstep(0.52, 0.90, u))
			k.turn("Spine", Vector3(0.12 * golpe - 0.03 * toma, 0, 0))
			k.turn("Spine1", Vector3(0.18 * golpe - 0.06 * toma, 0.05 * golpe, 0))
			k.turn("Neck", Vector3(0.22 * golpe - 0.16 * toma, 0, 0))
			k.turn("Head", Vector3(0.14 * golpe - 0.10 * toma, 0, 0))
			var sube := smoothstep(0.10, 0.36, u) * (1.0 - smoothstep(0.66, 0.96, u))
			var de := k.at("R Hand")
			_arm(k, "R", de.lerp(k.at("Head") + Vector3(-0.070, -0.125, 0.125), sube) + Vector3(0, 0, 0.16 * sin(sube * PI)), Vector3(-0.8, -1, 0.1), Vector3(0, -1, 0.1).lerp(Vector3(0.62, 0.75, 0.02), sube))
		"tapa_sol":      # visera con la mano, mirando a lo lejos
			k.turn("Neck", Vector3(-0.05, 0.10 * s, 0))
			_arm(k, "R", k.at("Head") + Vector3(-0.130, 0.110 + 0.003 * s, 0.120), Vector3(-1, -0.25, 0.35), Vector3(0.93, 0.10, 0.34))
		"sacude_agua":      # sacude las manos hacia abajo y despues la cabeza
			var m := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.50, 0.64, u))
			var t := sin(u * TAU * 7.0) * m
			var c := smoothstep(0.52, 0.62, u) * (1.0 - smoothstep(0.84, 0.98, u))
			k.turn("Spine1", Vector3(0.10 * m + 0.08 * c, 0, 0))
			k.turn("Neck", Vector3(0.12 * m + 0.14 * c, 0.24 * c * sin(u * TAU * 5.0), 0))
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				var de := k.at(q[0] + " Hand")
				_arm(k, q[0], de.lerp(k.at("Pelvis") + Vector3(q[1] * 0.25, 0.08 + 0.055 * t, 0.27), m), Vector3(q[1], -0.4, -0.7), Vector3(q[1] * 0.1, -1, 0.1).lerp(Vector3(q[1] * 0.25, -0.75 + 0.35 * t, 0.7), m))
		"frota_manos":      # las manos juntas se frotan delante del pecho
			k.turn("Spine1", Vector3(0.05, 0, 0))
			k.turn("Neck", Vector3(0.14, 0, 0))
			var r := 0.022 * sin(a * 4.0)
			var c := k.at("Spine2") + Vector3(0, -0.10, 0.215)
			_arm(k, "L", c + Vector3(0.036, -0.04 + r, r * 0.6), Vector3(1, -1, -0.1), Vector3(-0.22, 1, 0.45))
			_arm(k, "R", c + Vector3(-0.036, -0.04 - r, -r * 0.6), Vector3(-1, -1, -0.1), Vector3(0.22, 1, 0.45))
		"abanica":      # se da aire con la mano
			k.turn("Neck", Vector3(-0.06, 0.05, 0.04))
			var r := sin(a * 3.0)
			_arm(k, "R", k.at("Head") + Vector3(-0.17, -0.13 + 0.006 * r, 0.19), Vector3(-1, -1, 0), Vector3(0.42 + 0.30 * r, 0.9, -0.18 - 0.20 * r))
		"seca_frente":      # el dorso de la mano cruza la frente
			var de := k.at("R Hand")
			e = smoothstep(0.0, 0.38, u) * (1.0 - smoothstep(0.62, 1.0, u))
			var x := lerpf(0.02, -0.115, smoothstep(0.30, 0.68, u))
			k.turn("Neck", Vector3(0.05 * e, -0.08 * e, 0))
			_arm(k, "R", de.lerp(k.at("Head") + Vector3(x - 0.07, 0.095, 0.135), e) + Vector3(-0.05, 0, 0.17) * sin(e * PI), Vector3(-1, -0.5, 0.3), Vector3(0, -1, 0.1).normalized().slerp(Vector3(0.9, 0.35, 0.1).normalized(), e))
		"sostiene":      # algo entre las dos manos, delante de la panza
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				_arm(k, q[0], k.at("Spine2") + Vector3(q[1] * 0.105, -0.21 + 0.004 * s, 0.27), Vector3(q[1], -0.7, -0.5), Vector3(-q[1] * 0.25, 0.25, 0.9))
		"tiene":      # algo chico en la derecha, a la altura de la cintura
			_arm(k, "R", k.at("Spine2") + Vector3(-0.14, -0.23 + 0.004 * s, 0.25), Vector3(-1, -0.7, -0.5), Vector3(0.15, 0.45, 0.9))
		"muestra":      # levanta con la derecha una hoja o una foto para mirarla
			k.turn("Neck", Vector3(0.26, -0.08, 0))
			_arm(k, "R", k.at("Spine2") + Vector3(-0.08, -0.17 + 0.005 * s, 0.33), Vector3(-1, -0.9, -0.2), Vector3(0.10, 0.72, 0.62))
		"mano_nuca":
			k.turn("Neck", Vector3(0.12, -0.10, -0.08 - 0.02 * s))
			_arm(k, "R", k.at("Head") + Vector3(-0.10, -0.01 + 0.008 * sin(a * 2.0), -0.075), Vector3(-1, 0.25, 0.25), Vector3(0.45, 0.30, -0.35))
		"aprieta_manos":
			k.turn("Spine1", Vector3(0.05 + 0.01 * s, 0, 0))
			var c := k.at("Spine2") + Vector3(0, -0.02 + 0.006 * s, 0.215)
			_arm(k, "L", c + Vector3(0.05, -0.05, 0), Vector3(1, -1, 0), Vector3(-0.30, 1, 0.10))
			_arm(k, "R", c + Vector3(-0.05, -0.06, 0.01), Vector3(-1, -1, 0), Vector3(0.30, 1, 0.10))
		"aprieta_ropa":
			k.turn("Neck", Vector3(0.20, 0, 0.02 * s))
			var c := k.at("Pelvis") + Vector3(0, -0.05, 0.205)
			_arm(k, "L", c + Vector3(0.12, 0.004 * s, 0), Vector3(1, 0, -0.6), Vector3(-0.12, -1, 0.10))
			_arm(k, "R", c + Vector3(-0.12, 0.004 * s, 0), Vector3(-1, 0, -0.6), Vector3(0.12, -1, 0.10))
			for q: String in ["L", "R"]:
				k.close_hand(q, 0.75)
		"mano_cintura":
			k.turn("Spine1", Vector3(-0.02, 0.05 * s, -0.04))
			var c := k.at("Pelvis")
			_arm(k, "R", c + Vector3(-0.185, 0.09, 0.02), Vector3(-1, 0, -0.5), Vector3(0.45, -0.35, 0.75))
			_arm(k, "L", c + Vector3(0.21 + 0.03 * s, 0.13 + 0.03 * s, 0.22), Vector3(1, -0.7, -0.6), Vector3(0.25, 0.35, 1))
		"se_inclina":      # asomarse con las manos atras
			k.turn("Spine", Vector3(0.14, 0, 0))
			k.turn("Spine1", Vector3(0.12, 0.05 * s, 0.05 + 0.02 * s))
			k.turn("Neck", Vector3(-0.20, 0, 0.08))
			var c := k.at("Pelvis") + Vector3(0, 0.04, -0.17)
			_arm(k, "L", c + Vector3(0.05, 0, 0), Vector3(1, 0, -0.7), Vector3(-0.7, -0.7, -0.1))
			_arm(k, "R", c + Vector3(-0.05, 0.02, -0.02), Vector3(-1, 0, -0.7), Vector3(0.7, -0.7, -0.1))
		"manos_boca":
			k.turn("Spine1", Vector3(-0.03, 0, 0))
			k.turn("Neck", Vector3(0.06 + 0.01 * s, 0, 0))
			for q: Array in [["L", 1.0, 0.0], ["R", -1.0, 0.018]]:
				_arm(k, q[0], k.at("Head") + Vector3(q[1] * 0.075, -0.135 + 0.003 * s, 0.115 + q[2]), Vector3(q[1], -1, 0.1), Vector3(-q[1] * 0.42, 1, 0.02))
		"abraza_sola":
			k.turn("Spine1", Vector3(0.08 + 0.008 * s, 0, 0))
			k.turn("Neck", Vector3(0.18, 0.05, 0))
			var c := k.at("Spine2")
			_arm(k, "L", c + Vector3(-0.055, -0.13, 0.145), Vector3(1, -1, 0.2), Vector3(-1, 0.1, -0.4))
			_arm(k, "R", c + Vector3(0.055, -0.17, 0.175), Vector3(-1, -1, 0.2), Vector3(1, 0.1, -0.4))
		"punos":      # brazos tensos, puños cerrados que tiemblan y el cuerpo echado hacia adelante
			var t := 0.003 * sin(a * 11.0)
			k.turn("Spine", Vector3(0.06 + 0.01 * s, 0, 0))
			k.turn("Spine1", Vector3(0.07, 0.03 * s, 0))
			k.turn("Neck", Vector3(-0.05, 0, 0.02 * s))
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				_arm(k, q[0], k.at("Pelvis") + Vector3(q[1] * (0.235 + t), 0.045 + 0.012 * s + t, 0.09), Vector3(q[1] * 0.8, 0, -1), Vector3(q[1] * -0.15, -0.75, 0.75))
				k.close_hand(q[0], 1.0)
		"mano_mejilla":
			k.turn("Neck", Vector3(0.07, 0, -0.10 - 0.015 * s))
			_arm(k, "R", k.at("Head") + Vector3(-0.095, -0.075, 0.075), Vector3(-1, -1, 0.2), Vector3(0.22, 1, 0.02))
		"mira_manos":
			k.turn("Neck", Vector3(0.36, 0, 0))
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				_arm(k, q[0], k.at("Spine2") + Vector3(q[1] * 0.10, -0.10 + 0.006 * s, 0.24), Vector3(q[1], -1, -0.2), Vector3(-q[1] * 0.15, 0.30, 1))
		"mano_pecho":
			k.turn("Spine1", Vector3(0.05 + 0.012 * s, 0, 0))
			k.turn("Neck", Vector3(0.20 + 0.02 * s, 0, 0.05))
			_arm(k, "R", k.at("Spine2") + Vector3(-0.045, -0.02, 0.135), Vector3(-1, -0.7, 0.1), Vector3(0.9, 0.6, -0.12))
		"tapa_boca":
			k.turn("Spine1", Vector3(0.05 + 0.02 * sin(a * 3.0), 0.05 * s, 0))
			k.turn("Neck", Vector3(0.10, 0.10, 0.10))
			_arm(k, "R", k.at("Head") + Vector3(-0.075, -0.135 + 0.004 * sin(a * 3.0), 0.115), Vector3(-0.7, -1, 0.1), Vector3(0.62, 0.75, 0.02))
		"manos_atras":
			k.turn("Pelvis", Vector3(0, 0, 0.03 * s))
			k.turn("Spine1", Vector3(-0.05, 0.10 * s, -0.03 * s))
			k.turn("Neck", Vector3(0.0, 0.05 * s, 0.09 * s))
			var c := k.at("Pelvis") + Vector3(0, 0.03, -0.17)
			_arm(k, "L", c + Vector3(0.05, 0, 0), Vector3(1, 0, -0.7), Vector3(-0.7, -0.7, -0.1))
			_arm(k, "R", c + Vector3(-0.05, 0.02, -0.02), Vector3(-1, 0, -0.7), Vector3(0.7, -0.7, -0.1))
		"cruza_brazos":
			var c := k.at("Spine2") + Vector3(0, -0.10 + 0.006 * s, 0.17)
			_arm(k, "L", c + Vector3(-0.045, -0.01, -0.01), Vector3(1, -0.8, 0.3), Vector3(-1, 0.15, -0.55))
			_arm(k, "R", c + Vector3(0.045, 0.035, 0.03), Vector3(-1, -0.8, 0.3), Vector3(1, 0.15, -0.55))
			k.turn("Neck", Vector3(0.04, 0.04 * s, 0))
		"mira_cielo":
			k.turn("Spine2", Vector3(-0.10 - 0.012 * s, 0, 0))
			k.turn("Neck", Vector3(-0.26, 0.04 * s, 0))
			k.turn("Head", Vector3(-0.22, 0, 0.03 * s))
		"estira_mano":
			k.turn("Spine1", Vector3(0.10, 0.10, 0))
			_arm(k, "R", k.at("Spine2") + Vector3(-0.10, 0.10 + 0.008 * s, 0.50), Vector3(-0.6, -1, 0), Vector3(0.1, 0.12, 1))
		"llora_rodillas":
			var l := k.at("L Foot")
			var r := k.at("R Foot")
			k.move_root(Vector3(0, 0.30 - k.at("Pelvis").y, 0))
			for q: Array in [["L", l, 1.0], ["R", r, -1.0]]:
				k.reach(q[0], true, Vector3(q[2] * 0.12, 0.07, -0.22), Vector3(q[2] * 0.2, -0.5, 1))
			k.turn("Spine", Vector3(0.30, 0, 0))
			k.turn("Spine2", Vector3(0.24 + 0.03 * sin(a * 3.0), 0, 0))
			k.turn("Neck", Vector3(0.34, 0, 0))
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				_arm(k, q[0], k.at("Head") + Vector3(q[1] * 0.055, -0.10 + 0.006 * sin(a * 3.0), 0.115), Vector3(q[1], -0.7, 0.2), Vector3(-q[1] * 0.18, 1, 0.12))
		"llora":
			k.turn("Spine1", Vector3(0.16 + 0.02 * sin(a * 3.0), 0, 0))
			k.turn("Neck", Vector3(0.30, 0, 0))
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				_arm(k, q[0], k.at("Head") + Vector3(q[1] * 0.055, -0.10 + 0.006 * sin(a * 3.0), 0.115), Vector3(q[1], -0.8, 0.1), Vector3(-q[1] * 0.18, 1, 0.12))
		"abraza_a", "abraza_b":      # los brazos y la cabeza los pone Abrazo, que conoce al otro
			k.turn("Spine", Vector3(0.02 + 0.01 * s, 0, 0))
		"frio":
			var t := 0.006 * sin(a * 6.0)
			k.turn("Spine1", Vector3(0.12, t * 2.0, 0))
			k.turn("Neck", Vector3(0.14, 0, t * 3.0))
			var c := k.at("Spine2")
			_arm(k, "L", c + Vector3(-0.06 + t, -0.05, 0.12), Vector3(1, -1, 0.3), Vector3(-0.8, 0.7, -0.45))
			_arm(k, "R", c + Vector3(0.06 + t, -0.08, 0.15), Vector3(-1, -1, 0.3), Vector3(0.8, 0.7, -0.45))
		"negar":
			k.turn("Neck", Vector3(0.10 * e, 0.34 * sin(a * 2.0) * e, 0))
			k.turn("Head", Vector3(0, 0.16 * sin(a * 2.0) * e, 0))
		"asentir":
			k.turn("Neck", Vector3((0.16 + 0.16 * sin(a * 2.0 - 1.2)) * e, 0, 0))
			k.turn("Head", Vector3(0.10 * sin(a * 2.0 - 1.2) * e, 0, 0))
		"cabeza_baja":
			k.turn("Spine1", Vector3(0.10 + 0.01 * s, 0, 0))
			k.turn("Neck", Vector3(0.20, 0.03 * s, 0.03))
			k.turn("Head", Vector3(0.10, 0, 0))
		"mano_hombro":
			k.turn("Spine1", Vector3(0.05, 0.08, 0))
			_arm(k, "R", k.at("Spine2") + Vector3(-0.10, 0.13 + 0.004 * s, 0.47), Vector3(-0.8, -0.8, 0), Vector3(0.1, -0.15, 1))
		"seca_lagrima":
			k.turn("Neck", Vector3(0.18 * e, -0.10 * e, 0))
			var h := k.at("Head") + Vector3(-0.055 - 0.03 * sin(clampf((u - 0.3) / 0.4, 0.0, 1.0) * PI), -0.09, 0.115)
			_arm(k, "R", k.at("R Hand").lerp(h, e), Vector3(-1, -0.7, 0), Vector3(0.3 * e, lerpf(-1, 1, e), 0.1))
		"mira_muneca":
			k.turn("Neck", Vector3(0.26, 0.16, 0))
			var c := k.at("Spine2") + Vector3(0.03, -0.02 + 0.006 * s, 0.24)
			_arm(k, "L", c, Vector3(1, -0.8, 0), Vector3(-0.55, 0.8, 0.1))
			_arm(k, "R", c + Vector3(-0.085, -0.085, -0.035), Vector3(-1, -0.8, 0.1), Vector3(0.85, 0.42, 0.05))      # lo toca desde atras: el hilo queda a la vista
		"farol":
			_arm(k, "R", k.at("Spine2") + Vector3(-0.20, 0.0 + 0.008 * s, 0.34), Vector3(-1, -0.8, 0), Vector3(0.05, -0.3, 1))
			k.turn("Neck", Vector3(0.06, 0, 0))
		"saluda_dos":
			k.move_root(Vector3(0, 0.03 * absf(s), 0))
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				_arm(k, q[0], k.at("Head") + Vector3(q[1] * (0.30 + 0.09 * s * q[1]), 0.26, 0.05), Vector3(q[1], -0.5, -0.1), Vector3(q[1] * 0.35 * s, 1, 0))
		"susurra":
			k.turn("Spine1", Vector3(0.16, 0.06, 0))
			k.turn("Neck", Vector3(0.06, 0.10, 0.06))
			_arm(k, "L", k.at("Head") + Vector3(0.105, -0.135, 0.085), Vector3(1, -0.9, 0), Vector3(-0.15, 1, 0.12))
		"retrocede":
			var w := smoothstep(0.0, 0.25, u)
			var r := k.at("R Foot")
			k.move_root(Vector3(0, -0.02 * w, -0.13 * w))
			k.reach("R", true, r + Vector3(0, 0.05 * sin(minf(u * 4.0, 1.0) * PI), -0.24 * w), Vector3(-0.1, 0, 1))
			k.turn("Spine1", Vector3(-0.08 * w, 0, 0))
			for q: Array in [["L", 1.0], ["R", -1.0]]:
				_arm(k, q[0], k.at(q[0] + " Hand").lerp(k.at("Spine2") + Vector3(q[1] * 0.12, 0.02, 0.22), w), Vector3(q[1], -1, 0), Vector3(0, lerpf(-1, 1, w), 0.4))

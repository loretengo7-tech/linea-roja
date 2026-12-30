extends Node
## Pasa las animaciones libres de Quaternius (Universal Animation Library 1 y 2, CC0) al esqueleto de los personajes.
## Uso: godot --headless --path . res://tools/anim/universal.tscn -- CARPETA   (CARPETA/u1.glb y u2.glb)
## Con `expresiones` despues de la carpeta pasa las de Mesh2Motion (CC0, un .glb por animacion: static/assets/human/animations) y deja expresiones_m.res, expresiones_f.res y expresiones.json.
## Deja assets/people/libre_m.res y libre_f.res (AnimationLibrary) y libre.json (metros por segundo de cada marcha).
const FPS := 24.0
## nombre en el juego -> [archivo, animacion, en bucle, desde, hasta (0 = todo)]
const L := {
	"u_idle": ["u1", "Idle_Loop", true], "u_walk": ["u1", "Walk_Loop", true], "u_walk_f": ["u1", "Walk_Formal_Loop", true], "u_jog": ["u1", "Jog_Fwd_Loop", true], "u_sprint": ["u1", "Sprint_Loop", true],
	"u_crouch": ["u1", "Crouch_Idle_Loop", true], "u_crouch_walk": ["u1", "Crouch_Fwd_Loop", true], "u_roll": ["u1", "Roll", false], "u_jump": ["u1", "Jump_Start", false], "u_air": ["u1", "Jump_Loop", true], "u_land": ["u1", "Jump_Land", false],
	"u_njump": ["u2", "NinjaJump_Start", false], "u_nair": ["u2", "NinjaJump_Idle_Loop", true], "u_nland": ["u2", "NinjaJump_Land", false], "u_slide_in": ["u2", "Slide_Start", false], "u_slide": ["u2", "Slide_Loop", true], "u_slide_out": ["u2", "Slide_Exit", false],
	"u_death": ["u1", "Death01", false], "u_hit": ["u1", "Hit_Chest", false], "u_hit_head": ["u1", "Hit_Head", false], "u_knock": ["u2", "Hit_Knockback", false], "u_up": ["u2", "LayToIdle", false],
	"u_jab": ["u1", "Punch_Jab", false], "u_cross": ["u1", "Punch_Cross", false], "u_guard": ["u1", "Punch_Enter", false], "u_hook": ["u2", "Melee_Hook", false],
	"u_pistol": ["u1", "Pistol_Idle_Loop", true], "u_aim": ["u1", "Pistol_Aim_Neutral", true], "u_aim_up": ["u1", "Pistol_Aim_Up", true], "u_aim_down": ["u1", "Pistol_Aim_Down", true], "u_shoot": ["u1", "Pistol_Shoot", false], "u_reload": ["u1", "Pistol_Reload", false],
	"u_sword_idle": ["u1", "Sword_Idle", true], "u_sword": ["u1", "Sword_Attack", false], "u_slash_a": ["u2", "Sword_Regular_A", false], "u_slash_b": ["u2", "Sword_Regular_B", false], "u_slash_c": ["u2", "Sword_Regular_C", false], "u_block": ["u2", "Sword_Block", false], "u_dash": ["u2", "Sword_Dash_RM", false],
	"u_cast_in": ["u1", "Spell_Simple_Enter", false], "u_cast": ["u1", "Spell_Simple_Idle_Loop", true], "u_cast_go": ["u1", "Spell_Simple_Shoot", false], "u_cast_out": ["u1", "Spell_Simple_Exit", false], "u_throw": ["u2", "OverhandThrow", false],
	"u_talk": ["u1", "Idle_Talking_Loop", true], "u_phone": ["u2", "Idle_TalkingPhone_Loop", true], "u_arms": ["u2", "Idle_FoldArms_Loop", true], "u_no": ["u2", "Idle_No_Loop", true], "u_yes": ["u2", "Yes", true], "u_push": ["u1", "Push_Loop", true], "u_fix": ["u1", "Fixing_Kneeling", false], "u_pick": ["u1", "PickUp_Table", false], "u_touch": ["u1", "Interact", false], "u_rail": ["u2", "Idle_Rail_Loop", true],
}
## Lo que dice el cuerpo cuando la persona siente algo (y maneras de caminar): nombre en el juego -> [archivo, "", en bucle]
const E := {
	"e_llora_piso": ["sit-ground-crying", "", true], "e_piso": ["sit-ground-idle", "", true], "e_arrodilla": ["kneel", "", true], "e_agotada_piso": ["tired-kneeling", "", true], "e_agotada": ["tired-hunched", "", true],
	"e_tiembla": ["shiver", "", true], "e_enojo": ["angry", "", true], "e_confunde": ["confused", "", true], "e_saluda": ["greeting", "", false], "e_rechaza": ["reject", "", false], "e_insulta": ["insult", "", false],
	"e_asiente": ["head-nod", "", true], "e_escucha": ["idle-listening", "", true], "e_herida": ["idle-hurt", "", true], "e_quieta": ["idle-a", "", true], "e_quieta2": ["idle-subtle", "", true], "e_mareo": ["dizzy", "", true],
	"e_reza": ["pray", "", true], "e_ayuda": ["help-two-arms", "", true], "e_sacude": ["idle-shakeoff", "", true], "e_medita": ["meditate", "", true], "e_firme": ["salute", "", false],
	"e_festeja": ["cheer-one-arms", "", true], "e_festeja2": ["cheer-two-arms", "", true], "e_victoria": ["victory-fist-pump", "", false], "e_canta": ["singing", "", true], "e_guitarra": ["guitar-playing", "", true],
	"sit_habla": ["sitting-talking", "", true], "sit_escribe": ["sitting-writing", "", true], "e_baranda": ["idle-rail", "", true], "e_baranda2": ["idle-rail-call", "", true],
	"e_camina_feliz": ["walk-happy", "", true], "e_camina_herida": ["walk-injured", "", true], "e_camina_cuidado": ["walk-cautious", "", true], "e_camina_suelta": ["walk-relaxed", "", true], "e_camina_f": ["walk-female", "", true],
	"e_camina_mensaje": ["texting-walk", "", true], "e_tambalea": ["drunk-walk", "", true], "e_corre_f": ["run-female", "", true], "e_corre_anime": ["run-anime", "", true],
	"e_baila_a": ["dance-body-roll", "", true], "e_baila_b": ["dance-charleston", "", true], "e_baila_c": ["dance-reach-hip", "", true], "e_baila_d": ["dance-simple", "", true], "e_baila_e": ["dance-arm-pump", "", true], "e_luna": ["moonwalk", "", true]
}
## hueso del juego -> [en u1, en u2]
var pairs := {}
var src := {}


func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	pairs = {"Pelvis": ["DEF-hips", "pelvis"], "Spine": ["DEF-spine.001", "spine_01"], "Spine1": ["DEF-spine.002", "spine_02"], "Spine2": ["DEF-spine.003", "spine_03"], "Neck": ["DEF-neck", "neck_01"], "Head": ["DEF-head", "Head"]}
	for s: String in ["L", "R"]:
		var l := s.to_lower()
		for e: Array in [["Clavicle", "shoulder", "clavicle"], ["UpperArm", "upper_arm", "upperarm"], ["Forearm", "forearm", "lowerarm"], ["Hand", "hand", "hand"], ["Thigh", "thigh", "thigh"], ["Calf", "shin", "calf"], ["Foot", "foot", "foot"], ["Toe0", "toe", "ball"]]:
			pairs[s + " " + e[0]] = ["DEF-%s.%s" % [e[1], s], "%s_%s" % [e[2], l]]
		for f in 5:
			var q: String = ["thumb", "index", "middle", "ring", "pinky"][f]
			for j in 2:
				pairs["%s Finger%d%s" % [s, f, "" if j == 0 else "1"]] = ["DEF-%s%s.0%d.%s" % ["" if f == 0 else "f_", q, j + 1 + (1 if f == 0 else 0), s], "%s_0%d_%s" % [q, j + 1 + (1 if f == 0 else 0), l]]
	var expr := OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "expresiones"
	var lista: Dictionary = E if expr else L
	var salida := "expresiones" if expr else "libre"
	if expr:
		pairs.Head = ["", "head"]
	for f: String in (E.values().map(func(e: Array) -> String: return e[0]) if expr else ["u1", "u2"]):
		var d := GLTFDocument.new()
		var st := GLTFState.new()
		d.append_from_file(dir + "/" + f + ".glb", st)
		var r := d.generate_scene(st)
		src[f] = {"root": r, "sk": r.find_children("*", "Skeleton3D", true, false)[0], "ap": r.find_children("*", "AnimationPlayer", true, false)[0]}
	var out := {}
	for sex in ["m", "f"]:
		var m := Human._scene("Male_Adult_09" if sex == "m" else "Female_Adult_08").instantiate()
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var lib := AnimationLibrary.new()
		out[sex] = {}
		for n: String in lista:
			lib.add_animation(n, _convert(lista[n], sk, out[sex], n))
		print(sex, " ", lib.get_animation_list().size(), " ", out[sex])
		ResourceSaver.save(lib, "res://assets/people/%s_%s.res" % [salida, sex], ResourceSaver.FLAG_COMPRESS)
		m.free()
	var fa := FileAccess.open("res://assets/people/%s.json" % salida, FileAccess.WRITE)
	fa.store_string(JSON.stringify(out))
	fa.close()
	get_tree().quit()


## Fuera del arbol el motor no actualiza las poses globales: se componen aca.
func _glob(sk: Skeleton3D, b: int) -> Transform3D:
	var x := sk.get_bone_pose(b)
	var p := sk.get_bone_parent(b)
	while p >= 0:
		x = sk.get_bone_pose(p) * x
		p = sk.get_bone_parent(p)
	return x


func _q(sk: Skeleton3D, b: int) -> Quaternion: return sk.get_bone_global_rest(b).basis.get_rotation_quaternion()
func _o(sk: Skeleton3D, b: int) -> Vector3: return sk.get_bone_global_rest(b).origin


## Marco de la mano (dedos, dorso) o direccion al hueso hijo, en reposo.
func _dir(sk: Skeleton3D, n: String, name: Callable) -> Basis:
	if n.ends_with("Hand"):
		var s := n.left(1)
		var h := _o(sk, name.call(n))
		var f := (_o(sk, name.call(s + " Finger2")) - h).normalized()
		var w := (_o(sk, name.call(s + " Finger1")) - _o(sk, name.call(s + " Finger4")))
		w = (w - f * w.dot(f)).normalized()
		return Basis(f, w, f.cross(w))
	return Basis()


func _next(n: String) -> String:
	var s := n.left(2) if n[1] == " " else ""
	var k := n.trim_prefix(s)
	var c: Dictionary = {"UpperArm": "Forearm", "Forearm": "Hand", "Thigh": "Calf", "Calf": "Foot", "Foot": "Toe0", "Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head", "Clavicle": "UpperArm"}
	if k.begins_with("Finger") and k.length() == 7:
		return s + k + "1"
	return s + c[k] if c.has(k) else ""


func _convert(e: Array, sk: Skeleton3D, gaits: Dictionary, name: String) -> Animation:
	var d: Dictionary = src[e[0]]
	var ss: Skeleton3D = d.sk
	var a: Animation = (d.ap as AnimationPlayer).get_animation(e[1] if e[1] != "" else (d.ap as AnimationPlayer).get_animation_list()[0])
	var col := 0 if e[0] == "u1" else 1
	var sb := {}
	var tb := {}
	for n: String in pairs:
		sb[n] = ss.find_bone(pairs[n][col])
		tb[n] = sk.find_bone("Bip01 " + n)
		assert(sb[n] >= 0 and tb[n] >= 0, n)
	var fix := {}
	for n: String in pairs:
		var q := Quaternion()
		if n.ends_with("Hand"):
			q = (_dir(ss, n, func(x: String) -> int: return sb[x]) * _dir(sk, n, func(x: String) -> int: return tb[x]).inverse()).get_rotation_quaternion()
		else:
			var c := _next(n)
			if n == "Neck" or n == "Head" or n.ends_with("Foot") or n.ends_with("Toe0") or n.ends_with("Clavicle") or n == "Pelvis":
				q = Quaternion()      # estos ya apuntan igual en los dos
			elif c != "":
				q = Quaternion((_o(sk, tb[c]) - _o(sk, tb[n])).normalized(), (_o(ss, sb[c]) - _o(ss, sb[n])).normalized())
			else:
				q = fix[n.left(n.length() - 1)] if fix.has(n.left(n.length() - 1)) else Quaternion()
		fix[n] = q
	var ratio := _o(sk, tb["Pelvis"]).y / _o(ss, sb["Pelvis"]).y
	var out := Animation.new()
	out.length = a.length
	out.loop_mode = Animation.LOOP_LINEAR if e[2] else Animation.LOOP_NONE
	var tr := {}
	for n: String in pairs:
		tr[n] = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(tr[n], NodePath("Skeleton3D:Bip01 " + n))
	var pt := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pt, NodePath("Skeleton3D:Bip01 Pelvis"))
	var fr := maxi(int(round(a.length * FPS)), 1)
	var feet := []
	for f in fr + 1:
		var t := a.length * f / fr
		ss.reset_bone_poses()
		for k in a.get_track_count():
			var b := ss.find_bone(a.track_get_path(k).get_concatenated_subnames())
			if b < 0:
				continue
			match a.track_get_type(k):
				Animation.TYPE_ROTATION_3D: ss.set_bone_pose_rotation(b, a.rotation_track_interpolate(k, t))
				Animation.TYPE_POSITION_3D: ss.set_bone_pose_position(b, a.position_track_interpolate(k, t))
		sk.reset_bone_poses()
		var gl := {}
		for n: String in pairs:
			gl[n] = _glob(ss, sb[n]).basis.get_rotation_quaternion() * _q(ss, sb[n]).inverse() * fix[n] * _q(sk, tb[n])
		var hip := _glob(ss, sb["Pelvis"]).origin
		if e[1].ends_with("_RM"):      # el avance lo pone el juego
			hip.z = _o(ss, sb["Pelvis"]).z
			hip.x = 0.0
		hip = _o(sk, tb["Pelvis"]) + (hip - _o(ss, sb["Pelvis"])) * ratio
		var order := pairs.keys()
		order.sort_custom(func(x: String, y: String) -> bool: return tb[x] < tb[y])
		var done := {}
		for n: String in order:
			var p := sk.get_bone_parent(tb[n])
			var pq := Quaternion()
			if p >= 0:
				var pn := sk.get_bone_name(p).trim_prefix("Bip01 ")
				pq = done.get(pn, _glob(sk, p).basis.get_rotation_quaternion())
			var lq: Quaternion = (pq.inverse() * gl[n]).normalized()
			done[n] = gl[n]
			sk.set_bone_pose_rotation(tb[n], lq)
			out.rotation_track_insert_key(tr[n], t, lq)
		var par := sk.get_bone_parent(tb["Pelvis"])
		var lp := hip if par < 0 else _glob(sk, par).affine_inverse() * hip
		sk.set_bone_pose_position(tb["Pelvis"], lp)
		out.position_track_insert_key(pt, t, lp)
		feet.append([_glob(sk, tb["L Toe0"]).origin, _glob(sk, tb["R Toe0"]).origin])
	if e[2]:      # velocidad a la que el pie apoyado no patina
		var v := []
		for f in fr:
			for i in 2:
				var p0: Vector3 = feet[f][i]
				var p1: Vector3 = feet[f + 1][i]
				var lo: float = INF
				for x: Array in feet:
					lo = minf(lo, x[i].y)
				if (p0.y + p1.y) * 0.5 < lo + 0.03:
					v.append((p0.z - p1.z) * fr / a.length)
		v.sort()
		if not v.is_empty() and v[v.size() / 2] > 0.4:
			gaits[name] = snappedf(v[int(v.size() * 0.6)], 0.001)
	sk.reset_bone_poses()
	return out

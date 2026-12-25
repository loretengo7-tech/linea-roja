class_name PoseBaker
extends RefCounted
## Crea animaciones nuevas a partir de una captura: muestrea la base, corrige brazos, piernas y tronco con cinematica
## inversa en metros y graba el resultado. Trabaja en el espacio del modelo (+Z al frente, Y arriba).

const P := "Bip01 "
var skel: Skeleton3D
var _g: Array[Transform3D] = []


func _init(s: Skeleton3D) -> void:
	skel = s


func bake(lib: AnimationLibrary, base: String, name: String, length: float, frames: int, loop: bool, pose: Callable, base_speed := 1.0, base_at := 0.0) -> void:
	var src: Animation = lib.get_animation(base)
	var out := Animation.new()
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var n := skel.get_bone_count()
	var tr := []
	for b in n:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, NodePath("Skeleton3D:" + skel.get_bone_name(b)))
		tr.append(t)
	var pt := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pt, NodePath("Skeleton3D:" + P + "Pelvis"))
	# Un ciclo que no dura lo mismo que su base daria un tiron al volver a empezar: en ese caso la base va y vuelve
	var resto := fposmod(length * base_speed, src.length)
	var ida: bool = loop and minf(resto, src.length - resto) > 0.02
	for f in frames + 1:
		var u := float(f) / frames
		_sample(src, fposmod(base_at + (0.25 - 0.25 * cos(u * TAU) if ida else u) * length * base_speed, src.length))
		_solve()
		pose.call(self, u)
		for b in n:
			out.rotation_track_insert_key(tr[b], u * length, skel.get_bone_pose_rotation(b))
		out.position_track_insert_key(pt, u * length, skel.get_bone_pose_position(id("Pelvis")))
	skel.reset_bone_poses()
	if lib.has_animation(name):
		lib.remove_animation(name)
	lib.add_animation(name, out)


func id(b: String) -> int: return skel.find_bone(P + b)


func _sample(a: Animation, t: float) -> void:
	skel.reset_bone_poses()
	for k in a.get_track_count():
		var b := skel.find_bone(a.track_get_path(k).get_concatenated_subnames())
		if b < 0:
			continue
		if a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
			skel.set_bone_pose_rotation(b, a.rotation_track_interpolate(k, t))
		elif a.track_get_type(k) == Animation.TYPE_POSITION_3D:
			skel.set_bone_pose_position(b, a.position_track_interpolate(k, t))


func _solve() -> void:
	_g.resize(skel.get_bone_count())
	for b in skel.get_bone_count():
		var p := skel.get_bone_parent(b)
		_g[b] = skel.get_bone_pose(b) if p < 0 else _g[p] * skel.get_bone_pose(b)


func at(b: String) -> Vector3: return _g[id(b)].origin


## Giro en ejes del modelo aplicado a un hueso y todo lo que cuelga de el.
func turn(b: String, e: Vector3) -> void: _apply(id(b), Quaternion.from_euler(e))


func _apply(b: int, q: Quaternion) -> void:
	var hombros := {}      # cuelgan del cuello: si el cuello gira, ellos no
	if skel.get_bone_name(b) == P + "Neck":
		for l: String in ["L Clavicle", "R Clavicle"]:
			hombros[id(l)] = _g[id(l)].basis.get_rotation_quaternion()
	var p := skel.get_bone_parent(b)
	var pg := Quaternion.IDENTITY if p < 0 else _g[p].basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(b, (pg.inverse() * q * _g[b].basis.get_rotation_quaternion()).normalized())
	_solve()
	for h: int in hombros:
		skel.set_bone_pose_rotation(h, (_g[b].basis.get_rotation_quaternion().inverse() * hombros[h]).normalized())
	if not hombros.is_empty():
		_solve()


func move_root(d: Vector3) -> void:
	skel.set_bone_pose_position(id("Pelvis"), skel.get_bone_pose_position(id("Pelvis")) + d)
	_solve()


func root_to(p: Vector3) -> void:
	skel.set_bone_pose_position(id("Pelvis"), p)
	_solve()


## Lleva la mano o el pie a `target`; `pole` indica hacia donde apunta el codo o la rodilla.
func reach(side: String, leg: bool, target: Vector3, pole: Vector3) -> void:
	var a := id(side + (" Thigh" if leg else " UpperArm"))
	var b := id(side + (" Calf" if leg else " Forearm"))
	var c := id(side + (" Foot" if leg else " Hand"))
	var pa := _g[a].origin
	var l1 := pa.distance_to(_g[b].origin)
	var l2 := _g[b].origin.distance_to(_g[c].origin)
	var d := target - pa
	var ln := clampf(d.length(), 0.05, (l1 + l2) * 0.995)
	d = d.normalized()
	var x := (l1 * l1 - l2 * l2 + ln * ln) / (2.0 * ln)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var up := (pole - d * pole.dot(d)).normalized()
	var elbow := pa + d * x + up * h
	_apply(a, Quaternion((_g[b].origin - pa).normalized(), (elbow - pa).normalized()))
	_apply(b, Quaternion((_g[c].origin - _g[b].origin).normalized(), (pa + d * ln - _g[b].origin).normalized()))


## Giro actual de un hueso, para devolverselo despues de mover lo que lo sostiene (pies apoyados).
func spin(b: String) -> Quaternion: return _g[id(b)].basis.get_rotation_quaternion()
func set_spin(b: String, q: Quaternion) -> void: _apply(id(b), q * spin(b).inverse())


## Si algo quedo bajo el piso, sube todo el cuerpo.
func clear_floor(m := 0.02) -> void:
	var low := 9.0
	for t in _g:
		low = minf(low, t.origin.y)
	if low < m:
		move_root(Vector3(0, m - low, 0))


## Orienta la palma/los dedos hacia una direccion.
func point_hand(side: String, dir: Vector3) -> void:
	var h := id(side + " Hand")
	var f := id(side + " Finger2")
	_apply(h, Quaternion((_g[f].origin - _g[h].origin).normalized(), dir.normalized()))


## Cierra los dedos: 0 = como estaban, 1 = puño.
func close_hand(side: String, amount: float) -> void:
	var v := 1.0 if side == "R" else -1.0
	var eje := (_g[id(side + " Finger1")].origin - _g[id(side + " Finger4")].origin).normalized()      # a lo ancho de los nudillos
	for n in range(1, 5):
		_apply(id("%s Finger%d" % [side, n]), Quaternion(eje, v * 2.05 * amount))
		_apply(id("%s Finger%d1" % [side, n]), Quaternion(eje, v * 0.95 * amount))
	_apply(id(side + " Finger0"), Quaternion(eje, v * 0.75 * amount))
	_apply(id(side + " Finger01"), Quaternion(eje, v * 0.70 * amount))


static func extras(lib: AnimationLibrary, skeleton: Skeleton3D) -> void:
	var b := PoseBaker.new(skeleton)
	var L := Vector3(0.7, -0.6, -0.4)
	var R := Vector3(-0.7, -0.6, -0.4)
	b.bake(lib, "idle", "eat", 2.4, 14, true, func(k: PoseBaker, u: float) -> void:
		var w := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.62, 0.95, u))
		var head := k.at("Head")
		k.reach("R", false, (head + Vector3(-0.20, -0.42, 0.30)).lerp(head + Vector3(-0.035, 0.03, 0.17), w), R)
		k.point_hand("R", Vector3(0.6, 0.5, 0.3).lerp(Vector3(0.8, 0.5, -0.15), w))
		k.turn("Head", Vector3(0.10 + 0.06 * sin(u * TAU * 4.0) * (1.0 - w), 0, 0)))
	b.bake(lib, "idle", "sip", 2.6, 14, true, func(k: PoseBaker, u: float) -> void:
		var w := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.68, 0.98, u))
		k.turn("Neck", Vector3(-0.30 * w, 0, 0))
		var head := k.at("Head")
		k.reach("R", false, (head + Vector3(-0.20, -0.44, 0.28)).lerp(head + Vector3(-0.05, 0.05, 0.17), w), R)
		k.point_hand("R", Vector3(0.7, 0.3, 0.3)))
	b.bake(lib, "idle", "cook", 2.0, 12, true, func(k: PoseBaker, u: float) -> void:
		var a := u * TAU
		var c := k.at("Spine2")
		k.reach("R", false, c + Vector3(-0.12 + 0.07 * cos(a), -0.26, 0.40 + 0.06 * sin(a)), R)
		k.reach("L", false, c + Vector3(0.20, -0.28, 0.36), L)
		k.point_hand("R", Vector3(0.1, -0.5, 0.8))
		k.point_hand("L", Vector3(-0.1, -0.2, 0.9))
		k.turn("Neck", Vector3(0.28, 0, 0)))
	var carry := func(k: PoseBaker, _u: float) -> void:
		var c := k.at("Spine2")
		k.reach("R", false, c + Vector3(-0.17, -0.22, 0.36), R)
		k.reach("L", false, c + Vector3(0.17, -0.22, 0.36), L)
		k.point_hand("R", Vector3(0.35, 0.05, 0.9))
		k.point_hand("L", Vector3(-0.35, 0.05, 0.9))
	b.bake(lib, "idle", "lift", 4.0, 10, true, carry)
	b.bake(lib, "walk", "lift_walk", lib.get_animation("walk").length, 14, true, carry)
	var mount := func(k: PoseBaker, u: float) -> void:
		var c := k.at("Spine2")
		for s in [["L", 1.0, L], ["R", -1.0, R]]:
			k.reach(s[0], false, c + Vector3(s[1] * 0.21, -0.20 + 0.008 * sin(u * TAU + s[1]), 0.42), s[2])
			k.point_hand(s[0], Vector3(-s[1] * 0.4, 0.15, 0.9))
	b.bake(lib, "sit_table", "drive", 3.0, 8, true, func(k: PoseBaker, u: float) -> void:      # en auto: respaldo inclinado y piernas estiradas hacia los pedales
		k.turn("Spine", Vector3(-0.16, 0, 0))
		k.turn("Neck", Vector3(0.14, 0, 0))
		for e in [["L", 1.0], ["R", -1.0]]:
			k.reach(e[0], true, k.at("Pelvis") + Vector3(e[1] * 0.11, -0.27, 0.70), Vector3(e[1] * 0.15, 1.0, 0.35))
		mount.call(k, u))
	b.bake(lib, "sit_table", "ride", 3.0, 8, true, func(k: PoseBaker, u: float) -> void:
		k.turn("Spine", Vector3(0.42, 0, 0))
		k.turn("Neck", Vector3(-0.35, 0, 0))
		var c := k.at("Spine2")
		for s in [["L", 1.0], ["R", -1.0]]:
			k.reach(s[0], false, c + Vector3(s[1] * 0.30, -0.22, 0.42), Vector3(s[1], -0.3, -0.3))
			k.reach(s[0], true, k.at("Pelvis") + Vector3(s[1] * 0.19, -0.52, -0.12), Vector3(s[1] * 0.2, 0.3, 1.0)))
	b.bake(lib, "crouch", "pet", 1.6, 12, true, func(k: PoseBaker, u: float) -> void:
		var c := k.at("Spine2")
		k.reach("R", false, c + Vector3(-0.10, -0.38, 0.48 + 0.10 * sin(u * TAU)), R)
		k.point_hand("R", Vector3(0.1, -0.35, 0.9))
		k.turn("Neck", Vector3(0.22, 0, 0)))
	b.bake(lib, "crouch", "fix", 1.8, 12, true, func(k: PoseBaker, u: float) -> void:
		var c := k.at("Spine2")
		k.reach("R", false, c + Vector3(-0.12, -0.06 + 0.07 * sin(u * TAU), 0.44), R)
		k.reach("L", false, c + Vector3(0.18, -0.12, 0.42), L))
	b.bake(lib, "idle", "hug", 3.4, 16, true, func(k: PoseBaker, u: float) -> void:
		var w := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.86, 1.0, u))
		k.turn("Spine", Vector3(0.10 * w, 0, 0.03 * sin(u * TAU * 2.0) * w))
		k.turn("Neck", Vector3(0.05 * w, 0.30 * w, 0.14 * w))
		var c := k.at("Spine2")
		k.reach("R", false, k.at("R Hand").lerp(c + Vector3(0.05, -0.12, 0.46), w), Vector3(-1, -0.1, 0.1))
		k.reach("L", false, k.at("L Hand").lerp(c + Vector3(-0.03, 0.12, 0.47), w), Vector3(1, 0.3, 0.1))
		k.point_hand("R", Vector3(0.1, -0.9, 0.2).lerp(Vector3(1.0, 0.1, -0.2), w))
		k.point_hand("L", Vector3(-0.1, -0.9, 0.2).lerp(Vector3(-1.0, 0.1, -0.2), w)))
	b.bake(lib, "idle", "five", 1.3, 14, false, func(k: PoseBaker, u: float) -> void:
		var w := smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.62, 0.95, u))
		var hit := exp(-pow((u - 0.48) * 9.0, 2.0))
		k.reach("R", false, k.at("R Hand").lerp(k.at("Head") + Vector3(-0.12, 0.10, 0.26 + 0.13 * hit), w), R)
		k.point_hand("R", Vector3(0, -0.9, 0.2).lerp(Vector3(0, 1.0, 0.1), w)))
	for s in [["L", 1.0, L], ["R", -1.0, R]]:
		var hold_ := func(k: PoseBaker, u: float) -> void:
			var p := k.at("Pelvis")
			k.reach(s[0], false, p + Vector3(s[1] * 0.28, -0.06, 0.05 + 0.03 * sin(u * TAU)), s[2])
			k.point_hand(s[0], Vector3(s[1] * 0.25, -0.95, 0.1))
		b.bake(lib, "idle", "idle_" + s[0], 3.0, 8, true, hold_)
		b.bake(lib, "walk", "walk_" + s[0], lib.get_animation("walk").length, 14, true, hold_)
	b.bake(lib, "idle", "door", 0.8, 8, false, func(k: PoseBaker, u: float) -> void:
		var w := sin(clampf(u, 0.0, 1.0) * PI)
		var c := k.at("Spine2")
		k.reach("R", false, k.at("R Hand").lerp(c + Vector3(-0.16, -0.28, 0.52), w), R))
	b.bake(lib, "idle", "press", 0.9, 8, false, func(k: PoseBaker, u: float) -> void:
		var w := sin(clampf(u, 0.0, 1.0) * PI)
		var c := k.at("Spine2")
		k.reach("R", false, k.at("R Hand").lerp(c + Vector3(-0.10, -0.02, 0.50), w), R)
		k.point_hand("R", Vector3(0, -0.6, 0.4).lerp(Vector3(0.1, 0.1, 1), w)))
	b.bake(lib, "idle", "sleep", 4.0, 8, true, func(k: PoseBaker, u: float) -> void:
		k.root_to(Vector3(0, 0.13, 0.05))
		k.turn("Pelvis", Vector3(-PI * 0.5, 0, 0))
		k.turn("Spine1", Vector3(-0.02 - 0.02 * sin(u * TAU), 0, 0))
		k.turn("Neck", Vector3(0.18, 0, 0))
		var c := k.at("Spine1")
		k.reach("R", false, c + Vector3(-0.04, 0.16, 0.0), Vector3(-1, 0.1, 0.2))
		k.reach("L", false, c + Vector3(0.30, 0.0, 0.32), Vector3(1, 0.0, 0.3)))
	b.bake(lib, "idle", "swim", 1.5, 16, true, func(k: PoseBaker, u: float) -> void:
		k.root_to(Vector3(0, 0.10, -0.1))
		k.turn("Pelvis", Vector3(1.32, 0.0, 0.16 * sin(u * TAU)))
		k.turn("Neck", Vector3(-0.75, 0, 0))
		var p := k.at("Pelvis")
		for s in [["L", 1.0, 0.0], ["R", -1.0, PI]]:
			var a: float = u * TAU + s[2]
			var sh := k.at(s[0] + " UpperArm")
			k.reach(s[0], false, sh + Vector3(s[1] * 0.12, 0.42 * sin(a) + 0.02, 0.48 * cos(a)), Vector3(s[1], 0.35, -0.2))
			var g := sin(u * TAU * 2.0 + s[2]) * 0.14
			k.reach(s[0], true, p + Vector3(s[1] * 0.11, -0.16 + g, -0.80), Vector3(0, -1, 0.1)))
	b.bake(lib, "idle", "tread", 1.8, 14, true, func(k: PoseBaker, u: float) -> void:
		var c := k.at("Spine2")
		var p := k.at("Pelvis")
		for s in [["L", 1.0, 0.0], ["R", -1.0, PI]]:
			var a: float = u * TAU
			k.reach(s[0], false, c + Vector3(s[1] * (0.42 + 0.14 * sin(a)), -0.12 + 0.06 * cos(a), 0.28), Vector3(s[1], -0.6, -0.4))
			k.reach(s[0], true, p + Vector3(s[1] * 0.14, -0.62, 0.22 * sin(a + s[2])), Vector3(0, 0, 1)))
	b.bake(lib, "idle", "jump", 0.7, 10, false, func(k: PoseBaker, u: float) -> void:
		var w := smoothstep(0.0, 0.25, u)
		var p := k.at("Pelvis")
		var c := k.at("Spine2")
		k.turn("Spine", Vector3(0.12 * w, 0, 0))
		k.reach("L", true, k.at("L Foot").lerp(p + Vector3(0.10, -0.52, 0.22), w), Vector3(0, 0, 1))
		k.reach("R", true, k.at("R Foot").lerp(p + Vector3(-0.10, -0.66, -0.24), w), Vector3(0, 0, 1))
		k.reach("L", false, k.at("L Hand").lerp(c + Vector3(0.40, 0.05, -0.12), w), L)
		k.reach("R", false, k.at("R Hand").lerp(c + Vector3(-0.36, 0.0, 0.30), w), R))
	b.bake(lib, "idle", "stretch", 4.0, 14, true, func(k: PoseBaker, u: float) -> void:
		var s := sin(u * TAU)
		k.turn("Spine1", Vector3(0, 0, s * 0.30))
		var h := k.at("Head")
		k.reach("L", false, h + Vector3(0.12, 0.42, 0.02), Vector3(1, 0.2, -0.2))
		k.reach("R", false, h + Vector3(-0.12, 0.42, 0.02), Vector3(-1, 0.2, -0.2)))
	b.bake(lib, "idle", "press_up", 1.6, 12, true, func(k: PoseBaker, u: float) -> void:
		var h := k.at("Head")
		var w := 0.5 - 0.5 * cos(u * TAU)
		for s in [["L", 1.0], ["R", -1.0]]:
			k.reach(s[0], false, h + Vector3(s[1] * 0.27, lerpf(-0.12, 0.36, w), 0.10), Vector3(s[1], -0.7, 0.1)))
	b.bake(lib, "idle", "down", 3.0, 6, true, func(k: PoseBaker, _u: float) -> void:
		k.root_to(Vector3(0, 0.12, 0))
		k.turn("Pelvis", Vector3(PI * 0.5, 0, 0.1))
		k.turn("Neck", Vector3(-0.2, 0.7, 0))
		var c := k.at("Spine1")
		k.reach("R", false, c + Vector3(-0.42, -0.05, 0.42), Vector3(-1, 0, -0.2))
		k.reach("L", false, c + Vector3(0.36, -0.05, 0.10), Vector3(1, 0, 0.2)))

extends Node3D
## Arma la caminata y la corrida a la medida del juego: mezcla dos capturas reales (Microsoft Rocketbox, MIT) hasta la velocidad justa,
## pone los apoyos en el mismo momento del ciclo que la marcha anterior (la ropa, los pasos y la media vuelta siguen sirviendo) y ancla el pie apoyado para que no patine.
## Uso: godot --headless --path . res://tools/anim/marcha.tscn      Deja assets/people/marcha_f.res y marcha.json. Se calcula sobre el cuerpo de Akari.
const N := 36
## nombre -> [toma lenta, toma rapida, cuanto de la rapida, metros por segundo, segundos del ciclo, marcha que da los tiempos, separacion minima del pie al centro, cuanto se inclina, cuanto queda del giro de la cadera y del de los hombros, metros que la cadera se corre hacia el pie que apoya, cuanto queda del rebote]
const M := {
	"n_walk": ["walk", "walk_fast", 0.75, 1.55, 0.98, "u_walk_f", 0.078, 0.0, 0.22, 0.70, 0.0, 0.76],
	"n_jog": ["run", "sprint", 0.55, 4.3, 0.70, "u_jog", 0.060, 0.06, 0.45, 0.60, 0.0, 0.90],
	"n_sprint": ["run", "sprint", 1.0, 6.2, 0.62, "u_sprint", 0.055, 0.10, 0.60, 0.60, 0.0, 1.0],
}
const ESTIRA := 0.988
const LADEO := 0.15
const CARRIL := 0.85
const PELVIS := "Bip01 Pelvis"
var h: Human
var sk: Skeleton3D


func _ready() -> void:
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	h = Human.create(StoryRun.look_of("akari"), true)
	add_child(h)
	sk = h.skeleton
	var lib := AnimationLibrary.new()
	var g := {}
	for n: String in M:
		lib.add_animation(n, _arma(n, M[n]))
		g[n] = M[n][3]
	print("guarda ", ResourceSaver.save(lib, "res://assets/people/marcha_f.res", ResourceSaver.FLAG_COMPRESS))
	var f := FileAccess.open("res://assets/people/marcha.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"f": g, "m": {}}))
	f.close()
	Life.delete_game(3)
	get_tree().quit()


func _b(n: String) -> int: return sk.find_bone("Bip01 " + n)
func _g(n: String) -> Transform3D: return sk.get_bone_global_pose(_b(n))


## Pone al esqueleto en un momento del ciclo (sin nada de lo que se suma despues: pelo, manos, ropa).
func _en(a: Animation, u: float) -> Dictionary:
	var o := {}
	var t := fposmod(u, 1.0) * a.length
	for k in a.get_track_count():
		var b := sk.find_bone(a.track_get_path(k).get_concatenated_subnames())
		if b < 0:
			continue
		var e: Array = o.get_or_add(b, [null, null])
		if a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
			e[0] = a.rotation_track_interpolate(k, t)
		elif a.track_get_type(k) == Animation.TYPE_POSITION_3D and sk.get_bone_name(b) == PELVIS:
			e[1] = a.position_track_interpolate(k, t)
	return o


func _pon(p: Dictionary) -> void:
	sk.reset_bone_poses()
	for b: int in p:
		if p[b][0] != null: sk.set_bone_pose_rotation(b, p[b][0])
		if p[b][1] != null: sk.set_bone_pose_position(b, p[b][1] * sk.motion_scale)
	sk.force_update_all_bone_transforms()


## Momentos en que cada pie esta mas adelante.
func _pasos(a: Animation) -> Array:
	var o := [0.0, 0.0]
	var m := [-INF, -INF]
	for i in 120:
		_pon(_en(a, i / 120.0))
		var d := _g("L Foot").origin.z - _g("R Foot").origin.z
		for s in 2:
			var x := d if s == 0 else -d
			if x > m[s]:
				m[s] = x
				o[s] = i / 120.0
	return o


## Lleva el momento u de una marcha al de otra, con los dos pasos coincidiendo.
func _warp(u: float, de: Array, a: Array) -> float:
	var x := fposmod(u - de[0], 1.0)
	var m := fposmod(de[1] - de[0], 1.0)
	var n := fposmod(a[1] - a[0], 1.0)
	return a[0] + (x / m * n if x < m else n + (x - m) / (1.0 - m) * (1.0 - n))


## Lo que toca el piso: talon y punta, en el mundo del esqueleto.
func _toca(s: String) -> Array:
	var f := _g(s + " Foot")
	var r := sk.get_bone_global_rest(_b(s + " Foot"))
	var t := sk.get_bone_global_rest(_b(s + " Toe0")).origin
	var suelo := 0.0
	var tal := f * (r.affine_inverse() * Vector3(r.origin.x, suelo, r.origin.z - 0.045))
	var tr := sk.get_bone_global_rest(_b(s + " Toe0"))
	var pun := _g(s + " Toe0") * (tr.affine_inverse() * Vector3(t.x, suelo, t.z + 0.02))
	return [tal, pun]


func _pie_x(p: Dictionary, s: String) -> float:
	_pon(p)
	return _g(s + " Foot").origin.x


func _suave(v: Array, veces: int) -> Array:
	for q in veces:
		var o := []
		for i in N:
			o.append(v[posmod(i - 1, N)] * 0.25 + v[i] * 0.5 + v[(i + 1) % N] * 0.25)
		v = o
	return v


func _arma(n: String, e: Array) -> Animation:
	var a: Animation = h.anim.get_animation(e[0])
	var b: Animation = h.anim.get_animation(e[1])
	var ref := _pasos(h.anim.get_animation(e[5]))
	ref[1] = fposmod(ref[0] + 0.5, 1.0)      # los dos pasos duran lo mismo
	var pa := _pasos(a)
	var pb := _pasos(b)
	var v: float = e[3]
	var T: float = e[4]
	var pose := []
	for i in N:
		var u := i / float(N)
		var x := _en(a, _warp(u, ref, pa))
		var y := _en(b, _warp(u, ref, pb))
		for k: int in x:
			if y.has(k):
				if x[k][0] != null and y[k][0] != null: x[k][0] = (x[k][0] as Quaternion).slerp(y[k][0], e[2])
				if x[k][1] != null and y[k][1] != null: x[k][1] = (x[k][1] as Vector3).lerp(y[k][1], e[2])
		_pon(x)
		if e[7] != 0.0:      # el cuerpo un poco hacia adelante, repartido, y la cabeza derecha
			for z: Array in [["Spine", e[7] * 0.5], ["Spine1", e[7] * 0.5], ["Neck", -e[7] * 0.6], ["Head", -e[7] * 0.4]]:
				var bi := _b(z[0])
				var gl := sk.get_bone_global_pose(bi).basis.get_rotation_quaternion()
				var pg := sk.get_bone_global_pose(sk.get_bone_parent(bi)).basis.get_rotation_quaternion()
				x.get_or_add(bi, [null, null])[0] = (pg.inverse() * Quaternion(Vector3.RIGHT, z[1]) * gl).normalized()
				_pon(x)
		pose.append(x)
	_parejo(pose)
	_calma(pose, e[8], e[9])
	# por donde pasan los pies y cuanto hay que correrlos
	var mueve := {}
	var medio := {}
	for s: String in ["L", "R"]:
		var c := []
		var lo := INF
		for i in N:
			_pon(pose[i])
			c.append(_toca(s))
			lo = minf(lo, minf(c[i][0].y, c[i][1].y))
		var apoya := []
		for i in N:
			apoya.append(minf(c[i][0].y, c[i][1].y) < lo + 0.030 and _baja(c, i, v, T))
		# un solo apoyo, el mas largo
		var mejor := [0, 0]
		for i in N:
			if apoya[i] and not apoya[posmod(i - 1, N)]:
				var l := 0
				while l < N and apoya[(i + l) % N]: l += 1
				if l > mejor[1]: mejor = [i, l]
		var i0: int = mejor[0]
		var l0: int = mejor[1]
		# corrimiento de cada cuadro apoyado: el punto que toca retrocede justo a la velocidad de la marcha
		var d := [0.0]
		for q in range(1, l0):
			var p: Array = c[(i0 + q - 1) % N]
			var r: Array = c[(i0 + q) % N]
			var k := 0 if p[0].y + r[0].y < p[1].y + r[1].y else 1
			d.append(d[-1] - v * T / N - (r[k].z - p[k].z))
		var med := 0.0
		for z: float in d: med += z / l0
		var dz := []
		var dy := []
		dz.resize(N)
		dy.resize(N)
		var xs := 0.0
		for q in l0:
			var i := (i0 + q) % N
			dz[i] = d[q] - med
			dy[i] = -minf(c[i][0].y, c[i][1].y)
			xs += c[i][0].x / l0
		for q in range(l0, N):      # en el aire vuelve suave de un corrimiento al otro
			var u := smoothstep(0.0, 1.0, (q - l0 + 1.0) / (N - l0 + 1.0))
			dz[(i0 + q) % N] = lerpf(dz[(i0 + l0 - 1) % N], dz[i0], u)
			dy[(i0 + q) % N] = lerpf(dy[(i0 + l0 - 1) % N], dy[i0], u)
		var lado := 1.0 if sk.get_bone_global_rest(_b(s + " Foot")).origin.x > 0 else -1.0
		# cada pie va y vuelve por su propio carril: si pisan sobre una misma linea los muslos se cruzan y arrastran la pollera de un lado al otro
		var dx := []
		for i in N: dx.append((maxf(e[6], xs * lado) * lado - _pie_x(pose[i], s)) * CARRIL)
		dx = _suave(dx, 2)
		print(n, " ", s, " apoya ", snappedf(l0 / float(N), 0.01), " del ciclo, corre z ", snappedf(d.min() - med, 0.001), "..", snappedf(d.max() - med, 0.001), " x ", snappedf(dx.min(), 0.001), "..", snappedf(dx.max(), 0.001), " alto ", snappedf(lo, 0.001))
		medio[s] = i0 + l0 * 0.5
		mueve[s] = [dx, _suave(dy, 1), dz]
	# el peso pasa al pie que apoya: la cadera va apenas hacia ese lado (mas que esto, de atras, parece que se hamaca)
	var peso := []
	for i in N: peso.append(e[10] * cos(TAU * (i - medio["L"]) / N))
	var pel := _b("Pelvis")
	var arriba := sk.get_bone_global_rest(sk.get_bone_parent(pel)).basis if sk.get_bone_parent(pel) >= 0 else Basis()
	var pies := []
	for i in N:
		_pon(pose[i])
		pies.append({"L": _g("L Foot"), "R": _g("R Foot")})
		pose[i][pel][1] += arriba.inverse() * Vector3(peso[i], 0, 0) / sk.motion_scale
		_pon(pose[i])
	# si una pierna no llega, la cadera baja un poco (parejo, sin saltos)
	var baja := []
	for i in N:
		_pon(pose[i])
		var x := 0.0
		for s: String in ["L", "R"]:
			var fin: Vector3 = pies[i][s].origin + Vector3(mueve[s][0][i], mueve[s][1][i], mueve[s][2][i])
			var A := _g(s + " Thigh").origin
			var tope := (A.distance_to(_g(s + " Calf").origin) + _g(s + " Calf").origin.distance_to(_g(s + " Foot").origin)) * ESTIRA
			while x < 0.09 and (A + Vector3.DOWN * x).distance_to(fin) > tope: x += 0.002
		baja.append(x)
	var ancho := []
	for i in N:
		var x := 0.0
		for q in range(-2, 3): x = maxf(x, baja[posmod(i + q, N)])
		ancho.append(x)
	baja = _suave(ancho, 4)
	# menos rebote: en vez de estirarse del todo a mitad del paso, la rodilla queda blanda
	var ys := []
	for i in N:
		_pon(pose[i])
		ys.append(_g("Pelvis").origin.y - baja[i])
	for i in N: baja[i] += (ys[i] - ys.min()) * (1.0 - e[11])
	print("   cadera baja ", snappedf(baja.min(), 0.001), "..", snappedf(baja.max(), 0.001))
	# piernas
	var corta := 0
	for i in N:
		pose[i][pel][1] += arriba.inverse() * Vector3.DOWN * baja[i] / sk.motion_scale
		_pon(pose[i])
		for s: String in ["L", "R"]:
			var pie: Transform3D = pies[i][s]
			var fin := pie.origin + Vector3(mueve[s][0][i], mueve[s][1][i], mueve[s][2][i])
			corta += 1 if not _pierna(pose[i], s, fin, pie.basis.get_rotation_quaternion()) else 0
			_pon(pose[i])
	print("   piernas estiradas al tope: ", corta, " de ", N * 2)
	var out := Animation.new()
	out.length = T
	out.loop_mode = Animation.LOOP_LINEAR
	for k: int in pose[0]:
		if pose[0][k][0] != null:
			var t := out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(t, NodePath("Skeleton3D:" + sk.get_bone_name(k)))
			for i in N + 1: out.rotation_track_insert_key(t, T * i / N, pose[i % N][k][0])
		if pose[0][k][1] != null:
			var t := out.add_track(Animation.TYPE_POSITION_3D)
			out.track_set_path(t, NodePath("Skeleton3D:" + sk.get_bone_name(k)))
			for i in N + 1: out.position_track_insert_key(t, T * i / N, pose[i % N][k][1])
	return out


func _mira(p: Dictionary, n: String, global: Quaternion) -> void:
	var b := _b(n)
	var pa := sk.get_bone_parent(b)
	var pq := sk.get_bone_global_pose(pa).basis.get_rotation_quaternion() if pa >= 0 else Quaternion()
	p.get_or_add(b, [null, null])[0] = (pq.inverse() * global).normalized()
	_pon(p)


## Los dos lados iguales: cada momento se promedia con su espejo de medio ciclo despues. La captura pisaba y braceaba distinto con cada lado y parecia renguear.
const PARES := ["Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head", "L Clavicle", "R Clavicle", "L UpperArm", "R UpperArm", "L Forearm", "R Forearm", "L Hand", "R Hand",
	"L Thigh", "R Thigh", "L Calf", "R Calf", "L Foot", "R Foot", "L Toe0", "R Toe0"]
func _parejo(pose: Array) -> void:
	var giro := []
	var cad := []
	for i in N:
		_pon(pose[i])
		var g := {}
		for n: String in PARES: g[n] = _g(n).basis.get_rotation_quaternion() * sk.get_bone_global_rest(_b(n)).basis.get_rotation_quaternion().inverse()
		giro.append(g)
		cad.append(pose[i][_b("Pelvis")][1])
	var pel := _b("Pelvis")
	for i in N:
		var j := (i + N / 2) % N
		pose[i][pel][1] = (cad[i] + cad[j]) * 0.5
		_pon(pose[i])
		for n: String in PARES:
			var o := n.replace("L ", "R ") if n.begins_with("L ") else n.replace("R ", "L ") if n.begins_with("R ") else n
			var e: Quaternion = giro[j][o]
			e = Quaternion(e.x, -e.y, -e.z, e.w)
			_mira(pose[i], n, (giro[i][n] as Quaternion).slerp(e, 0.5) * sk.get_bone_global_rest(_b(n)).basis.get_rotation_quaternion())


## La captura menea la cadera y los hombros como en una pasarela: se deja solo una parte del giro y de la inclinacion de cada paso. Piernas, cuello y cabeza quedan como estaban.
func _calma(pose: Array, cadera: float, hombros: float) -> void:
	# hueso, el que se corrige, cuanto queda del giro y cuanto de la inclinacion a los costados (casi nada: es lo que de atras se ve como un oscileo)
	for z: Array in [["Pelvis", "Pelvis", cadera, LADEO, ["Spine", "L Thigh", "R Thigh"]], ["Spine2", "Spine", hombros, 0.0, ["Neck"]], ["Head", "Neck", 0.3, 0.0, []]]:
		var b := _b(z[0])
		var m := _b(z[1])
		var ref := sk.get_bone_global_rest(b).basis.get_rotation_quaternion().inverse()
		var giros := []
		var med := Vector3.ZERO
		for i in N:
			_pon(pose[i])
			var g := Basis(sk.get_bone_global_pose(b).basis.get_rotation_quaternion() * ref).get_euler(EULER_ORDER_YXZ)
			giros.append(g)
			med += g / N
		for i in N:
			_pon(pose[i])
			var g: Vector3 = giros[i]
			var q := Vector3(g.x, med.y + (g.y - med.y) * z[2], (g.z - med.z) * z[3])
			var corr := Quaternion(Basis.from_euler(q, EULER_ORDER_YXZ)) * Quaternion(Basis.from_euler(g, EULER_ORDER_YXZ)).inverse()
			var antes := {}
			for n: String in z[4]: antes[n] = _g(n).basis.get_rotation_quaternion()
			var pa := sk.get_bone_parent(m)
			var pq := sk.get_bone_global_pose(pa).basis.get_rotation_quaternion() if pa >= 0 else Quaternion()
			pose[i].get_or_add(m, [null, null])[0] = (pq.inverse() * corr * sk.get_bone_global_pose(m).basis.get_rotation_quaternion()).normalized()
			_pon(pose[i])
			for n: String in z[4]:
				var h2 := sk.get_bone_global_pose(sk.get_bone_parent(_b(n))).basis.get_rotation_quaternion()
				pose[i].get_or_add(_b(n), [null, null])[0] = (h2.inverse() * antes[n]).normalized()


## El pie va para atras (con eso alcanza para saber que esta apoyado).
func _baja(c: Array, i: int, v: float, T: float) -> bool:
	var p: Array = c[posmod(i - 1, N)]
	var r: Array = c[(i + 1) % N]
	var k := 0 if c[i][0].y < c[i][1].y else 1
	return (p[k].z - r[k].z) * N / T * 0.5 > v * 0.35


## Dobla cadera y rodilla para que el tobillo quede en su lugar; el pie conserva su giro.
func _pierna(p: Dictionary, s: String, fin: Vector3, giro: Quaternion) -> bool:
	var m := _b(s + " Thigh")
	var c := _b(s + " Calf")
	var f := _b(s + " Foot")
	var A := sk.get_bone_global_pose(m).origin
	var B := sk.get_bone_global_pose(c).origin
	var C := sk.get_bone_global_pose(f).origin
	var l1 := A.distance_to(B)
	var l2 := B.distance_to(C)
	var largo := A.distance_to(fin)
	var tope := (l1 + l2) * 0.996
	var dir := (fin - A).normalized()
	var d := minf(largo, tope)
	var polo := B - A - dir * (B - A).dot(dir)
	if polo.length() < 0.01: polo = Vector3.BACK - dir * dir.z
	polo = polo.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var B2 := A + dir * x + polo * sqrt(maxf(l1 * l1 - x * x, 0.0))
	var C2 := A + dir * d
	var gm := Quaternion((B - A).normalized(), (B2 - A).normalized()) * sk.get_bone_global_pose(m).basis.get_rotation_quaternion()
	var gc := Quaternion((C - B).normalized(), (C2 - B2).normalized()) * sk.get_bone_global_pose(c).basis.get_rotation_quaternion()
	var pm := sk.get_bone_global_pose(sk.get_bone_parent(m)).basis.get_rotation_quaternion()
	p[m][0] = (pm.inverse() * gm).normalized()
	p[c][0] = (gm.inverse() * gc).normalized()
	p[f][0] = (gc.inverse() * giro).normalized()
	return largo <= tope

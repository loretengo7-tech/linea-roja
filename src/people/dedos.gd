class_name Dedos
extends SkeletonModifier3D
## Manos vivas. Con las manos libres, cada falange sigue un movimiento de Handcraft (tools/estilo/manos.py), mas o menos cerrada segun lo que hace el cuerpo,
## y la muñeca tiene peso: se atrasa cuando el brazo se mueve y arrastra a los dedos. Con algo en la mano, armas o volante no toca nada mas que la punta de los dedos.

const RUTA := "res://assets/anime/manos.json"
## animacion -> [toma, cuanto se cierra la mano, cuanto se afloja la muñeca]
const DE := {
	"idle": ["Rest", 0.24, 1.0], "idle2": ["Rest", 0.24, 1.0], "wait": ["Fidget", 0.20, 1.0], "listen": ["Rest", 0.35, 0.8], "yawn": ["Rest", 0.3, 0.5],
	"stroll": ["Rest", 0.35, 1.0], "walk": ["Rest", 0.38, 1.0], "walk_slow": ["Rest", 0.32, 1.0], "walk_fast": ["Rest", 0.45, 1.0], "u_walk_f": ["Rest", 0.38, 1.0],
	"run": ["Rest", 0.85, 0.7], "run_slow": ["Rest", 0.75, 0.7], "sprint": ["Rest", 0.95, 0.5], "u_jog_f": ["Rest", 0.75, 0.7], "u_jog": ["Rest", 0.75, 0.7], "n_walk": ["Rest", 0.38, 1.0], "n_jog": ["Rest", 0.75, 0.7], "n_sprint": ["Rest", 0.90, 0.5], "u_sprint": ["Rest", 0.90, 0.5],
	"talk": ["Rest", 0.12, 0.8], "talk2": ["Rest", 0.20, 1.0], "tale": ["Rest", 0.10, 1.0], "shrug": ["Rest", 0.05, 0.6], "wave": ["Wave", 0.08, 1.0], "laugh": ["Rest", 0.4, 0.6],
	"dance": ["Ripple", 0.1, 1.0], "dance2": ["Fan", 0.1, 1.0], "dance3": ["Ripple", 0.1, 1.0], "dance4": ["Ripple", 0.2, 0.8], "dance5": ["Fan", 0.2, 0.8], "groove": ["Rest", 0.35, 1.0],
	"u_idle": ["Rest", 0.24, 1.0], "u_walk": ["Rest", 0.42, 1.0], "u_talk": ["Rest", 0.12, 0.8], "u_yes": ["Rest", 0.28, 0.8], "u_no": ["Rest", 0.28, 0.8], "u_crouch": ["Rest", 0.4, 0.6], "u_crouch_walk": ["Rest", 0.45, 0.6],
	"idle_L": ["Rest", 0.24, 1.0], "idle_R": ["Rest", 0.24, 1.0], "walk_L": ["Rest", 0.38, 1.0], "walk_R": ["Rest", 0.38, 1.0],      # la mano que va tomada queda afuera en _que
	"sit": ["Rest", 0.10, 0.0], "sit_relax": ["Rest", 0.18, 0.2], "sit_down": ["Rest", 0.2, 0.3], "stand_up": ["Rest", 0.3, 0.5], "jump": ["Rest", 0.4, 0.6], "u_jump": ["Rest", 0.4, 0.6], "u_air": ["Rest", 0.15, 0.6], "u_land": ["Rest", 0.35, 0.6]}
const CIERRE := [0.50, 0.85, 0.60]      ## radianes que suma cada falange con la mano cerrada del todo
const POR_DEDO := [0.10, 0.80, 0.95, 1.08, 1.22]      ## el meñique se cierra mas que el indice
const PULGAR := [Vector3(0.84, 0.36, 0.40), Vector3(0.95, 0.10, 0.28), Vector3(0.96, 0.00, 0.28)]      ## falanges del pulgar en reposo
const PUNO := [Vector3(0.72, 0.28, 0.63), Vector3(0.80, -0.30, 0.52), Vector3(0.55, -0.72, 0.42)]      ## y con la mano cerrada
const TOPE := 0.42

static var _datos := {}

var human: Human
var gesto := {"L": "", "R": ""}      ## toma pedida a mano para ese lado (por ejemplo "Two"); vacio = la que toque
var momento := {"L": -1.0, "R": -1.0}      ## de 0 a 1: deja quieta la toma pedida en ese punto; -1 = corre
var _m := {}
var _t := 0.0


static func en(h: Human) -> Dedos:
	if _datos.is_empty():
		_datos = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	var d := Dedos.new()
	d.human = h
	d._t = randf() * 9.0
	var sk := h.skeleton
	for l: String in ["L", "R"]:
		var m := sk.find_bone("Bip01 %s Hand" % l)
		var g := []
		for n in 5:
			var f: Array[int] = [sk.find_bone("Bip01 %s Finger%d" % [l, n]), sk.find_bone("Bip01 %s Finger%d1" % [l, n])]
			if m < 0 or f[0] < 0 or f[1] < 0:
				d.free()
				return null
			var punta := sk.find_bone("Bip01 %s Finger%d2" % [l, n])
			if punta >= 0:
				f.append(punta)
			g.append(f)
		var inv := sk.get_bone_global_rest(m).affine_inverse()
		var o := func(b: int) -> Vector3: return inv * sk.get_bone_global_rest(b).origin
		var f: Vector3 = (o.call(g[2][0]) as Vector3).normalized()
		var s: Vector3 = (o.call(g[1][0]) as Vector3) - (o.call(g[4][0]) as Vector3)
		s = (s - f * s.dot(f)).normalized()
		d._m[l] = {"mano": m, "d": g, "ejes": Basis(f, s, s.cross(f) * (1.0 if l == "R" else -1.0)), "peso": 0.0, "toma": "", "va": [], "cierre": 0.0, "suelta": 0.0, "pos": Vector3.INF, "vel": Vector3.ZERO, "dobla": Vector2.ZERO, "giro": Vector2.ZERO}
	sk.add_child(d)
	return d


func _que(l: String) -> Array:
	if gesto[l] != "":
		return [gesto[l], 0.0, 0.4]
	if human.prop_id != "" or human.hold != null or human.carry or human.hand == l:
		return []
	return DE.get(human.current, [])


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(human):
		return
	_t += dt
	for l: String in _m:
		var x: Dictionary = _m[l]
		var que := _que(l)
		if not que.is_empty():
			x.toma = que[0]
		var va := 1.0 - exp(-dt * 6.0)
		x.peso = move_toward(x.peso, 0.0 if que.is_empty() else 1.0, dt * 4.0)
		x.cierre = lerpf(x.cierre, 0.0 if que.is_empty() else que[1], va)
		x.suelta = lerpf(x.suelta, 0.0 if que.is_empty() else que[2], va)
		_muneca(sk, x, dt)
		if x.peso > 0.001 and x.toma != "":
			_mano(sk, l, x, dt)
		else:
			x.va = []
		_puntas(sk, x)


## La muñeca es un resorte: el brazo la lleva y ella llega un poco despues.
func _muneca(sk: Skeleton3D, x: Dictionary, dt: float) -> void:
	var g := sk.get_bone_global_pose(x.mano)
	if dt <= 0.0 or (x.pos as Vector3) == Vector3.INF:
		x.pos = g.origin
		return
	var v := ((g.origin - (x.pos as Vector3)) / dt).limit_length(6.0)
	x.pos = g.origin
	x.vel = (x.vel as Vector3).lerp(v, 1.0 - exp(-dt * 18.0))
	var e: Basis = g.basis.orthonormalized() * (x.ejes as Basis)
	var quiere := Vector2(-(x.vel as Vector3).dot(e.z), -(x.vel as Vector3).dot(e.y) * 0.5) * 0.26      # x: hacia la palma, y: hacia el pulgar
	quiere.x += 0.10 + 0.05 * sin(_t * 1.1 + float(x.mano))      # en reposo cae apenas
	var paso := minf(dt, 0.033)
	x.giro += ((quiere - (x.dobla as Vector2)) * 170.0 - (x.giro as Vector2) * 15.0) * paso
	x.dobla = ((x.dobla as Vector2) + (x.giro as Vector2) * paso).clampf(-TOPE, TOPE)
	var k: float = x.suelta * x.peso
	if k > 0.001:
		var ba: Basis = Basis(e.y, -(x.dobla as Vector2).x * k * signf(e.determinant())) * Basis(e.z, (x.dobla as Vector2).y * k * signf(e.determinant()))
		var padre := sk.get_bone_global_pose(sk.get_bone_parent(x.mano)).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(x.mano, (padre.inverse() * (ba * g.basis).get_rotation_quaternion()).normalized())


func _mano(sk: Skeleton3D, l: String, x: Dictionary, dt: float) -> void:
	var a: Dictionary = _datos.tomas[x.toma]
	var q := fmod((_t + (0.0 if l == "R" else 2.3)) * float(_datos.fps), float(a.n))      # las dos manos no van a la vez
	if momento[l] >= 0.0 and gesto[l] != "":
		q = momento[l] * (float(a.n) - 1.001)
	var i := int(q) * 45
	var j := (int(q) + 1) % int(a.n) * 45
	var c := q - floorf(q)
	var nuevo: bool = x.va.is_empty()
	var hand := sk.get_bone_global_pose(x.mano).basis.get_rotation_quaternion()
	var arrastre: float = clampf((x.giro as Vector2).x * 0.035, -0.16, 0.16)      # los dedos llegan despues que la muñeca
	for n in 5:
		var arriba := hand
		var recto := Vector3.ZERO
		var huesos: Array[int] = x.d[n]
		var suma := 0.0
		var vivo := sin(_t * (0.7 + n * 0.13) + n * 1.9 + (0.0 if l == "R" else 2.0)) * 0.05
		for z in 3:
			var k := (n * 3 + z) * 3
			var p := Vector3(a.d[i + k], a.d[i + k + 1], a.d[i + k + 2]).lerp(Vector3(a.d[j + k], a.d[j + k + 1], a.d[j + k + 2]), c)
			suma += (x.cierre * CIERRE[z] + vivo + arrastre) * POR_DEDO[n]
			if n == 0 and gesto[l] == "":      # el pulgar descansa junto a la palma y, al cerrar, cruza por delante de los dedos
				p = (p.normalized()).lerp(PULGAR[z].lerp(PUNO[z], x.cierre), 0.8)
			p = Vector3(p.x * cos(suma) - p.z * sin(suma), p.y * (1.0 - 0.5 * minf(suma, 1.0)), p.x * sin(suma) + p.z * cos(suma))
			if nuevo:
				x.va.append(p)
			p = (x.va[n * 3 + z] as Vector3).lerp(p, 1.0 - exp(-dt * 10.0))      # sin saltos al cambiar de gesto
			x.va[n * 3 + z] = p
			if z >= huesos.size():
				continue
			if z == 1 and huesos.size() == 2:      # sin punta articulada: la segunda falange apunta entre las dos
				p = p.normalized() + Vector3(a.d[i + k + 3], a.d[i + k + 4], a.d[i + k + 5]).normalized() * 0.8
			var b := huesos[z]
			var rep := sk.get_bone_rest(b).basis.get_rotation_quaternion()
			recto = sk.get_bone_rest(huesos[z + 1]).origin.normalized() if z + 1 < huesos.size() else rep.inverse() * recto      # la ultima sigue la linea de la anterior
			var base := arriba * rep
			var giro := Quaternion((base * recto).normalized(), (hand * ((x.ejes as Basis) * p)).normalized())
			var loc := (arriba.inverse() * giro * base).normalized()
			loc = sk.get_bone_pose_rotation(b).slerp(loc, x.peso)
			sk.set_bone_pose_rotation(b, loc)
			arriba = (arriba * loc).normalized()


## Las animaciones no conocen la punta de los dedos: cuando ellas mandan, se dobla con la falange de al lado.
func _puntas(sk: Skeleton3D, x: Dictionary) -> void:
	if x.peso > 0.999:
		return
	for h: Array[int] in x.d:
		if h.size() < 3:
			continue
		var giro := sk.get_bone_rest(h[1]).basis.get_rotation_quaternion().inverse() * sk.get_bone_pose_rotation(h[1])
		var loc := sk.get_bone_rest(h[2]).basis.get_rotation_quaternion() * Quaternion.IDENTITY.slerp(giro, 0.6)
		sk.set_bone_pose_rotation(h[2], loc.slerp(sk.get_bone_pose_rotation(h[2]), x.peso))

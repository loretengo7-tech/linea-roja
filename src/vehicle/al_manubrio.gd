class_name AlManubrio
extends AlVolante
## Quien maneja una moto: la cadera en el asiento, el cuerpo echado hacia adelante lo que pida el manubrio, las dos manos cerradas en los
## puños (que giran con la horquilla), las rodillas contra el tanque y los pies en los apoyapies. Las medidas de cada moto salen de su propia
## malla (tools/motos.py) y estan en assets/models/traffic.json: puno [x, y, z, dy, dz, radio], silla [alto, z], pie [x, y, z].

const HUECO := 0.105           ## de la articulacion de la cadera al asiento
const SUELA := 0.030           ## de la punta del pie a la suela
var quien: Human
var medidas := {}
var gira := 0.0                ## la direccion, en radianes: positivo dobla a la izquierda
var ladeado := 0.0             ## lo que se acuesta la moto: la cabeza se queda mas derecha
var ojo := Vector3.INF         ## donde estan los ojos, en el espacio de la moto
var lejos := 45.0              ## mas alla no se nota
var _inclina := INF
var _apoyos := {}


static func en_moto(h: Human, de: Node3D, id: String) -> AlManubrio:
	var i := TrafficKit.info(id)
	if not i.has("puno") or h.skeleton == null: return null
	for n in h.skeleton.get_children():
		if n is AlManubrio: return n.monta(de, i)
	var m := AlManubrio.new()
	m.quien = h
	var sk := h.skeleton
	for l: String in ["L", "R"]:
		for n: String in ["UpperArm", "Forearm", "Hand", "Thigh", "Calf", "Foot", "Toe0", "Finger1", "Finger4"]:
			m._b[l + n] = sk.find_bone("Bip01 %s %s" % [l, n])
			if m._b[l + n] < 0:
				m.free()
				return null
		for n in 5:
			for z in 3: m._b[l + "Finger%d%s" % [n, str(z) if z else ""]] = sk.find_bone("Bip01 %s Finger%d%s" % [l, n, str(z) if z else ""])
	m._b.cadera = sk.find_bone("Bip01 Pelvis")
	m._b.cuello = sk.find_bone("Bip01 Neck")
	m._b.cabeza = sk.find_bone("Bip01 Head")
	m._b.espalda = []
	for n: String in ["Spine", "Spine1", "Spine2"]:
		if sk.find_bone("Bip01 " + n) >= 0: m._b.espalda.append(sk.find_bone("Bip01 " + n))
	sk.add_child(m)
	sk.move_child(m, 0)
	return m.monta(de, i)


func monta(de: Node3D, i: Dictionary) -> AlManubrio:
	if medidas != i:
		medidas = i
		_agarre.clear()
		_inclina = INF
	auto = de
	return self


## Direccion: la vuelta alrededor de la columna, que esta echada para atras.
static func columna(i: Dictionary, ang: float) -> Transform3D:
	var o := Vector3(i.eje[0], i.eje[1], i.eje[2])
	var r := deg_to_rad(float(i.eje[3]))
	var b := Basis(Vector3(0, cos(r), sin(r)).normalized(), ang)
	return Transform3D(b, o - b * o)


func _falta(q: Vector3) -> float: return Vector2(q.x, q.y).length() - radio      # el puño es un caño, no un aro


## Dobla el codo o la rodilla hacia donde corresponde sin mover la mano ni el pie.
static func _codo(sk: Skeleton3D, a: int, b: int, c: int, polo: Vector3) -> void:
	var s := sk.get_bone_global_pose(a).origin
	var e := (sk.get_bone_global_pose(c).origin - s).normalized()
	var t := sk.get_bone_global_pose(c)
	var va := sk.get_bone_global_pose(b).origin - s
	va -= e * va.dot(e)
	var q := polo - e * polo.dot(e)
	if va.length() < 0.004 or q.length() < 0.01: return
	var p := sk.get_bone_global_pose(a)
	sk.set_bone_global_pose(a, Transform3D(Basis(e, va.normalized().signed_angle_to(q.normalized(), e)) * p.basis, p.origin))
	sk.set_bone_global_pose(c, Transform3D(t.basis, sk.get_bone_global_pose(c).origin))


func _rota(sk: Skeleton3D, hueso: int, eje: Vector3, ang: float) -> void:
	var t := sk.get_bone_global_pose(hueso)
	sk.set_bone_global_pose(hueso, Transform3D(Basis(eje, ang) * t.basis, t.origin))


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(auto) or not auto.is_inside_tree() or not is_instance_valid(quien) or quien.current != "ride": return
	var cam := get_viewport().get_camera_3d()
	if cam and not sin_cabeza and cam.global_position.distance_squared_to(auto.global_position) > lejos * lejos: return
	var va := auto.global_transform.affine_inverse() * sk.global_transform
	var inv := va.affine_inverse()
	var esc := inv.basis.x.length()
	var der := inv.basis.x.normalized()
	var adel := -inv.basis.z.normalized()
	var arr := inv.basis.y.normalized()
	var col := columna(medidas, gira)
	var pu: Array = medidas.puno
	# --- cadera en el asiento
	var medio := (sk.get_bone_global_pose(_b.LThigh).origin + sk.get_bone_global_pose(_b.RThigh).origin) * 0.5
	var lugar := inv * Vector3(0, float(medidas.silla[0]) + HUECO, float(medidas.silla[1]))
	var cad := sk.get_bone_global_pose(_b.cadera)
	cad.origin += lugar - medio
	sk.set_bone_global_pose(_b.cadera, cad)
	# --- cuanto se echa hacia adelante: lo que haga falta para que los brazos lleguen con el codo doblado
	var brazo := sk.get_bone_global_pose(_b.RUpperArm).origin.distance_to(sk.get_bone_global_pose(_b.RForearm).origin) + sk.get_bone_global_pose(_b.RForearm).origin.distance_to(sk.get_bone_global_pose(_b.RHand).origin)
	var meta := inv * Vector3(0, pu[1], pu[2])
	var hombro := func() -> Vector3: return (sk.get_bone_global_pose(_b.LUpperArm).origin + sk.get_bone_global_pose(_b.RUpperArm).origin) * 0.5
	var busca := brazo * 0.80
	if not is_finite(_inclina):
		var h: Vector3 = hombro.call() - lugar
		_inclina = 0.0
		for n in 30:
			if (lugar + h.rotated(der, -_inclina)).distance_to(meta) <= busca: break
			_inclina += 0.045
	var a := _inclina
	_rota(sk, _b.cadera, der, -a * 0.45)
	cad = sk.get_bone_global_pose(_b.cadera)
	cad.origin += lugar - (sk.get_bone_global_pose(_b.LThigh).origin + sk.get_bone_global_pose(_b.RThigh).origin) * 0.5
	sk.set_bone_global_pose(_b.cadera, cad)
	for h: int in _b.espalda:
		_rota(sk, h, der, -a * 0.55 / _b.espalda.size())
		_rota(sk, h, arr, gira * 0.7 / _b.espalda.size())      # los hombros acompañan al manubrio
	if quien.prenda: quien.prenda.recuesta(-a * 0.45 * signf(der.x), lugar)
	var falta: float = hombro.call().distance_to(meta) - busca
	for l: String in ["L", "R"]:      # y que llegue tambien la mano que queda mas lejos
		falta = maxf(falta, sk.get_bone_global_pose(_b[l + "UpperArm"]).origin.distance_to(inv * (col * Vector3((-1.0 if l == "L" else 1.0) * float(pu[0]), pu[1], pu[2]))) - brazo * 0.88)
	_inclina = clampf(_inclina + clampf(falta / (0.45 * esc), -0.2, 0.2) * minf(dt * 8.0, 0.5), -0.25, 1.20)
	# --- la vista al frente, y mas derecha que la moto en la curva
	var mira := a * 0.80 + 0.05
	_rota(sk, _b.cuello, arr, -gira * 0.5)
	_rota(sk, _b.cuello, der, mira * 0.42)
	_rota(sk, _b.cabeza, der, mira * 0.58)
	_rota(sk, _b.cabeza, adel, ladeado * 0.55)
	var cz := va * sk.get_bone_global_pose(_b.cabeza).origin
	ojo = cz + Vector3(0, 0.075, 0.0)
	# --- piernas
	var pi: Array = medidas.pie
	for l: String in ["L", "R"]:
		var s := -1.0 if l == "L" else 1.0
		var pie: int = _b[l + "Foot"]
		var punta: int = _b[l + "Toe0"]
		if not _apoyos.has(l):      # como apoya el pie parado, en el marco de la persona
			_apoyos[l] = [va.basis.orthonormalized() * sk.get_bone_global_rest(pie).basis.orthonormalized(), va.basis * (sk.get_bone_global_rest(punta).origin - sk.get_bone_global_rest(pie).origin)]
		var baja := Basis(Vector3.UP, -s * 0.10) * Basis(Vector3.RIGHT, 0.10 if a < 0.35 else -0.12)
		var q: Vector3 = baja * (_apoyos[l][1] as Vector3)
		var en := Vector3(s * (float(pi[0]) - 0.005), float(pi[1]) + SUELA, float(pi[2])) - q * 0.86
		var b := (inv.basis.orthonormalized() * baja * (_apoyos[l][0] as Basis)).scaled(sk.get_bone_global_pose(pie).basis.get_scale())
		Pies.pierna(sk, _b[l + "Thigh"], _b[l + "Calf"], pie, Transform3D(b, inv * en))
		_codo(sk, _b[l + "Thigh"], _b[l + "Calf"], pie, adel * 0.9 + arr * 0.5 + der * s * float(medidas.get("abre", 0.30)))
	# --- manos
	radio = pu[5]
	for l: String in ["L", "R"]:
		var s := -1.0 if l == "L" else 1.0
		var mano: int = _b[l + "Hand"]
		var t := sk.get_bone_global_pose(mano)
		var w := (inv.basis * (col.basis * Vector3(s, pu[3], pu[4]))).normalized()      # a lo largo del puño, hacia afuera
		var p := inv * (col * Vector3(s * float(pu[0]), pu[1], pu[2]))
		var f := (adel - w * adel.dot(w)).normalized()
		var u := w.cross(f) * (1.0 if w.cross(f).dot(arr) > 0.0 else -1.0)
		var cano := Transform3D(Basis(f * esc, u * esc, f.cross(u) * esc), p)
		var f1 := sk.get_bone_global_pose(_b[l + "Finger1"]).origin
		var f4 := sk.get_bone_global_pose(_b[l + "Finger4"]).origin
		var pal := (f1 + f4) * 0.5 - t.origin
		var gi := Basis((_marco(f * 0.86 - u * 0.42, -w) * _marco(pal, f1 - f4).inverse()).get_rotation_quaternion())
		var fin := Transform3D(gi * t.basis, p + (u * 0.93 + f * 0.36) * (radio + PALMA) * esc - gi * pal)
		sk.set_bone_global_pose(mano, fin)
		_de = [aro, radio, grosor]
		_cierra(sk, l, cano, -w, -f, (-u * 0.8 - w * 0.4).normalized())
		sk.set_bone_global_pose(mano, t)
		_alcanza(sk, l, fin.origin)
		Pies.pierna(sk, _b[l + "UpperArm"], _b[l + "Forearm"], mano, fin)
		_codo(sk, _b[l + "UpperArm"], _b[l + "Forearm"], mano, der * s * 0.8 - arr * 0.75 - adel * 0.1)
		corto[l] = sk.get_bone_global_pose(mano).origin.distance_to(fin.origin) / esc
	if sin_cabeza: sk.set_bone_pose_scale(_b.cabeza, Vector3.ONE * 0.02)

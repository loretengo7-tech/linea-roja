class_name AlVolante
extends SkeletonModifier3D
## Las manos de quien maneja van agarradas al aro y giran con el, sin soltarlo ni resbalar. En la vista de adentro la cabeza se achica para no tapar la camara.

const TOPE := [1.35, 1.65, 1.10]      ## lo mas que dobla cada falange si no encuentra nada
const CORTA := [0.95, 1.45, 0.0]      ## la gente de la calle tiene dos falanges por dedo: el puño ya cerrado
const DEDO := 0.0075            ## medio grosor de un dedo y de la palma, en metros
const GORDO := 0.0090
const PALMA := 0.012
const APOYA := 0.072            ## de la articulacion de la cadera al almohadon, que cede un poco
var aro: Transform3D            ## centro del volante y su eje (z hacia quien maneja), en el espacio del auto
var radio := 0.178             ## hasta el medio del aro
var grosor := Vector2(0.0145, 0.0155)      ## medio ancho y medio fondo del aro: los dedos cierran hasta tocarlo
var giro := 0.0                 ## radianes
var sin_cabeza := false
var cuello_en := Vector3.INF    ## donde tiene que quedar el cuello para que la camara este en los ojos
var auto: Node3D
var _b := {}
var _acomoda := 0.8
var ultimo: Array = []          ## donde quedaron las dos manos, en el espacio del auto (para las pruebas)


## La butaca y el piso, medidos: {"perfil": [(z, alto del almohadon)...] de atras para adelante, "piso": alto, "pedal": z donde terminan los pies}
var asiento := {}
var recostado := 0.0           ## el torso, para atras: con la camara en los ojos no se tiene que ver el cuello de la ropa
var recuesta := 0.0             ## cuanto se inclino la cadera: la pollera lo necesita (Prenda)
var hundido := 0.0              ## cuanto se mete una pierna en la butaca, en metros (para las pruebas)
var _piernas: Array = []        ## [cadera, angulo del muslo, angulo de la canilla]


func _suelo(z: float) -> float:
	return apoyo(asiento, z)


static func apoyo(asi: Dictionary, z: float) -> float:
	var p: Array = asi.perfil
	if z > p[0].x: return p[0].y
	for i in range(1, p.size()):
		if z >= p[i].x: return lerpf(p[i - 1].y, p[i].y, (p[i - 1].x - z) / maxf(p[i - 1].x - p[i].x, 0.0001))
	return asi.piso


## Cuanto queda libre (negativo: metido) entre un tramo de pierna y lo que tiene debajo.
func _libre(de: Vector2, a: Vector2, g0: float, g1: float, desde: float) -> float:
	var m := INF
	for i in 9:
		var t := lerpf(desde, 1.0, i / 8.0)
		var q := de.lerp(a, t)
		m = minf(m, q.y - _suelo(q.x) - lerpf(g0, g1, t))
	return m


## Los muslos van sobre el almohadon, las rodillas pasan el borde y los pies bajan hasta el piso o los pedales, lo mas natural que
## permita el largo de las piernas. Se prueban los dos angulos y se queda con el mejor; se calcula una vez por asiento.
func _busca(h: Vector2, l1: float, l2: float) -> Array:
	var mejor := [0.0, -0.9]
	var gana := INF
	for i in 34:
		var am := -0.35 + i * 0.05
		var k := h + Vector2(-cos(am), sin(am)) * l1
		var peor := minf(_libre(h, k, 0.075, 0.058, 0.3), 0.0)
		for n in 34:
			var ac := -1.45 + n * 0.06
			if ac > am: break
			var f := k + Vector2(-cos(ac), sin(ac)) * l2
			var mal := -peor - minf(_libre(k, f, 0.055, 0.045, 0.0), 0.0) + maxf(float(asiento.piso) + 0.075 - f.y, 0.0) + maxf(float(asiento.pedal) - f.x, 0.0)
			var costo := mal * 30.0 + (f.y - float(asiento.piso)) + maxf(am, 0.0) * 0.10
			if costo < gana:
				gana = costo
				mejor = [am, ac]
	return mejor


func _sienta(sk: Skeleton3D) -> void:
	var va := auto.global_transform.affine_inverse() * sk.global_transform
	var inv := va.affine_inverse()
	hundido = 0.0
	# La cadera se recuesta con la butaca: asi la ropa acompaña a los muslos y los sigue cubriendo
	if not _piernas.is_empty() and int(_b.cadera) >= 0 and int(_b.cintura) >= 0:
		var h0 := va * sk.get_bone_global_pose(_b.LThigh).origin
		var k0 := va * sk.get_bone_global_pose(_b.LCalf).origin
		var sube := float(_piernas[1]) - atan2(k0.y - h0.y, h0.z - k0.z)
		var cin := sk.get_bone_global_pose(_b.cintura)
		var cad := sk.get_bone_global_pose(_b.cadera)
		recuesta = sube
		var medio := (sk.get_bone_global_pose(_b.LThigh).origin + sk.get_bone_global_pose(_b.RThigh).origin) * 0.5
		var r := Basis((inv.basis * Vector3.RIGHT).normalized(), sube)      # gira en las articulaciones: las piernas no se corren de lugar
		sk.set_bone_global_pose(_b.cadera, Transform3D(r * cad.basis, medio + r * (cad.origin - medio)))
		var quien := auto.get("driver") as Human
		if quien and quien.prenda: quien.prenda.recuesta(sube * signf((inv.basis * Vector3.RIGHT).x), medio)
		sk.set_bone_global_pose(_b.cintura, Transform3D(Basis((inv.basis * Vector3.RIGHT).normalized(), sube * 0.25 + (recostado if sin_cabeza else 0.0)) * cin.basis, sk.get_bone_global_pose(_b.cintura).origin))
	for l: String in ["L", "R"]:
		var m: int = _b[l + "Thigh"]
		var c: int = _b[l + "Calf"]
		var p: int = _b[l + "Foot"]
		var h := va * sk.get_bone_global_pose(m).origin
		var k := va * sk.get_bone_global_pose(c).origin
		var f := va * sk.get_bone_global_pose(p).origin
		var hh := Vector2(h.z, h.y)
		if l == "L" and (_piernas.is_empty() or hh.distance_to(_piernas[0]) > 0.006): _piernas = [hh] + _busca(hh, h.distance_to(k), k.distance_to(f))
		var am: float = _piernas[1]
		var ac: float = _piernas[2]
		var abre := (k.x - h.x) / maxf(h.distance_to(k), 0.01)      # lo que ya abria la pose
		var dm := Vector3(abre, sin(am), -cos(am)).normalized()
		var dc := Vector3(0, sin(ac), -cos(ac))
		_gira(sk, m, inv.basis * (k - h), inv.basis * dm)
		_gira(sk, c, sk.get_bone_global_pose(p).origin - sk.get_bone_global_pose(c).origin, inv.basis * dc)
		if int(_b[l + "Toe0"]) >= 0:      # el pie, apoyado: un poco levantado, como sobre el pedal
			_gira(sk, p, sk.get_bone_global_pose(_b[l + "Toe0"]).origin - sk.get_bone_global_pose(p).origin, inv.basis * Vector3(0, 0.05, -1.0))
		var kk := va * sk.get_bone_global_pose(c).origin
		var ff := va * sk.get_bone_global_pose(p).origin
		hundido = maxf(hundido, -minf(_libre(hh, Vector2(kk.z, kk.y), 0.060, 0.045, 0.3), _libre(Vector2(kk.z, kk.y), Vector2(ff.z, ff.y), 0.045, 0.030, 0.0)))
	if sin_cabeza:
		var yo := auto.get("driver") as Human
		var c0 := (sk.get_bone_global_pose(_b.LThigh).origin + sk.get_bone_global_pose(_b.RThigh).origin) * 0.5
		var c1 := (sk.get_bone_global_pose(_b.LCalf).origin + sk.get_bone_global_pose(_b.RCalf).origin) * 0.5
		if yo: yo.desde_sus_ojos(c0, c1 - c0)


static func _gira(sk: Skeleton3D, hueso: int, de: Vector3, a: Vector3) -> void:
	var t := sk.get_bone_global_pose(hueso)
	sk.set_bone_global_pose(hueso, Transform3D(Basis(Quaternion(de.normalized(), a.normalized())) * t.basis, t.origin))


static func en(h: Human, de: Node3D) -> AlVolante:
	var m := AlVolante.new()
	m.auto = de
	for l: String in ["L", "R"]:
		for n: String in ["UpperArm", "Forearm", "Hand"]:
			m._b[l + n] = h.skeleton.find_bone("Bip01 %s %s" % [l, n])
			if m._b[l + n] < 0:
				m.free()
				return null
		for n in 5:
			for z in 3: m._b[l + "Finger%d%s" % [n, str(z) if z else ""]] = h.skeleton.find_bone("Bip01 %s Finger%d%s" % [l, n, str(z) if z else ""])
		if m._b[l + "Finger1"] < 0 or m._b[l + "Finger4"] < 0:
			m.free()
			return null
		for n: String in ["Thigh", "Calf", "Foot", "Toe0"]: m._b[l + n] = h.skeleton.find_bone("Bip01 %s %s" % [l, n])
	m._b.cadera = h.skeleton.find_bone("Bip01 Pelvis")
	m._b.cintura = h.skeleton.find_bone("Bip01 Spine")
	m._b.cuello = h.skeleton.find_bone("Bip01 Neck")
	m._b.cabeza = h.skeleton.find_bone("Bip01 Head")      # se achica la cabeza y no el cuello: los hombros cuelgan del cuello
	h.skeleton.add_child(m)
	h.skeleton.move_child(m, 0)
	return m


static func _marco(adelante: Vector3, costado: Vector3) -> Basis:
	var f := adelante.normalized()
	var s := (costado - f * costado.dot(f)).normalized()
	return Basis(f, s, f.cross(s))


## Quien es bajo no llega: lo que falta lo da el brazo. Desde adentro puede dar mas (no se ve el hombro) y el cuerpo queda
## siempre detras de la camara: si se lo arrima al volante, se le mira por adentro del escote.
func _alcanza(sk: Skeleton3D, l: String, meta: Vector3) -> void:
	var h := sk.get_bone_global_pose(_b[l + "UpperArm"]).origin
	var c := sk.get_bone_global_pose(_b[l + "Forearm"]).origin
	var largo := h.distance_to(c) + c.distance_to(sk.get_bone_global_pose(_b[l + "Hand"]).origin)
	var pide := h.distance_to(meta) / (largo * 0.97)
	if pide <= 1.0: return
	var cabe := 1.18 if sin_cabeza else 1.12
	if sin_cabeza and pide > cabe:      # y el hombro acompaña: queda detras de la camara, no se ve
		var ho := sk.get_bone_global_pose(_b[l + "UpperArm"])
		ho.origin += (meta - h).normalized() * (pide - cabe) * largo
		sk.set_bone_global_pose(_b[l + "UpperArm"], ho)
	for n: String in ["Forearm", "Hand"]: sk.set_bone_pose_position(_b[l + n], sk.get_bone_pose_position(_b[l + n]) * minf(pide, cabe))


## Cuanto falta para tocar el aro (negativo: adentro). `q` en el espacio del volante.
func _falta(q: Vector3) -> float:
	var c := Vector2(Vector2(q.x, q.y).length() - radio, q.z)
	var k := (c / grosor).length()
	return c.length() * (1.0 - 1.0 / k) if k > 0.001 else -grosor.x


## Cierra cada dedo falange por falange hasta que toca el aro. Como el aro es igual en toda la vuelta, se calcula una vez y despues se repite.
var corto := {}                 ## cuanto le falta al brazo para llegar, en metros (para las pruebas)
var _agarre := {}
var _de: Array = []
func _cierra(sk: Skeleton3D, l: String, a: Transform3D, eje: Vector3, radial: Vector3, arriba: Vector3) -> void:
	if _de != [aro, radio, grosor]:
		_de = [aro, radio, grosor]
		_agarre.clear()
	if _agarre.has(l):
		for h: int in _agarre[l]: sk.set_bone_pose_rotation(h, _agarre[l][h])
		return
	var inv := a.affine_inverse()
	var o := {}
	var corta: bool = int(_b.get(l + "Finger12", -1)) < 0
	for n in 5:
		for z in 3:
			var h: int = _b.get(l + "Finger%d%s" % [n, str(z) if z else ""], -1)
			if h >= 0: sk.set_bone_pose_rotation(h, sk.get_bone_rest(h).basis.get_rotation_quaternion())
	var lado := (sk.get_bone_global_pose(_b[l + "Finger1"]).origin - sk.get_bone_global_pose(_b[l + "Finger4"]).origin).normalized() * (1.0 if l == "R" else -1.0)
	for n in 5:
		var largo := Vector3.ZERO      # hasta la falange que sigue, en el marco del hueso
		for z in 3:
			var h: int = _b.get(l + "Finger%d%s" % [n, str(z) if z else ""], -1)
			if h < 0: continue
			var sig: int = _b.get(l + "Finger%d%d" % [n, z + 1], -1) if z < 2 else -1
			var p := sk.get_bone_global_pose(h)
			largo = sk.get_bone_rest(sig).origin if sig >= 0 else largo * 0.85
			var va := p.basis * largo
			var e := lado
			var tope: float = TOPE[z]
			var de := -0.35 if z == 0 else 0.0
			if n == 0:      # el pulgar se acuesta sobre la cara del aro que mira a quien maneja
				var meta: Vector3 = (arriba * 0.80 - radial * float([0.10, 0.50, 0.65][z]) + eje * float([0.35, 0.0, -0.15][z])).normalized()
				e = va.normalized().cross(meta)
				if e.length() < 0.01: continue
				e = e.normalized()
				tope = minf(va.angle_to(meta), 0.95)
				de = 0.0
			var gira := de
			var paso := 0.05
			if corta and n > 0:
				gira = CORTA[z]
				tope = gira
			while gira < tope:
				var libre := true
				for k: float in [0.35, 0.7, 1.0]:
					if _falta(inv * (p.origin + va.rotated(e, gira + paso) * k)) < (DEDO if n else GORDO): libre = false
				if not libre and _falta(inv * (p.origin + va.rotated(e, gira + paso))) < _falta(inv * (p.origin + va.rotated(e, gira))): break
				gira += paso
			sk.set_bone_global_pose(h, Transform3D(Basis(e, gira) * p.basis, p.origin))
			o[h] = sk.get_bone_pose_rotation(h)
	_agarre[l] = o


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or auto == null or not auto.is_inside_tree(): return
	if not asiento.is_empty(): _sienta(sk)
	if cuello_en.is_finite() and int(_b.cuello) >= 0:      # el cuerpo entero se corre, hasta que se acomoda: el cuello bajo los ojos y la cadera sobre el almohadon
		var al := auto.global_transform.affine_inverse() * sk.global_transform
		var va := al * sk.get_bone_global_pose(_b.cuello).origin
		var falta := cuello_en - va
		if int(_b.LThigh) >= 0 and not asiento.is_empty():
			var h := al * sk.get_bone_global_pose(_b.LThigh).origin
			falta.y = minf(falta.y, apoyo(asiento, h.z) + APOYA - h.y)
		var quien := auto.get("driver") as Node3D
		if quien and falta.length() > 0.004: quien.set_deferred("position", quien.position + falta)
		_acomoda -= dt
		if _acomoda <= 0.0:
			cuello_en = Vector3.INF
			_acomoda = 0.8
	var a := sk.global_transform.affine_inverse() * auto.global_transform * aro
	var eje := a.basis.z.normalized()
	var esc := a.basis.x.length()
	for l: String in ["L", "R"]:
		var mano: int = _b[l + "Hand"]
		var t := sk.get_bone_global_pose(mano)
		var base := (PI if l == "L" else 0.0) + (-0.12 if l == "L" else 0.12)      # a las nueve y cuarto
		var ang := base + giro
		var borde := a.origin + (a.basis.x.normalized() * cos(ang) + a.basis.y.normalized() * sin(ang)) * radio * esc
		var radial := (borde - a.origin).normalized()
		var arriba := eje.cross(radial) * (1.0 if l == "R" else -1.0)      # a lo largo del aro, del lado del indice
		# La palma mira al centro y apoya en el costado de afuera; los dedos pasan por detras del aro, en diagonal
		var f1 := sk.get_bone_global_pose(_b[l + "Finger1"]).origin
		var f4 := sk.get_bone_global_pose(_b[l + "Finger4"]).origin
		var va := ((f1 + f4) * 0.5 - t.origin)
		var tiene := _marco(va, f1 - f4)
		var quiere := _marco(-eje * 0.92 + radial * 0.06 + arriba * 0.32, arriba)
		var gi := Basis((quiere * tiene.inverse()).get_rotation_quaternion())
		var nudillos := borde + radial * (grosor.x + PALMA) * esc - eje * 0.004 * esc
		var meta := Transform3D(gi * t.basis, nudillos - gi * va)
		sk.set_bone_global_pose(mano, meta)      # los dedos se cierran con la mano ya en su lugar, aunque el cuerpo se este acomodando
		_cierra(sk, l, a, eje, radial, arriba)
		sk.set_bone_global_pose(mano, t)
		_alcanza(sk, l, meta.origin)
		Pies.pierna(sk, _b[l + "UpperArm"], _b[l + "Forearm"], mano, meta)
		corto[l] = sk.get_bone_global_pose(mano).origin.distance_to(meta.origin) / esc
	ultimo = [auto.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(_b.LHand).origin, auto.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(_b.RHand).origin]
	if sin_cabeza and int(_b.cabeza) >= 0:
		sk.set_bone_pose_scale(_b.cabeza, Vector3.ONE * 0.02)

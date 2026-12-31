class_name Cuerpo
extends SkeletonModifier3D
## Lo que dice el cuerpo sin gestos: respira, encoge los hombros, tiembla, se sacude al llorar o al reir, marca los acentos de su voz
## y acusa lo que escucha. Va encima de cualquier animacion, con resortes amortiguados y topes chicos: nunca da saltos.
## Solo lo llevan quienes actuan en una escena.

## incl: pecho hacia adelante · hombros: suben (+) o caen (-) · lado: se ladea · resp/ritmo: cuanto y cada cuanto respira · vivo: cuanto marca al hablar
const BASE := {"incl": 0.0, "hombros": 0.0, "lado": 0.0, "resp": 0.012, "ritmo": 0.26, "tiembla": 0.0, "solloza": 0.0, "rie": 0.0, "vivo": 1.0}
const ANIMOS := {
	"sereno": {},
	"dulce": {"lado": 0.035, "incl": 0.02, "vivo": 0.8},
	"feliz": {"incl": -0.03, "hombros": 0.06, "resp": 0.016, "ritmo": 0.34, "vivo": 1.5},
	"risa": {"incl": 0.05, "hombros": 0.07, "rie": 1.0, "ritmo": 0.4, "vivo": 1.0},
	"picara": {"lado": 0.06, "incl": 0.05, "vivo": 1.3},
	"guino": {"lado": 0.06, "incl": 0.03, "vivo": 1.2},
	"triste": {"incl": 0.07, "hombros": -0.08, "resp": 0.018, "ritmo": 0.2, "vivo": 0.5},
	"melancolia": {"incl": 0.05, "hombros": -0.06, "lado": 0.02, "resp": 0.016, "ritmo": 0.2, "vivo": 0.5},
	"llanto": {"incl": 0.08, "hombros": 0.05, "resp": 0.022, "ritmo": 0.42, "solloza": 0.7, "vivo": 0.6},
	"llanto_cerrado": {"incl": 0.12, "hombros": 0.09, "resp": 0.024, "ritmo": 0.5, "solloza": 1.0, "vivo": 0.5},
	"sonrisa_llorosa": {"incl": 0.03, "hombros": 0.03, "lado": 0.03, "resp": 0.022, "ritmo": 0.36, "solloza": 0.3, "vivo": 0.7},
	"vidriosos": {"incl": 0.03, "hombros": 0.03, "resp": 0.024, "ritmo": 0.3, "vivo": 0.5},
	"enojo": {"incl": 0.07, "hombros": 0.08, "resp": 0.024, "ritmo": 0.45, "vivo": 1.6},
	"serio": {"incl": -0.01, "resp": 0.012, "vivo": 0.7},
	"sorpresa": {"incl": -0.06, "hombros": 0.10, "resp": 0.020, "ritmo": 0.5, "vivo": 1.1},
	"miedo": {"incl": 0.06, "hombros": 0.12, "resp": 0.022, "ritmo": 0.7, "tiembla": 1.0, "vivo": 0.5},
	"verguenza": {"incl": 0.05, "hombros": 0.09, "lado": -0.05, "vivo": 0.7},
	"dolor": {"incl": 0.13, "hombros": 0.07, "resp": 0.026, "ritmo": 0.55, "tiembla": 0.5, "vivo": 0.4},
	"duda": {"lado": 0.06, "vivo": 0.9},
	"sueno": {"incl": 0.06, "hombros": -0.06, "resp": 0.022, "ritmo": 0.17, "vivo": 0.3},
	"vacio": {"incl": 0.04, "hombros": -0.07, "resp": 0.007, "ritmo": 0.16, "vivo": 0.1},
	"ausente": {"incl": 0.04, "hombros": -0.06, "resp": 0.008, "ritmo": 0.17, "vivo": 0.2},
	"cerrados": {"resp": 0.020, "ritmo": 0.18, "vivo": 0.4},
}

## Va al final de todo, con la cabeza ya girada: si una palma quedo adentro del torso o de la cara, corre el brazo hasta apoyarla afuera.
class Cuidado extends SkeletonModifier3D:
	var h := {}
	var k := 1.0                 ## tamaño del cuerpo
	var perfil: Array = []
	static var _perfiles := {}
	var _cab := Transform3D.IDENTITY
	var _pecho := Transform3D.IDENTITY

	func armar(sk: Skeleton3D, cuerpo: String) -> bool:
		if _perfiles.is_empty():
			_perfiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/perfiles.json"))
		perfil = _perfiles.get(cuerpo, _perfiles.f_buzo)
		for n: String in ["Spine2", "Head", "L UpperArm", "L Hand", "L Finger2", "R UpperArm", "R Hand", "R Finger2"]:
			h[n] = sk.find_bone("Bip01 " + n)
			if h[n] < 0:
				return false
		_cab = sk.get_bone_global_rest(h.Head)
		_pecho = sk.get_bone_global_rest(h.Spine2)
		k = _cab.origin.y / 1.45
		return true

	## Contorno del torso o la falda a esa altura respecto de Spine2: medio ancho, medio fondo y centro. Cero = ahi no hay nada.
	func contorno(y: float) -> Vector3:
		var f := (0.09 - y / k) / 0.06
		if f < 0.0 or f > perfil.size() - 1:
			return Vector3.ZERO
		var a: Array = perfil[int(f)]
		var b: Array = perfil[mini(int(f) + 1, perfil.size() - 1)]
		var t := f - int(f)
		var z1 := lerpf(a[1], b[1], t)
		var z2 := lerpf(a[2], b[2], t)
		return Vector3(lerpf(a[0], b[0], t), (z1 + z2) * 0.5, (z1 - z2) * 0.5) * k

	var _ang := {}

	func _process_modification_with_delta(dt: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		var pecho := sk.get_bone_global_pose(h.Spine2) * _pecho.affine_inverse()      # lleva del cuerpo derecho al de ahora
		var cab := sk.get_bone_global_pose(h.Head) * _cab.affine_inverse()
		for l: String in ["L", "R"]:
			for vuelta in 2:
				var hombro := sk.get_bone_global_pose(h[l + " UpperArm"])
				var palma := sk.get_bone_global_pose(h[l + " Hand"]).origin.lerp(sk.get_bone_global_pose(h[l + " Finger2"]).origin, 0.6)
				var va := palma
				# torso y falda, con el grosor de la palma de margen; en las puntas el margen entra de a poco
				var p := pecho.affine_inverse() * palma - _pecho.origin
				var o := contorno(p.y)
				if o.x <= 0.0 and vuelta == 0: _ang.erase(l)
				if o.x > 0.0:
					var m := 0.014 * k * smoothstep(0.09, 0.03, p.y / k)
					var r := Vector2(o.x + m, o.y + m)
					var q := Vector2(p.x / r.x, (p.z - o.z) / r.y)
					# Al pasar de atras del cuerpo a adelante la mano lo rodea: el lado por el que asoma no puede cambiar de golpe
					var meta := q.angle() if q.length() > 0.05 else Vector2(0.4, 1.0 if p.z >= 0.0 else -1.0).angle()
					if vuelta == 0:
						if not _ang.has(l) and q.length() < 1.0: _ang[l] = meta
						if _ang.has(l):
							_ang[l] = rotate_toward(_ang[l], meta, dt * 7.0)
							if q.length() >= 1.0 and absf(angle_difference(_ang[l], meta)) < 0.02: _ang.erase(l)
					if q.length() < 1.0 or _ang.has(l) and q.length() < 1.6:
						q = Vector2.from_angle(_ang.get(l, meta)) * maxf(1.0, q.length())
						va = pecho * (_pecho.origin + Vector3(q.x * r.x, p.y, q.y * r.y + o.z))
				# cabeza: la palma se apoya en la piel
				var c := cab.affine_inverse() * palma - (_cab.origin + Vector3(0, 0.065, 0.015) * k)
				var e := Vector3(c.x / 0.095, c.y / 0.125, c.z / 0.112) / k
				if e.length() < 1.0 and e.length() > 0.01:
					e = e.normalized()
					va = cab * (_cab.origin + Vector3(0, 0.065, 0.015) * k + Vector3(e.x * 0.095, e.y * 0.125, e.z * 0.112) * k)
				if va.distance_to(palma) < 0.001:
					break
				var a := (palma - hombro.origin).normalized()
				var b := (va - hombro.origin).normalized()
				# primero gira el brazo entero; si falta largo, el antebrazo hace el resto en la segunda vuelta
				sk.set_bone_global_pose(h[l + " UpperArm"], Transform3D(Basis(Quaternion(a, b)) * hombro.basis, hombro.origin))


var human: Human
var animo := "sereno"
var fuerza := 1.0                ## menos cuando toca a otro (abrazos, mano en el hombro)
var brazos := 1.0                ## cuanto acompañan los brazos al hablar: 0 si las manos estan apoyadas en la cara, el pecho o alguien
var voz := -1.0                  ## volumen de su propia voz, 0 a 1; -1 = no habla
var _v := BASE.duplicate()
var _t := 0.0
var _fase := 0.0
var _x := {}                     ## resortes: nombre -> [valor, velocidad]
var _meta := {"asiente": 0.0, "gira": 0.0, "ladea": 0.0, "pecho": 0.0, "L": 0.0, "R": 0.0}
var _brz := 1.0
var _no := 0.0                    ## lo que le falta para terminar de negar
var _no_k := 1.0
var _mano := "R"                 ## la que marca los acentos; de a ratos cambia
var _suave := 0.0
var _fondo := 0.0
var _ultimo := 0.0
var _hipo := 0.0
var cuidado: Cuidado
var _hueso := {}
const CAPA := ["pecho", "gira", "lado", "hom_i", "hom_d", "peso", "aire"]
var capa := {"pecho": 0.0, "gira": 0.0, "lado": 0.0, "hom_i": 0.0, "hom_d": 0.0, "peso": 0.0, "aire": 0.0}      ## lo que pide una actuacion (Actua), encima de todo
var _sigue: Array[int] = []      ## huesos que van suaves de un gesto a otro
var _giro := {}


## El cuerpo de alguien; lo crea la primera vez, antes que la cara para que la mirada corrija despues.
static func en(h: Human) -> Cuerpo:
	for c in h.skeleton.get_children():
		if c is Cuerpo:
			return c
	var c := Cuerpo.new()
	c.human = h
	for n: String in ["Spine", "Spine1", "Spine2", "Neck", "L Clavicle", "R Clavicle", "L UpperArm", "R UpperArm"]:
		c._hueso[n] = h.skeleton.find_bone("Bip01 " + n)
		if c._hueso[n] < 0:
			c.free()
			return null
	for n: String in ["Spine", "Spine1", "Spine2", "Neck", "Head", "L Clavicle", "R Clavicle", "L UpperArm", "R UpperArm", "L Forearm", "R Forearm", "L Hand", "R Hand"]:
		c._sigue.append(h.skeleton.find_bone("Bip01 " + n))
	for n: String in ["Pelvis", "L Thigh", "R Thigh", "L Calf", "R Calf", "L Foot", "R Foot"]:
		c._hueso[n] = h.skeleton.find_bone("Bip01 " + n)
	c._medidas()
	Vuelo.en(h)
	c._t = randf() * 20.0
	c._fase = randf()
	h.skeleton.add_child(c)
	if is_instance_valid(h.rostro):
		h.skeleton.move_child(c, h.rostro.get_index())
	var g := Cuidado.new()
	if g.armar(h.skeleton, Look.anime(h.look).body):
		h.skeleton.add_child(g)      # despues de la cara
		c.cuidado = g
	else:
		g.free()
	return c


func poner(que: String) -> void:
	if que == "sorpresa" and animo != que:      # el respingo
		_empuja("pecho", -0.55)
	animo = que if ANIMOS.has(que) else "sereno"


## Reaccion corta de quien escucha: asentir despacio.
## Dice que no con la cabeza, sin dejar de hablar.
func negar(k := 1.0) -> void:
	_no = 1.0
	_no_k = k


func asentir(k := 1.0) -> void: _empuja("asiente", 0.55 * k)


func _empuja(n: String, v: float) -> void:
	if not _x.has(n):
		_x[n] = [0.0, 0.0]
	_x[n][1] = clampf(_x[n][1] + v, -2.4, 2.4)


## Resorte casi critico: llega sin rebotar.
func _resorte(n: String, w: float, dt: float) -> float:
	if not _x.has(n):
		_x[n] = [0.0, 0.0]
	var s: Array = _x[n]
	var pasos := ceili(dt / 0.02)
	var h := dt / maxi(pasos, 1)
	for i in pasos:
		s[1] += ((_meta.get(n, 0.0) - s[0]) * w * w - 2.0 * 0.85 * w * s[1]) * h
		s[0] += s[1] * h
	return s[0]


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or human == null or fuerza <= 0.0:
		return
	dt = minf(dt, 0.1)
	_t += dt
	_suaviza(sk, dt)
	var m: Dictionary = ANIMOS[animo]
	for k: String in BASE:
		_v[k] = lerpf(_v[k], m.get(k, BASE[k]), 1.0 - exp(-2.6 * dt))
	_escucha_voz(dt)
	_fase = fposmod(_fase + _v.ritmo * dt, 1.0)
	# inspira mas rapido de lo que suelta el aire
	var aire := smoothstep(0.0, 0.4, _fase) * (1.0 - smoothstep(0.45, 1.0, _fase))
	var pecho: float = _v.incl - _v.resp * (aire * 2.0 - 1.0) + _resorte("pecho", 7.0, dt)
	var hombros: float = _v.hombros + _v.resp * 1.6 * aire
	var lado: float = _v.lado + _resorte("ladea", 3.0, dt) + 0.010 * sin(_t * 0.53) + 0.006 * sin(_t * 0.91 + 1.3)
	var gira := _resorte("gira", 3.0, dt) + 0.014 * sin(_t * 0.41 + 0.7)
	var nuca := _resorte("asiente", 8.0, dt)
	if _v.solloza > 0.02:      # el aire se corta de a tandas de dos o tres, no como una maquina
		_hipo = fposmod(_hipo + dt * 0.36, 1.0)
		var tanda := smoothstep(0.0, 0.08, _hipo) * (1.0 - smoothstep(0.34, 0.55, _hipo))
		var h := pow(0.5 + 0.5 * sin(_t * 11.5), 2.0) * tanda * float(_v.solloza)
		hombros += 0.055 * h
		pecho += 0.022 * h
		nuca += 0.02 * h
	if _v.rie > 0.02:
		var r := (0.5 + 0.5 * sin(_t * 15.0)) * (0.55 + 0.45 * sin(_t * 1.9)) * float(_v.rie)
		hombros += 0.05 * r
		pecho += 0.02 * r
	if _v.tiembla > 0.02:
		lado += 0.0035 * sin(_t * 41.0) * _v.tiembla
		hombros += 0.006 * sin(_t * 37.0 + 1.0) * _v.tiembla
	pecho = clampf(pecho, -0.14, 0.22) * fuerza
	hombros = clampf(hombros, -0.14, 0.20) * fuerza
	lado = clampf(lado, -0.10, 0.10) * fuerza
	gira = clampf(gira, -0.15, 0.15) * fuerza
	nuca = clampf(nuca, -0.12, 0.18)
	pecho += capa.pecho - 0.030 * capa.aire
	hombros += 0.030 * capa.aire
	gira += capa.gira
	lado += capa.lado
	if _no > 0.0:
		_no = maxf(_no - dt / 1.5, 0.0)
		gira += sin((1.0 - _no) * TAU * 2.0) * sin(_no * PI) * 0.20 * _no_k
	_brz = lerpf(_brz, brazos * fuerza, 1.0 - exp(-5.0 * dt))
	for e: Array in [["Spine1", 0.45], ["Spine2", 0.55]]:
		_gira(sk, e[0], Basis.from_euler(Vector3(pecho * e[1], gira * e[1], lado * e[1])))
	# los hombros se mueven solos: el brazo conserva su direccion
	for q: Array in [["L", 1.0], ["R", -1.0]]:
		var b: int = _hueso[q[0] + " UpperArm"]
		var antes := sk.get_bone_global_pose(b).basis
		_gira(sk, q[0] + " Clavicle", Basis(Vector3.BACK, q[1] * (hombros + float(capa.hom_i if q[0] == "L" else capa.hom_d))))
		# al marcar una palabra la mano sube y vuelve a caer: dobla el codo y el brazo acompaña
		var sube := clampf(_resorte(q[0], 6.5, dt), -0.10, 0.42) * _brz
		sk.set_bone_global_pose(b, Transform3D(Basis(Vector3.RIGHT, -pecho * 0.35 - sube * 0.45) * antes, sk.get_bone_global_pose(b).origin))
		if absf(sube) > 0.001:
			var f: int = _brazo[q[0] + " Forearm"]
			var g := sk.get_bone_global_pose(f)
			sk.set_bone_global_pose(f, Transform3D(Basis(Vector3.RIGHT, -sube) * g.basis, g.origin))
	_apoyo(sk, dt)
	_manos_al_punto(sk)
	# la cabeza no se va con el pecho
	gira_cuello(sk, _hueso.Neck, Basis.from_euler(Vector3(nuca - pecho * 0.8, -gira * 0.6, -lado * 0.35)))


## Corte de camara: la pose que sigue entra de golpe, sin el envion desde la anterior.
func corte() -> void: _giro.clear()


## Cada articulacion persigue a la animacion con inercia y sin pasar la velocidad de un brazo: el cambio de gesto arranca y frena
## suave, y si dos poses quedan en lados opuestos el codo da la vuelta en vez de saltar.
func _suaviza(sk: Skeleton3D, dt: float) -> void:
	for b in _sigue:
		var q := sk.get_bone_pose_rotation(b).normalized()
		if _giro.has(b):
			var de: Quaternion = _giro[b][0]
			var falta := de.angle_to(q)
			var vel: float = _giro[b][1]
			var meta := minf(falta * 12.0, 6.5)
			vel = minf(meta, vel + 36.0 * dt)
			q = de.slerp(q, minf(vel * dt / falta, 1.0)) if falta > 0.0005 else q
			_giro[b][0] = q.normalized()
			_giro[b][1] = vel
			sk.set_bone_pose_rotation(b, q)
		else:
			_giro[b] = [q, 0.0]


## Los gestos se calculan sobre un cuerpo molde. En uno de hombros angostos o brazos cortos los mismos giros dejan la mano en otro lado
## (se cruzan, no llegan a la cara): aca se averigua donde la tenia el molde y se la lleva ahi, a escala.
static var _moldes := {}
var _molde := {}
var _brazo := {}
var _k := 1.0                    ## tamaño respecto del molde
var _kv := 1.0                   ## lo mismo de la clavicula a la cabeza, que cambia segun el cuello
var _clav := Vector3.ZERO        ## entre las dos claviculas, respecto de Spine2
var _recto := Basis.IDENTITY

func _medidas() -> void:
	var sk := human.skeleton
	if not _moldes.has(human._sex):
		var m := Human._scene("Male_Adult_09" if human._sex == "m" else "Female_Adult_08").instantiate()
		var ms: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var o := {}
		for l: String in ["L ", "R "]:
			for n: String in ["Clavicle", "UpperArm", "Forearm", "Hand"]:
				o[l + n] = ms.get_bone_rest(ms.find_bone("Bip01 " + l + n)).origin
		o.alto = ms.get_bone_global_rest(ms.find_bone("Bip01 Head")).origin.y
		o.cuello = o.alto - ms.get_bone_global_rest(ms.find_bone("Bip01 L Clavicle")).origin.y
		o.lado = ms.get_bone_global_rest(ms.find_bone("Bip01 L Clavicle")).origin.x
		_moldes[human._sex] = o
		m.free()
	_molde = _moldes[human._sex]
	var alto := sk.get_bone_global_rest(sk.find_bone("Bip01 Head")).origin.y
	var s2 := sk.get_bone_global_rest(sk.find_bone("Bip01 Spine2"))
	var cl := (sk.get_bone_global_rest(sk.find_bone("Bip01 L Clavicle")).origin + sk.get_bone_global_rest(sk.find_bone("Bip01 R Clavicle")).origin) * 0.5
	_k = alto / float(_molde.alto)
	_kv = (alto - cl.y) / float(_molde.cuello)
	_clav = cl - s2.origin
	_recto = s2.basis.inverse()
	for l: String in ["L ", "R "]:
		for n: String in ["Clavicle", "UpperArm", "Forearm", "Hand"]:
			_brazo[l + n] = sk.find_bone("Bip01 " + l + n)


func _manos_al_punto(sk: Skeleton3D) -> void:
	for l: String in ["L ", "R "]:
		var cl: int = _brazo[l + "Clavicle"]
		var padre := sk.get_bone_global_pose(_hueso.Spine2)
		var c := sk.get_bone_global_pose(cl)
		var a := sk.get_bone_global_pose(_brazo[l + "UpperArm"])
		var f := sk.get_bone_global_pose(_brazo[l + "Forearm"])
		var h := sk.get_bone_global_pose(_brazo[l + "Hand"])
		var recto := padre.basis * _recto      # ejes del cuerpo derecho, girados como el pecho ahora
		var v: Vector3 = recto.inverse() * (c.basis * (_molde[l + "UpperArm"] as Vector3) + a.basis * (_molde[l + "Forearm"] as Vector3) + f.basis * (_molde[l + "Hand"] as Vector3))
		v += Vector3(float(_molde.lado) * (1.0 if l == "L " else -1.0), 0, 0)
		v = Vector3(v.x * _k, v.y * (_kv if v.y > 0.0 else _k), v.z * _k)
		var meta: Vector3 = padre.origin + recto * (_clav + v)
		var l1 := a.origin.distance_to(f.origin)
		var l2 := f.origin.distance_to(h.origin)
		var d := clampf(a.origin.distance_to(meta), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
		var eje := (f.origin - a.origin).cross(h.origin - f.origin)
		if eje.length() < 0.0005:
			continue
		eje = eje.normalized()
		# primero dobla el codo lo que haga falta para la distancia; despues gira el brazo entero hacia el punto
		var quiere := PI - acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
		var tiene := (f.origin - a.origin).angle_to(h.origin - f.origin)
		sk.set_bone_global_pose(_brazo[l + "Forearm"], Transform3D(Basis(eje, quiere - tiene) * f.basis, f.origin))
		var h2 := sk.get_bone_global_pose(_brazo[l + "Hand"]).origin
		var q := Quaternion((h2 - a.origin).normalized(), (meta - a.origin).normalized())
		sk.set_bone_global_pose(_brazo[l + "UpperArm"], Transform3D(Basis(q) * a.basis, a.origin))
		sk.set_bone_global_pose(_brazo[l + "Hand"], Transform3D(h.basis, sk.get_bone_global_pose(_brazo[l + "Hand"]).origin))


## En estos esqueletos los hombros cuelgan del cuello: al girarlo hay que devolverlos a su lugar o los brazos se van con la cabeza.
static func gira_cuello(sk: Skeleton3D, cuello: int, b: Basis) -> void:
	var p := sk.get_bone_global_pose(cuello)
	var antes := {}
	for h in sk.get_bone_children(cuello):
		if sk.get_bone_name(h).ends_with("Clavicle"):
			antes[h] = sk.get_bone_global_pose(h)
	sk.set_bone_global_pose(cuello, Transform3D(b * p.basis, p.origin))
	for h: int in antes:
		sk.set_bone_global_pose(h, antes[h])


func _gira(sk: Skeleton3D, n: String, b: Basis) -> void:
	var p := sk.get_bone_global_pose(_hueso[n])
	sk.set_bone_global_pose(_hueso[n], Transform3D(b * p.basis, p.origin))


## De pie nadie reparte el peso parejo: cada tanto la cadera se va sobre una pierna, la otra afloja la rodilla y el torso compensa.
## Los pies no se mueven del piso.
const DE_PIE := ["idle", "talk", "think", "wave", "listen"]
var _pierna := 0.0
var _pide := 0.6
var _cambia := 1.0
func _apoyo(sk: Skeleton3D, dt: float) -> void:
	_cambia -= dt
	if _cambia <= 0.0:
		_cambia = randf_range(3.2, 7.5)
		_pide = -signf(_pide) * randf_range(0.55, 1.0)
	var c := human.current
	var pie: bool = c in DE_PIE or PoseDrama.has(c) and PoseDrama.P[c][0] == "idle"
	_pierna = lerpf(_pierna, _pide if pie else 0.0, 1.0 - exp(-(1.5 if pie else 8.0) * dt))
	var x: float = _pierna * fuerza + (float(capa.peso) if pie else 0.0)
	if absf(x) < 0.01 or _hueso.get("L Foot", -1) < 0:
		return
	var pies := {}
	for l: String in ["L ", "R "]: pies[l] = sk.get_bone_global_pose(_hueso[l + "Foot"])
	var p := sk.get_bone_global_pose(_hueso.Pelvis)
	var arriba := sk.get_bone_global_pose(_hueso.Spine1)
	sk.set_bone_global_pose(_hueso.Pelvis, Transform3D(Basis(Vector3.BACK, x * 0.055) * Basis(Vector3.UP, x * 0.045) * p.basis, p.origin + Vector3(x * 0.030, -0.008 * absf(x) - 0.004 * (1.0 + sin(_t * 0.9)), 0.0)))
	var s1 := sk.get_bone_global_pose(_hueso.Spine1)      # el pecho vuelve sobre los pies
	sk.set_bone_global_pose(_hueso.Spine1, Transform3D(Basis(Vector3.BACK, -x * 0.030) * arriba.basis, s1.origin))
	for l: String in ["L ", "R "]:
		var a := sk.get_bone_global_pose(_hueso[l + "Thigh"])
		var f := sk.get_bone_global_pose(_hueso[l + "Calf"])
		var h := sk.get_bone_global_pose(_hueso[l + "Foot"])
		var meta: Vector3 = (pies[l] as Transform3D).origin
		var l1 := a.origin.distance_to(f.origin)
		var l2 := f.origin.distance_to(h.origin)
		var d := clampf(a.origin.distance_to(meta), absf(l1 - l2) + 0.02, (l1 + l2) * 0.9995)
		var eje := (f.origin - a.origin).cross(h.origin - f.origin)
		eje = eje.normalized() if eje.length() > 0.002 else Vector3.RIGHT      # la rodilla va para adelante
		var quiere := PI - acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
		var tiene := (f.origin - a.origin).angle_to(h.origin - f.origin)
		sk.set_bone_global_pose(_hueso[l + "Calf"], Transform3D(Basis(eje, quiere - tiene) * f.basis, f.origin))
		var h2 := sk.get_bone_global_pose(_hueso[l + "Foot"]).origin
		sk.set_bone_global_pose(_hueso[l + "Thigh"], Transform3D(Basis(Quaternion((h2 - a.origin).normalized(), (meta - a.origin).normalized())) * a.basis, a.origin))
		sk.set_bone_global_pose(_hueso[l + "Foot"], Transform3D((pies[l] as Transform3D).basis, sk.get_bone_global_pose(_hueso[l + "Foot"]).origin))


## Los golpes de voz se marcan con la cabeza y el torso; entre frases cambia apenas de postura.
func _escucha_voz(dt: float) -> void:
	_ultimo += dt
	if voz < 0.0:
		_suave = 0.0
		_fondo = 0.0
		_meta.gira = 0.0
		_meta.ladea = 0.0
		_meta.L = 0.0
		_meta.R = 0.0
		return
	_suave = lerpf(_suave, voz, 1.0 - exp(-18.0 * dt))
	_fondo = lerpf(_fondo, voz, 1.0 - exp(-2.2 * dt))
	if _suave > 0.12 and _suave > _fondo * 1.25 and _ultimo > 0.42:
		var k: float = _v.vivo * clampf(0.5 + _suave, 0.5, 1.2)
		_empuja("asiente", 1.05 * k)
		_empuja("pecho", 0.40 * k)
		_empuja(_mano, 3.0 * k)
		_empuja("L" if _mano == "R" else "R", 1.1 * k)
		_meta[_mano] = randf_range(0.02, 0.16) * k
		if _ultimo > 0.9 or randf() < 0.3:
			_meta.gira = randf_range(-0.10, 0.10) * k
			_meta.ladea = randf_range(-0.06, 0.06) * k
			if randf() < 0.4:
				_meta[_mano] = 0.0
				_mano = "L" if _mano == "R" else "R"
		_ultimo = 0.0

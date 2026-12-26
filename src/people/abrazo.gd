class_name Abrazo
extends SkeletonModifier3D
## Abrazo de verdad entre dos personas de cualquier altura: los brazos rodean al otro y las palmas se apoyan en SU espalda (con el
## contorno de su cuerpo), el pecho se acerca y la cabeza queda al lado de la otra. Va al final de todo, encima de cualquier movimiento.

const ENTRA := 1.15               ## segundos: abre los brazos, se acerca y cierra
const SALE := 0.75

var human: Human
var otro: Abrazo
var u := 0.0                      ## 0 suelto, 1 abrazado
var sigue := true
var alto := 0.0                   ## cuanto mas alto es que el otro (m)
var pecho := Transform3D.IDENTITY      ## del cuerpo derecho al de ahora, en el mundo: lo usa el otro
var _cu: Cuerpo.Cuidado
var _b := {}
var _t := 0.0
var _mano := {}                   ## por lado: [eje de los dedos, palma, giro derecho, largo hasta la palma]


## Prepara a los dos. Devuelve la distancia entre los pies con los pechos apoyados.
static func juntar(a: Human, b: Human) -> float:
	var x := _en(a)
	var y := _en(b)
	if x == null or y == null:
		return 0.33
	x.otro = y
	y.otro = x
	x.sigue = true
	y.sigue = true
	x.alto = x._hombro() - y._hombro()
	y.alto = -x.alto
	return x._distancia(y)


static func soltar(h: Human) -> void:
	var x := de(h)
	if x:
		x.sigue = false
		if is_instance_valid(x.otro):
			x.otro.sigue = false


static func de(h: Human) -> Abrazo:
	if h == null or not is_instance_valid(h.skeleton):
		return null
	for c in h.skeleton.get_children():
		if c is Abrazo and not c.is_queued_for_deletion():
			return c
	return null


static func _en(h: Human) -> Abrazo:
	var x := de(h)
	if x:
		return x
	x = Abrazo.new()
	x.human = h
	x._cu = Cuerpo.Cuidado.new()
	if not x._cu.armar(h.skeleton, Look.anime(h.look).body):
		x._cu.free()
		x.free()
		return null
	var sk := h.skeleton
	for n: String in ["Spine", "Spine1", "Spine2", "Neck", "Head", "L UpperArm", "L Forearm", "L Hand", "R UpperArm", "R Forearm", "R Hand"]:
		x._b[n] = sk.find_bone("Bip01 " + n)
		if x._b[n] < 0:
			x._cu.free()
			x.free()
			return null
	for l: String in ["L", "R"]:
		var r := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone("Bip01 " + l + " " + n))
		var m: Transform3D = r.call("Hand")
		var dedos: Vector3 = (r.call("Finger2") as Transform3D).origin - m.origin
		var nudillos: Vector3 = (r.call("Finger1") as Transform3D).origin - (r.call("Finger4") as Transform3D).origin
		var palma := nudillos.cross(dedos).normalized() * (1.0 if l == "R" else -1.0)      # hacia donde se cierran los dedos
		x._mano[l] = [dedos.normalized(), palma, m.basis.orthonormalized(), dedos.length()]
	sk.add_child(x)
	x._guarda_pecho(sk)
	return x


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(_cu):
		_cu.free()


func _esc() -> float: return human.skeleton.global_basis.get_scale().y


func _hombro() -> float: return human.skeleton.get_bone_global_rest(_b["L UpperArm"]).origin.y * _esc()


func _frente(y: float) -> float:
	var s := _esc()
	var p := _cu._pecho.origin
	var o := _cu.contorno(y / s - p.y)
	return (p.z + o.z + o.y) * s if o.x > 0.0 else 0.0


func _distancia(y: Abrazo) -> float:
	var d := 0.0
	for i in 12:
		var h := 0.85 + i * 0.05
		d = maxf(d, _frente(h) + y._frente(h))
	return clampf(d - 0.02, 0.20, 0.42)


func _guarda_pecho(sk: Skeleton3D) -> void:
	pecho = sk.global_transform * sk.get_bone_global_pose(_b.Spine2) * _cu._pecho.affine_inverse()


## Punto en la espalda del que tiene este modificador, en el mundo. `x`: -1 a 1 de un costado al otro; `y`: metros desde el pecho; `aire`: separacion.
func espalda(x: float, y: float, aire: float) -> Vector3:
	var k := _cu.k
	var o := _cu.contorno(y * k)
	if o.x <= 0.0:
		o = _cu.contorno(0.08 * k)
	var a := aire / _esc()
	return pecho * (_cu._pecho.origin + Vector3(x * (o.x + a), y * k, o.z - (o.y + a) * sqrt(maxf(1.0 - x * x, 0.0))))


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or human == null:
		return
	var vale := is_instance_valid(otro) and is_instance_valid(otro.human)
	_t += dt
	u = move_toward(u, 1.0 if sigue and vale else 0.0, dt / (ENTRA if sigue else SALE))
	if u <= 0.0 and not sigue or not vale:
		queue_free()
		return
	var w := smoothstep(0.0, 0.42, u)             # los brazos salen a buscar
	var cierra := smoothstep(0.40, 1.0, u)        # y rodean
	var mece := 0.012 * sin(_t * 0.9) * cierra
	var mas := clampf(alto / 0.22, -1.0, 1.0)     # 1 = es bastante mas alto
	_gira(sk, "Spine", Vector3(0.05 + 0.10 * maxf(mas, 0.0), 0, 0.05 + mece * (1.0 if mas >= 0.0 else -1.0)) * cierra)
	_gira(sk, "Spine2", Vector3(0.03 + 0.05 * maxf(mas, 0.0), 0, 0.05) * cierra)
	# la cabeza va por el lado derecho de la otra: el alto la baja, el bajo levanta el menton hasta el hombro
	_gira(sk, "Neck", Vector3((0.12 if mas > 0.0 else 0.32) * mas - 0.02, -0.12, 0.05) * cierra)
	_gira(sk, "Head", Vector3((0.10 if mas > 0.0 else 0.30) * mas, -0.16, -0.13) * cierra)
	_guarda_pecho(sk)
	var s := _esc()
	for l: String in ["L", "R"]:
		var q := 1.0 if l == "L" else -1.0
		var arriba := mas > 0.35 or l == "R" and mas > -0.35      # parecidos: un brazo por arriba del hombro y el otro por abajo
		var y := 0.02 if arriba else -0.12
		if l == "L":
			y -= 0.07 if arriba else -0.05
		if l == "R":
			y += 0.010 * sin(_t * 1.5) * cierra      # le acaricia la espalda, apenas
		# mi izquierda llega por su derecha (x negativa) y la palma pasa el medio
		var palma := otro.espalda(-q * 0.10, y, 0.030)
		var muneca := otro.espalda(-q * 0.72, y + (0.035 if arriba else -0.02), 0.045)
		var dedos := (palma - muneca).normalized()
		var hacia := (otro.pecho.basis * Vector3(0, 0, 1)).normalized()      # la palma mira a su espalda
		muneca = palma - dedos * float(_mano[l][3]) * s * 0.6
		var yo := sk.global_transform.affine_inverse()
		var hombro := sk.get_bone_global_pose(_b[l + " UpperArm"]).origin
		var abierto := hombro + Vector3(q * 0.20, -0.06 if mas > -0.35 else -0.16, 0.34) * _cu.k
		var meta := abierto.lerp(yo * muneca, cierra)
		var dd := Vector3(-q * 0.25, 0.15, 1.0).normalized().slerp((yo.basis * dedos).normalized(), cierra)
		var pp := Vector3(-q, 0.0, -0.1).normalized().slerp((yo.basis * hacia).normalized(), cierra)
		_brazo(sk, l, meta, Vector3(q, (-0.45 if mas > 0.0 else 0.0) if arriba else -0.55, -0.15), dd, pp, w)


func _gira(sk: Skeleton3D, n: String, e: Vector3) -> void:
	var b: int = _b[n]
	var g := sk.get_bone_global_pose(b)
	sk.set_bone_global_pose(b, Transform3D(Basis.from_euler(e) * g.basis, g.origin))


## Lleva la muñeca a `meta` doblando el codo hacia `codo`, con los dedos y la palma en su direccion. `w`: cuanto manda sobre la animacion.
func _brazo(sk: Skeleton3D, l: String, meta: Vector3, codo: Vector3, dedos: Vector3, palma: Vector3, w: float) -> void:
	var ids: Array[int] = [_b[l + " UpperArm"], _b[l + " Forearm"], _b[l + " Hand"]]
	var antes: Array[Quaternion] = []
	for b in ids:
		antes.append(sk.get_bone_pose_rotation(b))
	var a := sk.get_bone_global_pose(ids[0])
	var f := sk.get_bone_global_pose(ids[1])
	var h := sk.get_bone_global_pose(ids[2])
	var l1 := a.origin.distance_to(f.origin)
	var l2 := f.origin.distance_to(h.origin)
	var d := meta - a.origin
	var n := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.985)
	d = d.normalized()
	var x := (l1 * l1 - l2 * l2 + n * n) / (2.0 * n)
	var lado := (codo - d * codo.dot(d)).normalized()
	var c := a.origin + d * x + lado * sqrt(maxf(l1 * l1 - x * x, 0.0))
	sk.set_bone_global_pose(ids[0], Transform3D(Basis(Quaternion((f.origin - a.origin).normalized(), (c - a.origin).normalized())) * a.basis, a.origin))
	f = sk.get_bone_global_pose(ids[1])
	h = sk.get_bone_global_pose(ids[2])
	sk.set_bone_global_pose(ids[1], Transform3D(Basis(Quaternion((h.origin - f.origin).normalized(), (a.origin + d * n - f.origin).normalized())) * f.basis, f.origin))
	h = sk.get_bone_global_pose(ids[2])
	var m: Array = _mano[l]
	var de := _ejes(m[0], m[1])
	sk.set_bone_global_pose(ids[2], Transform3D(_ejes(dedos, palma) * de.inverse() * (m[2] as Basis) * h.basis.get_scale().x, h.origin))
	for i in 3:
		sk.set_bone_pose_rotation(ids[i], antes[i].slerp(sk.get_bone_pose_rotation(ids[i]).normalized(), w))


static func _ejes(d: Vector3, p: Vector3) -> Basis:
	d = d.normalized()
	p = (p - d * p.dot(d)).normalized()
	return Basis(d, p, d.cross(p))

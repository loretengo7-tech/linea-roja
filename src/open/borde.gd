class_name Borde
extends RefCounted
## Agarrarse de un borde, colgar, moverse de costado, subir, soltarse, y pasar vallas. Busca con rayos contra lo que choca (capa 1): sirve en cualquier pared
## o cornisa sin marcar nada en el mapa. Lo usa Walker; el boton de saltar sube y el de agacharse suelta.

enum E { NADA, CUELGA, SUBE, VALLA }
const DESDE := 0.72            ## mas bajo que esto alcanza con saltar
const VALLA := 1.25            ## lo mas alto que se pasa de un envion
const ALCANCE := 1.835         ## hombro mas brazo de la persona de tamaño 1
const CANSA := 4.0             ## aguante por segundo colgado

var w: Walker
var estado := E.NADA
var filo := Vector3.ZERO       ## punto del borde frente al pecho
var n := Vector3.BACK          ## hacia afuera de la pared
var _t := 0.0
var _u0 := 0.0
var _de := Vector3.ZERO
var _a := Vector3.ZERO
var _v := 0.0                  ## velocidad con la que venia
var _no := 0.0                 ## recien soltado: no se vuelve a agarrar
var _fondo := 0.0              ## ancho de la valla
var _manos := {}               ## lado -> [punto del filo, desde, hasta, avance 0..1]
var _cede := 0.0
var _sk: Skeleton3D
var _look := {}
var _talla := 1.0
var _alza := 0.0               ## lo que hubo que subir el cuerpo para que las manos lleguen


func _init(walker: Walker) -> void: w = walker


func on() -> bool: return estado != E.NADA

## Tamaño de la persona medido por lo que alcanza con los brazos arriba, no por su altura: hay cuerpos de brazos cortos.
func _h() -> float:
	var sk := w.human.skeleton
	if sk != _sk or w.human.look != _look:
		_sk = sk
		_look = w.human.look
		_alza = 0.0
		var a := sk.get_bone_global_rest(sk.find_bone("Bip01 L UpperArm")).origin
		var b := sk.get_bone_global_rest(sk.find_bone("Bip01 L Forearm")).origin
		var c := sk.get_bone_global_rest(sk.find_bone("Bip01 L Hand")).origin
		_talla = clampf((a.y + a.distance_to(b) + b.distance_to(c)) * sk.global_basis.get_scale().y / ALCANCE, 0.5, 1.3)
	return _talla


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1, [w.get_rid()])
	q.hit_from_inside = true
	return w.get_world_3d().direct_space_state.intersect_ray(q)


## Cabe una persona parada ahi.
func _cabe(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.24
	c.height = 1.6
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.88)
	q.collision_mask = 1 | 2
	q.exclude = [w.get_rid()]
	return w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Suelo firme en ese punto a la altura `y`.
func _tapa(p: Vector3, y: float, m := 0.07) -> bool:
	var g := _ray(Vector3(p.x, y + 0.22, p.z), Vector3(p.x, y - 0.2, p.z))
	return not g.is_empty() and g.normal.y > 0.72 and absf(g.position.y - y) < m


## Borde hacia `d` con la tapa entre `lo` y `hi` metros sobre los pies `p`: {filo, n}, o vacio.
func busca(p: Vector3, d: Vector3, lo: float, hi: float, largo := 0.75) -> Dictionary:
	d.y = 0.0
	if d.length() < 0.1: return {}
	d = d.normalized()
	var s := 0.24
	while s < largo:      # de a poco: una baranda tiene menos de diez centimetros
		s += 0.09
		var o := p + d * s
		var g := _ray(o + Vector3.UP * (hi + 0.16), o + Vector3.UP * lo)
		if g.is_empty() or g.normal.y < 0.80 or g.normal.y > 1.01 or g.position.y > p.y + hi: continue
		var y: float = g.position.y
		var c := Vector3(p.x, y - 0.05, p.z)
		var f := _ray(c, c + d * (s + 0.06))
		if f.is_empty() or absf(f.normal.y) > 0.4 or f.position.distance_to(c) < 0.05: continue
		var m := Vector3(f.normal.x, 0, f.normal.z).normalized()
		if m.dot(d) > -0.55: continue
		var b := Vector3(f.position.x, y, f.position.z)
		var l := m.cross(Vector3.UP)
		if not _tapa(b - m * 0.05 + l * 0.22, y) or not _tapa(b - m * 0.05 - l * 0.22, y): continue      # postes y troncos no
		if not _ray(Vector3(p.x, y + 0.14, p.z), b - m * 0.12 + Vector3.UP * 0.14).is_empty(): continue      # algo tapa el borde
		if y - p.y > 1.2 and not _ray(p + Vector3.UP * 0.9, Vector3(p.x, y + 0.1, p.z)).is_empty(): continue
		return {"filo": b, "n": m}
	return {}


## Aprieta saltar en el piso: pasa la valla o se sube, si hay algo adelante. Falso = que salte.
func desde_piso(d: Vector3, vel: float) -> bool:
	var h := _h()
	var g := busca(w.global_position, d, 0.55, (PoseTrepa.ALTO + 0.12) * h, 0.95 if vel > 2.5 else 0.72)
	if g.is_empty(): return false
	var alto: float = g.filo.y - w.global_position.y
	if alto <= VALLA:
		for k: float in [0.12, 0.25, 0.4, 0.55]:      # fino: del otro lado hay piso
			if _tapa(g.filo - g.n * k, g.filo.y, 0.12): continue
			var q: Vector3 = g.filo - g.n * (k + 0.45)
			var s := _ray(Vector3(q.x, g.filo.y + 0.3, q.z), Vector3(q.x, w.global_position.y - 1.6, q.z))
			if s.is_empty() or s.normal.y < 0.7: break      # del otro lado no hay donde caer: a lo sumo se para arriba
			var cae := Vector3(q.x, s.position.y, q.z)
			if s.position.y > g.filo.y - 0.35 or not _cabe(cae) or not _cabe(Vector3(g.filo.x, g.filo.y - 0.1, g.filo.z) + Vector3.UP * 0.25): break
			_empieza(E.VALLA, g)
			_a = cae
			_fondo = k
			_v = maxf(vel, 1.8)
			w.human.current = ""
			w.human.play("valla", 1.0, 0.07)
			return true
	if alto < DESDE: return false
	if not _sube_a(g): return false
	return true


## En el aire: se prende solo si el filo le pasa por las manos.
func en_aire(d: Vector3) -> bool:
	if _no > 0.0: return false
	var h := _h()
	var a := PoseTrepa.ALTO * h
	var g := busca(w.global_position, d, a - 0.30, a + 0.10, 0.62)
	if g.is_empty(): return false
	var pie := _colgado(g.filo, g.n)
	if not _ray(w.global_position + Vector3.UP * 0.9, Vector3(w.global_position.x, pie.y - 0.02, w.global_position.z)).is_empty() : return false      # hay piso ahi nomas
	_cuelga(g)
	return true


## Agachado en el filo: se descuelga de espaldas al vacio.
func descuelga(d: Vector3) -> bool:
	if _no > 0.0 or d.length() < 0.1: return false
	d = Vector3(d.x, 0, d.z).normalized()
	var a := PoseTrepa.ALTO * _h()
	var p := w.global_position + d * 0.45
	if not _ray(p + Vector3.UP * 0.4, p + Vector3.DOWN * 2.3).is_empty(): return false
	var g := busca(p + Vector3.DOWN * a, -d, a - 0.45, a + 0.2, 0.9)
	if g.is_empty(): return false
	_cuelga(g)
	return true


func _colgado(f: Vector3, m: Vector3) -> Vector3:
	return f + m * PoseTrepa.LEJOS - Vector3.UP * (PoseTrepa.ALTO * _h() - _alza)


func _empieza(e: int, g: Dictionary) -> void:
	estado = e as E
	filo = g.filo
	n = g.n
	_t = 0.0
	_cede = 0.0
	_de = w.global_position
	w.velocity = Vector3.ZERO
	w._fall = 0.0
	w._mv_t = 0.0
	w._salto = false
	w.crouched = false
	w._straight()
	if e != E.VALLA or _manos.is_empty(): _apoya()


func _apoya() -> void:
	var l := n.cross(Vector3.UP)      # hacia la derecha de quien mira la pared es -l
	for e: String in ["L", "R"]:
		var p := filo + l * (0.21 if e == "L" else -0.21)
		_manos[e] = [p, p, p, 1.0]


func _cuelga(g: Dictionary) -> void:
	_empieza(E.CUELGA, g)
	w.human.current = ""
	w.human.play("cuelga", 1.0, 0.12)
	AudioManager.at(w, "land", w.global_position, -14.0)
	Haptics.pulse(25, 0.4)


func _sube_a(g: Dictionary) -> bool:
	var arriba := Vector3.INF
	for k: float in [0.27, 0.17, 0.10]:      # un tapial es angosto: queda haciendo equilibrio
		var p: Vector3 = g.filo - g.n * k
		if _tapa(p, g.filo.y, 0.15) and _cabe(p + Vector3.UP * 0.06):
			arriba = p
			break
	if not arriba.is_finite(): return false
	var cuelga := estado == E.CUELGA
	_empieza(E.SUBE, g)
	_a = arriba
	_u0 = 0.0 if cuelga else PoseTrepa.entra((g.filo.y - w.global_position.y) / _h())
	w.human.current = ""
	w.human.play("trepa", 1.0, 0.10)
	w.human.anim.seek(_u0 * PoseTrepa.P.trepa[1], true)
	Life.needs.add("stamina", -5.0)
	return true


func suelta(espera := 0.45) -> void:
	if estado == E.NADA: return
	estado = E.NADA
	_no = espera
	_manos.clear()
	if w.human and w.human.skeleton:
		var a := Agarre.en(w.human)
		a.peso.L = 0.0
		a.peso.R = 0.0


## Cada paso de fisica. Verdadero = manda esto.
func tick(dt: float, dir: Vector3) -> bool:
	_no -= dt
	if estado == E.NADA: return false
	_t += dt
	w.speed = 0.0
	w.velocity = Vector3.ZERO
	w._visual_y = lerpf(w._visual_y, 0.0, 1.0 - exp(-dt * 14.0))
	w.human.position.y = w._visual_y
	w.facing = lerp_angle(w.facing, atan2(n.x, n.z), 1.0 - exp(-dt * 16.0))
	w._yaw0 = w.facing
	w.human.rotation = Vector3(0, w.facing, 0)
	var salta := w.want_jump
	w.want_jump = false
	match estado:
		E.CUELGA: _colgando(dt, dir, salta)
		E.SUBE: _subiendo()
		E.VALLA: _pasando()
	return true


func _colgando(dt: float, dir: Vector3, salta: bool) -> void:
	w.global_position = w.global_position.lerp(_colgado(filo, n), 1.0 - exp(-dt * 18.0))
	Life.needs.effort = 0.6
	if _t > 0.15: _alza = minf(_alza + maxf(Agarre.en(w.human).error - 0.005, 0.0) * 0.4, 0.14)
	if Life.active and not Life.free_mode(): Life.needs.add("stamina", -CANSA * dt)
	if w.crouched or w._stamina() <= 1.0 or not _tapa(filo - n * 0.05, filo.y, 0.12):      # se suelta, no aguanta mas, o ya no hay borde
		w.crouched = false
		w._soltado()
		suelta()
		return
	var hacia := -dir.dot(n)
	if salta:
		if hacia < -0.5:      # para atras: se impulsa contra la pared
			var v := n * 3.4 + Vector3.UP * 3.6
			w.facing = atan2(-n.x, -n.z)
			suelta(0.6)
			w._soltado()
			w.velocity = v
			return
		if _sube_a({"filo": filo, "n": n}): return
		Haptics.pulse(15, 0.2)
	elif hacia > 0.75 and _t > 0.55 and _sube_a({"filo": filo, "n": n}): return
	var l := n.cross(Vector3.UP)
	var s := dir.dot(l)
	if absf(s) > 0.35 and _t > 0.2:
		_costado(signf(s) * minf(absf(s), 1.0) * 0.75 * dt)
	_mueve_manos(dt)
	_pone(Vector3(0, -0.05, 0) + n * 0.045, minf(_t / 0.12, 1.0))


## Se corre por el borde mientras siga, tambien si la pared dobla de a poco.
func _costado(d: float) -> void:
	var l := n.cross(Vector3.UP)
	var p := filo + l * d
	var q := p + l * signf(d) * 0.26
	if not _tapa(q - n * 0.05, filo.y, 0.10): return
	var f := _ray(p + n * 0.4 - Vector3.UP * 0.06, p - n * 0.3 - Vector3.UP * 0.06)
	if f.is_empty() or absf(f.normal.y) > 0.4: return
	var cuerpo := p + n * PoseTrepa.LEJOS - Vector3.UP * 0.9
	if not _ray(cuerpo, cuerpo + l * signf(d) * 0.3).is_empty(): return
	n = n.slerp(Vector3(f.normal.x, 0, f.normal.z).normalized(), 0.3).normalized()
	filo = Vector3(f.position.x, filo.y, f.position.z)


## Una mano queda firme mientras la otra busca el lugar siguiente.
func _mueve_manos(dt: float) -> void:
	var l := n.cross(Vector3.UP)
	var libre := true
	for e: String in _manos:
		if _manos[e][3] < 1.0: libre = false
	var peor := ""
	var lejos := 0.07
	for e: String in _manos:
		var m: Array = _manos[e]
		var va: Vector3 = filo + l * (0.21 if e == "L" else -0.21)
		if m[3] < 1.0:
			m[3] = minf(m[3] + dt / 0.14, 1.0)
			m[2] = va + (va - m[1]) * 0.35 if (va - m[1]).length() < 0.4 else va
			m[0] = (m[1] as Vector3).lerp(m[2], smoothstep(0.0, 1.0, m[3])) + (Vector3.UP * 0.05 + n * 0.03) * sin(m[3] * PI)
		elif libre and (va - m[0]).length() > lejos:
			lejos = (va - m[0]).length()
			peor = e
	if peor != "":
		_manos[peor][1] = _manos[peor][0]
		_manos[peor][3] = 0.0
		if absf(filo.x) > 0.0: AudioManager.at(w, "land", w.global_position, -24.0)


func _pone(corre: Vector3, k: float) -> void:
	var a := Agarre.en(w.human)
	for e: String in _manos:
		a.punto[e] = (_manos[e][0] as Vector3) + corre
		a.peso[e] = k


func _subiendo() -> void:
	var h := _h()
	var u := minf(_u0 + _t / float(PoseTrepa.P.trepa[1]), 1.0)
	var c := PoseTrepa.camino(u)
	var p := _colgado(filo, n) + Vector3.UP * c.x * h - n * c.y
	p = _de.lerp(p, smoothstep(0.0, 0.14, _t))
	w.global_position = p.lerp(_a, smoothstep(0.85, 1.0, u))
	var plana := smoothstep(0.30, 0.50, u)
	_pone(Vector3.UP * lerpf(-0.05, 0.06, plana) - n * lerpf(-0.045, 0.05, plana), minf(_t / 0.12, 1.0) * (1.0 - smoothstep(0.74, 0.90, u)))
	if u >= 1.0:
		suelta(0.2)
		w._llega(0.0)


func _pasando() -> void:
	var u := minf(_t / float(PoseTrepa.P.valla[1]), 1.0)
	var h := _h()
	var alto := filo.y - _de.y
	var pasa := filo - n * _fondo * 0.5
	var y0 := lerpf(_de.y, _a.y, smoothstep(0.55, 1.0, u))
	var sube := sin(clampf(u / 0.9, 0.0, 1.0) * PI)
	var p := _de.lerp(_a, u)
	var cima := filo.y - 0.46 * h                       # altura de los pies en lo mas alto: la cadera pasa medio metro por arriba
	p.y = maxf(lerpf(y0, cima, clampf(sube * 1.25, 0.0, 1.0)), minf(_de.y, _a.y))
	w.global_position = p
	_manos["L"][0] = pasa + n.cross(Vector3.UP) * 0.26 + Vector3.UP * 0.06
	_pone(Vector3.ZERO, smoothstep(0.10, 0.24, u) * (1.0 - smoothstep(0.55, 0.72, u)))
	Agarre.en(w.human).peso.R = 0.0
	if u >= 1.0:
		var v := -n * _v
		suelta(0.2)
		w._llega(_v)
		w.velocity = v
	elif alto > 0.0 and _cede == 0.0 and u > 0.2:
		_cede = 1.0
		AudioManager.at(w, "land", w.global_position, -16.0)

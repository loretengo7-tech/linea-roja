class_name Vuelo
extends SkeletonModifier3D
## Fisica del pelo y la pollera de una persona anime: ocho mechones de tres nudos alrededor de la cabeza (y de la cintura), con peso,
## inercia, viento y choques contra el propio cuerpo, los brazos y las manos de quien este cerca. El dibujo lo dobla shaders/vuelo.gdshaderinc.
## Todos los demas tienen la brisa suave; esto, que cuesta por cuadro, va en quien se ve de cerca (el jugador y las escenas).

const POLLERA := ["f_blanco", "f_blusa", "f_colegio", "f_marina", "f_miko", "f_noche", "f_rosa", "f_uni", "f_verde", "f_urbana"]
const SENTADO := ["sit", "driv", "ride", "slee", "swim", "trea", "crou", "llora_r", "u_cr", "down", "kneel", "squa", "cycl", "bath", "lie", "floor"]
const N := 8
const RADIO := [0.104, 0.076, 0.050]          ## de la pierna en la cadera, la rodilla y el tobillo, con el espesor de la tela
const M := 3
## partes del cuerpo que frenan: [hueso, hasta que hueso, radio]
const CUERPO := [["Head", "", 0.088], ["Spine1", "Neck", 0.088], ["L UpperArm", "L Forearm", 0.044], ["R UpperArm", "R Forearm", 0.044], ["L Forearm", "L Hand", 0.034], ["R Forearm", "R Hand", 0.034],
	["L Hand", "", 0.050], ["R Hand", "", 0.050], ["L Thigh", "L Calf", 0.078], ["R Thigh", "R Calf", 0.078], ["L Calf", "L Foot", 0.050], ["R Calf", "R Foot", 0.050]]

static var vivos: Array[Vuelo] = []
static var clima := 1.0                          ## 1 brisa, 3 temporal; bajo techo casi nada (lo pone el cielo)
static var _formas := {}                         ## malla -> nudos en reposo

var human: Human
var viento := Vector3(0.9, 0.0, -0.35)          ## m/s, en el mundo
var fuerza := 1.0
var _origen := Vector3.INF
var _marcha := Vector3.ZERO
var _g: Array = []                               ## por prenda: {mallas, mat, reposo, y0, paso, p, v, ...}
var _h := {}
var _cuadro := 0
var _t := randf() * 90.0                         ## tiempo propio: avanza con los cuadros, no con el reloj (al filmar, un cuadro puede tardar segundos)
static var _ruido: FastNoiseLite
var _caps := []                                  ## [punta, punta, radio] de este cuerpo, en el mundo, en este cuadro


static func es_pollera(body: String) -> bool: return body in POLLERA


## La brisa de todos. `sentado`: la pollera queda quieta, apoyada en el asiento.
static func brisa(h: Human) -> void:
	for g: Array in _mallas(h):
		(g[0] as GeometryInstance3D).set_instance_shader_parameter("vuelo", Vector4(0, 0, 0, g[1] if g[1] > 0.0 or not sentado(h) else 0.0))


static func sentado(h: Human) -> bool:
	for s: String in SENTADO:
		if h.current.begins_with(s): return true
	return false


static func _mallas(h: Human) -> Array:
	var o := []
	if h.skeleton == null or h.look.has("hero"):
		return o
	var falda := es_pollera(Look.anime(h.look).body)
	for n in h.skeleton.find_children("*", "MeshInstance3D", true, false):
		var s := String(n.name)
		if s.begins_with("Hair_LOD"): o.append([n, 1.0])
		elif falda and s.begins_with("Body_LOD"): o.append([n, -1.0])
	return o


static func de(h: Human) -> Vuelo:
	for c in h.skeleton.get_children():
		if c is Vuelo: return c
	return null


static func en(h: Human) -> Vuelo:
	var v := de(h)
	if v == null and not h.look.has("hero"):
		v = Vuelo.new()
		v.name = "Vuelo"
		v.human = h
		h.skeleton.add_child(v)
	return v


func _enter_tree() -> void:
	vivos.append(self)
	_armar()


func _exit_tree() -> void:
	vivos.erase(self)
	for g: Dictionary in _g:
		for m: ShaderMaterial in g.mats:
			m.set_shader_parameter("nudos", Vector3.ZERO)


func _armar() -> void:
	_g.clear()
	var sk := human.skeleton
	for q: Array in CUERPO:
		for n: String in [q[0], q[1]]:
			if n != "": _h[n] = sk.find_bone("Bip01 " + n)
	for k: float in [1.0, -1.0]:
		var ms: Array[MeshInstance3D] = []
		for g: Array in _mallas(human):
			if g[1] == k: ms.append(g[0])
		if ms.is_empty():
			continue
		var f := _forma(ms[0], k, sk)
		if f.is_empty():
			continue
		var mats := [ms[0].material_override]
		for m in ms:      # la linea de contorno se comparte entre todos: aca hace falta una propia
			if m.material_overlay is ShaderMaterial:
				if mats.size() < 2: mats.append(m.material_overlay.duplicate())
				m.material_overlay = mats[1]
		var g := {"k": k, "ms": ms, "mats": mats, "f": f, "p": PackedVector3Array(), "v": PackedVector3Array(), "d": PackedVector3Array(), "tope": _topes(sk, f, ms[0], k)}
		g.d.resize(N * M)
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("nudos", Vector3(f.y0, f.paso, 1.0))
			m.set_shader_parameter("nudo", g.d)
		_g.append(g)


## Donde cae cada nudo en reposo, medido en la malla: el promedio de los vertices de ese gajo a esa altura.
static func _forma(mi: MeshInstance3D, k: float, sk: Skeleton3D) -> Dictionary:
	if _formas.has(mi.mesh):
		return _formas[mi.mesh]
	var ps := PackedVector3Array()
	var hue := []      # por vertice: [[hueso, peso], ...]
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: Variant = a[Mesh.ARRAY_COLOR]
		var b: Variant = a[Mesh.ARRAY_BONES]
		var w: Variant = a[Mesh.ARRAY_WEIGHTS]
		var por := int(b.size() / v.size()) if b != null and v.size() else 0
		for i in v.size():
			if k < 0.0:
				var z: float = c[i].r * 8.0 if c != null else 0.0
				if z < 0.5 or z > 2.6 or v[i].y > 0.95 or v[i].y < 0.36 or absf(v[i].x) > 0.34 or por == 0:
					continue
				var l := []
				for q in por:
					if w[i * por + q] > 0.02: l.append([b[i * por + q], w[i * por + q]])
				hue.append(l)
			ps.append(v[i])
	var o := {}
	_formas[mi.mesh] = o
	if ps.is_empty():
		return o
	var baja := INF
	for p in ps: baja = minf(baja, p.y)
	o.y0 = 0.02 if k > 0.0 else 0.92
	if o.y0 - baja < (0.09 if k > 0.0 else 0.10):      # pelo corto: no hay que colgar
		o.clear()
		return {}
	o.paso = (o.y0 - baja) * 0.97 / M
	o.r = PackedVector3Array()
	o.raiz = PackedVector3Array()
	o.hue = []
	o.lados = []
	for i in N:
		var dir := Vector3(sin(i * TAU / N), 0, cos(i * TAU / N))
		o.lados.append(dir)
		var ult: Vector3 = Vector3(0, o.y0, 0) + dir * (0.085 if k > 0.0 else 0.13)
		for m in range(0, M + 1):
			var y: float = o.y0 - o.paso * m
			var sum := Vector3.ZERO
			var c := 0
			var pes := {}
			for j in ps.size():
				var p := ps[j]
				if absf(p.y - y) < o.paso * 0.55 and Vector2(p.x, p.z).normalized().dot(Vector2(dir.x, dir.z)) > 0.90:
					sum += p
					c += 1
					if k < 0.0:
						for e: Array in hue[j]: pes[e[0]] = pes.get(e[0], 0.0) + e[1]
			var r := sum / c if c > 0 else ult + Vector3(0, y - ult.y, 0)
			r.y = y
			ult = r
			if m == 0: o.raiz.append(r)
			else: o.r.append(r)
			if k < 0.0:      # los cuatro huesos que mas lo llevan
				var l := []
				var t := 0.0
				for b: int in pes: l.append([b, pes[b]])
				l.sort_custom(func(x: Array, z: Array) -> bool: return x[1] > z[1])
				l = l.slice(0, 4)
				for e: Array in l: t += e[1]
				for e: Array in l: e[1] /= t
				o.hue.append(l)
	return o


## Hasta donde deja acercarse cada parte del cuerpo a cada nudo: nunca mas afuera de donde ya esta en reposo, asi quieto no lo empuja nada.
func _topes(sk: Skeleton3D, f: Dictionary, mi: MeshInstance3D, k: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var base := sk.get_bone_global_rest(sk.find_bone("Bip01 Head")) * mi.transform if k > 0.0 else Transform3D.IDENTITY
	for p: Vector3 in f.r:
		for q: Array in CUERPO:
			var a := _parte(sk, q, true)
			o.append(clampf((base * p).distance_to(Geometry3D.get_closest_point_to_segment(base * p, a[0], a[1])) - 0.003, 0.0, float(q[2]) + 0.012))
	return o


func _parte(sk: Skeleton3D, q: Array, reposo := false) -> Array:
	var a: Transform3D = sk.get_bone_global_rest(_h[q[0]]) if reposo else sk.get_bone_global_pose(_h[q[0]])
	if q[1] != "":
		return [a.origin, (sk.get_bone_global_rest(_h[q[1]]) if reposo else sk.get_bone_global_pose(_h[q[1]])).origin]
	return [a.origin + a.basis.x.normalized() * (0.055 if q[0] == "Head" else 0.03), a.origin + a.basis.x.normalized() * 0.09]


## Lo mismo que hace el dibujo con cada vertice (sobre_pierna): el nudo sale de la pierna hacia afuera del cuerpo, nunca para adentro.
func _sobre(q: Vector3, n: Vector3, esc: float) -> Vector3:
	for i in 4:
		var c: Array = _caps[[8, 10, 9, 11][i]]
		var e: Vector3 = c[1] - c[0]
		var l := maxf(e.length(), 0.01)
		var ej := e / l
		var d := (n + Vector3.UP * clampf(ej.dot(n), 0.0, 1.0) * 0.7).normalized()
		var w: Vector3 = q - c[0]
		var b := d.dot(ej)
		var k := maxf(1.0 - b * b, 0.12)
		var t := clampf((ej.dot(w) - b * d.dot(w)) / k, 0.0, l)
		var s := b * t - d.dot(w)
		var r := lerpf(RADIO[i % 2], RADIO[i % 2 + 1], t / l) * esc
		var m := (w + d * s - ej * t).length_squared()
		if m < r * r: q += d * clampf(s + sqrt((r * r - m) / k), 0.0, 0.40)
	return q


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or human == null or _g.is_empty() and _cuadro > 0:
		return
	if not human.is_visible_in_tree():
		return
	_cuadro += 1
	if _cuadro % 40 == 1:      # se cambio de ropa o de peinado; y siempre ultimo, despues de quien mueve los brazos
		for g: Dictionary in _g:
			if not is_instance_valid(g.ms[0]) or g.ms[0].material_override != g.mats[0]:
				_armar.call_deferred()
				return
		var ult := get_index()
		for i in range(get_index() + 1, sk.get_child_count()):
			if sk.get_child(i) is SkeletonModifier3D: ult = i
		if ult != get_index():
			sk.move_child.call_deferred(self, ult)
	var mundo := sk.global_transform
	var esc := mundo.basis.get_scale().y
	_caps.clear()
	for q: Array in CUERPO:
		var a := _parte(sk, q)
		_caps.append([mundo * (a[0] as Vector3), mundo * (a[1] as Vector3), float(q[2]) * esc])
	if dt <= 0.0:
		return
	# manos y brazos de quien este al lado
	var ajenos := []
	for o in vivos:
		if o != self and o._caps.size() == CUERPO.size() and o._caps[1][0].distance_squared_to(_caps[1][0]) < 2.0:
			for i in [0, 1, 2, 3, 4, 5, 6, 7]: ajenos.append(o._caps[i])
	_t += minf(dt, 0.1)
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_ruido.frequency = 1.0
		_ruido.fractal_type = FastNoiseLite.FRACTAL_NONE
	# El aire relativo al caminar persiste bajo techo. Filtrar la marcha
	# evita que cada oscilación del esqueleto se convierta en una ráfaga.
	var paso := human.global_position - _origen
	_origen = human.global_position
	if not paso.is_finite() or paso.length_squared() > 0.64 or Vuelo.sentado(human):
		_marcha = Vector3.ZERO
	else:
		var avance := Vector3(paso.x, 0, paso.z) / maxf(dt, 0.004)
		_marcha = _marcha.lerp(avance.limit_length(9.0), 1.0 - exp(-dt * 12.0))
	var relativo := viento * clima - _marcha * 0.85
	var sopla := relativo.length() * fuerza
	var hacia := relativo.normalized()
	var cruz := hacia.cross(Vector3.UP).normalized()
	var centro: Vector3 = _caps[1][0]
	var pasos := clampi(ceili(dt / 0.013), 1, 4)
	var h := minf(dt, 0.05) / pasos
	var quieta := Vuelo.sentado(human)
	for g: Dictionary in _g:
		var f: Dictionary = g.f
		var pelo: bool = g.k > 0.0
		var base := mundo * sk.get_bone_global_pose(_h.Head) * (g.ms[0] as MeshInstance3D).transform if pelo else mundo
		if not pelo and quieta:
			g.p.resize(0)
		var rep := PackedVector3Array()
		var raiz := PackedVector3Array()
		if pelo:
			for q: Vector3 in f.r: rep.append(base * q)
			for q: Vector3 in f.raiz: raiz.append(base * q)
		else:
			var sn: Skin = g.ms[0].skin
			var tr := {}
			for i in N * (M + 1):
				var q: Vector3 = f.raiz[i / (M + 1)] if i % (M + 1) == 0 else f.r[i / (M + 1) * M + i % (M + 1) - 1]
				var s := Vector3.ZERO
				for e: Array in f.hue[i]:
					var b: int = e[0]
					if not tr.has(b):
						var hu := sn.get_bind_bone(b)
						tr[b] = sk.get_bone_global_pose(hu if hu >= 0 else sk.find_bone(sn.get_bind_name(b))) * sn.get_bind_pose(b)
					s += (tr[b] as Transform3D) * q * float(e[1])
				s = mundo * (s if not f.hue[i].is_empty() else q)
				if i % (M + 1) == 0: raiz.append(s)
				else: rep.append(s)
		var p: PackedVector3Array = g.p
		var v: PackedVector3Array = g.v
		if p.size() != rep.size() or p[0].distance_squared_to(rep[0]) > 0.6:      # recien empieza, o lo movieron de lugar
			p = rep.duplicate()
			v.resize(rep.size())
			v.fill(Vector3.ZERO)
		# cuanto se movio el cuerpo desde el cuadro anterior
		var antes: PackedVector3Array = g.get("antes", rep)
		var va := PackedVector3Array()
		for i in rep.size(): va.append(((rep[i] - antes[i]) / maxf(dt, 0.004)).limit_length(12.0) if antes.size() == rep.size() else Vector3.ZERO)
		g.antes = rep.duplicate()
		# la rafaga cruza el cuerpo: cada mechon la recibe a su tiempo y la punta despues que la raiz, asi ondula en vez de moverse como un bloque
		var empuje := PackedVector3Array()
		for i in rep.size():
			var m := i % M
			var tt := _t - (rep[i] - centro).dot(hacia) * 0.9 - m * 0.16
			var g8 := i / M
			var raf := 0.55 + 1.05 * _ruido.get_noise_2d(tt * 0.50, 3.0) + 0.55 * _ruido.get_noise_2d(tt * 1.3, 11.0 + g8 * 0.55) + 0.22 * _ruido.get_noise_2d(tt * 2.9, 25.0 + g8 * 0.9)
			var lado := _ruido.get_noise_2d(tt * 0.9, 40.0 + g8 * 0.7)
			var sube := _ruido.get_noise_2d(tt * 1.2, 70.0 + g8 * 0.7)
			var e := (hacia * clampf(raf, -0.1, 1.35) + cruz * lado * 0.8 + Vector3.UP * sube * 0.35)
			if not pelo: e += mundo.basis * (f.lados[g8] as Vector3) / esc * _ruido.get_noise_2d(tt * 1.15, 90.0 + g8 * 1.9) * 0.8      # el borde ondula
			# La tela pesada ofrece menos superficie libre que las puntas del pelo.
			var arrastre := _marcha.length() / 9.0
			e += hacia * arrastre * (0.62 if pelo else 0.32)
			empuje.append(e.limit_length(1.65) * 1.15 * tanh(sopla / 4.0))
		var topes: PackedFloat32Array = g.tope
		var largo: float = f.paso * esc
		for z in pasos:
			for i in rep.size():
				var m := i % M
				var r := rep[i]
				var k := ([110.0, 52.0, 27.0] if pelo else [150.0, 78.0, 46.0])[m] as float
				var tope := largo * (0.42 + 0.40 * m if pelo else 0.34 + 0.26 * m)
				var a := (r - p[i] + empuje[i] * tope) * k - (v[i] - va[i]) * float(([7.0, 4.8, 3.4] if pelo else [9.0, 6.4, 4.6])[m]) - v[i] * 1.5
				var vn := v[i] + a * h
				var q := p[i] + vn * h
				# lo que cuelga no se estira
				var arriba: Vector3 = raiz[i / M] if m == 0 else p[i - 1]
				var ra: Vector3 = raiz[i / M] if m == 0 else rep[i - 1]
				var l := ra.distance_to(r)
				var d := q - arriba
				if d.length() > l * 1.02 or d.length() < l * 0.9: q = arriba + d.normalized() * clampf(d.length(), l * 0.9, l * 1.02)
				# choques
				for c in _caps.size():
					if pelo and c > 7 or not pelo and (c < 4 or c > 7):
						continue
					var cp: Array = _caps[c]
					var cc := Geometry3D.get_closest_point_to_segment(q, cp[0], cp[1])
					var rr := topes[i * CUERPO.size() + c] * esc
					var e := q - cc
					if e.length_squared() < rr * rr and e.length_squared() > 1e-8: q = cc + e.normalized() * rr
				for cp: Array in ajenos:
					var cc := Geometry3D.get_closest_point_to_segment(q, cp[0], cp[1])
					var e := q - cc
					if e.length_squared() < cp[2] * cp[2] and e.length_squared() > 1e-8: q = cc + e.normalized() * float(cp[2])
				var fuera := q - r      # cerca del tope cede de a poco: si choca contra un limite seco se nota el latigazo
				var x := fuera.length() / tope
				if x > 0.65: q = r + fuera / x * (0.65 + 0.35 * tanh((x - 0.65) / 0.35))
				if not pelo:
					q.y = minf(q.y, r.y + largo * 0.16 * (m + 1))      # vuela, pero no se levanta
					q = _sobre(q, mundo.basis * (f.lados[i / M] as Vector3) / esc, esc)
				v[i] = ((q - p[i]) / h).limit_length(9.0)
				p[i] = q
		g.p = p
		g.v = v
		var inv := base.affine_inverse()
		var d_: PackedVector3Array = g.d
		for i in rep.size():
			var j := i / M
			var m := i % M
			var i1 := ((j + 1) % N) * M + m
			var i2 := ((j + N - 1) % N) * M + m
			d_[i] = inv.basis * ((p[i] - rep[i]) * 0.72 + (p[i1] - rep[i1] + p[i2] - rep[i2]) * 0.14)
		g.d = d_
		for m: ShaderMaterial in g.mats: m.set_shader_parameter("nudo", d_)
		if not pelo:
			var pr := PackedVector4Array()
			for i in 6:
				var q := sk.get_bone_global_pose(_h[["L Thigh", "L Calf", "L Foot", "R Thigh", "R Calf", "R Foot"][i]]).origin
				pr.append(Vector4(q.x, q.y, q.z, RADIO[i % 3]))
			for m: ShaderMaterial in g.mats: m.set_shader_parameter("pierna", pr)
		for mi: GeometryInstance3D in g.ms: mi.set_instance_shader_parameter("vuelo", Vector4(0, 0, 0, g.k * minf(fuerza * clima, 3.0) if pelo or not quieta else 0.0))

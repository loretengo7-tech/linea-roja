class_name Rostro
extends SkeletonModifier3D
## La cara de una persona anime: animos con cejas, ojos y boca, parpadeo, labios que acompañan lo que dice, mirada, rubor y lagrimas.
## Se carga solo para quien se ve de cerca (escenas, dialogos, fotos): assets/anime/cara_<cuerpo>.glb reemplaza la cara del cuerpo.

## animo -> {gestos (formas de la malla), y ademas: rubor, llanto, vacio, abre (cuanto quedan abiertos los ojos al parpadear)}
const ANIMOS := {
	"sereno": {},
	"dulce": {"c_dulce": 0.5, "b_dulce": 0.55},
	"feliz": {"c_alegre": 0.6, "b_alegre": 0.45, "b_dulce": 0.35, "rubor": 0.15},
	"risa": {"c_alegre": 0.9, "o_alegre": 1.0, "b_alegre": 0.95, "rubor": 0.35, "agita": 1.0},
	"picara": {"c_enojo": 0.25, "c_dulce": 0.4, "b_dulce": 0.8, "o_cierra_i": 0.0, "rubor": 0.1},
	"guino": {"c_dulce": 0.6, "b_alegre": 0.45, "b_dulce": 0.4, "o_cierra_d": 1.0, "rubor": 0.2},
	"triste": {"c_triste": 0.85, "o_triste": 0.55, "b_triste": 0.5, "baja": 0.35},
	"melancolia": {"c_triste": 0.55, "o_triste": 0.35, "b_dulce": 0.25, "baja": 0.25},
	"llanto": {"c_triste": 1.0, "o_triste": 0.8, "b_triste": 0.9, "llanto": 1.0, "rubor": 0.45, "agita": 0.5},
	"llanto_cerrado": {"c_triste": 1.0, "o_cierra": 0.95, "b_triste": 0.8, "b_a": 0.22, "llanto": 1.0, "rubor": 0.55, "agita": 0.9},
	"sonrisa_llorosa": {"c_triste": 0.8, "c_alegre": 0.2, "o_triste": 0.35, "b_dulce": 0.75, "llanto": 0.85, "rubor": 0.4},
	"vidriosos": {"c_triste": 0.7, "o_triste": 0.4, "b_triste": 0.25, "llanto": 0.34, "rubor": 0.15},
	"enojo": {"c_enojo": 0.9, "o_enojo": 0.7, "b_enojo": 0.7},
	"serio": {"c_enojo": 0.35, "o_enojo": 0.2, "b_baja": 0.25},
	"sorpresa": {"c_sorpresa": 0.9, "o_sorpresa": 0.8, "b_sorpresa": 0.6},
	"miedo": {"c_triste": 0.7, "c_sorpresa": 0.4, "o_sorpresa": 0.7, "b_e": 0.25, "b_triste": 0.35, "tiembla": 1.0},
	"verguenza": {"c_triste": 0.5, "o_triste": 0.25, "b_dulce": 0.3, "b_u": 0.15, "rubor": 1.0, "costado": 0.6},
	"dolor": {"c_triste": 0.8, "c_enojo": 0.4, "o_cierra": 0.75, "b_e": 0.4, "b_enojo": 0.4, "tiembla": 0.5},
	"duda": {"c_sorpresa": 0.35, "c_enojo": 0.2, "b_u": 0.2, "b_baja": 0.2, "costado": 0.5},
	"sueno": {"o_cierra": 0.45, "c_triste": 0.25, "b_o": 0.1},
	"vacio": {"c_triste": 0.15, "vacio": 1.0},
	"ausente": {"c_triste": 0.3, "o_triste": 0.2, "vacio": 0.6, "baja": 0.2},
	"cerrados": {"o_cierra": 1.0, "b_dulce": 0.25},
	"traviesa": {"c_enojo": 0.35, "c_alegre": 0.3, "o_enojo": 0.25, "b_e": 0.30, "b_alegre": 0.35, "rubor": 0.15, "ladea": 0.8},
	"altiva": {"c_enojo": 0.3, "c_sorpresa": 0.2, "o_cierra": 0.38, "b_dulce": 0.35, "baja": -0.5, "ladea": -0.45},
	"tierna": {"c_triste": 0.25, "c_alegre": 0.5, "b_dulce": 0.8, "rubor": 0.5, "ladea": 0.6, "baja": 0.15},
	"puchero": {"c_triste": 0.5, "c_enojo": 0.3, "b_triste": 0.35, "b_u": 0.25, "rubor": 0.35, "baja": 0.2, "ladea": -0.35},
	"carcajada": {"c_alegre": 1.0, "o_alegre": 1.0, "b_alegre": 0.8, "b_a": 0.35, "rubor": 0.4, "agita": 1.0, "ladea": -0.7, "baja": -0.25},
}
const BOCA := {"a": "b_a", "á": "b_a", "e": "b_e", "é": "b_e", "i": "b_i", "í": "b_i", "y": "b_i", "o": "b_o", "ó": "b_o", "u": "b_u", "ú": "b_u"}
const TOPE := {"b_a": 0.92, "b_i": 0.80, "b_u": 0.85, "b_e": 0.85, "b_o": 0.90}      ## apertura de cada vocal cuando grita
const ABIERTAS := ["b_alegre", "b_triste", "b_sorpresa", "b_enojo", "b_a", "b_i", "b_u", "b_e", "b_o"]      ## bocas de animo que muestran los dientes
## como se mueve cada parte: [cuanto espera, respecto de lo que dura el cambio; velocidad; amortiguacion: menos de 1 se pasa un poco y vuelve]
const PARTE := {"c_": [0.0, 1.45, 0.66], "o_": [0.10, 1.7, 0.80], "b_": [0.20, 1.35, 0.70], "m_": [0.25, 1.2, 0.75]}
const RESTO := [0.15, 0.9, 0.85]
const EXTRA := ["rubor", "llanto", "vacio", "agita", "tiembla", "baja", "costado", "ladea"]

var human: Human
var cara: MeshInstance3D
var animo := "sereno"
var fuerza := 1.0
var _atras := false
var mira: Variant = null         ## Vector3 o Node3D al que mira; null = de frente
var dormido := false
var _mat: ShaderMaterial
var _ahora := {}
var _meta := {}
var _vel := 5.0
var _letra := ""
var _pista := []                 ## [segundos, boca, apertura, cuadro actual] de la grabacion que suena
var _de := ""
var _seg := -1.0
var _calla := 1.0                ## cuanto de la boca del animo queda mientras habla
static var _pistas := {}         ## grabacion -> pista tal como sale de tools/voces/labios.py
static var _armadas := {}
var _boca := {}
var capa := {}                   ## lo que pide una actuacion (Actua): forma -> cuanto, encima del animo
var capa_k := 0.0                ## cuanto tapa la actuacion al animo
var cabeza := Vector3.ZERO       ## giro de la actuacion: x hacia su izquierda, y arriba, z ladeada
var ojos := Vector2.ZERO
var fijo := 0.0                  ## 1 = sostiene la mirada: descuenta lo que la animacion ya giro la cabeza
var _emp := {}                   ## velocidad de cada gesto, y lo que le falta para salir
var _demora := {}
var _fija := Vector2.ZERO        ## microsacada: donde se poso el ojo
var _fija_va := Vector2.ZERO
var _salta := 0.6
var _hablo := 9.0
var _guino := 1.5
var _cierra := 0.0
var _t := 0.0
var _giro := Vector2.ZERO
var _ladeo := 0.0                ## cabeza inclinada hacia un hombro
var _indices := {}
var _cabeza := -1
var _cuello := -1
static var _mallas := {}


static func hay(body: String) -> bool: return ResourceLoader.exists("res://assets/anime/cara_%s.glb" % _de_quien(body))


## La ropa con modelo propio usa la cara del cuerpo sobre el que esta hecha.
static func _de_quien(body: String) -> String: return Look.ROPA[body].base if Look.ROPA.has(body) else body


## Pone la cara con gestos a alguien que ya esta armado; null si ese cuerpo no la tiene.
static func en(h: Human) -> Rostro:
	if is_instance_valid(h.rostro):
		return h.rostro
	if h._face == null or h.look.has("kid") or Look.hero(h.look) != "":
		return null
	var a := Look.anime(h.look)
	var body: String = a.cara if a.get("cara", "") != "" else a.body
	if not hay(body):
		return null
	var r := Rostro.new()
	r.human = h
	if not _mallas.has(body):
		var n: Node = (load("res://assets/anime/cara_%s.glb" % _de_quien(body)) as PackedScene).instantiate()
		_mallas[body] = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		n.free()
	h.skeleton.add_child(r)
	r._armar(body)
	h.rostro = r
	return r


func _armar(body: String) -> void:
	_cabeza = human.skeleton.find_bone("Bip01 Head")
	_cuello = human.skeleton.find_bone("Bip01 Neck")
	var rest := human.skeleton.get_bone_global_rest(_cabeza)
	cara = MeshInstance3D.new()
	cara.name = "Cara"
	cara.mesh = _mallas[body]
	cara.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin)
	human.attach("Bip01 Head").add_child(cara)
	_mat = human._face.duplicate()
	_mat.shader = preload("res://shaders/person_rostro.gdshader")
	var info := Human._anime_part(body)
	_mat.set_shader_parameter("ojo_en", Vector3(0.034 * float(info.k) / 0.92, human._eye.x - rest.origin.y, 0.0))
	_mat.set_shader_parameter("edad", clampf((Look.years(human.look) - 50) / 18.0, 0.0, 1.0) if not human.look.has("kid") else 0.0)
	_mat.set_shader_parameter("cuero", 0.0 if int(human.look.get("hair_style", 0)) == 3 or info.has("propio") else 1.0)
	cara.material_override = _mat
	cara.layers = 2
	cara.extra_cull_margin = 0.5
	var ink := Human._outline()
	if ink:
		cara.material_overlay = ink
	for i in cara.mesh.get_blend_shape_count():
		_indices[String(cara.mesh.get_blend_shape_name(i))] = i
	human._face.set_shader_parameter("sin_cara", true)
	_t = randf() * 9.0


## Vuelve a la cara comun y libera la malla.
func quitar() -> void:
	if is_instance_valid(human):
		human.rostro = null
		human._face.set_shader_parameter("sin_cara", false)
	if is_instance_valid(cara):
		cara.get_parent().queue_free()
	queue_free()


## Cambia el animo; `k` cuanto, `seg` lo que tarda.
func poner(que: String, k := 1.0, seg := 0.35) -> void:
	animo = que if ANIMOS.has(que) else "sereno"
	fuerza = k
	_vel = 3.0 / maxf(seg, 0.02)
	# la cara no cambia toda junta: arrancan las cejas, siguen los ojos y al final la boca; el rubor llega solo
	for g: String in _indices.keys() + EXTRA:
		_demora[g] = float(PARTE.get(g.left(2), RESTO)[0]) * minf(seg, 0.8) if seg > 0.06 else 0.0
	_meta = {}
	for g: String in ANIMOS[animo]:
		_meta[g] = float(ANIMOS[animo][g]) * k


## Letra que esta diciendo ahora (la manda el texto que se escribe); vacia = se callo.
func decir(c: String) -> void:
	c = c.to_lower()
	if BOCA.has(c):
		_letra = BOCA[c]
		_hablo = 0.0
	elif c in ["m", "b", "p", " ", ",", "."]:
		_letra = ""
	elif c == "":
		_letra = ""
		_hablo = 9.0


## Labios de una grabacion en ese segundo; vacia = se callo. Devuelve falso si no hay pista (entonces vale `decir`).
func sigue(clave: String, seg: float) -> bool:
	if clave == "":
		_de = ""
		_seg = -1.0
		return false
	if clave != _de:
		_pista = pista(clave)
		_de = clave
	_seg = seg if not _pista.is_empty() else -1.0
	return _seg >= 0.0


## Pista de labios lista para seguir: cada sonido llega a su forma un poco despues de empezar y la suelta un poco antes del siguiente,
## asi la boca pasa de una vocal a la otra como en una persona, y se cierra de verdad en m, b, p y en las pausas.
static func pista(clave: String) -> Array:
	if _pistas.is_empty():
		var t := FileAccess.get_file_as_string("res://assets/voces/labios.json")
		_pistas = JSON.parse_string(t) if t != "" else {"": ""}
	if _armadas.has(clave):
		return _armadas[clave]
	var o := []
	if _pistas.has(clave):
		var ts := PackedFloat32Array([0.0])
		var bs := PackedStringArray([""])
		var ks := PackedFloat32Array([0.0])
		var l: PackedStringArray = String(_pistas[clave]).split(" ", false)
		for i in l.size():
			var n := l[i].length()
			var a := int(l[i].left(n - 2)) * 0.001
			var b := int(l[i + 1].left(l[i + 1].length() - 2)) * 0.001 if i + 1 < l.size() else a + 0.4
			var f := l[i][n - 2]
			var k := int(l[i][n - 1]) / 9.0
			var d := b - a
			var v: String = "b_" + f if f in "aiueo" else "b_u" if f == "n" else ""
			for t: float in [a + minf(d * 0.45, 0.07)] if d < 0.13 else [a + 0.06, b - 0.05]:
				ts.append(maxf(t, ts[-1] + 0.005))
				bs.append(v)
				ks.append(k)
		ts.append(ts[-1] + 0.12)
		bs.append("")
		ks.append(0.0)
		o = [ts, bs, ks]
	if _armadas.size() > 40:
		_armadas.clear()
	_armadas[clave] = o
	return o


## Formas de la boca en un segundo de la pista: {b_a: 0.8, ...}
static func labios(p: Array, seg: float) -> Dictionary:
	var ts: PackedFloat32Array = p[0]
	var i := clampi(ts.bsearch(seg, false) - 1, 0, ts.size() - 2)
	var u := smoothstep(0.0, 1.0, clampf((seg - ts[i]) / maxf(ts[i + 1] - ts[i], 0.001), 0.0, 1.0))
	var o := {}
	for q: Array in [[i, 1.0 - u], [i + 1, u]]:
		var v: String = p[1][q[0]]
		if v != "":
			o[v] = o.get(v, 0.0) + p[2][q[0]] * q[1] * float(TOPE[v])
	return o


func _process(dt: float) -> void:
	if cara == null or not cara.is_visible_in_tree():
		return
	_t += dt
	_hablo += dt
	for g: String in _meta.keys() + _ahora.keys():
		if _demora.get(g, 0.0) > 0.0:
			_demora[g] -= dt
			continue
		var p: Array = PARTE.get(g.left(2), RESTO)
		var x: float = _ahora.get(g, 0.0)
		var v: float = _emp.get(g, 0.0)
		var w: float = minf(_vel * p[1] * (0.45 if g == "rubor" else 1.0), 60.0)
		var n := maxi(ceili(dt * 200.0), 1)
		for q in n:
			v += ((_meta.get(g, 0.0) - x) * w * w - 2.0 * p[2] * w * v) * dt / n
			x += v * dt / n
		_ahora[g] = x
		_emp[g] = v
	# parpadeo: cada 2 a 5 segundos, a veces doble; baja rapido y sube mas despacio
	_guino -= dt
	if _guino < 0.0:
		_guino = randf_range(0.16, 0.24) if randf() < 0.14 else randf_range(1.8, 5.0)
		_cierra = 1.0
	_cierra = maxf(_cierra - dt * 5.4, 0.0)
	var parpado := 1.0 if dormido else smoothstep(1.0, 0.68, _cierra) * smoothstep(0.0, 0.55, _cierra)
	var ya: float = clampf(maxf(_da("o_cierra"), _da("o_alegre")), 0.0, 1.0)
	if capa_k > 0.5: parpado = 0.0      # la actuacion decide cuando cierra los ojos
	var dice := labios(_pista, _seg + 0.03) if _seg >= 0.0 else {}      # la boca se adelanta un pelo al sonido, como al hablar de verdad
	for v: String in ["b_a", "b_i", "b_u", "b_e", "b_o"]:
		if _seg >= 0.0:
			_boca[v] = lerpf(_boca.get(v, 0.0), dice.get(v, 0.0), 1.0 - exp(-55.0 * dt))
		else:
			_boca[v] = lerpf(_boca.get(v, 0.0), 0.62 if v == _letra and _hablo < 0.16 else 0.0, 1.0 - exp(-20.0 * dt))
	_calla = lerpf(_calla, 0.35 if _seg >= 0.0 else 1.0, 1.0 - exp(-9.0 * dt))      # si no, una sonrisa abierta taparia lo que dice
	var suma := 0.0
	for v: String in _boca:
		suma += _boca[v]
	var agita: float = _ahora.get("agita", 0.0) * (0.5 + 0.5 * sin(_t * 13.0))
	for g: String in _indices:
		var k := _da(g)
		if g == "o_cierra":
			k = maxf(k, parpado * (1.0 - ya))
		elif g.begins_with("b_"):
			k = k * (1.0 - 0.55 * minf(suma, 1.0)) * (_calla if g in ABIERTAS else 1.0) + _boca.get(g, 0.0)      # al hablar la sonrisa afloja, no se va
			if g in ["b_alegre", "b_triste"]:
				k *= 1.0 - 0.22 * agita
		elif g == "o_triste" or g == "o_sorpresa" or g.begins_with("o_grande"):
			k *= 1.0 - parpado
		elif g == "c_dulce":
			k += 0.10 * parpado * (1.0 - ya)      # al parpadear la ceja acompaña apenas
		cara.set_blend_shape_value(_indices[g], clampf(k, 0.0, 1.0))
	for g: String in ["rubor", "llanto", "vacio"]:
		_mat.set_shader_parameter(g, clampf(_da(g), 0.0, 1.0))
	# microsacadas: el ojo se posa, y de golpe salta a otro punto cerca; nunca patina
	_salta -= dt
	if _salta < 0.0:
		_salta = randf_range(0.5, 2.4)
		_fija_va = Vector2(randf_range(-1.0, 1.0), randf_range(-0.7, 0.7)) * 0.0007
	_fija = _fija.lerp(_fija_va, 1.0 - exp(-55.0 * dt))


## Cuanto hay de un gesto: el animo de fondo, corrido por la actuacion, mas lo que ella pide.
func _da(g: String) -> float: return float(_ahora.get(g, 0.0)) * (1.0 - capa_k) + float(capa.get(g, 0.0))


## Cabeza y ojos hacia lo que mira, con los limites de un cuello.
func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or _cabeza < 0 or human.current == "sleep":
		return
	var q := Vector2.ZERO
	var a: Vector3 = Vector3.INF
	if mira is Vector3:
		a = mira
	elif is_instance_valid(mira) and mira is Node3D:
		a = mira.global_position + Vector3.UP * (1.42 if mira is Human else 0.0)
	var pose := sk.get_bone_global_pose(_cabeza)
	if a != Vector3.INF:
		var d := sk.global_transform.affine_inverse() * a - (pose.origin + Vector3.UP * 0.05)
		q = Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		if fijo > 0.0:
			var f := pose.basis * sk.get_bone_global_rest(_cabeza).basis.inverse() * Vector3.BACK
			q -= Vector2(atan2(f.x, f.z), asin(clampf(f.y, -1.0, 1.0))) * fijo
		_atras = absf(q.x) > (2.25 if _atras else 2.55)      # lo tiene atras: no se rompe el cuello; con margen, para que no dude en el limite
		if _atras:
			q = Vector2.ZERO
	q += Vector2(-0.35 * float(_ahora.get("costado", 0.0)), -0.42 * float(_ahora.get("baja", 0.0)))
	var tiembla: float = _ahora.get("tiembla", 0.0) + 0.5 * float(_ahora.get("agita", 0.0))
	if q.distance_to(_giro) > 0.55 and _guino > 0.35 and _cierra <= 0.0: _guino = 0.0      # al llevar la vista lejos se parpadea
	_giro = _giro.lerp(q, 1.0 - exp(-6.0 * dt))
	_ladeo = lerpf(_ladeo, float(_ahora.get("ladea", 0.0)), 1.0 - exp(-5.0 * dt))
	var c := Vector2(clampf(_giro.x, -0.95, 0.95), clampf(_giro.y, -0.55, 0.45))
	var ojos_q := (q - c).clamp(Vector2(-0.4, -0.3), Vector2(0.4, 0.3)) + (q - _giro) * 0.5
	c += Vector2(sin(_t * 31.0), sin(_t * 37.0)) * 0.006 * tiembla + Vector2(sin(_t * 0.7), sin(_t * 0.9)) * 0.006 * (1.0 - capa_k)
	c += Vector2(cabeza.x, cabeza.y)
	ojos_q += ojos
	_mat.set_shader_parameter("mirada", Vector2(clampf(ojos_q.x, -0.45, 0.45) * 0.013, clampf(ojos_q.y, -0.3, 0.3) * 0.010) + _fija)
	for e: Array in [[_cuello, 0.35], [_cabeza, 0.65]]:
		var b := Basis(Vector3.BACK, (0.26 * _ladeo + cabeza.z) * e[1]) * Basis(Vector3.UP, c.x * e[1]) * Basis(Vector3.RIGHT, -c.y * e[1])
		if e[0] == _cuello:
			Cuerpo.gira_cuello(sk, _cuello, b)
			continue
		var p := sk.get_bone_global_pose(e[0])
		sk.set_bone_global_pose(e[0], Transform3D(b * p.basis, p.origin))

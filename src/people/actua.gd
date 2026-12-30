class_name Actua
extends Node
## Actuacion por capas: una coreografia mueve por separado cada ceja, cada parpado, la boca, los ojos, la cabeza, el pecho, cada hombro y el peso del cuerpo.
## Cada canal es un resorte propio: sale a su hora, con su velocidad, se pasa de largo o llega blando, y nunca salta aunque la siguiente orden lo agarre a mitad de camino.
## Se suma encima del animo de Rostro y Cuerpo; el parpadeo, la mirada y los labios de la voz siguen andando debajo.
## Uso: Actua.en(h).hacer("feliz_enojo")

signal termino(que: String)

## Como llega cada canal: [amortiguacion, cuantas veces 1/w tarda en llegar]
const MODOS := {"suave": [0.95, 4.5], "firme": [0.72, 3.4], "golpe": [0.50, 2.4], "blando": [0.60, 2.75]}
## Canales del cuerpo. Lo que no esta aca es una forma de la cara (tools/estilo/gestos_extra.py).
## cab_*: cabeza (y: arriba +, x: hacia su izquierda +, l: ladeada) · pecho: hacia adelante + · gira, lado: torso · hom_i, hom_d: hombros · peso: cadera sobre una pierna · aire: pecho inflado
const RITMO := {"cab_y": 1, "cab_x": 1, "cab_l": 1, "ojo_x": 1, "ojo_y": 1, "pecho": 1, "gira": 1, "lado": 1, "hom_i": 1, "hom_d": 1, "peso": 1, "aire": 1}
## Caras que no tienen los gestos sueltos usan el mas parecido de los que traen todas.
const PARES := {"ceja_sube": ["c_sube_i", "c_sube_d"], "ceja_baja": ["c_baja_i", "c_baja_d"], "ceja_pena": ["c_pena_i", "c_pena_d"], "grande": ["o_grande_i", "o_grande_d"],
	"bajo": ["o_bajo_i", "o_bajo_d"], "infla": ["m_infla_i", "m_infla_d"]}
const PARECIDA := {"c_sube_i": ["c_sorpresa", 0.4], "c_sube_d": ["c_sorpresa", 0.4], "c_baja_i": ["c_enojo", 0.5], "c_baja_d": ["c_enojo", 0.5], "c_pena_i": ["c_triste", 0.5], "c_pena_d": ["c_triste", 0.5],
	"o_grande_i": ["o_sorpresa", 0.4], "o_grande_d": ["o_sorpresa", 0.4], "b_puchero": ["b_triste", 0.45], "b_sonrie_i": ["b_dulce", 0.5], "b_sonrie_d": ["b_dulce", 0.5]}

## Coreografias: [segundo, canal, valor, lo que tarda, como llega]. "cero" marca el segundo 0 del guion; lo de antes es la entrada.
const COREO := {
	"feliz_enojo": {"cero": 1.30, "dura": 5.4, "pasos": [
		# --- viene contenta: la risa la hamaca, primero la cabeza y atras el cuerpo
		[-1.30, "o_alegre", 1.0, 0.16, "suave"], [-1.26, "b_alegre", 0.80, 0.22, "blando"], [-1.30, "c_alegre", 0.9, 0.14, "firme"], [-1.20, "rubor", 0.40, 0.50, "suave"],
		[-1.30, "cab_y", -0.10, 0.12, "suave"], [-1.20, "cab_l", 0.17, 0.34, "blando"], [-1.18, "cab_y", 0.05, 0.30, "blando"], [-1.10, "lado", -0.045, 0.40, "blando"], [-1.05, "peso", 0.7, 0.55, "suave"],
		[-1.12, "hom_i", 0.09, 0.22, "blando"], [-1.06, "hom_d", 0.06, 0.24, "blando"], [-0.80, "hom_i", 0.02, 0.30, "suave"], [-0.76, "hom_d", 0.04, 0.30, "suave"],
		[-0.72, "cab_l", -0.13, 0.42, "blando"], [-0.62, "lado", 0.035, 0.46, "blando"], [-0.55, "peso", -0.5, 0.60, "suave"], [-0.60, "b_alegre", 0.62, 0.20, "suave"], [-0.40, "b_alegre", 0.86, 0.20, "blando"],
		[-0.20, "cab_l", 0.0, 0.36, "suave"], [-0.14, "lado", 0.0, 0.40, "suave"], [-0.10, "peso", 0.0, 0.50, "suave"],
		# --- 0.20 se le va la sonrisa: la boca primero, los ojos siguen cerrados
		[0.18, "b_alegre", 0.0, 0.13, "suave"], [0.20, "b_puchero", 0.95, 0.17, "blando"], [0.20, "o_alegre", 0.0, 0.12, "suave"], [0.20, "o_cierra", 1.0, 0.12, "suave"], [0.24, "c_alegre", 0.0, 0.16, "suave"],
		[0.20, "cab_y", -0.17, 0.24, "firme"], [0.27, "pecho", 0.035, 0.28, "suave"], [0.30, "rubor", 0.12, 0.90, "suave"], [0.26, "hom_i", -0.03, 0.26, "suave"], [0.28, "hom_d", -0.03, 0.26, "suave"],
		# --- 0.40 abre los ojos de golpe, todavia con la cabeza baja
		[0.40, "o_cierra", 0.0, 0.08, "suave"], [0.41, "grande", 1.0, 0.11, "golpe"], [0.43, "ceja_sube", 1.0, 0.13, "golpe"], [0.40, "ojo_y", 0.17, 0.07, "suave"], [0.46, "aire", 0.9, 0.24, "firme"],
		# --- 0.70 levanta la cabeza: antes baja un pelo mas, y cada parte sale despues de la anterior
		[0.60, "cab_y", -0.21, 0.12, "suave"], [0.70, "cab_y", 0.07, 0.24, "golpe"], [0.71, "ojo_y", 0.0, 0.20, "suave"], [0.76, "pecho", -0.060, 0.26, "blando"], [0.74, "hom_i", 0.10, 0.20, "golpe"], [0.77, "hom_d", 0.10, 0.20, "golpe"],
		[0.84, "peso", 0.25, 0.40, "suave"], [0.72, "b_puchero", 0.62, 0.18, "firme"], [0.72, "o_sorpresa", 0.35, 0.12, "firme"],
		[1.08, "hom_i", 0.045, 0.40, "suave"], [1.12, "hom_d", 0.045, 0.40, "suave"],
		# --- 1.45 sostiene la mirada: solo afloja la ceja
		[1.45, "ceja_sube", 0.72, 0.35, "suave"], [1.50, "aire", 1.0, 0.25, "suave"],
		# --- 1.70 menton arriba y ojos cerrados, digna
		[1.62, "cab_y", 0.03, 0.10, "suave"], [1.70, "cab_y", 0.30, 0.27, "blando"], [1.70, "cab_l", 0.05, 0.40, "suave"], [1.70, "grande", 0.0, 0.10, "suave"], [1.70, "o_sorpresa", 0.0, 0.10, "suave"], [1.71, "o_cierra", 1.0, 0.11, "suave"],
		[1.74, "ceja_sube", 0.45, 0.25, "suave"], [1.72, "b_puchero", 1.0, 0.20, "firme"], [1.78, "pecho", -0.075, 0.30, "blando"], [1.80, "hom_i", -0.02, 0.26, "suave"], [1.80, "hom_d", -0.02, 0.26, "suave"],
		# --- 2.10 baja la cabeza y se enoja: ceja, cabeza, ojos, cachetes y al final los hombros
		[2.05, "ceja_sube", 0.0, 0.12, "suave"], [2.07, "ceja_baja", 0.95, 0.15, "golpe"], [2.10, "cab_y", -0.17, 0.26, "blando"], [2.12, "cab_x", 0.12, 0.34, "suave"], [2.14, "cab_l", -0.07, 0.36, "blando"], [2.14, "aire", 0.0, 0.30, "suave"],
		[2.16, "o_cierra", 0.36, 0.17, "firme"], [2.18, "bajo", 0.35, 0.20, "suave"], [2.18, "ojo_x", -0.12, 0.09, "suave"], [2.18, "ojo_y", 0.10, 0.12, "suave"], [2.20, "infla", 1.0, 0.22, "blando"], [2.20, "pecho", 0.055, 0.30, "blando"],
		[2.22, "hom_i", 0.15, 0.22, "golpe"], [2.27, "hom_d", 0.14, 0.22, "golpe"], [2.24, "gira", 0.05, 0.40, "suave"], [2.24, "peso", -0.6, 0.45, "suave"], [2.24, "rubor", 0.55, 0.60, "suave"],
		# --- 2.90 afloja: suelta el aire, y cada parte vuelve a su tiempo
		[2.90, "infla", 0.0, 0.45, "suave"], [2.92, "hom_i", -0.03, 0.55, "suave"], [2.96, "hom_d", -0.03, 0.60, "suave"], [2.95, "ceja_baja", 0.0, 0.60, "suave"], [2.98, "cab_y", -0.03, 0.70, "suave"], [3.02, "pecho", 0.0, 0.70, "suave"],
		[3.05, "o_cierra", 0.0, 0.40, "suave"], [3.05, "bajo", 0.0, 0.50, "suave"], [3.08, "ojo_x", 0.0, 0.10, "suave"], [3.08, "ojo_y", 0.0, 0.14, "suave"], [3.06, "cab_x", 0.0, 0.75, "suave"], [3.10, "cab_l", 0.0, 0.80, "suave"], [3.12, "b_puchero", 0.0, 0.55, "suave"],
		[3.10, "gira", 0.0, 0.80, "suave"], [3.15, "peso", 0.0, 0.90, "suave"], [3.45, "hom_i", 0.0, 0.50, "suave"], [3.48, "hom_d", 0.0, 0.50, "suave"], [3.45, "cab_y", 0.0, 0.50, "suave"], [3.20, "rubor", 0.0, 1.20, "suave"]]},
}

var human: Human
var cara: Rostro
var cuerpo: Cuerpo
var que := ""
var seg := 0.0                   ## segundo del guion por el que va; negativo = la entrada
var ritmo := 1.0                 ## 0.5 = a media velocidad, para mirarla
var _pasos := []
var _i := 0
var _fin := 0.0
var _r := {}                     ## canal -> [valor, velocidad, meta, w, amortiguacion]
var _suelta := 0.0


static func en(h: Human) -> Actua:
	if is_instance_valid(h.actua):
		return h.actua
	var c := Rostro.en(h)
	if c == null:
		return null
	var a := Actua.new()
	a.name = "Actua"
	a.human = h
	a.cara = c
	a.cuerpo = Cuerpo.en(h)
	a.process_priority = -1      # antes que la cara
	h.add_child(a)
	h.actua = a
	return a


func hacer(cual: String) -> void:
	if not COREO.has(cual):
		return
	que = cual
	seg = -float(COREO[cual].cero)
	_fin = float(COREO[cual].dura) + seg
	_i = 0
	_pasos = []
	for p: Array in COREO[cual].pasos:
		for c: String in PARES.get(p[1], [p[1]]):
			# lo de cada lado no sale junto: una milesima de vida, siempre la misma
			_pasos.append([p[0] + (0.016 if c.ends_with("_d") else 0.0), c, p[2], p[3], p[4]])
	_pasos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for c: String in _r: _lleva(c, 0.0, 0.25, "suave")
	set_process(true)


## Una orden suelta para un canal, por encima de lo que este haciendo.
func _lleva(canal: String, valor: float, tarda: float, como: String) -> void:
	var m: Array = MODOS[como]
	var r: Array = _r.get_or_add(canal, [0.0, 0.0, 0.0, 10.0, 1.0])
	r[2] = valor
	r[3] = m[1] / maxf(tarda, 0.03)
	r[4] = m[0]


func corta() -> void:
	_pasos = []
	_i = 0
	_fin = seg
	for c: String in _r: _lleva(c, 0.0, 0.35, "suave")


func _process(dt: float) -> void:
	dt = minf(dt, 0.1) * ritmo
	if que != "":
		seg += dt
		while _i < _pasos.size() and _pasos[_i][0] <= seg:
			var p: Array = _pasos[_i]
			_lleva(p[1], p[2], p[3], p[4])
			_i += 1
		if _i >= _pasos.size() and seg >= _fin:
			var t := que
			que = ""
			termino.emit(t)
	var n := maxi(ceili(dt * 240.0), 1)
	var h := dt / n
	var quieto := que == ""
	for c: String in _r:
		var r: Array = _r[c]
		for q in n:
			r[1] += ((r[2] - r[0]) * r[3] * r[3] - 2.0 * r[4] * r[3] * r[1]) * h
			r[0] += r[1] * h
		quieto = quieto and absf(r[0]) < 0.0008 and absf(r[1]) < 0.002 and r[2] == 0.0
	# mientras actua, el animo de fondo se corre
	_suelta = move_toward(_suelta, 1.0 if que != "" else 0.0, dt * (5.0 if que != "" else 1.6))
	cara.capa_k = smoothstep(0.0, 1.0, _suelta)
	cara.capa.clear()
	for c: String in _r:
		if RITMO.has(c):
			continue
		if cara._indices.has(c) or c in Rostro.EXTRA:
			cara.capa[c] = cara.capa.get(c, 0.0) + _r[c][0]
		elif PARECIDA.has(c):
			cara.capa[PARECIDA[c][0]] = cara.capa.get(PARECIDA[c][0], 0.0) + _r[c][0] * PARECIDA[c][1]
	cara.cabeza = Vector3(_v("cab_x"), _v("cab_y"), _v("cab_l"))
	cara.ojos = Vector2(_v("ojo_x"), _v("ojo_y"))
	if cuerpo:
		for c: String in Cuerpo.CAPA: cuerpo.capa[c] = _v(c)
	if quieto and _suelta == 0.0:
		_r.clear()
		cara.capa.clear()
		set_process(false)


func _v(c: String) -> float: return _r[c][0] if _r.has(c) else 0.0

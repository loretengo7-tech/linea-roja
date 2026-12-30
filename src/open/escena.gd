class_name Escena
extends Node3D
## Una escena de la historia: ubica a los actores, los hace caminar, abrazarse, llorar o reir, y corta entre planos como en un anime.
## El guion llega en renglones: [quien, texto, animo, gesto, plano], acciones {"do": [...]}, opciones {"op": [...]} y renglones que
## dependen de lo que se eligio antes {"si": marca, "l": renglon}.

const FIJOS := ["manos_atras", "cruza_brazos", "llora", "llora_rodillas", "abraza_a", "abraza_b", "frio", "cabeza_baja", "mira_cielo", "estira_mano", "mano_hombro", "mira_muneca", "farol", "susurra", "mano_pecho", "sit", "floor", "warm", "pray", "hold", "swing", "sleep", "e_tiembla", "e_llora_piso", "e_piso", "e_arrodilla", "e_reza"]      ## quedan hasta el gesto siguiente
const QUIETO := ["abraza_a", "abraza_b", "mira_cielo", "sit", "floor", "warm", "swing", "sleep", "llora_rodillas", "e_llora_piso", "e_piso", "e_arrodilla", "e_reza"]      ## no gira el cuerpo con esto
const MOMENTO := ["llora", "cabeza_baja", "mira_cielo", "mira_muneca", "susurra", "estira_mano", "mano_hombro"]      ## duran ese renglon: en el proximo renglon propio se sueltan
const SUELO := ["llora_rodillas", "e_llora_piso", "e_piso", "e_arrodilla", "e_reza"]
const INTENSO := ["llanto", "llanto_cerrado", "sonrisa_llorosa", "vidriosos", "miedo", "dolor", "vacio", "ausente", "verguenza", "sorpresa"]
## Lo que hacen las manos cuando el guion no pide nada especial. Vacio = habla con el movimiento comun.
const MANOS := {
	"dulce": ["", "abre_manos", "", "aprieta_manos"], "feliz": ["abre_manos", "", "aprieta_manos"], "risa": ["", "tapa_boca"],
	"picara": ["se_inclina", "mano_cintura", "manos_atras", ""], "guino": ["mano_cintura", "se_inclina"], "sonrisa_llorosa": ["mano_pecho", "aprieta_manos", "", "aprieta_ropa"],
	"llanto": ["aprieta_ropa", "mano_pecho", "aprieta_manos"], "llanto_cerrado": ["aprieta_ropa", "tapa_boca", "aprieta_manos"], "vidriosos": ["aprieta_ropa", "", "mano_pecho"],
	"melancolia": ["", "aprieta_manos", "manos_atras", "aprieta_ropa"], "triste": ["aprieta_ropa", "", "cabeza_baja"], "sorpresa": ["", "manos_boca", "abre_manos"],
	"duda": ["think", "", "abre_manos", "mano_nuca"], "verguenza": ["mano_nuca", "aprieta_ropa", "mano_mejilla"], "enojo": ["punos", "abre_manos"], "serio": ["", "cruza_brazos", "abre_manos"],
	"miedo": ["abraza_sola", "aprieta_manos"], "dolor": ["mano_pecho", "abraza_sola"], "vacio": ["mira_manos", "cabeza_baja"], "sereno": ["", "abre_manos", "manos_atras"], "": ["", "abre_manos", ""],
}
const JOVEN := ["se_inclina", "mano_nuca", "mano_mejilla", "manos_boca"]      ## no van con la gente mayor
const BRAZOS := ["cheer", "victory", "saluda", "saluda_dos", "wave", "abre_manos", "point", "salute"]
const TOCA := ["abraza_a", "abraza_b", "mano_hombro", "hold", "llora_rodillas", "farol", "photo"]      ## la mano esta apoyada en algo: el cuerpo se mueve apenas
const APOYA := ["mano_pecho", "tapa_boca", "manos_boca", "mano_mejilla", "mano_nuca", "cruza_brazos", "manos_atras", "se_inclina", "abraza_sola", "frio", "susurra", "seca_lagrima", "llora", "pray", "think", "cabeza_baja", "aprieta_manos", "mano_cintura", "sit", "floor", "warm", "e_tiembla", "e_llora_piso", "e_piso", "e_arrodilla", "e_reza"]      ## las manos se quedan quietas; hablan la cabeza y el torso
const PASO := 1.45
const CORRE := 4.4

class Actor:
	var who := ""
	var n: Node3D                 ## Human o gato
	var h: Human
	var cara: Rostro
	var cuerpo: Cuerpo
	var manos := 0                ## por donde va en MANOS
	var propio := true            ## lo creo la escena: se libera al terminar
	var meta := Vector3.INF
	var vel := PASO
	var rumbo := 0.0
	var paisaje := false          ## se puso a mirar el paisaje con los demas: al conversar se da vuelta
	var mira := ""                ## a quien mira; vacio = a quien habla
	var gesto := ""
	var frase := 0                ## por cual va de su renglon
	var desde := 0.0              ## hace cuanto que esta en ese gesto
	var animo := "sereno"
	var se_va := false
	var alto := 1.6
	var cuelga: Node3D            ## farol en la mano: cuelga derecho aunque levante el brazo
	var colgo := Vector3.INF
	var vaiven := Vector3.ZERO
	var asiento: Array = []       ## donde esta sentado: [lugar, rumbo, pose]

var run: StoryRun
var world: OpenWorld
var on := false
var gente: Dictionary = {}        ## quien -> Actor
var habla := ""
var step := {}
var lineas: Array = []
var i := -1
var ops: Array = []
var _o := Vector3.ZERO
var _f := Vector3.BACK
var _s := Vector3.RIGHT
var _vista := Vector3.FORWARD
var _k := 0
var _ocupada := false             ## corre una accion con pausa
var _pegar: Array = []           ## abrazo que se esta cerrando: [quien va, el otro, desde, hasta]
var _cam := {}
var _turno := 0
var _luces: Node3D
var _espera := 0.0
var _mudo := 0.0
var _asintio := 0
var _con_voz := false             ## el renglon tiene voz grabada


func setup(r: StoryRun) -> void:
	run = r
	world = r.world


# ---------------------------------------------------------------- armar y desarmar

var hasta := -1                          ## de a dos: renglon por el que va quien guia
var elegidas: Array[int] = []            ## y lo que se eligio, en orden


func empezar(st: Dictionary) -> void:
	step = st
	on = true
	_k += 1
	var k := _k
	i = -1
	ops = []
	lineas = st.lines.duplicate()
	habla = ""
	_turno = 0
	_ocupada = true
	hasta = -1
	elegidas = []
	world.ui._apply()
	run.panel.bars(true)
	await run.panel.velo(Color.BLACK, 1.0, 0.25)
	if _k != k or not on:
		return
	_armar()
	await _preparar()
	if _k != k or not on:
		return
	run._take_cam()
	_plano("grupo", _principal())
	var primero: Variant = lineas[0] if not lineas.is_empty() else null
	var corre: bool = primero is Dictionary and primero.has("do") and primero.do[0] in ["negro", "blanco"]
	if not corre:
		run.panel.velo(Color.BLACK, 0.0, 0.45)
	_ocupada = false
	seguir()


## Hornea los gestos de la escena con la pantalla en negro, para que ninguno trabe al aparecer.
func _preparar() -> void:
	var g := {"estira_mano": true, "sostiene": true, "muestra": true, "tiene": true} if lineas.any(func(l: Variant) -> bool: return l is Dictionary and l.has("do") and l.do[0] in ["da", "lleva", "mira_cosa", "junta"]) else {}
	for e: Variant in lineas:
		var l: Variant = e.l if e is Dictionary and e.has("l") else e
		if l is Array:
			g[_t(l, 3)] = true
			if _t(l, 3) == "":
				for q: String in MANOS.get(_t(l, 2), MANOS[""]):
					g[q] = true
		elif l is Dictionary and l.has("do") and l.do[0] == "abraza":
			g["abraza_a"] = true
			g["abraza_b"] = true
	g.erase("")
	var t := Time.get_ticks_msec()
	var hechos := {}
	for w: String in gente:
		var h: Human = gente[w].h
		if h == null or hechos.has(h._sex):
			continue
		hechos[h._sex] = true
		for q: String in g:
			if not h.anim.has_animation(q):
				h.knows(q)
				if Time.get_ticks_msec() - t > 12:
					await get_tree().process_frame
					t = Time.get_ticks_msec()


func _principal() -> String: return step.get("who", "akari")


func _armar() -> void:
	var at := LifeStory.place(step.at)
	_o = run._floor(at)
	_f = LifeStory.facing(step.at)
	if _f == Vector3.ZERO:
		_f = run._long_dir(_o, 6.0) if Utileria.PUESTAS.get(step.get("puesta", ""), {}).has("vista") else run._open_dir(_o, 7.0)
	_f = (_f * Vector3(1, 0, 1)).normalized()
	if is_instance_valid(run.puesta) and run.puesta.has_meta("f"):      # ya estaba armada mientras se esperaba
		_f = run.puesta.get_meta("f")
	_s = Vector3(-_f.z, 0, _f.x)
	_vista = -_f if step.at.begins_with("w:") and step.at.count(":") > 3 else run._long_dir(_o, 6.0)      # con rumbo propio, atras queda lo que hay que ver
	if step.has("puesta") and not is_instance_valid(run.puesta):
		run.montar(_o, _f)
	if world.fleet.driving:
		world.leave_car(true)
	world.traffic.clear_near(_o, 9.0)
	world.via.traffic.clear_near(_o, 12.0)
	var p := _principal()
	var pos := {p: Vector2(0, 0), "yo": Vector2(0, 1.75), "akari": Vector2(1.15, 1.35), "yo2": Vector2(-1.1, 1.6)}
	if p == "akari":
		pos.akari = Vector2.ZERO
	if p == "yo":
		pos.yo = Vector2.ZERO
	var quienes: Array = [p] if p != "yo" else []
	var n := 0
	for c: Array in step.get("con", []):
		if not c[0] in quienes:
			quienes.append(c[0])
		if c.size() > 2:
			pos[c[0]] = Vector2(c[1], c[2])
	for l: Variant in lineas:
		var w := _quien_habla(l)
		if w != "" and not w in quienes and not w in ["yo", "yo2", "?", "voz", "narra"] and not Life.story.cast(w).is_empty():
			quienes.append(w)
	if not "yo" in quienes and not step.get("sin_yo", false):
		quienes.append("yo")
	if run.mate and not step.get("sin_yo", false):
		quienes.append("yo2")
	for w: String in quienes:
		if not pos.has(w):
			pos[w] = [Vector2(-1.15, 0.15), Vector2(1.25, -0.1), Vector2(-1.9, 1.0), Vector2(2.0, 0.7)][mini(n, 3)]
			n += 1
		poner(w, sitio(pos[w]))
	for w: String in gente:      # cada uno en su lugar de la mesa, del banco o de la orilla
		var s := Utileria.asiento(step.get("puesta", ""), w)
		if not s.is_empty():
			_sentar(gente[w], s)
	for w: String in gente:
		var a: Actor = gente[w]
		if not a.asiento.is_empty():
			continue
		var hacia := (_o + _f * 0.9 if w != p else _o + _f * 1.75) - a.n.global_position
		if gente.size() == 1:
			hacia = _f
		a.rumbo = atan2(-hacia.x, -hacia.z) if hacia.length() > 0.2 else atan2(-_f.x, -_f.z)
		a.n.rotation.y = a.rumbo
	for c: Array in step.get("con", []):
		if c.size() > 3 and c[3] != "":
			animo(gente[c[0]], c[3], 0.01)
		if c.size() > 4 and c[4] != "":
			gesto(gente[c[0]], c[4], 0.0)
		if c.size() > 5 and c[5] == "despues":      # entra mas tarde, con "aparece"
			gente[c[0]].n.visible = false
	world.walker.hide_away(true)
	_despejar(true)
	_escampa(true)


func _quien_habla(l: Variant) -> String:
	if l is Array:
		return l[0]
	if l.has("l"):
		return _quien_habla(l.l)
	return ""


## Lugar de la escena: x hacia el costado, y hacia adelante. Si hay una pared en el medio, queda de este lado.
## Si queda apretado contra la pared, se corre alrededor hasta donde haya lugar y nadie parado.
func sitio(v: Vector2) -> Vector3:
	var l := v.length()
	if l < 0.05:
		return run._floor(_o)
	var mejor := _o
	var nota := -INF
	for q: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6]:
		var u := v.rotated(q)
		var d := (_s * u.x + _f * u.y).normalized()
		var h := run._ray(_o + Vector3.UP, _o + Vector3.UP + d * (l + 0.35))
		var r := l if h.is_empty() else clampf(Vector2(h.position.x - _o.x, h.position.z - _o.z).length() - 0.35, 0.0, l)
		var p := _o + d * r
		var cerca := 9.0
		for w: String in gente:
			if gente[w].n.visible:
				cerca = minf(cerca, Vector2(gente[w].n.global_position.x - p.x, gente[w].n.global_position.z - p.z).length())
		var sube := absf(run._floor(p).y - run._floor(_o).y)      # nada de quedar parado arriba de un cantero o una baranda
		var va := r / l * 2.0 + minf(cerca, minf(0.7, l)) * 3.0 - absf(q) * 0.5 - (6.0 * minf(sube, 1.0) if sube > 0.32 else 0.0)
		if va > nota:
			nota = va
			mejor = p
		if q == 0.0 and r > l * 0.8 and sube < 0.32 and cerca > minf(0.6, l * 0.9):
			break      # entra donde dice el guion
	return run._floor(mejor)


func poner(w: String, p: Vector3) -> Actor:
	var a := Actor.new()
	a.who = w
	if w in ["yo", "yo2"]:
		var mio := (w == "yo") == run.boss or run.mate == 0
		var l: Dictionary = Life.s.look
		if not mio and world.net.friends.has(run.mate):
			var fr: Variant = world.net.friends[run.mate].node
			l = fr.look if is_instance_valid(fr) and fr is Human else l
		if w == "yo" and not "hilo" in l.get("acc", []):      # el hilo rojo de la historia, se vista como se vista
			l = l.duplicate(true)
			l.acc = Array(l.get("acc", [])) + ["hilo"]
		a.h = Human.create(l, true)
		a.n = a.h
		world.add_child(a.n)
	elif w == "akari" and is_instance_valid(run.comp.h):
		a.h = run.comp.h
		a.n = a.h
		a.propio = false
		run.comp.prestar(true)
	elif run._cast.has(w) and is_instance_valid(run._cast[w].node):
		a.n = run._cast[w].node
		a.h = a.n as Human
		a.propio = false
	else:
		a.n = run.crear(w)
		a.h = a.n as Human
	a.n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	a.n.visible = true
	a.n.global_position = p
	if a.h:
		a.cara = Rostro.en(a.h)
		a.cuerpo = Cuerpo.en(a.h)
		a.h.play("idle", 1.0, 0.0)
		if a.cara:
			a.cara.poner("sereno", 1.0, 0.01)
	else:
		a.alto = 0.26
	gente[w] = a
	return a


func terminar() -> void:
	if not on:
		return
	on = false
	_k += 1
	_despejar(false)
	_escampa(false)
	luces(false)
	for z in _cosas:
		if is_instance_valid(z): get_tree().create_timer(90.0).timeout.connect(z.queue_free)
	_cosas.clear()
	if is_instance_valid(_flota):      # siguen un rato rio abajo
		get_tree().create_timer(40.0).timeout.connect(_flota.queue_free)
		_flota = null
	var fin: Vector3 = gente.yo.n.global_position if gente.has("yo") and gente.yo.n.visible else Vector3.INF
	var yaw: float = gente.yo.n.rotation.y if gente.has("yo") else 0.0
	_pegar.clear()
	for w: String in gente:
		var a: Actor = gente[w]
		if not is_instance_valid(a.n):
			continue
		if a.h:
			a.h.drop_mesh()
			if a.h.prop_id != "":
				a.h.prop("")
			if not a.asiento.is_empty():
				a.h.play("idle", 1.0, 0.0)
			Abrazo.soltar(a.h)
			if a.cara and is_instance_valid(a.cara):
				a.cara.poner("sereno")
				a.cara.sigue("", -1.0)
				a.cara.decir("")
				a.cara.mira = null
		if w == "akari" and not a.propio:
			run.comp.prestar(false, a.n.visible)
		elif a.propio:
			a.n.queue_free()
		elif a.h:
			a.h.play("idle")
			run._cast[w].pos = a.n.global_position
	gente = {}
	world.walker.hide_away(false)
	if fin.is_finite() and world.solid_at(fin):
		world.walker.place(fin + Vector3.UP * 0.05, yaw)
	run.panel.velo(Color.BLACK, 0.0, 0.4)


## Si por azar justo llueve, durante la escena para: la lluvia queda para cuando la pide el guion.
var _seco := false
func _escampa(si: bool) -> void:
	if si and Life.s.weather == "" and Life.shared_weather == "" and Life.weather() in ["drizzle", "rain", "storm"]:
		_seco = true
		Life.shared_weather = "partly"
		world.sky.snap(Life.hour(), "partly")
	elif not si and _seco:
		_seco = false
		Life.shared_weather = ""


## Los peatones que quedaron adentro de la escena esperan afuera.
func _despejar(si: bool) -> void:
	world.traffic.corte = _o if si else Vector3.INF
	world.crowd.corte = Vector3.INF
	ShibFolk.corte = _o if si else Vector3.INF
	if si:
		world.crowd.despeja(_o)
		world.traffic.clear_near(_o, world.traffic.CORTE + 2.0)


# ---------------------------------------------------------------- guion

func tap() -> void:
	if not on or _ocupada or not ops.is_empty():
		return
	if run.panel.typing():
		run.panel.full()
		return
	seguir()


## Hace las acciones que sigan y muestra el proximo renglon.
func seguir() -> void:
	var k := _k
	while on and _k == k:
		i += 1
		if i >= lineas.size():
			run._talk_end()
			return
		var l: Variant = lineas[i]
		if l is Dictionary and l.has("si"):
			if Life.story.marca(l.si) == bool(l.get("no", false)):
				continue
			l = l.l
		if l is Dictionary and l.has("do"):
			_ocupada = true
			await hacer(l.do)
			if _k != k or not on:
				return
			_ocupada = false
			continue
		if l is Dictionary and l.has("op"):
			ops = l.op
			run.panel.full()
			run.panel.choose(ops)
			if run.mate and run.boss:
				run._say.rpc_id(run.mate, run.st, i)
			return
		decir(l)
		if run.mate and run.boss:
			run._say.rpc_id(run.mate, run.st, i)
		return


func elegir(n: int) -> void:
	if ops.is_empty() or n < 0 or n >= ops.size():
		return
	var o: Array = ops[n]
	ops = []
	run.panel.unchoose()
	if o.size() > 2 and o[2] != "":
		Life.story.marcar(o[2])
	var mas: Array = [["yo", o[0]]] if not o[0].begins_with("(") else []
	mas.append_array(o[1])
	lineas = lineas.slice(0, i + 1) + mas + lineas.slice(i + 1)
	seguir()


func decir(e: Array) -> void:
	var w: String = e[0]
	var a: Actor = gente.get(w)
	habla = w if a else habla
	var tapa := false      # alguien con los brazos en alto taparia al que habla en una toma por encima del hombro
	for q: String in gente:      # los demas escuchan
		var b: Actor = gente[q]
		if b != a and b.gesto in BRAZOS:
			tapa = true
		if b != a and b.h and not b.gesto in FIJOS and b.meta == Vector3.INF:
			if b.gesto == "" or not b.animo in INTENSO:      # con el corazon en la mano no se baja la guardia de golpe
				_reposo(b, 0.55)
	if a:
		a.desde = 0.0
		a.frase = 0
		if _t(e, 2) != "":
			animo(a, e[2])
		if _t(e, 3) != "":
			gesto(a, e[3])
		elif a.h and (not a.gesto in FIJOS or a.gesto in MOMENTO) and a.meta == Vector3.INF:
			var g := _manos(a, _t(e, 2))
			if g != "":
				gesto(a, g, 0.5)
			else:
				if a.h.prop_id != "" or not a.asiento.is_empty():
					_reposo(a)
				else:
					a.gesto = ""
					a.h.play("talk2" if _turno % 3 == 2 and a.h.knows("talk2") else "talk", 1.0, 0.45)
	if w == "akari" and w != _principal() and a and a.h and a.mira == "" and a.meta == Vector3.INF and not a.gesto in FIJOS and gente.has("yo") and gente.has(_principal()):      # medio cuerpo hacia quien juega
		_girar(a, (gente["yo"].n.global_position + gente[_principal()].n.global_position) * 0.5)
	if a and a.h and a.paisaje and a.meta == Vector3.INF and not a.gesto in QUIETO and _t(e, 4) in ["", "cara", "ojos", "medio", "hombro", "dos"]:      # miraba el paisaje: para hablar se da vuelta
		_vuelve(a)
	run._voice(w, e[1])
	_turno += 1
	var c := _t(e, 4)
	if c == "" and a:
		c = "cara" if _t(e, 2) in INTENSO else ["hombro", "medio", "hombro", "perfil", "cara"][_turno % 5]
	if tapa and c in ["hombro", "medio"]:
		c = "cara"
	if c != "":
		_plano(c, w if a else _principal())
	run.panel.say("" if w == "narra" else run.speaker(w), StoryRun.dicho(e[1]), w == "narra")
	_espera = 0.0
	_con_voz = AudioManager.hablando()


## Gesto para un renglon sin gesto propio. Va en orden y no al azar: de a dos se ve lo mismo en los dos telefonos.
func _manos(a: Actor, m: String) -> String:
	if a.h.hold or _dos(a):      # tiene algo en las manos
		return ""
	var l: Array = MANOS.get(m if m != "" else a.animo, MANOS[""])
	for n in l.size():
		var g: String = l[a.manos % l.size()]
		a.manos += 1
		if g in JOVEN and Look.years(a.h.look) > 45 or g != "" and g == a.gesto or g != "" and not a.h.knows(g):
			continue
		return g
	return ""


static func _t(e: Array, n: int) -> String: return e[n] if e.size() > n else ""


## Termina la escena sin esperar: respeta las marcas y se detiene en las decisiones.
func saltar() -> void:
	if not on or not ops.is_empty():
		return
	_k += 1
	_ocupada = false
	while i < lineas.size() - 1:
		i += 1
		var l: Variant = lineas[i]
		if l is Dictionary and l.has("op") and l.op.any(func(o: Array) -> bool: return o.size() > 2 and o[2] != ""):
			ops = l.op
			run.panel.velo(Color.BLACK, 0.0, 0.2)
			run.panel.choose(ops)
			return
		if l is Dictionary and l.has("do") and l.do[0] in ["marca", "hora", "clima", "musica", "roja", "foto"]:
			hacer(l.do)
	run._talk_end()


# ---------------------------------------------------------------- acciones

func hacer(d: Array) -> void:
	var a: Actor = gente.get(d[1]) if d.size() > 1 else null
	if a and not a.asiento.is_empty() and d[0] in ["camina", "corre", "va", "abraza", "separa", "vase", "para"] or d[0] == "abraza" and gente.has(d[2]) and not gente[d[2]].asiento.is_empty():
		if a: _parar(a)
		if d[0] == "abraza": _parar(gente[d[2]])
		await _pausa(0.45)
	match String(d[0]):
		"para": pass
		"sienta":      # sienta quien costado adelante [giro] [alto] : en el piso, la orilla o un escalon
			if a and a.h:
				_sentar(a, [d[2], d[3], d[4] if d.size() > 4 else 0, d[5] if d.size() > 5 else 0.0, "floor" if d.size() < 6 else "sit"])
		"da": await _da(d[1], d[2], d[3])
		"junta":      # levanta algo del piso o de la mesa
			if a and a.h:
				gesto(a, "take", 0.25)
				await _pausa(0.55)
				_toma(a, d[2])
		"mira_cosa":      # se lo acerca para mirarlo
			if a and a.h:
				if d.size() > 2:
					_toma(a, d[2])
				gesto(a, "sostiene" if _dos(a) else "muestra")
		"guarda":
			if a and a.h:
				a.h.drop_mesh()
				a.h.prop("")
				a.cuelga = null
				if a.gesto in ["sostiene", "muestra", "farol"]:
					_reposo(a)
		"camina", "corre":
			if a:
				a.meta = sitio(Vector2(d[2], d[3]))
				a.vel = PASO if d[0] == "camina" else CORRE
				a.gesto = ""
				if d.size() > 4:
					await _llega(a)
		"va":      # se acerca a otro
			var b: Actor = gente.get(d[2])
			if a and b:
				var v := (a.n.global_position - b.n.global_position) * Vector3(1, 0, 1)
				a.meta = run._floor(b.n.global_position + v.normalized() * (float(d[3]) if d.size() > 3 else 0.85))
				a.gesto = ""
				await _llega(a)
				_girar(a, b.n.global_position)
				_girar(b, a.n.global_position)
		"abraza":
			var b: Actor = gente.get(d[2])
			if a and b:
				var v := (a.n.global_position - b.n.global_position) * Vector3(1, 0, 1)
				v = v.normalized() if v.length() > 0.1 else _s
				a.vel = CORRE if d.size() > 3 and d[3] == "corre" else PASO
				a.meta = run._floor(b.n.global_position + v * 0.56)
				_girar(b, a.meta)
				await _llega(a)
				_girar(a, b.n.global_position)
				gesto(a, "abraza_a", 0.3)
				gesto(b, "abraza_b", 0.3)
				var junto := Abrazo.juntar(a.h, b.h) if a.h and b.h else 0.33
				_pegar = [a, b, a.n.global_position, b.n.global_position + v * junto]
				await _pausa(Abrazo.ENTRA + 0.1)
		"suelta":
			if a:
				_soltar(a)
				a.gesto = ""
				if a.h:
					a.h.drop_mesh()
					a.h.prop("")
					a.h.play("idle", 1.0, 0.4)
		"separa":
			if a:
				if _soltar(a):
					await _pausa(0.35)
				a.gesto = ""
				a.h.play("idle", 1.0, 0.4)
				a.meta = run._floor(a.n.global_position + a.n.global_basis.z * 0.7)
				a.vel = 0.9
		"mira": 
			if a:
				a.mira = d[2]
				a.paisaje = false
				if gente.has(d[2]):
					_girar(a, gente[d[2]].n.global_position)
				elif d[2] == "vista":
					_girar(a, a.n.global_position + _vista * 5.0)
				elif d[2] == "afuera":
					_girar(a, a.n.global_position + (a.n.global_position - _centro()) + _f * 0.01)
		"vista":      # todos miran el paisaje
			for w: String in gente:
				gente[w].mira = "vista"
				gente[w].paisaje = true
				_girar(gente[w], gente[w].n.global_position + _vista * 5.0)
		"gesto": if a: gesto(a, d[2])
		"animo": if a: animo(a, d[2])
		"lleva":
			if a and a.h and Utileria.hay(d[2]):
				_toma(a, d[2])
				_reposo(a)
			elif a and a.h:
				a.h.hold_mesh(StoryProps.mesh(d[2]), StoryProps.agarre(d[2]))
				a.cuelga = null
				if d[2] == "farol" and a.h.hold:
					a.cuelga = a.h.hold.get_child(0)
					a.cuelga.top_level = true
					var o := OmniLight3D.new()      # le ilumina la cara y la ropa
					o.light_color = Color(1.0, 0.66, 0.34)
					o.light_energy = 0.32      # pareja: con el farol al lado de la cara no la quema
					o.omni_attenuation = 0.4
					o.light_specular = 0.0
					o.omni_range = 2.6
					o.position.y = -0.27
					a.cuelga.add_child(o)
					a.colgo = Vector3.INF
		"vase":
			if a:
				var v := (a.n.global_position - _centro()) * Vector3(1, 0, 1)
				v = v.normalized() if v.length() > 0.2 else -_f
				if d.size() > 2 and d[2] == "vista":
					v = _vista
				var l := run._reach(a.n.global_position, v, 9.0)
				a.meta = run._floor(a.n.global_position + v * l)
				a.se_va = true
				a.gesto = ""
				a.vel = CORRE if d.size() > 2 and d[2] == "corre" else PASO
		"aparece":
			var p := sitio(Vector2(d[2], d[3])) if d.size() > 3 else (a.n.global_position if a else _o)
			if a == null:
				a = poner(d[1], p)
				_girar(a, _o + _f * 0.9)
				a.n.rotation.y = a.rumbo
			a.n.global_position = p
			a.n.visible = true
			if d[1] in ["akari", "farolero", "yoru"]:
				destello(p + Vector3.UP * a.alto * 0.6)
		"desvanece":
			if a:
				destello(a.n.global_position + Vector3.UP * a.alto * 0.6)
				await _pausa(0.25)
				a.n.visible = false
		"destello":
			destello((a.n.global_position if a else _o) + Vector3.UP * 1.1)
		"negro": await run.panel.velo(Color.BLACK, 1.0, float(d[1]) if d.size() > 1 else 0.6)
		"blanco": await run.panel.velo(Color(1, 0.98, 0.95), 1.0, float(d[1]) if d.size() > 1 else 0.6)
		"abre": await run.panel.velo(run.panel.velo_color(), 0.0, float(d[1]) if d.size() > 1 else 0.8)
		"hora":
			run.hora(float(d[1]))
			_escampa(true)
		"clima":
			_escampa(false)
			run.clima(d[1])
			_escampa(true)
		"roja": run._omen(d[1] == "si")
		"musica": AudioManager.play_story(d[1] if d.size() > 1 else "")
		"sonido": AudioManager.ui(d[1], float(d[2]) if d.size() > 2 else -8.0)
		"espera": await _pausa(float(d[1]))
		"toma":
			run.panel.clear()
			_plano(d[1], d[2] if d.size() > 2 else _principal(), float(d[3]) if d.size() > 3 else 3.0)
			await _pausa(float(d[3]) if d.size() > 3 else 3.0)
		"luces": luces(d.size() < 2 or d[1] == "si")
		"flota":      # faroles de papel en el agua
			if not is_instance_valid(_flota):
				_flota = FarolesAgua.crear(ShibuyaPlan.wards[step.at.split(":")[1]], _o, _vista)
				world.add_child(_flota)
		"zorros":      # las esculturas de hielo, detras de quien habla: una, o las dos que se miran
			for i in int(d[1]) if d.size() > 1 else 1:
				var z := StoryProps.zorro_hielo(i == 1 or int(d[1]) == 1)      # el de Kazu mira para la derecha
				world.add_child(z)
				var al := Vector2(-1.0 if i == 0 else 1.0, -2.1)
				z.global_position = run._floor(_o + _s * al.x * (0.95 if int(d[1]) > 1 else 1.3) + _f * al.y)
				z.rotation.y = atan2(-_s.z, _s.x)
				_cosas.append(z)
		"titulo": run.titulo()
		"foto": await foto(String(d[1]) if d.size() > 1 else "")
		"marca": Life.story.marcar(d[1])
		_: push_error("Accion de escena desconocida: " + str(d))


## Lo que hace quien no tiene un gesto: parado, sentado o con algo entre las manos.
func _reposo(a: Actor, fade := 0.45) -> void:
	a.gesto = ""
	if a.h:
		var g := "sostiene" if _dos(a) else "tiene" if a.h.prop_id.begins_with("hs:") else "idle"
		a.h.play(g if a.asiento.is_empty() else Sentado.gesto(a.h, a.asiento[2], g) if g != "idle" else a.asiento[2], 1.0, fade)


func _dos(a: Actor) -> bool: return a.h != null and a.h.prop_id.begins_with("hs:") and Utileria.COSAS[a.h.prop_id.substr(3)][1] == "dos"


func _toma(a: Actor, que: String) -> void:
	a.h.drop_mesh()
	a.cuelga = null
	a.h.prop(Utileria.clave(que))
	if not Utileria.hay(que):      # una luz, un papel
		a.h.hold_mesh(StoryProps.mesh(que), StoryProps.agarre(que))


## Donde se para `va` para quedar a `lejos` de `con`: derecho, o rodeando si en el camino o en ese lugar hay otra persona, agua o una pared.
func _junto_a(va: Actor, con: Actor, lejos: float) -> Vector3:
	var o := con.n.global_position
	var de := va.n.global_position
	var u := ((de - o) * Vector3(1, 0, 1)).normalized()
	var mejor := run._floor(o + u * lejos)
	var nota := -INF
	for q: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0]:
		var d := u.rotated(Vector3.UP, q)
		var p := run._floor(o + d * lejos)
		var aire := 0.65      # lo mas cerca que pasa de los demas, caminando o ya parado
		for w: String in gente:
			var x: Actor = gente[w]
			if x == va or x == con or not x.n.visible:
				continue
			var c := Vector2(x.n.global_position.x, x.n.global_position.z)
			aire = minf(aire, c.distance_to(Geometry2D.get_closest_point_to_segment(c, Vector2(de.x, de.z), Vector2(p.x, p.z))))
		var mal := 0.0
		if absf(p.y - o.y) > 0.32 and con.asiento.is_empty() or absf(p.y - de.y) > 0.6: mal += 1.0
		if world.water_at(p) > p.y: mal += 1.0
		if not run._ray(o + Vector3.UP, o + Vector3.UP + d * (lejos + 0.3)).is_empty(): mal += 1.0
		var va_ := aire * 4.0 - mal * 2.0 - absf(q) * 0.2
		if va_ > nota:
			nota = va_
			mejor = p
		if q == 0.0 and aire >= 0.65 and mal == 0.0:
			break
	return mejor


## De una mano a la otra: quien da la estira, quien recibe la agarra y la mira.
func _da(de: String, para: String, que: String) -> void:
	var a: Actor = gente.get(de)
	var b: Actor = gente.get(para)
	if b == null or b.h == null or a == null or a.h == null:
		return
	var v := (b.n.global_position - a.n.global_position) * Vector3(1, 0, 1)
	if v.length() > 1.05:      # se acerca quien este de pie
		var va := a if a.asiento.is_empty() else b
		var a_quien := b if va == a else a
		if va.asiento.is_empty():
			va.meta = _junto_a(va, a_quien, 0.92)
			va.vel = PASO
			va.gesto = ""
			await _llega(va)
	_girar(a, b.n.global_position)
	_girar(b, a.n.global_position)
	a.mira = para
	b.mira = de
	if a.h.prop_id != Utileria.clave(que) or not Utileria.hay(que):
		_toma(a, que)
	gesto(a, "estira_mano", 0.35)
	run.panel.clear()
	_plano("mano", de, 3.0)
	await _pausa(0.65)
	gesto(b, "estira_mano", 0.35)
	await _pausa(0.55)
	if not on:
		return
	a.h.drop_mesh()
	a.h.prop("")
	_toma(b, que)
	AudioManager.ui("ui_tap", -14.0)
	_reposo(a)
	await _pausa(0.25)
	gesto(b, "sostiene" if _dos(b) else "muestra", 0.5)
	_plano("mano", para, 4.0)
	await _pausa(1.1)
	a.mira = ""
	b.mira = ""


## Se sienta donde dice la puesta: [costado, adelante, giro, alto del asiento, pose]. Alto 0 = en el piso.
func _sentar(a: Actor, s: Array) -> void:
	if a.h == null:
		return
	var p := run._floor(_o + _s * float(s[0]) + _f * float(s[1]))
	if float(s[3]) > 0.0:
		p = _o + _s * float(s[0]) + _f * float(s[1])
		p.y = run.piso(p).y + float(s[3]) - (0.0 if s[4] == "floor" else Doing.SEAT_Y * a.h.skeleton.global_basis.get_scale().y)      # en un almohadon la pose ya esta a ras del piso
	a.n.global_position = p
	a.meta = Vector3.INF
	var d := _f.rotated(Vector3.UP, -deg_to_rad(float(s[2])))
	a.rumbo = atan2(-d.x, -d.z)
	a.n.rotation.y = a.rumbo
	a.asiento = [p, a.rumbo, s[4]]
	a.alto = 1.2 if s[4] != "floor" else 0.8
	a.gesto = ""
	_reposo(a, 0.3)


## Se levanta y queda adelante del asiento.
func _parar(a: Actor) -> void:
	if a.asiento.is_empty():
		return
	var d := Vector3(-sin(a.rumbo), 0, -cos(a.rumbo))
	var p := a.n.global_position
	a.asiento = []
	a.alto = 1.6
	_reposo(a)
	var q := p + d * 0.30
	if run.piso(q).y < run._floor(q).y - 0.2:      # hay una mesa: sale por el costado
		q = p - d * 0.42
	a.n.global_position = run._floor(q)


func _pausa(s: float) -> void: await get_tree().create_timer(s).timeout


## Termina el abrazo de los dos. Devuelve si habia uno.
func _soltar(a: Actor) -> bool:
	_pegar.clear()
	var x := Abrazo.de(a.h) if a.h else null
	if x == null or not x.sigue:
		return false
	Abrazo.soltar(a.h)
	for w: String in gente:
		if gente[w].gesto in ["abraza_a", "abraza_b"]:
			gesto(gente[w], "idle", 0.4)
			gente[w].gesto = ""
	return true


func _llega(a: Actor) -> void:
	var t := 0.0
	while on and a.meta != Vector3.INF and t < 7.0:
		await get_tree().process_frame
		t += get_process_delta_time()


## Deja el paisaje y mira a quien tiene al lado; la otra persona gira la cabeza y, cuando le toca hablar, el cuerpo.
func _vuelve(a: Actor) -> void:
	var b := _al_lado(a)
	if b == null:
		return
	a.mira = ""
	a.paisaje = false
	_girar(a, b.n.global_position)
	if b.mira == "vista" and b.paisaje:
		b.mira = a.who


## Al llegar caminando queda mirando lo que dice el guion (`* mira`) o, si no dice nada, a quien tenga al lado: no para donde venia.
func _enfrenta(a: Actor) -> void:
	if a.mira == "vista":
		_girar(a, a.n.global_position + _vista * 5.0)
		return
	if gente.has(a.mira):
		_girar(a, gente[a.mira].n.global_position)
		return
	if a.mira != "":
		return
	var b := _al_lado(a)
	if b:
		_girar(a, b.n.global_position)


func _al_lado(a: Actor) -> Actor:
	var b: Actor = null
	for q: String in gente:
		var o: Actor = gente[q]
		if o != a and o.n.visible and o.h and o.n.global_position.distance_to(a.n.global_position) < (2.6 if b == null else b.n.global_position.distance_to(a.n.global_position)):
			b = o
	return b


func _girar(a: Actor, p: Vector3) -> void:
	if not a.asiento.is_empty():
		return
	var d := p - a.n.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		a.rumbo = atan2(-d.x, -d.z)


func gesto(a: Actor, g: String, fade := 0.45) -> void:
	if g in ["abraza_a", "abraza_b"] and a.gesto in ["abraza_a", "abraza_b"]:
		return      # ya estan abrazados
	if a.h and _dos(a) and not g in ["sostiene", "read", "estira_mano", "asentir", "negar", "bow"]:      # con las dos manos ocupadas habla la cara
		g = "sostiene"
	if not a.asiento.is_empty() and g in ["idle", "talk", "talk2", "listen", "sit", "floor", ""]:
		g = a.asiento[2]
	if g != a.gesto and (g in SUELO or a.gesto in SUELO):      # bajar al piso y levantarse lleva su tiempo
		fade = maxf(fade, 0.9)
	a.gesto = g
	a.desde = 0.0
	if a.h:
		a.h.play(g if a.asiento.is_empty() else Sentado.gesto(a.h, a.asiento[2], g), 1.0, fade)
	elif a.n.has_method("gesto"):
		a.n.gesto(g)


func animo(a: Actor, m: String, seg := 0.4) -> void:
	a.animo = m
	if a.cara and is_instance_valid(a.cara):
		a.cara.poner(m, 1.0, seg)
	if is_instance_valid(a.cuerpo):
		a.cuerpo.poner(m)


## El farol cuelga de la mano y se hamaca un poco cuando ella se mueve.
func _cuelga(a: Actor, dt: float) -> void:
	if not is_instance_valid(a.cuelga) or not is_instance_valid(a.h) or not a.h.hold:
		return
	var p: Vector3 = a.h.hold.global_transform * StoryProps.agarre("farol").origin
	if a.colgo == Vector3.INF:
		a.colgo = p
	var v := (p - a.colgo) / maxf(dt, 0.001)
	a.colgo = p
	a.vaiven = a.vaiven.lerp((v * 0.35).limit_length(0.45), 1.0 - exp(-dt * 5.0))
	var arriba := (Vector3.UP + Vector3(a.vaiven.x, 0, a.vaiven.z)).normalized()
	var x := arriba.cross(a.n.global_basis.z).normalized()
	a.cuelga.global_transform = Transform3D(Basis(x, arriba, x.cross(arriba)), p)


func destello(p: Vector3) -> void:
	var c := StoryProps.chispas()
	world.add_child(c)
	c.global_position = p
	c.emitting = true
	AudioManager.ui("magia_luz", -14.0)
	get_tree().create_timer(3.0).timeout.connect(c.queue_free)


## Lucecitas que flotan alrededor.
var _flota: FarolesAgua
var _cosas: Array[Node3D] = []


func luces(si: bool) -> void:
	if si and not is_instance_valid(_luces):
		_luces = StoryProps.motas()
		world.add_child(_luces)
		_luces.global_position = _o + _f * 0.9 + Vector3.UP * 1.2
	elif not si and is_instance_valid(_luces):
		_luces.queue_free()
		_luces = null


## Saca la foto que queda en el album.
func foto(texto := "") -> void:
	run.panel.clear()
	run.panel.visible = false
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
	run.album(texto)
	run.panel.visible = true
	AudioManager.ui("shutter", -4.0)
	await run.panel.velo(Color.WHITE, 1.0, 0.05)
	await run.panel.velo(Color.WHITE, 0.0, 0.5)


# ---------------------------------------------------------------- cuadro a cuadro

func _process(dt: float) -> void:
	if not on:
		return
	if not _pegar.is_empty():      # se acerca mientras cierra los brazos
		var x := Abrazo.de(_pegar[0].h) if is_instance_valid(_pegar[0].h) else null
		if x and _pegar[0].meta == Vector3.INF:
			_pegar[0].n.global_position = run._floor((_pegar[2] as Vector3).lerp(_pegar[3], smoothstep(0.2, 0.9, x.u)))
	if String(step.at).begins_with("b:"):      # nadie cruza el puente mientras tanto: ni los de la ciudad ni los de la autopista
		world.traffic.clear_near(_o, 190.0)
		world.via.traffic.clear_near(_o, 190.0)
	for q: String in gente:
		_cuelga(gente[q], dt)
	var letra := run.panel.letra()
	var va := AudioManager.voz_va()      # con voz grabada, los labios siguen el sonido y no las letras que aparecen
	if va >= 0.0:
		_con_voz = true
		var d := run.panel.said()
		letra = d[int(va * (d.length() - 1))] if d != "" and AudioManager.voz_suena() else ","
	elif _con_voz:
		letra = ""
	# el cuerpo de quien habla sigue el volumen; en las pausas, quien escucha asiente
	var fuerte := -1.0
	if va >= 0.0:
		fuerte = AudioManager.voz_fuerte()
	elif letra != "":      # sin voz grabada, el ritmo lo da el texto
		fuerte = 0.0 if letra in [" ", ",", "."] else 0.6
	_mudo = _mudo + dt if fuerte < 0.05 else 0.0
	var calla := _mudo > 0.22 and _mudo - dt <= 0.22 and Time.get_ticks_msec() - _asintio > 3200
	if calla:
		_asintio = Time.get_ticks_msec()
	for w: String in gente:
		var a: Actor = gente[w]
		if not is_instance_valid(a.n):
			continue
		if a.meta != Vector3.INF:
			var d := (a.meta - a.n.global_position) * Vector3(1, 0, 1)
			var paso := a.vel * dt
			if d.length() <= paso + 0.02:
				a.n.global_position = Vector3(a.meta.x, a.n.global_position.y, a.meta.z)
				a.n.global_position.y = run._floor(a.n.global_position).y
				a.meta = Vector3.INF
				if a.se_va:
					a.n.visible = false
				else:
					_enfrenta(a)
					if a.h:
						a.h.play("idle", 1.0, 0.25)
			else:
				a.n.global_position += d.normalized() * paso
				a.n.global_position.y = lerpf(a.n.global_position.y, run._floor(a.n.global_position).y, 1.0 - exp(-dt * 14.0))
				a.rumbo = atan2(-d.x, -d.z)
				if a.h:
					a.h.locomote(a.vel)
			if a.n.has_method("anda"):
				a.n.anda(a.vel if a.meta != Vector3.INF else 0.0)
		a.n.rotation.y = lerp_angle(a.n.rotation.y, a.rumbo, 1.0 - exp(-dt * 6.0))
		if a.cara and is_instance_valid(a.cara):
			if not a.cara.sigue(AudioManager.voz_clave() if w == habla else "", AudioManager.voz_seg()):
				a.cara.decir(letra if w == habla else "")
			a.cara.mira = _donde_mira(a)
		if is_instance_valid(a.cuerpo):
			a.cuerpo.fuerza = lerpf(a.cuerpo.fuerza, 0.3 if a.gesto in TOCA else 1.0, 1.0 - exp(-4.0 * dt))
			a.cuerpo.brazos = 0.0 if a.gesto in APOYA or a.gesto in TOCA or a.h.hold or a.h.prop_id != "" else 1.0
			a.cuerpo.voz = fuerte if w == habla else -1.0
			a.desde += dt
			if w == habla and va >= 0.0:
				var n := frase_en(run.panel.said(), va)
				if n > a.frase:
					_otra_frase(a, run.panel.said().substr(n))
				a.frase = n
			if calla and w != habla and a.meta == Vector3.INF and not a.animo in ["ausente", "vacio", "cerrados"]:
				a.cuerpo.asentir(0.5 if a.animo in INTENSO else 1.0)
	_mueve_cam(dt)
	if run.mate and not run.boss and not _ocupada:
		if not ops.is_empty():
			if not elegidas.is_empty():
				elegir(elegidas.pop_front())
		elif hasta > i:
			seguir()
	if run.panel.auto and not _ocupada and ops.is_empty() and not run.panel.typing():
		_espera += dt
		if AudioManager.hablando():
			_espera = minf(_espera, 0.4)      # termina de hablar y un respiro
		elif _espera > 1.0 + (0.0 if _con_voz else run.panel.said().length() * 0.032):
			_espera = 0.0
			run.tap()


## En que letra del texto empieza la frase que la voz esta diciendo cuando va por `va` (0 a 1).
static func frase_en(d: String, va: float) -> int:
	var n := 0
	for q in range(1, mini(int(va * d.length()), d.length() - 8)):
		if d[q] in [".", "!", "?", "…"] and d[q + 1] == " ":
			n = q + 2
	return n


## Entre una frase y la siguiente del mismo renglon la persona cambia de gesto, en vez de quedarse con el mismo hasta el final.
## Si la frase niega o afirma, la cabeza acompaña; si habla de si misma con la voz quebrada, la mano va al pecho.
func _otra_frase(a: Actor, dice: String) -> void:
	var t := dice.trim_prefix("¡").trim_prefix("¿").to_lower()
	if t.begins_with("no ") or t.begins_with("no.") or t.begins_with("no,") or t.begins_with("nunca") or t.begins_with("nadie"):
		a.cuerpo.negar(0.6 if a.animo in INTENSO else 1.0)
	elif t.begins_with("sí") or t.begins_with("claro") or t.begins_with("dale"):
		a.cuerpo.asentir(1.0)
	if a.meta != Vector3.INF or a.gesto in FIJOS or a.desde < 1.5:
		return
	var g := _manos(a, a.animo)
	if a.animo in INTENSO and (" a mí" in t or " mi " in t or "me duele" in t):
		g = "mano_pecho"
	if g != "" and a.h.knows(g):
		gesto(a, g, 0.6)
	elif a.gesto != "" and a.animo not in INTENSO:
		a.desde = 0.0
		if a.h.prop_id != "" or not a.asiento.is_empty():
			_reposo(a, 0.6)
		else:
			a.gesto = ""
			a.h.play("talk", 1.0, 0.6)


func _donde_mira(a: Actor) -> Variant:
	if a.gesto in ["cabeza_baja", "llora", "llora_rodillas", "abraza_a", "abraza_b", "mira_cielo", "mira_muneca", "pray", "e_llora_piso", "e_reza"] or a.animo in ["cerrados", "ausente", "vacio"]:
		return null
	match a.mira:
		"vista": return a.n.global_position + _vista * 20.0 + Vector3.UP * 3.0
		"cielo": return a.n.global_position + a.n.global_basis.z * -6.0 + Vector3.UP * 7.0
		"suelo": return a.n.global_position + a.n.global_basis.z * -1.2
		"afuera", "nadie": return null
	var q := _con_quien(a.who)
	return cabeza(q) if q != "" else null


## A quien le habla o a quien escucha. A Akari solo la ve quien juega: lo que ella dice se lo dice a esa persona.
func _con_quien(w: String) -> String:
	var a: Actor = gente.get(w)
	if a == null:
		return ""
	var q := a.mira
	if q == "":
		q = habla if habla != w else ("yo" if w == _principal() or w == "akari" and gente.has("yo") else _principal())
	return q if q != w and gente.has(q) and gente[q].n.visible else ""


const CARA := Vector3(0, 0.055, 0.0)      ## de la articulacion de la cabeza al medio de la cara

func cabeza(w: String) -> Vector3:
	var a: Actor = gente.get(w)
	if a == null or not is_instance_valid(a.n):
		return _o + Vector3.UP * 1.6
	if a.h:
		var s := a.h.skeleton
		var b := s.find_bone("Bip01 Head")
		var g := s.get_bone_global_pose(b)      # la cara acompana a la cabeza cuando se agacha o se levanta
		return s.global_transform * (g * (s.get_bone_global_rest(b).affine_inverse() * (s.get_bone_global_rest(b).origin + CARA / s.global_basis.get_scale().y)))
	return a.n.global_position + Vector3.UP * a.alto


## La mano que muestra: la que esta mas alta.
func _mano(w: String) -> Vector3:
	if not gente.has(w) or gente[w].h == null:
		return Vector3.INF
	var s: Skeleton3D = gente[w].h.skeleton
	var o := Vector3.INF
	for q: String in ["Bip01 L Hand", "Bip01 R Hand"]:
		var p := (s.global_transform * s.get_bone_global_pose(s.find_bone(q))).origin
		if o == Vector3.INF or p.y > o.y + 0.03:
			o = p
	return o


func _centro() -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for w: String in gente:
		if gente[w].n.visible and not gente[w].se_va:
			c += gente[w].n.global_position
			n += 1
	return c / n if n else _o


# ---------------------------------------------------------------- camara

## Elige desde donde se ve: prueba posiciones hasta encontrar una sin paredes ni otra persona adelante, y se mueve apenas.
func _plano(que: String, w: String, secs := 7.0) -> void:
	var a := cabeza(w)
	var otro := ""
	if gente.has(w) and gente[w].gesto in ["abraza_a", "abraza_b"]:      # abrazado: el otro es a quien abraza, no quien mira de lejos
		for q: String in gente:
			if q != w and gente[q].gesto in ["abraza_a", "abraza_b"]:
				otro = q
	if otro == "":
		otro = _con_quien(w)
	if otro != "":
		pass
	elif habla != "" and habla != w and gente.has(habla):
		otro = habla
	elif w != "yo" and gente.has("yo"):
		otro = "yo"
	elif w != _principal() and gente.has(_principal()):
		otro = _principal()
	else:
		for q: String in gente:
			if q != w:
				otro = q
	if gente.has(w) and gente[w].meta != Vector3.INF and not gente[w].se_va and not que in ["lejos", "alto", "grupo", "paisaje", "espalda", "cielo"]:      # viene caminando: se lo espera donde llega
		var va: Vector3 = (gente[w].meta - gente[w].n.global_position) * Vector3(1, 0, 1)
		a += va
	var suelo: bool = gente.has(w) and gente[w].gesto in SUELO and que in ["cara", "ojos", "hombro", "medio", "perfil"]
	if suelo:      # puede estar bajando todavia: se la encuadra donde va a quedar
		a = gente[w].n.global_position + Vector3.UP * 0.72
	var frente := -(gente[w].n as Node3D).global_basis.z if gente.has(w) else _f
	if gente.has(w):
		frente = Vector3(-sin(gente[w].rumbo), 0, -cos(gente[w].rumbo))
	var d := (cabeza(otro) - a) * Vector3(1, 0, 1) if otro != "" else frente
	d = d.normalized() if d.length() > 0.2 else frente
	if gente.has(w) and gente[w].mira in ["vista", "afuera"] or d.dot(frente) < 0.2:
		d = frente
	var l := Vector3(-d.z, 0, d.x)
	var lado := 1.0 if w in ["yo", "yo2"] else -1.0
	# con la cabeza gacha la camara baja a buscarle los ojos: si no, el pelo le tapa la cara
	var baja := 0.0
	if gente.has(w):
		baja = 0.30 if gente[w].gesto in ["cabeza_baja", "llora", "abraza_sola"] else (0.12 if gente[w].animo in ["melancolia", "vidriosos", "llanto", "llanto_cerrado", "sonrisa_llorosa", "verguenza"] else 0.0)
	# a quien mira hacia arriba (el otro es mas alto) se lo filma desde un poco mas alto, no desde el menton
	if otro != "" and gente.has(w) and gente[w].h and gente[w].mira in ["", otro]:
		var dy := cabeza(otro).y - cabeza(w).y
		if dy > 0.04 and dy < 0.5:
			baja = baja * 0.45 - minf(dy * 0.45, 0.11)
	var pone: Array = []      # [posicion, a donde mira]
	var fov := 34.0
	var avance := 0.07
	var pegados: bool = gente.has(w) and gente[w].gesto in ["abraza_a", "abraza_b"]      # en un abrazo la otra cabeza tapa: se mira de costado
	if pegados and que in ["ojos", "hombro", "medio"]:
		que = "cara"
	var chico: bool = gente.has(w) and gente[w].h == null
	if chico and que in ["cara", "ojos", "hombro", "medio", "perfil"]:
		fov = 32.0
		for q: float in [0.5, -0.5, 1.0, -1.0, 0.0]:
			pone.append([a + d.rotated(Vector3.UP, q) * 1.25 + Vector3.UP * 0.16, a - Vector3.UP * 0.04])
	elif suelo:      # en el piso habla el cuerpo entero: de cerca se ve solo la nuca o las manos
		fov = 34.0
		for q: float in [lado * 0.75, -lado * 0.75, lado * 1.15, -lado * 1.15, lado * 0.35]:
			pone.append([a + d.rotated(Vector3.UP, q) * 2.3 - Vector3.UP * 0.12, a - Vector3.UP * 0.24])
	else:
		match que:
			"ojos":
				fov = 28.0      # la boca queda por encima del subtitulo
				for q: float in [lado * 0.22, -lado * 0.22, 0.0]:
					pone.append([a + d.rotated(Vector3.UP, q) * 0.74 - Vector3.UP * (0.04 + baja * 0.72), a - Vector3.UP * 0.05])
			"cara":
				fov = 33.0 if pegados else 30.0
				for q: float in ([-0.8, -1.0, -0.65, -1.3, 1.3, 1.6] if pegados else [lado * 0.36, -lado * 0.36, lado * 0.7, -lado * 0.7, 0.1]):
					pone.append([a + d.rotated(Vector3.UP, q) * (1.4 if pegados else 1.05) - Vector3.UP * (-0.20 if pegados else 0.05 + baja * 1.05), a + (d * 0.10 + Vector3.UP * 0.05 if pegados else Vector3.ZERO) - l * 0.05 * signf(q) - Vector3.UP * 0.045])
			"medio":
				fov = 35.0
				for q: float in [lado * 0.6, -lado * 0.6, lado * 1.0, -lado * 1.0]:
					pone.append([a + d.rotated(Vector3.UP, q) * 1.85 - Vector3.UP * 0.12, a - Vector3.UP * 0.22])
			"abajo":
				fov = 40.0
				for q: float in [lado * 0.45, -lado * 0.45, 0.0]:
					pone.append([a + d.rotated(Vector3.UP, q) * 1.5 - Vector3.UP * 0.95, a])
			"perfil", "dos":
				# En la cena, las tres sillas tienen que entrar aun en pantallas angostas.
				fov = 48.0 if step.get("puesta", "") == "cena_kiku" and run.shot.get_viewport().get_visible_rect().size.aspect() < 1.4 else 36.0
				var b := cabeza(otro) if otro != "" else a + d * 1.2
				var m := (a + b) * 0.5
				var r := maxf(a.distance_to(b) * 1.15, 1.2) + 0.9
				for q: float in [lado, -lado]:
					for g: float in [0.0, 0.35, -0.35]:
						pone.append([m + (l * q).rotated(Vector3.UP, g) * r - Vector3.UP * 0.06, m - Vector3.UP * 0.12])
				avance = 0.05
			"mano":
				var p := _mano(w)
				if p == Vector3.INF:
					p = a - Vector3.UP * 0.4
				p = p.lerp(a, 0.36)      # la mano y la cara juntas: cortada a la altura de la nariz queda feo
				fov = 37.0
				for q: float in [-0.6, 0.6, 0.95, -0.95, 0.0]:
					pone.append([p + frente.rotated(Vector3.UP, q) * 1.2 + Vector3.UP * 0.12, p])
			"grupo", "lejos", "alto":
				var c := _centro() + Vector3.UP * 1.15
				var r := 0.0
				for q: String in gente:
					if gente[q].n.visible:
						r = maxf(r, Vector2(gente[q].n.global_position.x - c.x, gente[q].n.global_position.z - c.z).length())
				fov = 40.0
				var dist := r * 1.5 + 2.6
				var up := 0.35
				if que == "lejos":
					dist = r + 8.5
					up = 1.7
				elif que == "alto":
					dist = r + 5.0
					up = 5.5
				for q: float in [0.75, -0.75, 1.3, -1.3, 0.3, 1.9, -1.9, 2.6, 3.14]:
					pone.append([c + _f.rotated(Vector3.UP, q) * dist + Vector3.UP * up, c])
				avance = 0.10
			"espalda", "paisaje":
				fov = 46.0
				var c := _centro() + Vector3.UP * 1.3
				var r := 3.0 if que == "espalda" else 5.5
				for q: float in [0.0, 0.3, -0.3, 0.6, -0.6]:
					pone.append([c - _vista.rotated(Vector3.UP, q) * r + Vector3.UP * (0.45 if que == "espalda" else 1.4), c + _vista * 30.0 + Vector3.UP * 3.0])
				avance = 0.04
			"cielo":
				fov = 50.0
				pone.append([_centro() + _f * 2.2 + Vector3.UP * 0.7, _centro() + Vector3.UP * 14.0 - _f * 6.0])
			_:      # hombro
				var b := cabeza(otro) if otro != "" else a + d * 1.75
				var r := clampf(a.distance_to(b) + 0.55, 1.4, 3.2)
				fov = 27.0
				for q: Array in [[lado, 0.42], [-lado, 0.42], [lado, 0.85], [-lado, 0.85]]:
					pone.append([a + d * r + l * float(q[0]) * float(q[1]) + Vector3.UP * 0.10, a - l * float(q[0]) * 0.10 - Vector3.UP * 0.05])
	var mejor: Array = []
	for corto: float in [1.0, 0.8, 0.6]:
		for q: Array in pone:
			var at: Vector3 = (q[0] as Vector3 - a) * corto + a if not que in ["grupo", "lejos", "alto", "espalda", "paisaje", "cielo"] else _centro() + Vector3.UP * 1.15 + (q[0] - _centro() - Vector3.UP * 1.15) * corto
			if _libre(a if not que in ["mano", "cielo"] else q[1], at, w, otro if pegados or que in ["hombro", "perfil", "dos"] else ""):
				mejor = [at, q[1]]
				break
		if not mejor.is_empty():
			break
	if mejor.is_empty():
		mejor = [a + d * 0.85 + Vector3.UP * 0.05, a]
	var hasta: Vector3 = mejor[0].lerp(mejor[1], avance) if mejor[0].distance_to(mejor[1]) < 20.0 else mejor[0] + (mejor[1] - mejor[0]).normalized() * 0.35
	_cam = {"a": mejor[0], "b": hasta, "m": mejor[1], "t": 0.0, "s": secs, "w": w, "d": mejor[1] - a, "cerca": que in ["cara", "ojos", "medio", "hombro"], "mano": mejor[1] if que == "mano" and gente.has(w) and gente[w].h else Vector3.INF}
	run.shot.fov = fov
	run.shot.global_position = mejor[0]
	run.enfoca(mejor[0].distance_to(a) if que in ["cara", "ojos", "medio", "hombro", "perfil", "dos"] else 0.0)
	run.shot.look_at(mejor[1], Vector3.UP if absf((mejor[1] - mejor[0]).normalized().y) < 0.98 else Vector3.BACK)
	_luz(a, d, l * (lado if que != "perfil" else 1.0))


## Luz suave sobre la cara, mas de noche.
func _luz(a: Vector3, d: Vector3, l: Vector3) -> void:
	run._key.global_position = a + d * 1.15 + l * 0.8 + Vector3.UP * 0.45
	run._key.light_energy = 1.35 if world.sky.dark() else 0.3
	run._key.visible = true


func _libre(a: Vector3, at: Vector3, w: String, otro: String) -> bool:
	if run._ray(a, at + (at - a).normalized() * 0.15):
		return false
	for q: String in gente:
		if q == w or not gente[q].n.visible or gente[q].h == null:
			continue
		var p: Vector3 = gente[q].n.global_position
		var c := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(at.x, at.z))
		if c.distance_to(Vector2(p.x, p.z)) < (0.30 if q != otro else 0.18) and at.y < p.y + 1.9:
			return false
	return true


func _mueve_cam(dt: float) -> void:
	if _cam.is_empty() or not run.shot.current:
		return
	_cam.t += dt
	var u := 1.0 - exp(-1.6 * float(_cam.t) / float(_cam.s))
	run.shot.global_position = (_cam.a as Vector3).lerp(_cam.b, u) + Vector3(sin(_cam.t * 0.9), sin(_cam.t * 1.3 + 1.0), 0) * 0.004
	if _cam.mano != Vector3.INF:      # la mano recien se esta levantando: la camara sube con ella
		var p := _mano(_cam.w)
		if p != Vector3.INF:
			var paso: Vector3 = (p.lerp(cabeza(_cam.w), 0.36) - _cam.mano) * (1.0 - exp(-dt * 7.0))
			for k: String in ["a", "b", "m", "mano"]:
				_cam[k] += paso
	var m: Vector3 = _cam.m
	if gente.has(_cam.w) and (gente[_cam.w].meta != Vector3.INF or _cam.cerca):      # si camina, baja la cabeza o llora, la camara lo sigue
		_cam.m = m.lerp(cabeza(_cam.w) + _cam.d, 1.0 - exp(-dt * 4.0))
	if m.distance_to(run.shot.global_position) > 0.2:
		run.shot.look_at(m, Vector3.UP if absf((m - run.shot.global_position).normalized().y) < 0.98 else Vector3.BACK)

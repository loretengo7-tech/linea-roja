class_name CampusWorld
extends Node3D
## La escuela viva: alumnos que llegan caminando, se sientan en clase, salen al recreo, almuerzan, van al club y vuelven a su casa.
## Son pocos y solo existen cerca del instituto. Tambien maneja lo que hace el jugador ahi: clases, examenes, club y compañeros.

class Kid:
	var h: Human
	var pal := {}               ## compañero con nombre, o vacio
	var pos := Vector3.ZERO
	var yaw := 0.0
	var way: Array = []         ## puntos que faltan
	var want := ""              ## en que anda: seat yard door out
	var pose := "idle"
	var wait := 0.0
	var fy := 0.0

var world: OpenWorld
var kids: Array[Kid] = []
var phase := ""
var c := Vector3.ZERO            ## centro de la manzana
var door := Vector3.ZERO
var out := Vector3.BACK          ## hacia donde mira la puerta
var at := LifeCampus.AT
var rural := false
var busy := false
var fiesta: FiestaEscolar        ## lo armado en la puerta en los dias de fiesta
var _rng := RandomNumberGenerator.new()
var _near := false
var _t := 0.0


func setup(w: OpenWorld) -> void:
	world = w
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_settle(LifeCampus.AT)


## Se ocupa de la escuela mas cercana: la de la ciudad, con su patio grande, o la de un pueblito, con el patio al frente.
func _settle(id: String) -> void:
	at = id
	var v: Dictionary = CityPlan.venues[id]
	door = v.front
	out = -Vector3(sin(v.yaw), 0, cos(v.yaw))
	rural = v.has("raw")
	c = v.front if rural else CityPlan.center(v.block)


func limit() -> int: return [5, 8, 12, 12][clampi(GraphicsSettings.level, 0, 3)]


func _uniform(i: int) -> Dictionary:
	var pal: Dictionary = Life.data.campus.pals[i] if i < Life.data.campus.pals.size() else {}
	var f: bool = pal.sex == "f" if not pal.is_empty() else i % 2 == 0
	var l := Look.default_look("f" if f else "m")
	l.merge({"a_body": "f_uni" if f else "m_uni", "a_de": l.outfit, "age": 16, "face": int(pal.get("face", i * 3 % 11)), "hair": int(pal.get("hair", i * 5 % 8)), "skin": i % 3, "eyes": i % 6, "hair_style": [0, 1, 4, 6, 7, 2][i % 6]}, true)
	l.outfit = Look.faces(l.sex)[int(l.face) % 7]
	l.a_de = l.outfit
	return l


func _process(dt: float) -> void:
	if world == null or not world.ready_ok or not Life.active:
		return
	var p := world.focus()
	var d := Vector2(p.x - c.x, p.z - c.z).length()
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		if not busy:
			var id := at
			for q: String in LifeCampus.schools():
				if CityPlan.venues[q].front.distance_squared_to(p) + 400.0 < CityPlan.venues[id].front.distance_squared_to(p):
					id = q
			if id != at:
				_change("")
				_settle(id)
				d = Vector2(p.x - c.x, p.z - c.z).length()
		_near = d < (150.0 if _near else 115.0)
		var k: String = Life.campus.now().kind if _near else ""
		if k != phase:
			_change(k)
		if phase != "" and kids.size() < limit():
			_grow()
		var f := LifeCampus.fiesta() if _near and Life.hour() > 7.0 and Life.hour() < 17.0 else []
		var que := "" if f.is_empty() else String(f[0])
		if que != (fiesta.cual if fiesta else ""):
			if fiesta: fiesta.queue_free()
			fiesta = null
			if que != "":
				fiesta = FiestaEscolar.new()
				add_child(fiesta)
				fiesta.armar(que, rural, func(x: float, z: float) -> Vector3:
					var p2 := _lado(x, z)
					p2.y = _floor(p2)
					return p2)
				if phase == "fiesta":
					for i in kids.size(): _send(kids[i], i, true)
	if kids.is_empty():
		return
	for i in kids.size():
		_step(kids[i], dt, i, p)


func _grow() -> void:
	var k := Kid.new()
	var i := kids.size()
	k.h = Human.create(_uniform(i), true)
	if i < Life.data.campus.pals.size():
		k.pal = Life.data.campus.pals[i]
	add_child(k.h)
	kids.append(k)
	_send(k, i, true)


func _change(k: String) -> void:
	var was := phase
	phase = k
	if k == "":
		for q in kids:
			q.h.queue_free()
		kids.clear()
		return
	for i in kids.size():
		_send(kids[i], i, was == "")


func _lado(x: float, z: float) -> Vector3: return door + out * z + Vector3(out.z, 0, -out.x) * x + Vector3.UP * 0.1
func _gate(i: int) -> Vector3: return _lado([-30.0, 30.0, 22.0][i % 3] + (i % 4) * 1.1, 8.6) if rural else c + Vector3([-34.0, 34.0, 0.0][i % 3] + (i % 4) * 1.1, 0.2, 43.5)
func _yard(i: int) -> Vector3:
	var a: Array = [[-2.0, 6.0], [-0.8, 6.8], [14.0, 12.0], [15.2, 11.2], [22.0, 13.0], [25.5, 14.0], [-10.0, 16.0], [-9.0, 17.2], [2.0, 18.0], [3.2, 18.6], [12.0, 22.0], [17.0, 20.0]][i % 12]
	if rural:
		return _lado(clampf(float(a[0]) * 0.5 - 3.4, -10.5, 10.5) + (i % 2) * 0.4, 1.8 + fposmod(float(a[1]) * 0.37, 4.2))
	return c + Vector3(a[0], 0.2, a[1])


func _seat(i: int) -> Array:
	var it: Interior = world.insides.get_live(at)
	if it == null:
		return []
	var q: Array = [[1, 1], [3, 1], [3, 2], [1, 2], [0, 2], [4, 2], [2, 3], [1, 4], [3, 3], [0, 0], [4, 0], [0, 4]][i % 12]
	return [it.global_transform * InteriorPlans.seat(q[0], q[1]), it.global_rotation.y + PI]


## Que le toca a cada uno segun la hora. `now` lo pone directamente en su lugar (al acercarse uno a la escuela).
func _send(k: Kid, i: int, now: bool) -> void:
	k.wait = 0.0 if now else (i % 6) * 1.3 + _rng.randf()
	k.pose = "idle"
	var spine := _lado(0.0, 6.4) if rural else c + Vector3(0.0, 0.2, 34.0)
	var into := door + out * 1.2 + Vector3(0, 0.05, 0)
	match phase:
		"arrive":
			k.want = "seat"
			var q := _rng.randf()
			k.pos = _gate(i).lerp(into, q * 0.8) if now else k.pos
			k.wait = (i % 5) * 5.0 if not now else k.wait
			k.way = [spine, into] if (k.pos - spine).dot(out) > (-2.5 if rural else 0.0) else [into]
		"class":
			k.want = "seat"
			k.way = [] if now else [into]
			if now:
				k.pos = into
		"break", "lunch", "club":
			if phase == "club" and i % 3 == 0:
				k.want = "seat"
				k.way = [] if now else [into]
			else:
				k.want = "yard"
				k.way = [_yard(i)]
				if now:
					k.pos = _yard(i)
				elif not k.h.visible or k.pose == "sit_table" or k.pos.distance_to(into) > 45.0:
					k.pos = into
			k.pose = ["idle2", "talk", "drink" if phase == "lunch" else "phone", "talk", "stretch" if phase == "club" else "talk", "idle"][i % 6]
		"fiesta":
			k.want = "yard"
			var q := _puesto_fiesta(i)
			k.pose = q[1]
			k.way = [q[0]]
			if now: k.pos = q[0]
			elif not k.h.visible or k.pose == "sit_table": k.pos = into
		"leave":
			k.want = "out"
			if now:
				k.pos = into.lerp(spine, _rng.randf())
			elif k.pos.distance_to(into) > 45.0 or (k.pos - door).dot(out) < 0.0:
				k.pos = into
			k.way = [spine, _gate(i)]
	if not k.h.anim.has_animation(k.pose):
		k.pose = "idle2"
	k.fy = _floor(k.pos)


func _floor(p: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.4, p + Vector3.DOWN * 3.0, 1))
	return hit.position.y if not hit.is_empty() else p.y


func _step(k: Kid, dt: float, i: int, eye: Vector3) -> void:
	if k.wait > 0.0:
		k.wait -= dt
		if k.want == "seat" or k.h.visible:
			return
	if not k.way.is_empty():
		var to: Vector3 = k.way[0]
		var d := (to - k.pos) * Vector3(1, 0, 1)
		var v := 1.55 + (i % 3) * 0.12
		if phase == "class" and world.insides.at == at:      # el jugador ya esta adentro: no los ve entrar
			k.way.clear()
			return
		if phase == "class" or phase == "arrive" and Life.hour() > (8.85 if fiesta else 8.35):
			v = 3.4                    # tarde: a correr
		if phase == "fiesta" and fiesta and fiesta.cual == "deportes" and i < 4 and k.wait <= 0.0: v = 4.6 + (i % 2) * 0.35 + 0.3 * sin(Life.hour() * 90.0 + i)
		if d.length() < 0.35:
			k.way.pop_front()
			if k.way.is_empty() and k.want == "yard":
				k.yaw = _yaw_to(k, i)
		else:
			d = d.normalized()
			k.pos += d * v * dt
			k.yaw = lerp_angle(k.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 9.0))
			if (Engine.get_process_frames() + i * 3) % 12 == 0:
				k.fy = _floor(Vector3(k.pos.x, k.fy, k.pos.z))
			k.pos.y = lerpf(k.pos.y, k.fy, 1.0 - exp(-dt * 12.0))
			k.h.visible = true
			k.h.locomote(v)
	elif k.want == "seat":
		var s := _seat(i)
		var show := not s.is_empty() and world.insides.at == at
		k.h.visible = show
		if show:
			k.pos = s[0]
			k.yaw = s[1]
			k.h.play("sit_table")
	elif k.want == "out":
		k.h.visible = false
	elif phase == "fiesta" and fiesta and fiesta.cual == "deportes" and i < 4 and k.wait <= 0.0:
		_correr(k, i)
	else:
		k.h.visible = true
		if k.pos.distance_squared_to(eye) < 5.0 and not k.pal.is_empty():      # saluda al que se acerca
			k.yaw = lerp_angle(k.yaw, atan2(-(eye.x - k.pos.x), -(eye.z - k.pos.z)), 1.0 - exp(-dt * 6.0))
			k.h.play("idle2" if k.pose == "phone" else k.pose)
		else:
			k.h.play(k.pose)
	k.h.position = k.pos
	k.h.rotation.y = k.yaw


## Donde se para cada uno en la fiesta, y haciendo que.
func _puesto_fiesta(i: int) -> Array:
	match fiesta.cual if fiesta else "":
		"deportes":
			if i < 4: return [fiesta.pista[0] + (_lado(0.0, 1.0) - _lado(0.0, 0.0)) * ((i % 2) * 1.5 - 0.75) + (fiesta.pista[1] - fiesta.pista[0]).normalized() * (i / 2) * -1.1, "idle"]
			return [_lado((i - 7.5) * 1.35, (3.4 if rural else 15.0) + 2.0), ["cheer", "clap", "idle2"][i % 3]]
		"cultura":
			if fiesta.puestos.size() > i / 4: return [fiesta.puestos[i / 4] + (_lado(1.0, 0.0) - _lado(0.0, 0.0)) * ((i % 4) * 0.8 - 1.2) + (_lado(0.0, 1.0) - _lado(0.0, 0.0)) * (0.5 * (i % 2)), ["idle", "talk", "eat", "idle2"][i % 4]]
	return [_lado(((i % 6) - 2.5) * 1.05 + (0.35 if i > 5 else 0.0), 3.2 + (i / 6) * 1.15), "clap" if i % 4 == 1 else "idle"]


## Los corredores van y vuelven por la pista; al llegar festejan un momento.
func _correr(k: Kid, i: int) -> void:
	var a: Vector3 = _puesto_fiesta(i)[0]
	var va: Vector3 = fiesta.pista[1] - fiesta.pista[0]
	var ida := (k.pos - a).dot(va) < va.length_squared() * 0.5
	k.way = [a + va * 0.96 if ida else a]
	k.wait = 1.6 + (i / 2) * 5.0
	k.pose = "cheer" if i % 2 == int(Life.hour() * 60.0) % 2 else "idle2"


func _yaw_to(k: Kid, i: int) -> float:
	if phase == "fiesta" and fiesta:
		if fiesta.cual == "deportes":
			if i < 4:
				var va: Vector3 = fiesta.pista[1] - fiesta.pista[0]
				return atan2(-va.x, -va.z)
			return atan2(out.x, out.z)
		return atan2(out.x, out.z)      # mirando a la puerta, o al puesto
	var o := _yard(i ^ 1) - k.pos
	return atan2(-o.x, -o.z)


# --------------------------------------------------------------- lo que hace el jugador

func prompts(o: Array, p: Vector3) -> void:
	if phase == "" or busy:
		return
	if phase == "fiesta" and fiesta: _ofrece_fiesta(o, p)
	for k in kids:
		if not k.pal.is_empty() and k.h.visible and k.way.is_empty() and k.pos.distance_to(p) < 1.9:
			o.append({"text": "Hablar con " + String(k.pal.name).get_slice(" ", 0), "act": "campus", "data": {"do": "pal", "id": k.pal.id}, "pos": k.pos + Vector3.UP, "d": k.pos.distance_to(p), "pri": 2})


const YATAI := [["yakisoba", 500.0, {"hunger": 30.0}], ["wataame", 300.0, {"hunger": 6.0, "stress": -6.0}], ["takoyaki", 500.0, {"hunger": 24.0}]]

func _ofrece_fiesta(o: Array, p: Vector3) -> void:
	var hecho: bool = int(Life.campus.d().get("fiesta", -1)) == Life.day()
	match fiesta.cual:
		"deportes":
			var a: Vector3 = fiesta.pista[0]
			if not hecho and a.distance_to(p) < 3.0:
				o.append({"text": "Correr los 100 metros", "act": "campus", "data": {"do": "correr"}, "pos": a + Vector3.UP, "d": a.distance_to(p), "pri": -1})
		"cultura":
			for i in fiesta.puestos.size():
				var a: Vector3 = fiesta.puestos[i]
				if a.distance_to(p) < 1.9: o.append({"text": "Comprar %s · %s" % [YATAI[i][0], Life.money(Life.yen(YATAI[i][1]))], "act": "campus", "data": {"do": "yatai", "i": i}, "pos": a + Vector3.UP, "d": a.distance_to(p), "pri": -1})
		_:
			var a := _lado(0.0, 1.6)
			if not hecho and a.distance_to(p) < 3.0:
				o.append({"text": "Sacarse la foto del curso", "act": "campus", "data": {"do": "foto"}, "pos": a + Vector3.UP, "d": a.distance_to(p), "pri": -1})


func _festeja(d: Dictionary) -> void:
	match d.do:
		"yatai":
			var q: Array = YATAI[clampi(int(d.i), 0, 2)]
			if not Life.bank.pay(Life.yen(q[1]), "Festival cultural"):
				Life.notify("No te alcanza", "Cuesta %s." % Life.money(Life.yen(q[1])), "warn")
				return
			for n: String in q[2]: Life.needs.add(n, q[2][n])
			world.walker.act("eat", 2.0)
			AudioManager.ui("eat", -8.0)
		"foto":
			Life.campus.d()["fiesta"] = Life.day()
			world.walker.act("photo", 2.0)
			AudioManager.ui("ui_tap", -8.0)
			Life.needs.add("stress", -10.0)
			for k in kids:
				if not k.pal.is_empty(): Life.campus.befriend(k.pal.id, 2.0)
			Life.notify(LifeCampus.fiesta()[1], "Salieron todos en la foto.", "good")
		"correr":
			busy = true
			world.actions.busy = true
			var r := await _play("beat", {"title": "100 metros: a los pasos", "rounds": 18})
			busy = false
			world.actions.busy = false
			if not is_inside_tree() or not Life.active: return
			Life.campus.d()["fiesta"] = Life.day()
			Life.needs.add("energy", -8.0)
			Life.needs.add("stress", -8.0)
			var puesto := 1 if r > 0.85 else 2 if r > 0.6 else 3 if r > 0.35 else 4
			if puesto < 4: Life.add_rep(2.0 - puesto * 0.5)
			Life.notify("Saliste %dº" % puesto, ["", "¡Ganaste la carrera para tu equipo!", "Por un pecho.", "Al podio.", "Lo importante es correr."][puesto], "good" if puesto < 4 else "info")
	Life.touch()


func use(d: Dictionary) -> void:
	if d.do in ["yatai", "foto", "correr"]:
		_festeja(d)
		return
	match d.do:
		"pal": _pal(d.id)
		"desk": _desk()
		"class": _class()
		"club": _club()


func _desk() -> void:
	var o := []
	var cs := Life.campus
	if not cs.enrolled():
		var fee := Look.years(Life.s.look) >= 18
		o.append(["Inscribirme en %s%s" % [cs.level(), " · " + Life.money(LifeCampus.FEE) if fee else " · gratis"], func() -> void: cs.enroll(at)])
	else:
		var n := cs.now()
		if n.kind == "club":
			o.append(["Ir al club", _club])
		o.append(["Ver notas y horario", func() -> void: world.ui.open("phone", {"app": "school"})])
		if not cs.d().skipped.is_empty():
			o.append(["Recuperar una clase perdida", _recover])
		if Look.years(Life.s.look) >= 18:
			o.append(["Dejar la escuela", cs.quit])
	o.append(["Cursos sueltos", func() -> void: world.actions._study(false)])
	world.ui.choose("Secretaría 事務室", "%s · %s" % [Life.campus.level(), LifeCampus.NAMES[cs.now().kind]], o)


## Sentarse en el banco: si hay clase, se cursa; si no, avisa.
func _class() -> void:
	var cs := Life.campus
	var n := cs.now()
	if not cs.enrolled() or n.kind != "class" or cs.at() != at:
		world.actions._study(true)
		return
	if cs.attended(n.i):
		Life.notify("Ya cursaste esta hora", "La próxima empieza después del recreo.")
		return
	await _lesson(cs.subject(n.i), n, cs.exam() and n.i == 2)


func _lesson(k: String, n: Dictionary, test: bool) -> void:
	var s: Dictionary = Life.data.campus.subjects[k]
	var it := world.insides.current()
	if it == null:
		return
	busy = true
	world.actions.busy = true
	var late: bool = Life.hour() > float(n.from) + 0.34
	var back := world.walker.global_position
	var seat := it.global_transform * InteriorPlans.seat(2, 1)
	await world.ui.fade(func() -> void:
		world.walker.pose("sit_table", seat, it.global_rotation.y + PI)
		world.cam.behind())
	AudioManager.ui("ui_tap", -8.0)
	var topic: String = s.topics[_rng.randi() % s.topics.size()]
	Life.notify("%s %s" % [s.name, s.jp], ("Examen: cinco preguntas." if test else "Tema de hoy: %s." % topic) + (" Llegaste tarde." if late else ""), "warn" if late else "info")
	await get_tree().create_timer(1.6).timeout
	var score := 0.0
	if s.q.is_empty():
		score = await _play("beat", {"title": "%s: seguí el ritmo" % topic, "rounds": 24}) * 10.0
	else:
		var qs: Array = s.q.duplicate()
		qs.shuffle()
		var total := 5 if test else 3
		var right := 0
		for i in total:
			if await _ask("%s · %d de %d" % [s.name, i + 1, total], qs[i]):
				right += 1
		score = (0.0 if test else 3.0) + float(right) / total * (10.0 if test else 7.0)
	if not is_inside_tree() or not Life.active:
		return
	if late:
		score = maxf(0.0, score - 1.0)
		Life.campus.d().late = int(Life.campus.d().late) + 1
	Life.campus.mark(k, score, n.i, test)
	Life.needs.add("energy", -6.0)
	for q in kids:      # la hora compartida acerca de a poco
		if not q.pal.is_empty():
			Life.campus.befriend(q.pal.id, 0.6)
	var left: float = (float(n.to) - Life.hour()) * 60.0
	await world.ui.fade(func() -> void:
		if left > 0.0:
			Life.advance(left)
		world.walker.stand(back))
	busy = false
	world.actions.busy = false
	Life.notify("Nota: %.1f" % score, "%s en %s: %.1f de promedio." % ["Examen" if test else "Clase", s.name, float(Life.campus.d().marks[k])], "good" if score >= 6.0 else "warn")
	Life.touch()


func _ask(title: String, q: Array) -> bool:
	var op := [q[1], q[2], q[3]]
	op.shuffle()
	var pick := [-1]
	world.ui.choose(title, q[0], op.map(func(t: String) -> Array: return [t, func() -> void: pick[0] = 1 if t == q[1] else 0]))
	while pick[0] < 0 and world.ui._dialog != null:
		await get_tree().process_frame
	Life.notify("¡Correcto!" if pick[0] == 1 else "Era: " + String(q[1]), "", "good" if pick[0] == 1 else "warn")
	await get_tree().create_timer(0.45).timeout
	return pick[0] == 1


func _play(kind: String, a: Dictionary) -> float:
	var r := [-2.0]
	world.ui.game(kind, a, func(v: float) -> void: r[0] = v)
	while r[0] < -1.5:
		await get_tree().process_frame
	return maxf(0.0, r[0])


func _recover() -> void:
	var l: Array = Life.campus.d().skipped
	var k: String = l.pop_front()
	var s: Dictionary = Life.data.campus.subjects[k]
	busy = true
	var ok := 0
	if s.q.is_empty():
		ok = 2 if await _play("beat", {"title": "Recuperatorio de gimnasia", "rounds": 18}) > 0.5 else 0
	else:
		var qs: Array = s.q.duplicate()
		qs.shuffle()
		for i in 2:
			ok += int(await _ask("Recuperar %s · %d de 2" % [s.name, i + 1], qs[i]))
	busy = false
	Life.campus.mark(k, 4.0 + ok * 2.0, 9, false)
	Life.advance(30.0)
	Life.notify("Clase recuperada", "%s: %.1f" % [s.name, 4.0 + ok * 2.0], "good")


func _club() -> void:
	var cs := Life.campus
	if not cs.enrolled() or cs.now().kind != "club":
		Life.notify("Los clubes son de 14:10 a 16:00", "De lunes a viernes, para quienes están inscriptos.")
		return
	if cs.d().club == "":
		world.ui.choose("Elegí un club 部活", "Podés cambiarte cuando quieras desde la app Escuela.", Life.data.campus.clubs.map(func(q: Dictionary) -> Array:
			return ["%s  %s" % [q.name, q.jp], func() -> void:
				cs.d().club = q.id
				_club()]))
		return
	if cs.attended(5):
		Life.notify("Ya fuiste al club hoy", "Mañana hay otra reunión.")
		return
	var q: Dictionary = Life.data.campus.clubs.filter(func(e: Dictionary) -> bool: return e.id == cs.d().club)[0]
	busy = true
	var v := await _play(q.game, (q.args as Dictionary).duplicate())
	busy = false
	if not Life.active:
		return
	cs.d().done.append(Life.day() * 10 + 5)
	Life.gain(q.skill, 10.0 + v * 26.0)
	Life.needs.add("stress", -12.0)
	var mate: Dictionary = Life.data.campus.pals[Life.day() % Life.data.campus.pals.size()]
	cs.befriend(mate.id, 4.0 + v * 4.0)
	Life.advance(60.0)
	Life.notify("Club de " + q.name, "Buena reunión con %s." % mate.name, "good")


func _pal(id: String) -> void:
	var cs := Life.campus
	var p: Dictionary = Life.data.campus.pals.filter(func(q: Dictionary) -> bool: return q.id == id)[0]
	var key := "talk_%s" % id
	var fresh: bool = int(cs.d().get(key, -1)) != Life.day()
	var o := [["Charlar", func() -> void:
		if fresh:
			cs.d()[key] = Life.day()
			cs.befriend(id, 5.0)
		Life.needs.add("stress", -4.0)
		_pal(id)]]
	if cs.now().kind == "lunch":
		o.append(["Compartir el almuerzo", func() -> void:
			var b := Life.bag.box("player")
			for i in b.size():
				if Life.bag.item(b[i].id).cat == "comida":
					Life.bag.use("player", i)
					world.walker.act("eat", 2.0)
					cs.befriend(id, 9.0)
					Life.notify("Almorzaron juntos", p.name + " está de buen humor.", "good")
					return
			Life.notify("No tenés comida encima", "En el hall hay una expendedora.", "warn")])
	if cs.enrolled() and not cs.d().skipped.is_empty() and cs.pal(id) >= 50.0:
		o.append(["Pedir los apuntes", func() -> void:
			var k: String = cs.d().skipped.pop_front()
			cs.mark(k, 7.0, 9, false)
			Life.notify("Apuntes de " + String(Life.data.campus.subjects[k].name), "Gracias a %s quedó recuperada." % p.name, "good")])
	if cs.now().kind == "club":
		o.append(["Ir juntos al club", _club])
	o.append(["Nos vemos", func() -> void: pass])
	world.ui.choose("%s · %s" % [p.name, p.role], "«%s»\nAmistad: %d de 100" % [p.say[_rng.randi() % p.say.size()], int(cs.pal(id))], o)

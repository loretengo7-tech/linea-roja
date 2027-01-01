extends Node
## Recorre la historia de punta a punta en el mundo real, haciendo lo que haria quien juega (los trayectos largos se saltean).
## godot --headless --path . res://tests/story_test.tscn -- a01[:paso] ... | lugares | cronicas | carrera

var w: OpenWorld
var bad := 0
var good := 0


func t(what: String, ok: bool) -> void:
	if ok:
		good += 1
		print("  ok    ", what)
	else:
		bad += 1
		printerr("  FALLA ", what)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _ready() -> void:
	Life.dir = "user://prueba_historia_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Life.dir)
	SaveSystem.data["settings"]["quality"] = 0
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "libre")
	Life.s.minutes = 12.0 * 60.0
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.ready_ok:
		await get_tree().process_frame
	await wait(0.5)
	var a := Array(OS.get_cmdline_user_args())
	if a.is_empty():
		a = ["a01"]
	for k: String in a:
		if k.get_slice(":", 0) == "carrera":      # carrera, o carrera:<cual>
			await _race(k.get_slice(":", 1) if ":" in k else "")
		elif k == "lugares":
			_lugares()
		else:
			var todos := Life.story.side() if k == "cronicas" else [Life.story.find(k.get_slice(":", 0))]
			for c: Dictionary in Life.story.chapters():      # los anteriores ya estan hechos
				if c.id == todos[0].id: break
				if not Life.story.done(c.id): Life.story.rec().done.append(c.id)
			for c: Dictionary in todos:
				if ":" in k:      # un solo paso
					c = c.duplicate(true)
					c.steps = c.steps.slice(int(k.get_slice(":", 1)) - 1, int(k.get_slice(":", 1)))
				await _chapter(c, 0 if ":" in k else -1)
	print("RESULTADO historia ", " ".join(a), ": ", good, " bien, ", bad, " mal")
	get_tree().quit(1 if bad else 0)


func _go(p: Vector3) -> void:
	if w.fleet.driving:
		w.leave_car(true)
		await wait(0.2)
	w.teleport(p + Vector3.UP * 0.2, 0.0)
	for i in 600:
		await get_tree().process_frame
		if w.zone_of(p) == "" or w.ward_ready(w.zone_of(p)):
			break
	await wait(0.4)


func _drive(p: Vector3) -> void:
	await _go(p)
	if w.fleet.driving:
		return
	var c := Life.garage.car(str(int(Life.s.cars[0].uid)))
	w.fleet.place_near(str(int(c.uid)), p)
	for i in 60:      # el modelo del auto se carga en segundo plano: con la maquina ocupada tarda mas
		await wait(0.4)
		w.fleet.enter(str(int(c.uid)))
		if w.fleet.driving: break
		OS.delay_msec(50)
	t("se sube al auto", w.fleet.driving != null) if w.fleet.driving == null else null
	await wait(0.4)


func _press(what: String) -> bool:
	for i in 40:
		await get_tree().process_frame
		w._find()
		for k in w.prompts.size():
			if w.prompts[k].act == what:
				w.use_prompt(k)
				return true
	return false


func _names() -> String: return ", ".join(w.prompts.map(func(e: Dictionary) -> String: return e.text))


func _chapter(c: Dictionary, solo := -1) -> void:
	print("--- ", c.id, " ", c.name)
	var s := w.story
	await _go(LifeStory.place(c.at))
	if solo < 0:
		t("%s: se ofrece en su lugar (%s)" % [c.id, _names()], await _press("story") or Life.story.done(c.id))
	s.start(c, 0)
	w.ui._drop_dialog()
	w.ui._apply()
	var money := Life.bank.total()
	var was := -1
	var quieto := 0
	while s.on and quieto < 12:
		if s.st == was:
			quieto += 1
			await wait(0.3)
			continue
		quieto = 0
		was = s.st
		await _step(c, s.step, "%s %d/%d %s" % [c.id, s.st + 1, c.steps.size(), s.step.t])
		if w.ui.page != "":
			w.ui.close()
	if s.on:
		t("%s: se trabo en el paso %d" % [c.id, s.st + 1], false)
		s.quit()
		return
	t("%s: terminado" % c.id, Life.story.done(c.id))
	t("%s: paga %d" % [c.id, c.reward], Life.bank.total() >= money + float(c.reward) - 400.0)
	t("%s: la camara vuelve" % c.id, not s.shot.current and w.ui.hud.visible and w.walker.human.visible)


## Escena: cada renglon con la camara viendo a quien habla, la gente en el piso y nadie encimado.
func _escena(n: String) -> void:
	var s := w.story
	var e := s.esc
	var was := s.st
	for i in 150:
		await get_tree().process_frame
		if e.on and not e.gente.is_empty() and s.shot.current: break
	t(n + ": empieza la escena", e.on and s.shot.current and s._busy == "talk")
	var tapado := 0
	var total := 0
	var juntos := ""
	var enterrado := ""
	var i0 := -2
	var tope := 0
	while s.on and s.st == was and tope < 6000:
		tope += 1
		await get_tree().process_frame
		if not e.on: continue
		if e.i != i0 and not e._ocupada:
			i0 = e.i
			await wait(0.45)
			if not e.on or s.st != was: break
			for a: String in e.gente:
				var q: Node3D = e.gente[a].n
				if not q.visible: continue
				var piso := s._floor(q.global_position) if e.gente[a].asiento.is_empty() else s.piso(q.global_position)      # quien se sienta apoya en el asiento: se mide contra el suelo
				if absf(piso.y - q.global_position.y) > 0.12: enterrado = "%s a %.2f del piso (renglon %d)" % [a, q.global_position.y - piso.y, e.i]
				for b: String in e.gente:
					if b > a and e.gente[b].n.visible and e.gente[a].h and e.gente[b].h and not e.gente[a].gesto in ["abraza_a", "abraza_b", "mano_hombro"] and not e.gente[b].gesto in ["abraza_a", "abraza_b", "mano_hombro"] and q.global_position.distance_to(e.gente[b].n.global_position) < 0.42:
						juntos = "%s y %s a %.2f m (renglon %d)" % [a, b, q.global_position.distance_to(e.gente[b].n.global_position), e.i]
			var l: Variant = e.lineas[e.i] if e.i >= 0 and e.i < e.lineas.size() else null
			if l is Array and e.gente.has(l[0]) and e.gente[l[0]].n.visible:
				total += 1
				var cab := e.cabeza(l[0])
				if s._ray(s.shot.global_position, cab + (s.shot.global_position - cab).normalized() * 0.2) or not s.shot.is_position_in_frustum(cab) and not (l.size() > 4 and l[4] in ["mano", "cielo", "paisaje", "espalda"]):
					tapado += 1
					print("    no se ve a ", l[0], " en el renglon ", e.i, " plano ", l[4] if l.size() > 4 else "-")
		if not e.ops.is_empty(): s.pick(0)
		else: s.tap()
	t(n + ": termina", s.st != was or not s.on)
	t(n + ": se ve a quien habla (%d de %d)" % [total - tapado, total], tapado <= int(total * 0.1))
	t(n + ": nadie encimado %s" % juntos, juntos == "")
	t(n + ": pies en el piso %s" % enterrado, enterrado == "")


func _step(c: Dictionary, e: Dictionary, n: String) -> void:
	var s := w.story
	var was := s.st
	match String(e.t):
		"cine":
			await wait(1.0)
			t(n + ": camara de cine", s.shot.current and s.holds() and not w.ui.hud.visible)
			t(n + ": filma el lugar", s.shot.global_position.distance_to(w.focus()) < 400.0)
			s.skip()
			await wait(0.3)
			t(n + ": pasa", s.on == false or s.st != was)
		"phone":
			await wait(40.0)
			t(n + ": pasa solo", s.st != was or not s.on)
		"sky": await wait(0.3)
		"talk":
			await _go(s.goal + s._abierto(e.at) * 1.8)
			await wait(1.0)
			if e.who == "yo":
				t(n + ": no espera nadie", not s._cast.has("yo"))
				t(n + ": se ofrece (%s)" % _names(), await _press("story"))
				await _escena(n)
				return
			var h: Node3D = s._cast[e.who].node if s._cast.has(e.who) else s.comp.h if e.who == "akari" and e.get("akari", true) else null
			var iguales := (1 if s._cast.has("akari") else 0) + (1 if is_instance_valid(s.comp.h) and s.comp.h.visible else 0)
			t(n + ": hay una sola Akari", iguales <= 1)
			t(n + ": esta %s" % e.who, h != null)
			if h == null: return
			t(n + ": %s tiene lugar alrededor" % e.who, w.solid_at(h.global_position) and s._ray(h.global_position + Vector3.UP, h.global_position + Vector3.UP * 1.9).is_empty())
			if e.get("akari", true) and e.who != "akari": t(n + ": Akari vino", is_instance_valid(s.comp.h) and s.comp.h.visible)
			if h.global_position.distance_to(w.focus()) > 3.2: print("    quedo a %.1f m: yo %s, %s %s, busca %s" % [h.global_position.distance_to(w.focus()), w.focus(), e.who, h.global_position, s._busy])
			t(n + ": se le puede hablar (%s)" % _names(), await _press("story"))
			await _escena(n)
		"foto":
			await _go(s.goal)
			await wait(0.6)
			t(n + ": se ofrece la foto (%s)" % _names(), await _press("story"))
			await _escena(n)
			t(n + ": queda en el album", Life.story.rec().fotos.any(func(f: Dictionary) -> bool: return f.id == c.id))
		"luz":
			await _go(s._from)
			for i in 60:
				await wait(0.1)
				if s._busy == "luz": break
			var l := StreetGraph.length(s._path)
			t(n + ": aparece la luz (%d m)" % l, s._busy == "luz" and l > 25.0)
			var alt := 0.0
			for i in 400:
				if s.st != was or not is_instance_valid(s._orbe): break
				var q := s._orbe.global_position
				alt = maxf(alt, absf(s._piso(q) - q.y))
				w.walker.place(StoryProps.at(s._path, maxf(s._u - 6.0, 0.0)) + Vector3.UP * 0.2, 0.0)
				if s._u > l * 0.9: w.walker.place(q + Vector3.UP * 0.1, 0.0)
				await wait(0.15)
			await wait(1.4)
			t(n + ": la alcanza (%.1f del piso)" % alt, s.st != was and alt < 1.6)
		"guia":
			await _go(s._from)
			for i in 60:
				await wait(0.1)
				if s._busy == "guia": break
			t(n + ": aparece Yoru (%d m)" % StreetGraph.length(s._path), s._busy == "guia" and s._orbe is Yoru)
			for i in 500:
				if s.st != was or not is_instance_valid(s._orbe): break
				w.walker.place(StoryProps.at(s._path, maxf(s._u - 3.0, 0.0)) + Vector3.UP * 0.2, 0.0)
				await wait(0.15)
			await wait(1.6)
			t(n + ": llega", s.st != was)
		"ve":
			await _go(s.goal)
			await wait(1.0)
			t(n + ": llega", s.st != was)
		"find":
			for i in e.spots.size():
				await _go(s._spots[i].pos)
				await wait(0.8)
				t(n + ": hay algo en %s" % e.spots[i][0], s._spots[i].node != null)
				t(n + ": se puede usar (%s)" % _names(), await _press("story"))
				await wait(2.6)
			for i in 24:      # espera a que termine de hablar
				await wait(0.5)
				if s.st != was: break
			t(n + ": completo", s.st != was)
		"deed":
			for i in int(e.get("n", 1)):
				Life.deed.emit(e.on, {"id": e.get("ids", [""])[0]})
			await wait(1.6)
			t(n + ": cuenta", s.st != was)
		"use":
			await _go(s.goal)
			t(n + ": se ofrece (%s)" % _names(), await _press(e.act))
			await wait(float(e.wait) + 1.5)
			t(n + ": cuenta", s.st != was)
		"game":
			await _go(s.goal + s._abierto(e.at) * 0.9)
			await wait(1.0)
			t(n + ": se puede jugar (%s)" % _names(), await _press("story"))
			await wait(0.4)
			t(n + ": abre el minijuego", w.ui._game != null)
			if w.ui._game: w.ui._game.finished.emit(0.9)
			await wait(0.8)
			t(n + ": cuenta", s.st != was)
		"race":
			await _drive(w.focus())
			t(n + ": se puede largar (%s)" % _names(), await _press("story"))
			await wait(4.2)
			t(n + ": corren %d rivales" % e.rivals.size(), w.road.on and w.road.rivals.size() == e.rivals.size())
			if not w.road.on: return
			var u0: float = w.road.rivals[0].u
			await wait(4.0)
			t(n + ": los rivales avanzan (%.0f m)" % (w.road.rivals[0].u - u0), w.road.rivals[0].u > u0 + 15.0)
			var g := w.road.to
			w._load_around(g)
			w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, g + Vector3.UP * 0.6))
			await wait(3.0)
			t(n + ": gana y sigue", s.st != was or not s.on)
		"fight":
			await _go(s.goal + s._abierto(e.at) * 1.5)
			for i in 80:
				await wait(0.1)
				if s._busy == "fight": break
			t(n + ": empieza la pelea", s._busy == "fight" and w.echoes.fighting and w.echoes.left == int(e.n))
			await wait(2.0)
			t(n + ": hay enemigos en la calle", w.combat.people(w.focus(), 25.0).any(func(q: Array) -> bool: return q[0] == "eco"))
			if c.id == "a02":      # si se cae, vuelve a empezar
				Life.needs.hurt(500.0, "") if Life.needs.on() else w._on_fainted("")
				await wait(2.0)
				t(n + ": si se cae no va al hospital", s.on and s.st == was and w.focus().distance_to(s.goal) < 30.0)
				for i in 90:
					await wait(0.1)
					if s._busy == "fight": break
				await wait(1.5)
			w.safe_t = 0.0
			for i in 900:
				if s.st != was or not s.on or not w.echoes.fighting: break
				await wait(0.1)
				if i > 10 and i % 3 == 0:
					for q: Array in w.combat.people(w.focus(), 30.0):
						if q[0] == "eco":
							w.combat.strike("eco", q[1], Vector3(3, 0, 0), 5.0, "", 40.0)
							break
			await wait(3.0)
			t(n + ": gana", s.st != was or not s.on)
		"dash":
			await _drive(w.focus())
			var g := s.goal
			var largo := w.focus().distance_to(g)
			w._load_around(g)
			w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, g + Vector3.UP * 0.6))
			await wait(1.0)
			t(n + ": llega (%.0f m en %d s)" % [largo, e.secs], s.st != was and largo / float(e.secs) < 14.0)
		"tail":
			await _go(s._from)
			await wait(1.0)
			var l := StreetGraph.length(s._path)
			t(n + ": aparece (%d m de camino)" % l, s._busy == "tail" and l > 40.0)
			Engine.time_scale = 3.0
			for i in 900:
				if s.st != was: break
				if s._cast.has(e.who):
					var h: Node3D = s._cast[e.who].node
					var q := StoryProps.at(s._path, maxf(s._u - 25.0, 0.0))
					if h.global_position.distance_to(q) > 5.0 or s._u < 25.0:
						w.walker.place(q + Vector3.UP * 0.2 + (Vector3(18, 0, 0) if s._u < 25.0 else Vector3.ZERO), 0.0)
				await get_tree().create_timer(0.25).timeout
			Engine.time_scale = 1.0
			t(n + ": llega sin que lo vean", s.st != was)
		_: t(n + ": paso desconocido", false)


## Todos los lugares del guion existen, tienen piso y estan separados entre si.
func _lugares() -> void:
	for c: Dictionary in Life.story.chapters() + Life.story.side():
		var ks := {c.at: "inicio"}
		for i in c.steps.size():
			var e: Dictionary = c.steps[i]
			for k in ["at", "to", "from"]:
				if e.has(k): ks[e[k]] = "paso %d" % (i + 1)
			for q: Array in e.get("spots", []): ks[q[0]] = "paso %d" % (i + 1)
		for k: String in ks:
			var p := LifeStory.place(k)
			t("%s %s: %s" % [c.id, ks[k], k], p != Vector3.ZERO and p.is_finite())
			var z := w.zone_of(p)
			if z != "" and z != "pais" and absf(ShibuyaPlan.wards[z].height(p.x, p.z) - p.y) > 0.6 and k[0] == "p": t("%s: %s esta a %.1f m del suelo" % [c.id, k, p.y - ShibuyaPlan.wards[z].height(p.x, p.z)], false)
		for e: Dictionary in c.steps:
			if e.t in ["luz", "guia", "tail"]:
				var ca := StoryProps.walk(ShibGraph.of(ShibuyaPlan.of(LifeStory.place(e.from))), LifeStory.place(e.from), LifeStory.place(e.to))
				t("%s: camino %s -> %s (%d m)" % [c.id, e.from, e.to, StreetGraph.length(ca)], StreetGraph.length(ca) > 40.0 and StreetGraph.length(ca) < 700.0)
				t("%s: el camino empieza en %s y termina en %s" % [c.id, e.from, e.to], not ca.is_empty() and ca[0].distance_to(LifeStory.place(e.from)) < 25.0 and ca[-1].distance_to(LifeStory.place(e.to)) < 25.0)
			for i in e.get("spots", []).size():
				for j in i:
					var d := LifeStory.place(e.spots[i][0]).distance_to(LifeStory.place(e.spots[j][0]))
					if d < 12.0: t("%s: %s y %s a %.0f m" % [c.id, e.spots[i][0], e.spots[j][0], d], false)


func _race(solo := "") -> void:
	for k: String in RoadRace.LIST:
		if solo != "" and k != solo: continue
		var p := RoadRace.start_of(k)
		await _drive(p)
		w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.5))
		await wait(0.4)
		t("%s: se ofrece (%s)" % [k, _names()], await _press("road_race"))
		w.ui._drop_dialog()
		w.ui._apply()
		w.road._pay_and_go(k)
		await wait(4.0)
		var l := w.road._len
		t("%s: %.1f km" % [k, l / 1000.0], w.road.on and l > 1200.0)
		# Los rivales corren solos hasta la llegada
		var r := w.road.rivals[0]
		var rt := w.find_route(p, w.road.to)
		var cut := 0.0      # el GPS no puede cortar camino por el agua
		for i in rt.size() - 1:
			if not CityPlan.in_city(rt[i]) or not CityPlan.in_city(rt[i + 1]):
				if rt[i].distance_to(rt[i + 1]) > 110.0:
					print("    corte ", rt[i], " -> ", rt[i + 1], " ", w.zone_of(rt[i]), "/", w.zone_of(rt[i + 1]), " ", i, " de ", rt.size())
				cut = maxf(cut, rt[i].distance_to(rt[i + 1]))
		t("%s: el GPS sigue la autopista (tramo mas largo %.0f m)" % [k, cut], cut < 110.0)
		var top := 0.0
		var secs := 0.0
		var off := 0.0
		while not r.finished and secs < 700.0:
			for j in 6:
				r.drive(0.1, 0.0)
				secs += 0.1
				top = maxf(top, r.v)
				var gap := absf(r.global_position.y - r.height(r.global_position, r.global_position.y))
				if gap > 1.0 and off < gap - 1.0:
					print("    salto en ", r.global_position.snappedf(0.1), " u ", snappedf(r.u, 1.0), " linea ", ShibGraph.along(r.line, r.u).origin.snappedf(0.1), " ", ViaPlan.near(r.global_position))
				off = maxf(off, gap)
			if int(secs * 10.0) % 60 == 0:
				await get_tree().process_frame
		t("%s: el rival llega en %s, hasta %.0f km/h" % [k, RoadRace.stamp(secs), top * 3.6], r.finished and secs > 40.0 and top > 25.0)
		t("%s: siempre sobre la calle (%.2f)" % [k, off], off < 1.0)
		var g := w.road.to
		w._load_around(g)
		w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, g + Vector3.UP * 0.6))
		await wait(1.0)
		t("%s: termina y guarda el tiempo" % k, not w.road.on and Life.s.road.has(k))

extends Node
## Recorre la historia de punta a punta en el mundo real, haciendo lo que haria quien juega (los trayectos largos se saltean).
## godot --headless --path . res://tests/story_test.tscn -- e1 [e2 ...] | viejo | cronicas | carrera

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
		a = ["e1"]
	for k: String in a:
		if k == "carrera":
			await _race()
		elif k == "cronicas":
			for i in range(1, 11):
				if not Life.story.done("e%d" % i):
					Life.story.rec().done.append("e%d" % i)
			for c: Dictionary in Life.story.side():
				await _chapter(c)
		else:
			for i in range(1, int(k.substr(1))):
				if not Life.story.done("e%d" % i):
					Life.story.rec().done.append("e%d" % i)
			await _chapter(Life.story.find(k))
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
	for i in 20:      # el modelo del auto se carga en segundo plano: con la maquina ocupada tarda mas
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


func _chapter(c: Dictionary) -> void:
	print("--- ", c.name)
	var s := w.story
	await _go(LifeStory.place(c.at))
	var ok := await _press("story")
	t("%s: se ofrece en su lugar (%s)" % [c.name, _names()], ok or Life.story.done(c.id))
	s.start(c, 0)
	w.ui._drop_dialog()
	w.ui._apply()
	var money := Life.bank.total()
	var was := -1
	var guard := 0
	while s.on and guard < 60:
		guard += 1
		if s.st == was:
			await wait(0.3)
			if s.on and s.st == was and guard > 55:
				break
			continue
		was = s.st
		var e: Dictionary = s.step
		var n := "%s %d/%d %s" % [c.id, s.st + 1, c.steps.size(), e.t]
		match String(e.t):
			"cine":
				await wait(1.0)
				t(n + ": camara de cine", s.shot.current and s.holds() and not w.ui.hud.visible)
				var clear := s.shot.global_position.distance_to(w.focus()) < 400.0
				t(n + ": filma el lugar", clear)
				s.skip()
				await wait(0.3)
				t(n + ": vuelve la camara", s.on == false or s.step.t in ["cine", "talk"] and s.holds() or not s.shot.current)
			"phone":
				for i in 400:
					await get_tree().process_frame
					if s.st != was: break
					if i % 20 == 0: s._scene += 0
				if s.st == was:
					await wait(30.0)
				t(n + ": pasa solo", s.st != was or not s.on)
			"talk":
				await _go(s.goal + Vector3(0.9, 0, 0.9))
				await wait(1.2)
				t(n + ": esta %s" % e.who, s._cast.has(e.who))
				if not s._cast.has(e.who):
					return
				var h: Node3D = s._cast[e.who].node
				await _go(h.global_position + (s._cast[e.who].dir as Vector3) * 1.4)
				t(n + ": se le puede hablar (%s)" % _names(), await _press("story"))
				await wait(0.4)
				t(n + ": dialogo abierto", s._busy == "talk" and s.shot.current)
				await wait(0.8)
				var face: Vector3 = ((w.walker.global_position - h.global_position) * Vector3(1, 0, 1)).normalized()
				t(n + ": se miran de frente", -h.global_basis.z.dot(face) > 0.7 and w.walker.human.global_basis.z.dot(face) > 0.5)
				for i in 80:
					if s.st != was or not s.on: break
					if s.panel.choosing():
						s.pick(0)
					else:
						s.panel.full()
						s.tap()
					await get_tree().process_frame
				t(n + ": termina", s.st != was or not s.on)
			"find":
				for i in e.spots.size():
					await _go(s._spots[i].pos)
					await wait(0.8)
					t(n + ": hay algo en %s" % e.spots[i][0], s._spots[i].node != null)
					t(n + ": se puede usar (%s)" % _names(), await _press("story"))
					await wait(2.6)
				await wait(3.0)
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
				await _go(s.goal + Vector3(0.6, 0, 0.6))
				await wait(1.0)
				if e.has("who") and s._cast.has(e.who):
					await _go(s._cast[e.who].node.global_position + (s._cast[e.who].dir as Vector3) * 1.4)
				t(n + ": se puede jugar (%s)" % _names(), await _press("story"))
				await wait(0.4)
				t(n + ": abre el minijuego", w.ui._game != null)
				if w.ui._game:
					w.ui._game.finished.emit(0.9)
				await wait(0.8)
				t(n + ": cuenta", s.st != was)
			"race":
				await _drive(w.focus())
				t(n + ": se puede largar (%s)" % _names(), await _press("story"))
				await wait(4.2)
				t(n + ": corren %d rivales" % e.rivals.size(), w.road.on and w.road.rivals.size() == e.rivals.size())
				var u0: float = w.road.rivals[0].u
				await wait(4.0)
				t(n + ": los rivales avanzan (%.0f m a %.0f km/h)" % [w.road.rivals[0].u - u0, w.road.rivals[0].v * 3.6], w.road.rivals[0].u > u0 + 15.0)
				var g := w.road.to
				w._load_around(g)
				w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, g + Vector3.UP * 0.6))
				await wait(3.0)
				t(n + ": gana y sigue", s.st != was or not s.on)
			"fight":
				await _go(s.goal + Vector3(1.5, 0, 0))
				for i in 80:
					await wait(0.1)
					if s._busy == "fight": break
				t(n + ": empieza la pelea", s._busy == "fight" and w.echoes.fighting and w.echoes.left == int(e.n))
				await wait(2.0)
				t(n + ": hay enemigos en la calle", w.combat.people(w.focus(), 25.0).any(func(q: Array) -> bool: return q[0] == "eco"))
				if e.get("boss", "") == "" and s.st < 6:      # si se cae, vuelve a empezar
					Life.needs.hurt(500.0, "") if Life.needs.on() else w._on_fainted("")
					await wait(2.0)
					t(n + ": si se cae no va al hospital", s.on and s.st == was and w.focus().distance_to(s.goal) < 30.0)
					for i in 90:
						await wait(0.1)
						if s._busy == "fight": break
					await wait(1.5)
				var hurt := 0
				w.safe_t = 0.0
				for i in 900:
					if s.st != was or not s.on or not w.echoes.fighting: break
					await wait(0.1)
					if i > 25 and i % 3 == 0:
						for q: Array in w.combat.people(w.focus(), 30.0):
							if q[0] == "eco":
								w.combat.strike("eco", q[1], Vector3(3, 0, 0), 5.0, "", 26.0)
								break
					hurt += 1
				await wait(3.0)
				t(n + ": gana (%.0f s)" % (hurt * 0.1), s.st != was or not s.on)
			"dash":
				await _drive(w.focus())
				var g := s.goal
				w._load_around(g)
				w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, g + Vector3.UP * 0.6))
				await wait(1.0)
				t(n + ": llega", s.st != was)
			"tail":
				await _go(s._from)
				await wait(1.0)
				t(n + ": aparece (%d m de camino)" % StreetGraph.length(s._path), s._busy == "tail")
				var l := StreetGraph.length(s._path)
				await wait(4.5)
				for i in 40:      # pegado a la espalda: tiene que darse cuenta
					if s._busy != "tail": break
					w.walker.place(s._cast[e.who].node.global_position + Vector3(0.8, 0.1, 0.8), 0.0)
					await wait(0.2)
				t(n + ": de cerca se da cuenta", s._busy != "tail")
				await wait(1.6)
				t(n + ": vuelve a empezar desde un punto cercano", s._busy == "tail" and s._u < 60.0)
				Engine.time_scale = 3.0
				for i in 900:
					if s.st != was: break
					if s._cast.has(e.who):
						var h: Node3D = s._cast[e.who].node
						var q := StoryProps.at(s._path, maxf(s._u - 25.0, 0.0))
						if h.global_position.distance_to(q) > 5.0 or s._u < 25.0:
							w.walker.place(q + Vector3.UP * 0.2 + (Vector3(18, 0, 0) if s._u < 25.0 else Vector3.ZERO), 0.0)
					if i % 12 == 0 and i > 400:
						print("    ", s._busy, " u ", snappedf(s._u, 0.1), " visto ", snappedf(s._seen, 0.01), " perdido ", snappedf(s._lost, 0.01), " yo ", w.walker.global_position.snappedf(0.1), " el ", s._cast[e.who].node.global_position.snappedf(0.1) if s._cast.has(e.who) else "")
					await get_tree().create_timer(0.25).timeout
				Engine.time_scale = 1.0
				t(n + ": llega sin que lo vean (%d de %d m)" % [s._u, l], s.st != was)
			_: await wait(0.2)
		if w.ui.page != "":
			w.ui.close()
	t("%s: terminado" % c.name, Life.story.done(c.id) and not s.on)
	t("%s: paga %d" % [c.name, c.reward], Life.bank.total() >= money + float(c.reward) - 400.0)
	t("%s: la camara vuelve" % c.name, not s.shot.current and w.ui.hud.visible)


func _race() -> void:
	for k: String in RoadRace.LIST:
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

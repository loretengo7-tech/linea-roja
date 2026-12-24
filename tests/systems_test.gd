extends Node
## Sistemas del mundo abierto: empleos completos, clases, barcos, helicoptero y transporte.
## godot --headless --path . --fixed-fps 60 res://tests/systems_test.tscn -- empleos1 a empleos5 | vehiculos
var ok := 0
var bad := 0
var w: OpenWorld

func t(n: String, c: bool) -> void:
	if c: ok += 1
	else: bad += 1
	printerr("  ok    " if c else "FALLA ", n)

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func _ready() -> void:
	var part: String = (OS.get_cmdline_user_args() + PackedStringArray(["empleos1"]))[0]
	SaveSystem.path = "user://test_sys_%s.json" % part
	Life.dir = "user://sys_%s_" % part
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	Life.s.minutes = 12.0 * 60.0
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	w.fleet.smooth = 1.0
	match part:
		"empleos1":
			for j in ["courier", "taxi", "bus", "trucker"]: await _job(j)
		"empleos2":
			for j in ["waiter", "gas", "mechanic", "office", "gardener", "realtor"]: await _job(j)
		"empleos3":
			for j in ["rider", "cleaner", "dogwalker", "photographer", "musician"]: await _job(j)
		"empleos4":
			for j in ["fisher", "barista", "chef", "bartender", "dj"]: await _job(j)
			await _games()
		"empleos5":
			for j in ["streamer", "mover", "guard", "firefighter", "paramedic"]: await _job(j)
		"vehiculos": await _craft()
	printerr("SISTEMAS %s: %d bien, %d mal" % [part, ok, bad])
	w.free()
	Life.delete_game(0)
	get_tree().quit(1 if bad else 0)


func _job(j: String) -> void:
	Life.s.minutes = Life.day() * 1440.0 + clampf(12.0, float(Life.work.info(j).hours[0]) + 1.0, float(Life.work.info(j).hours[1]) - 1.0) * 60.0
	Life.s.job = {}
	Life.work.apply(j)
	t(j + ": contratan", Life.s.job.get("id", "") == j)
	var pl := Life.events.job_place(j, w.focus())
	w.teleport(pl.out + Vector3.UP * 0.2, 0.0)
	await wait(1.0)
	if Life.work.info(j).kind in ["waiter", "minigame"]:
		for k in 100:
			if w.insides.get_live(pl.id): break
			await wait(0.05)
		w.walker.place(w.insides.get_live(pl.id).world(0, 0.05, 3.0), 0.0) if w.insides.get_live(pl.id) else null
		await wait(0.6)
	t(j + ": ofrece el turno", w.prompts.any(func(q: Dictionary) -> bool: return q.act == "job_start"))
	var c0 := Life.bank.total()
	w.jobs.begin(j)
	var stuck := 0
	var last := ""
	for k in 900:
		if not w.jobs.active(): break
		var g := w.jobs.goal
		var now := "%d %s %s" % [w.jobs.step, w.jobs._state, g.get("text", "")]
		stuck = stuck + 1 if now == last else 0
		last = now
		if stuck > 150:
			printerr("    trabado en: ", now, " ", w.prompts, " meta ", g.pos, " yo ", w.focus(), " bloq ", w.ui.blocked(), w.walker.busy(), w.actions.busy, " pag ", w.ui.page)
			w.jobs.abort("")
			break
		if w.ui._game and not w.ui._game._end:
			w.ui._game._finish(0.9)
		elif w.ui._dialog:
			var bs := w.ui._dialog.find_children("*", "Button", true, false)
			var want: String = w.jobs._client.get("dish", "") if j == "waiter" else ""
			for b: Node in bs:
				if want == "" or b.text == want:
					b.pressed.emit()
					break
		elif g.is_empty() or w.actions.busy: pass
		elif g.drive:
			if w.fleet.uid != "job":
				w.fleet.enter("job")
				await wait(1.2)
			w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, g.pos + Vector3.UP * 0.4))
			await wait(1.0)
		else:
			if w.fleet.driving: w.leave_car(true)
			var to: Vector3 = g.pos
			for tb: Dictionary in w.jobs._tables:
				if tb.open: to = tb.pos
			w.walker.place(to + Vector3(0.6, 0.1, 0.6), 0.0)
			await wait(0.5)
			if j == "photographer":
				var l := w.jobs.more._look - w.get_viewport().get_camera_3d().global_position
				w.cam.yaw = atan2(-l.x, -l.z)
				w.cam.pitch = atan2(l.y, Vector2(l.x, l.z).length())
				await wait(0.8)
			for q: Dictionary in w.prompts:
				if q.act == "job":
					w.actions.run(q.act, q.data, q.pos)
					break
		await wait(0.1)
	t(j + ": termina y cobra", not w.jobs.active() and Life.bank.total() > c0)
	await wait(0.6)
	w.ui.close()


## Los minijuegos se pueden ganar jugando bien y se pierden jugando mal.
func _games() -> void:
	var res := {"v": -9.0}
	var got := func(x: float) -> void: res.v = x
	for good in [true, false]:
		w.ui.game("order", {"title": "Prueba", "rounds": 3, "set": "chef"}, got)
		var g: MiniGame = w.ui._game
		await wait(0.3)
		for k in 200:
			if g._end: break
			g._put(g._seq[g._at] if good else (g._seq[g._at] + 1) % 6)
			await wait(0.12)
		await wait(1.3)
		t("comandas %s: %.2f" % ["bien" if good else "mal", res.v], res.v > 0.85 if good else res.v < 0.2 and res.v >= 0.0)
		w.ui.game("beat", {"title": "Prueba", "rounds": 14}, got)
		g = w.ui._game
		res.v = -9.0
		for k in 2000:
			if not is_instance_valid(g) or g._end: break
			for n: Array in g._notes:
				if n[2] == 0 and absf(n[1] - g._t) < 0.04:
					g._hit(n[0] if good else (n[0] + 1) % 4)
			await get_tree().process_frame
		await wait(1.3)
		t("ritmo %s: %.2f" % ["bien" if good else "mal", res.v], res.v > 0.9 if good else res.v < 0.35 and res.v >= 0.0)


func _craft() -> void:
	for id: String in CraftWorld.RIGS:
		var r: Dictionary = CraftWorld.RIGS[id]
		w.teleport(r.pos + Vector3(0, 1.5, 0) + Vector3(r.box.x * 0.5 + 1.5, 0, 0), 0.0)
		await wait(0.8)
		var pr := w.prompts.filter(func(q: Dictionary) -> bool: return q.act == "craft" and q.data.id == id)
		t(r.name + ": se puede alquilar", pr.size() == 1)
		w.craft.rent(id)
		w.craft.enter(id)
		var p0: Vector3 = w.craft.piloting.global_position
		var up := 0.0
		for k in 420:
			w.craft.input = Vector3(0.0, 1.0 if r.kind == "heli" else 0.0, 1.0 if r.kind == "boat" or k > 200 else 0.0)
			await get_tree().physics_frame
			up = maxf(up, w.craft.piloting.global_position.y)
		var d := Vector2(w.craft.piloting.global_position.x - p0.x, w.craft.piloting.global_position.z - p0.z).length()
		var cc := w.craft.piloting.get_last_slide_collision()
		if d < 25.0 and cc: printerr("    choca con ", cc.get_collider(), " en ", cc.get_position(), " yo ", w.craft.piloting.global_position, " v ", w.craft._v)
		printerr("    ", r.name, " ", snappedf(d, 1), " m, altura ", snappedf(up, 1))
		t(r.name + ": avanza", d > 25.0 and (r.kind == "boat" or up > 20.0))
		for k in 1500:
			w.craft.input = Vector3(0, -1, 0)
			await get_tree().physics_frame
			if w.craft.can_leave() and k > 60: break
		if not w.craft.can_leave(): printerr("    altura ", w.craft._height(), " v ", w.craft._v, " en ", w.craft.piloting.global_position)
		t(r.name + ": se baja", w.craft.can_leave())
		w.craft.leave(not w.craft.can_leave())
		await wait(1.5)
		t(r.name + ": a pie otra vez", w.craft.piloting == null and w.walker.visible and w.walker.global_position.y > -4.0)
	# Colectivo
	var a: Dictionary = Transit.STOPS[0]
	w.teleport(a.pos + Vector3(0, 0.3, 0), 0.0)
	await wait(0.8)
	t("parada de colectivo", w.prompts.any(func(q: Dictionary) -> bool: return q.act == "bus"))
	# Clase en el instituto
	var sk := str(Life.s.skills)
	w.teleport(Vector3(-550.4, 0.3, 234.5), 0.0)
	await wait(1.5)
	w.actions.run("study", {}, w.focus())
	await wait(0.4)
	var pressed := 0
	for k in 300:
		if w.ui._dialog:
			var bs := w.ui._dialog.find_children("*", "Button", true, false)
			bs[1 if pressed == 0 else 0].pressed.emit()
			pressed += 1
		await wait(0.1)
		if pressed >= 5 and not w.actions.busy: break
	t("clase completa", pressed == 5 and sk != str(Life.s.skills) and not w.actions.busy and w.walker.mode != Walker.Mode.POSE)
	for act: String in ["class_out", "class_in"]:
		w.actions.run(act, {}, w.focus())
		await wait(1.6)
		t(act, w.insides.at == "school_0")

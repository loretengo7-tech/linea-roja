extends Node
## Horarios: que cierra y que no de noche, persianas, salida de la gente y vuelta a abrir. -- neon|shibuya|magome|horas
var w: OpenWorld
var bad := 0


func t(what: String, ok: bool) -> void:
	print(("bien  " if ok else "FALLA ") + what)
	bad += int(not ok)


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame


func hour(h: float, d := 0) -> void:
	Life.s.minutes = (Life.day() + d) * 1440.0 + h * 60.0
	w.sky.snap(Life.hour(), Life.weather())
	w._on_hour(int(h))


func _ready() -> void:
	var z: String = (OS.get_cmdline_user_args() + PackedStringArray(["neon"]))[0]
	if z == "horas":
		_horas()
		return
	SaveSystem.path = "user://test_tur_%s.json" % z
	Life.dir = "user://tur_%s_" % z
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 15.0 * 60.0
	Life.s.weather = "clear"
	Life.s.needs_on = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var o: Array = CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.get("zone", "") == ("" if z == "neon" else z) and not v.id.begins_with("is_") and v.type in ["clothes", "cafe", "electronics", "barber", "libros", "zakka", "flores", "restaurant"] and CityPlan.hours(v)[1] - CityPlan.hours(v)[0] < 20)
	var n := 0
	for v: Dictionary in o.slice(0, 3 if z != "neon" else 4):
		hour(15.0)
		w.teleport(v.out + Vector3.UP * 0.2 + (v.out - v.front).normalized() * 3.0)
		for i in 60:
			await wait(0.25)
			if w.insides.live.has(v.id) and w.insides.people[v.id].size() == w.insides.live[v.id].plan.staff.size() + w.insides.live[v.id].plan.guests.size() or i > 12 and w.insides.live.has(v.id): break
		if not w.insides.live.has(v.id):
			t("%s: se arma de dia" % v.name, false)
			continue
		var it: Interior = w.insides.live[v.id]
		for i in 80:
			if not it.busy(): break
			await wait(0.1)
		var gente: Array = w.insides.people[v.id].duplicate()
		var staff := gente.filter(func(h: Human) -> bool: return h.get_meta("staff"))
		var folk0 := w.crowd.folk.size()
		# recorridos sin atravesar muebles
		var m := w.insides.turnos._map(it)
		var cruza := 0
		for h: Human in gente:
			var p := w.insides.turnos.way(it, Vector2(h.position.x, h.position.z), Vector2(0, 0.4))
			for k in range(1, p.size() - 2):
				cruza += int(not w.insides.turnos._clear(m.merged({"busy": m.fino}, true), p[k - 1], p[k]))
			if p.size() < 3: cruza += 1
		t("%s (%s): %d personas, %d empleados, recorridos libres (%d cruces)" % [v.name, v.type, gente.size(), staff.size(), cruza], cruza == 0)
		hour(float(int(CityPlan.hours(v)[1]) % 24) + 0.02)
		await wait(1.0)
		t("  cierra: con llave y la gente sale", not is_instance_valid(it) or it.get_meta("locked", false) or w.insides.turnos.going.size() > 0)
		var casa := 0
		for i in 240:
			await wait(0.25)
			casa = maxi(casa, w.crowd.folk.filter(func(k: Crowd.Walk) -> bool: return not k.home.is_empty()).size())
			if not w.insides.live.has(v.id): break
		t("  persiana baja e interior fuera de memoria; %d salieron a la calle" % casa, not w.insides.live.has(v.id) and casa > 0)
		await wait(0.5)
		w._find_t = 0.0
		w.walker.place(v.out + Vector3.UP * 0.1, 0.0)
		await wait(0.6)
		t("  avisa cerrado " + str(w.prompts.map(func(q: Dictionary) -> String: return q.text)), w.prompts.any(func(q: Dictionary) -> bool: return q.text.contains("cerrado")))
		var lejos := 0.0
		var ks: Array = w.crowd.folk.filter(func(k: Crowd.Walk) -> bool: return not k.home.is_empty())
		var p0 := ks.map(func(k: Crowd.Walk) -> Vector3: return k.pos)
		await wait(12.0)
		for i in ks.size():
			lejos = maxf(lejos, 99.0 if ks[i] not in w.crowd.folk else ks[i].pos.distance_to(p0[i]))
		t("  caminan a su casa (%.1f m en 12 s)" % lejos, lejos > 5.0)
		hour(float(CityPlan.hours(v)[0]) + 0.02, 1)
		await wait(8.0)
		t("  a la mañana abre", w.insides.live.has(v.id) and w.insides.people[v.id].size() > 0)
		w.crowd.prime(w.focus())
		n += 1
	print("RESULTADO turnos %s: %d mal" % [z, bad])
	Life.active = false
	get_tree().quit(bad)


## Lo abierto por zona a las 3 de la mañana y a las 14.
func _horas() -> void:
	CityPlan.ensure()
	var o := {}
	for v: Dictionary in CityPlan.venues.values():
		if v.type in ["lobby", "gas", "hospital", "airport", "garaje", "business", "hotel"]:
			continue
		var z: String = v.get("zone", "neon")
		if not o.has(z): o[z] = [0, 0, 0, 0]
		o[z][0] += 1
		o[z][1] += int(CityPlan.open_now(v, 14.5))
		o[z][2] += int(CityPlan.open_now(v, 22.5))
		o[z][3] += int(CityPlan.open_now(v, 3.5))
	for z: String in o:
		t("%s: %d locales, %d a las 14:30, %d a las 22:30, %d a las 3:30" % [z, o[z][0], o[z][1], o[z][2], o[z][3]], o[z][3] < o[z][0] * 0.4 and o[z][1] > o[z][0] * 0.6)
	print("RESULTADO horas: %d mal" % bad)
	get_tree().quit(bad)

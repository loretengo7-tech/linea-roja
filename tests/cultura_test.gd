extends Node
## Cultura japonesa: puestos y objetos de la calle, cafe manga con cabina, y barreras del tren.

var ok := 0
var bad := 0
var w: OpenWorld


func t(n: String, c: bool) -> void:
	if c: ok += 1
	else: bad += 1
	printerr(("  ok    " if c else "FALLA ") + n)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _ready() -> void:
	SaveSystem.path = "user://test_cultura.json"
	Life.dir = "user://cultura_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 14.0 * 60.0
	Life.s.needs_on = false
	Life.bank.earn(5000.0, "prueba")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	await _objetos()
	await _manga()
	_barrera()
	Life.running = false
	Life.active = false
	printerr("RESULTADO cultura: %d bien, %d mal" % [ok, bad])
	get_tree().quit(1 if bad else 0)


func _objetos() -> void:
	var have := Models.japon_ids()
	var kinds := {}
	for id: String in ShibuyaPlan.WARDS:
		var wd: Ward = ShibuyaPlan.wards[id]
		var j: Array = wd.data.get("japon", [])
		t("%s: tiene objetos japoneses (%d)" % [id, j.size()], j.size() > 40)
		t(id + ": todos los objetos existen", j.all(func(v: Array) -> bool: return v[0] in have))
		for v: Array in j: kinds[v[0]] = true
	t("en los tres barrios se ven %d objetos distintos de %d" % [kinds.size(), have.size()], kinds.size() >= 10)
	for k: String in ShibActs.JAPON:
		var j: Array = ShibActs.JAPON[k]
		if j[1] == "taiko" or j[1] == "gacha":
			continue
		w.actions.run(j[1], {"k": k})
		await wait(0.3)
		if j[1] == "feria":
			t(k + ": abre el puesto con comida", w.ui.page == "shop")
			w.ui.close()
			await wait(0.2)
		else:
			t(k + ": se usa", w.walker.busy() or w.actions.busy)
			await wait(2.6)
			t(k + ": termina", not w.actions.busy)


func _manga() -> void:
	for id: String in ShibuyaPlan.WARDS:
		t(id + ": tiene cafe manga", (ShibuyaPlan.wards[id].data.venues as Array).any(func(q: Dictionary) -> bool: return q.tema == "mangacafe"))
	t("hay mangas para leer (%d)" % Mangas.free_list().size(), Mangas.free_list().size() >= 10)
	w.ui.open("mangacafe", {"name": "Café manga"})
	await wait(0.3)
	t("se abre la recepcion", w.ui.page == "mangacafe")
	w.ui.open("mangas", {})
	await wait(0.4)
	t("se abre la estanteria", w.ui.page == "mangas")
	w.ui.close()


func _barrera() -> void:
	var m := JapanMarks.new()
	add_child(m)
	m._gates.append([Vector3(10, 0, 10), [], [], null, 0.0])
	var o := []
	m.blocked(o)
	t("barrera alta: los autos pasan", o.is_empty())
	m._gates[0][4] = 1.0
	m.blocked(o)
	t("barrera baja: los autos frenan", o.size() == 1)
	m._gates.clear()
	m.queue_free()

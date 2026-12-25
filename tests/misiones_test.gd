extends Node
## Misiones: marcar cada una deja destino, ruta en el mapa y columna de luz. godot --headless --path . --fixed-fps 60 res://tests/misiones_test.tscn -- neon|tokio|campo
var w: OpenWorld
var bad := 0


func t(what: String, ok: bool) -> void:
	print(("bien  " if ok else "FALLA ") + what)
	bad += int(not ok)


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame


func _ready() -> void:
	var z: String = (OS.get_cmdline_user_args() + PackedStringArray(["neon"]))[0]
	SaveSystem.path = "user://test_mis_%s.json" % z
	Life.dir = "user://mis_%s_" % z
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 12.0 * 60.0
	Life.s.needs_on = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var at: Vector3 = {"neon": Vector3(60, 0.2, 13), "tokio": ShibuyaPlan.arrival("yotsuya"), "campo": Pais.pts[Pais.tramos[40].i0 + 60] + Vector3.UP * 0.4}[z]
	w.teleport(at)
	await wait(1.0)
	var faro: Beacon = w.find_children("*", "Beacon", true, false)[0] if w.find_children("*", "Beacon", true, false).size() else null
	for c: Node in w.get_children():
		if c is Beacon:
			faro = c
	for m: Dictionary in Life.missions.all():
		if Life.missions.done(m.id):
			continue
		w.ui.track(m)
		await wait(0.3)
		var h := Life.missions.where(m, w.focus())
		if h.is_empty():
			t("%s: explica como (%s)" % [m.name, Life.missions.how(m, w.focus())], w.target.is_empty() and Life.missions.how(m, w.focus()).length() > 15 and m.on in ["consume", "photo", "leave_home"])
			continue
		var l := StreetGraph.length(w.route)
		var cut := 0.0
		for i in range(1, w.route.size() - 2):
			cut = maxf(cut, w.route[i].distance_to(w.route[i + 1]))
		var cerca: bool = Vector2(h.out.x - w.focus().x, h.out.z - w.focus().z).length() < 20.0
		t("%s -> %s: %d m, %d puntos, salto %d m" % [m.name, h.name, l, w.route.size(), cut], w.target.get("kind", "") == "mission" and (cerca or w.route.size() > 2 and w.route[-1].distance_to(h.out) < 60.0) and faro.visible and Vector2(faro.global_position.x - h.out.x, faro.global_position.z - h.out.z).length() < 0.1)
	# llegar a la marca avisa y no se borra; elegir otro destino la reemplaza
	Life.s.missions["track"] = "s_gym"
	w.clear_target()
	w._auto_target()
	var g: Vector3 = w.target.pos
	w.set_target("Prueba", g + Vector3(300, 0, 0))
	t("un destino propio manda", w.target.kind == "user")
	w.clear_target()
	w._auto_target()
	t("al quitarlo vuelve la mision", w.target.get("kind", "") == "mission" and w.target.pos == g)
	var said := []
	Life.notified.connect(func(a: String, _b: String, _c: String) -> void: said.append(a))
	w.teleport(g + Vector3.UP * 0.2)
	await wait(2.0)
	t("avisa al llegar " + str(said), said.any(func(a: String) -> bool: return a.begins_with("Llegaste")))
	print("RESULTADO misiones: %d mal" % bad)
	Life.active = false
	get_tree().quit(bad)

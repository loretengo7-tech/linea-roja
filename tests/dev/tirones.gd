extends Node
## Cuanto tarda cada paso de armar un local y de traer un pedazo de barrio, en el hilo principal.
## godot --headless --path . --fixed-fps 60 res://tests/dev/tirones.tscn -- [zona]
var acc := {}
func t(k: String, f: Callable) -> Variant:
	var a := Time.get_ticks_usec()
	var r: Variant = f.call()
	a = Time.get_ticks_usec() - a
	if not acc.has(k): acc[k] = []
	acc[k].append(a)
	return r


func _ready() -> void:
	Life.dir = "user://tirones_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	Life.s.minutes = 660.0
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	w.teleport(ShibuyaPlan.at(-20, -25, 0.3), 0.0)
	await get_tree().create_timer(1.0).timeout
	w.set_process(false)
	var n := 0
	for id: String in CityPlan.venues:
		var v: Dictionary = CityPlan.venues[id]
		if v.get("zone", "") != "shibuya": continue
		n += 1
		if n > 60: break
		if w.insides.live.has(id): w.insides._drop(id)
		var pl: Dictionary = t("plano", func() -> Dictionary: return InteriorPlans.shop(v))
		for f: Array in pl.base: t("mueble suelto (otro hilo)", Models.furn.bind(f[0]))
		var it := Interior.new()
		t("add_child", w.insides.add_child.bind(it))
		t("cascara", it.setup.bind(id, pl, Transform3D(Basis(Vector3.UP, v.yaw), v.front)))
		var rec: Array = t("registros", Interior.to_records.bind(pl.base))
		t("amoblar", it.furnish.bind(rec))
		var k := 0
		while it.busy() and k < 200:
			k += 1
			t("amoblar por cuadro", it._process.bind(0.016))
			await get_tree().process_frame
		w.insides.live[id] = it
		t("frente", func() -> void: w.front_of(id).set_front(id, false))
		t("luces", it.set_lights.bind(true))
		w.insides.people[id] = []
		t("persona", func() -> void:
			var h := Human.create(Look.random_look(RandomNumberGenerator.new(), ""), true)
			it.add_child(h)
			h.play("idle"))
		t("frente de vuelta", func() -> void: w.front_of(id).set_front(id, true))
		w.insides.live.erase(id)
		t("borrar", it.free)
		await get_tree().process_frame
	for k: String in acc:
		var l: Array = acc[k]
		l.sort()
		var s := 0
		for q: int in l: s += q
		printerr("  %-28s n %4d  medio %6.2f ms  p95 %6.2f  peor %6.2f" % [k, l.size(), s / 1000.0 / l.size(), l[int(l.size() * 0.95)] / 1000.0, l[-1] / 1000.0])
	Life.delete_game(0)
	get_tree().quit()

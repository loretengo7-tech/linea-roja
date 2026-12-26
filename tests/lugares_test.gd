extends "res://tests/shibuya_test.gd"
## Viaja en shinkansen a cada ciudad y pueblo, baja en la estacion, entra a todos los locales, compra y visita una vivienda y vuelve.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/lugares_test.tscn -- osaka[,kioto...]

func _ready() -> void:
	SaveSystem.path = "user://test_lugares_%d.json" % OS.get_process_id()
	Life.dir = "user://lugares_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.needs_on = false
	Life.bank.earn(9.0e7, "prueba")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	if OS.get_cmdline_user_args()[0] == "auto":
		await _en_auto()
		get_tree().quit(1 if bad else 0)
		return
	var ids := OS.get_cmdline_user_args()[0].split(",")
	for z: String in ids:
		await _lugar(z)
	w.ride.train.buy("")
	var s := 0.0
	while (w.ride.on or w.zone != "" or s < 1.0) and s < 90.0:
		await wait(0.5)
		s += 0.5
	t("vuelta a la ciudad", w.zone == "" and w.walker.is_on_floor())
	Life.running = false
	Life.active = false
	printerr("RESULTADO lugares %s: %d bien, %d mal" % [ids[0], ok, bad])
	get_tree().quit(1 if bad else 0)


var _vistos := []
func _lugar(z: String) -> void:
	w.ride.train.buy(z)
	var s := 0.0
	while (w.ride.on or w.zone != z or s < 1.0) and s < 120.0:
		await wait(0.5)
		s += 0.5
	await wait(1.0)
	printerr("        memoria %d MB, %d nodos, %d recursos, barrios en memoria %d" % [OS.get_static_memory_usage() >> 20, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), ShibuyaPlan.wards.values().filter(func(q: Ward) -> bool: return q.is_open()).size()])
	if OS.has_environment("FUGA"):
		_vistos.append([z, weakref(w.shib), weakref(w.shib.map), weakref(w.shib.map.pack), weakref(w.shib.graph)])
		for a: Array in _vistos:
			printerr("        ", a[0], a.slice(1).map(func(r: WeakRef) -> bool: return r.get_ref() != null), " grafo ", ShibGraph._made.has(a[0]), " taxi ", Cab._lines.has(a[0]), " refs ", a[3].get_ref().get_reference_count() if a[3].get_ref() else 0)
	if OS.get_cmdline_user_args().size() > 1:      # solo el viaje
		return
	var p := w.walker.global_position
	t("%s: llego en %.0f s" % [z, s], w.zone == z)
	printerr("        en ", p, " suelo ", ShibuyaPlan.height(p.x, p.z), " piso ", w.walker.is_on_floor(), " ", w.walker.get_slide_collision_count())
	t("%s: bajo en la calle" % z, w.walker.is_on_floor() and absf(p.y - ShibuyaPlan.height(p.x, p.z)) < 1.6)
	# piso firme en cada punto de las veredas, y cabe una persona
	var sp := w.walker.get_world_3d().direct_space_state
	var ped: PackedVector2Array = w.shib.graph.ped
	var huecos := []
	for q: Vector2 in ped:
		var c := ShibuyaPlan.at(q.x, q.y)
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 1.6, c + Vector3.DOWN * 1.2, 1)).is_empty():
			huecos.append([roundi(q.x), roundi(q.y)])
	t("%s: piso firme en las veredas (%d puntos, %d huecos) %s" % [z, ped.size(), huecos.size(), str(huecos.slice(0, 5))], huecos.size() < ped.size() / 100)
	var up := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p + Vector3.DOWN * 30.0, 1))
	if not up.is_empty(): printerr("        rayo ", up.position, " ", up.collider)
	Life.s.minutes = Life.day() * 1440.0 + 13.0 * 60.0
	var l := here()
	var n := 0
	for v: Dictionary in l:
		Life.s.minutes = Life.day() * 1440.0 + 60.0 * (13.0 if CityPlan.is_open(v.type, 13.0) else 21.0)      # los bares abren de noche
		var it := await _enter(v)
		if it == null:
			t("%s: %s (%s) no se arma" % [z, v.name, v.type], false)
			continue
		var y := w.walker.global_position.y - it.global_position.y
		var acts := it.things.filter(func(e: Dictionary) -> bool: return e.has("act")).size()
		var va: bool = w.insides.at == v.id and it.records.size() >= 8 and absf(y) < 0.4 and acts > 0
		n += int(va)
		if not va:
			t("%s: %s (%s) adentro=%s muebles=%d alto=%.2f usos=%d" % [z, v.name, v.type, w.insides.at, it.records.size(), y, acts], false)
	t("%s: se entra a los %d locales" % [z, l.size()], n == l.size() and n > 5)
	# vivienda: una casa y, si hay, un departamento
	for flat: bool in [false, true]:
		var k := CityPlan.properties.keys().filter(func(i: String) -> bool: return CityPlan.properties[i].get("zone", "") == z and (CityPlan.properties[i].kind == "flat") == flat and CityPlan.properties[i].template != "own")
		if k.is_empty():
			if not flat: t("%s: hay casas en venta" % z, false)
			continue
		var id: String = k[k.size() / 2]
		t("%s: se compra %s" % [z, CityPlan.properties[id].name], Life.estate.buy(id))
		if flat:
			continue
		w.teleport(Life.estate.door(id) + Vector3(0, 0.2, 0), 0.0)
		for i in 500:
			await get_tree().process_frame
			var h := w.insides.get_live(id)
			if h and h.is_live(): break
		var it := w.insides.get_live(id)
		if it == null:
			t("%s: la casa se arma" % z, false)
			continue
		w.walker.place(it.door_spot(), 0.0)
		await wait(0.8)
		t("%s: adentro de la casa, %d muebles" % [z, it.records.size()], w.insides.at == id and it.records.size() > 25 and absf(w.walker.global_position.y - it.global_position.y) < 0.5)
	# lo que hay para usar en la calle
	var used := {}
	for h: Array in JapanMarks.spots_of(ShibuyaPlan.wards[z]):
		used[h[2]] = [h[0], maxf(3.2, h[4])]
	for what: String in used:
		var q: Vector3 = used[what][0]
		w.teleport(q + Vector3(0, 0.4, 0), 0.0)
		await wait(0.8)
		t("%s: se llega a «%s» (%.1f m, a %s del centro)" % [z, what, w.walker.global_position.distance_to(q), (q - ShibuyaPlan.wards[z].origin).snappedf(0.1)], w.walker.global_position.distance_to(q) < float(used[what][1]))
	var pk: Array = w.calles().parked
	if not ShibuyaPlan.wards[z].data.get("autos", []).is_empty():      # autos de los estacionamientos: se ven, no se pisan y se roban
		var np := pk.size()
		var juntos := 0
		for i in np:
			for j in range(i + 1, np):
				juntos += int(pk[i][1].origin.distance_to(pk[j][1].origin) < 2.4)
		t("%s: %d autos estacionados, ninguno encimado (%d)" % [z, np, juntos], np > 40 and juntos == 0)
		var e: Array = pk[0]
		w.teleport(e[1] * Vector3(1.7, 0.3, 0.0), 0.0)
		await wait(1.0)
		var i := w.prompts.find_custom(func(q: Dictionary) -> bool: return q.act == "steal_car")
		t("%s: ofrece robar el auto estacionado" % z, i >= 0)
		if i >= 0:
			w.use_prompt(i)
			await wait(5.0)
			t("%s: queda manejando el estacionado" % z, w.fleet.driving != null and w.calles().parked.size() == np - 1)
			if w.fleet.driving:
				w.fleet.leave(true)
				await wait(0.5)


## Por la autopista nacional: se llega manejando a cada lugar, sobre la calzada y con el auto derecho, y se vuelve.
func _en_auto() -> void:
	w.jobs._van("aurora_sedan", "808080")
	await wait(0.5)
	w.fleet.enter(w.fleet.cars.keys()[0])
	await wait(1.0)
	for z: String in ShibuyaPlan.far_ids() + ["shibuya", ""]:
		await w.drive_to(z)
		await wait(2.0)
		var v := w.fleet.driving
		if v == null:
			t("en auto a %s: sigo al volante" % z, false)
			return
		var p := v.global_position
		var y := ShibuyaPlan.height(p.x, p.z) if z != "" else 0.0
		t("en auto a %s: en la calle (%s, %.2f)" % [z, w.surface_at(p), p.y - y], w.zone == z and w.surface_at(p) in ["asphalt", "sidewalk"] and absf(p.y - y) < 1.5 and v.global_basis.y.y > 0.9)
	Life.running = false
	Life.active = false
	printerr("RESULTADO lugares auto: %d bien, %d mal" % [ok, bad])

extends Node
## La playa de Kamakura jugada: se baja del parque al agua caminando, se pisa arena, se moja, se nada y se vuelve.
## godot --headless --path . --fixed-fps 60 res://tests/playa_test.tscn
var ok := 0
var bad := 0
var w: OpenWorld
var wd: Ward


func t(n: String, c: bool) -> void:
	if c: ok += 1
	else: bad += 1
	printerr("  ok    " if c else "FALLA ", n)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func piso(x: float, d: float) -> float:
	var z := d - Playa.mar_adentro(wd, x, 0.0)
	var o := wd.origin + Vector3(x, 0, z)
	o.y = 30.0
	var r := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3.DOWN * 60.0, 1))
	return r.position.y - Playa.arena(wd, x, z) if r else INF


func piso_y(p: Vector3) -> float:
	p.x += 0.13      # justo en la union de dos triangulos el rayo puede pasar de largo
	var r := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 8.0, 1))
	return r.position.y if r else -99.0


func _ready() -> void:
	SaveSystem.path = "user://test_playa.json"
	Life.dir = "user://playa_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 13.0 * 60.0
	Life.s.needs_on = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	wd = ShibuyaPlan.wards["kamakura"]
	w.teleport(ShibuyaPlan.arrival("kamakura") + Vector3(0, 0.3, 0), 0.0)
	await wait(2.0)
	t("estamos en Kamakura", ShibuyaPlan.cur.id == "kamakura")
	w.ui.input.enabled = false
	# el piso que se toca es el que dicen las cuentas, sin huecos
	var peor := 0.0
	var donde := ""
	for x: float in range(-380, 381, 20):
		for d: float in [1.0, 6.0, 15.0, 25.0, 40.0, 70.0]:
			if Playa.BOCAS.kamakura.any(func(b: Array) -> bool: return absf(x - float(b[0])) < 14.0): continue
			var e := absf(piso(x + 0.37, d))
			if e > peor and not (e < 4.5 and absf(x) > 375.0):
				peor = e
				donde = "%.0f, %.0f" % [x, d]
	t("la arena se pisa donde se ve (peor %.2f en %s)" % [peor, donde], peor < 0.9)
	# caminar derecho al mar desde el parque, en varios lugares
	for x: float in [-330.0, -150.0, 8.0, 100.0, 230.0, 320.0] if not "gente" in OS.get_cmdline_user_args() else []:
		var z0 := -Playa.mar_adentro(wd, x, 0.0)
		w.teleport(wd.at(x, z0 - 7.0, 0.4), PI)
		await wait(0.4)
		var arena := false
		var salto := 0.0
		var y := w.walker.global_position.y
		w.walker.view_yaw = PI
		for i in 60 * 22:
			w.walker.move = Vector2(0, 1)
			w.walker.view_yaw = PI
			w.cam.yaw = PI
			if OS.has_environment("VER") and i % 20 == 0: printerr("   ", i, " ", (w.walker.global_position - wd.origin).snappedf(0.01), " ", w.walker.mode, " ", w.surface_at(w.walker.global_position), " ", w.walker.is_on_floor())
			await get_tree().physics_frame
			var p := w.walker.global_position
			salto = maxf(salto, absf(p.y - y))
			y = p.y
			var d := Playa.mar_adentro(wd, p.x - wd.origin.x, p.z - wd.origin.z)
			if d > 3.0 and d < 8.0: arena = arena or w.surface_at(p) == "sand"
			if d > 48.0: break
		w.walker.move = Vector2.ZERO
		var q := w.walker.global_position
		var d1 := Playa.mar_adentro(wd, q.x - wd.origin.x, q.z - wd.origin.z)
		t("x %.0f: llega al agua sin trabarse (%.0f m, %.2f bajo el mar, escalon %.2f)" % [x, d1, w.walker.depth_here(), salto], d1 > 40.0 and w.walker.depth_here() > 0.25 and salto < 0.35)
		t("x %.0f: pisa arena" % x, arena)
	var hondo := wd.at(-60.0, 200.0, 0.0)
	t("mar adentro hay agua para nadar", w.water_at(hondo) - (wd.origin.y + Playa.arena(wd, -60.0, 200.0)) > 1.5)
	w.teleport(Vector3(hondo.x, Playa.MAR - 0.5, hondo.z), 0.0)
	await wait(2.0)
	t("y se nada (%s)" % Walker.Mode.keys()[w.walker.mode], w.walker.mode != Walker.Mode.FOOT)
	t("en la arena seca no hay agua", w.water_at(wd.at(-60.0, 8.0 - Playa.mar_adentro(wd, -60.0, 0.0))) < -900.0)
	t("en la calle de la costa tampoco", w.water_at(wd.at(-60.0, 40.0)) < -900.0)
	# la gente
	var g := ShibGraph.of(wd)
	var viejos: int = wd.data.ped.size() / 2
	var mojados := 0
	var hondos := 0
	for i in range(viejos, g.ped.size()):
		var s := g.spot(i)
		if absf(s.y - piso_y(s)) > 0.12:
			hondos += 1
			printerr("    ", (s - wd.origin).snappedf(0.1), " piso ", piso_y(s) - wd.origin.y)
		if w.water_at(s) > s.y: mojados += 1
	t("los paseos de la playa van por la arena (%d puntos, %d con el piso lejos, %d en el agua)" % [g.ped.size() - viejos, hondos, mojados], g.ped.size() - viejos > 120 and hondos == 0 and mojados == 0)
	t("los puntos de antes no cambian de numero", g.ped[viejos - 1].is_equal_approx(Vector2(wd.data.ped[-2], wd.data.ped[-1])))
	t("perros a la manana y no con lluvia ni de madrugada", Paseadores.perros(8.0, 0.0) >= Paseadores.perros(13.0, 0.0) and Paseadores.perros(8.0, 0.6) == 0 and Paseadores.perros(3.0, 0.0) == 0)
	t("playeros de dia y con buen tiempo", Paseadores.hay_playeros(14.0, 0.0) and not Paseadores.hay_playeros(21.0, 0.0) and not Paseadores.hay_playeros(14.0, 0.5))
	var pa: Paseadores = w.shib.paseadores if w.shib else null
	t("el barrio tiene paseadores", pa != null)
	if pa:
		pa._ya = true
		var cerca := wd.at(-60.0, 20.0 - Playa.mar_adentro(wd, -60.0, 0.0))
		for i in 12: pa._playeros(cerca, true)
		for i in 6: pa._perros(cerca, 2)
		pa._ya = false
		t("hay gente en la arena (%d) y perros (%d)" % [pa._sit.size(), pa._duo.size()], pa._sit.size() >= 3 and pa._duo.size() == 2)
		var lejos := 0.0
		for h: Human in pa._sit.values(): lejos = maxf(lejos, absf(h.global_position.y - piso_y(h.global_position)))
		t("parados sobre la arena (%.2f)" % lejos, lejos < 0.1)
		var de: Vector3 = pa._duo[0][0].global_position
		var correa := 0.0
		for i in 600:
			for d: Array in pa._duo:
				pa._anda(d, 1.0 / 60.0, Vector3.INF)
				correa = maxf(correa, d[0].global_position.distance_to(d[1].global_position))
		t("el perro va con la correa (%.1f m) y avanzan (%.1f m)" % [correa, de.distance_to(pa._duo[0][0].global_position)], correa < 2.6 and de.distance_to(pa._duo[0][0].global_position) > 2.0)
		for i in 3: pa._playeros(cerca + Vector3(900, 0, 0), true)
		pa._perros(cerca + Vector3(900, 0, 0), 2)
		t("lejos se van todos", pa._sit.is_empty() and pa._duo.is_empty())
	Life.running = false
	Life.active = false
	printerr("RESULTADO playa: %d bien, %d mal" % [ok, bad])
	get_tree().quit(1 if bad else 0)

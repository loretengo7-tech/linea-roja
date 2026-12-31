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
	for x: float in [-330.0, -150.0, 8.0, 100.0, 230.0, 320.0]:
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
	Life.running = false
	Life.active = false
	printerr("RESULTADO playa: %d bien, %d mal" % [ok, bad])
	get_tree().quit(1 if bad else 0)

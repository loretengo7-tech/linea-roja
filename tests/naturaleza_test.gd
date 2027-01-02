extends Node3D
## Naturaleza: la ola borra las pisadas, hojas y petalos sobre autos y bancos, y lo que se posa en la ropa.
var bien := 0
var mal := 0
func ver(q: String, si: bool, n: Variant = "") -> void:
	if si: bien += 1
	else: mal += 1
	print("  ok     " if si else "  FALLA  ", q, "  ", n)


func _caja(t: Vector3, p: Vector3) -> void:
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	(f.shape as BoxShape3D).size = t
	b.add_child(f)
	add_child(b)
	b.position = p


func _ready() -> void:
	Life.new_game(3, {"name": "Prueba", "surname": "Uno", "look": Look.default_look()}, "libre")
	Life.running = false
	Pais.ensure()
	GraphicsSettings.look = 2
	# la ola: continua, vuelve a cero y con temporal sube mas
	var salto := 0.0
	var maxi_ := 0.0
	var mini_ := 1.0
	var va := -1.0
	for i in 900:
		Oleaje.tick(0.05, 0.0)
		var a := Oleaje.sube(100.0, 40.0)
		if va >= 0.0: salto = maxf(salto, absf(a - va))
		va = a
		maxi_ = maxf(maxi_, a)
		mini_ = minf(mini_, a)
	ver("la ola sube y vuelve sin saltos", salto < 0.012 and maxi_ > 0.08 and maxi_ < 0.23 and mini_ < 0.003, [salto, maxi_, mini_])
	var agua := FileAccess.get_file_as_string("res://shaders/water.gdshader")
	ver("el agua usa la misma cuenta", agua.contains("oleada.x / 7.5 + sin(p.x * 0.021) * 0.30 + sin(p.y * 0.017 + 1.0) * 0.36") and agua.contains("(0.68 + 0.32 * sin(floor(f) * 2.4))"))
	# una playa de verdad del pais
	var h := Huellas.new()
	add_child(h)
	var playa := Vector3(100.0, Pais.MAR, 420.0)      # la de Ciudad Neon: el mar esta a la altura MAR
	h._pon(playa + Vector3(0, 0.03, 0), Basis.IDENTITY, Vector3.UP, Vector2(0.1, 0.3), 1, 1.0)
	h._pon(playa + Vector3(0, 0.36, 0), Basis.IDENTITY, Vector3.UP, Vector2(0.1, 0.3), 1, 1.0)
	h._pon(playa + Vector3(0, 1.20, 0), Basis.IDENTITY, Vector3.UP, Vector2(0.1, 0.3), 1, 1.0)
	h._pon(playa + Vector3(0, 0.03, 0), Basis.IDENTITY, Vector3.UP, Vector2(0.1, 0.3), 0, 1.0)
	ver("solo las de arena al alcance de la ola la esperan", h._playa.size() == 2, h._playa.keys())
	for i in 160:
		Oleaje.tick(0.1, 0.0)
		h.tick(0.1, 0.0)
	ver("la ola borro la de abajo", not h._playa.has(0))
	ver("y dejo la de mas arriba", h._playa.has(1))
	# petalos sobre un auto estacionado y un banco
	Life.s.minutes = 1440.0 * 5 + 720.0
	ver("es primavera", Life.season() == 1, Life.season())
	_caja(Vector3(60, 0.2, 60), Vector3(0, -0.1, 0))
	_caja(Vector3(1.7, 0.45, 0.6), Vector3(-2.0, 0.225, 1.2))
	var ids: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/traffic.json")).keys().filter(func(i: String) -> bool: return not TrafficKit.es_moto(i))      # las motos no tienen capo ni techo
	ver("todos los autos tienen donde juntar hojas", ids.all(func(i: String) -> bool: return Hojarasca._spots(i).size() >= 60), ids.filter(func(i: String) -> bool: return Hojarasca._spots(i).size() < 60))
	for k in 3: await get_tree().physics_frame
	var ho := Hojarasca.new()
	add_child(ho)
	Hojarasca.anota(Vector3.ZERO, "sakura", 1.0)
	var auto := [ids[0], Transform3D(Basis(Vector3.UP, 0.4), Vector3(2.6, 0, 0)), Color.WHITE]
	ho.quietos = [auto]
	ho.tick(0.016, Vector3(0, 1.6, 4), Vector3.INF, null, true, 0.0, true)
	var arriba: Array = ho._encima.values()[0][1] if not ho._encima.is_empty() else []
	ver("hay petalos sobre el auto", arriba.size() >= 6 and arriba.all(func(i: int) -> bool: return ho._hojas[i][0].y > 0.45), arriba.size())
	var banco := ho._hojas.filter(func(e: Variant) -> bool: return e != null and e[0].y > 0.4 and e[0].y < 0.5 and Vector2(e[0].x + 2.0, e[0].z - 1.2).length() < 1.0).size()
	ver("se juntan en el banco", banco >= 5, banco)
	ver("ninguno adentro del auto", ho._pie.values()[0][1].all(func(i: int) -> bool: return arriba.has(i) or not ho._bajo_auto(ho._hojas[i][0])))
	ver("la copa se reconoce desde abajo y no desde lejos", not ho.copa(Vector3(1, 0, 1)).is_empty() and ho.copa(Vector3(9, 0, 1)).is_empty())
	ho.quietos = []
	for i in 240: ho.tick(0.033, Vector3(0, 1.6, 4), Vector3.INF, null, true, 0.0, true)
	ver("si el auto se va, caen al piso", arriba.all(func(i: int) -> bool: return ho._hojas[i][0].y < 0.1))
	# lo que se posa en la ropa
	for quien: String in ["akari", ""]:
		var l := Look.default_look()
		if quien != "": l = StoryRun.look_of(quien).duplicate(true)
		var hu := Human.create(l)
		add_child(hu)
		hu.play("idle")
		for k in 4: await get_tree().process_frame
		var po := Posado.new()
		add_child(po)
		var t0 := Time.get_ticks_usec()
		po.tick(0.02, hu, [], 1.0, 1.0, 0.0)
		var t1 := Time.get_ticks_usec() - t0
		var espera := 0
		while po._sitios.is_empty() and espera < 300:
			await get_tree().process_frame
			po.tick(0.02, hu, [], 1.0, 1.0, 0.0)
			espera += 1
		print("  sitios ", po._sitios.size(), "  primer cuadro ", t1 / 1000.0, " ms")
		var alto := 0.0
		for i in 90: po.tick(0.05, hu, [[Color.PINK], 1.0, true], 1.0, 1.0, 0.0)
		for e: Array in po._q:
			if e[8] == null: alto = maxf(alto, (e[11].global_transform * e[11].get_bone_global_pose(e[0]) * (e[1] as Vector3)).y)
		ver("copos y petalos en la ropa " + quien, po.cuantos(2) > 12 and po.cuantos(1) > 0 and alto > 1.2 and alto < 2.1, [po.cuantos(2), po.cuantos(1), alto])
		for i in 320: po.tick(0.05, hu, [], 0.0, 0.0, 0.0)
		ver("los copos se derriten", po.cuantos(2) < 3, po.cuantos(2))
		for i in 300: po.tick(0.05, hu, [], 0.0, 0.0, 6.0)
		ver("corriendo se cae todo", po._q.is_empty(), po._q.size())
		po.queue_free()
		hu.queue_free()
	print("RESULTADO naturaleza: %d bien, %d mal" % [bien, mal])
	get_tree().quit()

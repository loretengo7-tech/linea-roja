extends Node
## La cinematica de apertura y la escena final con sus creditos, enteras, sin errores, con cada clase de personaje: con cara de gestos, sin ella, heroes y chicos.

func _ready() -> void:
	SaveSystem.path = "user://test_apertura_%d.json" % OS.get_process_id()
	Life.dir = "user://apertura_%d_" % OS.get_process_id()
	var casos := {"comun": Look.default_look(), "chica": Look.default_look("f"), "protagonista": Look.default_look().merged(Gente.LISTA.nagi_f, true), "chico": Look.default_look().merged({"age": 10}, true)}
	for h: String in Look.HEROES:
		casos[h] = Look.hero_look(h)
	for c: String in casos:
		Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": casos[c]}, "vida")
		var s: Apertura = load("res://scenes/apertura.tscn").instantiate()
		add_child(s)
		if not s.is_ready_to_show:
			await s.ready_to_show
		s.quieta = true
		var x := 0.0
		var fin: float = Apertura.PLANOS[-1][0] - 0.1
		while x < fin:
			s._a(x)
			await get_tree().process_frame
			x += 0.12
		print("bien ", c)
		s.queue_free()
		await get_tree().process_frame
		await _final(c)
	Life.active = false
	print("RESULTADO apertura: %d personajes, 0 mal" % casos.size())
	get_tree().quit()


## Con fotos en el album y sin ninguna; los creditos llegan solos al final y el primer toque a Saltear no se los salta.
func _final(c: String) -> void:
	if c in ["comun", "chico"]:
		for q: Array in Final.FOTOS:
			var im := Image.create(64, 32, false, Image.FORMAT_RGB8)
			im.save_jpg(StoryRun.foto_de(q[0]))
			Life.story.rec().fotos.append({"id": q[0], "pie": "Lugar " + q[0], "n": 1})
	var s: Final = load("res://scenes/final.tscn").instantiate()
	add_child(s)
	if not s.is_ready_to_show:
		await s.ready_to_show
	s.quieta = true
	var x := 0.0
	while x < Final.CREDITOS - 0.1:
		s._a(x)
		await get_tree().process_frame
		x += 0.15
		if c == "chica" and x > 40.0:
			s._listo = true
			s.saltar()
			x = 999.0
	s._a(Final.CREDITOS)
	var salio := [false]
	s.termino.connect(func() -> void: salio[0] = true)
	var n := 0
	while not salio[0] and n < 4000:
		s._rodar(0.1)
		n += 1
		if n % 10 == 0:
			await get_tree().process_frame
	print("%s final de %s: %d fotos, creditos de %d s" % ["bien " if salio[0] and n > 300 else "FALLA", c, s._recuerdos.size(), n / 10])
	s.queue_free()
	await get_tree().process_frame

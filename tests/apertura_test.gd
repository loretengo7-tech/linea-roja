extends Node
## La cinematica de apertura entera, sin errores, con cada clase de personaje: con cara de gestos, sin ella, heroes y chicos.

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
	Life.active = false
	print("RESULTADO apertura: %d personajes, 0 mal" % casos.size())
	get_tree().quit()

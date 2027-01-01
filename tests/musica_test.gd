extends Node
## La musica del menu rota, se puede fijar y no pisa la de la carrera ni la de la historia.
func _ready() -> void:
	var a := AudioManager
	var mal := [0]
	var ver := func(q: String, ok: bool) -> void:
		print("  ok    " if ok else "  FALLA ", q)
		mal[0] += int(not ok)
	SaveSystem.data["settings"]["menu_song"] = 0
	for n: String in a.MENU + ["music_race", "ui_tap", "ui_back", "checkpoint", "phone", "bell", "cash", "lock", "door", "hist_akari", "hist_final"]:
		var s: AudioStream = a.sound(n)
		ver.call("%s: %.1f s" % [n, s.get_length() if s else 0.0], s != null and s.get_length() > 0.05)
	a.play_music("music_menu")
	await get_tree().create_timer(1.0).timeout
	ver.call("empieza el primer tema", a._music.stream == a.sound("music_menu") and a._music.playing)
	a._music.finished.emit()
	await get_tree().create_timer(1.0).timeout
	ver.call("al terminar sigue el segundo", a._music.stream == a.sound("music_menu_2"))
	a.play_music("music_race")
	await get_tree().create_timer(1.0).timeout
	a._music.finished.emit()
	await get_tree().create_timer(0.8).timeout
	ver.call("la carrera se queda con su tema, en bucle", a._music.stream == a.sound("music_race", true) and a._music.stream.loop)
	a.play_music("")
	SaveSystem.data["settings"]["menu_song"] = 3
	a.play_music("music_menu")
	await get_tree().create_timer(1.0).timeout
	ver.call("se puede elegir uno fijo", a._music.stream == a.sound("music_menu_3", true))
	SaveSystem.data["settings"]["menu_song"] = 0
	# la lluvia cambia de volumen sin cortarse: afuera, adentro, afuera; y vuelve si arranca de nuevo mientras se iba
	for q: Array in [[1.0, 1.7], [0.25, 0.8], [0.75, 0.8]]:
		a.set_rain(q[0])
		var antes: float = a._rain.get_playback_position()
		for i in int(q[1] / 0.25):      # como el mundo: la pide cuatro veces por segundo
			a.set_rain(q[0])
			await get_tree().create_timer(0.25).timeout
		ver.call("lluvia a %.2f: %.1f dB" % [q[0], a._rain.volume_db], a._rain.playing and absf(a._rain.volume_db - (linear_to_db(q[0]) - 7.0)) < 0.3 and (q[0] == 1.0 or a._rain.get_playback_position() > antes))
	a.set_rain(0.0)
	await get_tree().create_timer(0.2).timeout
	a.set_rain(1.0)
	await get_tree().create_timer(0.9).timeout
	ver.call("vuelve a llover mientras se iba", a._rain.playing and absf(a._rain.volume_db + 7.0) < 0.3)
	for i in 6:
		a.set_rain(0.0)
		await get_tree().create_timer(0.25).timeout
	ver.call("para de llover", not a._rain.playing)
	# la radio: cada tema existe y dura lo que dice, avanza sola, calla con la historia y se apaga al bajar
	for e: Array in Radio.EMISORAS:
		for x: Array in e[2]:
			var s: AudioStream = load(Radio.DIR + x[0] + ".ogg")
			ver.call("%s: %s" % [e[0], x[2]], s != null and absf(s.get_length() - x[1]) < 0.6)
	var fin: float = Radio.EMISORAS[0][2][0][1]
	var base := 0.0
	while Radio.al_aire(1, base)[0] != 0 or Radio.al_aire(1, base)[1] > 1.0: base += 0.5
	ver.call("al terminar un tema sigue el otro", Radio.al_aire(1, base + fin - 2.0)[0] == 0 and Radio.al_aire(1, base + fin + 1.0)[0] == 1)
	a.play_music("")
	SaveSystem.data["settings"]["radio"] = 1
	var f := Fleet.new()
	add_child(f)
	f.set_process(false); f.set_physics_process(false)
	a.radio.fleet = f
	await get_tree().create_timer(0.6).timeout
	ver.call("sin nadie al volante no suena", not a.radio.sonando())
	f.driving = Vehicle.new(); f.engine_on = true
	await get_tree().create_timer(1.6).timeout
	var q := Radio.al_aire(1)
	ver.call("al volante suena el tema al aire, por donde va (%.1f y %.1f s)" % [a.radio._p.get_playback_position(), q[1]], a.radio.sonando() and a.radio.tema == q[0] and absf(a.radio._p.get_playback_position() - q[1]) < 1.5 and a.radio._p.volume_db > -8.0)
	a.play_music("hist_akari")
	await get_tree().create_timer(1.2).timeout
	ver.call("calla con la musica de la historia", a.radio._p.volume_db < -50.0)
	a.play_music("")
	await get_tree().create_timer(1.5).timeout
	ver.call("y vuelve", a.radio._p.volume_db > -8.0)
	var vistos := []
	for i in 5:
		vistos.append(a.radio.siguiente()[0])
		await get_tree().create_timer(0.7).timeout
		ver.call("cambia a " + vistos[i], a.radio.sonando() == (Radio.puesta() > 0))
	ver.call("cinco posiciones distintas", vistos.size() == 5 and vistos.count("Radio apagada") == 1)
	f.engine_on = false
	await get_tree().create_timer(1.4).timeout
	ver.call("sin motor se calla", not a.radio.sonando())
	f.driving.free(); f.driving = null
	print("RESULTADO musica: %d mal" % mal[0])
	get_tree().quit(mal[0])

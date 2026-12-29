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
	print("RESULTADO musica: %d mal" % mal[0])
	get_tree().quit(mal[0])

extends Node
## La musica del menu rota, se puede fijar y no pisa la de la carrera ni la de la historia.
func _ready() -> void:
	var a := AudioManager
	var mal := 0
	var ver := func(q: String, ok: bool) -> void: print("  ok    " if ok else "  FALLA ", q)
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
	get_tree().quit(mal)

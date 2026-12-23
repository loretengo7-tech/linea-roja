extends Node
## Escena principal del juego de mentira que arma tests/actualizar.sh. Hace un paso y sale contando que paso.
var a := {}
func say(k: String, v: Variant) -> void: print("DATO ", k, "=", v)
func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var U: Node = get_node("/root/Updater")
	var B: Node = get_node("/root/Boot")
	U.api = "http://127.0.0.1:" + a.get("puerto", "1")
	say("version", U.version())
	say("cosa", get_node("/root/Cosa").text())
	say("fallo", B.failed)
	if not a.has("sin_confirmar"):
		B.confirm()
	if a.has("clave"):
		say("clave", U.set_token(a.clave))
	if a.has("bajar"):
		await U.check()
		say("paso1", U.step)
		if U.step == U.S.FOUND:
			U.download()
			while U.busy(): await get_tree().process_frame
		say("paso", U.step)
		say("error", U.error)
		say("avance", "%.2f" % U.progress)
	if a.has("servir"):
		var p := ENetMultiplayerPeer.new()
		p.create_server(int(a.servir))
		multiplayer.multiplayer_peer = p
		await get_tree().create_timer(float(a.get("s", "8"))).timeout
	if a.has("pedir"):
		var p := ENetMultiplayerPeer.new()
		p.create_client("127.0.0.1", int(a.pedir))
		multiplayer.multiplayer_peer = p
		U.offered.connect(func(v: String) -> void: say("ofrece", v))
		var t := Time.get_ticks_msec()
		while U.better() == 0 and Time.get_ticks_msec() - t < 6000: await get_tree().process_frame
		U.ask_wifi()
		while U.busy() and Time.get_ticks_msec() - t < 9000: await get_tree().process_frame
		say("paso", U.step)
		say("error", U.error)
	get_tree().quit()

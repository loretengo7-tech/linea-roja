extends Node
## Capturas de cada pantalla del menu: godot --path . res://tests/menu_shot.tscn -- <carpeta> [paginas separadas por coma] [auto]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://shot_menu.json"
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	SaveSystem.data.settings.dynamic_resolution = false
	GraphicsSettings.apply()
	if a.size() > 2:
		Game.race_config.car = a[2]
	var m: Node3D = (load("res://scenes/menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(m)
	await m.ready_to_show
	for p in a[1].split(","):      # "settings5": la pestaña 5 de Ajustes · "main+": con una actualizacion a la vista
		if "+" in p or p == "settings5":
			Updater.info = {"v": "1.2.1", "n": 9, "bytes": 38400000, "notas": "Shibuya de noche, 40 locales nuevos y puestos de ramen."}
			Updater.step = Updater.S.FOUND
		SettingsPanel.first = int(p.trim_prefix("settings"))
		m.screens.open(p.rstrip("0123456789+"))
		Engine.time_scale = 6.0
		for i in 9:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [a[0], p])
		print("ok ", p)
	get_tree().quit()

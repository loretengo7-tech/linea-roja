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
	for p in a[1].split(","):
		m.screens.open(p)
		Engine.time_scale = 6.0
		for i in 9:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [a[0], p])
		print("ok ", p)
	get_tree().quit()

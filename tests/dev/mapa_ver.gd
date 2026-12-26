extends Node
## Mapa del telefono: -- salida zona zoom filtro ...
func _ready() -> void:
	SaveSystem.path = "user://test_mv.json"
	Life.dir = "user://mv_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var a := OS.get_cmdline_user_args()
	for i in range(1, a.size() - 2, 3):
		w.teleport(ShibuyaPlan.arrival(a[i]))
		await get_tree().create_timer(1.5).timeout
		w.ui.open("map", {"zoom": float(a[i + 1]), "filter": a[i + 2].replace("-", "")})
		get_viewport().disable_3d = true
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i / 3])
		get_viewport().disable_3d = false
	get_tree().quit()

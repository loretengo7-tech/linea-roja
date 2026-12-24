extends Node
## Cuanto tarda cada etapa de la carga del mundo: tests/dev/carga.tscn [-- akihabara]
func _ready() -> void:
	Life.dir = "user://carga_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "libre")
	var a := OS.get_cmdline_user_args()
	if a.size():
		ShibuyaPlan.ensure()
		var p := ShibuyaPlan.arrival(a[0])
		Life.s.pos = [p.x, p.y, p.z]
	OpenWorld.log_load = true
	var t0 := Time.get_ticks_msec()
	print("arranque ", t0)
	var sc: PackedScene = load("res://scenes/open_world.tscn")
	print("ETAPA %5d ms  escena y clases" % (Time.get_ticks_msec() - t0))
	var w: OpenWorld = sc.instantiate()
	add_child(w)
	while not w.is_ready_to_show:
		await get_tree().process_frame
	print("TOTAL ", Time.get_ticks_msec() - t0)
	get_tree().quit()

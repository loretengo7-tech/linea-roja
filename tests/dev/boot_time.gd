extends Node
## Tiempos de arranque: menu y entrada a la ciudad, sin pantalla. -- [x z] donde empieza
func _ready() -> void:
	SaveSystem.path = "user://dev_boot.json"
	var a := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	printerr("T autoloads ", t0)
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	printerr("T menu cargado ", Time.get_ticks_msec() - t0)
	t0 = Time.get_ticks_msec()
	add_child(m)
	if not m.is_ready_to_show: await m.ready_to_show
	printerr("T menu listo ", Time.get_ticks_msec() - t0)
	m.queue_free()
	await get_tree().process_frame
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "vida")
	if a.size() > 1:
		Life.s.pos = [float(a[0]), 5.0, float(a[1])]
	t0 = Time.get_ticks_msec()
	var w: Node = load("res://scenes/open_world.tscn").instantiate()
	printerr("T mundo cargado ", Time.get_ticks_msec() - t0)
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	printerr("T mundo listo ", Time.get_ticks_msec() - t0)
	get_tree().quit()

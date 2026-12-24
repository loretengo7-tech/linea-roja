extends Node
## Escribe data/precarga.json: todo lo que el mundo abierto tiene cargado al empezar, para adelantarlo desde el menu (Warm).
## godot --headless --path . res://tests/dev/precarga.tscn
func _ready() -> void:
	if FileAccess.file_exists(Warm.LIST):
		DirAccess.remove_absolute(Warm.LIST)
	Life.dir = "user://precarga_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "libre")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.is_ready_to_show:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var o: Array = []
	_scan("res://assets", o)
	_scan("res://shaders", o)
	_scan("res://vehicles", o)
	o.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var f := FileAccess.open(Warm.LIST, FileAccess.WRITE)
	f.store_string(JSON.stringify(o.map(func(e: Array) -> String: return e[0]), "\n"))
	f.close()
	print("precarga: ", o.size(), " recursos")
	for e: Array in o.slice(0, 12):
		print("  ", e)
	get_tree().quit()


func _scan(d: String, o: Array) -> void:
	for f in DirAccess.get_files_at(d):
		var p := d + "/" + f
		if f.get_extension() in ["import", "uid"] or not ResourceLoader.has_cached(p):
			continue
		o.append([p, FileAccess.open(p, FileAccess.READ).get_length()])
	for k in DirAccess.get_directories_at(d):
		_scan(d + "/" + k, o)

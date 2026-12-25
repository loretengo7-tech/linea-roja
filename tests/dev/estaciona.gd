extends Node
## Donde queda estacionado el auto propio pedido desde el centro de cada lugar: distancia y si hay calle.
func _ready() -> void:
	Life.dir = "user://prueba_estaciona/"
	DirAccess.make_dir_recursive_absolute(Life.dir)
	SaveSystem.data["settings"]["quality"] = 0
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "libre")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.ready_ok:
		await get_tree().process_frame
	for z: String in ShibuyaPlan.wards:
		if z == "pais": continue
		var p := LifeStory.place("k:" + z)
		var n := 0
		var mw := 0.0
		for s: Dictionary in ShibuyaPlan.of(p).lanes():
			if s.pts[s.pts.size() / 2].distance_to(p) < 260.0:
				mw = maxf(mw, s.w)
				n += 1
		var xf := w.fleet.street_spot(p, 4.6)
		print("%s: a %.0f m, %d tramos cerca, ancho max %.1f, dy %.1f" % [z, xf.origin.distance_to(p), n, mw, xf.origin.y - p.y])
	get_tree().quit()

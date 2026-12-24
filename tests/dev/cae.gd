extends Node
func _ready() -> void:
	SaveSystem.path = "user://test_ca.json"
	Life.dir = "user://ca_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	for z: String in ["akihabara", "tokio", "shibuya"]:
		w.teleport(ShibuyaPlan.arrival(z))
		await get_tree().create_timer(0.3).timeout
		var l: RailLine = w.shib.rail
		var bad := []
		for k in range(-46, 47, 2):
			var x := l.spot(float(l.station.u) + k, RailLine.IN + 1.6, RailLine.FLOOR)
			w.walker.place(x.origin + Vector3.UP * 0.25, 0)
			for i in 20: await get_tree().physics_frame
			if absf(w.walker.global_position.y - x.origin.y) > 0.2 or w.walker.global_position.distance_to(x.origin) > 0.5:
				bad.append([k, w.walker.global_position - x.origin])
		print(z, " mal ", bad)
	get_tree().quit()

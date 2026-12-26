extends Node
## Mide cuanto se separa el suelo dibujado (colision) del que calcula cada lugar, debajo de los arboles. Uso: tests/dev/ladera.tscn -- ginzan[,miyama]

func _ready() -> void:
	SaveSystem.path = "user://ladera.json"
	Life.dir = "user://ladera_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.needs_on = false
	var w: Node3D = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	for id: String in OS.get_cmdline_user_args()[0].split(","):
		w.teleport(LifeStory.place("p:%s:300:240" % id) + Vector3.UP * 0.2, 0.0)
		for i in 500: await get_tree().process_frame
		var wd: Ward = ShibuyaPlan.wards[id]
		var here: Vector3 = w.walker.global_position
		for k: String in ["pino", "arbol", "pole"]:
			var l: Array = wd.data.props[k]
			var n := 0
			var mal := 0
			var peor := 0.0
			for i in range(0, l.size(), 4):
				var p := wd.at(l[i], l[i + 1])
				if p.distance_to(here) > 220.0:
					continue
				var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 8.0, 1)
				var h: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(q)
				if h.is_empty():
					continue
				n += 1
				var d: float = p.y - h.position.y
				if absf(d) > 0.3:
					mal += 1
					if mal < 6: printerr("  ", k, " ", p.snappedf(0.1), " separado ", snappedf(d, 0.01), " ", h.collider.name)
				peor = maxf(peor, absf(d))
			printerr(id, " ", k, ": ", n, " medidos, ", mal, " a mas de 30 cm, peor ", snappedf(peor, 0.01))
	get_tree().quit()

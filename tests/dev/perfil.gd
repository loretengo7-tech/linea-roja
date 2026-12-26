extends Node
## Veredas desde donde se ve algo lejano (el Fuji) sin edificios en el medio. Uso: tests/dev/perfil.tscn -- fuji

func _ready() -> void:
	SaveSystem.path = "user://perfil.json"
	Life.dir = "user://perfil_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.needs_on = false
	var w: Node3D = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var c := LifeStory.place("k:fuji")
	w.teleport(c + Vector3.UP * 0.2, 0.0)
	for i in 600: await get_tree().process_frame
	var f := Vector3(Pais.datos.fuji[0], 540, Pais.datos.fuji[1])
	var wd: Ward = ShibuyaPlan.wards.fuji
	var s := ShibGraph.of(wd).astar
	var o := []
	for i in s.get_point_ids():
		var p := s.get_point_position(i)
		if p.distance_to(c) < 240.0:
			var libre := 0.0
			for q: float in [0.0, 0.10, -0.10, 0.2, -0.2]:
				for y: float in [1.5, 9.0]:
					var d := ((f - p) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, q)
					var h: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.UP * y + d * 200.0, 1))
					libre += 200.0 if h.is_empty() else p.distance_to(h.position)
			o.append([snappedf(libre / 10.0, 1), snappedf(p.distance_to(c), 1), (p - wd.at(0, 0, 0)).snappedf(0.1)])
	o.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in o.slice(0, 30):
		printerr(q)
	get_tree().quit()

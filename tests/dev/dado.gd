extends Node
## Aprieta "reiniciar auto" muchas veces seguidas en lugares distintos: siempre debe quedar apoyado, nunca volando.
func _ready() -> void:
	SaveSystem.path = "user://test_dado.json"
	Life.dir = "user://dado_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var mal := 0
	var a := OS.get_cmdline_user_args()
	for z: String in (a[0] if a.size() else "yotsuya,shibuya,kioto").split(","):
		w.teleport(ShibuyaPlan.arrival(z))
		await get_tree().create_timer(1.0).timeout
		var c: Dictionary = Life.s.cars[0]
		w.fleet.place_near(str(int(c.uid)), w.walker.global_position)
		for i in 600:      # el auto aparece cuando el mundo termina de cargar alrededor
			await get_tree().physics_frame
			if w.fleet.cars.has(str(int(c.uid))): break
		w.fleet.enter(str(int(c.uid)))
		for i in 240:
			await get_tree().physics_frame
			if w.fleet.driving: break
		var v: Vehicle = w.fleet.driving
		if v == null:
			print("FALLA ", z, ": no se pudo subir; auto en ", c.pos, " persona en ", w.walker.global_position, " visibles ", w.fleet.cars.keys()); mal += 1
			continue
		for caso: String in ["quieto", "volcado", "aire", "seguidas"]:
			if caso == "volcado": v.global_transform = Transform3D(Basis(v.global_basis.z, PI) * v.global_basis, v.global_position + Vector3.UP * 1.2)
			if caso == "aire": w.fleet.place(v, v.global_transform.translated(Vector3.UP * 9.0))
			var top := -INF
			for i in (10 if caso == "seguidas" else 1):
				w.fleet.upright()
				for k in 12:
					await get_tree().physics_frame
					top = maxf(top, _alto(w, v))
			for k in 90: await get_tree().physics_frame
			var h := _alto(w, v)
			var ok := h < 1.2 and top < 1.6 and v.global_basis.y.y > 0.8
			if not ok: mal += 1
			print("bien  " if ok else "FALLA ", z, " ", caso, ": alto ", snappedf(h, 0.01), " maximo ", snappedf(top, 0.01), " derecho ", snappedf(v.global_basis.y.y, 0.01))
		w.fleet.leave()
		await get_tree().create_timer(1.0).timeout
	print("RESULTADO dado: %d mal" % mal)
	get_tree().quit(mal)


func _alto(w: OpenWorld, v: Vehicle) -> float:
	var r := PhysicsRayQueryParameters3D.create(v.global_position + Vector3.UP * 0.5, v.global_position + Vector3.DOWN * 60.0, 1, [v.get_rid()])
	var h := w.get_world_3d().direct_space_state.intersect_ray(r)
	return 99.0 if h.is_empty() else v.global_position.y - h.position.y

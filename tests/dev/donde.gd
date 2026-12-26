extends Node
## Lleva al jugador a un punto usable y dice donde queda y que lo corre. Uso: tests/dev/donde.tscn -- m:kamikochi:mark_photo

func _ready() -> void:
	SaveSystem.path = "user://donde.json"
	Life.dir = "user://donde_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.needs_on = false
	var w: Node3D = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	for k: String in OS.get_cmdline_user_args():
		var p := LifeStory.place(k)
		w.teleport(p + Vector3.UP * 0.3, 0.0)
		for v in 12:
			for i in 40: await get_tree().process_frame
			printerr(k, " ", p.snappedf(0.1), " esta en ", w.walker.global_position.snappedf(0.1), " zona ", w.zone)
			if v == 6: w.teleport(p + Vector3.UP * 0.3, 0.0)
		var q := PhysicsShapeQueryParameters3D.new()
		var f := SphereShape3D.new()
		f.radius = 1.2
		q.shape = f
		q.collision_mask = 0xFFFFFFFF
		q.transform.origin = p + Vector3.UP * 1.3
		for h: Dictionary in w.get_world_3d().direct_space_state.intersect_shape(q, 12):
			printerr("  toca ", h.collider.get_path(), " ", h.collider.global_position.snappedf(0.1))
	get_tree().quit()

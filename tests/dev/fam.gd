extends Node
var w: OpenWorld
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://test_fam.json"
	SaveSystem.set_setting("quality", int(a[1]))
	Life.dir = "user://fam_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 10.3 * 60.0
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var v: Dictionary
	for q: Dictionary in CityPlan.venues.values():
		if q.name == a[0]: v = q
	var bs := Basis(Vector3.UP, v.yaw)
	for e: Array in [[0, -18, 0.6], [0, -18, 1.0], [-5, -8, 1.0], [6, -5, 1.0], [2.5, -1.2, 1.0], [-2.5, -1.2, 1.0]]:
		for run in [false, true]:
			w.teleport(v.front + bs * Vector3(e[0], 0.4, e[1]), 0.0)
			await get_tree().create_timer(0.6).timeout
			var best := 99.0
			for i in 60 * 12:
				var to: Vector3 = v.front + bs * Vector3(0, 0, 2.0 if i > 0 else 0.0) - w.walker.global_position
				var l: Vector3 = bs.inverse() * (w.walker.global_position - v.front)
				if l.z < -0.8: to = v.front + bs * Vector3(0, 0, -0.7) - w.walker.global_position
				to.y = 0
				best = minf(best, 2.0 - l.z)
				if l.z > 1.7: break
				w.walker.view_yaw = atan2(-to.x, -to.z)
				w.walker.move = Vector2(0, float(e[2]))
				w.walker.sprint = run
				await get_tree().physics_frame
			var l2: Vector3 = bs.inverse() * (w.walker.global_position - v.front)
			w.walker.move = Vector2.ZERO
			var hit := ""
			for c in w.walker.get_slide_collision_count():
				var q := w.walker.get_slide_collision(c)
				hit += " [%s n=%s p=%s]" % [(q.get_collider() as Node).get_path(), q.get_normal().snapped(Vector3.ONE * 0.1), (bs.inverse() * (q.get_position() - v.front)).snapped(Vector3.ONE * 0.05)]
			printerr("desde %s corre %s -> %s %s vivo=%s%s" % [e, run, l2.snapped(Vector3.ONE * 0.01), "ENTRO" if l2.z > 1.6 else "NO ENTRO", w.insides.live.has(v.id), hit if l2.z <= 1.6 else ""])
	get_tree().quit()

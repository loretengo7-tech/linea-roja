extends Node
## Durante un dialogo de la historia, ¿el personaje mira a quien le habla?  -- c1 2
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.dir = "user://mira_"
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var c := Life.story.find(a[0])
	w.teleport(LifeStory.place(c.steps[int(a[1])].at) + Vector3(0.9, 0.2, 0.9), 0.0)
	await get_tree().create_timer(2.0).timeout
	w.story.start(c, 0)
	w.story._drop()
	w.story._enter(int(a[1]))
	await get_tree().create_timer(1.2).timeout
	var e: Dictionary = w.story._cast[w.story.step.who]
	for side in 4:
		w.walker.place(e.node.global_position + e.dir.rotated(Vector3.UP, side * PI / 2.0) * 1.5 + Vector3.UP * 0.1, 0.0)
		await get_tree().create_timer(1.5).timeout
		var d: Vector3 = ((w.walker.global_position - e.node.global_position) * Vector3(1, 0, 1)).normalized()
		print("lado ", side, " mira ", snappedf(-e.node.global_basis.z.normalized().dot(d), 0.01), " dist ", snappedf(w.walker.global_position.distance_to(e.node.global_position), 0.01), " foco ", snappedf(w.focus().distance_to(w.walker.global_position), 0.01))
	w.story._go()
	await get_tree().create_timer(1.0).timeout
	var d: Vector3 = ((w.walker.global_position - e.node.global_position) * Vector3(1, 0, 1)).normalized()
	print("hablando: el personaje mira ", snappedf(-e.node.global_basis.z.normalized().dot(d), 0.01), "  el jugador ", snappedf(-w.walker.human.global_basis.z.normalized().dot(-d), 0.01), " camara ", snappedf(((w.story.shot.global_position - e.node.global_position) * Vector3(1, 0, 1)).normalized().dot(d), 0.01))
	get_tree().quit()

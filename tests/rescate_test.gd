extends Node
## Quien cae al mar de un pueblo costero o por un hueco vuelve a la orilla, a pie y en auto.
var w: OpenWorld
func _ready() -> void:
	Life.dir = "user://prueba_rescate_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Life.dir)
	SaveSystem.data["settings"]["quality"] = 0
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "libre")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.ready_ok: await get_tree().process_frame
	var mal := 0
	var firme := (ShibuyaPlan.wards["miyajima"] as Ward).at(-22.5, -74.0)      # a 6 m al oeste hay un hueco sin piso
	w.teleport(firme + Vector3(1.5, 0.3, 0), 0.0)
	for i in 600:
		await get_tree().process_frame
		if w.ward_ready("miyajima"): break
	await get_tree().create_timer(2.0).timeout
	var antes := w.walker.global_position
	w.walker.place(firme + Vector3(-6.0, 0.3, 0.0), 0.0)
	await get_tree().create_timer(0.4).timeout
	var bajo := w.walker.global_position.y
	await get_tree().create_timer(2.5).timeout
	var d := w.walker.global_position.distance_to(antes)
	print("  ok    " if bajo < firme.y - 0.3 and d < 3.0 else "  FALLA ", "a pie: cae (%.1f) y vuelve a %.1f m de la orilla" % [bajo - firme.y, d])
	if d >= 3.0 or bajo >= firme.y - 0.3: mal += 1
	print("RESULTADO rescate: %d mal" % mal)
	get_tree().quit(mal)

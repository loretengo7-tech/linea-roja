extends Node
## Busca huecos en el suelo: tira rayos en una grilla alrededor de los puntos dados y compara con la altura del terreno.
## -- barrio [radio] | barrio x z [radio] (coordenadas del mundo)
var w: OpenWorld
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.dir = "user://huecos_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Life.dir)
	SaveSystem.data["settings"]["quality"] = 0
	Life.new_game(0, {"name": "A", "surname": "B", "look": Look.default_look("f")}, "libre")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.ready_ok: await get_tree().process_frame
	var wd: Ward = ShibuyaPlan.wards[a[0]]
	var c := Vector3(float(a[1]), 0, float(a[2])) if a.size() > 2 else wd.at(wd.info.meet.x, wd.info.meet.z)
	c.y = wd.height(c.x, c.z)
	var r := float(a[a.size() - 1]) if a.size() in [2, 4] else 12.0
	w.teleport(wd.at(wd.info.meet.x, wd.info.meet.z) + Vector3.UP * 0.3, 0.0)
	for i in 600:
		await get_tree().process_frame
		if w.ward_ready(a[0]): break
	await get_tree().create_timer(1.0).timeout
	w.teleport(c + Vector3(1.8, 0.2, 0), 0.0)
	for i in 600:
		await get_tree().process_frame
		if w.ward_ready(a[0]): break
	for i in 8:
		print("H cae? ", w.walker.global_position, " listo ", w.ward_ready(a[0]), " solido ", w.solid_at(c), " modo ", w.walker.mode, " fisica ", w.walker.is_physics_processing())
		await get_tree().create_timer(0.15).timeout
	var paso := maxf(r / 24.0, 0.25)
	for j in range(-int(r / paso), int(r / paso) + 1):
		var s := ""
		for i in range(-int(r / paso), int(r / paso) + 1):
			var p := c + Vector3(i * paso, 0, j * paso)
			var y := wd.height(p.x, p.z)
			var h := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 2.2, p.z), Vector3(p.x, y - 12.0, p.z), 1))
			var d: float = h.position.y - y if h else -99.0
			s += "X" if d < -90 else "o" if d < -1.0 else "-" if d < -0.3 else "." if d < 0.35 else "#"
		print("H ", s)
	print("H centro ", c, " paso ", paso)
	get_tree().quit()

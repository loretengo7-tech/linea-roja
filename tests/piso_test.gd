extends Node
## En cada lugar del pais, aparecer en su punto de encuentro (y al bajar del tren) deja al jugador parado sobre el piso.
var w: OpenWorld
var bad := 0
var n := 0


func _ready() -> void:
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.needs_on = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var a := OS.get_cmdline_user_args()
	var cut := (a[0] if a.size() > 0 else "0:1").split(":")
	var k := 0
	for z: String in ShibuyaPlan.wards:
		if z == "pais": continue
		k += 1
		if a.size() > 1 and not z in a[1].split(","): continue
		if a.size() < 2 and k % int(cut[1]) != int(cut[0]): continue
		var p := LifeStory.place("k:" + z)
		w.teleport(p + Vector3.UP * 0.2, 0.0)
		for i in 500:
			await get_tree().process_frame
			if i > 60 and (w.zone == "" or w.ready_ok): break
		await get_tree().create_timer(2.0).timeout
		var q := w.walker.global_position
		n += 1
		var ok := w.walker.is_on_floor() and absf(q.y - p.y) < 0.6 and q.distance_to(p) < 3.0
		if not ok:
			bad += 1
			_busca(z, p)
		print("%s %s: punto %s quedo en %s" % ["  ok   " if ok else "FALLA", z, p, q])
	print("RESULTADO piso: %d bien, %d mal" % [n - bad, bad])
	Life.running = false
	Life.active = false
	get_tree().quit(1 if bad else 0)


## Propone el lugar abierto mas cercano: con piso a la altura de la calle y cielo libre alrededor.
func _busca(z: String, p: Vector3) -> void:
	var o := (ShibuyaPlan.wards[z] as Ward).origin
	var hay := 0
	for r in range(3, 40, 2):
		for g in 16:
			var c := p + Vector3(cos(g * TAU / 16.0), 0, sin(g * TAU / 16.0)) * r
			var libre := true
			for q: Vector2 in [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
				var h: Vector3 = (ShibuyaPlan.wards[z] as Ward).at(c.x + q.x - o.x, c.z + q.y - o.z)
				var t := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(h + Vector3.UP * 25.0, h + Vector3.DOWN * 3.0, 1))
				if t.is_empty() or absf(t.position.y - h.y) > 0.25:
					libre = false
					break
			if libre and (r > 21 or w.surface_at(c) != "asphalt"):
				hay += 1
				print("    libre a %d m: %.1f %.1f (%s)" % [r, c.x - o.x, c.z - o.z, w.surface_at(c)])
				if hay >= 6: return

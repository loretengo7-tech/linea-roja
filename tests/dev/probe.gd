extends Node3D
## Consultas sueltas con el juego cargado: godot --headless --path . res://tests/dev/probe.tscn -- alto x z x z ...
## o "piso <barrio> x z x z ..." (locales): superficie, altura calculada y altura del piso solido.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] == "alto":
		for i in range(1, a.size() - 1, 2):
			print(a[i], ",", a[i + 1], " -> ", snappedf(Terrain.height(float(a[i]), float(a[i + 1])), 0.01))
	elif a.size() > 0 and a[0] == "lugares":
		CityPlan.ensure()
		for id in ["workshop_0", "arcade_0", "club_0", "marina_0", "cityhall_0", "restaurant_0", "hotel_1", "gas_0", "racing", "hospital_0", "school_0", "cafe_0", "gym_0", "pawn_0", "library_0", "musicshop_0"]:
			var v: Dictionary = CityPlan.venues.get(id, {})
			if not v.is_empty():
				print("# ", id, " ", v.name, " ", v.type, " out ", v.out, " yaw ", snappedf(v.yaw, 0.01), " front ", v.front)
		var tp := {}
		for id: String in CityPlan.venues:
			tp[CityPlan.venues[id].type] = tp.get(CityPlan.venues[id].type, 0) + 1
		print("# ", tp)
		print("# pension ", CityPlan.properties.room_start.entry, " ", CityPlan.landmarks)
	elif a.size() > 0 and a[0] == "piso":
		CityPlan.ensure()
		var w := ShibuyaPlan.use(a[1])
		Life.new_game(3, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
		var z := ShibZone.new()
		add_child(z)
		z.build(self, false)
		for i in range(2, a.size() - 1, 2):
			var p := w.at(float(a[i]), float(a[i + 1]))
			z.load_around(p)
			await get_tree().physics_frame
			await get_tree().physics_frame
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p + Vector3.DOWN * 12.0, 1))
			print("#", a[i], ",", a[i + 1], " ", w.surface(p), " calculada ", snappedf(p.y, 0.01), " solida ", snappedf(h.position.y, 0.01) if h else "nada")
	get_tree().quit()

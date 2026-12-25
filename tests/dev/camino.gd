extends Node
## Largo de los recorridos a pie de la historia: `-- kioto:60:240` prueba de 60 a 240 m en las doce direcciones.
func _ready() -> void:
	Life.dir = "user://prueba_estaciona/"
	DirAccess.make_dir_recursive_absolute(Life.dir)
	SaveSystem.data["settings"]["quality"] = 0
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "libre")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.ready_ok:
		await get_tree().process_frame
	for z: String in OS.get_cmdline_user_args():      # largo caminando entre pares de lugares del guion: z:m1:g1:m2:g2
		var k := z.split(":")
		for g: int in range(0, 360, 30):
			var a := LifeStory.place("p:%s:%s:%d" % [k[0], k[1], g])
			var b := LifeStory.place("p:%s:%s:%d" % [k[0], k[2], g])
			print("camino %s %d: %.0f m, directo %.0f" % [z, g, StreetGraph.length(StoryProps.walk(ShibGraph.of(ShibuyaPlan.wards[k[0]]), a, b)), a.distance_to(b)])
	get_tree().quit()

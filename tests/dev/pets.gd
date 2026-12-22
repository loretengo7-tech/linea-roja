extends "res://tests/dev/stage.gd"
func shot(a: PackedStringArray) -> void:
	var i := 0
	var st := ["idle", "walk", "sit", "lie", "sleep", "eat", "play"]
	for row: Array in [["dog", "Beagle"], ["dog", "Pastor alemán"], ["cat", "Naranja"], ["rabbit", "Marrón"]]:
		for k in 7:
			var p := PetModel.create(row[0], row[1])
			add_child(p)
			p.state = st[k]
			p.speed = 1.2 if k == 1 else 0.0
			p.position = Vector3((k - 3) * 1.15, 0, 2.2 - i * 1.5)
			p.rotation.y = PI * 0.72 + PI
		i += 1
	for k in 2:
		var p := PetModel.create(["bird", "fish"][k], "")
		add_child(p)
		p.position = Vector3(-4.6 + k * 9.2, 0, 1)
	cam.fov = 40
	cam.position = Vector3(0, 2.6, 7.5)
	cam.look_at(Vector3(0, 0.1, 0.3))
	await get_tree().create_timer(0.7).timeout

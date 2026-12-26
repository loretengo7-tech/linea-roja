extends "res://tests/dev/stage.gd"
## Gente con cosas en la mano y sentada, sin cargar el mundo:
##   -- salida.png manos quien:gesto:cosa,...        -- salida.png puesta <nombre> quien:gesto[:cosa],... [angulo] [distancia]
func shot(a: PackedStringArray) -> void:
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var gente := a[a.size() - 1 if a[1] == "manos" else 3].split(",")
	var f := Vector3(0, 0, 1)
	if a[1] == "puesta":
		add_child(Utileria.montar(a[2], Vector3.ZERO, f, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z)))
	for i in gente.size():
		var q := gente[i].split(":")
		var lk: Dictionary = (Life.s.look if q[0] == "yo" else StoryRun.look_of(q[0])).duplicate(true)
		var h := Human.create(lk, true)
		add_child(h)
		Rostro.en(h)
		Cuerpo.en(h).fuerza = 0.5
		var g := q[1]
		if a[1] == "manos":
			h.position = Vector3((i - (gente.size() - 1) * 0.5) * 0.95, 0, 0)
			h.rotation.y = PI + 0.5
		else:
			var s := Utileria.asiento(a[2], q[0])
			h.position = Vector3(-float(s[0]), float(s[3]) - Doing.SEAT_Y * h.skeleton.global_basis.get_scale().y if s[3] > 0.0 else 0.0, s[1])
			h.rotation.y = PI - deg_to_rad(float(s[2]))
			g = Sentado.gesto(h, s[4], g)
		if not "_con_" in g: h.knows(g)
		h.play(g, 1.0, 0.0)
		if q.size() > 2: h.prop(Utileria.clave(q[2]))
	cam.fov = 30
	if a[1] == "manos":
		cam.position = Vector3(0, 1.25, 5.6)
		cam.look_at(Vector3(0, 0.95, 0))
	else:
		var an := deg_to_rad(float(a[4])) if a.size() > 4 else 0.7
		var r := float(a[5]) if a.size() > 5 else 5.5
		cam.position = Vector3(sin(an) * r, 1.9, 0.85 + cos(an) * r)
		cam.look_at(Vector3(0, 0.8, 0.85))

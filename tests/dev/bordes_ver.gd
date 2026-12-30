extends Node
## De que se cuelga uno en el mundo de verdad: recorre veredas de un barrio, prueba en ocho rumbos y se cuelga. -- <barrio> [carpeta] [alto minimo]
## Dice cuantos bordes hay, si se trabo o quedo en un lugar raro al subir, y con carpeta saca fotos.
var w: OpenWorld

func ver(si: bool) -> void:
	get_viewport().disable_3d = not si
	RenderingServer.render_loop_enabled = si      # solo con --fixed-fps

func foto(n: String) -> void:
	ver(true)
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(n, 0.9)
	ver(false)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.dir = "user://bv_%s_" % a[0]
	SaveSystem.path = "user://bv_%s.json" % a[0]
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": StoryRun.look_of("akari")}, "libre")
	Life.s.minutes = 1440.0 * 3 + 780.0
	Life.s.weather = "clear"
	ver(false)
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	w.teleport(ShibuyaPlan.arrival(a[0]))
	for i in 90: await get_tree().physics_frame
	w.traffic.enabled = false
	var q := w.walker
	var cuenta := {}
	var prueba := []
	var us := 0
	var n := 0
	var o := q.global_position
	for i in range(-150, 150):
		for j in range(-150, 150):
			var p := o + Vector3(i, 0, j) * 0.6
			p.y = ShibuyaPlan.height(p.x, p.z)
			var g := q.borde._ray(p + Vector3.UP * 3.2, p + Vector3.UP * 0.7)
			if g.is_empty() or g.normal.y < 0.8 or g.normal.y > 1.01: continue
			for lado: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.BACK, Vector3.RIGHT]:
				var m := p - lado * 0.75
				var f := q.borde._ray(m + Vector3.UP * 0.5, m + Vector3.DOWN * 0.6)
				if f.is_empty() or f.normal.y < 0.9: continue
				m.y = f.position.y + 0.01
				if not q.borde._cabe(m): continue
				var t := Time.get_ticks_usec()
				var b := q.borde.busca(m, lado, 0.72, 2.55, 0.95)
				us += Time.get_ticks_usec() - t
				n += 1
				if b.is_empty() or a.size() > 2 and b.filo.y - m.y < float(a[2]): continue
				m = b.filo + b.n * 0.5
				m.y = f.position.y + 0.01
				var de := "%.1f" % snappedf(b.filo.y - m.y, 0.5)
				cuenta[de] = int(cuenta.get(de, 0)) + 1
				prueba.append([m, -b.n, b, de])
				break
	printerr("BORDES %s: %d lugares, %d con borde (por altura %s), %.0f us por busqueda" % [a[0], n, prueba.size(), cuenta, us / maxf(n, 1.0)])
	var malos := 0
	for k in mini(prueba.size(), 14 if a.size() < 2 else 5):
		var e: Array = prueba[k * prueba.size() / mini(prueba.size(), 14 if a.size() < 2 else 5)]
		var yaw := atan2(-e[1].x, -e[1].z)
		q.place(e[0], yaw)
		q.view_yaw = yaw
		w.cam.yaw = yaw + 0.9
		w.cam.pitch = deg_to_rad(-6.0)
		for i in 12: await get_tree().physics_frame
		q.want_jump = true
		var vio := {}
		var fotos := 0
		for i in 150:
			await get_tree().physics_frame
			vio[q.borde.estado] = true
			if a.size() > 1 and q.borde._t > 0.3 and q.borde.on() and fotos == 0:
				fotos = 1
				await foto("%s/%s_%d_a.jpg" % [a[1], a[0], k])
			if i == 70 and q.borde.estado == Borde.E.CUELGA: q.want_jump = true
		if a.size() > 1: await foto("%s/%s_%d_b.jpg" % [a[1], a[0], k])
		var sube: float = q.global_position.y - e[0].y
		var adentro := q.test_move(q.global_transform, Vector3.UP * 0.05)
		if adentro: malos += 1
		printerr("  %s alto %.2f estados %s subio %.2f %s" % [e[3], e[2].filo.y - e[0].y, vio.keys(), sube, "TRABADO" if adentro else ""])
		q.borde.suelta()
	printerr("RESULTADO bordes %s: %d trabados" % [a[0], malos])
	Life.delete_game(0)
	get_tree().quit()

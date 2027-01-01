extends Node
## Recorre el mundo abierto por pasos y saca capturas.
## Uso: -- carpeta "paso;paso;..."   pasos: shot n | wait s | hour h | weather k | tp x y z yaw | look yaw pitch | page nombre {json} | act nombre {json} | car modelo | enter | drive s | walk dx dz s | home id | cash n | mode q | cam n | close | print expr
var w: OpenWorld
var out := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	out = a[0]
	SaveSystem.path = "user://dev_world.json"
	SaveSystem.data.settings.quality = 2
	SaveSystem.data.settings.fps = 60
	GraphicsSettings.apply()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Gente.look(Gente.PROTA[1])}, "libre" if a.size() > 2 else "vida")
	var t := Time.get_ticks_msec()
	get_viewport().disable_3d = true
	RenderingServer.render_loop_enabled = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	print("#carga ms ", Time.get_ticks_msec() - t)
	GraphicsSettings.adaptive = false
	for s: String in a[1].split(";"):
		await step(s.strip_edges())
	Life.running = false
	Life.active = false
	get_tree().quit()


func step(s: String) -> void:
	var p := s.split(" ", false)
	var js: Dictionary = {}
	var k := s.find("{")
	if k > 0:
		js = JSON.parse_string(s.substr(k))
	print("#paso ", s, " t ", Time.get_ticks_msec() / 1000, " mem ", OS.get_static_memory_usage() >> 20, " video ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20)
	match p[0]:
		"consola":      # consola <archivo>: deja el mundo abierto y hace los pasos que se vayan agregando al archivo, uno por renglon; "fin" termina
			var hechos := 0
			while true:
				var l := FileAccess.get_file_as_string(p[1]).split("\n", false)
				while hechos < l.size():
					if l[hechos].strip_edges() == "fin": return
					await step(l[hechos].strip_edges())
					hechos += 1
					print("#listo ", hechos)
				await get_tree().create_timer(0.2, true, false, true).timeout
		"shot":
			for i in 3:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			get_viewport().disable_3d = false
			for i in int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 4:
				await get_tree().process_frame
			print("#%s mem %d MB, video %d MB (texturas %d, buferes %d)" % [p[1], OS.get_static_memory_usage() >> 20, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) >> 20])
			print("#%s draws %d prim %d objs %d" % [p[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, p[1]])
			get_viewport().disable_3d = true
			RenderingServer.render_loop_enabled = false      # sin placa de video, dibujar mientras se espera lleva casi todo el tiempo; las particulas solo avanzan en los cuadros dibujados (CUADROS=20)
		"wait":      # de reloj: sin placa de video el tiempo del juego corre mucho mas lento
			var hasta := Time.get_ticks_msec() + int(float(p[1]) * 1000.0)
			while Time.get_ticks_msec() < hasta: await get_tree().process_frame
		"hour":
			Life.s.minutes = Life.day() * 1440.0 + float(p[1]) * 60.0
			w.sky.snap(Life.hour(), Life.weather())
			w._on_hour(0)
		"weather":
			Life.s.weather = p[1]
			w.sky.snap(Life.hour(), Life.weather())
		"tp":
			w.teleport(Vector3(float(p[1]), float(p[2]), float(p[3])), deg_to_rad(float(p[4])))
			await get_tree().create_timer(0.6).timeout
		"aire":      # aire <aeropuerto> u v alto hacia_u hacia_v hacia_alto [fov]: camara en el marco de un aeropuerto
			var m := Aeropuerto.marco(Aeropuerto.de(p[1]))
			var q := m * Vector3(float(p[2]), float(p[4]), -float(p[3]))
			w.teleport(m * Vector3(0, 0.4, -50), 0.0)
			w.cam.set_mode(WorldCamera.Mode.FREE)
			w.walker.visible = false
			var hacia := m * Vector3(float(p[5]), float(p[7]), -float(p[6]))
			await get_tree().create_timer(1.5).timeout
			w.cam.free_pos = q
			var e := Basis.looking_at(hacia - q).get_euler()
			w.cam.pitch = e.x
			w.cam.yaw = e.y
			w.cam.fov = float(p[8]) if p.size() > 8 else 62.0
			await get_tree().create_timer(0.5).timeout
		"vuelo":      # vuelo <de> <a> <fraccion> [afuera | derecha | pasillo]   ("-" = Ciudad Neon)
			var de := p[1].replace("-", "")
			var ha := p[2].replace("-", "")
			var ai := w.ride.air
			if ai.ticket.get("from", "?") != de or ai.ticket.get("to", "?") != ha or not ai.volando():
				ai._busy = false
				ai.ticket = {"from": de, "to": ha}
				await ai._despega()
			ai._busy = true
			ai._v = ai._vuelo.crucero
			ai._u = float(p[3]) * float(ai._vuelo.largo)
			for i in 3:
				ai._ubica(2.0)
			var f := p[4] if p.size() > 4 else ""
			if (f == "afuera") == (w.cam.mode == WorldCamera.Mode.FIRST):
				w.ride.inside_view()
			ai._lado = 1.0 if f == "derecha" else -1.0
			ai._mira()
			if f == "pasillo":
				w.cam.yaw += -1.1
			w.walker.global_position = ai.seat_at()
			await get_tree().create_timer(0.5).timeout
			var t0 := Time.get_ticks_msec()
			while not w.tierra.quieto() and Time.get_ticks_msec() - t0 < 25000:
				await get_tree().process_frame
			ai._ubica(0.0)
			print("#vuelo largo ", ai._vuelo.largo, " crucero ", ai._vuelo.crucero, " alto ", ai._en(ai._u).y)
		"puesto":      # puesto <lugar> <n>: parado frente al n-esimo puesto callejero, como quien llega a pie
			ShibuyaPlan.ensure()
			var wp: Ward = ShibuyaPlan.wards[p[1]]
			var y: Array = wp.data.yatai[int(p[2])]
			var en := wp.at(float(y[0]), float(y[1]), 0.0)
			var fr := Vector3(cos(y[2]), 0, sin(y[2]))
			w.teleport(en + fr * 3.0 + Vector3.UP * 0.4, 0.0)
			for i in 200: await get_tree().process_frame
			w.walker.human.visible = false
			await step("eye %f %f %f %f %f %f 70" % [en.x + fr.x * 7.0, en.y + 2.0, en.z + fr.z * 7.0, en.x, en.y + 1.2, en.z])
		"ren":      # ren <episodio>: viaja con Ren hasta donde empieza, y cuenta la memoria
			var mm := func() -> String: return "ram %.0f placa %.0f MB zona '%s'" % [OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, w.zone]
			print("REN antes ", mm.call())
			for c: Dictionary in Life.story.chapters():
				if c.id == p[1]:
					var tr := Time.get_ticks_msec()
					await w.story.con_ren(c)
					print("REN llega ", Time.get_ticks_msec() - tr, " ms ", mm.call(), " pausa ", get_tree().paused, " en ", w.walker.global_position, " a ", LifeStory.place(c.at).distance_to(w.walker.global_position), " m")
		"frente":      # frente <tipo> <zona> <n> [distancia]: en la vereda, mirando la fachada del n-esimo local de ese tipo
			var l := CityPlan.venues.values().filter(func(v: Dictionary) -> bool: return v.type == p[1] and v.get("zone", "") == p[2])
			var v: Dictionary = l[int(p[3])]
			var f := Vector3(sin(v.get("yaw", 0.0)), 0, cos(v.get("yaw", 0.0)))
			if v.has("raw") and v.raw.has("ox"):
				f = Vector3(v.raw.ox, 0, v.raw.oz)
			print("FRENTE ", v.name, " ", v.out, " ", v.get("raw", {}))
			var d := float(p[4]) if p.size() > 4 else 8.0
			w.teleport(v.out + f * 2.0 + Vector3.UP * 0.4, 0.0)
			for i in 200: await get_tree().process_frame
			w.walker.human.visible = false
			var y0: float = ShibuyaPlan.wards[p[2]].height(v.out.x + f.x * d, v.out.z + f.z * d) if ShibuyaPlan.wards.has(p[2]) else v.out.y
			await step("eye %f %f %f %f %f %f 74" % [v.out.x + f.x * d, y0 + 1.9, v.out.z + f.z * d, v.out.x, v.out.y + 2.2, v.out.z])
		"camino":      # camino <tramo> <fraccion> [alto]: camara a la altura de un conductor sobre una ruta del pais
			var tr: Dictionary = Pais.tramos[int(p[1])]
			var ip := int(lerpf(tr.i0 + 2, tr.i1 - 12, float(p[2])))
			var pa: Vector3 = Pais.pts[ip]
			var pb: Vector3 = Pais.pts[ip + 8]
			if w.walker.global_position.distance_to(pa) > 60.0:
				w.teleport(pa + Vector3.UP * 0.4, 0.0)
				for i in 150: await get_tree().process_frame
			w.walker.human.visible = false
			var al := float(p[3]) if p.size() > 3 else 2.2
			await step("eye %f %f %f %f %f %f 70" % [pa.x, pa.y + al, pa.z, pb.x, pb.y + 1.0, pb.z])
		"bote":      # bote <lugar> <n> [distancia]: frente a un bote de cisne del lago
			for n: Node in w.find_children("Paseo", "Node3D", true, false):
				if (n as Paseo)._ward.id == p[1]:
					var b: Vector3 = (n as Paseo)._p[int(p[2])][0]
					var lejos := float(p[3]) if p.size() > 3 else 8.0
					await step("eye %f %f %f %f %f %f 50" % [b.x + lejos * 0.8, b.y + 1.0 + lejos * 0.25, b.z + lejos * 0.6, b.x, b.y + 1.0, b.z])
		"mar":      # mar <lugar> velero|gaviota <n> [distancia]: lo sigue de cerca
			for n: Node in w.find_children("Paseo", "Node3D", true, false):
				var ps := n as Paseo
				if ps._ward.id == p[1]:
					print("#mar %s cisnes %d veleros %d gaviotas %d" % [p[1], ps._p.size(), ps._v.size(), ps._a.size()])
					var mm: MultiMesh = ps._veleros if p[2] == "velero" else ps._alas[0]
					var b := mm.get_instance_transform(int(p[3])).origin
					var l := float(p[4]) if p.size() > 4 else 6.0
					await step("eye %f %f %f %f %f %f 50" % [b.x + l * 0.8, b.y + l * 0.2, b.z + l * 0.6, b.x, b.y + (4.0 if p[2] == "velero" else 0.0), b.z])
		"ojo":      # ojo <lugar> x z alto  hacia_x hacia_z alto [campo], en metros del lugar y sobre el piso; lleva al jugador ahi
			ShibuyaPlan.ensure()
			var wd: Ward = ShibuyaPlan.wards[p[1]]
			var de := wd.at(float(p[2]), float(p[3]), 0.2)
			if w.walker.global_position.distance_to(de) > 25.0:
				w.teleport(de, 0.0)
				for i in 90: await get_tree().process_frame
			w.walker.human.visible = false
			var ha := wd.at(float(p[5]), float(p[6]), float(p[7]))
			await step("eye %f %f %f %f %f %f %s" % [de.x, de.y - 0.2 + float(p[4]), de.z, ha.x, ha.y, ha.z, p[8] if p.size() > 8 else "65"])
		"arrastra":      # arrastra x0 y0 x1 y1 [veces]: un dedo de verdad por la pantalla, de a 12 pasos
			for v in int(p[5]) if p.size() > 5 else 1:
				var a0 := Vector2(float(p[1]), float(p[2]))
				var a1 := Vector2(float(p[3]), float(p[4]))
				var et := InputEventScreenTouch.new()
				et.position = a0
				et.pressed = true
				get_viewport().push_input(et)
				for i in 12:
					var ed := InputEventScreenDrag.new()
					ed.position = a0.lerp(a1, (i + 1) / 12.0)
					ed.relative = (a1 - a0) / 12.0
					get_viewport().push_input(ed)
					await get_tree().process_frame
				et = InputEventScreenTouch.new()
				et.position = a1
				get_viewport().push_input(et)
				await get_tree().process_frame
		"plano":      # plano <lugar> x z radio [claro]: busca rincones parejos y despejados para armar una escena
			ShibuyaPlan.ensure()
			var wp: Ward = ShibuyaPlan.wards[p[1]]
			var ce := wp.at(float(p[2]), float(p[3]), 0.2)
			w.teleport(ce, 0.0)
			for i in 150: await get_tree().process_frame
			var esp: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
			var cl := float(p[5]) if p.size() > 5 else 2.6
			var lista := []
			var rr := float(p[4])
			var xx := -rr
			while xx <= rr:
				var zz := -rr
				while zz <= rr:
					var c0 := ce + Vector3(xx, 0, zz)
					var h0 := esp.intersect_ray(PhysicsRayQueryParameters3D.create(c0 + Vector3.UP * 40.0, c0 + Vector3.DOWN * 40.0, 1))
					if h0 and absf(h0.position.y - wp.height(c0.x, c0.z)) < 0.5:
						var y0: float = h0.position.y
						var peor := 0.0
						for i in 24:
							var c1 := c0 + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0) * (cl if i < 12 else cl * 0.5)
							var h1 := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c1.x, y0 + 3.2, c1.z), Vector3(c1.x, y0 - 2.0, c1.z), 1))
							peor = maxf(peor, absf(h1.position.y - y0) if h1 else 9.0)
							if peor > 0.16:
								break
						if peor <= 0.16:
							var st := wp.nearest_street(Vector3(c0.x, y0, c0.z))
							var sph := PhysicsShapeQueryParameters3D.new()
							sph.shape = SphereShape3D.new()
							(sph.shape as SphereShape3D).radius = cl * 0.8
							sph.transform.origin = Vector3(c0.x, y0 + cl * 0.8 + 0.35, c0.z)
							sph.collision_mask = 1
							if esp.intersect_shape(sph, 1).is_empty():
								lista.append([peor, "w:%s:%.1f:%.1f" % [p[1], c0.x - wp.origin.x, c0.z - wp.origin.z], ShibuyaPlan.surface(Vector3(c0.x, y0, c0.z)), st])
					zz += 1.5
				xx += 1.5
			print("#plano ", lista.size())
			lista.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
			for q: Array in lista.slice(0, 60):
				print("#plano ", q)
		"tronco":      # tronco <i>: mira de cerca el pie del i-esimo arbol de ladera mas cercano al jugador
			var wt: Ward = ShibuyaPlan.wards[w.zone]
			var at: Vector3 = w.walker.global_position
			var ps: Array = []
			for i in range(0, wt.data.props.pino.size(), 4):
				ps.append(wt.at(wt.data.props.pino[i], wt.data.props.pino[i + 1]))
			ps.sort_custom(func(m: Vector3, n: Vector3) -> bool: return m.distance_squared_to(at) < n.distance_squared_to(at))
			var pt: Vector3 = ps[int(p[1])]
			var ha2: Vector3 = pt + (at - pt).normalized() * minf(7.0, at.distance_to(pt) - 0.5)
			w.walker.human.visible = false
			await step("eye %f %f %f %f %f %f 50" % [ha2.x, wt.height(ha2.x, ha2.z) + 1.4, ha2.z, pt.x, pt.y + 0.8, pt.z])
		"lugar":      # lugar k:kioto [rumbo]: a un punto con nombre de la historia, y espera a que se arme
			w.teleport(LifeStory.place(p[1]) + Vector3.UP * 0.2, deg_to_rad(float(p[2]) if p.size() > 2 else 0.0))
			for i in 400:
				await get_tree().process_frame
				if w.zone == "" or w.ready_ok and i > 40: break
			w.cam.yaw = deg_to_rad(float(p[2]) if p.size() > 2 else 0.0)
			w.cam.pitch = -0.06
			await get_tree().create_timer(1.2).timeout
		"look":
			w.cam.yaw = deg_to_rad(float(p[1]))
			w.cam.pitch = deg_to_rad(float(p[2]))
		"inlook":      # mirar respecto de la vivienda: 0 = hacia la fachada
			w.cam.yaw = w.insides.current().global_rotation.y + deg_to_rad(float(p[1]))
			w.cam.pitch = deg_to_rad(float(p[2]))
		"eye":      # camara suelta: x y z hacia_x hacia_y hacia_z [campo]
			var e := get_node_or_null("Ojo") as Camera3D
			if e == null:
				e = Camera3D.new()
				e.name = "Ojo"
				e.far = w.cam.far
				add_child(e)
			e.fov = float(p[7]) if p.size() > 7 else 60.0
			e.look_at_from_position(Vector3(float(p[1]), float(p[2]), float(p[3])), Vector3(float(p[4]), float(p[5]), float(p[6])))
			e.current = true
			w.post.camera = e
			w.ui.visible = false
		"libre":      # vuelve de la camara suelta a la del juego
			get_node("Ojo").queue_free()
			w.cam.current = true
			w.post.camera = w.cam
			w.ui.visible = true
		"viaje":      # viaje tren <zona> | taxi x y z : deja al jugador ya arriba; "viaje frena" congela
			if p[1] == "tren":
				var l: RailLine = w.ride.train.here()
				w.ride.train.ticket = {"to": p[2] if p.size() > 2 else ""}
				w.ride.train.step = "wait"
				w.walker.place(l.stand, 0.0)
				l.put(l.halt(l.trains[l.mine]) + 0.0)
				l.trains[l.mine][3] += l.halt_time(l.trains[l.mine]) + 1.5 - l.since(l.trains[l.mine])
				w.ride.train._board()
			elif p[1] == "taxi":
				w.ride.call_taxi(Vector3(float(p[2]), float(p[3]), float(p[4])), "prueba", 0.0)
			elif p[1] == "sube":
				w.ride.state = "wait"
				w.ride.board()
		"anden":      # anden a|b|c: camara suelta en la estacion, con el tren parado
			var l: RailLine = w.ride.train.here()
			l.trains[l.mine][3] += l.halt_time(l.trains[l.mine]) + 2.0 - l.since(l.trains[l.mine])
			var c0: float = l.station.u
			var v: Array = {"a": [l.spot(c0 + 20.0, 5.0, 2.6), l.spot(c0 - 14.0, 4.2, 1.9)], "b": [l.spot(c0 + 4.0, 5.2, 2.4), l.spot(c0 - 3.0, 9.0, 1.9)], "c": [l.spot(c0 + 66.0, 13.0, 7.0), l.spot(c0 + 30.0, 2.0, 1.0)]}[p[1]]
			var g: Vector3 = v[0].origin
			var h: Vector3 = v[1].origin
			await step("eye %f %f %f %f %f %f 62" % [g.x, g.y, g.z, h.x, h.y, h.z])
		"corte":      # corte <parte a oscuras 0-1> <semilla>: corte de luz fijo
			Corriente.fijo = true
			Corriente.poner(Vector2(float(p[1]), float(p[2])))
		"omen":      # el cielo de la noche roja
			w.sky.omen = float(p[1])
			w.sky.omen_to = w.sky.omen
			w.sky.snap(Life.hour(), Life.weather())
		"tren": w.via.isle.town._wait = 0.05      # sale el trencito de Hoshimi-cho
		"clean": w.walker.human.visible = p.size() > 1      # sin el jugador, para los cuadros de la carga
		"hoja": AkaiPhone.sheet = int(p[1])      # pagina del inicio del telefono
		"page": w.ui.open(p[1], js)
		"act": w.actions.run(p[1], js, w.focus())
		"hero":
			Life.s.look = Look.hero_look(p[1])
			Life.look_changed.emit()
		"poder": w.powers.use(int(p[1]))
		"junto_auto":      # se para al lado del estacionado mas cercano, mirandolo
			var best := 1e9
			var xf := Transform3D()
			for e: Array in w.sectors.parked:
				var d: float = e[1].origin.distance_to(w.walker.global_position)
				if d < best:
					best = d
					xf = e[1]
			if best < 1e8:
				var q := xf * Vector3(1.9, 0.1, 0.4)
				w.walker.place(q, atan2(-(xf.origin - q).x, -(xf.origin - q).z))
				w.cam.behind()
				await get_tree().create_timer(1.0).timeout
		"close": w.ui.close()
		"fono":      # fono lock|unlock|hoja n|centro|recientes
			var f := AkaiPhone.current
			match p[1]:
				"lock": f._make_lock()
				"unlock": f._unlock()
				"hoja": f._to_page(int(p[2]))
				"centro":
					f._make_centre()
					f._centre_to(true)
				"recientes": f._show_recents()
			await get_tree().create_timer(0.8).timeout
		"estado": print("ESTADO modo ", w.walker.mode, " en ", w.walker.global_position, " pagina '", w.ui.page, "' haciendo '", w.doing.key, "' ocupado ", w.actions.busy, " casa '", w.insides.at, "' cam ", w.cam.mode, " dist ", w.cam._dist)
		"tv":      # tv canal [programa]: se sienta frente a la tele de la casa actual
			for e: Dictionary in w.insides.current().records:
				if Tele.SCREEN.has(e.id):
					w.doing.use("tv", {"piece": e, "home": w.insides.at})
					break
			await get_tree().create_timer(1.6).timeout
			w.tele.tune(w.tele.home, p[1], false, int(p[2]) if p.size() > 2 else 0)
			await get_tree().create_timer(float(p[3]) if p.size() > 3 else 1.0).timeout
		"press":
			for c: BaseButton in w.ui.find_children("*", "BaseButton", true, false) + ([] if w.ui._dialog == null else w.ui._dialog.find_children("*", "BaseButton", true, false)):
				if c.is_visible_in_tree() and "text" in c and c.text == s.substr(6):
					c.pressed.emit()
					break
		"car":
			var c: Dictionary = Life.garage._own(Life.garage.make(p[1]))
			w.fleet.bring(str(int(c.uid)), 0.0, "")
			await get_tree().create_timer(1.0).timeout
			w.fleet.enter(str(int(c.uid)))
			await get_tree().create_timer(1.0).timeout
		"sube":      # sube modelo dx dz: trae el auto, se para a dx,dz de el y se sube como jugando
			var c: Dictionary = Life.garage._own(Life.garage.make(p[1]))
			w.fleet.bring(str(int(c.uid)), 0.0, "")
			await get_tree().create_timer(1.5).timeout
			var au: Vehicle = w.fleet.cars[str(int(c.uid))]
			w.walker.place(au.global_transform * Vector3(float(p[2]), 0.1, float(p[3])), 0.0)
			await get_tree().create_timer(0.6).timeout
			w.actions.run("enter_car", {"uid": str(int(c.uid))}, au.global_position)
		"juego":      # juego s: deja correr s segundos del juego y lo congela para la foto; "juego 0" lo suelta
			get_tree().paused = false
			if float(p[1]) > 0.0:
				await get_tree().create_timer(float(p[1])).timeout
				get_tree().paused = true
				print("#persona ", w.walker.global_position, " ", w.walker.human.current, " modo ", w.walker.mode, " maneja ", w.fleet.driving != null)
		"carrera":      # carrera <id> [segundos]: la larga con el auto que se este manejando y mira al primer rival
			w.fleet.place(w.fleet.driving, Transform3D(Basis.IDENTITY, RoadRace.start_of(p[1]) + Vector3.UP * 0.5))
			w.road._pay_and_go(p[1])
			var hasta := Time.get_ticks_msec() + 60000
			while w.road.rivals.is_empty() and Time.get_ticks_msec() < hasta: await get_tree().process_frame
			await get_tree().create_timer(float(p[2]) if p.size() > 2 else 2.0).timeout
			var riv := w.road.rivals[0]
			var cam := Camera3D.new(); add_child(cam); cam.fov = 40.0; cam.make_current()
			cam.global_position = riv.global_transform * Vector3(2.4, 1.5, 3.2); cam.look_at(riv.global_position + Vector3.UP * 0.85)
			print("CARRERA ", w.road.on, " ", riv.who, " ", riv.model)
		"drive":
			w.ui.input.enabled = false
			w.fleet.driving.throttle = 0.7
			await get_tree().create_timer(float(p[1])).timeout
		"walk":
			w.ui.foot._knob = Vector2(float(p[1]), float(p[2]))
			w.walker.sprint = p.size() > 4
			await get_tree().create_timer(float(p[3])).timeout
			w.ui.foot._knob = Vector2.ZERO
		"home":
			Life.estate.buy(p[1])
			w.actions._ride(p[1], "")
			await get_tree().create_timer(2.5).timeout
		"door":      # comprar una casa y aparecer adentro
			Life.bank.earn(2.0e7, "prueba")
			Life.estate.buy(p[1])
			w.walker.place(Life.estate.door(p[1]) + Vector3(0, 0.2, 0), 0.0)
			w.sectors.build_now(w.walker.global_position)
			for _j in 400:
				await get_tree().process_frame
				if w.insides.get_live(p[1]) and w.insides.get_live(p[1]).is_live(): break
			w.walker.place(w.insides.get_live(p[1]).door_spot(), 0.0)
			await get_tree().create_timer(1.0).timeout
		"mueble":      # mueble <id> [accion]: se para delante del primero que haya en la casa y lo usa
			var it: Interior = w.insides.current()
			for f: Dictionary in it.records:
				if String(f.id).begins_with(p[1]):
					var xf := it.global_transform * Interior.xf_of(f)
					w.walker.place(xf * Vector3(0, 0.05, Models.furn_box(f.id).end.z + 0.4), xf.basis.get_euler().y)
					await get_tree().create_timer(0.5).timeout
					if p.size() > 2: w.actions.run(p[2], {"piece": f, "home": it.id})
					print("MUEBLE ", f.id)
					break
		"design":      # plano de un modelo en el editor
			w.ui.builder.d = HomeDesign.from_plan(p[1], p[2])
			w.ui.builder._changed()
		"moto":      # una moto del trafico delante de la camara, quieta
			w.traffic.list.clear()
			var c: Dictionary = w.traffic._make(Vector2i(5, 1), Vector2i(5, 2), 20.0)
			while not TrafficKit.es_moto(c.m):
				c = w.traffic._make(Vector2i(5, 1), Vector2i(5, 2), 20.0)
			c.xf = Transform3D(Basis(Vector3.UP, deg_to_rad(float(p[1]))), w.walker.global_position + Basis(Vector3.UP, w.cam.yaw) * Vector3(0.9, 0, -2.6))
			w.traffic.set_physics_process(false)
			w.traffic.set_process(false)
			w.traffic.enabled = false
			w.traffic.list = [c] as Array[Dictionary]
			w.traffic._draw_all()
		"take": w.fleet.take_out(str(int(Life.s.cars[int(p[1])].uid)))
		"order":      # pedido que llega a donde estoy; espera hasta ese estado
			w.courier.order([["item", "burger", 1]], true)
			Courier.orders()[0].left = 0.0
			for i in 3000:
				if w.courier.state == p[1]: break
				await get_tree().process_frame
		"job":      # empezar un empleo y aparecer a unos metros del objetivo
			Life.s.job = {"id": p[1], "since": 0}
			w.jobs.begin(p[1])
			if w.jobs.goal.has("pos"):
				var g: Vector3 = w.jobs.goal.pos
				w.teleport(g + Vector3(float(p[2]), 0.2, float(p[3])), atan2(float(p[2]), float(p[3])))
				await get_tree().create_timer(1.0).timeout
		"local":      # local <tipo> <zona>: entra al primer local de ese tipo
			for v: Dictionary in CityPlan.venues.values():
				if v.type == p[1] and v.get("zone", "") == p[2]:
					w.teleport(v.out + Vector3(0, 0.3, 0), 0.0)
					for i in 300:
						await get_tree().process_frame
						var it := w.insides.get_live(v.id)
						if it and it.is_live(): break
					w.walker.place(w.insides.get_live(v.id).world(0.0, 0.05, 1.9), w.insides.get_live(v.id).global_rotation.y)
					await get_tree().create_timer(1.0).timeout
					print("#local ", v.name, " en ", w.insides.at, " ", w.insides.get_live(v.id).things.map(func(e: Dictionary) -> String: return "%s %s" % [e.act, e.local]))
					break
		"arma":      # arma <id>: la compra y la saca
			if Arsenal.SHOP.has(p[1]): Arsenal.data().own[p[1]] = 99
			Arsenal.data().mag[p[1]] = 99
			w.arsenal.choose(p[1])
		"boton": w.arsenal.press(int(p[1]))      # boton 0 disparar, 1 apuntar, 2 recargar (o cada poder)
		"suelta": w.arsenal.release(0)
		"mana": w.powers.mana = 100.0
		"rueda": w.ui.foot.wheel.open()
		"mirar":      # mirar <mueble> [distancia]: se para delante del espejo, de espaldas a la camara
			var itm: Interior = w.insides.current()
			for f: Dictionary in itm.records:
				if String(f.id) == p[1] or p[1] == "espejo" and f.id in Mirrors.GLASS:
					print("#espejo ", f.id)
					var xm := itm.global_transform * Interior.xf_of(f)
					w.walker.place(xm * Vector3(0.12, 0.05, float(p[2]) if p.size() > 2 else 1.1), xm.basis.get_euler().y)
					w.cam.yaw = xm.basis.get_euler().y + 0.25
					w.cam.pitch = -0.1
					w.cam.snap()
					break
		"agachado":      # agachado <segundos>: camina asi hacia adelante
			w.walker.crouched = true
			w.walker.move = Vector2(0, float(p[1]))
		"clase":      # clase aula | clase patio
			Life.s.look.age = 16
			Life.look_changed.emit()
			Life.campus.enroll()
			var v: Dictionary = CityPlan.venues.school_0
			if p[1] == "patio":
				w.walker.place(v.out + Vector3(0, 0.3, 6), PI)
			else:
				w.walker.place(v.front - Vector3(0, -0.2, 3.0), 0.0)
				for _j in 400:
					await get_tree().process_frame
					if w.insides.at == "school_0" and w.insides.current() and w.insides.current().is_live(): break
			w.sectors.build_now(w.walker.global_position)
		"alumno":      # mirar a un alumno: alumno <n> [distancia]
			await get_tree().create_timer(1.0).timeout
			var kk: CampusWorld.Kid = w.campus.kids[int(p[1]) % w.campus.kids.size()]
			var hp := kk.h.global_position
			var fd := -kk.h.global_basis.z
			w.walker.place(hp + fd * (float(p[2]) if p.size() > 2 else 2.0) + Vector3(0, 0.2, 0), atan2(fd.x, fd.z))
			w.cam.yaw = atan2(fd.x, fd.z)
			w.cam.pitch = -0.2
			print("#alumno ", kk.h.current, " ", hp)
		"tecnica":
			w.cam.current = true
			w.powers.ult = 100.0
			w.powers.last()
		"gente":      # tres peatones delante
			for i in 3:
				var kk := w.crowd.folk[i]
				if not kk.used: w.crowd._place(kk, w.focus(), false)
				kk.state = "phone"
				kk.t = 60.0
				kk.pos = w.focus() + Basis(Vector3.UP, w.cam.yaw) * Vector3((i - 1) * 1.6, 0, -4.0 - i)
		"estrellas":
			w.heat.points = Heat.STEP[int(p[1])]
			w.heat._raise(0.01, "Prueba")
		"fps": SaveSystem.set_setting("show_fps", true)
		"quality":
			SaveSystem.set_setting("quality", int(p[1]))
			await get_tree().create_timer(0.2).timeout
		"prims": await _prims()
		"jobuse": w.jobs.use({})
		"cash": Life.bank.earn(float(p[1]), "prueba")
		"cam": w.car_cam.set_mode(int(p[1]))
		"decor": w.ui.decorate()
		"photo": w.ui.photo_mode()
		"game": w.ui.game(p[1], {"title": "Prueba", "rounds": 5}, func(_s: float) -> void: pass)
		"lamps": print("LUCES ", w.insides.current().lit, " ", w.insides.current().lights.map(func(l: OmniLight3D) -> Array: return [l.visible, l.light_energy, l.global_position, l.light_cull_mask]), " yo ", w.walker.global_position)
		"at": w.walker.place(w.insides.current().world(float(p[1]), 0.1, float(p[2])), deg_to_rad(float(p[3])))
		"ep":      # ep a01 paso r1,r2,...: juega la escena de ese paso y saca una captura en esos renglones (0 = el primero); * = todos
			var c := Life.story.find(p[1])
			for q: Dictionary in Life.story.chapters():
				if q.id == c.id: break
				if not Life.story.done(q.id): Life.story.rec().done.append(q.id)
			var i := int(p[2]) - 1
			var g := LifeStory.place(c.steps[i].get("at", c.at))
			w.teleport(w.story._floor(g) + w.story._abierto(c.steps[i].at) * 2.0 + Vector3.UP * 0.2, 0.0)
			for f in 400:
				await get_tree().process_frame
				if w.zone_of(g) == "" or w.ward_ready(w.zone_of(g)): break
			await get_tree().create_timer(1.5).timeout
			if not w.story.on or w.story.ch.id != c.id: w.story.start(c, 0)
			w.story._drop()
			w.story._enter(i)
			for f in 200:
				await get_tree().process_frame
				if w.story._cast.has(w.story.step.get("who", "")): break
			if w.story.step.t == "foto": w.story._foto()
			else: w.story._go()
			var e := w.story.esc
			var quiero := Array(p[3].split(",")) if p.size() > 3 else ["*"]
			var antes := -2
			for f in 4000:
				await get_tree().process_frame
				if not w.story.on or w.story.st != i or f > 60 and not e.on: break
				if e.i == antes or e._ocupada or not e.on: continue
				antes = e.i
				if "*" in quiero or str(e.i) in quiero:
					await get_tree().create_timer(0.9).timeout
					w.story.panel.full()
					await step("shot %s_%d_%02d" % [p[1], i + 1, e.i])
				if not e.ops.is_empty(): w.story.pick(0)
				else:
					w.story.panel.full()
					w.story.tap()
		"cine":    # cine a05 7 ¡Ja!,¡HOLA [opcion]: solo esos renglones de la escena, con voz (con --write-movie); los demas pasan rapido y sin dibujar
			var c := Life.story.find(p[1])
			for q: Dictionary in Life.story.chapters():
				if q.id == c.id: break
				if not Life.story.done(q.id): Life.story.rec().done.append(q.id)
			var i := int(p[2]) - 1
			var g := LifeStory.place(c.steps[i].get("at", c.at))
			w.get_viewport().disable_3d = true
			w.teleport(w.story._floor(g) + w.story._abierto(c.steps[i].at) * 2.0 + Vector3.UP * 0.2, 0.0)
			for f in 400:
				await get_tree().process_frame
				if w.zone_of(g) == "" or w.ward_ready(w.zone_of(g)): break
			await get_tree().create_timer(1.5).timeout
			if not w.story.on or w.story.ch.id != c.id: w.story.start(c, 0)
			w.story._drop()
			w.story._enter(i)
			for f in 200:
				await get_tree().process_frame
				if w.story._cast.has(w.story.step.get("who", "")): break
			w.story.clima("no")
			w.story._go()
			var e := w.story.esc
			var antes := -2
			var ya := false
			var vistos := 0
			var bench_n := 0
			var quiero := Array(p[3].split(","))
			AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
			for f in 9000:
				await get_tree().process_frame
				if not w.story.on or w.story.st != i or f > 60 and not e.on or vistos >= quiero.size() and not ya: break
				if e.i != antes:
					var dice: String = str(e.ops) if e.i < 0 else w.story.panel.said()
					var si := quiero.any(func(x: String) -> bool: return dice.replace(" ", "_").begins_with(x))
					if ya and not si: vistos += 1
					ya = si
				w.get_viewport().disable_3d = not ya
				w.story.panel.auto = ya
				w.get_viewport().scaling_3d_scale = 0.7
				w.get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_2X
				if ya and OS.has_environment("TRAILER"):      # cuadros sueltos, sin textos ni franjas y con todo el detalle
					w.get_viewport().scaling_3d_scale = 1.0
					w.get_viewport().msaa_3d = Viewport.MSAA_4X
					w.get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_8X
					for y: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false): y.visible = false
					if TRAILER != "prueba" or f % 8 == 0: await _cuadro("%s_%s_%02d" % [p[1], p[2], maxi(e.i, 0)])
				elif ya:      # las tomas son de cerca: con la sombra de al lado alcanza
					for l: DirectionalLight3D in w.find_children("*", "DirectionalLight3D", true, false):
						l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
						l.directional_shadow_max_distance = 22.0
				for b: Control in [w.story.panel._skip, w.story.panel._auto, w.story.panel._more]: b.modulate.a = 0.0
				bench_n += int(ya)
				if ya and OS.has_environment("BENCH") and bench_n > 5:
					await _bench()
					break
				if e.i == antes or e._ocupada or not e.on: continue
				if p[3] == "fotos":      # una foto de cada renglon, con el mundo apagado entre una y otra
					antes = e.i
					w.get_viewport().disable_3d = true
					await get_tree().create_timer(1.3).timeout
					w.story.panel.full()
					w.get_viewport().disable_3d = false
					w.get_viewport().scaling_3d_scale = 0.6
					for z in 2: await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%02d.jpg" % [out, p[1], p[2], antes], 0.85)
					w.get_viewport().disable_3d = true
					if not e.ops.is_empty(): w.story.pick(int(p[4]) if p.size() > 4 else 0)
					elif e.i == antes: w.story.tap()
					continue
				antes = e.i
				print("#CINE %d renglon %d %s %s" % [Engine.get_frames_drawn(), e.i, ya, w.story.panel.said().left(40)])
				if not e.ops.is_empty(): w.story.pick(int(p[4]) if p.size() > 4 else 0)
				elif not ya:
					w.story.panel.full()
					w.story.tap()
			print("#CINE %d fin" % Engine.get_frames_drawn())
		"toma":      # toma <nombre> <segs> <lugar|-> x z alto hx hz halto campo | lo mismo al terminar : camara que viaja, en metros del lugar y sobre el piso
			await _viaje(p)
		"tomacam":      # tomacam <nombre> <segs>: filma con la camara del juego
			if not w.powers.cut.on: w.cam.current = true      # la toma anterior deja su propia camara puesta
			w.powers.cut._ui.visible = false
			_limpio()
			for i in int(float(p[2]) * 24.0):
				w.get_viewport().disable_3d = TRAILER == "prueba" and i % 12 != 0      # en la prueba solo se dibuja lo que se guarda
				await get_tree().process_frame
				w.ui.visible = false
				if TRAILER != "prueba" or i % 12 == 0: await _cuadro(p[1])
			w.get_viewport().disable_3d = true
		"elem": Arsenal.data().el = p[1]
		"ruta":      # ruta <modelo> <tramo>:<frac> <m/s>  |  ruta <modelo> r:x,y,z:x,y,z... <m/s>: el auto del jugador ya andando por ese camino
			await _en_ruta(p)
		"pinta":      # pinta r g b
			w.fleet.driving.visual.apply_custom({"paint": Color(float(p[1]), float(p[2]), float(p[3])).to_html(false), "metallic": float(p[4]), "gloss": 0.9})
		"tomaauto":      # tomaauto <nombre> <segs> <derecha> <arriba> <atras> [campo] [mira_adelante]: pegada al auto del jugador
			await _tras_auto(p)
		"print":
			var e := Expression.new()
			e.parse(s.substr(6), ["w", "Life", "CityPlan"])
			print("#", s.substr(6), " = ", e.execute([w, Life, CityPlan], self))


## Cuanto tarda cada cuadro en esta computadora segun lo que se apague.
func _bench() -> void:
	var v := get_tree().root
	var mide := func(n: String) -> void:
		for i in 2: await get_tree().process_frame
		var t := Time.get_ticks_msec()
		for i in 4: await get_tree().process_frame
		print("#CINE cuadro %d ms  %s" % [(Time.get_ticks_msec() - t) / 4, n])
	v.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	v.scaling_3d_scale = 0.55
	var base := await _cuesta()
	print("#CINE base ", base)
	var cola: Array = w.get_children().filter(func(n: Node) -> bool: return n is Node3D and n.visible)
	while not cola.is_empty():
		var n: Node3D = cola.pop_front()
		if not is_instance_valid(n) or n is Camera3D: continue
		n.visible = false
		var q := await _cuesta()
		n.visible = true
		if base[0] - q[0] > 250 or base[1] - q[1] > 60:
			print("#CINE %s: %d ms, vis %dk, sombra %dk" % [w.get_path_to(n), base[0] - q[0], base[1] - q[1], base[2] - q[2]])
			if base[1] - q[1] > 150: cola.append_array(n.get_children().filter(func(m: Node) -> bool: return m is Node3D and m.visible))


func _cuesta() -> Array:
	await RenderingServer.frame_post_draw
	var t := Time.get_ticks_msec()
	await RenderingServer.frame_post_draw
	var v := get_tree().root
	return [Time.get_ticks_msec() - t, v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000]


## Cuanto dibuja cada parte del mundo: apaga de a una y mira la diferencia.
func _info() -> Array:
	for i in 2: await RenderingServer.frame_post_draw
	var v := w.get_viewport()
	var o := []
	for t in 2:
		o.append(v.get_render_info(t, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		o.append(v.get_render_info(t, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	return o


func _prims() -> void:
	w.get_viewport().disable_3d = false
	w.process_mode = Node.PROCESS_MODE_DISABLED
	var base := await _info()
	printerr("PRIMS total vis %dk/%d  sombra %dk/%d" % [base[0] / 1000, base[1], base[2] / 1000, base[3]])
	var parts := {"ciudad": w.city, "moblaje": w.sectors.field, "sectores": w.sectors, "afueras": w.outskirts, "interiores": w.insides, "transito": w.traffic, "gente": w.crowd, "autos": w.fleet, "jugador": w.walker, "show": w.show, "cielo": w.sky}
	for n: Node in w.sectors.field.get_children():
		parts["  " + n.name] = n
	for k: String in parts:
		var n: Node = parts[k]
		if not n is Node3D or not n.visible: continue
		n.visible = false
		var q := await _info()
		n.visible = true
		if base[0] - q[0] > 1500 or base[2] - q[2] > 1500 or base[1] - q[1] > 6:
			printerr("  %-18s vis %5.1fk/%3d  sombra %5.1fk/%3d" % [k, (base[0] - q[0]) / 1000.0, base[1] - q[1], (base[2] - q[2]) / 1000.0, base[3] - q[3]])
	w.process_mode = Node.PROCESS_MODE_INHERIT
	w.get_viewport().disable_3d = true


# ---------------------------------------------------------------- trailer
var TRAILER := OS.get_environment("TRAILER")      ## "1" filma todo; "prueba" solo unos cuadros
var _cuad := {}


func _limpio() -> void:
	var v := w.get_viewport()
	v.disable_3d = false
	v.scaling_3d_scale = 1.0
	v.msaa_3d = Viewport.MSAA_4X
	v.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
	w.ui.visible = false


func _cuadro(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("%s/%s" % [out, nombre])
	get_viewport().get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [out, nombre, _cuad.get(nombre, 0)], 0.97)
	_cuad[nombre] = _cuad.get(nombre, 0) + 1


func _ojo() -> Camera3D:
	var e := get_node_or_null("Ojo") as Camera3D
	if e == null:
		e = Camera3D.new()
		e.name = "Ojo"
		e.far = w.cam.far
		add_child(e)
	e.current = true
	w.post.camera = e
	return e


func _viaje(p: PackedStringArray) -> void:
	var de := p.slice(4, 11)
	var ha := p.slice(12, 19) if p.size() > 18 else de
	var wd: Ward = null
	var si: Dictionary = {}      # s:<sitio>: metros hacia adentro, metros a la derecha, alto sobre el terreno
	if p[3].begins_with("s:"):
		for q: Dictionary in Pais.sitios:
			if q.id == p[3].substr(2): si = q
	elif p[3] != "-":
		ShibuyaPlan.ensure()
		wd = ShibuyaPlan.wards[p[3]]
	var pt := func(q: PackedStringArray, k: int) -> Vector3:
		if wd: return wd.at(float(q[k]), float(q[k + 1]), float(q[k + 2]))
		if not si.is_empty():
			var x: float = si.o[0] + si.f[0] * float(q[k]) - si.f[1] * float(q[k + 1])
			var z: float = si.o[2] + si.f[1] * float(q[k]) + si.f[0] * float(q[k + 1])
			return Vector3(x, Pais.suelo(x, z) + float(q[k + 2]), z)
		return Vector3(float(q[k]), float(q[k + 2]), float(q[k + 1]))
	var a: Vector3 = pt.call(de, 0)
	var b: Vector3 = pt.call(ha, 0)
	var ma: Vector3 = pt.call(de, 3)
	var mb: Vector3 = pt.call(ha, 3)
	if w.walker.global_position.distance_to(a) > 45.0:
		w.teleport(Vector3(a.x, (wd.height(a.x, a.z) if wd else Pais.suelo(a.x, a.z) if not si.is_empty() else 0.0) + 0.3, a.z), 0.0)
		for i in 160: await get_tree().process_frame
	w.walker.human.visible = false
	_limpio()
	var e := _ojo()
	var n := int(float(p[2]) * 24.0)
	e.fov = float(de[6])
	e.look_at_from_position(a, ma)
	w.get_viewport().disable_3d = false
	for i in 2: await RenderingServer.frame_post_draw      # que el primer cuadro no arrastre la toma anterior
	for i in n:
		var u := float(i) / maxf(n - 1, 1)
		u = lerpf(u, smoothstep(0.0, 1.0, u), 0.35)
		e.fov = lerpf(float(de[6]), float(ha[6]), u)
		e.look_at_from_position(a.lerp(b, u), ma.lerp(mb, u))
		w.get_viewport().disable_3d = TRAILER == "prueba" and not i in [0, n / 2, n - 1]
		await get_tree().process_frame
		if TRAILER == "prueba" and not i in [0, n / 2, n - 1]: continue
		await _cuadro(p[1])
	w.get_viewport().disable_3d = true


var _via: Curve3D
var _s := 40.0
var _alto := 0.0
var _gira := 0.0


## tomaauto: el auto va por el centro exacto de su carril (sin fisica) y la camara lo acompaña; el primer dibujo no se guarda
func _tras_auto(p: PackedStringArray) -> void:
	_limpio()
	w.ui.input.enabled = false
	var e := _ojo()
	var c := w.fleet.driving as Vehicle
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	if _via == null:
		var off := 0.0
		for q in c.wheels: off += q.offset / 4.0
		_alto = off
		_via = Curve3D.new()
		_via.bake_interval = 0.5
		var ps: Array[Vector3] = []
		for i in mini(_camino.size() - 1, 60):
			ps.append(_camino[i] + (_camino[i + 1] - _camino[maxi(i - 1, 0)]).normalized().cross(Vector3.UP).normalized() * -2.6)
		for i in ps.size():
			var t := (ps[mini(i + 1, ps.size() - 1)] - ps[maxi(i - 1, 0)]) / 6.0
			_via.add_point(ps[i], -t, t)
		for m: MeshInstance3D in c.visual.get_node("Body").find_children("*", "MeshInstance3D", true, false):      # la sombra la hace la malla liviana: un poco mas abajo no mancha la chapa
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: m.position.y -= 0.05
		c.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		c.freeze = true
		c.set_physics_process(false)
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var y := func(q: Vector3) -> float:
		var r := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 2.5, q + Vector3.DOWN * 4.0, 1)
		var h := c.get_world_3d().direct_space_state.intersect_ray(r)
		return h.position.y if h else q.y
	var pre := 10
	var n := pre + int(float(p[2]) * 24.0)
	var av := Vector3.ZERO
	var yy := NAN
	var pit := 0.0
	var osc := w.get_viewport()
	for i in n:
		_sin_transito()
		w.sky.sun.directional_shadow_max_distance = 26.0
		w.sky.sun.shadow_bias = 0.15
		_s += _veloc / 24.0
		var q := _via.sample_baked(_s, true)
		var f := (_via.sample_baked(_s + 3.0, true) - _via.sample_baked(_s - 3.0, true)).slide(Vector3.UP).normalized()
		var bat := c.config.wheelbase() * 0.5
		var ya: float = y.call(q + f * bat)
		var yb: float = y.call(q - f * bat)
		yy = (ya + yb) * 0.5 if is_nan(yy) else lerpf(yy, (ya + yb) * 0.5, 0.35)
		pit = lerpf(pit, atan2(ya - yb, bat * 2.0), 0.3 if i > 0 else 1.0)
		var r := f.cross(Vector3.UP).normalized()
		var b := Basis(r, Vector3.UP, -f) * Basis(Vector3.RIGHT, pit)
		c.global_transform = Transform3D(b, Vector3(q.x, yy, q.z))
		c.linear_velocity = f * _veloc
		_gira += 0.42      # lo que avanza la llanta por cuadro: menos de medio rayo, asi se ve rodar hacia adelante
		for k in 4: c.visual.pose_wheel(k, _alto, 0.0, _gira)
		av = f if i == 0 else av.lerp(f, 0.12).normalized()
		var d := av.cross(Vector3.UP).normalized()
		var at := Vector3(q.x, yy, q.z)
		var u := float(i - pre) / maxf(n - pre, 1)      # un acercamiento muy suave
		e.fov = float(p[6]) if p.size() > 6 else 60.0
		e.look_at_from_position(at + (d * float(p[3]) - av * float(p[5])) * (1.06 - 0.08 * u) + Vector3.UP * float(p[4]), at + Vector3.UP * 0.62 + av * (float(p[7]) if p.size() > 7 else 2.0))
		osc.disable_3d = i < pre - 2 or TRAILER == "prueba" and (i - pre) % 10 > 0 and (i - pre) % 10 < 8
		await get_tree().process_frame
		if i < pre or TRAILER == "prueba" and (i - pre) % 10 != 0: continue
		await _cuadro(p[1])
	osc.disable_3d = true


## sin autos ajenos en la toma (se apagan en cada cuadro: las zonas los vuelven a prender solas)
func _sin_transito() -> void:
	for n: Node in w.find_children("*", "Node3D", true, false):
		if not (n is Traffic or n is ShibTraffic or n is ViaTraffic): continue
		if "list" in n: n.list.clear()
		if "enabled" in n: n.enabled = false
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED


var _camino: Array[Vector3] = []
var _veloc := 20.0


func _en_ruta(p: PackedStringArray) -> void:
	_camino.clear()
	_via = null
	_s = 40.0
	var q := p[2].split(":")
	if q[0] == "r":
		for k in range(1, q.size()):
			var n := q[k].split(",")
			_camino.append(Vector3(float(n[0]), float(n[1]), float(n[2])))
	elif q[0] == "g":      # por las calles, como el GPS: g:x,z:x,z
		var a := q[1].split(",")
		var b := q[2].split(",")
		var za := Vector3(float(a[0]), 0, float(a[1]))
		w.teleport(za + Vector3.UP * 0.4, 0.0)
		for i in 200: await get_tree().process_frame
		var ps: PackedVector3Array = w.graph_of(w.zone_of(za)).route(za, Vector3(float(b[0]), 0, float(b[1])))
		for i in ps.size() - 1:
			for k in ceili(ps[i].distance_to(ps[i + 1]) / 6.0): _camino.append(ps[i].move_toward(ps[i + 1], k * 6.0))
		while _camino.size() > 8 and _camino[0].distance_to(za) > 12.0 and _camino[1].distance_to(za) < _camino[0].distance_to(za): _camino.pop_front()
		print("#ruta puntos ", _camino.size(), " ", _camino.slice(0, 3))
	else:
		var tr: Dictionary = Pais.tramos[int(q[0])]
		for i in range(int(lerpf(tr.i0 + 2, tr.i1 - 12, float(q[1]))), int(tr.i1) + 1): _camino.append(Pais.pts[i])
	_veloc = float(p[3])
	w.teleport(_camino[0] + Vector3.UP * 0.4, 0.0)
	for i in 160: await get_tree().process_frame
	if w.fleet.driving == null: await step("car " + p[1])
	var v: Vehicle = w.fleet.driving
	var f := (_camino[1] - _camino[0]).normalized()
	var r := f.cross(Vector3.UP).normalized()
	var o := _camino[0] + (r * -2.6 if q[0] != "r" else Vector3.ZERO)
	v.global_transform = Transform3D(Basis(r, r.cross(f), -f), o + Vector3.UP * 0.25)
	v.linear_velocity = f * _veloc
	v.angular_velocity = Vector3.ZERO
	v._prev_velocity = v.linear_velocity
	v.drive_train.gear = 4
	v.reset_physics_interpolation()
	w.ui.input.enabled = false
	for i in 30:
		_sigue(v)
		await get_tree().process_frame
	print("#ruta ", v.global_position, " a ", snappedf(v.linear_velocity.length(), 0.1), " m/s")


## Lleva el auto por el camino: apunta a un punto unos metros adelante, por su carril.
func _sigue(v: Vehicle) -> void:
	if _camino.is_empty(): return
	var b := 0
	for i in _camino.size():
		if _camino[i].distance_squared_to(v.global_position) < _camino[b].distance_squared_to(v.global_position): b = i
	var j := b
	while j < _camino.size() - 1 and _camino[j].distance_to(v.global_position) < 16.0: j += 1
	var t := _camino[j]
	if j > 0: t += (_camino[j] - _camino[j - 1]).normalized().cross(Vector3.UP).normalized() * (-2.6 if _camino.size() > 6 else 0.0)
	var l := v.global_basis.inverse() * (t - v.global_position)
	v.steer = clampf(atan2(l.x, -l.z) * 2.2, -1.0, 1.0)
	v.throttle = 0.85 if v.linear_velocity.length() < _veloc else 0.15
	v.brake = 0.0

extends Node3D
## Vida de la ciudad: ventanas que se apagan, tablero de vuelos, gente de la terminal, luces de los edificios altos y sonido de los cruces.
var bien := 0
var mal := 0
func ver(q: String, si: bool, n: Variant = "") -> void:
	if si: bien += 1
	else: mal += 1
	print("  ok     " if si else "  FALLA  ", q, "  ", n)


func _ready() -> void:
	Life.new_game(3, {"name": "Prueba", "surname": "Uno", "look": Look.default_look()}, "libre")
	Life.running = false
	Pais.ensure()
	# ventanas
	var a := WorldSky.vela(20.0)
	var b := WorldSky.vela(23.5)
	var c := WorldSky.vela(3.0)
	ver("a las 20 las casas estan prendidas y las oficinas empiezan a vaciarse", a.x == 1.0 and a.y < 1.0 and a.y > 0.8, a)
	ver("a la madrugada quedan pocas", c.x < 0.15 and c.x > 0.02 and c.y < 0.2, c)
	ver("se apagan de a poco", b.x < a.x and b.x > c.x and b.y < a.y, b)
	var salto := 0.0
	for i in 288: salto = maxf(salto, WorldSky.vela(i / 12.0).distance_to(WorldSky.vela((i + 1) / 12.0 if i < 287 else 0.0)))
	ver("sin saltos en todo el dia, tampoco a medianoche", salto < 0.08, salto)
	# tablero
	var s := Aeropuerto.de("haneda")
	Life.s.minutes = 1440.0 * 40 + 600.0
	var l := Aeropuerto.proximos("haneda", Life.s.minutes)
	ver("el tablero trae seis vuelos, por hora y sin pasados", l.size() == 6 and range(5).all(func(i: int) -> bool: return l[i][0] <= l[i + 1][0]) and l[0][0] >= Life.s.minutes, l.map(func(v: Array) -> String: return "%s %s %s" % [Life.time_text(v[0]), v[1], v[2]]))
	ver("los que se venden en el mostrador estan en el tablero", AirRide.salidas("haneda", l[3][1], Life.s.minutes).has(l[3][0]) or l[3][0] - Life.s.minutes < AirRide.CIERRA)
	ver("ninguno va al mismo aeropuerto", l.all(func(v: Array) -> bool: return v[1] != "haneda"))
	var tf := -1.0
	for k in 20:
		if tf < 0.0: tf = Life._tifon_de(k)
	var t := Aeropuerto.proximos("haneda", tf + 240.0)
	ver("con tifon salen cancelados", t.any(func(v: Array) -> bool: return String(v[2]).contains("Cancelado")), t.map(func(v: Array) -> String: return v[2]))
	var tienda := {"id": "x1", "type": "clothes"}; var kiosco := {"id": "x2", "type": "convenience"}
	var abre := func(horas: float) -> Array:
		Life.s.minutes = tf + horas * 60.0
		var h: Array = CityPlan.hours(tienda)
		return [CityPlan.open_now(tienda, h[0] + 1.0), CityPlan.open_now(kiosco, 3.0)]
	ver("con el tifon cierran los negocios y quedan los de 24 horas", abre.call(-3.0) == [true, true] and abre.call(3.0) == [false, true] and abre.call(5.5) == [false, true] and abre.call(14.0) == [true, true], [abre.call(-3.0), abre.call(3.0), abre.call(14.0)])
	Life.historia = true
	ver("un episodio en marcha los encuentra abiertos", abre.call(3.0) == [true, true])
	Life.historia = false
	# la terminal armada
	var o := Aeropuerto.new()
	o.sitio = s
	add_child(o)
	o.armar()
	for i in 4: await get_tree().physics_frame
	ver("el tablero se lee de los dos lados", o._tablero.size() == 2 * (Aeropuerto.FILAS_TABLERO + 1) and (o._tablero[1][0] as Label3D).text.contains(":") and (o._tablero[8][0] as Label3D).text == (o._tablero[1][0] as Label3D).text)
	var choca := []
	var es := get_world_3d().direct_space_state
	var inv := Aeropuerto.marco(s).affine_inverse()
	for senda: PackedVector3Array in o.sendas:
		for i in senda.size() - 1:
			var q := PhysicsRayQueryParameters3D.create(senda[i] + Vector3.UP * 0.9, senda[i + 1] + Vector3.UP * 0.9)
			if senda[i].distance_to(senda[i + 1]) > 0.1 and not es.intersect_ray(q).is_empty(): choca.append(inv * senda[i])
	ver("ningun camino de la gente atraviesa algo", choca.is_empty(), choca.slice(0, 5))
	var g := PaisSitios.Senda.de(o)
	var visto := {0: true}
	var cola := [0]
	while not cola.is_empty():
		var w: PackedInt32Array = g.ways[cola.pop_back()]
		for i in range(0, w.size(), 2):
			if not visto.has(w[i]):
				visto[w[i]] = true
				cola.append(w[i])
	ver("los caminos estan unidos", visto.size() == g.pts.size(), "%d de %d" % [visto.size(), g.pts.size()])
	var f := ShibFolk.new()
	add_child(f)
	f.setup(g)
	o.pasajeros(f)
	f.prime(Aeropuerto.marco(s) * Vector3(0, 0, -60), 1.0)
	var reloj := 4.0
	var adentro := 0
	var corren := 0
	for i in 300:
		reloj += 0.1
		f.tick(0.1, reloj, Aeropuerto.marco(s) * Vector3(0, 0, -60), 1.0)
	for x in f.folk:
		if f._dentro(x):
			adentro += 1
			corren += int(x.walking and x.clip in [4, 6, 10])
	ver("hay gente adentro y nadie corre ni abre el paraguas bajo techo", adentro > 8 and corren == 0, "%d adentro de %d, %d mal" % [adentro, f.folk.size(), corren])
	ver("muchos llevan valija", f._val.multimesh.visible_instance_count > 5, f._val.multimesh.visible_instance_count)
	# luces de los edificios altos y cruces
	var con := ["shibuya", "akihabara", "osaka", "nagoya", "sapporo", "yokohama"].filter(func(id: String) -> bool: return Balizas.de(id).size() > 10)
	ver("las ciudades grandes tienen luces de altura y los pueblos no", con.size() == 6 and Balizas.de("shirakawa").is_empty() and Balizas.nodo(Balizas.de("shirakawa")) == null)
	ver("todas arriba de 60 m", Balizas.de("shibuya").all(func(p: Vector3) -> bool: return p.y > 45.0))
	ver("cada direccion tiene su voz", CruceSonoro.voz(Vector2.ZERO, Vector2(12, 2)) == "cruce_kakko" and CruceSonoro.voz(Vector2.ZERO, Vector2(3, -14)) == "cruce_piyo")
	CityPlan.ensure()
	ShibuyaPlan.use("shibuya")
	var p := CruceSonoro.new()
	p.graph = ShibGraph.of(ShibuyaPlan.cur)
	add_child(p)
	var en := ShibuyaPlan.at(-25.0, -3.0, 1.6)
	var verde := 0
	var rojo := 0
	for i in 1200:
		var antes := p._lado
		p.tick(0.1, i * 0.1, en, 12.0)
		if p._lado != antes:
			if p.graph.walk_left(int(p.graph.ward.data.cross[p._c][5]), i * 0.1) > 0.0: verde += 1
			else: rojo += 1
	ver("suena solo con el hombrecito en verde", verde > 5 and rojo == 0, "%d y %d" % [verde, rojo])
	ver("de noche calla", not CruceSonoro.suena(23.0) and CruceSonoro.suena(12.0) and AudioManager.sound("cruce_kakko") != null and AudioManager.sound("cruce_piyo") != null)
	# un lugar con flores que se suelta mientras otro hilo las calcula: se espera y despues se suelta
	if Barre._yo == null: add_child(Barre.new())
	var flor := PaisSitio.new()
	add_child(flor)
	flor._hilos.append(WorkerThreadPool.add_task(func() -> void: OS.delay_msec(150)))
	Barre.saca(flor)
	for i in 3: await get_tree().process_frame
	var seguia: bool = is_instance_valid(flor) and flor.ocupado()
	var tope := Time.get_ticks_msec() + 3000
	while is_instance_valid(flor) and Time.get_ticks_msec() < tope: await get_tree().process_frame
	ver("un lugar no se suelta mientras otro hilo trabaja en el", seguia and not is_instance_valid(flor))
	print("RESULTADO ciudad: %d bien, %d mal" % [bien, mal])
	get_tree().quit(int(mal > 0))

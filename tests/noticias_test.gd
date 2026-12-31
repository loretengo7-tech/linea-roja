extends Node
## Las noticias salen de hechos de la partida: aparecen cuando pasan, dejan de anunciarse cuando terminan y no inventan nada.
var _bien := 0; var _mal := 0
func _ok(si: bool, que: String, dato: Variant = "") -> void:
	if si: _bien += 1
	else: _mal += 1
	print("  ok    " if si else "  FALLA ", que, "  ", dato)
func _hay(v: String) -> Array: return Cronica.hechos().filter(func(h: Array) -> bool: return h[0] == v)

func _nombra(t: String, n: String) -> bool: return t.contains(n) or t.contains("otros")

func _ready() -> void:
	CityPlan.ensure()
	SaveSystem.data.settings.tifones = 2
	Life.new_game(3, {"name": "Prueba", "surname": "Uno", "look": Look.default_look()}, "libre")
	Life.running = false
	Life.s.seed = 7
	var tf := -1.0
	for k in 20:
		if tf < 0.0: tf = Life._tifon_de(k)
	Life.s.minutes = tf - 600.0
	_ok(_hay("TRENES").is_empty() and _hay("AEROPUERTOS").is_empty() and _hay("COMERCIOS").is_empty(), "antes del tifon no anuncia demoras ni cierres")
	Life.s.minutes = tf + 240.0
	_ok(_hay("TRENES").size() == 1 and _hay("AEROPUERTOS").size() == 1 and _hay("COMERCIOS").size() == 1, "con el tifon encima si", Cronica.hechos().map(func(h: Array) -> String: return h[1]))
	Life.s.minutes = tf + 1200.0
	_ok(_hay("TRENES").is_empty() and _hay("COMERCIOS").is_empty(), "cuando pasa, deja de anunciarlos")
	var z := ""; var m := 0.0
	for k in 4000:
		for w: String in ["shibuya", "kioto", "osaka"]:
			if z == "" and Life.corte(w, k * 45.0).x > 0.3: z = w; m = k * 45.0
	Life.s.minutes = m
	var n: String = ShibuyaPlan.infos[z].name if z != "" else ""
	_ok(z != "" and _hay("APAGÓN").any(func(h: Array) -> bool: return _nombra(h[1], n) and h[2]), "un apagon se anuncia con su barrio", _hay("APAGÓN"))
	while Life.corte(z).x > 0.0: Life.s.minutes += 10.0
	_ok(not _hay("APAGÓN").any(func(h: Array) -> bool: return _nombra(h[1], n)) and _hay("VOLVIÓ LA LUZ").any(func(h: Array) -> bool: return _nombra(h[1], n)), "y cuando vuelve la luz ya no figura como activo", _hay("VOLVIÓ LA LUZ"))
	Life.red.rec().h = int(m / 60.0) - 2
	Life.s.minutes = m + 60.0
	Life.red.al_dia()
	_ok(Life.red.rec().posts.any(func(p: Dictionary) -> bool: return p.de == "akai" and String(p.t).begins_with("Sin luz en")), "Akai Noticias tambien lo publica")
	Cronica.anota("CARRERAS", "Prueba ganó algo", "c1")
	Cronica.anota("CARRERAS", "Prueba ganó algo otra vez", "c1")
	_ok(_hay("CARRERAS").size() == 1, "un resultado nuevo reemplaza al anterior", _hay("CARRERAS"))
	Life.s.minutes += Cronica.DURA + 1.0
	_ok(_hay("CARRERAS").is_empty(), "y a los dos dias ya no es noticia")
	var t := Time.get_ticks_usec()
	for i in 20: NewsScreen.headlines()
	var us := (Time.get_ticks_usec() - t) / 20
	_ok(us < 12000, "armar los titulares cuesta poco", "%.1f ms" % (us / 1000.0))
	# el frente cruza el pais: lo que pasa en Osaka llega a Tokio horas despues, y el aviso acierta tambien lejos
	var ad := Frentes.de("osaka")
	var igual := true
	for k in 60:
		var mm := 9000.0 + k * 170.0
		if "storm" in Life.events.today(int(mm / 1440.0)) or "storm" in Life.events.today(int((mm + ad) / 1440.0)) or Life._en_tifon(mm) >= 0.0 or Life._en_tifon(mm + ad) >= 0.0: continue
		igual = igual and Life.tiempo_en(mm, ad) == Life.tiempo_en(mm + ad, 0.0)
	_ok(igual and ad > 120.0, "el tiempo de Osaka llega a Tokio %d min despues" % int(ad))
	_ok(Frentes.de("fukuoka") > ad and Frentes.de("sapporo") < -60.0 and Frentes.de("shibuya") == 0.0, "Fukuoka antes que Osaka, Sapporo despues que Tokio")
	var clima0: Variant = Life.s.weather
	var hora0: float = Life.s.minutes
	Life.s.weather = ""
	var mal := 0
	var n_ll := 0
	for id: String in ["osaka", "sapporo", "tokio"]:
		Life.adelanto = Frentes.de(id)
		for d in range(2, 26):
			Life.s.minutes = d * 1440.0 + 613.0
			var r := Life.proxima_lluvia()
			if r.is_empty() or r.a - r.de > 2000.0: continue
			n_ll += 1
			for q: Array in [[r.de + 1.0, true], [r.a + 1.0, false]]:
				Life.s.minutes = q[0]
				if (Life.weather() in ["drizzle", "rain", "storm"]) != q[1]: mal += 1
	Life.adelanto = 0.0
	Life.s.weather = clima0
	Life.s.minutes = hora0
	_ok(mal == 0 and n_ll > 20, "el aviso de lluvia acierta en cada ciudad (%d avisos, %d mal)" % [n_ll, mal])
	var dop := Doppler.new()
	var tonos := []
	for k in 240:      # un tren a 25 m/s que pasa a 6 m
		var tn := dop.tono(Vector2(-50.0 + k * 25.0 / 60.0, 6.0).length(), 1.0 / 60.0)
		if k in [60, 200]: tonos.append(tn)
	_ok(tonos[0] > 1.06 and tonos[1] < 0.95 and dop.tono(300.0, 1.0 / 60.0) > 0.85, "el tren suena agudo al venir y grave al irse", tonos)
	print("RESULTADO noticias: %d bien, %d mal" % [_bien, _mal])
	get_tree().quit(_mal)

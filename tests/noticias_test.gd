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
	print("RESULTADO noticias: %d bien, %d mal" % [_bien, _mal])
	get_tree().quit(_mal)

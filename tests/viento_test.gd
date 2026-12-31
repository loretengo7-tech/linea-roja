extends Node3D
## Viento compartido y cortes de luz, sin mundo.
var bien := 0
var mal := 0
func ver(q: String, ok: bool, d: Variant = "") -> void:
	if ok: bien += 1
	else: mal += 1
	print("%s %s %s" % ["ok  " if ok else "FALLA", q, d])


func _ready() -> void:
	# la rafaga viaja: lo que hoy pasa por un lugar, un rato despues pasa mas adelante
	Viento.corrio = Vector2(100, 40)
	var a := Viento.rafaga(Vector3(10, 0, -20))
	Viento.corrio += Vector2(33, -12)
	ver("la rafaga avanza con el viento", absf(Viento.rafaga(Vector3(43, 0, -32)) - a) < 0.001)
	Viento.corrio = Vector2(1023.9, 5)
	a = Viento.rafaga(Vector3(300, 0, 77))
	Viento.corrio = Vector2(-0.1, 5)
	ver("al dar la vuelta no salta", absf(Viento.rafaga(Vector3(300, 0, 77)) - a) < 0.001)
	var mn := 1.0
	var mx := 0.0
	for i in 400:
		var r := Viento.rafaga(Vector3(i * 7.3, 0, i * 3.1))
		mn = minf(mn, r)
		mx = maxf(mx, r)
	ver("hay calma y hay rafaga", mn < 0.1 and mx > 0.9, [mn, mx])
	Viento.fuerza = 0.15
	var brisa := Viento.soplo(Vector3.ZERO)
	Viento.fuerza = 1.0
	ver("el temporal sopla mas que la brisa", Viento.soplo(Vector3.ZERO) > brisa * 5.0)
	var gira := 0.0
	for i in 300: gira = maxf(gira, absf(angle_difference(Viento.rumbo(i * 0.01), Viento.rumbo(i * 0.01 + 1.0 / 1440.0))))
	ver("el rumbo gira de a poco", gira < 0.02, gira)
	# calles
	var c := Viento.calle(PackedFloat32Array([60, 10, 8, 10, 60, 10, 8, 10]))
	ver("una calle angosta encauza a lo largo", c.z > 0.9 and absf(c.x) > 0.99, c)
	ver("en campo abierto no", Viento.calle(PackedFloat32Array([60, 60, 60, 60, 60, 60, 60, 60])).z < 0.01)
	ver("con pared de un solo lado no", Viento.calle(PackedFloat32Array([60, 60, 60, 60, 60, 9, 8, 9])).z < 0.01)
	Viento._canal = Vector3(0, 1, 1)
	for i in 900: Viento.tick(1.0 / 60.0, 3.0, 0.5)
	ver("entre edificios corre por la calle y con mas fuerza", absf(Viento.hacia.y) > 0.9 and Viento.fuerza > 0.65, [Viento.hacia, Viento.fuerza])
	Viento._canal = Vector3(1, 0, 0)
	# cortes de luz
	Life.new_game(3, {"name": "A", "surname": "B", "look": Look.default_look()}, "vida")
	var tormentas := 0
	var con := 0
	var fuera := 0
	var ejemplo := -1.0
	for t in 4 * 300:
		var hay := false
		for k in 24:
			var m := t * 360.0 + k * 15.0
			if Life.corte("shibuya", m).x > 0.3: 
				hay = true
				if ejemplo < 0.0: ejemplo = m
		if Life.tiempo_en(t * 360.0 + 100.0) == "storm":
			tormentas += 1
			con += int(hay)
		elif hay and Life.tiempo_en(t * 360.0 - 60.0) != "storm" and Life.tiempo_en(t * 360.0 + 350.0) != "storm": fuera += 1
	ver("algunas tormentas cortan la luz, la mayoria no", con > 0 and con < tormentas * 0.5, [con, tormentas])
	ver("sin tormenta no hay cortes", fuera == 0, fuera)
	var uno := Life.corte("shibuya", ejemplo)
	ver("al volver a preguntar es el mismo corte", Life.corte("shibuya", ejemplo) == uno and uno.x > 0.3, uno)
	Corriente.poner(uno)
	var luz := 0.0
	for i in 40:
		for j in 40: luz += Corriente.en(Vector3(i * 25.0, 0, j * 25.0)) / 1600.0
	ver("el corte es por sectores", luz > 0.03 and luz < 0.85, luz)
	var fin := ejemplo
	var antes := uno.x
	var sube := false
	while Life.corte("shibuya", fin).x > 0.0:
		fin += 1.0
		var x := Life.corte("shibuya", fin).x
		sube = sube or x > antes + 0.0001
		antes = x
	ver("la luz vuelve de a poco y vuelve toda", not sube and fin - ejemplo < 140.0, fin - ejemplo)
	var casa := Interior.new()
	add_child(casa)
	for i in 1600:      # un lugar que quedo a oscuras
		casa.global_position = Vector3((i % 40) * 25.0, 0, (i / 40) * 25.0)
		if Corriente.en(casa.global_position) < 0.01: break
	casa.plan = {"lights": [[0, 0, 0, 1.0]]}
	var foco := OmniLight3D.new()
	casa.add_child(foco)
	casa.lights.append(foco)
	casa.set_lights(true)
	var apagado := foco.visible
	Corriente.poner(Vector2.ZERO)
	casa.hay_luz()
	ver("adentro de las casas se apaga y vuelve con la misma fuerza", not apagado and foco.visible and foco.light_energy > 0.5, [apagado, foco.light_energy])
	casa.queue_free()
	ver("sin corte hay luz en todos lados", Corriente.en(Vector3(812, 0, -44)) == 1.0)
	# lo que una app vieja no trae en su project.godot se agrega al arrancar: la lista tiene que coincidir con el proyecto
	const BASE := ["wetness", "night", "city_k", "city_glow", "city_face", "rain_amount", "sky_t", "shib_light", "shib_at", "shib_light2", "shib_at2", "shib_alt", "shib_snow", "indoors", "shib_neon", "sky_open", "sky_at", "pint_piso", "pint_pared"]
	var faltan := []
	for q: Dictionary in ProjectSettings.get_property_list():
		var n := String(q.name)
		if not n.begins_with("shader_globals/"): continue
		n = n.trim_prefix("shader_globals/")
		if n in BASE: continue
		if not Estilo.GLOBALES.has(n) or Estilo.GLOBALES[n][1] != ProjectSettings.get_setting("shader_globals/" + n).value: faltan.append(n)
	ver("las variables nuevas llegan a las apps instaladas", faltan.is_empty(), faltan)
	# ropa tendida partida
	var m := Models.roji("ropa")
	ver("la ropa tiene con que ondear", m.surface_get_array_index_len(0) > 900, m.surface_get_array_index_len(0) / 3)
	# charcos: el agua llega mas lejos cuanto mas rapido, solo de un lado y solo cerca
	var r := Vector3(10, 0, 5)
	ver("despacio no salpica", Chapuzon.alcance(4.0) == 0.0 and Chapuzon.moja(r + Vector3(0.5, 0, 0), r, Vector3.RIGHT, Vector3.FORWARD, 4.0) == 0.0)
	ver("a 40 km/h moja la vereda y no la de enfrente", Chapuzon.moja(r + Vector3(1.2, 0, 0), r, Vector3.RIGHT, Vector3.FORWARD, 11.0) > 0.3 and Chapuzon.moja(r - Vector3(1.2, 0, 0), r, Vector3.RIGHT, Vector3.FORWARD, 11.0) == 0.0)
	ver("no llega lejos ni arriba", Chapuzon.moja(r + Vector3(6, 0, 0), r, Vector3.RIGHT, Vector3.FORWARD, 30.0) == 0.0 and Chapuzon.moja(r + Vector3(1, 3, 0), r, Vector3.RIGHT, Vector3.FORWARD, 30.0) == 0.0)
	# truenos: a un kilometro, tres segundos
	var cerca := WorldSky.trueno(0.34)
	var lejos := WorldSky.trueno(5.0)
	ver("el trueno tarda segun la distancia y llega mas bajo y grave", absf(cerca.x - 1.0) < 0.01 and lejos.x > 14.0 and lejos.y < cerca.y and lejos.z < cerca.z, [cerca, lejos])
	# tifones: salen de la semilla, avisan antes, tienen ojo, y se pueden apagar
	var hay := 0
	var uno_ := -1.0
	for k in 27:
		var de := Life._tifon_de(k)
		if de >= 0.0:
			hay += 1
			if uno_ < 0.0: uno_ = de
	ver("en nueve meses hay varios tifones, no uno por tanda", hay >= 8 and hay <= 26, hay)
	ver("ninguno en los primeros tres dias", Life.tifon(3.0 * 1440.0 - 1.0) == 0.0 and uno_ >= 3.0 * 1440.0, uno_ / 1440.0)
	ver("crece, afloja en el ojo y se va", Life.tifon(uno_ + 60.0) < 0.3 and Life.tifon(uno_ + 4.4 * 60.0) > 0.95 and Life.tifon(uno_ + 5.5 * 60.0) < 0.15 and Life.tifon(uno_ + 7.0 * 60.0) > 0.95 and Life.tifon(uno_ + 11.5 * 60.0) == 0.0)
	ver("el pronostico lo acompaña", Life.tiempo_en(uno_ + 240.0) == "storm" and Life.tiempo_en(uno_ + 330.0) == "cloudy")
	ver("se anuncia un dia antes", is_equal_approx(Life.proximo_tifon(1500.0, uno_ - 1440.0), uno_))
	ver("el agua sube despues y tarda en irse", Life.riada(uno_ + 60.0) == 0.0 and Life.riada(uno_ + 7.0 * 60.0) > 0.9 and Life.riada(uno_ + 13.0 * 60.0) > 0.1 and Life.riada(uno_ + 18.0 * 60.0) == 0.0)
	var sale := uno_ + 5.0 * 60.0
	var otro: float = AirRide.reprograma("tokio", "osaka", sale)
	ver("con tifon el vuelo pasa a despues, dentro de un dia y medio", otro >= uno_ + 11.0 * 60.0 and otro < sale + 2160.0 and AirRide.reprograma("tokio", "osaka", uno_ - 600.0) == uno_ - 600.0, (otro - sale) / 60.0)
	var antes_: Variant = SaveSystem.data.settings.get("tifones", 1)
	SaveSystem.data.settings["tifones"] = 0
	ver("con Nunca no hay ninguno", range(36).all(func(k: int) -> bool: return Life._tifon_de(k) < 0.0))
	SaveSystem.data.settings["tifones"] = antes_
	# calles anegadas: parte de la ciudad, solo en lo llano
	Riada.poner(0.9)
	var mojadas := 0
	for i in 900: mojadas += int(Riada.hondo(Vector3((i % 30) * 23.0, 0, (i / 30) * 23.0)) > 0.3)
	ver("se anega una parte y no todo", mojadas > 90 and mojadas < 500, mojadas / 900.0)
	ver("en una cuesta no se junta", range(200).all(func(i: int) -> bool: return Riada.hondo(Vector3(i * 9.0, 0, i * 5.0), 0.995) == 0.0))
	Riada.poner(0.0)
	ver("sin tifon no hay agua", Riada.hondo(Vector3(100, 0, 100)) == 0.0)
	print("RESULTADO viento: %d bien, %d mal" % [bien, mal])
	get_tree().quit(mal)

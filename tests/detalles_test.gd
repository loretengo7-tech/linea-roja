extends Node
## Detalles sueltos que se rompen sin que nadie lo note: volante a la derecha, bichos por estacion, huellas, gente que no se atraviesa, charcos y destellos.
var bien := 0
var mal := 0

func ok(c: bool, que: String) -> void:
	if c: bien += 1
	else:
		mal += 1
		print("FALLA ", que)


func _ready() -> void:
	# volante a la derecha: ojos, asiento y volante del mismo lado en todos los que tienen cabina propia
	for id: String in VehicleRegistry.all_ids():
		var c := VehicleRegistry.config(id)
		var i := TrafficKit.info(c.model_path.get_base_dir().get_file())
		if i.has("seat"):
			ok(c.cockpit_camera.x > 0.0 and i.seat[0] > 0.0 and i.volante[0] > 0.0, "volante a la derecha: " + id)
	# quien canta y cuando
	var n := func(e: int, h: float, campo: float, ciudad: float, ll := 0.0, moj := 0.0, frio := 0.0) -> Array:
		return CampoSonoro.puede(e, h, campo, 0.0, ciudad, ll, moj, frio).map(func(q: Array) -> String: return q[0])
	ok("cigarra_0" in n.call(2, 12.0, 1.0, 0.0), "cigarras de dia en verano")
	ok(not "cigarra_0" in n.call(0, 12.0, 1.0, 0.0), "sin cigarras en invierno")
	ok("grillo_0" in n.call(3, 23.0, 1.0, 0.0) and "grillo_0" in n.call(3, 2.0, 1.0, 0.0), "grillos toda la noche en otoño")
	ok("uguisu" in n.call(1, 8.0, 1.0, 0.0), "uguisu en primavera")
	ok("ranas" in n.call(1, 13.0, 1.0, 0.0, 0.0, 0.8), "ranas despues de llover")
	ok(not "ranas" in n.call(1, 22.0, 0.0, 1.0), "en la ciudad no hay ranas")
	ok(n.call(2, 12.0, 1.0, 0.0, 0.9).is_empty(), "con lluvia fuerte se callan")
	for k: String in CampoSonoro.QUIEN: ok(AudioManager.sound(k) != null, "sonido " + k)
	for k: String in ["gota", "lluvia_chapa", "lluvia_paraguas"]: ok(AudioManager.sound(k) != null, "sonido " + k)
	# lo que se oye del barrio
	for k: String in CampoSonoro.CASA.keys() + ["melodia_cinco", "campana_templo"]: ok(AudioManager.sound(k) != null, "sonido " + k)
	ok(CampoSonoro.da(16.99, 17.0, 2, "suwa") == "melodia_cinco" and CampoSonoro.da(16.49, 16.5, 0, "suwa") == "melodia_cinco" and CampoSonoro.da(16.99, 17.0, 0, "suwa") == "", "la melodia de las cinco, en invierno 16:30")
	ok(CampoSonoro.da(17.99, 18.0, 1, "kioto") == "campana_templo" and CampoSonoro.da(17.99, 18.0, 1, "akihabara") == "", "la campana, donde hay templo")
	ok(CampoSonoro.da(9.0, 20.0, 1, "kioto") == "" and CampoSonoro.da(-1.0, 17.0, 1, "kioto") == "" and CampoSonoro.da(16.99, 17.0, 1, "pais") == "", "ni al dormir, ni al cargar, ni en la ruta")
	var cielo: Array = Eco.lugar(INF, [INF, INF, INF, INF])
	var anden: Array = Eco.lugar(7.0, [9.0, 16.0, 9.0, INF])
	var pieza: Array = Eco.lugar(2.6, [2.0, 3.0, 2.0, 3.0], true)
	var calleja: Array = Eco.lugar(INF, [2.0, 2.0, 3.0, INF])
	ok(cielo[0] == 0.0 and anden[0] > 0.12 and pieza[0] < 0.05 and pieza[1] < anden[1] and calleja[0] > 0.01 and calleja[0] < 0.07, "eco segun el lugar %s %s %s %s" % [cielo, anden, pieza, calleja])
	AudioManager.set_eco(0.2, 0.7)
	var fx := AudioServer.get_bus_index("FX")
	ok(AudioServer.is_bus_effect_enabled(fx, AudioServer.get_bus_effect_count(fx) - 1), "el eco se prende")
	AudioManager.set_eco(0.0)
	ok(not AudioServer.is_bus_effect_enabled(fx, AudioServer.get_bus_effect_count(fx) - 1), "y afuera se apaga del todo")
	# gestos de quien espera
	var g := func(e: Dictionary, moj := 0.0) -> Array: return Ocio.lista(e, moj).map(func(q: Array) -> String: return q[0])
	var base := {"hora": 12.0, "estacion": 1, "llueve": 0.0, "sol": 1.0, "nieve": 0.0, "adentro": false}
	var con := func(d: Dictionary) -> Dictionary: return base.merged(d, true)
	ok("frio" in g.call(con.call({"estacion": 0})) and not "abanica" in g.call(con.call({"estacion": 0})), "en invierno tirita")
	ok("abanica" in g.call(con.call({"estacion": 2})) and not "frio" in g.call(con.call({"estacion": 2})), "en verano se abanica")
	ok("frota_manos" in g.call(base, 0.8), "mojado tiene frio")
	ok("tapa_sol" in g.call(base) and not "tapa_sol" in g.call(con.call({"adentro": true})) and not "tapa_sol" in g.call(con.call({"hora": 22.5})), "la mano de visera, solo con sol")
	var wk := Walker.new()
	var oc := Ocio.new()
	for i in 60 * 14: oc.tick(1.0 / 60.0, wk, true, 0.0)
	ok(oc._quieto > 13.0, "cuenta el rato quieto")
	var hizo := false
	for i in 60 * 30:
		oc.tick(1.0 / 60.0, wk, true, 0.0)
		hizo = hizo or wk.ocio != ""
	ok(hizo, "hace algun gesto")
	wk.speed = 1.0
	oc.tick(0.016, wk, true, 0.0)
	ok(wk.ocio == "", "al caminar lo deja")
	wk.free()
	# huellas
	ok(Huellas.suelo("asphalt", Vector3.ZERO, 1.0) == -1 and Huellas.suelo("grass", Vector3.ZERO, 1.0) == 0 and Huellas.suelo("sand", Vector3.ZERO, 0.0) == 1, "en que piso queda huella")
	var h := Huellas.new()
	add_child(h)
	h.pisada(Vector3.ZERO, 0.0, Vector3.UP, "sidewalk", 0.0, false, 1.0)
	ok(h._n == 0, "en la vereda seca no marca")
	h.pisada(Vector3.ZERO, 0.0, Vector3.UP, "sand", 0.0, false, 1.0)
	ok(h._n == 1, "en la arena marca")
	h.pisada(Vector3.ZERO, 0.0, Vector3.UP, "", 0.0, true, 1.0)
	ok(h._n == 1, "adentro y seco no marca")
	h.moja(1.0)
	for i in 60: h.pisada(Vector3.ZERO, 0.0, Vector3.UP, "", 0.0, true, 1.0)
	ok(h._n > 8 and h._n < 40, "las pisadas mojadas se van gastando: %d" % h._n)
	for i in Huellas.MAX * 2: h.pisada(Vector3.ZERO, 0.0, Vector3.UP, "sand", 0.0, false, 1.0)
	ok(h._n < Huellas.MAX, "el anillo da la vuelta")
	# nadie queda metido adentro de otro
	var cr := Crowd.new()
	var k := Crowd.Walk.new()
	k.used = true
	k.pos = Vector3(5, 0, 5)
	cr.folk = [k]
	ok(cr.aparta(Vector3(5.2, 0, 5)).x > 0.2, "aparta de la persona")
	ok(cr.aparta(Vector3(7, 0, 5)) == Vector3.ZERO and cr.aparta(Vector3(5.1, 4, 5)) == Vector3.ZERO, "de lejos o en otro piso, no")
	cr.free()
	# charcos: hay, y no por todos lados
	var c := 0
	for i in 2000: c += int(VehicleFX.hay_charco(Vector3(i * 1.37, 0, i * 0.71)))
	ok(c > 60 and c < 900, "charcos: %d de 2000" % c)
	# vuelos: la venta cierra media hora antes y despues se ofrece el que sigue
	var sal: float = AirRide.salidas("haneda", "itami", 900.0, 1)[0]
	ok(AirRide.salidas("haneda", "itami", sal - 31.0, 1)[0] == sal, "31 minutos antes todavia se vende")
	ok(AirRide.salidas("haneda", "itami", sal - 30.0, 1)[0] > sal and AirRide.salidas("haneda", "itami", sal - 29.0, 1)[0] > sal, "a los 30 cerro: ofrece el siguiente")
	var orden: Array = AirRide.salidas("haneda", "itami", 1300.0, 8)
	ok(range(1, 8).all(func(i: int) -> bool: return orden[i] > orden[i - 1]), "horarios en orden, tambien pasando la medianoche")
	var ocup := 0
	for f in range(AirRide.FILAS[0], AirRide.FILAS[1] + 1):
		for l in 6: ocup += int(AirRide.ocupado("haneda", "itami", sal, f, l))
	ok(ocup > 5 and ocup < 43, "asientos vendidos: %d de 48" % ocup)
	ok(AirRide.letra_de(-1.0, 0) == "A" and AirRide.letra_de(-1.0, 2) == "C" and AirRide.letra_de(1.0, 2) == "D" and AirRide.letra_de(1.0, 0) == "F", "letras de los asientos")
	await _vuelca()
	await _cesped()
	_ropa_mojada()
	_viaje()
	ok(SaveSystem.setting("menos_destellos") == false, "menos destellos arranca apagado")
	print("RESULTADO detalles: %d bien, %d mal" % [bien, mal])
	get_tree().quit(mal)


## Reserva de hotel y pronostico compartido.
func _viaje() -> void:
	Life.new_game(3, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	var h := Life.day()
	Life.s.erase("hotel")
	Life.s.minutes = h * 1440.0 + 600.0
	Life.s.cash = 0.0
	Life.s.bank = 1000.0
	var x := PagesCity.tarifa(0, 2)
	ok(PagesCity.reservar("Hotel de prueba", 0, h + 1, 2) and absf(Life.s.bank - (1000.0 - x)) < 0.01, "la reserva cobra una vez")
	ok(not PagesCity.reservar("Hotel de prueba", 0, h + 1, 2) and absf(Life.s.bank - (1000.0 - x)) < 0.01, "un segundo toque no vuelve a cobrar")
	ok(PagesCity.cancela() == x and absf(Life.s.bank - 1000.0) < 0.01 and PagesCity.reserva().is_empty(), "cancelar a tiempo devuelve todo")
	Life.s.bank = 10.0
	ok(not PagesCity.reservar("Hotel de prueba", 2, h, 1) and Life.s.bank == 10.0 and PagesCity.reserva().is_empty(), "sin plata no reserva ni cobra")
	Life.s.bank = 1000.0
	PagesCity.reservar("Hotel de prueba", 1, h, 1)
	var g: Dictionary = JSON.parse_string(JSON.stringify(Life.s.hotel))      # guardar y cargar
	Life.s.hotel = g
	ok(PagesCity.reserva().get("n", "") == "Hotel de prueba" and int(PagesCity.reserva().noches) == 1, "la reserva se guarda")
	Life.s.minutes = h * 1440.0 + 1081.0
	var antes: float = Life.s.bank
	Life.s.minutes = (h + 1) * 1440.0 + 659.0
	ok(not PagesCity.reserva().is_empty(), "a las 10:59 del dia de salida sigue valiendo")
	Life.s.minutes = (h + 1) * 1440.0 + 660.0
	ok(PagesCity.reserva().is_empty(), "a las 11 vence")
	Life.s.minutes = h * 1440.0 + 1000.0
	PagesCity.reservar("Hotel de prueba", 1, h, 1)
	Life.s.minutes = h * 1440.0 + 1080.0
	antes = Life.s.bank
	ok(PagesCity.cancela() == 0.0 and Life.s.bank == antes, "desde las 18 no devuelve")
	Life.s.minutes = 600.0
	ok(Life.date_text().contains("marzo") and Life.SEASONS[Life.season()] == "Primavera", "en Japon marzo es primavera")
	# el aviso coincide con el cielo que va a haber
	Life.s.weather = ""
	var bien_av := true
	for d in range(1, 40):
		Life.s.minutes = d * 1440.0 + 600.0
		var r := Life.proxima_lluvia()
		if r.is_empty(): continue
		Life.s.minutes = r.de + 1.0
		bien_av = bien_av and Life.weather() in ["drizzle", "rain", "storm"]
		Life.s.minutes = r.a + 1.0
		if r.a - r.de < 2000.0: bien_av = bien_av and (Life.weather() not in ["drizzle", "rain", "storm"] or r.a >= (d * 24 + 10 + 49) * 60.0)
		ok(Life.aviso_lluvia() != "", "texto del aviso")
	ok(bien_av, "llueve cuando el pronostico lo dijo")


## Una bolsa y una bici se caen al chocarlas, sin dejar una pared invisible, y vuelven al alejarse.
func _vuelca() -> void:
	var calle := CitySectors.new()
	add_child(calle)
	calle.field = InstanceField.new()
	calle.add_child(calle.field)
	var bici := Transform3D(Basis.IDENTITY, Vector3(6, 0, 0))
	calle.field.add("roji_basura", Models.roji("basura"), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)))
	calle.field.add("jp_bici", Models.japon("bici"), bici)
	calle._solid(Vector3(0.6, 1.0, 1.6), bici.origin, 0.0)
	var hay := func(id: String) -> int: return calle.field._items[id].n
	var v := Volcables.new()
	add_child(v)
	v.tick(1.0, calle, [[Vector3(0, 0, 1), Vector3(0, 0, -1.4), 0.3, 0.4]], Vector3.ZERO)
	ok(hay.call("roji_basura") == 1, "caminando no se voltea nada")
	v.tick(1.0, calle, [[Vector3(0, 0, 3), Vector3(0, 0, -10), 2.2, 0.95]], Vector3.ZERO)
	ok(hay.call("roji_basura") == 0 and v._sueltos.size() == 1 and hay.call("jp_bici") == 1, "el auto voltea la bolsa y nada mas")
	v.tick(1.0, calle, [[Vector3(6, 0, 3), Vector3(0, 0, -10), 2.2, 0.95]], Vector3.ZERO)
	ok(hay.call("jp_bici") == 0 and calle.solids.values().all(func(l: Array) -> bool: return l.is_empty()), "la bici se cae con su bloque")
	var y0: float = v._sueltos[0][0].global_position.z
	for i in 20: await get_tree().physics_frame
	ok(v._sueltos[0][0].global_position.z < y0 - 0.4, "sale despedida hacia adelante")
	v.tick(1.0, calle, [], Vector3(500, 0, 0))
	ok(hay.call("roji_basura") == 1 and hay.call("jp_bici") == 1 and v._sueltos.is_empty() and calle.solids.values().any(func(l: Array) -> bool: return l.size() == 1), "al alejarse vuelve todo a su lugar")
	v.estalla(calle, Vector3(1.5, 0, 0), 4.0)
	ok(v._sueltos.size() == 1 and v._sueltos[0][0].linear_velocity.x < -3.0 and v._sueltos[0][0].linear_velocity.y > 3.0, "una explosion hace volar lo liviano para afuera, y solo lo que alcanza")
	v.queue_free()
	calle.queue_free()


## El cesped de los barrios: crece cerca de la camara, nunca en la calzada, y al salir al campo se suelta.
func _cesped() -> void:
	var antes: String = ShibuyaPlan.cur.id if ShibuyaPlan.cur else ""
	var look: int = GraphicsSettings.look
	GraphicsSettings.look = 2
	var h := Hierba.new()
	add_child(h)
	for id: String in ["kioto", "takayama"]:
		ShibuyaPlan.use(id)
		var w: Ward = ShibuyaPlan.cur
		h.lugar(id, w.origin)
		h._recoge(true)
		h.tick(w.origin + Vector3(-40, 0, 20), true, true)
		var n := 0
		var calle := 0
		for c: MultiMeshInstance3D in h._c.values():
			for i in c.multimesh.visible_instance_count:
				n += 1
				if w.surface(c.position + c.multimesh.get_instance_transform(i).origin) in ["asphalt", "road", "calle"]: calle += 1
		ok(n > 500 and calle < n * 0.04,      # `surface` va de a 2 m: el margen es el cordon
			 "cesped en %s: %d matas, %d en la calzada" % [id, n, calle])
	h.lugar("")
	ok(h._prados.is_empty() and h._nivel == -1, "al salir al campo suelta el cesped del barrio")
	h.queue_free()
	GraphicsSettings.look = look
	if antes != "": ShibuyaPlan.use(antes)


func _ropa_mojada() -> void:
	var v := Vaho.new()
	add_child(v)
	var look: int = GraphicsSettings.look
	GraphicsSettings.look = 1
	for i in 20: v.moja(1.0, 1.0, Transform3D.IDENTITY, true)
	ok(v.empapado == 1.0 and not v._gotea.emitting, "bajo la lluvia se empapa y todavia no gotea")
	v.moja(0.1, 0.0, Transform3D.IDENTITY, true)
	ok(v._gotea.emitting, "bajo techo gotea")
	for i in 90: v.moja(1.0, 0.0, Transform3D.IDENTITY, true)
	ok(v.empapado == 0.0 and not v._gotea.emitting, "al rato se seca")
	GraphicsSettings.look = look
	v.queue_free()

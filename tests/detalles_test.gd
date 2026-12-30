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
	ok(SaveSystem.setting("menos_destellos") == false, "menos destellos arranca apagado")
	print("RESULTADO detalles: %d bien, %d mal" % [bien, mal])
	get_tree().quit(mal)

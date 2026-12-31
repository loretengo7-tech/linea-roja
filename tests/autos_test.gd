extends Node3D
## Autos: golpes que se ven y se guardan, manos en el aro, ruedas, piso cerrado, asiento.
var ok := 0
var mal := 0


func _es(c: bool, que: String) -> void:
	if c: ok += 1
	else:
		mal += 1
		print("  MAL  ", que)


func _espera(n: int) -> void:
	for i in n: await get_tree().process_frame


func _ready() -> void:
	# Golpes
	var v := VehicleVisual.new()
	add_child(v)
	v.setup(VehicleRegistry.config("hachi_86"))
	var c := {"dirt": 0.2, "body": 80.0}
	c.golpes = v.golpear(Vector3(-0.2, 0, 1.0), 9.0)
	_es(c.golpes.size() == 1, "un choque fuerte deja una abolladura")
	for i in 12: c.golpes = v.golpear(Vector3(sin(i * 1.3), 0, cos(i * 1.3)), 5.0 + i % 3)
	_es(c.golpes.size() <= 6, "nunca mas de seis (hay %d)" % c.golpes.size())
	_es(JSON.parse_string(JSON.stringify(c.golpes)) is Array, "se puede guardar en la partida")
	for g: Array in c.golpes:
		_es(absf(g[0]) <= v.config.size.x * 0.6 and absf(g[2]) <= v.config.size.z * 0.6 and g[3] > 0.0 and g[3] <= 1.0, "abolladura en la carroceria %s" % [g])
	v.desgaste(JSON.parse_string(JSON.stringify(c)))
	c.body = 100.0
	v.desgaste(c)
	_es((c.get("golpes", []) as Array).is_empty(), "en el taller se van")
	v.desgaste({"dirt": 0.0, "body": 100.0})      # partida vieja, sin golpes anotados
	v.free()
	# Quien maneja, en todos los que tienen volante visible
	for id: String in ["hachi_86", "aurora_sedan", "koto_kei", "ryu_mk4", "sora_hatch"]:
		for quien: String in ["akari", "ren"]:
			v = VehicleVisual.new()
			add_child(v)
			v.setup(VehicleRegistry.config(id))
			var h := Human.create(StoryRun.look_of(quien).duplicate(true), false)
			v.seat_driver(h)
			await _espera(70)
			var ojos: float = v.config.cockpit_camera.y
			var cuello: float = (v.to_local(h.skeleton.to_global(h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 Neck")).origin))).y
			_es(cuello > ojos - 0.36 and cuello < ojos - 0.08, "%s en %s: cuello a %.2f, ojos del auto a %.2f" % [quien, id, cuello, ojos])
			if v._manos == null: 
				v.free()
				continue
			_agarra("%s en %s" % [quien, id], v)
			v._manos.giro = 0.9
			await _espera(30)
			_agarra("%s en %s, doblando" % [quien, id], v)
			v._manos.giro = 0.0
			v.set_interior_view(true)
			await _espera(70)
			_agarra("%s en %s, desde adentro" % [quien, id], v)
			h.impacto(Vector3.BACK, 9.0)
			await _espera(6)
			_agarra("%s en %s, chocando" % [quien, id], v)
			v.set_interior_view(false)
			await _espera(4)
			_es(h.visible and not v._manos.sin_cabeza, "%s en %s: al salir de la vista interior vuelve la cabeza" % [quien, id])
			v.free()
	# Motos: medidas completas, manos en los puños (derecha y doblando), y de vuelta la cabeza al salir de la primera persona
	for id: String in TrafficKit.motos():
		var i := TrafficKit.info(id)
		_es(i.has("puno") and i.has("silla") and i.has("pie") and i.has("eje"), id + ": tiene donde agarrar, sentarse y pisar")
		v = VehicleVisual.new()
		add_child(v)
		v.setup(VehicleRegistry.config(id))
		_es(v._manubrio != null, id + ": el manubrio gira aparte")
		v.seat_driver(Human.create(StoryRun.look_of("akari").duplicate(true), false))
		await _espera(25)
		for g: float in [0.0, 0.45, -0.45]:
			v.pose_wheel(0, 0.0, g, 0.0)
			await _espera(20)
			_es(v._monta != null and maxf(v._monta.corto.get("L", 1.0), v._monta.corto.get("R", 1.0)) < 0.015, "%s: las dos manos en el manubrio con giro %.2f (%.1f cm)" % [id, g, maxf(v._monta.corto.L, v._monta.corto.R) * 100.0])
		v.set_interior_view(true)
		await _espera(3)
		_es(v.ojo().y > 1.0 and v.ojo().y < 1.75, "%s: ojos a %.2f" % [id, v.ojo().y])
		v.set_interior_view(false)
		v.free()
	# En todos los autos las manos llegan al aro y no lo sueltan en todo el giro, por afuera y por adentro
	for id: String in VehicleRegistry.all_ids():
		if VehicleRegistry.config(id).two_wheels: continue
		v = VehicleVisual.new()
		add_child(v)
		v.setup(VehicleRegistry.config(id))
		v.seat_driver(Human.create(StoryRun.look_of("akari").duplicate(true), false))
		if v._manos == null:
			_es(false, id + ": sin manos en el volante")
			v.free()
			continue
		v.set_interior_view(true)
		for i in 12: await get_tree().process_frame
		var peor := 0.0
		for g: float in [0.0, VehicleVisual.GIRO_MAX, -VehicleVisual.GIRO_MAX]:
			v._manos.giro = g
			for i in 6: await get_tree().process_frame
			peor = maxf(peor, maxf(v._manos.corto.L, v._manos.corto.R))
		_es(v._manos.hundido < 0.02, "%s: las piernas no atraviesan la butaca (%.1f cm)" % [id, v._manos.hundido * 100.0])
		_es(peor < 0.012, "%s: agarrado en todo el giro (%.1f cm)" % [id, peor * 100.0])
		_es(v._puesto != null and v._puesto.mat != null, id + ": tablero, mapa y espejos")
		v.free()
	for id: String in VehicleVisual.PISO:
		v = VehicleVisual.new()
		add_child(v)
		v.setup(VehicleRegistry.config(id))
		_es(v.get_node_or_null("Body/Piso") != null, id + ": piso cerrado")
		v.free()
	_cabeza()
	print("RESULTADO autos: %d bien, %d mal" % [ok, mal])
	get_tree().quit(1 if mal else 0)


func _agarra(que: String, v: VehicleVisual) -> void:
	var m := v._manos
	for i in 2:
		var p: Vector3 = m.aro.affine_inverse() * (m.ultimo[i] as Vector3)
		var fuera := Vector2(Vector2(p.x, p.y).length() - m.radio * m.aro.basis.x.length(), p.z).length()
		_es(fuera < 0.14, "%s: mano %d a %.3f m del aro" % [que, i, fuera])


## La cabeza de quien maneja: al frenar se va adelante, en la curva para afuera, el empedrado sacude mas que el asfalto, y vuelve sola.
func _cabeza() -> void:
	var c := CabezaConductor.new()
	var v := Vector3(0, 0, -25)
	for i in 60: c.anda(1.0 / 60.0, Basis.IDENTITY, v, "asphalt", true)
	var liso := absf(c.corre.z) + absf(c.corre.x)
	_es(liso < 0.012, "cabeza: a velocidad pareja queda en su lugar (%.1f mm)" % (liso * 1000.0))
	for i in 20:
		v.z += 9.0 / 60.0
		c.anda(1.0 / 60.0, Basis.IDENTITY, v, "asphalt", true)
	_es(c.corre.z < -0.02, "cabeza: al frenar se va adelante (%.1f cm)" % (c.corre.z * 100.0))
	for i in 90: c.anda(1.0 / 60.0, Basis.IDENTITY, v, "asphalt", true)
	_es(absf(c.corre.z) < 0.012, "cabeza: despues vuelve")
	for i in 20:      # curva a la derecha
		v.x += 8.0 / 60.0
		c.anda(1.0 / 60.0, Basis.IDENTITY, v, "asphalt", true)
	_es(c.corre.x < -0.015, "cabeza: en la curva a la derecha se va a la izquierda")
	var sacude := {}
	for piso: String in ["asphalt", "dirt", "curb"]:
		c = CabezaConductor.new()
		var suma := 0.0
		var pico := 0.0
		for i in 400:
			c.anda(1.0 / 60.0, Basis.IDENTITY, Vector3(0, 0, -14), piso, true)
			suma += absf(c.corre.y)
			pico = maxf(pico, c.corre.abs().y)
		sacude[piso] = suma / 400.0
		_es(pico <= CabezaConductor.TOPE.y + 0.0001, "cabeza: %s no pasa el tope (medio %.2f mm, pico %.1f mm)" % [piso, suma * 2.5, pico * 1000.0])
	_es(sacude.dirt > sacude.asphalt * 3.0, "cabeza: la tierra sacude mas que el asfalto")
	c.anda(1.0 / 60.0, Basis.IDENTITY, Vector3(900, 0, 0), "asphalt", true)
	_es(c.corre.length() < 0.09, "cabeza: moverlo de lugar no la dispara")

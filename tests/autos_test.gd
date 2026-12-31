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
	for id: String in VehicleVisual.PISO:
		v = VehicleVisual.new()
		add_child(v)
		v.setup(VehicleRegistry.config(id))
		_es(v.get_node_or_null("Body/Piso") != null, id + ": piso cerrado")
		v.free()
	print("RESULTADO autos: %d bien, %d mal" % [ok, mal])
	get_tree().quit(1 if mal else 0)


func _agarra(que: String, v: VehicleVisual) -> void:
	var m := v._manos
	for i in 2:
		var p: Vector3 = m.aro.affine_inverse() * (m.ultimo[i] as Vector3)
		var fuera := Vector2(Vector2(p.x, p.y).length() - m.radio * m.aro.basis.x.length(), p.z).length()
		_es(fuera < 0.14, "%s: mano %d a %.3f m del aro" % [que, i, fuera])

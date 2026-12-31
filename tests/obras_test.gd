extends Node3D
## Las obras avanzan con los dias y terminan; los terrenos siguen vacios; recoleccion y aires segun el dia y la epoca.
var _bien := 0; var _mal := 0
func _ok(si: bool, que: String) -> void:
	if si: _bien += 1
	else: _mal += 1
	print("  ok    " if si else "  FALLA ", que)

func _ready() -> void:
	SaveSystem.data.settings.quality = 0
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	CityPlan.ensure()
	for i in 3:
		var antes := -1; var baja := false; var saltos := 0
		for d in 90:
			var e := Obras.etapa(i, d)
			if e < antes: baja = true
			if antes >= 0 and e > antes + 1: saltos += 1
			antes = e
		_ok(not baja and saltos == 0 and antes == Obras.CASA, "la obra %d avanza de a una etapa y termina en casa" % i)
	_ok(Obras.trabajan(0, 9.0) and not Obras.trabajan(0, 12.5) and not Obras.trabajan(6, 9.0) and not Obras.trabajan(2, 20.0), "se trabaja de dia, con hora de comer y sin domingos")
	_ok(ShibZone.recogida(0, 10.0) and not ShibZone.recogida(0, 8.0) and not ShibZone.recogida(1, 10.0) and not ShibZone.recogida(4, 20.0), "el camion pasa lunes, miercoles y viernes a la mañana")
	_ok(Models.aires_a(2, 14.0) > 0.8 and Models.aires_a(1, 14.0) < 0.2, "en verano casi todos los aires andan y en primavera casi ninguno")
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	Life.running = false
	var id := "takayama"
	ShibuyaPlan.use(id)
	var z := ShibZone.new()
	add_child(z)
	z.build(self, false)
	for i in 4: await get_tree().physics_frame
	_ok(z.obras != null and z.obras.get_child_count() == Obras.sitios(id).size(), "el barrio tiene sus obras")
	var esp := get_world_3d().direct_space_state
	var n: Node3D = z.obras.get_child(0)
	for c: Array in [[-14, false], [0, true], [40, true]]:
		z.obras.dia(c[0])
		for i in 3: await get_tree().physics_frame
		var a := n.global_transform * Vector3(0, 1.6, 9.0)
		var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(a, n.global_transform * Vector3(0, 1.6, 0)))
		_ok(r.is_empty() != c[1], "dia %d: %s" % [c[0], "hay algo solido en el terreno" if c[1] else "el terreno esta libre"])
	var lejos := 99.0
	for s: Array in Obras.sitios(id):
		for q: Array in z.ward.data.venues.map(func(v: Dictionary) -> Array: return v.out):
			lejos = minf(lejos, Vector2(q[0] - s[0], q[1] - s[1]).length())
	_ok(lejos > 6.0, "ninguna tapa la puerta de un local (%.1f m)" % lejos)
	var antes: int = z.street.field.near("roji_basura", z.ward.at(z.ward.data.barrio.filter(func(v: Array) -> bool: return v[0] == "basura")[0][1], z.ward.data.barrio.filter(func(v: Array) -> bool: return v[0] == "basura")[0][2]), 1).size()
	z.street.field.guardar("roji_basura", true)
	_ok(antes > 0 and z.street.field.near("roji_basura", z.ward.at(z.ward.data.barrio.filter(func(v: Array) -> bool: return v[0] == "basura")[0][1], z.ward.data.barrio.filter(func(v: Array) -> bool: return v[0] == "basura")[0][2]), 1).is_empty(), "despues del camion no quedan bolsas (habia %d)" % antes)
	print("RESULTADO obras: %d bien, %d mal" % [_bien, _mal])
	get_tree().quit(_mal)

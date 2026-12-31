extends Node3D
## Animales del campo sobre el mapa de verdad: donde se paran, si se asustan, si los peces quedan en el agua, y el agua que se enturbia al pisarla.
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
	GraphicsSettings.look = 2
	var sky := WorldSky.new()
	add_child(sky)
	sky.set_process(false)
	sky.snap(14.0, "clear")
	for d in 200:
		if Life.season() == 3: break
		Life.s.minutes += 1440.0
	Life.s.minutes = floorf(Life.s.minutes / 1440.0) * 1440.0 + 14.0 * 60.0
	var f := Fauna.new()
	add_child(f)
	f._az.seed = 5
	# un campo de arroz y un arroyo de verdad
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var campo := Vector3.INF
	var mejor := 0
	for i in 4000:
		var x := Pais.x0 + r.randf() * (Pais.nx - 2) * 16.0
		var z := Pais.z0 + r.randf() * (Pais.nz - 2) * 16.0
		if not Fauna.sirve(x, z).is_finite(): continue
		var n := 0
		for k in 24:
			var p := Vector2(x, z) + Vector2.from_angle(k * 2.4) * (12.0 + k * 3.4)
			n += int(Fauna.sirve(p.x, p.y).is_finite())
		if n > mejor:
			mejor = n
			campo = Vector3(x, Pais.suelo(x, z), z)
	ver("hay arrozales donde se paran garzas", mejor >= 8, [mejor, campo])
	var ojo := campo + Vector3(0, 1.6, 0)
	f.tick(0.6, ojo, campo + Vector3(0, 0, 500), 0.0, 0.0, sky, true)
	ver("aparecen garzas", f._garzas.size() >= 2, f._garzas.size())
	ver("paradas en el suelo y en un lugar que sirve", f._garzas.all(func(g: Array) -> bool: return absf(g[0].y - Pais.suelo(g[0].x, g[0].z)) < 0.05 and Fauna.sirve(g[0].x, g[0].z).is_finite()))
	ver("milanos bien alto", f._milanos.size() >= 1 and f._milanos.all(func(m: Array) -> bool: return m[0].y > Pais.suelo(m[0].x, m[0].z) + 25.0), f._milanos.size())
	ver("libelulas en otoño", f._li.visible and f._li.multimesh.visible_instance_count >= 3, f._li.multimesh.visible_instance_count)
	ver("y no en invierno ni de noche", not Fauna.epoca(0, 14.0) and not Fauna.epoca(3, 21.0) and Fauna.epoca(2, 17.0) and not Fauna.epoca(2, 11.0))
	var g: Array = f._garzas[0]
	var antes: Vector3 = g[0]
	f.tick(0.033, ojo, antes + Vector3(20.0, 0, 0), 0.45, 1.4, sky, true)
	ver("a 20 m caminando no se va", g[3] < 0.0)
	var bajo := INF
	for i in 90:
		f.tick(0.033, ojo, antes + Vector3(8.0, 0, 0), 0.45, 1.4, sky, true)
		bajo = minf(bajo, g[0].y - Pais.suelo(g[0].x, g[0].z))
	ver("a 8 m levanta vuelo y se aleja", g[3] > 0.0 and g[0].distance_to(antes + Vector3(8.0, 0, 0)) > 15.0 and g[0].y > antes.y + 4.0, g[0] - antes)
	ver("sin meterse en el piso", bajo > -0.1, bajo)
	sky.snap(14.0, "storm")
	for i in 20: f.tick(0.6, ojo, campo + Vector3(0, 0, 500), 0.0, 0.0, sky, true)
	ver("con tormenta se guardan", f._milanos.is_empty() and not f._li.visible)
	sky.snap(14.0, "clear")
	# peces
	var arroyo := Vector3.INF
	for k in range(200, Pais.ar_sig.size() - 1):
		var a := k * 4
		if Pais.ar_sig[k] == 1 and Pais.ar[a + 3] > 3.0 and absf(Pais.ar[a + 2] - Pais.ar[a + 6]) < 0.1 and Pais.ruta(Pais.ar[a], Pais.ar[a + 1]).x > 30.0 and Pais.bioma(Pais.ar[a], Pais.ar[a + 1]).a < 0.05 and Pais.bioma(Pais.ar[a], Pais.ar[a + 1]).r > 0.4 and Pais.mojado(Pais.ar[a], Pais.ar[a + 1]) > 0.1:
			arroyo = Vector3(Pais.ar[a], Pais.suelo(Pais.ar[a], Pais.ar[a + 1]), Pais.ar[a + 1])
			break
	ver("hay un arroyo ancho y tranquilo", arroyo.is_finite(), arroyo)
	f.tick(0.6, arroyo + Vector3(3, 1.6, 0), arroyo + Vector3(0, 0, 400), 0.0, 0.0, sky, true)
	ver("con peces", f._peces.size() >= 6, f._peces.size())
	var fuera := 0
	var veloz := 0.0
	var junto := arroyo
	for i in 400:
		if i == 200:      # la persona entra al lado de un pez
			var b := int(f._peces[0][0]) * 4
			var l := Vector2(Pais.ar[b], Pais.ar[b + 1]).lerp(Vector2(Pais.ar[b + 4], Pais.ar[b + 5]), f._peces[0][1])
			junto = Vector3(l.x, Pais.suelo(l.x, l.y), l.y)
		f.tick(0.033, arroyo + Vector3(3, 1.6, 0), junto if i > 200 else arroyo + Vector3(0, 0, 400), 0.45 if i > 200 else 0.0, 1.4, sky, true)
		for q: Array in f._peces:
			var a := int(q[0]) * 4
			var c := Vector2(Pais.ar[a], Pais.ar[a + 1]).lerp(Vector2(Pais.ar[a + 4], Pais.ar[a + 5]), q[1])
			var w := Pais.arroyo(c.x, c.y)
			fuera += int(w.x > w.z * 0.5)
			veloz = maxf(veloz, q[5])
	ver("ninguno se sale del agua", fuera == 0, fuera)
	ver("se escapan de quien entra", veloz > 0.5, veloz)
	ver("el agua se enturbia donde pisa", f._turbio.z > 0.3 and Vector2(f._turbio.x - junto.x, f._turbio.y - junto.z).length() < 0.6, f._turbio)
	for i in 200: f.tick(0.033, arroyo + Vector3(9, 1.6, 0), arroyo + Vector3(0, 0, 60), 0.45, 0.0, sky, true)
	ver("y se aclara al salir", f._turbio.z == 0.0)
	# la corriente: cada piedra que desvia el agua es una de las que se siembran, y la crecida va y viene
	var d := PaisDetalle.new()
	d.preparar()
	var vistas := 0
	var erradas := 0
	var hechas := {}
	for k in range(490, 1100):
		var q := PaisDetalle.piedra(k) if Pais.ar_sig[k] == 1 else Vector4.ZERO
		if q.z <= 0.0: continue
		var c := Vector2(floorf(q.x / 128.0), floorf(q.y / 128.0)) * 128.0
		if not hechas.has(c):
			var piso := []
			for i in 16: piso.append({})
			d._riberas(Rect2(c, Vector2.ONE * 128.0), piso, [])
			var l := []
			for b: Dictionary in piso:
				for id in ["roca_b", "roca_d"]:
					var v: PackedFloat32Array = b.get(id, PackedFloat32Array())
					for i in range(0, v.size(), 16): l.append(c + Vector2(v[i + 3], v[i + 11]))
			hechas[c] = l
		vistas += 1
		erradas += int(not hechas[c].any(func(z: Vector2) -> bool: return z.distance_to(Vector2(q.x, q.y)) < 0.05))
	ver("las piedras que desvian el agua estan donde se ven", vistas > 20 and erradas == 0, [vistas, erradas])
	ver("se eligen las de cerca", Arroyo.cerca(Vector2(-8171, -2249)).size() >= 5 and Arroyo.cerca(Vector2(ojo.x, ojo.z)).size() <= Arroyo.CUANTAS)
	Arroyo.crecida = 0.0
	for i in 600: Arroyo.tick(0.2, arroyo, 1.0)
	ver("la lluvia fuerte trae la crecida", Arroyo.crecida > 0.95, Arroyo.crecida)
	for i in 600: Arroyo.tick(0.2, arroyo, 0.0)
	ver("que tarda en irse", Arroyo.crecida > 0.5 and Arroyo.crecida < 0.9, Arroyo.crecida)
	for i in 2000: Arroyo.tick(0.2, arroyo, 0.2)
	ver("y se va", Arroyo.crecida == 0.0, Arroyo.crecida)
	f.tick(0.6, ojo, campo, 0.0, 0.0, sky, false)
	ver("en un barrio no quedan peces ni libelulas", f._peces.is_empty() and not f._li.visible)
	GraphicsSettings.look = 0
	for i in 3: f.tick(0.6, ojo, campo, 0.45, 0.0, sky, true)
	ver("en Bajo no hay animales nuevos", f._milanos.is_empty() and f._peces.is_empty() and not f._li.visible)
	GraphicsSettings.look = 2
	for i in 5: f.tick(0.6, ojo + Vector3(i * 40, 0, 0), campo, 0.45, 0.0, sky, true)
	var t := Time.get_ticks_usec()
	for i in 1000: f.tick(0.016, ojo, campo, 0.45, 1.0, sky, true)
	print("por cuadro ", (Time.get_ticks_usec() - t) / 1000.0, " us")
	print("RESULTADO fauna: %d bien, %d mal" % [bien, mal])
	get_tree().quit(int(mal > 0))

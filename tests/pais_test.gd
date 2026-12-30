extends Node
## El pais unido: zonas, suelo, rutas y pasos entre lugares.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/pais_test.tscn -- base|gps|lugares:desde:hasta|puente|tunel|ruta:a:b

var w: OpenWorld
var bad := 0


func t(what: String, ok: bool) -> void:
	print(("bien  " if ok else "FALLA ") + what)
	bad += int(not ok)


func _sec(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _ready() -> void:
	SaveSystem.path = "user://test_pais_%d.json" % OS.get_process_id()
	Life.dir = "user://pais_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show:
		await w.ready_to_show
	var a := OS.get_cmdline_user_args()
	var q: PackedStringArray = (a[0] if a.size() else "base").split(":")
	match q[0]:
		"base": await _base()
		"gps": await _gps()
		"lugares": await _lugares(int(q[1]), int(q[2]))
		"sitios": await _sitios(int(q[1]), int(q[2]))
		"bocas": await _bocas(int(q[1]), int(q[2]))
		"despejadas": await _despejadas(q[1] if q.size() > 1 else "", float(q[2]) if q.size() > 2 else 1500.0)
		"hospital": await _hospital()
		"calles": _calles()
		"puente": await _manejar(ViaIsle.STOP, _mas_alla("muelle", 80), "por el puente largo", ["", "pais"])
		"tunel": await _manejar(ViaIsle.STOP, _mas_alla("boca", 80), "por el túnel", ["", "pais"])
		"ruta": await _manejar(ShibuyaPlan.arrival(q[1]), ShibuyaPlan.arrival(q[2]), "%s a %s" % [q[1], q[2]], [q[1], "pais", q[2]])
	print("RESULTADO pais: %d mal" % bad)
	get_tree().quit(bad)


func _piso(p: Vector3, up := 3.0, down := 6.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * down, 1)
	var h := w.get_world_3d().direct_space_state.intersect_ray(q)
	return h.position.y if not h.is_empty() else -INF


## Que hay ahi, para entender una falla.
func _que(p: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 4.0, 1)
	var h := w.get_world_3d().direct_space_state.intersect_ray(q)
	var r := Pais.ruta(p.x, p.z)
	return " [%s, ruta a %.1f m y=%.1f, terreno %.1f]" % [(h.collider as Node).get_path().get_concatenated_names().right(46) if not h.is_empty() else &"nada", r.x, r.y - p.y, Pais.height(p.x, p.z) - p.y]


func _base() -> void:
	t("arranca en Ciudad Neón", w.zone == "")
	var m: Array = [[Vector3(3400 + 52, 0, 640 + 6), "shibuya"], [Vector3(3400, 0, -360), "akihabara"], [Vector3(6050, 0, 0), "shibuya"], [Vector3(7600, 0, -2700), "osaka"], [Vector3(9400, 0, -2700), "kioto"], [Vector3(7600 + 1800 * 3, 0, -2700 + 1800 * 3), "suwa"]]
	for e: Array in m:
		t("partida vieja: %s" % e[1], ShibuyaPlan.zone(ShibuyaPlan.moved(e[0])) == e[1])
	for k: String in ViaPlan.roads:
		var r: Dictionary = ViaPlan.roads[k]
		var peor := 0.0
		var giro := 0.0
		for i in range(1, r.pts.size() - 1):
			var a: Vector3 = r.pts[i] - r.pts[i - 1]
			var b: Vector3 = r.pts[i + 1] - r.pts[i]
			peor = maxf(peor, absf(a.y) / maxf(Vector2(a.x, a.z).length(), 0.01))
			giro = maxf(giro, (a * Vector3(1, 0, 1)).angle_to(b * Vector3(1, 0, 1)) / maxf(b.length(), 0.1))
		print("    %s: %.0f m, pendiente %.3f, curva mínima %.0f m, extremos %s %s" % [k, r.len, peor, 1.0 / maxf(giro, 0.0001), r.pts[0], r.pts[-1]])
		t("%s manejable" % k, peor < 0.12)
	# De una boca a otra: ida y vuelta no se tocan
	for k: String in ["boca", "muelle"]:
		var a: PackedVector3Array = ViaPlan.roads[k + "_in"].pts
		var b: PackedVector3Array = ViaPlan.roads[k + "_out"].pts
		var choca := 0
		for p in a:
			for q in b:
				if Vector2(p.x - q.x, p.z - q.z).length() < 9.0 and absf(p.y - q.y) < 6.0 and p.distance_to(ViaPlan.gate(k)[0]) > 90.0 and p.distance_to(ViaPlan.HUB) > 260.0:
					choca += 1
		t("%s: las dos manos no se cruzan (%d)" % [k, choca], choca == 0)


func _gps() -> void:
	var ids: Array = ShibuyaPlan.infos.keys()
	var peor := 0.0
	for id: String in ids:
		var t0 := Time.get_ticks_usec()
		var r := w.find_route(Vector3(60, 0.2, 13), ShibuyaPlan.arrival(id))
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		peor = maxf(peor, ms)
		var salto := 0.0
		for i in range(1, r.size()):
			if ShibuyaPlan.zone(r[i]) == "pais" and ShibuyaPlan.zone(r[i - 1]) == "pais":
				salto = maxf(salto, r[i].distance_to(r[i - 1]))
		print("    a %s: %.1f km, %d puntos, %.0f ms, salto %.0f" % [id, StreetGraph.length(r) / 1000.0, r.size(), ms, salto])
		t("camino a " + id, r.size() > 20 and r[-1].distance_to(ShibuyaPlan.arrival(id)) < 60.0 and salto < 120.0)
	for e: Array in [["osaka", "sapporo"], ["kioto", "tokio"], ["suwa", ""], ["fukuoka", "otaru"]]:
		var b := ShibuyaPlan.arrival(e[1]) if e[1] != "" else Vector3(60, 0.2, 13)
		var r := w.find_route(ShibuyaPlan.arrival(e[0]), b)
		print("    %s a %s: %.1f km" % [e[0], e[1], StreetGraph.length(r) / 1000.0])
		t("camino de %s a %s" % e, r.size() > 20 and r[-1].distance_to(b) < 60.0)


## Llega a cada lugar, camina hasta cada salida y comprueba que el suelo sigue afuera.
func _lugares(a: int, b: int) -> void:
	var ids: Array = ShibuyaPlan.infos.keys()
	for id: String in ids.slice(a, b):
		var t0 := Time.get_ticks_msec()
		w.teleport(ShibuyaPlan.arrival(id))
		await _sec(0.5)
		print("    %s en %d ms" % [id, Time.get_ticks_msec() - t0])
		t(id + ": se está en el lugar", w.zone == id and w.shib.ward.id == id and w.walker.global_position.y > ShibuyaPlan.height(w.walker.global_position.x, w.walker.global_position.z) - 1.0)
		var malos := []
		for n: Array in Pais.nodos:
			if String(n[3]).get_slice("/", 0) != id:
				continue
			var p := Vector3(n[0], n[1], n[2])
			w.walker.hide_away(true)
			w.walker.global_position = p + Vector3.UP
			w.tierra.build_now(p)
			for x in 4:
				await get_tree().physics_frame
			var i0: int = Pais.nodos.find(n)
			var linea := PackedVector3Array()
			for x: Dictionary in Pais.tramos:      # 24 m por la ruta, hacia afuera
				if x.a == i0:
					linea.append_array(Pais.pts.slice(x.i0, int(x.i0) + 5))
				elif x.b == i0:
					linea.append_array(Pais.pts.slice(int(x.i1) - 4, int(x.i1) + 1))
			var wd: Ward = ShibuyaPlan.wards[id]
			var e: int = wd.data.names.find(String(n[3]).get_slice("/", 1))
			if e < 0:
				malos.append(String(n[3]) + " no está en el lugar")
				continue
			for x: Dictionary in wd.streets:      # y por la calle, hacia adentro
				if x.a == e:
					linea.append_array(x.pts.slice(0, 12))
				elif x.b == e:
					linea.append_array(x.pts.slice(maxi(x.pts.size() - 12, 0)))
			for q in linea:
				var y := _piso(q, 2.5, 4.0)
				if absf(q.x - p.x) + absf(q.z - p.z) < 40.0 and (not is_finite(y) or absf(y - q.y) > 0.6):
					malos.append("%s %s y=%.1f, a %.0f m, %s" % [n[3], q.round(), y - q.y, q.distance_to(p), "afuera" if ShibuyaPlan.zone(q) == "pais" else "adentro"] + ("" if is_finite(y) else " ¿piso %.1f, zona %s?" % [_piso(q, 60.0, 80.0) - q.y, w.zone]) + _que(q))
		t("%s: las salidas tienen piso a los dos lados %s" % [id, malos], malos.is_empty())


## Punto de la ruta a `n` pasos de la boca de la autopista.
func _mas_alla(id: String, n: int) -> Vector3:
	var b := Pais.boca(id)
	var t: Dictionary = Pais.tramos[b[3]]
	return Pais.pts[mini(int(t.i0) + n, t.i1) if int(b[4]) == 0 else maxi(int(t.i1) - n, t.i0)]


func _manejar(de: Vector3, a: Vector3, what: String, pasa: Array) -> void:
	w.teleport(de)
	await _sec(0.5)
	a.y = ShibuyaPlan.height(a.x, a.z) if ShibuyaPlan.here(a) else a.y
	var c := Cab.new()
	w.add_child(c)
	var l := ShibGraph._even(w.find_route(w.walker.global_position, a))
	print("    camino %.1f km" % (l.len / 1000.0))
	w.ride.cab = null
	var zonas := [w.zone]
	var u := 0.0
	var peor := 0.0
	var hueco := []
	var lentos := []
	var cuadro := Time.get_ticks_usec()
	w.walker.hide_away(true)
	while u < l.len:      # el jugador va sobre el camino a 30 m/s, como en un auto
		u += 0.5
		var x := ShibGraph.along(l, u)
		w.walker.global_position = x.origin + Vector3.UP * 0.4
		await get_tree().physics_frame
		var ahora := Time.get_ticks_usec()
		if ahora - cuadro > 60000:
			lentos.append([roundi(u), (ahora - cuadro) / 1000])
		cuadro = Time.get_ticks_usec()
		if w.zone != zonas[-1]:
			zonas.append(w.zone)
			print("    u=%.0f pasa a '%s' en %s" % [u, w.zone, x.origin])
		if int(u * 2.0) % 8 == 0 and u > 40.0 and u < l.len - 40.0:
			var y := _piso(x.origin, 2.5, 4.0)
			if not is_finite(y):
				hueco.append([roundi(u), x.origin.round()])
			else:
				peor = maxf(peor, absf(y - x.origin.y))
	print("    zonas %s, desnivel máximo %.2f, lentos (%d) %s" % [zonas, peor, lentos.size(), lentos.slice(0, 40)])
	t("%s: siempre hay piso %s" % [what, hueco.slice(0, 12)], hueco.is_empty())
	t("%s: pasa por %s" % [what, pasa], zonas == pasa)
	c.queue_free()


## Los lugares famosos: se llega caminando por sus senderos, sin huecos ni nada en el medio, y todo lo que se usa se alcanza.
func _sitios(a: int, b: int) -> void:
	for s: Dictionary in Pais.sitios.slice(a, b):
		var o := Vector3(s.o[0], s.o[1], s.o[2])
		w.teleport(o + Vector3(s.f[0], 0, s.f[1]) * 3.0 + Vector3.UP * 0.5)
		await _sec(0.6)
		var st: PaisSitio = w.tierra.sitios.hechos.get(s.id)
		t("%s: está armado y con nombre" % s.id, st != null and st.listo and Pais.sitio_en(o + Vector3(s.f[0], 0, s.f[1]) * 20.0).get("id", "") == s.id)
		if st == null:
			continue
		var sh := CapsuleShape3D.new()
		sh.radius = 0.28
		sh.height = 1.3
		var malos := []
		var pasos: Array = []
		for l: PackedVector3Array in st.sendas:
			for i in l.size():
				if i % 40 == 0:      # el piso del campo solo es firme cerca de donde se esta
					w.walker.hide_away(true)
					w.walker.global_position = l[i] + Vector3.UP
					w.tierra.build_now(l[i])
					for x in 3:
						await get_tree().physics_frame
				pasos.append(l[i])
				var y := _piso(l[i], 0.7, 1.2)
				if absf(y - l[i].y) > 0.36:
					malos.append("m %d: piso %.1f" % [i, y - l[i].y])
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = sh
				q.collision_mask = 1
				q.transform = Transform3D(Basis.IDENTITY, l[i] + Vector3.UP * 1.35)
				if not w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
					var h := l[i] - o
					malos.append("m %d tapado (%.0f, %.0f)" % [i, h.x * s.f[0] + h.z * s.f[1], -h.x * s.f[1] + h.z * s.f[0]])
		t("%s: senderos despejados %s" % [s.id, malos.slice(0, 14)], malos.is_empty())
		malos = []
		for c: Array in w.fixtures.values():
			for f: Dictionary in c:
				if PaisSitios.dist(s, f.pos) > float(s.a) + 60.0:
					continue
				w.walker.global_position = f.pos
				w.tierra.build_now(f.pos)
				for x in 2:
					await get_tree().physics_frame
				var y := _piso(f.pos, 1.6, 4.0)
				if absf(f.pos.y - y) > 2.6:
					malos.append("%s a %.1f del piso" % [f.text, f.pos.y - y])
				var ok := false
				for k in 12:      # hay donde pararse a su alcance
					var d := Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * (float(f.r) * 0.8)
					var yy := _piso(f.pos + d, 1.6, 4.0)
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = sh
					q.collision_mask = 1
					q.transform = Transform3D(Basis.IDENTITY, Vector3(f.pos.x + d.x, yy + 1.1, f.pos.z + d.z))
					ok = ok or absf(f.pos.y - yy) < 2.8 and w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
				if not ok:
					malos.append("%s sin lugar para pararse" % f.text)
		t("%s: todo se alcanza %s" % [s.id, malos], malos.is_empty())


## Desmayarse o ser detenido en cualquier lado lleva al puesto mas cercano, no a Ciudad Neon.
## Nada solido en medio de la calzada: rutas del campo y calles de los barrios a `radio` metros de cada aeropuerto (o de un sitio).
func _despejadas(id: String, radio: float) -> void:
	for s: Dictionary in Pais.sitios.filter(func(x: Dictionary) -> bool: return x.id == id if id != "" else Aeropuerto.es(x)):
		var o := Vector3(s.o[0], s.o[1], s.o[2])
		w.teleport(o + Vector3(s.f[0], 0, s.f[1]) * 3.0 + Vector3.UP * 0.5)
		await _sec(0.5)
		await _calzada(s.id, func(p: Vector3) -> bool: return Vector2(p.x - o.x, p.z - o.z).length() < radio)


## Lo mismo donde cada barrio se une con las rutas del campo: 70 m para cada lado.
func _bocas(a: int, b: int) -> void:
	for id: String in ShibuyaPlan.infos.keys().slice(a, b):
		w.teleport(ShibuyaPlan.arrival(id))
		await _sec(0.5)
		var l: Array = Pais.nodos.filter(func(n: Array) -> bool: return String(n[3]).get_slice("/", 0) == id)
		await _calzada("bocas de " + id, func(p: Vector3) -> bool: return l.any(func(n: Array) -> bool: return Vector2(p.x - n[0], p.z - n[2]).length() < 70.0))


func _calzada(nombre: String, cerca: Callable) -> void:
	var sh := BoxShape3D.new()
	w.walker.hide_away(true)
	var l := []      # [punto, rumbo, medio ancho, barrio]
	for k in Pais.pts.size() - 1:
		if Pais.pts[k].distance_to(Pais.pts[k + 1]) < 40.0 and cerca.call(Pais.pts[k]):
			for u: float in [0.0, 0.5]:
				l.append([Pais.pts[k].lerp(Pais.pts[k + 1], u), Pais.rumbo(k), Pais.med[k], "ruta"])
	for wd: Ward in ShibuyaPlan.wards.values():
		for x: Dictionary in wd.streets:
			for i in x.pts.size() - 1:
				if cerca.call(x.pts[i]):
					l.append([x.pts[i], (x.pts[i + 1] - x.pts[i]).normalized(), minf(float(x.get("w", 6.0)) * 0.5 - 0.3, 3.4), wd.id])
	l.sort_custom(func(a: Array, b: Array) -> bool: return Vector2i(floori(a[0].x / 128.0), floori(a[0].z / 128.0)) < Vector2i(floori(b[0].x / 128.0), floori(b[0].z / 128.0)))
	var malos := {}
	var visto := Vector3.INF
	for q: Array in l:
		var p: Vector3 = q[0]
		if p.distance_to(visto) > 90.0:
			visto = p
			w.walker.global_position = p + Vector3.UP
			w.tierra.build_now(p)
			for x in 3:
				await get_tree().physics_frame
		sh.size = Vector3(maxf(float(q[2]) * 2.0 - 2.4, 1.5), 1.5, 1.0)
		var y := _piso(p, 1.5, 3.0)
		var c := PhysicsShapeQueryParameters3D.new()
		c.shape = sh
		c.collision_mask = 1
		c.transform = Transform3D(Basis.looking_at(q[1], Vector3.UP), Vector3(p.x, (y if is_finite(y) and absf(y - p.y) < 1.0 else p.y) + 1.35, p.z))
		var ra: Vector3 = c.transform.basis.x * float(q[2]) * 0.6      # calle con caida al costado: la caja se inclina igual que el piso
		var yi := _piso(p - ra, 1.5, 3.0)
		var yd := _piso(p + ra, 1.5, 3.0)
		if is_finite(yi) and is_finite(yd) and absf(yd - yi) < ra.length() * 0.24:
			c.transform.basis = Basis(Vector3(ra.x * 2.0, yd - yi, ra.z * 2.0).normalized(), Vector3.UP, c.transform.basis.z).orthonormalized()
		for h: Dictionary in w.get_world_3d().direct_space_state.intersect_shape(c, 4):
			var ob: CollisionObject3D = h.collider
			if not ob is StaticBody3D:
				continue
			var clave := "%s #%d" % [ob.get_path().get_concatenated_names().right(50), h.shape]
			if malos.has(clave):
				malos[clave][1] += 1
				continue
			var on := ob.shape_owner_get_owner(ob.shape_find_owner(h.shape)) as CollisionShape3D
			var que := str(on.shape.size.snappedf(0.1)) if on.shape is BoxShape3D else on.shape.get_class()
			if on.shape is ConcavePolygonShape3D:
				que += " altos %s" % [range(-8, 9).map(func(u: int) -> float: return snappedf(_piso(c.transform * Vector3(u, 0.0, 0.0), 2.0, 4.0) - p.y, 0.1))]
				que += " toca %s" % [w.get_world_3d().direct_space_state.collide_shape(c, 6).map(func(v: Vector3) -> Vector3: return (c.transform.affine_inverse() * v).snappedf(0.1))]
				que += " desde arriba %s" % [range(-8, 9).map(func(u: int) -> float: return snappedf(_piso(c.transform * Vector3(u, 0.0, 0.0), 80.0, 84.0) - p.y, 0.1))]
			malos[clave] = ["%s en %s m=%.1f %s" % [q[3], p.round(), q[2], que], 1]
	for k: String in malos:
		print("    ", k, "  ", malos[k])
	t("%s: %d puntos de calle sin nada en el medio (%d tapados)" % [nombre, l.size(), malos.size()], l.size() > 5 and malos.is_empty())


func _hospital() -> void:
	var peor := [0.0, ""]
	for id: String in ShibuyaPlan.infos:
		var p := ShibuyaPlan.arrival(id)
		var v := CityPlan.refuge(p, ["hospital", "clinic", "pharmacy"])
		var c: Vector3 = Heat.station(p)[0]
		t("%s: %s a %.0f m, comisaría a %.0f m" % [id, v.name, v.out.distance_to(p), c.distance_to(p)], v.out.distance_to(p) < 1300.0 and c.distance_to(p) < 1300.0)
	for s: Dictionary in Pais.sitios:
		var p := Vector3(s.o[0], s.o[1], s.o[2])
		var v := CityPlan.refuge(p, ["hospital", "clinic", "pharmacy"])
		if v.out.distance_to(p) > peor[0]:
			peor = [v.out.distance_to(p), s.id]
	print("    el sitio famoso más alejado de un puesto: %s, %.0f m" % [peor[1], peor[0]])
	for id: String in ["kioto", "ginzan", "suwa"]:
		w.teleport(ShibuyaPlan.arrival(id))
		await _sec(1.0)
		w._on_fainted("Prueba.")
		await _sec(4.0)
		var q := w.walker.global_position
		t("%s: se despierta ahí mismo (%s), parado en el piso" % [id, w.zone], w.zone == id and absf(_piso(q) - q.y) < 0.4 and not w._busy_faint)
		w.heat.stars = 1
		await w.heat.bust()
		await _sec(1.0)
		q = w.walker.global_position
		t("%s: lo sueltan cerca (%s)" % [id, w.zone], w.zone == id and absf(_piso(q) - q.y) < 0.4)


## El GPS entre lugares que no estan en memoria: por las calles, sin cortar camino.
func _calles() -> void:
	var ids := ShibuyaPlan.wards.keys().filter(func(k: String) -> bool: return k != "pais")
	for i in ids.size():
		var a: Vector3 = ShibuyaPlan.arrival(ids[i])
		var b: Vector3 = ShibuyaPlan.arrival(ids[(i + 7) % ids.size()])
		var r := w.find_route(a, b)
		var cut := 0.0
		var at := Vector3.ZERO
		for k in range(1, r.size() - 2):
			if r[k].distance_to(r[k + 1]) > cut:
				cut = r[k].distance_to(r[k + 1])
				at = r[k]
		t("%s -> %s: %d puntos, salto de %.0f m en %s (%s)" % [ids[i], ids[(i + 7) % ids.size()], r.size(), cut, at, w.zone_of(at)], r.size() > 10 and cut < 40.0)

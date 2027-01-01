extends "res://tests/dev/fotografo.gd"
## Tomas de video de un lugar, cuadro por cuadro: los protagonistas caminan, corren o manejan por una calle del lugar y la camara viaja con ellos.
## ZONA=<lugar> [PRUEBA=1: solo tres cuadros por toma]  -- <carpeta> <archivo.json>      (con --fixed-fps 24)
## {n, zona, segs, hora, clima, calle: cual de las mas largas (0 la mas larga), s: 0 o 1 el sentido, desde: metros, corre: metros hacia la derecha del carril,
##  quien: [[id, derecha, adelante, gesto fijo o ""]], v: metros por segundo, auto: modelo, color, dos: [modelo, derecha, adelante, color],
##  cam/cam2: [derecha, alto, adelante] respecto del que va, mira/mira2: [derecha, alto, adelante], fov, fov2, quieta: la camara no lo sigue, gente: false sin multitud}
##  en: [x, z, rumbo] en metros del lugar en vez de calle: camina en linea recta desde ahi (arena, pasto, una plaza). ropa: {..} se suma al aspecto de todos (a_body, a_hair, hair...).
##  playa: [x, metros hacia el agua desde la costa, rumbo], lo mismo sobre la arena.
##  PARADO=1: cuadro vertical; los campos "fov_p" y "cam_p"/"cam2_p" valen solo ahi
const FPS := 24.0
var _e: Array = []


## El piso que se pisa: la vereda esta mas alta que el terreno.
func _piso(p: Vector3) -> float:
	var y: float = z.ward.height(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.9, p.z), Vector3(p.x, y - 0.6, p.z), 1)
	var c := get_world_3d().direct_space_state.intersect_ray(q)
	return c.position.y if c else y + 0.02


func _saca(ruta: String, f: Dictionary, _p: Vector3) -> void:
	for n: Node in extra: n.queue_free()
	extra.clear()
	if _e.is_empty():
		for i in z.graph.edges.size():
			if z.graph.edges[i].main: _e.append([z.graph.path(i, 0, 0).len, i])
		_e.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for i in mini(8, _e.size()): print("#calle %d: %.0f m" % [i, _e[i][0]])
	var via: Dictionary = z.graph.path(_e[int(f.get("calle", 0)) % _e.size()][1], int(f.get("s", 0)), 0)
	var u0: float = f.get("desde", 20.0)
	var hora: float = f.get("hora", 15.0)
	var parado := OS.has_environment("PARADO")
	for k: String in ["cam", "cam2", "mira", "mira2", "fov", "fov2"]:
		if parado and f.has(k + "_p"): f[k] = f[k + "_p"]
	if f.has("playa"): f.en = [f.playa[0], Playa.costa(z.ward)[int((float(f.playa[0]) + 480.0) / Playa.PASO)] + float(f.playa[1]), f.playa[2]]
	var donde := func(u: float, d := 0.0) -> Transform3D:
		var t := ShibGraph.along(via, u) if not f.has("en") else Transform3D(Basis(Vector3.UP, -deg_to_rad(float(f.en[2]))), z.ward.at(float(f.en[0]), float(f.en[1]), 0.0)).translated_local(Vector3.FORWARD * (u - float(f.get("desde", 20.0))))
		t.origin += t.basis.x * (float(f.get("corre", 0.0)) + d)
		if not f.has("auto"): t.origin.y = _piso(t.origin)
		return t
	var p: Vector3 = donde.call(u0).origin
	s.snap(hora, f.get("clima", "clear"))
	z.wet(s.wetness); z.world_hour(hora); z.noche = s.night
	Life.s.minutes = hora * 60.0
	var v: float = f.get("v", 1.5)
	var autos: Array = []
	for a: Array in ([[f.auto, 0.0, 0.0, f.get("color", "")]] + f.get("dos", []) if f.has("auto") else []):
		var w := VehicleVisual.new(); add_child(w); extra.append(w)
		var cf := VehicleRegistry.config(a[0])
		w.setup(cf, {"paint": a[3]} if a[3] != "" else {})
		w.set_headlights(s.night > 0.4, false)
		autos.append([w, float(a[1]), float(a[2]), 0.0, 0.0, cf])
	var frente := SpotLight3D.new()      # de noche, un reflector suave que acompaña: se ven las caras
	frente.light_color = Color(f.get("luz", "ffe2c4")); frente.light_energy = float(f.get("relleno", 2.2)) * s.night
	frente.spot_range = 9.0; frente.spot_angle = 38.0; frente.visible = s.night > 0.1
	add_child(frente); extra.append(frente)
	var gente: Array = []
	for q: Array in f.get("quien", []):
		var h := _quien(q[0], f.get("ropa", {}))
		if not autos.is_empty():
			extra.erase(h); remove_child(h)
			(autos[gente.size()][0] as VehicleVisual).seat_driver(h)
		else:
			Vuelo.en(h)
			if String(q[3]) != "": h.play(q[3], 1.0, 0.0)
			var r := Rostro.en(h)
			if r: r.poner(q[4] if q.size() > 4 else "feliz", 1.0, 0.1)
		gente.append([h, float(q[1]), float(q[2]), String(q[3]), NAN])
	z.load_around(p)
	if f.get("gente", true):
		z.folk.prime(p, float(s.state.rain)); z.paseadores.llena(p, float(s.state.rain))
	var n := int(float(f.segs) * FPS)
	var prueba := OS.has_environment("PRUEBA")
	var v3 := func(k: String, o: Array) -> Vector3: return Vector3(f.get(k, o)[0], f.get(k, o)[1], -f.get(k, o)[2])
	var c0: Vector3 = v3.call("cam", [0.6, 1.4, 3.4]); var c1: Vector3 = v3.call("cam2", f.get("cam", [0.6, 1.4, 3.4]))
	var m0: Vector3 = v3.call("mira", [0, 1.15, 0]); var m1: Vector3 = v3.call("mira2", f.get("mira", [0, 1.15, 0]))
	DirAccess.make_dir_recursive_absolute(ruta.trim_suffix(".jpg"))
	var pre := 30
	var suave := Vector3.ZERO
	for i in n + pre:
		var u := u0 + v * (i - pre) / FPS
		var t: Transform3D = donde.call(u)
		suave = -t.basis.z if i == 0 else suave.lerp(-t.basis.z, 0.18).normalized()
		for g: Array in gente:
			if autos.is_empty():
				var h: Human = g[0]
				var k: Transform3D = donde.call(u + g[2], g[1])
				for o: Array in gente: k.origin.y = maxf(k.origin.y, (donde.call(u + o[2], o[1]) as Transform3D).origin.y)      # los que van juntos pisan a la misma altura: no toda vereda tiene choque
				g[4] = k.origin.y if is_nan(g[4]) else lerpf(g[4], k.origin.y, 0.3)
				k.origin.y = g[4]
				h.global_transform = Transform3D(Basis.looking_at(-k.basis.z.slide(Vector3.UP).normalized(), Vector3.UP), k.origin)
				if g[3] == "": h.locomote(v)
		for a: Array in autos:
			var w: VehicleVisual = a[0]
			var k: Transform3D = donde.call(u + a[2], a[1])
			var b: float = a[5].wheelbase() * 0.5
			var ya := _piso(k.origin - k.basis.z * b); var yb := _piso(k.origin + k.basis.z * b)
			var q := Basis.looking_at(-k.basis.z.slide(Vector3.UP).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, atan2(ya - yb, b * 2.0))
			if not a[5].two_wheels: q = q * Basis(Vector3.BACK, atan2(_piso(k.origin + k.basis.x * 0.8) - _piso(k.origin - k.basis.x * 0.8), 1.6))      # y se ladea con la calle
			w.global_transform = Transform3D(q, Vector3(k.origin.x, (ya + yb) * 0.5, k.origin.z))
			a[3] += v / FPS / 0.33
			for r in w.wheels.size(): w.pose_wheel(r, 0.0, 0.0, a[3])
		var x := clampf(float(i - pre) / maxf(n - 1, 1), 0.0, 1.0)
		x = lerpf(x, smoothstep(0.0, 1.0, x), 0.4)
		var base := Transform3D(Basis.looking_at(suave.slide(Vector3.UP).normalized(), Vector3.UP), t.origin)
		if f.has("auto"): base.origin.y = _piso(t.origin)
		if f.get("quieta", false): base = Transform3D(Basis.looking_at((-(donde.call(u0) as Transform3D).basis.z).slide(Vector3.UP).normalized(), Vector3.UP), donde.call(u0).origin)
		var ojo := base * c0.lerp(c1, x)
		ojo.y = maxf(ojo.y, _piso(ojo) + 0.25)
		cam.fov = lerpf(f.get("fov", 40.0), f.get("fov2", f.get("fov", 40.0)), x)
		cam.look_at_from_position(ojo, (base if not f.get("sigue", false) else Transform3D(base.basis, t.origin)) * m0.lerp(m1, x))
		s.spot = ojo
		var fm: Vector3 = base * (Vector3(signf(m0.x - c0.x + 0.01) * 1.6, 2.3, c0.z))
		if fm.distance_to(t.origin) > 0.5: frente.look_at_from_position(fm, t.origin + Vector3.UP * 1.1)
		reloj += 1.0 / FPS
		z.tick(1.0 / FPS, reloj, t.origin, float(s.state.rain))
		s.follow(cam.global_transform, Vector3.ZERO, t.origin)
		var va := i >= pre and (not prueba or (i - pre) in [0, n / 2, n - 1])
		RenderingServer.render_loop_enabled = va or i > pre - 3 and not prueba or i == pre - 1
		await get_tree().process_frame
		if va:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [ruta.trim_suffix(".jpg"), i - pre], 0.96)
	RenderingServer.render_loop_enabled = false
	print("#toma ", f.n, " ", n, " ", Time.get_ticks_msec())

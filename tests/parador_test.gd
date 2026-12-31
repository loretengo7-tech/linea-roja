extends Node3D
## Los doce paradores: el campo no asoma por la playa, se entra y se sale sin escalon, se camina hasta cada cosa y se usa.
var ok := 0
var mal := 0
var pp := -INF
var ps := 0.0

func t(que: String, vale: bool, dato: Variant = "") -> void:
	if vale: ok += 1
	else:
		mal += 1
		print("FALLA ", que, " ", dato)


func _ready() -> void:
	Life.new_game(3, {"name": "Prueba", "surname": "", "look": Look.default_look("f")}, "libre")
	Pais.ensure()
	t("hay doce", Paradores.lista.size() == 12, Paradores.lista.size())
	if "campo" in OS.get_cmdline_user_args():      # aparte, para que cada parte sea corta
		await _campo()
		print("RESULTADO parador campo: %d bien, %d mal" % [ok, mal])
		get_tree().quit()
		return
	var esp := get_world_3d().direct_space_state
	var lento := {}
	for s: Dictionary in Paradores.lista:
		var m := Paradores.marco(s)
		var p := Parador.new()
		p.sitio = s
		add_child(p)
		await p.armar()
		for k: String in p.tardo: lento[k] = maxi(lento.get(k, 0), 0 if s.id == "parador_0" else p.tardo[k])
		await get_tree().physics_frame
		await get_tree().physics_frame
		var peor := -INF
		for u in range(-27, 28, 3):
			for v in range(6, 35, 4):
				var q := m * Vector3(u, 0, -v)
				peor = maxf(peor, Pais.height(q.x, q.z) - m.origin.y - float(s.s) * u)
		t(s.id + ": el campo queda abajo de la playa", peor < -0.12, peor)
		var salto := 0.0
		var hueco := 0
		for u: float in [-18.0, -15.0, 19.0, 22.0]:      # por donde entran y salen los autos
			var antes := INF
			for i in 60:
				var q := m * Vector3(u, 0, 2.0 - i * 0.25)
				var r := Pais.ruta(q.x, q.z)
				var y := r.y if r.x < Pais.ANCHO else INF
				var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 3.0, q + Vector3.DOWN * 2.0, 1))
				if not h.is_empty(): y = maxf(y, h.position.y) if y < INF else float(h.position.y)
				if y == INF: hueco += 1
				elif antes < INF: salto = maxf(salto, absf(y - antes))
				antes = y
		pp = maxf(pp, peor)
		ps = maxf(ps, salto)
		t(s.id + ": se entra sin escalon", salto < 0.07 and hueco == 0, [salto, hueco])
		var mal_p := 0
		for k in range(0, Pais.pts.size(), 1):
			if Vector2(Pais.pts[k].x - s.o[0], Pais.pts[k].z - s.o[2]).length() < 60.0:
				var q := PaisDetalle._poste(k)
				if q.is_finite() and Paradores.frente(q.x, q.z): mal_p += 1
		t(s.id + ": sin postes en la entrada", mal_p == 0, mal_p)
		var caja := CapsuleShape3D.new()
		caja.radius = 0.28
		caja.height = 1.5
		for f: Array in Parador.puntos_de_uso(s):      # al lado de cada cosa tiene que haber donde pararse
			var libre := false
			for g in 16:
				var q: Vector3 = f[0] + Vector3(cos(g * TAU / 16), 0, sin(g * TAU / 16)) * minf(float(f[4]) * 0.8, 1.6)
				var c := PhysicsShapeQueryParameters3D.new()
				c.shape = caja
				c.transform.origin = q + Vector3.UP * 0.12
				if esp.intersect_shape(c, 1).is_empty(): libre = true
			t(s.id + ": se llega a «" + String(f[1]) + "»", libre)
		var c2 := PhysicsShapeQueryParameters3D.new()      # la puerta del mercado
		c2.shape = caja
		for k in 9:
			c2.transform.origin = m * Vector3(Parador.PUERTA.x, float(s.s) * Parador.PUERTA.x + 1.1, -17.0 - k * 0.5)
			t(s.id + ": se pasa por la puerta", esp.intersect_shape(c2, 1).is_empty(), k)
		p.free()
	print("campo contra playa %.3f m, escalon mas grande %.3f m" % [pp, ps])
	print("lo mas lento de cada parte (us): ", lento)
	print("RESULTADO parador: %d bien, %d mal" % [ok, mal])
	get_tree().quit()


## Se siembra el campo de alrededor igual que en el juego y se busca que nada (casas, arboles, postes, rejas de arroz) quede en la playa.
func _campo() -> void:
	var d := PaisDetalle.new()
	d.preparar()
	for s: Dictionary in Paradores.lista:
		var dentro := {}
		var c := Vector2(floorf(float(s.o[0]) / 128.0), floorf(float(s.o[2]) / 128.0))
		for j in range(-1, 2):
			for i in range(-1, 2):
				var r := Rect2((c + Vector2(i, j)) * 128.0, Vector2.ONE * 128.0)
				if not r.grow(45.0).has_point(Vector2(s.o[0], s.o[2])): continue
				var e := {}
				d.sembrar(r, 0, e)
				_busca(e, r.position, dentro)
		t(s.id + ": nada del campo en la playa", dentro.is_empty(), dentro)
		await get_tree().process_frame


func _busca(v: Variant, o: Vector2, dentro: Dictionary, id := "") -> void:
	if v is Dictionary:
		for k: Variant in v: _busca(v[k], o, dentro, str(k))
	elif v is Array:
		for q: Variant in v: _busca(q, o, dentro, id)
	elif v is PackedFloat32Array and v.size() % 16 == 0:
		for k in range(0, v.size(), 16):
			if Paradores.frente(o.x + v[k + 3], o.y + v[k + 11], 1.0): dentro[id] = dentro.get(id, 0) + 1

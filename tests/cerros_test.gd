extends Node
## Ningun avion toca un cerro: todas las rutas en los dos sentidos, con las puntas de las alas, la nariz, la cola y la inclinacion al
## doblar, contra el relieve y contra las mallas gruesas que se ven mientras se arma el terreno. Tambien el que sale y llega en cada aeropuerto.
## godot --headless --path . res://tests/cerros_test.tscn

const MINIMO := [1.0, 12.0, 45.0, 55.0]      ## metros libres a menos de 300, 700 y 1500 m de la pista, y en el resto
var bien := 0
var mal := 0


func t(n: String, ok: bool) -> void:
	if ok: bien += 1
	else:
		mal += 1
		print("  MAL ", n)


func _ready() -> void:
	ShibuyaPlan.ensure()
	Pais.ensure()
	CityPlan.ensure()
	var caja: AABB = Models.avion(["cuerpo", "alas"]).mesh.get_aabb()
	var ids := [""] + Aeropuerto.lista().map(func(s: Dictionary) -> String: return s.id)
	for a: String in ids:
		for b: String in ids:
			if a != b: _ruta(a, b, caja)
	for s: Dictionary in Aeropuerto.lista():
		_de_tierra(s)
	print("RESULTADO cerros: %d bien, %d mal" % [bien, mal])
	get_tree().quit(1 if mal else 0)


func _ruta(a: String, b: String, caja: AABB) -> void:
	var v := AirRide.trazar(a, b)
	var libre := [INF, INF, INF, INF]
	var s := float(v.despega) + 60.0
	var gira := 0.0
	while s < float(v.toca) - 60.0:
		var p := _pt(v, s)
		var d := (_pt(v, s + 24.0) - _pt(v, s - 24.0)).normalized()
		var l := _pt(v, s + 160.0) - p
		gira = lerpf(gira, clampf(angle_difference(atan2(-d.x, -d.z), atan2(-l.x, -l.z)) * 1.7, -0.36, 0.36), 0.2)
		var m := Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.RIGHT, asin(clampf(d.y, -0.5, 0.5))) * Basis(Vector3.BACK, gira), p)
		var z := minf(s - float(v.despega) if a != "" else 9999.0, float(v.toca) - s if b != "" else 9999.0)
		var k := 0 if z < 300.0 else 1 if z < 700.0 else 2 if z < 1500.0 else 3
		for o: Vector3 in [Vector3.ZERO, Vector3(caja.position.x, 2, 2), Vector3(caja.end.x, 2, 2), Vector3(0, 1, caja.end.z), Vector3(0, 1, caja.position.z)]:
			var w := m * o
			libre[k] = minf(libre[k], w.y - _suelo(w.x, w.z))
		s += 20.0
	for k in 4:
		t("%s a %s: %.0f m libres en la franja %d" % [AirRide.nombre(a), AirRide.nombre(b), libre[k], k], libre[k] >= MINIMO[k])


## El que se ve despegar y aterrizar desde el aeropuerto, por la punta de la pista que usa.
func _de_tierra(s: Dictionary) -> void:
	var m := Aeropuerto.marco(s)
	var usa := Aeropuerto.lados(m)
	for sale: bool in [true, false]:
		var peor := INF
		for i in 140:
			var e := Aeropuerto.vuelo_de_tierra(i * 0.25 if sale else 50.0 + i * 0.25, usa)
			if e.origin.y < 6.0: continue
			for w: float in [-26.0, 0.0, 26.0]:
				var q := m * (e * Vector3(w, 0, 0))
				peor = minf(peor, q.y - _suelo(q.x, q.z))
		t("%s, el avion que %s: %.0f m libres" % [s.id, "sale" if sale else "llega", peor], peor > 1.0)


func _pt(v: Dictionary, s: float) -> Vector3:
	var p: Vector3 = v.p.sample_baked(clampf(s, 0.0, v.largo), true)
	var k := clampf(s / 20.0, 0.0, v.y.size() - 1.001)
	p.y = lerpf(v.y[int(k)], v.y[int(k) + 1], k - int(k))
	return p


## El suelo como se dibuja: tambien con las mallas gruesas que quedan a la vista mientras el telefono termina de armar las finas.
var _alt := {}
func _suelo(x: float, z: float) -> float:
	var h := AirRide.relieve(x, z)
	if Pais.en_neon(x, z): return h
	for st: float in [8.0, 16.0, 32.0]:
		var i := floorf((x - Pais.x0) / st)
		var j := floorf((z - Pais.z0) / st)
		var fx := (x - Pais.x0) / st - i
		var fz := (z - Pais.z0) / st - j
		var a := _vert(i, j, st)
		var b := _vert(i + 1, j, st)
		var c := _vert(i, j + 1, st)
		var d := _vert(i + 1, j + 1, st)
		var y := 0.0
		if int(i + j) % 2 == 0: y = a + (b - a) * fx + (c - a) * fz if fx + fz < 1.0 else d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)
		else: y = a + (b - a) * fx + (d - b) * fz if fx > fz else a + (d - c) * fx + (c - a) * fz
		h = maxf(h, y)
	return h


func _vert(i: float, j: float, st: float) -> float:
	var k := Vector3(i, j, st)
	if not _alt.has(k): _alt[k] = Pais.height(Pais.x0 + i * st, Pais.z0 + j * st, st)
	return _alt[k]

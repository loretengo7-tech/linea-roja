extends SceneTree
## Busca donde entra un parador de ruta: casi recta y llana, sin agua ni pueblos ni sitios famosos al lado. Escribe assets/pais/paradores.json.
## godot --headless --path . -s tools/pais/paradores.gd
const ANCHO := 27.0
const FONDO := 34.0
const NOMBRES := [["Kaze no Eki", "風の駅"], ["Yamabiko", "山びこ"], ["Shiosai", "潮騒"], ["Hidamari", "陽だまり"], ["Komorebi", "木もれび"], ["Tsubame", "つばめ"], ["Asagiri", "朝霧"], ["Hotaru", "ほたる"],
	["Inaho", "稲穂"], ["Minamo", "水面"], ["Tanpopo", "たんぽぽ"], ["Yūyake", "夕焼け"], ["Kogarashi", "木枯らし"], ["Hoshizora", "星空"]]


func _init() -> void:
	Pais.ensure()
	var cand := []
	for t: Dictionary in Pais.tramos:
		if Pais.largo[t.i1] < 900.0: continue
		var i: int = t.i0 + 8
		while i < t.i1 - 8:
			for l: float in [-1.0, 1.0]:
				var c := _mira(i, l)
				if not c.is_empty():
					c["n0"] = t.n
					cand.append(c)
			i += 4
	print("candidatos ", cand.size(), " no ", no)
	cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.k < b.k)
	var va := []
	for c: Dictionary in cand:
		if va.size() >= NOMBRES.size(): break
		if va.any(func(o: Dictionary) -> bool: return Vector2(o.o[0], o.o[2]).distance_to(Vector2(c.o[0], c.o[2])) < 2600.0 or va.filter(func(q: Dictionary) -> bool: return q.n0 == c.n0).size() >= 2): continue
		va.append(c)
	va.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.o[2] > b.o[2])
	var out := []
	for i in va.size():
		var c: Dictionary = va[i]
		print("%-26s %s  costo %.2f" % [c.n0, c.o, c.k])
		out.append({"id": "parador_%d" % i, "n": NOMBRES[i][0], "jp": NOMBRES[i][1], "ruta": c.n0, "o": c.o, "f": c.f, "s": c.s})
	var f := FileAccess.open("res://assets/pais/paradores.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "", false))
	quit()


## Lado `l` de la ruta en el punto i: {} si no entra.
func _mira(i: int, l: float) -> Dictionary:
	var c := Pais.pts[i]
	if Pais.pte[i] or Pais.ver[i] > 0.0 or absf(Pais.med[i] - Pais.ANCHO) > 0.05: return _no(1)
	var d := Pais.rumbo(i) * Vector3(1, 0, 1)
	d = d.normalized()
	var a := Vector3(-d.z, 0, d.x) * l      # hacia afuera de la ruta
	var x := Vector3.UP.cross(-a)
	var o := c + a * Pais.ANCHO
	var h := []
	for u: float in [-ANCHO, -ANCHO * 0.5, 0.0, ANCHO * 0.5, ANCHO]:      # la ruta tiene que ser recta y sin puentes
		var q := o + x * u
		var r := Pais.ruta(q.x, q.z)
		if r.z < 0 or absf(r.x - Pais.ANCHO) > 2.2 or Pais.pte[int(r.z)] or Pais.pin[int(r.z)] < 1.0: return _no(2)
		h.append(r.y)
	var s: float = (h[4] - h[0]) / (ANCHO * 2.0)
	if absf(s) > 0.02: return _no(3)
	for k in 5:
		if absf(h[k] - (h[2] + s * ANCHO * (k - 2) * 0.5)) > 0.2: return _no(4)
	if Pais.placa(o.x, o.z, 420.0) != null or Pais.en_neon(o.x, o.z): return _no(5)
	for e: Dictionary in Pais.sitios:
		if Vector2(o.x, o.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.z), Vector2(e.o[0], e.o[2]), Vector2(e.o[0], e.o[2]) + Vector2(e.f[0], e.f[1]) * float(e.l))) < 420.0: return _no(6)
	var sube := 0.0
	var baja := 0.0
	for v in range(0, int(FONDO) + 9, 6):
		for w in range(-30, 31, 6):
			var q := o + x * float(w) + a * float(v)
			if Pais.hay_agua(q.x, q.z) or not Pais.libre(q.x, q.z) or Pais.agua_en(q.x, q.z) > -900.0: return _no(7)
			if v > 0 and Pais.ruta(q.x, q.z).x < Pais.ANCHO + float(v) - 4.0: return _no(8)      # otra ruta cruza por atras
			var y: float = Pais.height(q.x, q.z) - (h[2] + s * float(w))
			sube = maxf(sube, y)
			baja = minf(baja, y)
	if sube > 3.2 or baja < -2.6: return _no(9)
	return {"o": [snappedf(o.x, 0.01), snappedf(h[2], 0.001), snappedf(o.z, 0.01)], "f": [snappedf(a.x, 0.0001), snappedf(a.z, 0.0001)], "s": snappedf(s, 0.00001), "k": maxf(-baja, sube) + absf(s) * 90.0}


var no := {}
func _no(k: int) -> Dictionary:      # por que se descarta cada punto
	no[k] = no.get(k, 0) + 1
	return {}

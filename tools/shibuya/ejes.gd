extends SceneTree
## Avenidas con cantero al medio: el eje de la calle se trazo aparte del dibujo del suelo y zigzagueaba hasta 4 m alrededor del pasto, con las rayas cruzandolo.
## Centra el eje en el cantero (o isla) de verdad y repinta carriles, bordes y flechas. No toca mallas.res: guarda las piezas de suelo en assets/<barrio>/rayas.res
## y el eje nuevo en un json que ejes.py pasa a plano.json. Se puede correr otra vez sin que se corra nada.
##   godot --headless --path . -s tools/shibuya/ejes.gd -- <salida.json> [barrio ...] ; python3 tools/shibuya/ejes.py <salida.json>
const CELDA := 4.0
const LIBRE := ["shibuya/e_ms", "tokio/e_dm", "tokio/e_hs"]      # puntas sin ruta vieja enganchada: pueden correrse
const TORCIDA := {"akihabara/e_nn": 18, "akihabara/e_cn": 15, "akihabara/e_sn": 15, "akihabara/e_ge": 24, "tokio/e_de": 10}      # la punta se desviaba del asfalto: cuantos puntos se enderezan
var tri := []          ## [a, b, c, tipo, pieza]
var caja := {}         ## celda -> indices de tri
var pinta := {}        ## pieza -> [[v, tipo], ...]


func _init() -> void:
	ShibuyaPlan.ensure()
	var arg := OS.get_cmdline_user_args()
	var sale := {}
	for id: String in ShibuyaPlan.wards:
		if id not in (arg.slice(1) if arg.size() > 1 else PackedStringArray(["shibuya", "akihabara", "tokio"])) or not ResourceLoader.exists("res://assets/%s/mallas.res" % id):
			continue
		var w: Ward = ShibuyaPlan.wards[id]
		w.build_streets()
		var pack: Resource = load("res://assets/%s/mallas.res" % id)
		_lee(pack)
		var hechas := {}
		for i in w.data.edges.size():
			var e: Dictionary = w.data.edges[i]
			var pu := _punta(e, id, w.data.names)
			if not pu.is_empty():
				hechas[i] = pu
				print("%s %s-%s %s: punta enderezada, se corre %.1f m" % [id, w.data.names[e.a], w.data.names[e.b], w.streets[i].name, pu.max])
				continue
			if not e.main or float(e.get("med", 0.0)) > 0.0 or float(e.w) < 16.0 or e.p.size() < 24:
				continue
			var q := _calle(e, id, w.data.names)
			if not q.is_empty():
				hechas[i] = q
				print("%s %s-%s %s: eje corrido hasta %.1f m, cantero en %d de %d" % [id, w.data.names[e.a], w.data.names[e.b], w.streets[i].name, q.max, q.con, e.p.size()])
		if hechas.is_empty():
			continue
		var o: Resource = load("res://src/shibuya/shib_pack.gd").new()
		pinta = {}
		saca = {}
		var borra := {}
		for i: int in hechas:
			_borra(w.data.edges[i], hechas[i], borra)
		for i: int in hechas:
			_salida(w.data.edges[i], hechas[i], id, w.data.names, borra)
			_rayas(w.data.edges[i], hechas[i])
		for k: String in pack.parts:
			if borra.has(k) or pinta.has(k) or saca.has(k):
				o.parts[k] = _pieza(pack.parts[k], borra.get(k, {}), pinta.get(k, []), saca.get(k, {}))
		print("listo ", id, " ", o.parts.size(), " piezas ", error_string(ResourceSaver.save(o, "res://assets/%s/rayas.res" % id, ResourceSaver.FLAG_COMPRESS)))
		sale[id] = {}
		for i: int in hechas:
			sale[id][str(i)] = {"p": hechas[i].p.map(func(v: Vector2) -> Array: return [v.x, v.y]), "l": hechas[i].l, "r": hechas[i].r, "a": e_libre(id, w, i, "a"), "b": e_libre(id, w, i, "b")}
	FileAccess.open(arg[0], FileAccess.WRITE).store_string(JSON.stringify(sale))
	quit()


func e_libre(id: String, w: Ward, i: int, q: String) -> bool:
	return id + "/" + String(w.data.names[int(w.data.edges[i][q])]) in LIBRE + TORCIDA.keys()


func _lee(pack: Resource) -> void:
	tri = []
	caja = {}
	for k: String in pack.parts:
		if not k.begins_with("suelo"):
			continue
		var a: Array = (pack.parts[k] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, x.size(), 3):
			if n[x[i]].y < 0.6:
				continue
			var t := [v[x[i]], v[x[i + 1]], v[x[i + 2]], int(u[x[i]].x + 0.5), k, i]
			var m := tri.size()
			tri.append(t)
			for j in range(floori(minf(t[0].z, minf(t[1].z, t[2].z)) / CELDA), floori(maxf(t[0].z, maxf(t[1].z, t[2].z)) / CELDA) + 1):
				for h in range(floori(minf(t[0].x, minf(t[1].x, t[2].x)) / CELDA), floori(maxf(t[0].x, maxf(t[1].x, t[2].x)) / CELDA) + 1):
					var c := Vector2i(h, j)
					if not caja.has(c): caja[c] = PackedInt32Array()
					caja[c].append(m)


## Lo de mas arriba en ese punto: [alto, tipo, pieza] o [].
func _suelo(p: Vector2) -> Array:
	var o := []
	for m: int in caja.get(Vector2i(floori(p.x / CELDA), floori(p.y / CELDA)), PackedInt32Array()):
		var t: Array = tri[m]
		var a := Vector2(t[0].x, t[0].z)
		var ab := Vector2(t[1].x, t[1].z) - a
		var ac := Vector2(t[2].x, t[2].z) - a
		var d := ab.cross(ac)
		if absf(d) < 0.000001:
			continue
		var q := p - a
		var u := q.cross(ac) / d
		var v := ab.cross(q) / d
		if u < -0.002 or v < -0.002 or u + v > 1.002:
			continue
		var y: float = t[0].y + (t[1].y - t[0].y) * u + (t[2].y - t[0].y) * v
		if o.is_empty() or y > o[0]:
			o = [y, t[3], t[4]]
	return o


static func _rumbo(p: Array, i: int) -> Vector2:
	return (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()


## Centro de la franja que no es calzada, cerca del eje; INF si no hay.
func _cantero(c: Vector2, d: Vector2, medio: float) -> float:
	var r := Vector2(-d.y, d.x)
	var mejor := INF
	var ini := INF
	var lat := -medio + 2.5
	while lat <= medio - 2.4:
		var s := _suelo(c + r * lat)
		var isla: bool = not s.is_empty() and s[1] in [2, 3, 4, 6, 14, 28]
		if isla and ini == INF: ini = lat
		if (not isla or lat > medio - 2.6) and ini != INF:
			var an := lat - ini
			var m := (ini + lat) * 0.5 - 0.1
			if an > 0.3 and an < 7.0 and ini > -medio + 2.6 and lat < medio - 2.6 and absf(m) < absf(mejor): mejor = m
			ini = INF
		lat += 0.2
	return mejor


static func _alisa(v: Array, radio: int) -> Array:
	var o := []
	for i in v.size():
		var s := 0.0
		var t := 0.0
		for k in range(-radio, radio + 1):
			var g := exp(-2.0 * k * k / float(radio * radio))
			s += float(v[clampi(i + k, 0, v.size() - 1)]) * g
			t += g
		o.append(s / t)
	return o


## El eje centrado: {p, l, r, m (hay cantero en el punto), max, con}, o {} si la calle no tiene.
func _calle(e: Dictionary, id: String, nombres: Array) -> Dictionary:
	var p: Array = e.p.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
	var n := p.size()
	var medio := float(e.w) * 0.5
	var total: Array = []
	total.resize(n)
	total.fill(0.0)
	var hay := []
	for vuelta in 3:
		var c := []
		for i in n:
			var x := _cantero(p[i], _rumbo(p, i), medio)
			c.append(x if absf(x + total[i]) < 5.0 else INF)
		var ok := []      # sin los que saltan respecto de sus vecinos
		for i in n:
			var ve := []
			for k in range(maxi(i - 6, 0), mini(i + 7, n)):
				if c[k] != INF: ve.append(c[k])
			ve.sort()
			ok.append(c[i] != INF and ve.size() >= 5 and absf(c[i] - ve[ve.size() / 2]) < 1.0)
		if vuelta == 0 and ok.count(true) < maxi(14, int(n * 0.35)):
			return {}
		hay = ok
		var of := []
		for i in n:
			var a := i
			while a >= 0 and not ok[a]: a -= 1
			var b := i
			while b < n and not ok[b]: b += 1
			if a < 0 and b >= n: of.append(0.0)
			elif a < 0: of.append(c[b])
			elif b >= n: of.append(c[a])
			elif a == b: of.append(c[i])
			elif b - a > 20: of.append(c[a] * smoothstep(12.0, 0.0, i - a) + c[b] * smoothstep(12.0, 0.0, b - i))      # sin cantero un buen rato: vuelve al medio
			else: of.append(lerpf(c[a], c[b], float(i - a) / (b - a)))
		of = _alisa(of, 5)
		for i in n:      # en los cruces la punta no se mueve
			var s0 := 1.0 if id + "/" + String(nombres[int(e.a)]) in LIBRE else smoothstep(0.0, maxf(float(e.ini), 16.0), i * 2.0)
			var s1 := 1.0 if id + "/" + String(nombres[int(e.b)]) in LIBRE else smoothstep(0.0, maxf(float(e.fin), 16.0), (n - 1 - i) * 2.0)
			of[i] = clampf(of[i], -5.0, 5.0) * s0 * s1
		var q := []
		for i in n:
			var d := _rumbo(p, i)
			q.append(p[i] + Vector2(-d.y, d.x) * of[i])
			total[i] += of[i]
		var fx := _alisa(q.map(func(v: Vector2) -> float: return v.x), 3)
		var fy := _alisa(q.map(func(v: Vector2) -> float: return v.y), 3)
		for i in range(3, n - 3): q[i] = Vector2(fx[i], fy[i])
		p = q
	for fin in 2:      # punta abierta: donde se acaba el cantero sigue derecho
		if id + "/" + String(nombres[int(e.b if fin else e.a)]) not in LIBRE:
			continue
		var j := n - 1
		while j > 20 and not hay[(j if fin else n - 1 - j)]: j -= 1
		j -= 3
		var q := p.duplicate()
		if not fin: q.reverse()
		var d: Vector2 = (q[j] - q[j - 12]).normalized()
		for i in range(j + 1, n):
			var x: Vector2 = q[j] + d * 2.0 * (i - j)
			var i0 := i if fin else n - 1 - i
			var c := _rumbo(p, i0)
			total[i0] += (x - q[i]).dot(Vector2(-c.y, c.x))
			q[i] = x
		if not fin: q.reverse()
		p = q
	var l := []
	var r := []
	var mx := 0.0
	for i in n:
		mx = maxf(mx, absf(total[i]))
		l.append(snappedf(maxf(float(e.l[i]) + total[i], 1.0), 0.1) if float(e.l[i]) < 26.0 else e.l[i])
		r.append(snappedf(maxf(float(e.r[i]) - total[i], 1.0), 0.1) if float(e.r[i]) < 26.0 else e.r[i])
	return {"p": p.map(func(v: Vector2) -> Vector2: return v.snappedf(0.01)), "l": l, "r": r, "m": hay, "max": mx, "con": hay.count(true)}


## Punta que se desviaba en los ultimos metros: sigue derecho, por el medio del asfalto que hay.
func _punta(e: Dictionary, id: String, nombres: Array) -> Dictionary:
	for fin in 2:
		var no := id + "/" + String(nombres[int(e.b if fin else e.a)])
		if not TORCIDA.has(no):
			continue
		var p: Array = e.p.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
		if not fin: p.reverse()
		var n := p.size()
		var j: int = n - 1 - TORCIDA[no]
		var d: Vector2 = (p[j] - p[maxi(j - 12, 0)]).normalized()
		var r := Vector2(-d.y, d.x)
		var sa := 0.0
		var sb := 0.0
		var med := 0
		for i in range(4, n - 1 - j):
			var c: Vector2 = p[j] + d * 2.0 * i
			var iz := 0.0
			var de := 0.0
			while iz > -25.0 and _asfalto(c + r * iz): iz -= 0.25
			while de < 25.0 and _asfalto(c + r * de): de += 0.25
			if de - iz > float(e.w) * 0.75 and de - iz < float(e.w) * 1.3:
				sa += (iz + de) * 0.5 * i
				sb += i * i
				med += 1
		var k := sa / sb if med > 2 else 0.0
		var o := p.duplicate()
		for i in range(j + 1, n): o[i] = p[j] + d * 2.0 * (i - j) + r * k * (i - j)
		var fx := _alisa(o.map(func(v: Vector2) -> float: return v.x), 4)
		var fy := _alisa(o.map(func(v: Vector2) -> float: return v.y), 4)
		for i in range(maxi(j - 6, 1), mini(j + 7, n - 1)): o[i] = Vector2(fx[i], fy[i])
		var l: Array = (e.l if fin else e.r).duplicate()
		var de2: Array = (e.r if fin else e.l).duplicate()
		if not fin:
			l.reverse()
			de2.reverse()
		var mx := 0.0
		for i in range(j - 6 if j > 6 else 0, n):
			mx = maxf(mx, o[i].distance_to(p[i]))
			l[i] = snappedf(float(e.w) * 0.5, 0.1)
			de2[i] = l[i]
		if not fin:
			o.reverse()
			l.reverse()
			de2.reverse()
		var nada := []
		nada.resize(n)
		nada.fill(false)
		return {"p": o.map(func(v: Vector2) -> Vector2: return v.snappedf(0.01)), "l": l if fin else de2, "r": de2 if fin else l, "m": nada, "max": mx, "con": med}
	return {}


func _asfalto(p: Vector2) -> bool:
	var s := _suelo(p)
	return not s.is_empty() and s[1] in [0, 1, 7, 8, 9, 29]


## Rayas viejas de esa calle entre sus dos cruces: vuelven a ser asfalto.
func _borra(e: Dictionary, q: Dictionary, o: Dictionary) -> void:
	var n: int = e.p.size()
	var i0 := int(float(e.ini) / 2.0)
	var i1 := n - 1 - int(float(e.fin) / 2.0)
	var vistos := {}
	for i in range(i0, i1 + 1):
		var c := Vector2(e.p[i][0], e.p[i][1])
		var a := Vector2(e.p[maxi(i - 1, 0)][0], e.p[maxi(i - 1, 0)][1])
		var b := Vector2(e.p[mini(i + 1, n - 1)][0], e.p[mini(i + 1, n - 1)][1])
		var d := (b - a).normalized()
		var la: float = minf(float(e.l[i]), float(e.w) * 0.66) + 0.3
		var ra: float = minf(float(e.r[i]), float(e.w) * 0.66) + 0.3
		var al := ceili(maxf(la, ra) / CELDA)
		for j in range(-al, al + 1):
			for h in range(-al, al + 1):
				for m: int in caja.get(Vector2i(floori(c.x / CELDA) + h, floori(c.y / CELDA) + j), PackedInt32Array()):
					var t: Array = tri[m]
					if t[3] != 7 and t[3] != 8 or vistos.has(m):
						continue
					var g := Vector2(t[0].x + t[1].x + t[2].x, t[0].z + t[1].z + t[2].z) / 3.0 - c
					var s := g.dot(d)
					var x := g.dot(Vector2(-d.y, d.x))
					if absf(s) > 1.7 or x < -la or x > ra or (i == i0 and e.ini > 0 and s < 0.7) or (i == i1 and e.fin > 0 and s > -0.7):
						continue
					vistos[m] = true
					if not o.has(t[4]): o[t[4]] = {}
					o[t[4]][t[5]] = true


## Puntas de vereda que asomaban en medio de la ruta que sigue a una punta abierta.
var saca := {}         ## pieza -> {primer indice: true}
func _salida(e: Dictionary, q: Dictionary, id: String, nombres: Array, borra: Dictionary) -> void:
	for fin in 2:
		if id + "/" + String(nombres[int(e.b if fin else e.a)]) not in LIBRE + TORCIDA.keys():
			continue
		var n: int = q.p.size()
		var o: Vector2 = q.p[n - 1 if fin else 0]
		var d := _rumbo(q.p, n - 1) if fin else -_rumbo(q.p, 0)
		for t: Array in tri:
			if t[3] == 1:      # asfalto claro de afuera de la calzada: toma el tono de la avenida
				var g := Vector2(t[0].x + t[1].x + t[2].x, t[0].z + t[1].z + t[2].z) / 3.0 - o
				if g.dot(d) > -20.0 and absf(g.dot(Vector2(-d.y, d.x))) < float(e.w) * 0.5 + 0.5:
					if not borra.has(t[4]): borra[t[4]] = {}
					borra[t[4]][t[5]] = true
				continue
			if t[3] in [0, 4, 7, 8, 14]:
				continue
			var dentro := true
			var lejos := INF
			for k in 3:
				var g := Vector2(t[k].x, t[k].z) - o
				var x := g.dot(Vector2(-d.y, d.x))
				lejos = minf(lejos, absf(x))
				dentro = dentro and g.dot(d) > 1.0 and g.dot(d) < 30.0 and absf(x) < float(e.w) * 0.5 + 1.2
			if dentro and lejos > 1.4:
				if not saca.has(t[4]): saca[t[4]] = {}
				saca[t[4]][t[5]] = true


func _tira(a: Vector2, b: Vector2, na: Vector2, nb: Vector2, ancho: float, tipo: int) -> void:
	var v := []
	var k := ""
	for q: Vector2 in [a - na * ancho * 0.5, a + na * ancho * 0.5, b + nb * ancho * 0.5, b - nb * ancho * 0.5]:
		var s := _suelo(q)
		if s.is_empty() or s[1] not in [0, 1, 7, 8, 29]:
			return
		if k == "": k = s[2]
		v.append(Vector3(q.x, s[0] + 0.02, q.y))
	if not pinta.has(k): pinta[k] = []
	pinta[k].append([v, tipo])


static func _perfil(v: Array, medio: float) -> Array:
	return _alisa(v.map(func(x: float) -> float: return medio if x < medio * 0.65 or x > medio * 1.25 else x), 4).map(func(x: float) -> float: return x - 0.45)


func _rayas(e: Dictionary, q: Dictionary) -> void:
	var p: Array = q.p
	var n := p.size()
	var i0 := int(float(e.ini) / 2.0) + 1
	var i1 := n - 2 - int(float(e.fin) / 2.0)
	if e.ini == 0: i0 = 0
	if e.fin == 0: i1 = n - 1
	var w := float(e.w)
	var nl := int(e.lanes)
	var lw := float(e.lw)
	var pl := _perfil(q.l, w * 0.5)
	var pr := _perfil(q.r, w * 0.5)
	# estaciones cada metro sobre el eje nuevo
	var u := 0.0
	var ant := []
	for g in range(i0 * 2, i1 * 2 + 1):
		var i := g / 2
		var f := 0.5 * (g % 2)
		var c: Vector2 = p[i].lerp(p[mini(i + 1, n - 1)], f)
		var d := _rumbo(p, i).lerp(_rumbo(p, mini(i + 1, n - 1)), f).normalized()
		var r := Vector2(-d.y, d.x)
		var isla: bool = q.m[i] or q.m[mini(i + 2, n - 1)] or q.m[maxi(i - 2, 0)]
		var bl: float = lerpf(pl[i], pl[mini(i + 1, n - 1)], f)
		var br: float = lerpf(pr[i], pr[mini(i + 1, n - 1)], f)
		if e.fin == 0 or e.ini == 0:      # en la punta abierta toma el ancho parejo con el que sigue la ruta
			var ce := minf(g * 0.5 if e.ini == 0 else INF, (n - 1) - g * 0.5 if e.fin == 0 else INF) * 2.0
			bl = lerpf(w * 0.5 - 0.45, bl, smoothstep(0.0, 30.0, ce))
			br = lerpf(w * 0.5 - 0.45, br, smoothstep(0.0, 30.0, ce))
		var es := [c, r, bl, br]
		if not ant.is_empty():
			u += c.distance_to(ant[0])
			if not isla: _tira(ant[0], c, ant[1], r, 0.15, 8 if w < 20.0 and w > 11.5 else 7)
			_tira(ant[0] - ant[1] * ant[2], c - r * bl, ant[1], r, 0.13, 7)
			_tira(ant[0] + ant[1] * ant[3], c + r * br, ant[1], r, 0.13, 7)
			if fmod(u - 0.5, 10.0) < 5.0:
				for k in range(1, nl):
					for sg: float in [-1.0, 1.0]:
						var x := sg * k * lw
						if x > -bl + 2.2 and x < br - 2.2: _tira(ant[0] + ant[1] * x, c + r * x, ant[1], r, 0.13, 7)
		ant = es
	for fin in 2:      # flechas antes de la detencion
		var det: float = e.fin if fin else e.ini
		if det <= 0.0: continue
		var k := int(det / 2.0) + 5
		if k > n - 8: continue
		var i := n - 1 - k if fin else k
		var d := _rumbo(p, i) * (1.0 if fin else -1.0)      # hacia el cruce
		var r := Vector2(-d.y, d.x)
		for ln in nl:      # se maneja por la izquierda
			var c: Vector2 = p[i] - r * (ln + 0.5) * lw
			for s in 3: _tira(c - d * (2.2 - s * 0.87), c - d * (1.33 - s * 0.87), r, r, 0.18, 7)
			var v := []
			var pz := ""
			for x: Vector2 in [c + d * 0.3 - r * 0.42, c + d * 1.7, c + d * 1.7, c + d * 0.3 + r * 0.42]:
				var s := _suelo(x)
				if s.is_empty() or s[1] not in [0, 1, 7, 8, 29]: break
				pz = s[2]
				v.append(Vector3(x.x, s[0] + 0.02, x.y))
			if v.size() == 4:
				if not pinta.has(pz): pinta[pz] = []
				pinta[pz].append([v, 7])


func _pieza(m: Mesh, borra: Dictionary, l: Array, fuera: Dictionary) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nuevo := {}
	for i: int in borra:      # el vertice puede ser de otra raya: se duplica
		for q in 3:
			var h := x[i + q]
			if not nuevo.has(h):
				nuevo[h] = v.size()
				v.append(v[h])
				n.append(n[h])
				t.append_array(t.slice(h * 4, h * 4 + 4))
				u.append(Vector2(0.0, u[h].y))
			x[i + q] = nuevo[h]
	for i: int in fuera:      # se hunde: queda tapada por la ruta y no deja agujero
		for q in 3:
			v.append(v[x[i + q]] - Vector3(0, 0.35, 0))
			n.append(n[x[i + q]])
			t.append_array(t.slice(x[i + q] * 4, x[i + q] * 4 + 4))
			u.append(u[x[i + q]])
			x[i + q] = v.size() - 1
	for q: Array in l:
		var b := v.size()
		var c: Vector3 = (q[0][2] - q[0][0]).cross(q[0][1] - q[0][0])
		for p: Vector3 in q[0]:
			v.append(p)
			n.append(Vector3.UP)
			t.append_array([1.0, 0.0, 0.0, 1.0])
			u.append(Vector2(q[1], 0.0))
		x.append_array([b, b + 1, b + 2, b, b + 2, b + 3] if c.y > 0.0 else [b, b + 2, b + 1, b, b + 3, b + 2])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = x
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return o

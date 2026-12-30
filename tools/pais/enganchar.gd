extends SceneTree
## Une a la red de rutas las calles que terminan en el borde de un barrio y no seguian a ningun lado:
##   godot --headless --path . -s tools/pais/enganchar.gd -- <salida.json> ; python3 tools/pais/enganchar.py <salida.json>
## Solo suma: ningun cruce ni tramo cambia de numero. No hace nada si ya estan unidas.
const PASO := 6.0
const LARGO := 560.0
const NO := ["shibuya/e_xn", "shibuya/e_ri", "shibuya/e_kn", "shibuya/e_mn"]      # dan contra Akihabara: se pasa por las avenidas que unen los barrios
const CORRER := ["akihabara/e_nn"]      # salidas viejas con un edificio metido en la calzada: se les reacomodan los primeros metros
const TAPADAS := ["shibuya/e_fe"]      # tres edificios enfrente: habria que sacarlos
var nuevos := []          ## lineas ya hechas, para no cruzarlas


func _init() -> void:
	Pais.ensure()
	ShibuyaPlan.ensure()
	if "medir" in OS.get_cmdline_user_args():
		_medir()
		quit()
		return
	var hay := {}
	for n: Array in Pais.nodos:
		hay[String(n[3])] = true
	var o := []
	for id: String in ShibuyaPlan.wards:
		var w: Ward = ShibuyaPlan.wards[id]
		if not Pais.placas.has(id):
			continue
		w.build_streets()
		var veces := {}
		for x: Dictionary in w.streets:
			for n: int in [x.a, x.b]:
				veces[n] = veces.get(n, 0) + 1
		var l := []
		for x: Dictionary in w.streets:
			for q: Array in [[x.a, 0, 1], [x.b, x.pts.size() - 1, -1]]:
				var n: String = w.data.names[q[0]]
				if veces[q[0]] > 1 or hay.has(id + "/" + n) or id + "/" + n in NO + TAPADAS or x.w < 6.0:
					continue
				var p: Vector3 = x.pts[q[1]]
				var r: Rect2 = Pais.placas[id].r
				var b := [p.x - r.position.x, r.end.x - p.x, p.z - r.position.y, r.end.y - p.z]
				if b.min() > (24.0 if n.begins_with("e_") else 8.0):
					continue
				var lado: Vector2 = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)][b.find(b.min())]
				var atras: Vector3 = x.pts[clampi(q[1] + 8 * q[2], 0, x.pts.size() - 1)]
				var d := Vector2(p.x - atras.x, p.z - atras.z).normalized()
				if d.dot(lado) < 0.5:
					var t := Vector2(-lado.y, lado.x)
					d = lado * 0.5 + t * signf(d.dot(t)) * 0.866
				l.append({"id": id, "n": n, "w": x.w, "p": Vector2(p.x, p.z), "y": w.height(p.x, p.z), "d": d, "lado": lado, "falta": b.min(), "calle": x.name})
		l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w > b.w)
		var base := nuevos.duplicate()
		var mejor := []
		for vuelta in 4:      # si una se queda sin lugar por las otras, la proxima vez elige primero
			nuevos = base.duplicate()
			var hechas := []
			var falla := {}
			for s: Dictionary in l:
				var m := _busca(s)
				if m.is_empty():
					if falla.is_empty() and motivos.has("cruza un enganche nuevo"): falla = s
					print("   ", s.id, "/", s.n, " ancho ", s.w, " sin camino ", motivos)
					continue
				nuevos.append(m.p)
				hechas.append(m)
			if hechas.size() > mejor.size(): mejor = hechas
			if falla.is_empty(): break
			l.erase(falla)
			l.push_front(falla)
		nuevos = base
		for m: Dictionary in mejor:
			nuevos.append(m.p)
			o.append(m)
			var pe := INF
			for j in range(1, mini(m.p.size() - 1, 16)):
				var lz := _luz(_mu[m.nodo], m.p, j)
				pe = minf(pe, minf(-lz.x, lz.y) - m.h[j])
			var gi := 0.0
			var gj := 0
			for j in range(1, m.p.size() - 1):
				var an := absf((m.p[j] - m.p[j - 1]).angle_to(m.p[j + 1] - m.p[j]))
				if an > gi:
					gi = an
					gj = j
			print("   sobra al costado: %.1f m, curva mas cerrada: %.0f m de radio en %d de %d" % [pe, PASO / maxf(gi, 0.001), gj, m.p.size()])
			print("%s a la ruta %d, %d m, subida maxima %.1f %%" % [m.nodo, m.i, m.largo, m.pend * 100.0])
	for n: String in CORRER: o.append(_corre(n))
	o.append({"canteros": _canteros(o.filter(func(m: Dictionary) -> bool: return m.has("nodo")))})
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(o))
	quit()


## Canteros de pasto que mueren cortados en la salida de un barrio (suelo tipo 4 de su malla), en todas las salidas: las de antes y las nuevas.
func _canteros(l: Array) -> Array:
	var sal := []      # lugar, punto, rumbo hacia afuera, medio ancho
	for t: Dictionary in Pais.tramos:
		for e: Array in [[t.a, t.i0, 1], [t.b, t.i1, -1]]:
			var n := String(Pais.nodos[e[0]][3])
			if n.contains("/"):
				sal.append([n.get_slice("/", 0), Pais.pts[e[1]], (Pais.pts[e[1] + 3 * e[2]] - Pais.pts[e[1]]) * Vector3(1, 0, 1), Pais.med[e[1]]])
	for m: Dictionary in l:
		sal.append([m.nodo.get_slice("/", 0), Vector3(m.l[0], m.l[1], m.l[2]), Vector3(m.l[9] - m.l[0], 0, m.l[11] - m.l[2]), m.h[0]])
	var o := []
	var id := ""
	var suelo := []
	sal.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in sal:
		if e[3] < 5.5 or not ResourceLoader.exists("res://assets/%s/mallas.res" % e[0]):
			continue
		var w: Ward = ShibuyaPlan.wards[e[0]]
		if e[0] != id:
			id = e[0]
			suelo = []
			var pk: Resource = load("res://assets/%s/mallas.res" % id)
			for k: String in pk.parts:
				if k.begins_with("suelo"):
					var a: Array = pk.parts[k].surface_get_arrays(0)
					suelo.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_INDEX], (pk.parts[k] as Mesh).get_aabb().grow(20.0)])
		var c: Vector3 = e[1] - w.origin
		var f: Vector3 = e[2].normalized()
		var r := f.cross(Vector3.UP)
		var corte := {}      # metros a lo largo -> [lado minimo, lado maximo, alto]
		for s: Array in suelo:
			if not (s[3] as AABB).has_point(Vector3(c.x, s[3].get_center().y, c.z)):
				continue
			for i in range(0, s[2].size(), 3):
				if absf(s[1][s[2][i]].x - 4.0) > 0.4:
					continue
				var t := [s[0][s[2][i]] - c, s[0][s[2][i + 1]] - c, s[0][s[2][i + 2]] - c]
				for g in range(-20, 40):      # donde el triangulo corta cada linea de un metro
					for k in 3:
						var a: Vector3 = t[k]
						var b: Vector3 = t[(k + 1) % 3]
						var ua := a.dot(f) - g
						var ub := b.dot(f) - g
						if ua * ub > 0.0 or ua == ub:
							continue
						var q := a.lerp(b, ua / (ua - ub))
						var la := q.dot(r)
						if absf(la) > e[3] - 1.0:
							continue
						if not corte.has(g):
							corte[g] = [la, la, q.y]
						corte[g] = [minf(corte[g][0], la), maxf(corte[g][1], la), q.y]
		if corte.is_empty():
			continue
		var fin: int = int(corte.keys().max()) - 1      # el ultimo corte puede tocar solo la punta
		if not corte.has(fin): continue
		var an: float = corte[fin][1] - corte[fin][0]
		if fin < -4 or an < 0.5 or an > 5.0 or not corte.has(fin - 8) or corte[fin - 8][1] - corte[fin - 8][0] > an * 2.0 + 0.6:
			continue
		var p0: Vector3 = c + f * fin + r * (corte[fin][0] + corte[fin][1]) * 0.5
		var p1: Vector3 = c + f * (fin - 8) + r * (corte[fin - 8][0] + corte[fin - 8][1]) * 0.5
		var d := ((p0 - p1).normalized() + f).normalized()      # entre el rumbo del cantero y el de la ruta
		var g := p0 + w.origin
		print("cantero de ", id, " en ", p0.snappedf(0.1), " ancho ", snappedf(an, 0.1))
		o.append([snappedf(g.x - d.x * 0.6, 0.01), snappedf(corte[fin][2] + c.y + w.origin.y - 0.16, 0.01), snappedf(g.z - d.z * 0.6, 0.01), snappedf(d.x, 0.001), snappedf(d.z, 0.001), snappedf(an, 0.01), snappedf(8.0 + an * 2.5, 0.1)])
	return o


var motivos := {}


func _busca(s: Dictionary) -> Dictionary:
	motivos = {}
	var pie: Vector2 = s.p + s.d * ((s.falta + 56.0) / s.d.dot(s.lado))
	var l := []
	for i in Pais.pts.size():
		var q := Vector2(Pais.pts[i].x, Pais.pts[i].z)
		if pie.distance_to(q) < (LARGO if s.w > 7.5 else 260.0):      # un callejon no justifica una ruta larga
			l.append([pie.distance_to(q), i])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in l:
		var i: int = e[1]
		var t: Dictionary = Pais.tramo_de(i)
		if i - t.i0 < 6 or t.i1 - i < 6 or Pais.pte[i] == 1 or Pais.med[i] > 4.7:
			motivos["punta o puente"] = motivos.get("punta o puente", 0) + 1
			continue
		var m: Variant = _traza(s, pie, i)
		if m is Dictionary:
			return m
		motivos[m] = motivos.get(m, 0) + 1
	return {}


func _traza(s: Dictionary, pie: Vector2, i: int) -> Variant:
	var fin := Vector2(Pais.pts[i].x, Pais.pts[i].z)
	var ru := Pais.rumbo(i)
	var tg := Vector2(ru.x, ru.z).normalized()
	var nor := Vector2(-tg.y, tg.x)
	if nor.dot(pie - fin) < 0.0: nor = -nor
	var antes := fin + nor * 26.0      # llega derecho al cruce
	var c := PackedVector2Array([s.p, s.p + s.d * 20.0, pie, antes, fin])
	if fin.distance_to(pie) < 34.0:
		c = PackedVector2Array([s.p, s.p + s.d * 20.0, fin])
		if absf(tg.dot((fin - c[1]).normalized())) > 0.75: return "angulo"
	var p := _parejo(c)
	for k in 14:
		var v := p.duplicate()
		for j in range(4, p.size() - 3):
			v[j] = (p[j - 1] + 2.0 * p[j] + p[j + 1]) / 4.0
		p = v
	p = _esquiva(_parejo(p), s)
	for j in range(1, p.size() - 1):
		if (p[j] - p[j - 1]).angle_to(p[j + 1] - p[j]) > 0.5 or (p[j] - p[j - 1]).angle_to(p[j + 1] - p[j]) < -0.5: return "vuelta cerrada"
	var ter := PackedFloat32Array()
	for j in p.size():
		var q := p[j]
		if Pais.hay_agua(q.x, q.y): return "agua"
		var r := Pais.ruta(q.x, q.y)
		if r.x < 14.0 and p.size() - j > 5: return "cruza otra ruta"
		for v: PackedVector2Array in nuevos:
			for z in v:
				if z.distance_to(q) < 15.0: return "cruza un enganche nuevo"
		for k: String in Pais.placas:
			if Pais.placas[k].r.grow(4.0 if k != s.id else -1.0).has_point(q) and (k != s.id or j > 12): return "entra en " + k
		if not Pais.libre(q.x, q.y) and j > 4 and p.size() - j > 8: return "sitio ocupado"
		ter.append(Pais.raw(q.x, q.y))
	var n := p.size()
	var y := PackedFloat32Array()      # la rasante: el terreno alisado, clavada en las dos puntas
	y.resize(n)
	for j in n: y[j] = ter[j]
	y[0] = s.y
	y[n - 1] = Pais.pts[i].y
	y[n - 2] = Pais.pts[i].y      # ya a la altura de la ruta al tocar su borde: si no, queda un escalon
	for k in 60:
		var v := y.duplicate()
		for j in range(1, n - 2): v[j] = (y[j - 1] + 2.0 * y[j] + y[j + 1]) / 4.0
		y = v
	for k in 400:
		for j in n - 2:
			var g := y[j + 1] - y[j]
			var mx := 0.095 * p[j].distance_to(p[j + 1])
			if absf(g) > mx:
				var e := (absf(g) - mx) * signf(g) * 0.5
				if j > 0: y[j] += e * (2.0 if j + 1 == n - 2 else 1.0)
				if j + 1 < n - 2: y[j + 1] -= e * (2.0 if j == 0 else 1.0)
	var pend := 0.0
	var u := PackedFloat32Array([0.0])
	for j in n - 1:
		pend = maxf(pend, absf(y[j + 1] - y[j]) / maxf(p[j].distance_to(p[j + 1]), 0.1))
		u.append(u[j] + p[j].distance_to(p[j + 1]))
	if pend > 0.125: return "muy empinada"
	for j in n:
		if absf(y[j] - ter[j]) > 9.0: return "mucho desmonte"
	# de la calle de la ciudad a la ruta: mismos anchos que hornear.py
	var h := []
	var ve := []
	var ci := []
	var la := minf(u[n - 1], 55.0)      # el embudo se cierra enseguida: afuera hay edificios
	var kk := minf(1.0, la / 40.0)
	var ac: float = 0.0 if float(s.w) < 6.7 else clampf(0.17 * float(s.w) / 0.66, 1.6, 4.6)
	var pp := []
	for j in n:
		h.append(snappedf(s.w * 0.5 + (Pais.ANCHO - s.w * 0.5) * smoothstep(6.0 * kk, la - 6.0 * kk, u[j]), 0.01))
		ve.append(snappedf(ac * (1.0 - smoothstep(la * 0.45, la - 8.0 * kk, u[j])), 0.01))
		ci.append(snappedf(1.0 - smoothstep(la * 0.3, la, u[j]), 0.01))
		pp.append_array([snappedf(p[j].x, 0.01), snappedf(y[j], 0.01), snappedf(p[j].y, 0.01)])
	var mu := _muros(s)
	for j in range(1, mini(n - 1, 16)):      # donde no entra entero, se angosta
		var l := _luz(mu, p, j)
		h[j] = snappedf(clampf(minf(-l.x, l.y) - 0.5, minf(h[j], 3.3), h[j]), 0.01)
	var t: Dictionary = Pais.tramo_de(i)
	return {"nodo": s.id + "/" + s.n, "i": Pais.tramos.find(t), "j": i - int(t.i0), "p": p, "l": pp, "h": h, "v": ve, "c": ci, "largo": u[n - 1], "pend": pend, "calle": s.calle}


## Paredes del barrio cerca de la salida, cortadas a 1,5 m de la calle.
var _mu := {}
func _muros(s: Dictionary) -> PackedVector2Array:
	var k: String = s.id + "/" + s.n
	if _mu.has(k):
		return _mu[k]
	var o := PackedVector2Array()
	var w: Ward = ShibuyaPlan.wards[s.id]
	var c := Vector3(s.p.x - w.origin.x, s.y + 1.5 - w.origin.y, s.p.y - w.origin.z)
	if not _so.has(s.id):
		var d: Dictionary = (load("res://assets/%s/mallas.res" % s.id) as Resource).parts
		if "medir" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://assets/%s/despejado.res" % s.id):
			d.merge((load("res://assets/%s/despejado.res" % s.id) as Resource).parts, true)
		_so[s.id] = d.keys().filter(func(x: String) -> bool: return x.begins_with("solido")).map(func(x: String) -> PackedVector3Array: return (d[x] as Mesh).get_faces() if d[x] is Mesh else (d[x] as ConcavePolygonShape3D).get_faces())
	for f: PackedVector3Array in _so[s.id]:
		for i in range(0, f.size(), 3):
			var lo := minf(f[i].y, minf(f[i + 1].y, f[i + 2].y))
			var hi := maxf(f[i].y, maxf(f[i + 1].y, f[i + 2].y))
			if lo > c.y or hi < c.y or hi - lo < 2.6 or Vector2(f[i].x - c.x, f[i].z - c.z).length() > 105.0:
				continue
			var q := []
			for k2 in 3:
				var a := f[i + k2]
				var b := f[i + (k2 + 1) % 3]
				if (a.y - c.y) * (b.y - c.y) < 0.0:
					var m := a.lerp(b, (c.y - a.y) / (b.y - a.y))
					q.append(Vector2(m.x + w.origin.x, m.z + w.origin.z))
			if q.size() == 2:
				var n := ceili(q[0].distance_to(q[1])) + 1
				for g in n + 1:
					o.append(q[0].lerp(q[1], float(g) / n))
	var unos := {}
	for m in o: unos[m.snappedf(0.7)] = m
	o = PackedVector2Array(unos.values())
	_mu[k] = o
	return o


## Todas las salidas que ya hay: cuanto se tuerce la calle en la punta y cuanto lugar queda entre las paredes y la calzada (lo que se despejo ya no cuenta).
func _medir() -> void:
	for i in Pais.nodos.size():
		var n := String(Pais.nodos[i][3])
		if n == "" or not Pais.placas.has(n.get_slice("/", 0)):
			continue
		var id := n.get_slice("/", 0)
		if not ResourceLoader.exists("res://assets/%s/mallas.res" % id): continue
		var w: Ward = ShibuyaPlan.wards[id]
		w.build_streets()
		var tu := 0.0
		var an := 0.0
		for x: Dictionary in w.streets:
			for q: Array in [[x.a, 0, 1], [x.b, x.pts.size() - 1, -1]]:
				if w.data.names[q[0]] != n.get_slice("/", 1) or x.pts.size() < 20: continue
				var v := []
				for k: int in [0, 4, 8, 12, 16]: v.append(x.pts[clampi(q[1] + k * q[2], 0, x.pts.size() - 1)])
				var fin := Vector2(v[0].x - v[1].x, v[0].z - v[1].z)
				var ant := Vector2(v[2].x - v[4].x, v[2].z - v[4].z)
				tu = rad_to_deg(ant.angle_to(fin))
				an = x.w
		for e: Array in _brazos(i):
			var p := PackedVector2Array()
			for k in 14:
				var j: int = e[0] + k * e[1]
				if j < 0 or j >= Pais.pts.size() or Pais.pts[j].distance_to(Pais.pts[e[0]]) > 120.0: break
				p.append(Vector2(Pais.pts[j].x, Pais.pts[j].z))
			if p.size() < 4: continue
			var mu := _muros({"id": id, "n": n.get_slice("/", 1), "p": p[0], "y": Pais.pts[e[0]].y})
			var pe := 99.0
			var pj := 0
			for j in range(1, p.size() - 1):
				var lz := _luz(mu, p, j)
				var x := minf(-lz.x, lz.y) - Pais.med[e[0] + j * e[1]]
				if x < pe:
					pe = x
					pj = j
			print("SALIDA %s ancho %.1f punta %.0f grados, lugar %.1f en %d, %s" % [n, an, tu, pe, pj, Pais.pts[e[0] + pj * e[1]].round()])


## Una ruta que ya existe: sale derecho por la calle del barrio y esquiva las paredes. Misma cantidad de puntos, mismos cruces.
func _corre(n: String) -> Dictionary:
	var id := n.get_slice("/", 0)
	var w: Ward = ShibuyaPlan.wards[id]
	var s := {}
	for x: Dictionary in w.streets:
		for q: Array in [[x.a, 0, 1], [x.b, x.pts.size() - 1, -1]]:
			if w.data.names[q[0]] == n.get_slice("/", 1):
				var p: Vector3 = x.pts[q[1]]
				var a: Vector3 = x.pts[clampi(q[1] + 8 * q[2], 0, x.pts.size() - 1)]
				s = {"id": id, "n": n.get_slice("/", 1), "w": x.w, "p": Vector2(p.x, p.z), "y": w.height(p.x, p.z), "d": Vector2(p.x - a.x, p.z - a.z).normalized()}
	var nodo := -1
	for i in Pais.nodos.size():
		if Pais.nodos[i][3] == n: nodo = i
	var e: Array = _brazos(nodo)[0]
	var t: Dictionary = Pais.tramo_de(e[0])
	var k := mini(int(t.i1) - int(t.i0) + 1, 26)
	var v := PackedVector2Array()
	for j in k: v.append(Vector2(Pais.pts[e[0] + j * e[1]].x, Pais.pts[e[0] + j * e[1]].z))
	var c := PackedVector2Array()
	if n == "akihabara/e_nn":
		# Shōwa-dōri mantiene el rumbo del barrio antes de doblar. Arco tangente a la avenida
		# y a la llegada hacia el oeste al cruce, con sitio para la vereda interior.
		const RADIO := 39.0
		var rumbo: Vector2 = s.d
		var normal := Vector2(-rumbo.y, rumbo.x)
		var centro: Vector2 = s.p - normal * RADIO
		centro += rumbo * ((v[-1].y + RADIO - centro.y) / rumbo.y)
		c.append(s.p)
		for j in 33:
			c.append(centro + normal.rotated(normal.angle_to(Vector2.UP) * j / 32.0) * RADIO)
		c.append(v[-1])
	else:
		c = PackedVector2Array([s.p, s.p + s.d * 14.0])
		for j in range(mini(6, k - 3), k): c.append(v[j])
		c = _parejo(c)
		for g in 14:
			var z := c.duplicate()
			for j in range(3, c.size() - 2): z[j] = (c[j - 1] + 2.0 * c[j] + c[j + 1]) / 4.0
			c = z
		c = _esquiva(_parejo(c), s)
	var largo := 0.0
	for j in c.size() - 1: largo += c[j].distance_to(c[j + 1])
	var l := []
	var o := 0
	var u := 0.0
	for j in k:      # los mismos puntos, repartidos parejo sobre el camino nuevo
		var d := largo * j / (k - 1)
		while o < c.size() - 2 and u + c[o].distance_to(c[o + 1]) < d:
			u += c[o].distance_to(c[o + 1])
			o += 1
		var q := c[o].lerp(c[o + 1], clampf((d - u) / c[o].distance_to(c[o + 1]), 0.0, 1.0))
		var y: float = Pais.pts[e[0] + j * e[1]].y
		if j == 0: y = s.y
		l.append([snappedf(q.x, 0.01), snappedf(y, 0.01), snappedf(q.y, 0.01)])
	var mu := _muros(s)
	var pv := PackedVector2Array(l.map(func(q: Array) -> Vector2: return Vector2(q[0], q[2])))
	var li := []
	for j in range(1, k - 1):
		var lz := _luz(mu, pv, j)
		li.append(snappedf(minf(-lz.x, lz.y), 0.1))
	print("se corre ", n, " lugar a los costados ", li)
	return {"corre": n, "i": Pais.tramos.find(t), "atras": e[1] < 0, "l": l}


func _brazos(nodo: int) -> Array:
	var o := []
	var c := Vector2(Pais.nodos[nodo][0], Pais.nodos[nodo][2])
	for t: Dictionary in Pais.tramos:
		for q: Array in [[t.i0, 1], [t.i1, -1]]:
			if c.distance_to(Vector2(Pais.pts[q[0]].x, Pais.pts[q[0]].z)) < 0.5: o.append(q)
	return o


var _so := {}
## Lugar libre a los costados del punto j: (izquierda negativa, derecha positiva).
func _luz(mu: PackedVector2Array, p: PackedVector2Array, j: int) -> Vector2:
	var f := (p[j + 1] - p[j - 1]).normalized()
	var r := Vector2(-f.y, f.x)
	var o := Vector2(-30, 30)
	for m in mu:
		var d := m - p[j]
		if absf(d.dot(f)) < 4.0:
			var x := d.dot(r)
			if x < 0.0: o.x = maxf(o.x, x)
			else: o.y = minf(o.y, x)
	return o


## Corre el camino al costado donde una pared del barrio le come un carril.
func _esquiva(p: PackedVector2Array, s: Dictionary) -> PackedVector2Array:
	var mu := _muros(s)
	var n := mini(p.size() - 4, 16)
	for vuelta in 26:
		var c := PackedFloat32Array()
		c.resize(p.size())
		var hay := false
		for j in range(1, n):
			var l := _luz(mu, p, j)
			var h: float = maxf(lerpf(s.w * 0.5, Pais.ANCHO, smoothstep(6.0, 49.0, j * PASO)), Pais.ANCHO) + 0.8
			if l.y < h and -l.x < h: c[j] = (l.x + l.y) * 0.5
			elif l.y < h: c[j] = maxf(l.y - h, (l.x + l.y) * 0.5)
			elif -l.x < h: c[j] = minf(l.x + h, (l.x + l.y) * 0.5)
			hay = hay or absf(c[j]) > 0.2
		if not hay and vuelta > 6: break
		for k in 10:      # corrimiento largo y suave: una curva, no un quiebre
			var v := c.duplicate()
			for j in range(1, p.size() - 1): v[j] = (c[j - 1] + 2.0 * c[j] + c[j + 1]) / 4.0
			c = v
		c[1] *= 0.35      # los primeros metros siguen derecho la calle
		c[2] *= 0.75
		var q := p.duplicate()
		for j in range(1, p.size() - 1):
			q[j] = p[j] + (p[j + 1] - p[j - 1]).normalized().rotated(PI * 0.5) * clampf(c[j] * 1.5, -2.0, 2.0)
		for k in 3:      # y se aflojan los quiebres
			var v := q.duplicate()
			for j in range(1, q.size() - 2): v[j] = (q[j - 1] + 2.0 * q[j] + q[j + 1]) / 4.0
			q = v
		p = _parejo(q)
	return p


func _parejo(c: PackedVector2Array) -> PackedVector2Array:
	var s := PackedFloat32Array([0.0])
	for i in c.size() - 1: s.append(s[i] + c[i].distance_to(c[i + 1]))
	var n := maxi(1, roundi(s[s.size() - 1] / PASO))
	var o := PackedVector2Array()
	var k := 0
	for i in n + 1:
		var u := s[s.size() - 1] * i / n
		while k < c.size() - 2 and s[k + 1] < u: k += 1
		o.append(c[k].lerp(c[k + 1], clampf((u - s[k]) / maxf(s[k + 1] - s[k], 0.001), 0.0, 1.0)))
	return o

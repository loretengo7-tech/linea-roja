class_name ShibStreet
extends CitySectors
## Mobiliario de las calles de Shibuya: faroles, postes, barandas, bicicletas, arboles, expendedoras y puestos. Mismo manejo que en la ciudad.

const TREES := {"akihabara": ["ginkgo", "broad_b", "ginkgo"], "tokio": ["sakura", "broad_b", "sakura", "broad_a"], "osaka": ["ginkgo", "ginkgo", "broad_a"], "sapporo": ["pine_a", "broad_a"], "kioto": ["momiji", "broad_b", "sakura"],
	"yokohama": ["ginkgo", "broad_a"], "nagoya": ["broad_a", "ginkgo", "broad_b"], "fukuoka": ["broad_a", "sakura"], "hiroshima": ["sakura", "broad_b", "broad_a"], "kanazawa": ["momiji", "pine_a", "sakura"]}
const SOLIDOS := {"bloques": Vector3(2.4, 1.5, 0.2), "reja": Vector3(2.4, 1.8, 0.2), "macetas": Vector3(2.0, 0.6, 0.5), "aire": Vector3(1.5, 0.8, 0.45),
	"azalea": Vector3(2.4, 1.2, 0.6), "azalea_b": Vector3(2.4, 0.8, 0.6), "azalea_c": Vector3(2.4, 1.1, 0.6), "seto": Vector3(2.4, 1.3, 0.6), "seto_b": Vector3(2.4, 1.5, 0.6), "cantero": Vector3(2.4, 0.25, 0.55), "cantero_b": Vector3(2.4, 0.25, 0.55),
	"bola": Vector3(0.8, 0.7, 0.8), "bola_f": Vector3(0.8, 0.7, 0.8), "tablero": Vector3(1.7, 1.9, 0.2), "espejo": Vector3(0.12, 2.6, 0.2), "alto": Vector3(0.1, 2.6, 0.2)}
## Los arboles sueltos de cada lugar: cerezos en los pueblos del Fuji, arces rojos en la montaña, pinos en la nieve
const PARKS := {"kioto": ["momiji", "sakura", "haya", "momiji", "zelkova", "pine_a", "momiji"], "takayama": ["momiji", "zelkova", "sakura", "momiji", "cipres", "kaki"], "furukawa": ["momiji", "haya", "sakura", "broad_a", "kaki", "momiji"],
	"suwa": ["zelkova", "momiji", "sakura", "karamatsu", "haya"], "kanazawa": ["pine_a", "momiji", "sakura", "zelkova", "pine_a"], "shirakawa": ["abeto", "momiji", "haya", "sugi", "abedul_b"], "fuji": ["sakura", "sakura", "haya", "pino_rojo", "momiji", "pine_a"],
	"kamikochi": ["abedul", "karamatsu", "abeto", "abedul_b", "pino_rojo"], "oze": ["abedul", "abedul_b", "karamatsu", "abeto"], "magome": ["sugi", "zelkova", "momiji", "cipres", "kaki", "haya"], "miyama": ["sugi", "haya", "kaki", "momiji", "zelkova"],
	"ouchi": ["haya", "kaki", "sugi", "momiji", "abedul_o"], "ine": ["broad_a", "haya", "pine_b", "arbolito"], "miyajima": ["momiji", "zelkova", "pine_a", "momiji", "haya"], "arashiyama": ["momiji", "sakura", "zelkova", "haya", "momiji"],
	"ginzan": ["abeto", "abedul_b", "sugi", "momiji"], "kinosaki": ["sakura", "zelkova", "momiji", "haya"], "sapporo": ["abeto", "abedul", "haya", "karamatsu"], "otaru": ["abedul", "abeto", "haya"], "kamakura": ["sakura", "zelkova", "broad_a", "haya"], "onomichi": ["sakura", "broad_a", "zelkova", "arbolito"]}
## Los arboles de la ladera de cada lugar
const LADERA := {"todos": ["pine_b", "pine_a", "sugi", "cipres", "pine_a"], "magome": ["cipres", "sugi", "sugi_b", "cipres", "pine_b"], "miyama": ["sugi", "sugi_b", "sugi", "cipres", "haya"], "ouchi": ["sugi", "haya", "sugi_b", "pine_b"], "kamikochi": ["abeto", "karamatsu", "abedul", "sugi", "pino_joven"],
	"oze": ["abeto", "abedul", "karamatsu", "abeto"], "ginzan": ["abeto", "sugi", "abedul_b", "pino_joven"], "shirakawa": ["sugi", "sugi_b", "abeto", "cipres"], "arashiyama": ["pine_a", "pine_b", "zelkova", "cipres"], "fuji": ["pino_rojo", "pine_a", "pine_b", "karamatsu"],
	"miyajima": ["pine_a", "haya", "pine_b", "zelkova"], "takayama": ["sugi", "cipres", "pine_b", "karamatsu"], "kinosaki": ["sugi", "haya", "pine_b", "cipres"], "ine": ["pine_b", "haya", "sugi", "pine_a"]}
const PARK := ["broad_a", "sakura", "broad_b", "sakura", "pine_a", "broad_a", "sakura"]
var stalls: Array = []                 ## puestos de comida: [lugar, rumbo, tipo]
var espejos: Array[Transform3D] = []   ## espejos de esquina, para el que refleja de verdad (src/open/espejo_calle.gd)
var machines: Array = []               ## expendedoras: [lugar, rumbo, tipo]


## Sobre la calzada de una ruta del campo.
static func en_ruta(p: Vector3) -> bool:
	if Pais.pts.is_empty():
		return false
	var r := Pais.ruta(p.x, p.z)
	return r.z >= 0.0 and r.x < Pais.ANCHO - Pais.ver[int(r.z)] and absf(r.y - p.y) < 3.0


## Punto local debajo (o pegado al borde) de una via elevada.
static func bajo_via(x: float, z: float, m := 6.6) -> bool:
	var p := Vector2(x, z)
	for r: Dictionary in ShibuyaPlan.data.get("rails", []):
		for i in range(1, r.p.size()):
			if Geometry2D.get_closest_point_to_segment(p, Vector2(r.p[i - 1][0], r.p[i - 1][1]), Vector2(r.p[i][0], r.p[i][1])).distance_squared_to(p) < m * m:
				return true
	return false


## Un cable de poste a poste que cruzaria la via elevada.
static func cruza_via(ax: float, az: float, bx: float, bz: float) -> bool:
	if bajo_via(ax, az) or bajo_via(bx, bz):
		return true
	for r: Dictionary in ShibuyaPlan.data.get("rails", []):
		for i in range(1, r.p.size()):
			if Geometry2D.segment_intersects_segment(Vector2(ax, az), Vector2(bx, bz), Vector2(r.p[i - 1][0], r.p[i - 1][1]), Vector2(r.p[i][0], r.p[i][1])) != null:
				return true
	return false


func build(air: Pausa = null) -> void:
	if field:
		return
	ShibuyaPlan.ensure()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	field = InstanceField.new()
	field.name = "Mobiliario"
	add_to_group("calles_con_espejo")
	add_child(field)
	var p: Dictionary = ShibuyaPlan.data.props
	var snow := float(ShibuyaPlan.cur.info.get("nieve", 0.0)) > 0.1
	var trees: Array = ["pine_a", "broad_b"] if snow else TREES.get(ShibuyaPlan.cur.id, ["broad_b", "broad_a"])
	var park: Array = ["abeto", "abedul_b", "sugi", "pino_joven"] if snow else PARKS.get(ShibuyaPlan.cur.id, PARK)
	if Estilo.arboles:      # ramas peladas en la nieve y cerezos y zelkovas de otra forma (tools/estilo/fractal.gd)
		if snow:
			trees = ["pine_a", "invierno_a"]
			park = ["abeto", "invierno_b", "sugi", "invierno_a"]
		else:
			var otros := func(l: Array) -> Array:
				var o := l.duplicate()
				for q: Array in [["sakura", "cerezo_f"], ["zelkova", "zelkova_f"]]:
					if o.count(q[0]) > 1: o[o.rfind(q[0])] = q[1]
				return o
			park = otros.call(park)
	for k: String in p:
		var l: Array = p[k]
		if k == "rail":
			await _barandas(l, air)
			continue
		var tapados := {}      # atravesarian una autopista elevada o un alero (tools/shibuya/techos.py)
		for i in ShibuyaPlan.data.get("tapados", {}).get(k, []): tapados[int(i) * 4] = true
		for i in range(0, l.size(), 4):
			if air and air.corto(): await air.sigue
			if tapados.has(i): continue
			var q := float(l[i + 2])
			var yaw := atan2(cos(q), sin(q))
			var at := ShibuyaPlan.at(l[i], l[i + 1], 0.14)
			if k in ["lamp", "pole", "tree", "arbol"] and bajo_via(float(l[i]), float(l[i + 1])):      # nada alto debajo del viaducto del tren
				continue
			if en_ruta(at):      # donde el barrio termina, la ruta del campo entra unos metros: nada en la calzada
				continue
			if k != "lamp" and ShibMarks.blocks(ShibuyaPlan.cur, at):
				continue
			match k:
				"lamp":
					if l[i + 3] < 1.5:
						_put("lamp", at, yaw, 2, 1.0, false)
						field.add("halo", _halo(), Transform3D(Basis(Vector3.UP, yaw), at), 2, Color(0, 0, 0, 0), false)
					else:
						_furn("jp_farola", at, yaw, 1, false)
					_solid(Vector3(0.22, 4, 0.22), at)
				"bikes": _box("jp_bicis", at, yaw)
				"bin": _box("jp_reciclaje", at, yaw)
				"pole":
					at.y -= 0.14
					_furn("jp_poste", at, yaw, 2)
					_solid(Vector3(0.3, 4, 0.3), at)
				"tree":
					var id: String = trees[(i / 4) % trees.size()]
					var sc := float(l[i + 3])
					if ShibuyaPlan.cur.id == "shibuya":
						sc = minf(sc * 1.36, 1.0)
					_tree(id, at, sc, q)
					field.add("lejos_" + id, Models.tree(id)[1], Transform3D(Basis(Vector3.UP, q).scaled(Vector3.ONE * sc), at), 2, Color(0, 0, 0, 0), false)
					field.start_at("lejos_" + id, 86.0)
				"arbol":      # arboles de los parques: sin tronco solido lejos de la vista, todos distintos
					var id: String = park[(i / 4) % park.size()]
					var sc := float(l[i + 3])
					at.y -= 0.05
					_tree(id, at, sc, q)
					field.add("lejos_" + id, Models.tree(id)[1], Transform3D(Basis(Vector3.UP, q).scaled(Vector3.ONE * sc), at), 2, Color(0, 0, 0, 0), false)
					field.start_at("lejos_" + id, 86.0)
					if snow and (i / 4) % 7 == 3:
						_muneco(at, q)
					else:
						_piso(at, i, ["m_claro", "m_hojarasca", "m_claro", "m_matorral", "m_piedras"], 0.45)
				"pino", "bambu":      # bosque de la ladera: de lejos son dos planos, para que se vea entero sin pesar
					var pine := k == "pino"
					var mix: Array = LADERA.get(ShibuyaPlan.cur.id, LADERA.todos)
					var id: String = mix[PaisDetalle._az(i, k.length(), 81) * mix.size()] if pine else "bambu"
					var xf := Transform3D(Basis(Vector3.UP, q).scaled(Vector3.ONE * float(l[i + 3])), at + Vector3.DOWN * (0.15 + _cae(at, 0.7 * float(l[i + 3]))))
					var t: Array = Models.tree(id) if pine else Models.bambu()
					field.add("arbol_" + id, t[0], xf, 0, Color(0, 0, 0, 0), false)
					field.add("lejos_" + id, t[1], xf, 4 if pine else 2, Color(0, 0, 0, 0), false)
					field.start_at("lejos_" + id, 86.0 if not pine else 84.0)
					_piso(at, i, ["m_sombra", "m_sombra", "m_piedras", "m_tocon", "m_hojarasca", "m_matorral", "m_tronco", "m_rocas"] if pine else ["m_hojarasca", "m_sombra", "m_piedras"], 0.75 if pine else 0.35)
				"hydrant", "planter", "sign_post":
					_put({"sign_post": "sign_parking" if (i / 4) % 2 else "sign_speed"}.get(k, k), at, yaw, 0)
					if k == "planter":
						_solid(Vector3(1.2, 0.6, 1.2), at, yaw)
	for v: Array in ShibuyaPlan.data.vend:
		if air and air.corto(): await air.sigue
		var at := _spot(v)
		var yaw := atan2(cos(v[2]), sin(v[2]))
		_box("jp_expendedora%d" % int(v[3]), at, yaw)
		if not Models.lite: field.add("luz_expendedora", luz_maquina(), Transform3D(Basis(Vector3.UP, yaw), at), 1, Color.TRANSPARENT, false)
		if not Estilo.mundo and not Models.lite:
			field.add("marco_expendedora", _detalle_maquina(), Transform3D(Basis(Vector3.UP, yaw), at), 0, Color.TRANSPARENT, false)
		machines.append([at, yaw, int(v[3])])
	await _estaciona(ShibuyaPlan.data.get("autos", []), air)
	for v: Array in ShibuyaPlan.data.get("plaza", []):      # placitas en los terrenos que quedaron vacios
		if air and air.corto(): await air.sigue
		var at := _spot([v[1], v[2]])
		if v[0] == "tree":
			var id: String = trees[hash(at.snappedf(0.1)) % trees.size()]
			_tree(id, at, float(v[4]), float(v[3]))
			field.add("lejos_" + id, Models.tree(id)[1], Transform3D(Basis(Vector3.UP, float(v[3])).scaled(Vector3.ONE * float(v[4])), at), 2, Color(0, 0, 0, 0), false)
			field.start_at("lejos_" + id, 86.0)
			continue
		var yaw := atan2(cos(v[3]), sin(v[3]))
		if v[0] == "bikes":
			field.add("jp_bici", Models.japon("bici"), Transform3D(Basis(Vector3.UP, yaw), at), 0, Color(0, 0, 0, 0), false)
		else:
			_put(v[0], at, yaw, 0)
		_solid({"planter": Vector3(1.2, 0.6, 1.2), "bench": Vector3(1.7, 0.45, 0.6)}.get(v[0], Vector3(1.6, 0.9, 1.6)), at, yaw)
	for v: Array in ShibuyaPlan.data.yatai:
		if air and air.corto(): await air.sigue
		var at := _spot(v)
		var yaw := atan2(cos(v[2]), sin(v[2]))
		_furn("jp_yatai%d" % int(v[3]), at, yaw, 1)
		_solid(Vector3(2.7, 1.1, 1.5), at, yaw)
		stalls.append([at, yaw, int(v[3])])
	for v: Array in ShibuyaPlan.data.extra:
		if air and air.corto(): await air.sigue
		_box(v[0], _spot([v[1], v[2]]), atan2(cos(v[3]), sin(v[3])))
	for v: Array in ShibuyaPlan.data.get("roji", []):      # pasillos: muros, macetas, aires, faroles de poste y ropa tendida
		if air and air.corto(): await air.sigue
		var at := _spot([v[1], v[2]]) + Vector3(0, float(v[4]), 0)
		var yaw := atan2(cos(v[3]), sin(v[3]))
		var lejos := 1 if v[0] in ["bloques", "reja", "farol"] else 0
		field.add("roji_" + v[0], Models.roji(v[0]), Transform3D(Basis(Vector3.UP, yaw), at), lejos, Color(0, 0, 0, 0), lejos == 1 and v[0] != "farol")
		if SOLIDOS.has(v[0]):
			var b: Vector3 = SOLIDOS[v[0]]
			_solid(b, at + Vector3(sin(yaw), 0, cos(yaw)) * b.z * 0.5, yaw)

	for v: Array in ShibuyaPlan.data.get("barrio", []):      # vida de barrio (tools/shibuya/barrio.py): cercos de azalea, setos, canteros, espejos de esquina, carteleras, basura, transformadores
		if air and air.corto(): await air.sigue
		if v[0] == "copa":      # arbol de jardin que asoma por encima del cerco
			var c := _spot([v[1], v[2]]) - Vector3(0, 0.1, 0)
			if ShibMarks.blocks(ShibuyaPlan.cur, c):
				continue
			var id: String = park[hash(c.snappedf(0.1)) % park.size()]
			var sc := float(v[4]) * (1.0 if Models.tree(id)[0].get_aabb().size.y < 9.0 else 0.7)
			_tree(id, c, sc, float(v[3]))
			field.add("lejos_" + id, Models.tree(id)[1], Transform3D(Basis(Vector3.UP, float(v[3])).scaled(Vector3.ONE * sc), c), 2, Color(0, 0, 0, 0), false)
			field.start_at("lejos_" + id, 86.0)
			continue
		var at := _spot([v[1], v[2]]) + Vector3(0, float(v[4]) - 0.14, 0)
		if v[0] != "trafo" and ShibMarks.blocks(ShibuyaPlan.cur, at):
			continue
		var yaw := atan2(cos(v[3]), sin(v[3]))
		var lejos := 0 if v[0] in ["bola", "bola_f", "cantero", "cantero_b", "basura"] else 1
		field.add("roji_" + v[0], Models.roji(v[0]), Transform3D(Basis(Vector3.UP, yaw), at), lejos, Color(0, 0, 0, 0), lejos == 1 and v[0] not in ["hiedra", "espejo", "alto"])
		if v[0] == "espejo": espejos.append(Transform3D(Basis(Vector3.UP, yaw), at))
		if SOLIDOS.has(v[0]):
			var b: Vector3 = SOLIDOS[v[0]]
			_solid(b, at + Vector3(sin(yaw), 0, cos(yaw)) * b.z * 0.5, yaw)
	for v: Array in ShibuyaPlan.data.get("japon", []):      # gatos de la suerte, darumas, capsulas, puestos de feria, faroles de piedra...
		if air and air.corto(): await air.sigue
		var at := _spot([v[1], v[2]])
		var yaw := atan2(cos(v[3]), sin(v[3]))
		var m := Models.japon(v[0])
		var b := m.get_aabb()
		var big := b.size.y > 1.7
		field.add("jp_" + String(v[0]), m, Transform3D(Basis(Vector3.UP, yaw), at), 1 if big else 0, Color(0, 0, 0, 0), big)
		if v[0] == "koinobori":
			_solid(Vector3(0.3, 4.0, 0.3), at, yaw)
		elif v[0] != "sombrilla":
			_solid(Vector3(b.size.x * 0.9, b.size.y, b.size.z * 0.9), at, yaw)
		else:
			_solid(Vector3(1.7, 0.45, 0.8), at + Vector3(sin(yaw), 0, cos(yaw)) * 0.75, yaw)


## Estacionamientos por hora: lineas blancas, cartel y autos que se pueden robar. [x, z, rumbo, lugares, semilla]
func _estaciona(l: Array, air: Pausa) -> void:
	if l.is_empty():
		return
	var raya := BoxMesh.new()
	raya.size = Vector3(0.12, 0.02, 5.0)
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.92, 0.93, 0.95)
	blanco.roughness = 0.9
	raya.material = blanco
	var ids: Array = ["nimbo_hatch", "aurora_sedan", "brisa_hatch", "kodiak_suv"].map(func(i: String) -> String: return TrafficKit.comun(i))
	var rng := RandomNumberGenerator.new()
	for v: Array in l:
		if air and air.corto(): await air.sigue
		rng.seed = int(v[4])
		var f := Vector3(cos(v[2]), 0, sin(v[2]))
		var r := Vector3(-f.z, 0, f.x)
		var yaw := atan2(f.x, f.z)
		var o := Vector3(v[0], 0, v[1])
		var n := int(v[3])
		for i in n + 1:
			var q := _spot2(o + r * (i - n * 0.5) * 2.6)
			field.add("linea_est", raya, Transform3D(Basis(Vector3.UP, yaw), q + Vector3.UP * 0.02), 1, Color(0, 0, 0, 0), false)
			if i == n or rng.randf() > 0.62:
				continue
			var id: String = ids[rng.randi() % ids.size()]
			var at := _spot2(o + r * (i - n * 0.5 + 0.5) * 2.6)
			var xf := Transform3D(Basis(Vector3.UP, yaw + (PI if rng.randf() < 0.7 else 0.0)), at)
			var t := TrafficKit.info(id)
			parked.append([id, xf, TrafficKit.paint(rng.randi())])
			field.add("p_" + id, TrafficKit.mesh(id), xf, 1, parked[-1][2])
			_solid(Vector3(t.W, float(t.H) * 0.9, t.L), at, xf.basis.get_euler().y)
		_put("sign_parking", _spot2(o + r * (n * 0.5 + 0.35) * 2.6 + f * 2.6), yaw, 0)


static func _spot2(p: Vector3) -> Vector3: return _spot([p.x, p.z])


## Muneco de nieve al lado de un arbol de plaza, en los lugares nevados.
func _muneco(at: Vector3, a: float) -> void:
	var w: Ward = ShibuyaPlan.cur
	var p := at + Vector3(cos(a), 0, sin(a)) * 2.1
	p.y = w.height(p.x, p.z)
	if absf(p.y - at.y) > 0.6 or ShibMarks.blocks(w, p):
		return
	var m := Models.japon("muneco")
	field.add("jp_muneco", m, Transform3D(Basis(Vector3.UP, PI * 0.5 - a), p), 0, Color(0, 0, 0, 0), true)
	_solid(Vector3(0.7, 1.2, 0.7), p)


## Cuanto baja el suelo a `r` metros de un punto: lo que hay que hundir algo ancho para que no quede colgado del lado de la bajada.
static func _cae(at: Vector3, r: float) -> float:
	var w: Ward = ShibuyaPlan.cur
	var y := w.height(at.x, at.z)
	var m := y
	for q: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		m = minf(m, w.height(at.x + q.x, at.z + q.y))
	return minf(y - m, r)


## Lo que hay en el suelo alrededor de un arbol: helechos, hojas, ramas, piedras. Nunca sobre una calle ni en un piso a otra altura.
func _piso(at: Vector3, i: int, cuales: Array, cuanto: float) -> void:
	if PaisDetalle._az(i, 1, 82) > cuanto or not Estilo.mundo:
		return
	var a := PaisDetalle._az(i, 2, 83) * TAU
	var p := at + Vector3(cos(a), 0, sin(a)) * lerpf(1.6, 2.8, PaisDetalle._az(i, 3, 84))
	var w: Ward = ShibuyaPlan.cur
	var h := func(x: float, z: float) -> float: return w.height(x, z)
	p.y = h.call(p.x, p.z)
	if absf(p.y - at.y) > 1.6 or ShibMarks.blocks(w, p):
		return
	for q: Vector2 in [Vector2(2.4, 0), Vector2(-2.4, 0), Vector2(0, 2.4), Vector2(0, -2.4), Vector2.ZERO]:
		if w.surface(p + Vector3(q.x, 0, q.y)) == "asphalt":
			return
	var n := Vector3(h.call(p.x - 1.2, p.z) - h.call(p.x + 1.2, p.z), 2.4, h.call(p.x, p.z - 1.2) - h.call(p.x, p.z + 1.2)).normalized()
	var id: String = cuales[int(PaisDetalle._az(i, 4, 85) * cuales.size())]
	if id in ["m_tronco", "m_rocas"]:      # lo grande, solo donde el suelo es parejo: en un quiebre de la ladera una punta queda en el aire
		var hueco := 0.0
		for q: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
			hueco = maxf(hueco, p.y - (n.x * q.x + n.z * q.y) / n.y - float(h.call(p.x + q.x, p.z + q.y)))
		if hueco > 0.35:
			return
		p.y -= hueco
	field.add(id, Models.mancha(id.substr(2)), Transform3D((Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, a * 3.0)).scaled(Vector3.ONE * lerpf(0.75, 1.15, PaisDetalle._az(i, 5, 86))), p - Vector3.UP * 0.03), 0, Color(0, 0, 0, 0), false)
	field.reach_at(id, PaisDetalle.SUELO[GraphicsSettings.level] * (1.5 if id in ["m_tronco", "m_rocas"] else 1.0))


## Una expendedora o un puesto roto no se puede usar.
func _unplug(out: Array) -> Array:
	var l: Array = [[], []]
	for k in 2:
		var all := machines if k == 0 else stalls
		for i in range(all.size() - 1, -1, -1):
			if out.any(func(q: Array) -> bool: return q[1].origin.distance_squared_to(all[i][0]) < 0.3):
				l[k].append(all[i])
				all.remove_at(i)
	return l


func _plug(l: Array) -> void:
	if l.size() == 2:
		machines.append_array(l[0])
		stalls.append_array(l[1])


static func _spot(v: Array) -> Vector3: return ShibuyaPlan.at(float(v[0]), float(v[1]), 0.14)


var _lit: Dictionary = {}
func _mesh(id: String, m: Mesh) -> Mesh:
	if not _lit.has(id):
		_lit[id] = WorldMaterials.street(m)
		if id.begins_with("jp_expendedora"):
			for s in _lit[id].get_surface_count():
				var v := _lit[id].surface_get_material(s) as ShaderMaterial
				if v and v.shader.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u.name == "vitrina"):
					v = v.duplicate()
					v.set_shader_parameter("vitrina", 1.0)
					_lit[id].surface_set_material(s, v)
	return _lit[id]


func _put(id: String, at: Vector3, yaw := 0.0, radius := 1, sc := 1.0, shadow := true) -> void:
	field.add(id, _mesh(id, Models.street(id)), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at), radius, Color(0, 0, 0, 0), shadow)


const PANEL := 1.9      ## largo del modelo jp_baranda, de poste a poste

## Vallas de vereda: cada fila es continua (los paneles comparten poste), sigue la curva y la pendiente, y es solida.
func _barandas(l: Array, air: Pausa) -> void:
	var llega: Vector3 = ShibuyaPlan.cur.info.station      # donde se baja del tren queda abierto
	for posts: PackedVector2Array in filas(l):
		if air and air.corto(): await air.sigue
		var a := ShibuyaPlan.at(posts[0].x, posts[0].y, 0.14)
		for i in range(1, posts.size()):
			var b := ShibuyaPlan.at(posts[i].x, posts[i].y, 0.14)
			var d := b - a
			var plano := Vector3(d.x, 0, d.z)
			var m := (a + b) * 0.5
			if absf(d.y) < 0.6 and Vector2(posts[i] + posts[i - 1]).distance_to(Vector2(llega.x, llega.z) * 2.0) > 4.0 and not ShibMarks.blocks(ShibuyaPlan.cur, m):
				var x := plano.normalized()
				field.add("jp_baranda", _mesh("jp_baranda", Models.furn("jp_baranda")), Transform3D(Basis(d / PANEL, Vector3.UP, x.cross(Vector3.UP)), m), 0, Color(0, 0, 0, 0), false)
				_solid(Vector3(plano.length(), 0.84 + absf(d.y), 0.1), Vector3(m.x, minf(a.y, b.y), m.z), atan2(-x.z, x.x))
			a = b


## Los puntos sueltos del plano (x, z, giro, 1) -> filas de postes. Saca las que corren pegadas a otra y las de un solo panel.
static func filas(l: Array) -> Array:
	var runs: Array = []
	var ult := Vector2.INF
	var dir := Vector2.ZERO
	for i in range(0, l.size(), 4):
		var c := Vector2(l[i], l[i + 1])
		var t := (c - ult).normalized() if ult.is_finite() else Vector2.ZERO
		if not ult.is_finite() or ult.distance_to(c) > 2.6 or dir != Vector2.ZERO and t.dot(dir) < 0.7:
			runs.append(PackedVector2Array())
			t = Vector2.ZERO
		runs[-1].append(c)
		ult = c
		dir = t
	runs.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return a.size() > b.size())
	var hechas := {}      # celda de 2 m -> centros ya puestos
	var out: Array = []
	for r: PackedVector2Array in runs:
		var tramo := PackedVector2Array()
		var partes: Array = []
		for c: Vector2 in r:
			var k := Vector2i((c / 2.0).floor())
			var libre := true
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					for q: Vector2 in hechas.get(k + Vector2i(dx, dz), []):
						if q.distance_to(c) < 1.95: libre = false
			if libre:
				tramo.append(c)
			elif not tramo.is_empty():
				partes.append(tramo)
				tramo = PackedVector2Array()
		if not tramo.is_empty(): partes.append(tramo)
		for q: PackedVector2Array in partes:
			if q.size() < 2: continue
			for c: Vector2 in q:
				var k := Vector2i((c / 2.0).floor())
				if not hechas.has(k): hechas[k] = []
				hechas[k].append(c)
			for vuelta in 3:      # alisa el zigzag de los cambios de ancho
				var n := q.duplicate()
				for i in range(1, q.size() - 1):
					n[i] = q[i] * 0.5 + (q[i - 1] + q[i + 1]) * 0.25
				q = n
			var postes := PackedVector2Array([q[0] - (q[1] - q[0]).normalized() * PANEL * 0.5])
			for i in range(1, q.size()): postes.append((q[i - 1] + q[i]) * 0.5)
			postes.append(q[-1] + (q[-1] - q[-2]).normalized() * PANEL * 0.5)
			out.append(postes)
	return out


func _furn(id: String, at: Vector3, yaw: float, radius := 0, shadow := true) -> void:
	field.add(id, _mesh(id, Models.furn(id)), Transform3D(Basis(Vector3.UP, yaw), at), radius, Color(0, 0, 0, 0), shadow)


func _box(id: String, at: Vector3, yaw: float) -> void:
	_furn(id, at, yaw)
	var b := Models.furn_box(id)
	_solid(b.size, at + Basis(Vector3.UP, yaw) * Vector3(b.get_center().x, 0, b.get_center().z), yaw)


## Cada farol cercano: [base, foco].
func lamps(p: Vector3) -> Array:
	var o: Array = super(p)
	for t: Transform3D in field.near("jp_farola", p, 1):
		o.append([t.origin, t.origin + Vector3(0, 4.3, 0)])
	for t: Transform3D in field.near("roji_farol", p, 1):
		o.append([t.origin - Vector3(0, 4.2, 0), t.origin + t.basis.z * 1.1 + Vector3(0, 0.55, 0)])
	for s: Array in stalls:
		if s[0].distance_squared_to(p) < 3600.0:
			o.append([s[0], s[0] + Vector3(sin(s[1]), 2.2, cos(s[1]))])
	return o


## Una sola malla compartida por los tres colores, sólo para la vista cercana.
## Vidrio iluminado y luz en la vereda: una sola pieza para todas las maquinas (shaders/expendedora.gdshader).
static var _luz_maq: ArrayMesh
static func luz_maquina() -> Mesh:
	if _luz_maq:
		return _luz_maq
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var n := PackedVector3Array()
	for q: Array in [[Vector3(-0.45, 0.80, 0.4175), Vector3(0.90, 0, 0), Vector3(0, 0.92, 0), 0.0], [Vector3(-1.25, 0.03, 0.40), Vector3(2.5, 0, 0), Vector3(0, 0, 1.9), 1.0]]:
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
			v.append(q[0] + q[1] * e.x + q[2] * e.y); u.append(e); u2.append(Vector2(q[3], 0)); c.append(Color.WHITE); n.append(Vector3.UP if q[3] > 0.5 else Vector3.BACK)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = c
	_luz_maq = ArrayMesh.new()
	_luz_maq.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/expendedora.gdshader")
	_luz_maq.surface_set_material(0, s)
	return _luz_maq


func _detalle_maquina() -> Mesh:
	const CLAVE := "marco_expendedora"
	if _lit.has(CLAVE):
		return _lit[CLAVE]
	var b := MeshBuffer.new()
	var goma := Color("1c2732")
	var acero := Color("82949f")
	for lado: float in [-1.0, 1.0]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(lado * 0.463, 1.26, 0.396)), Vector3(0.026, 0.98, 0.06), goma, true)
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.26 + lado * 0.48, 0.395)), Vector3(0.95, 0.032, 0.06), acero, true)
	for fila in 3:
		var y := 0.794 + fila * 0.30
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, y, 0.418)), Vector3(0.90, 0.044, 0.012), goma, true)
		for i in 11:
			var x := -0.39 + i * 0.078
			var color := Color("f2594e") if i % 4 == 0 else Color("6fcfff")
			b.box(Transform3D(Basis.IDENTITY, Vector3(x, y, 0.428)), Vector3(0.052, 0.017, 0.01), color, true)
	for i in 6:
		b.box(Transform3D(Basis.IDENTITY, Vector3(0.35, 0.13 + i * 0.022, 0.364)), Vector3(0.18, 0.012, 0.01), goma, true)
	b.box(Transform3D(Basis.IDENTITY, Vector3(-0.06, 0.30, 0.39)), Vector3(0.65, 0.03, 0.08), acero, true)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0.34, 0.58, 0.374)), Vector3(0.12, 0.019, 0.016), goma, true)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	m.surface_set_material(0, WorldMaterials.get_role("gloss"))
	_lit[CLAVE] = m
	return m

class_name ShibStreet
extends CitySectors
## Mobiliario de las calles de Shibuya: faroles, postes, barandas, bicicletas, arboles, expendedoras y puestos. Mismo manejo que en la ciudad.

const TREES := {"akihabara": ["ginkgo", "broad_b", "ginkgo"], "tokio": ["sakura", "broad_b", "sakura", "broad_a"], "osaka": ["ginkgo", "ginkgo", "broad_a"], "sapporo": ["pine_a", "broad_a"], "kioto": ["momiji", "broad_b", "sakura"],
	"yokohama": ["ginkgo", "broad_a"], "nagoya": ["broad_a", "ginkgo", "broad_b"], "fukuoka": ["broad_a", "sakura"], "hiroshima": ["sakura", "broad_b", "broad_a"], "kanazawa": ["momiji", "pine_a", "sakura"]}
const SOLIDOS := {"bloques": Vector3(2.4, 1.5, 0.2), "reja": Vector3(2.4, 1.8, 0.2), "macetas": Vector3(2.0, 0.6, 0.5), "aire": Vector3(1.5, 0.8, 0.45)}
## Los arboles sueltos de cada lugar: cerezos en los pueblos del Fuji, arces rojos en la montaña, pinos en la nieve
const PARKS := {"kioto": ["momiji", "sakura", "momiji", "broad_b", "pine_a", "momiji"], "takayama": ["momiji", "broad_a", "sakura", "momiji", "pine_a"], "furukawa": ["momiji", "broad_b", "sakura", "broad_a", "momiji"],
	"suwa": ["broad_a", "momiji", "sakura", "pine_b", "broad_b"], "kanazawa": ["pine_a", "momiji", "sakura", "pine_a", "broad_b"], "shirakawa": ["pine_a", "momiji", "broad_a", "pine_b"], "fuji": ["sakura", "sakura", "broad_b", "sakura", "momiji", "pine_a"]}
const PARK := ["broad_a", "sakura", "broad_b", "sakura", "pine_a", "broad_a", "sakura"]
var stalls: Array = []                 ## puestos de comida: [lugar, rumbo, tipo]
var machines: Array = []               ## expendedoras: [lugar, rumbo, tipo]


func build(air: Pausa = null) -> void:
	if field:
		return
	ShibuyaPlan.ensure()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	field = InstanceField.new()
	field.name = "Mobiliario"
	add_child(field)
	var p: Dictionary = ShibuyaPlan.data.props
	var snow := float(ShibuyaPlan.cur.info.get("nieve", 0.0)) > 0.1
	var trees: Array = ["pine_a", "broad_b"] if snow else TREES.get(ShibuyaPlan.cur.id, ["broad_b", "broad_a"])
	var park: Array = ["pine_a", "broad_a", "pine_b", "pine_a"] if snow else PARKS.get(ShibuyaPlan.cur.id, PARK)
	for k: String in p:
		var l: Array = p[k]
		for i in range(0, l.size(), 4):
			if air and air.corto(): await air.sigue
			var q := float(l[i + 2])
			var yaw := atan2(cos(q), sin(q))
			var at := ShibuyaPlan.at(l[i], l[i + 1], 0.14)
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
				"rail": _furn("jp_baranda", at, yaw, 0, false)
				"bikes": _box("jp_bicis", at, yaw)
				"bin": _box("jp_reciclaje", at, yaw)
				"pole":
					at.y -= 0.14
					_furn("jp_poste", at, yaw, 2)
					_solid(Vector3(0.3, 4, 0.3), at)
				"tree":
					var id: String = trees[(i / 4) % trees.size()]
					var sc := float(l[i + 3])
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
				"pino", "bambu":      # bosque de la ladera: de lejos son dos planos, para que se vea entero sin pesar
					var pine := k == "pino"
					var id: String = ("pine_b" if (i / 4) % 5 < 2 else "pine_a") if pine else "bambu"
					var xf := Transform3D(Basis(Vector3.UP, q).scaled(Vector3.ONE * float(l[i + 3])), at + Vector3.DOWN * 0.15)
					var t: Array = Models.tree(id) if pine else Models.bambu()
					field.add("arbol_" + id, t[0], xf, 0, Color(0, 0, 0, 0), false)
					field.add("lejos_" + id, t[1], xf, 4 if pine else 2, Color(0, 0, 0, 0), false)
					field.start_at("lejos_" + id, 86.0 if not pine else 84.0)
				"hydrant", "planter", "sign_post":
					_put({"sign_post": "sign_parking" if (i / 4) % 2 else "sign_speed"}.get(k, k), at, yaw, 0)
					if k == "planter":
						_solid(Vector3(1.2, 0.6, 1.2), at, yaw)
	for v: Array in ShibuyaPlan.data.vend:
		if air and air.corto(): await air.sigue
		var at := _spot(v)
		var yaw := atan2(cos(v[2]), sin(v[2]))
		_box("jp_expendedora%d" % int(v[3]), at, yaw)
		machines.append([at, yaw, int(v[3])])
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
	return _lit[id]


func _put(id: String, at: Vector3, yaw := 0.0, radius := 1, sc := 1.0, shadow := true) -> void:
	field.add(id, _mesh(id, Models.street(id)), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at), radius, Color(0, 0, 0, 0), shadow)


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

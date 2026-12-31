class_name CitySectors
extends Node3D
## Detalle a nivel de calle: farolas, semaforos, arboles, bancos, paradas, autos estacionados, balcones, techos, parques y casas del barrio.

const S := CityBuilder.WALK_Y
var field: InstanceField
var solids: Dictionary = {}             ## celda -> [[forma, transform]]: colisiones que se crean cerca del jugador
var _bodies: Dictionary = {}
var _at := Vector2i(9999, 0)
var signals: Array = []                 ## [posicion, rumbo de los autos que atiende] de cada semaforo
var parked: Array = []                  ## autos estacionados [modelo, transform, color]
var spots: Array = []                   ## asientos y puntos de charla para peatones


func build() -> void:
	if field:
		return
	CityPlan.ensure()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	field = InstanceField.new()
	field.name = "Mobiliario"
	add_child(field)
	_streets()
	for b: Vector2i in CityPlan.blocks:
		_block(CityPlan.blocks[b])
	_airport()


## Saca lo que invade una carrera callejera: `free` dice cuanto hay que dejar libre desde el eje en cada muestra.
func clear_path(path: PackedVector3Array, free: PackedFloat32Array) -> void:
	var near := {}
	for i in path.size():
		var k := field.key(path[i])
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var c := k + Vector2i(dx, dz)
				if not near.has(c):
					near[c] = []
				near[c].append(i)
	var clear := func(p: Vector3, c: Vector2i) -> bool:
		for i: int in near[c]:
			if absf(p.x - path[i].x) < free[i] + 2.0 and Vector2(p.x - path[i].x, p.z - path[i].z).length() < free[i]:
				return false
		return true
	for c: Vector2i in solids:
		if near.has(c):
			solids[c] = solids[c].filter(func(e: Array) -> bool: return clear.call(e[1].origin, c))
	field.keep(near.keys(), clear)


func build_now(p: Vector3) -> void:
	build()
	update(p, true)


func update(p: Vector3, now := false) -> void:
	field.update(p, now)
	var k := field.key(p)
	if k != _at:
		_at = k
		for c: Vector2i in _bodies.keys():
			if maxi(absi(c.x - k.x), absi(c.y - k.y)) > 2:
				_bodies[c].queue_free()
				_bodies.erase(c)
		_queue.clear()
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var c := k + Vector2i(dx, dz)
				if not _bodies.has(c) and solids.has(c):
					if dx == 0 and dz == 0:
						_body(c)
					else:
						_queue.append(c)
	while not _queue.is_empty():      # de a una celda por cuadro
		_body(_queue.pop_back())
		if not now:
			break


var _queue: Array = []
func _body(c: Vector2i) -> void:
	var b := StaticBody3D.new()
	for e: Array in solids[c]:
		var cs := CollisionShape3D.new()
		cs.shape = e[0]
		cs.transform = e[1]
		b.add_child(cs)
	add_child(b)
	_bodies[c] = b


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var s := BoxShape3D.new()
	s.size = size
	var k := field.key(at)
	if not solids.has(k):
		solids[k] = []
	solids[k].append([s, Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, size.y * 0.5, 0))])


## Saca el bloque solido de una pieza suelta: [casillero, solido] o vacio si no tenia. `pone_solido` lo devuelve.
func saca_solido(at: Vector3) -> Array:
	var c := field.key(at)
	for s: Array in solids.get(c, []):
		var o: Vector3 = s[1].origin
		if Vector2(o.x - at.x, o.z - at.z).length() < 0.3 and s[0].size.x < 3.0 and s[0].size.z < 3.0:
			solids[c].erase(s)
			_rebody(c)
			return [c, s]
	return []


func pone_solido(e: Array) -> void:
	if e.is_empty(): return
	if not solids.has(e[0]): solids[e[0]] = []
	solids[e[0]].append(e[1])
	_rebody(e[0])


const FIRM := ["halo", "farol", "poste", "lamp", "grada", "gas_", "p_", "helipad", "crane", "antenna"]      ## lo que no se rompe
const FRAIL := ["jp_", "roji_", "arbol_", "bin", "hydrant", "planter", "totem", "sign_", "bench", "fence", "goal", "hoop", "dumpster"]


## Rompe el mobiliario cercano: [[modelo, lugar], ...], solidos y expendedoras que saco.
func smash(at: Vector3, r: float) -> Array:
	var out: Array = field.take(at, r, func(id: String) -> bool: return not FIRM.any(func(k: String) -> bool: return id.contains(k)) and FRAIL.any(func(k: String) -> bool: return id.begins_with(k)))
	var hard: Array = []
	if out.is_empty():
		return [out, hard, []]
	var c := field.key(at)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := c + Vector2i(dx, dz)
			if not solids.has(k):
				continue
			var stay: Array = []
			for s: Array in solids[k]:
				var o: Vector3 = s[1].origin
				var near: bool = o.distance_to(at) < r + 3.0 and s[0].size.x < 4.0 and s[0].size.z < 4.0 and out.any(func(q: Array) -> bool: return Vector2(q[1].origin.x - o.x, q[1].origin.z - o.z).length() < 1.0)
				if near: hard.append([k, s])
				else: stay.append(s)
			if stay.size() != solids[k].size():
				solids[k] = stay
				_rebody(k)
	return [out, hard, _unplug(out)]


func mend(items: Array, hard: Array, plugs: Array) -> void:
	for q: Array in items:
		field.give(q[0], q[2])
	var redo := {}
	for h: Array in hard:
		solids[h[0]].append(h[1])
		redo[h[0]] = true
	for k: Vector2i in redo:
		_rebody(k)
	_plug(plugs)


func _unplug(_out: Array) -> Array: return []
func _plug(_l: Array) -> void: pass


func _rebody(k: Vector2i) -> void:
	if _bodies.has(k):
		_bodies[k].queue_free()
		_bodies.erase(k)
		_body(k)


## Saca de la calle el auto estacionado `i`: deja de dibujarse y de chocar.
func take_parked(i: int) -> void:
	var e: Array = parked[i]
	var at: Vector3 = e[1].origin
	parked.remove_at(i)
	field.drop("p_" + e[0], at)
	var k := field.key(at)
	if solids.has(k):
		solids[k] = solids[k].filter(func(s: Array) -> bool: return Vector2(s[1].origin.x - at.x, s[1].origin.z - at.z).length_squared() > 0.04 or s[0].size.z < 2.5)
		if _bodies.has(k):
			_bodies[k].queue_free()
			_bodies.erase(k)
			_body(k)


func _put(id: String, at: Vector3, yaw := 0.0, radius := 1, sc := 1.0, shadow := true) -> void:
	field.add(id, Models.street(id), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at), radius, Color(0, 0, 0, 0), shadow)


func _tree(id: String, at: Vector3, sc := 1.0, yaw := 0.0) -> void:
	var t := Models.tree(id)
	field.add("arbol_" + id, t[0], Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at), 1)
	_solid(Vector3(0.35, 3, 0.35), at)
	var pelado := id in ["seco", "invierno_a", "invierno_b"]
	if not pelado and not id.begins_with("pin") and not id in ["sugi", "sugi_b", "cipres", "abeto", "bambu"]:
		Hojarasca.anota(at, id, sc)
	if not pelado and sc > 0.45:      # despues de llover sigue goteando la copa
		var u := Vector3(cos(yaw), 0, -sin(yaw)) * 1.5 * sc
		Cables.anota(at + u + Vector3(0, 3.1 * sc, 0), at - u + Vector3(0, 2.8 * sc, 0), 0.0, 3.1 * sc, true)


func _car(at: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var ids := ["aurora_sedan", "nimbo_hatch", "kodiak_suv", "brisa_hatch", "pampa_pickup", "aurora_wagon", "centella_coupe", "nido_van", "duna_4x4", "nimbo_hatch"] + TrafficKit.de_calle().slice(0, 4) + Array(TrafficKit.motos_de_calle().slice(0, 2))
	parked.append([TrafficKit.comun(ids[rng.randi() % ids.size()]), Transform3D(Basis(Vector3.UP, yaw), at), TrafficKit.paint(rng.randi())])


func _streets() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for j in CityPlan.NZ + 1:
		for i in CityPlan.NX + 1:
			var a := CityPlan.node(i, j)
			for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var bn := Vector2i(i, j) + dir
				if not CityPlan.has_road(Vector2i(i, j), bn):
					continue
				var f := Vector3(dir.x, 0, dir.y)
				var r := Vector3(-f.z, 0, f.x)
				for k in 3:
					var at := a + f * (16.667 + k * 33.333)
					for s in [-1, 1]:
						if Lots.blocked(at + r * s * 9.7, 0.2):
							continue
						# El brazo de la farola mira a la calzada
						_put("lamp", at + r * s * 9.7 + Vector3(0, S, 0), atan2(-(r * s).x, -(r * s).z), 2, 1.0, false)
						_solid(Vector3(0.25, 4, 0.25), at + r * s * 9.7)
						field.add("halo", _halo(), Transform3D(Basis(Vector3.UP, atan2(-(r * s).x, -(r * s).z)), at + r * s * 9.7 + Vector3(0, S, 0)), 2, Color(0, 0, 0, 0), false)
				# Arboles, bancos y tachos en la vereda
				var d := CityPlan.district_at(a + f * 50 + r * 20)
				for s in [-1, 1]:
					var veg: String = "palm_a" if a.z > 280 else "broad_b"
					for k in 3:
						var u := 25.0 + k * 25.0 + rng.randf_range(-2, 2)
						if Lots.blocked(a + f * (u + 0.9) + r * s * 10.6, 1.6):
							continue
						if rng.randf() < 0.62 and d != "Zona Industrial":
							_tree(veg, a + f * u + r * s * 10.6 + Vector3(0, S, 0), rng.randf_range(0.42, 0.62) if veg == "broad_b" else 0.8, rng.randf() * TAU)
							_put("planter", a + f * (u + 1.8) + r * s * 10.4 + Vector3(0, S, 0), atan2(f.x, f.z))
						elif rng.randf() < 0.5:
							var p: Vector3 = a + f * u + r * s * 10.5 + Vector3(0, S, 0)
							_put("bench", p, atan2((r * s).x, (r * s).z))
							_solid(Vector3(1.7 if absf(r.z) > 0.5 else 0.6, 0.5, 0.6 if absf(r.z) > 0.5 else 1.7), p)
							spots.append(["sit", p, atan2((r * s).x, (r * s).z)])
							_put("bin", p + f * 1.5, 0)
					if rng.randf() < 0.55 and not Lots.blocked(a + f * 20.5 + r * s * 9.9):
						_put("hydrant", a + f * 20.5 + r * s * 9.9 + Vector3(0, S, 0))
					if rng.randf() < 0.5:
						var vp: Vector3 = a + f * (30 + rng.randf() * 40) + r * s * 12.4 + Vector3(0, S, 0)
						if not Lots.blocked(vp, 1.0):
							_put("vent_steam", vp, 0, 1, 1.0, false)
				# Estacionamiento sobre el cordon
				for s in [-1, 1]:
					if rng.randf() < 0.55:
						for k in 3:
							var u := 22.0 + k * 21.0 + rng.randf_range(0, 6)
							if rng.randf() < 0.55 and not Lots.blocked(a + f * u + r * s * 7.55, 3.2) and not Lots.blocked(a + f * u + r * s * 9.5, 3.2):
								_car(a + f * u + r * s * 7.55, atan2(f.x, f.z) + (PI if s > 0 else 0.0), rng)
			# Semaforos en las esquinas interiores
			if i > 0 and j > 0 and i < CityPlan.NX and j < CityPlan.NZ and not (a.x > 290 and a.z < -190):
				for f: Vector3 in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
					var xf := SignalKit.place(a, f, S)
					field.add("semaforo", SignalKit.mesh(), xf, 2)
					signals.append([xf.origin, f])
					_solid(Vector3(0.3, 4, 0.3), xf.origin)
	# Paradas de colectivo: refugio abierto hacia la calzada, banco contra el fondo y poste con el cartel de la linea
	for st: Dictionary in Transit.STOPS:
		var at: Vector3 = st.pos + Vector3(0, S, 0)
		var bs := Basis(Vector3.UP, float(st.yaw))
		_put("bus_stop", at, st.yaw)
		_put("bench", at + bs * Vector3(-0.5, 0, -0.34), st.yaw)
		field.add("poste_parada", _stop_pole(), Transform3D(bs, at + bs * Vector3(-2.75, 0, 0.45)), 1)
		for sd in [0.0, PI]:
			CityBuilder.sign_pair(self, "バス停", "PARADA", at + bs * Vector3(-2.48, 1.64, 0.45 + (0.022 if sd == 0.0 else -0.022)), float(st.yaw) + sd, 0.40, 0.15, Color(0.02, 0.08, 0.2), Color(0.05, 0.05, 0.06), 40.0)
		_solid(Vector3(4.1, 2.5, 0.1), at + bs * Vector3(0, 0, -0.7), st.yaw)
		_solid(Vector3(0.14, 2.4, 1.3), at + bs * Vector3(2.05, 0, 0), st.yaw)
		_solid(Vector3(1.7, 0.5, 0.5), at + bs * Vector3(-0.5, 0, -0.34), st.yaw)
		_solid(Vector3(0.12, 2.8, 0.12), at + bs * Vector3(-2.75, 0, 0.45), st.yaw)
		spots.append(["sit", at + bs * Vector3(-0.5, 0, -0.34), st.yaw])
		spots.append(["wait", at + bs * Vector3(1.1, 0, 0.35), float(st.yaw) + PI])


static var _halo_mesh: ArrayMesh
## Halo de la farola y haz de luz hasta el piso (ver lamp_halo.gdshader).
static func _halo() -> ArrayMesh:
	if _halo_mesh == null:
		var b := MeshBuffer.new()
		var at := Vector3(0, 7.42, 2.0)
		for e: Array in [[1.0, 2.9, -7.3, 0.0], [0.0, 1.5, -1.5, 1.5]]:
			var i := b.vert(at, Vector3.UP, Vector2(0, 1), Color(e[0], 0, 0), Vector2(-e[1], e[2]))
			b.vert(at, Vector3.UP, Vector2(1, 1), Color(e[0], 0, 0), Vector2(e[1], e[2]))
			b.vert(at, Vector3.UP, Vector2(1, 0), Color(e[0], 0, 0), Vector2(e[1], e[3]))
			b.vert(at, Vector3.UP, Vector2(0, 0), Color(e[0], 0, 0), Vector2(-e[1], e[3]))
			b.quad(i, i + 1, i + 2, i + 3)
		_halo_mesh = ArrayMesh.new()
		_halo_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/lamp_halo.gdshader")
		_halo_mesh.surface_set_material(0, m)
	return _halo_mesh


static var _pole: ArrayMesh
static func _stop_pole() -> ArrayMesh:
	if _pole == null:
		var m := MeshBuffer.new()
		var e := MeshBuffer.new()
		m.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0)), Vector3(0.07, 2.9, 0.07), Color(0.10, 0.10, 0.11), true)
		m.box(Transform3D(Basis.IDENTITY, Vector3(0.36, 2.55, 0)), Vector3(0.66, 0.66, 0.05), Color(0.02, 0.10, 0.22), true)
		m.box(Transform3D(Basis.IDENTITY, Vector3(0.27, 1.55, 0)), Vector3(0.46, 0.7, 0.03), Color(0.75, 0.76, 0.76), true)
		for z in [-1.0, 1.0]:      # silueta de un colectivo
			var bx := func(c: Vector3, s: Vector3, col: Color) -> void: e.box(Transform3D(Basis.IDENTITY, c), s, col, true)
			bx.call(Vector3(0.36, 2.60, z * 0.028), Vector3(0.46, 0.30, 0.01), Color(0.85, 0.9, 0.95))
			for k in 3:
				bx.call(Vector3(0.22 + k * 0.14, 2.655, z * 0.034), Vector3(0.11, 0.11, 0.01), Color(0.02, 0.10, 0.22))
			for k in 2:
				bx.call(Vector3(0.25 + k * 0.22, 2.43, z * 0.03), Vector3(0.08, 0.08, 0.01), Color(0.85, 0.9, 0.95))
		_pole = Models.mesh_from({WorldMaterials.get_role("metal"): m, WorldMaterials.get_role("emit"): e})
	return _pole


func _block(bl: Dictionary) -> void:
	var c: Vector3 = bl.center
	var b: Vector2i = bl.id
	var rng := CityPlan._rng(b.x, b.y, 3)
	match bl.kind:
		"towers":
			for bd: Dictionary in bl.buildings:
				_tower_detail(bd, rng)
			if bl.district == "N":
				for k in 3:
					var o := CityPlan.side_dir(rng.randi() % 4)
					var lat := Vector3(-o.z, 0, o.x)
					var p := c + o * 39.8 + lat * rng.randf_range(-26, 26) + Vector3(0, S, 0)
					if Lots.blocked(p, 2.4):
						continue
					_put(["stall_ramen", "stall_food", "kiosk"][k], p, atan2(o.x, o.z) + PI)
					_solid(Vector3(2.4, 2.2, 2.4), p)
					spots.append(["talk", p + o * 2.2, atan2(o.x, o.z)])
			# Callejones: contenedores
			if bl.buildings.size() > 2:
				_put("dumpster", c + Vector3(rng.randf_range(-20, 20), S, 0), 0)
				_put("vent_steam", c + Vector3(rng.randf_range(-20, 20), S, 1), 0)
		"park":
			for k in 46:
				var p := c + Vector3(rng.randf_range(-37, 37), S, rng.randf_range(-37, 37))
				if absf(p.x - c.x) < 4.0 or absf(p.z - c.z) < 4.0:
					continue
				_tree(["broad_a", "broad_b", "bush_a", "broad_a"][rng.randi() % 4], p, rng.randf_range(0.7, 1.05), rng.randf() * TAU)
			for k in 6:
				_put("lamp_park", c + Vector3(3.2 if k % 2 else -3.2, S, -30 + k * 12))
				_put("bench", c + Vector3(-3.4, S, -26 + k * 12), PI * 0.5)
				spots.append(["sit", c + Vector3(-3.4, S, -26 + k * 12), PI * 0.5])
			if b.y == 5:
				_put("playground", c + Vector3(20, S, 12))
				_solid(Vector3(3, 2, 3), c + Vector3(20, S, 12))
		"plaza":
			var home: bool = b == Lots.GARAGE_BLOCK      # comparte la manzana con el garaje del jugador
			var m := c + (Vector3(11, 0, 17) if home else Vector3.ZERO)
			var rr := 12.0 if home else 16.0
			var inside := func(p: Vector3) -> bool: return home and p.x < c.x + 0.5 and p.z < c.z + 3.0
			for k in 10:
				var p := c + Vector3(rng.randf_range(-34, 34), S, rng.randf_range(-34, 34))
				var turn := rng.randf() * TAU
				if not inside.call(p):
					_put("planter", p, turn, 1, 1.3)
			for k in 8:
				var a := k * TAU / 8
				_put("bench", m + Vector3(cos(a) * rr, S, sin(a) * rr), -a + PI * 0.5)
				spots.append(["sit", m + Vector3(cos(a) * rr, S, sin(a) * rr), -a + PI * 0.5])
				_tree("palm_a" if c.z > 100 else "broad_b", m + Vector3(cos(a + 0.4) * rr * 1.5, S, sin(a + 0.4) * rr * 1.5), 0.7)
			for k in 4:
				_put("lamp_park", m + Vector3(rr * 0.62, S, 0).rotated(Vector3.UP, k * PI * 0.5))
			if home:
				for k in 5:
					_tree("bush_a", c + Vector3(2.0 + k * 8.0, S, -35), 0.6, k)
		"villas", "houses":
			for q in 4:
				_yard(bl, q, rng)
		"warehouse", "port", "depot", "busdepot":
			for k in 9:
				var p := c + Vector3(-34 + (k % 5) * 8, S, 22 + (k / 5) * 6)
				_put("container", p, PI * 0.5 if bl.kind == "port" else 0.0, 2)
				_solid(Vector3(2.5, 2.6, 6.1) if bl.kind == "port" else Vector3(6.1, 2.6, 2.5), p, PI * 0.5 if bl.kind != "port" else 0.0)
				if rng.randf() < 0.5:
					_put("container", p + Vector3(0, 2.62, 0), PI * 0.5 if bl.kind == "port" else 0.0, 2)
			if bl.kind == "port":
				_put("crane", c + Vector3(24, S, 26), 0, 3)
			for k in 20:
				if not Lots.blocked(c + Vector3(-39.5 + k * 3.0, S, 40), 1.5):
					_put("fence_mesh", c + Vector3(-39.5 + k * 3.0, S, 40), 0)
		"school":
			_put("hoop", c + Vector3(24, S, 8), PI)
			_put("goal", c + Vector3(8, S, 30), PI)
			_put("playground", c + Vector3(-22, S, 28))
			for k in 8:
				_tree("broad_b", c + Vector3(-36 + k * 10, S, 38), 0.6)
		"gas":
			_gas_station(c, rng)
		"dealer_new", "dealer_lux", "used_cars", "workshop", "hospital", "marina":
			for k in 7:
				var p := c + Vector3(-38 + k * 12.6, S, 39)
				if bl.kind != "marina" and not Lots.blocked(p, 1.4):
					_tree("palm_a" if bl.kind != "hospital" else "broad_b", p, 0.55)
			if bl.kind == "hospital":
				_put("helipad", c + Vector3(0, 41.3, -4), 0, 3)
			if bl.kind == "used_cars":
				for k in 10:
					if not Lots.blocked(c + Vector3(-36 + k * 8, S, 38), 0.4):
						_put("lamp_park", c + Vector3(-36 + k * 8, S, 38), 0)
			# Autos en los boxes pintados del playon
			var bays: Array = {"dealer_new": [-21.0, 14, 3.0, 13.9], "dealer_lux": [-21.0, 14, 3.0, 13.9], "hospital": [-18.5, 11, 3.0, 13.9], "used_cars": [-29.45, 19, 3.1, -9.1], "workshop": [-23.5, 3, 3.0, 27.9]}.get(bl.kind, [])
			if not bays.is_empty():
				for k: int in bays[1]:
					var x: float = bays[0] + k * bays[2]
					if rng.randf() < {"used_cars": 0.7, "workshop": 0.7}.get(bl.kind, 0.5) and not (bl.kind != "used_cars" and absf(x) < 4.6) and not (bl.kind == "used_cars" and absf(x + 24.0) < 3.4):
						_car(c + Vector3(x, S, bays[3]), PI if rng.randf() < 0.5 else 0.0, rng)


## Estacion de servicio: techo sobre dos islas de surtidores, carga electrica, tunel de lavado y jardin alrededor.
func _gas_station(c: Vector3, rng: RandomNumberGenerator) -> void:
	var n := c + Vector3(0, S, Lots.PUMP_Z)
	field.add("gas_canopy", Models.street("gas_canopy"), Transform3D(Basis.from_scale(Vector3(Lots.PUMP_X / 6.0, 1, 1.15)), n), 2)
	_put("totem", c + Vector3(-34, S, 34), 0, 2)
	_solid(Vector3(1.7, 6, 0.4), c + Vector3(-34, S, 34))
	for k in [-1, 1]:
		var i := n + Vector3(k * Lots.PUMP_X, 0, 0)
		field.add("isla", _island(), Transform3D(Basis.IDENTITY, i), 1)
		_solid(Vector3(1.5, 0.16, 12.4), i)
		_solid(Vector3(0.7, 4.6, 0.7), i)
		for z in [-1, 1]:
			field.add("gas_pump", Models.furn("gas_pump"), Transform3D(Basis(Vector3.UP, PI * 0.5), i + Vector3(0, 0.16, z * 3.2)), 1)
			_solid(Vector3(0.7, 1.9, 1.0), i + Vector3(0, 0, z * 3.2))
		_put("bin", i + Vector3(0, 0.16, -5.4))
	for k in 3:
		field.add("ev_charger", Models.furn("ev_charger"), Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3(-30.2, S, -10 + k * 5)), 1)
		_solid(Vector3(0.4, 1.8, 0.5), c + Vector3(-30.2, S, -10 + k * 5))
	if rng.randf() < 0.7:
		_car(c + Vector3(-26.6, S, -10), PI * 0.5, rng)
	for k in 4:
		if rng.randf() < 0.4:
			_car(c + Vector3(-22.55 + k * 2.9, S, 22.5), 0.0, rng)
	# Lavadero
	field.add("lavadero", _wash_tunnel(), Transform3D(Basis.IDENTITY, c + Lots.WASH + Vector3(0, S, 0)), 2)
	for s in [-1, 1]:
		_solid(Vector3(0.3, 3.4, 13.0), c + Lots.WASH + Vector3(s * 2.75, S, 0))
	# Jardin y cerco
	for k in 9:
		for e: Vector3 in [Vector3(-34 + k * 5.2, S, -34), Vector3(34.5, S, 2 + k * 3.6)]:
			_tree("bush_a", c + e, rng.randf_range(0.4, 0.55), rng.randf() * TAU)
	for e: Vector3 in [Vector3(-20, S, -26), Vector3(20, S, -27), Vector3(34, S, -26), Vector3(-34, S, 24), Vector3(0, S, 35)]:
		_tree("broad_b", c + e, rng.randf_range(0.55, 0.75), rng.randf() * TAU)


static var _isl: ArrayMesh
static func _island() -> ArrayMesh:
	if _isl == null:
		var m := MeshBuffer.new()
		m.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), Vector3(1.5, 0.16, 12.4), Color(0.34, 0.34, 0.33))
		for z in [-1.0, 1.0]:      # topes amarillos y bolardos
			m.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.085, z * 6.05)), Vector3(1.54, 0.17, 0.4), Color(0.80, 0.50, 0.04))
			for x in [-0.5, 0.5]:
				m.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.62, z * 5.95)), Vector3(0.13, 0.95, 0.13), Color(0.80, 0.50, 0.04))
				m.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.80, z * 5.95)), Vector3(0.135, 0.16, 0.135), Color(0.02, 0.02, 0.02))
		_isl = Models.mesh_from({WorldMaterials.get_role("matte"): m})
	return _isl


## Tunel de lavado: porticos, cepillos verticales, rodillo de techo, paredes de vidrio y cartel.
static var _tun: ArrayMesh
static func _wash_tunnel() -> ArrayMesh:
	if _tun != null:
		return _tun
	var m := MeshBuffer.new()
	var g := MeshBuffer.new()
	var e := MeshBuffer.new()
	var f := MeshBuffer.new()
	var bx := func(b: MeshBuffer, p: Vector3, s: Vector3, col: Color) -> void: b.box(Transform3D(Basis.IDENTITY, p), s, col, true)
	var dark := Color(0.035, 0.037, 0.042)
	bx.call(m, Vector3(0, 3.62, 0), Vector3(6.4, 0.42, 13.6), dark)
	for s in [-1.0, 1.0]:
		bx.call(m, Vector3(s * 2.75, 0.45, 0), Vector3(0.3, 0.9, 13.0), Color(0.30, 0.31, 0.32))
		bx.call(g, Vector3(s * 2.75, 2.15, 0), Vector3(0.05, 2.5, 13.0), Color.WHITE)
		for k in 5:
			bx.call(m, Vector3(s * 2.75, 1.75, -6.4 + k * 3.2), Vector3(0.26, 3.5, 0.26), dark)
		bx.call(e, Vector3(s * 3.21, 3.62, 0), Vector3(0.03, 0.10, 13.4), Color(0.1, 0.75, 1.0))
		bx.call(m, Vector3(s * 1.45, 0.05, 0), Vector3(0.12, 0.1, 12.6), Color(0.45, 0.46, 0.47))      # guias de rueda
		for k in 2:      # cepillos verticales
			var o := Vector3(s * 2.05, 1.65, -2.6 + k * 4.2)
			for q in 14:
				var a := q * TAU / 14.0
				f.box(Transform3D(Basis(Vector3.UP, a), o), Vector3(1.05, 2.5, 0.09), Color(0.03, 0.22, 0.55) if q % 2 else Color(0.05, 0.42, 0.72))
			bx.call(m, o, Vector3(0.16, 3.3, 0.16), Color(0.5, 0.5, 0.52))
	for q in 14:      # rodillo de techo
		f.box(Transform3D(Basis(Vector3.RIGHT, q * TAU / 14.0), Vector3(0, 2.95, 4.2)), Vector3(3.6, 0.95, 0.08), Color(0.55, 0.06, 0.10) if q % 2 else Color(0.75, 0.75, 0.76))
	for z in [-5.2, 5.9]:      # arcos de agua y secado
		bx.call(m, Vector3(0, 3.2, z), Vector3(5.2, 0.24, 0.3), Color(0.55, 0.56, 0.58))
		for s in [-1.0, 1.0]:
			bx.call(m, Vector3(s * 2.45, 1.7, z), Vector3(0.22, 3.0, 0.3), Color(0.55, 0.56, 0.58))
		for k in 5:
			bx.call(e, Vector3(-1.8 + k * 0.9, 3.05, z), Vector3(0.14, 0.05, 0.14), Color(0.5, 0.9, 1.0))
	for z in [-1.0, 1.0]:      # cartel con gotas
		bx.call(m, Vector3(0, 4.45, z * 6.6), Vector3(4.6, 1.25, 0.22), dark)
		bx.call(e, Vector3(0, 4.02, z * 6.73), Vector3(4.2, 0.07, 0.03), Color(0.1, 0.75, 1.0))
		bx.call(e, Vector3(0, 4.92, z * 6.73), Vector3(4.2, 0.07, 0.03), Color(0.1, 0.75, 1.0))
		for k in 5:
			e.box(Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(-1.5 + k * 0.75, 4.44, z * 6.73)), Vector3(0.30, 0.30, 0.03), Color(0.25, 0.85, 1.0) if k % 2 == 0 else Color(0.9, 0.95, 1.0), true)
	_tun = Models.mesh_from({WorldMaterials.get_role("metal"): m, WorldMaterials.get_role("glass"): g, WorldMaterials.get_role("emit"): e, WorldMaterials.get_role("fabric"): f})
	return _tun


## Remates de azotea, equipos de aire y balcones reales en los pisos bajos.
func _tower_detail(bd: Dictionary, rng: RandomNumberGenerator) -> void:
	var top: Dictionary = bd.tiers[bd.tiers.size() - 1]
	var y: float = bd.h
	var hw: float = top.s.x * 0.5 - 2.5
	var hd: float = top.s.z * 0.5 - 2.5
	for k in 3:
		var p := Vector3(top.c.x + rng.randf_range(-hw, hw), y, top.c.z + rng.randf_range(-hd, hd))
		_put(["ac_big", "water_tank", "antenna", "dish", "ac_big", "antenna"][rng.randi() % 6], p, rng.randf() * TAU, 3, 1.0 if bd.h < 90 else 1.6, false)
	if bd.h > 150.0:
		_put("antenna", Vector3(top.c.x, y, top.c.z), 0, 6, 4.5, false)
	if bd.tiers.size() > 2:       # Terraza sobre el basamento
		var t: Dictionary = bd.tiers[1]
		var ty: float = t.c.y + t.s.y * 0.5
		for k in 3:
			_put("ac_unit", Vector3(t.c.x + rng.randf_range(-0.45, 0.45) * t.s.x, ty, t.c.z + t.s.z * 0.46), 0, 2, 1.0, false)
	for s: int in bd.streets:
		var o := CityPlan.side_dir(s)
		var lat := Vector3(-o.z, 0, o.x)
		var t: Dictionary = bd.tiers[1]
		var along: float = t.s.x if s % 2 == 0 else t.s.z
		var deep: float = t.s.z if s % 2 == 0 else t.s.x
		var n := int(along / 5.2)
		for fl in 4:
			var fy := 5.6 + fl * 3.4
			if fy > t.c.y + t.s.y * 0.5 - 3.0:
				break
			for k in n:
				var p: Vector3 = Vector3(t.c.x, fy, t.c.z) + o * deep * 0.5 + lat * ((k + 0.5) / n - 0.5) * along
				if t.style in [1, 4]:
					if rng.randf() < 0.55:
						field.add("balcon", _balcony(), Transform3D(Basis(Vector3.UP, CityPlan.side_yaw(s)), p), 1)
				elif t.style == 2 and rng.randf() < 0.3:
					_put("ac_unit", p + o * 0.1 + Vector3(0, 0.3, 0), CityPlan.side_yaw(s) + PI, 1, 1.0, false)


static var _bal: ArrayMesh
static func _balcony() -> ArrayMesh:
	if _bal == null:
		var c := MeshBuffer.new()
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -0.65)), Vector3(2.9, 0.16, 1.3), Color(0.33, 0.33, 0.34), true)
		var g := MeshBuffer.new()
		g.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -1.27)), Vector3(2.86, 0.95, 0.03), Color.WHITE)
		for x in [-1, 1]:
			g.box(Transform3D(Basis.IDENTITY, Vector3(1.42 * x, 0.6, -0.65)), Vector3(0.03, 0.95, 1.24), Color.WHITE)
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.1, -1.27)), Vector3(2.92, 0.05, 0.07), Color(0.05, 0.05, 0.055))
		c.box(Transform3D(Basis.IDENTITY, Vector3(-0.9, 0.35, -0.9)), Vector3(0.5, 0.4, 0.4), Color(0.12, 0.2, 0.08))
		_bal = Models.mesh_from({WorldMaterials.get_role("matte"): c, WorldMaterials.get_role("glass"): g})
	return _bal


## Parcelas de casas: las que no se pueden comprar son vecinos.
func _yard(bl: Dictionary, q: int, rng: RandomNumberGenerator) -> void:
	var b: Vector2i = bl.id
	var c := CityPlan.lot_center(b, q)
	var yaw := 0.0 if q < 2 else PI
	var buyable := false
	for p: Dictionary in CityPlan.properties.values():
		if p.get("block", Vector2i(-9, -9)) == b and p.get("lot", -1) == q:
			buyable = true
	var bs := Basis(Vector3.UP, yaw)
	if not buyable:
		var v := rng.randi() % 3 + (3 if bl.kind == "villas" else 0)
		field.add("casa_%d" % v, HouseKit.mesh(v), Transform3D(bs, c + Vector3(0, S, 0)), 2)
		for e: Array in HouseKit.solids(v):
			_solid(e[0], c + bs * (e[1] as Vector3) + Vector3(0, S, 0), yaw)
	for k in 7:        # Frente: seto, buzon y arboles
		var x := -17.0 + k * 5.5
		if absf(x - 6.5) > 3.4 and absf(x) > 2.0:
			_tree("bush_a", c + bs * Vector3(x, 0, -21.5) + Vector3(0, S, 0), 0.42, rng.randf() * TAU)
	for k in 3:
		_tree("broad_a" if rng.randf() < 0.5 else "broad_b", c + bs * Vector3(rng.randf_range(-17, 17), 0, 19.0) + Vector3(0, S, 0), rng.randf_range(0.6, 0.85), rng.randf() * TAU)
	for k in 6:
		_put("fence", c + bs * Vector3(18.0, 0, -18 + k * 3.0) + Vector3(0, S, 0), PI * 0.5)


func _airport() -> void:
	for k in 3:
		field.add("airliner", Models.craft("airliner"), Transform3D(Basis(Vector3.UP, PI * 0.5 + k * 0.03), Vector3(450 + k * 75, 0.1, -330)), 4)
		_solid(Vector3(34, 5, 4), Vector3(450 + k * 75, 0.1, -330))
	for k in 26:
		_put("fence_mesh", Vector3(320 + k * 3.0, 0.05, -214), 0, 1)


## Faroles cercanos a un punto: [base, foco] de cada uno.
func lamps(p: Vector3) -> Array:
	return field.near("lamp", p, 1).map(func(x: Transform3D) -> Array: return [x.origin, x.origin + x.basis * Vector3(0, 7.2, 2.0)])

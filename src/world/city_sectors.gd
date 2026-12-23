class_name CitySectors
extends Node3D
## Detalle a nivel de calle: farolas, semaforos, arboles, bancos, paradas, autos estacionados, balcones, techos, parques y casas del barrio.

const S := CityBuilder.WALK_Y
var field: InstanceField
var solids: Dictionary = {}             ## celda -> [[forma, transform]]: colisiones que se crean cerca del jugador
var _bodies: Dictionary = {}
var _at := Vector2i(9999, 0)
var signals: Array = []                 ## [posicion, eje] de cada semaforo, para el trafico y las luces
var parked: Array = []                  ## autos estacionados [modelo, transform, color]
var spots: Array = []                   ## asientos y puntos de charla para peatones


func build() -> void:
	if field:
		return
	CityPlan.ensure()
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
	update(p)


func update(p: Vector3) -> void:
	field.update(p)
	var k := field.key(p)
	if k == _at:
		return
	_at = k
	for c: Vector2i in _bodies.keys():
		if maxi(absi(c.x - k.x), absi(c.y - k.y)) > 1:
			_bodies[c].queue_free()
			_bodies.erase(c)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := k + Vector2i(dx, dz)
			if _bodies.has(c) or not solids.has(c):
				continue
			var b := StaticBody3D.new()
			add_child(b)
			for e: Array in solids[c]:
				var cs := CollisionShape3D.new()
				cs.shape = e[0]
				cs.transform = e[1]
				b.add_child(cs)
			_bodies[c] = b


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var s := BoxShape3D.new()
	s.size = size
	var k := field.key(at)
	if not solids.has(k):
		solids[k] = []
	solids[k].append([s, Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, size.y * 0.5, 0))])


func _put(id: String, at: Vector3, yaw := 0.0, radius := 1, sc := 1.0, shadow := true) -> void:
	field.add(id, Models.street(id), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at), radius, Color(0, 0, 0, 0), shadow)


func _tree(id: String, at: Vector3, sc := 1.0, yaw := 0.0) -> void:
	var t := Models.tree(id)
	field.add("arbol_" + id, t[0], Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at), 1)
	_solid(Vector3(0.35, 3, 0.35), at)


func _car(at: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var ids := ["aurora_sedan", "nimbo_hatch", "kodiak_suv", "brisa_hatch", "pampa_pickup", "aurora_wagon", "centella_coupe", "nido_van", "duna_4x4", "nimbo_hatch"]
	parked.append([ids[rng.randi() % ids.size()], Transform3D(Basis(Vector3.UP, yaw), at), TrafficKit.PAINTS[rng.randi() % TrafficKit.PAINTS.size()]])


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
						# El brazo de la farola mira a la calzada
						_put("lamp", at + r * s * 9.7 + Vector3(0, S, 0), atan2(-(r * s).x, -(r * s).z), 2, 1.0, false)
						_solid(Vector3(0.25, 4, 0.25), at + r * s * 9.7)
				# Arboles, bancos y tachos en la vereda
				var d := CityPlan.district_at(a + f * 50 + r * 20)
				for s in [-1, 1]:
					var veg: String = "palm_a" if a.z > 280 else "broad_b"
					for k in 3:
						var u := 25.0 + k * 25.0 + rng.randf_range(-2, 2)
						if rng.randf() < 0.62 and d != "Zona Industrial":
							_tree(veg, a + f * u + r * s * 10.6 + Vector3(0, S, 0), rng.randf_range(0.42, 0.62) if veg == "broad_b" else 0.8, rng.randf() * TAU)
							_put("planter", a + f * (u + 1.8) + r * s * 10.4 + Vector3(0, S, 0), atan2(f.x, f.z))
						elif rng.randf() < 0.5:
							var p: Vector3 = a + f * u + r * s * 10.5 + Vector3(0, S, 0)
							_put("bench", p, atan2((r * s).x, (r * s).z))
							_solid(Vector3(1.7 if absf(r.z) > 0.5 else 0.6, 0.5, 0.6 if absf(r.z) > 0.5 else 1.7), p)
							spots.append(["sit", p, atan2((r * s).x, (r * s).z)])
							_put("bin", p + f * 1.5, 0)
					if rng.randf() < 0.55:
						_put("hydrant", a + f * 20.5 + r * s * 9.9 + Vector3(0, S, 0))
					if rng.randf() < 0.5:
						_put("vent_steam", a + f * (30 + rng.randf() * 40) + r * s * 12.4 + Vector3(0, S, 0), 0, 1, 1.0, false)
				# Estacionamiento sobre el cordon
				for s in [-1, 1]:
					if rng.randf() < 0.55:
						for k in 3:
							var u := 22.0 + k * 21.0 + rng.randf_range(0, 6)
							if rng.randf() < 0.55:
								_car(a + f * u + r * s * 7.55, atan2(f.x, f.z) + (PI if s > 0 else 0.0), rng)
			# Semaforos en las esquinas interiores
			if i > 0 and j > 0 and i < CityPlan.NX and j < CityPlan.NZ and not (a.x > 290 and a.z < -190):
				for q in 4:
					var ang := q * PI * 0.5
					var o := Vector3(9.9, S, 9.9).rotated(Vector3.UP, ang)
					_put("traffic_pole", a + o, ang + PI, 1)
					signals.append([a + o, q % 2])
					_solid(Vector3(0.3, 4, 0.3), a + o)
	# Paradas de colectivo
	for st: Dictionary in Transit.STOPS:
		_put("bus_stop", st.pos + Vector3(0, S, 0), st.yaw)
		spots.append(["wait", st.pos, st.yaw])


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
			for k in 10:
				var p := c + Vector3(rng.randf_range(-34, 34), S, rng.randf_range(-34, 34))
				_put("planter", p, rng.randf() * TAU, 1, 1.3)
			for k in 8:
				var a := k * TAU / 8
				_put("bench", c + Vector3(cos(a) * 16, S, sin(a) * 16), -a + PI * 0.5)
				spots.append(["sit", c + Vector3(cos(a) * 16, S, sin(a) * 16), -a + PI * 0.5])
				_tree("palm_a" if c.z > 100 else "broad_b", c + Vector3(cos(a + 0.4) * 24, S, sin(a + 0.4) * 24), 0.7)
			for k in 4:
				_put("lamp_park", c + Vector3(10, S, 0).rotated(Vector3.UP, k * PI * 0.5))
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
				_put("fence_mesh", c + Vector3(-39.5 + k * 3.0, S, 40), 0)
		"school":
			_put("hoop", c + Vector3(24, S, 8), PI)
			_put("goal", c + Vector3(8, S, 30), PI)
			_put("playground", c + Vector3(-22, S, 28))
			for k in 8:
				_tree("broad_b", c + Vector3(-36 + k * 10, S, 38), 0.6)
		"gas":
			var n: Vector3 = c + Vector3(0, S, 9)
			_put("gas_canopy", n, 0, 2)
			_put("totem", c + Vector3(-34, S, 34), 0, 2)
			for k in [-1, 1]:
				_solid(Vector3(0.6, 4.6, 0.6), n + Vector3(k * 5.5, 0, 0))
				for z in [-1, 1]:
					field.add("gas_pump", Models.furn("gas_pump"), Transform3D(Basis(Vector3.UP, PI * 0.5), n + Vector3(k * 3.6, 0.0, z * 3.2)), 1)
					_solid(Vector3(0.7, 1.8, 1.0), n + Vector3(k * 3.6, 0, z * 3.2))
				field.add("ev_charger", Models.furn("ev_charger"), Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3(-30, S, -6 + k * 4)), 1)
			# Lavadero: dos porticos
			for z in 3:
				var g := c + Vector3(27, S, -4 + z * 6)
				_put("rail_glass", g + Vector3(-2.6, 0, 0), PI * 0.5)
				_put("rail_glass", g + Vector3(2.6, 0, 0), PI * 0.5)
		"dealer_new", "dealer_lux", "used_cars", "workshop", "hospital", "marina":
			for k in 7:
				if bl.kind != "marina":
					_tree("palm_a" if bl.kind != "hospital" else "broad_b", c + Vector3(-38 + k * 12.6, S, 39), 0.55)
			if bl.kind == "hospital":
				_put("helipad", c + Vector3(0, 41.3, -4), 0, 3)
			if bl.kind == "used_cars":
				for k in 10:
					_put("lamp_park", c + Vector3(-36 + k * 8, S, 38), 0)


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
		if absf(x - 6.5) > 4.0 and absf(x) > 2.0:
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


func _process(_dt: float) -> void:
	pass

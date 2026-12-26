class_name Outskirts
extends Node3D
## Todo lo que rodea la ciudad: sierras con ruta, bosque, lago, granja, playa, muelle, marina y mar.
## El relieve se arma por parches en hilos de trabajo, con tres niveles de detalle segun la distancia.

const PATCH := 125.0
const RANGE := 1750.0
const BIG := 4

var field: InstanceField
var mat: ShaderMaterial
var _patches: Dictionary = {}          ## (x, z, lado en parches) -> {lod, node, body}
var _pending: Dictionary = {}
var _want: Dictionary = {}
var _old: Array = []                   ## parches que sobran, a la espera de su reemplazo
var _at := Vector3(99999, 0, 0)
var _done: Array = []
var _lock := Mutex.new()


func build() -> void:
	if field:
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Terrain.ensure()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	for k: Array in [["grass_tex", "meadow_albedo"], ["forest_tex", "forest_albedo"], ["rock_tex", "rock_albedo"], ["sand_tex", "sand_albedo"], ["asphalt_tex", "asphalt_albedo"], ["noise_tex", "noise"]]:
		mat.set_shader_parameter(k[0], load("res://assets/textures/%s.png" % k[1]))
	field = InstanceField.new()
	field.name = "Naturaleza"
	add_child(field)
	_water()
	_pier()
	_plants()
	_farm()
	_road_details()


var _tasks: Array = []
## Al salir del mundo espera a los hilos que todavia arman terreno.
func _exit_tree() -> void:
	for t: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()


func build_now(p: Vector3) -> void:
	build()
	var want := _wanted(p)
	WorkerThreadPool.wait_for_group_task_completion(_group(want))
	_collect()
	field.update(p, true)


func _group(want: Dictionary) -> int:
	var l: Array = want.keys()
	return WorkerThreadPool.add_group_task(func(i: int) -> void: _make(l[i], want[l[i]]), l.size(), -1, true)


## Lo mismo, sin frenar la pantalla de carga.
func build_smooth(p: Vector3) -> void:
	build()
	var g := _group(_wanted(p))
	while not WorkerThreadPool.is_group_task_completed(g):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(g)
	_collect()
	field.update(p, true)


func update(p: Vector3) -> void:
	field.update(p)
	if p.distance_to(_at) < 40.0:
		_collect()
		return
	_at = p
	_tasks = _tasks.filter(func(t: int) -> bool:
		if not WorkerThreadPool.is_task_completed(t):
			return true
		WorkerThreadPool.wait_for_task_completion(t)
		return false)
	var want := _wanted(p)
	for c: Vector3i in _patches.keys():
		if not want.has(c) and not c in _old:
			_old.append(c)
	_want = want
	for c: Vector3i in want:
		_old.erase(c)
		var lod: int = want[c]
		if _patches.has(c) and _patches[c].lod == lod or _pending.get(c, -1) == lod:
			continue
		_pending[c] = lod
		_tasks.append(WorkerThreadPool.add_task(_make.bind(c, lod)))
	_collect()


## Hay suelo firme bajo el punto (para no soltar al jugador antes de tiempo).
func ready_at(p: Vector3) -> bool:
	if CityPlan.in_city(p):
		return true
	var c := Vector3i(floori(p.x / PATCH), floori(p.z / PATCH), 1)
	return _patches.has(c) and _patches[c].body != null


func _drop(c: Vector3i) -> void:
	_patches[c].node.queue_free()
	_patches.erase(c)


static func _hidden(o: Vector2) -> bool:
	return o.y > 700 or (absf(o.x) < 620.0 and o.y > -430.0 and o.y < 340.0) or o.y > 500 and absf(o.x) > 1000 or Terrain.isla(o.x, o.y) > 1.2


## Lejos se juntan 4 x 4 parches en una sola malla: son diez veces menos llamadas de dibujo.
func _wanted(p: Vector3) -> Dictionary:
	var out := {}
	var n := int(RANGE / PATCH / BIG)
	for j in range(-n - 1, n + 1):
		for i in range(-n - 1, n + 1):
			var all := {}
			var far := true
			var near := INF
			var keep := false
			for v in BIG:
				for u in BIG:
					var c := Vector3i(i * BIG + u, j * BIG + v, 1)
					var o := Vector2((c.x + 0.5) * PATCH, (c.y + 0.5) * PATCH)
					var d := Vector2(p.x, p.z).distance_to(o)
					far = far and d >= 480.0
					near = minf(near, d)
					if not _hidden(o):
						keep = true
						all[c] = 0 if d < 190.0 else (1 if d < 480.0 else 2)
			if not keep:
				continue
			if far:
				out[Vector3i(i * BIG, j * BIG, BIG)] = 2 if near < 900.0 else 3
			else:
				out.merge(all)
	return out


func _make(c: Vector3i, lod: int) -> void:
	var per: int = [50, 20, 7, 4][lod]
	var n := per * c.z
	var side := PATCH * c.z
	var st := side / n
	var ox := c.x * PATCH
	var oz := c.y * PATCH
	var b := MeshBuffer.new()
	var hs := PackedFloat32Array()
	hs.resize((n + 3) * (n + 3))
	for j in n + 3:
		for i in n + 3:
			hs[j * (n + 3) + i] = Terrain.height(ox + (i - 1) * st, oz + (j - 1) * st)
	for j in n + 1:
		for i in n + 1:
			var k := (j + 1) * (n + 3) + i + 1
			var x := ox + i * st
			var z := oz + j * st
			var nr := Vector3(hs[k - 1] - hs[k + 1], 2.0 * st, hs[k - n - 3] - hs[k + n + 3]).normalized()
			var y := hs[k]
			var col := Color(0, 0, 1.0 if z > 413.0 else 0.0)
			var ri := Terrain.road_info(x, z)
			if ri.x < 14.0:
				col.g = smoothstep(9.0, 5.2, ri.x) * 0.9
			if CityPlan.in_city(Vector3(x, 0, z), -3.0):
				y -= 0.6      # Queda oculto bajo la calzada de la ciudad
			# Orilla del lago
			if Terrain.isla(x, z) > 0.88 and y < 5.0:
				col.b = smoothstep(5.0, 1.5, y)
			if y < 26.4 and Vector2(x + 420.0, z + 900.0).length() < 75.0:
				col.b = 0.8
			b.vert(Vector3(i * st, y, j * st), nr, Vector2.ZERO, col)
	for j in n:
		for i in n:
			if c.z > 1 and _hidden(Vector2((c.x + i / per + 0.5) * PATCH, (c.y + j / per + 0.5) * PATCH)):
				continue
			var a := j * (n + 1) + i
			b.idx.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	# Faldon contra grietas entre niveles
	for e in 4:
		for i in n:
			var p0: int = [i, n * (n + 1) + i, i * (n + 1), i * (n + 1) + n][e]
			var p1: int = [i + 1, n * (n + 1) + i + 1, (i + 1) * (n + 1), (i + 1) * (n + 1) + n][e]
			var q0 := b.vert(b.v[p0] - Vector3(0, 5, 0), b.n[p0], Vector2.ZERO, b.c[p0])
			var q1 := b.vert(b.v[p1] - Vector3(0, 5, 0), b.n[p1], Vector2.ZERO, b.c[p1])
			b.idx.append_array([p0, p1, q0, p1, q1, q0, p0, q0, p1, p1, q0, q1])
	var road := _road_strip(Rect2(ox, oz, side, side))
	var faces := PackedVector3Array()
	if lod == 0:
		for j in n:
			for i in n:
				var a := j * (n + 1) + i
				faces.append_array([b.v[a], b.v[a + 1], b.v[a + n + 1], b.v[a + 1], b.v[a + n + 2], b.v[a + n + 1]])
		if road:
			var rf: PackedVector3Array = road.faces()
			faces.append_array(rf)
	_lock.lock()
	_done.append([c, lod, b, road, faces])
	_lock.unlock()


func _road_strip(r: Rect2) -> MeshBuffer:
	var b := MeshBuffer.new()
	var pts := Terrain.road
	for i in pts.size() - 1:
		if not r.has_point(Vector2(pts[i].x, pts[i].z)):
			continue
		var ends: Array[int] = []
		for k: int in [i, i + 1]:
			var f := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
			var s := f.cross(Vector3.UP).normalized()
			var c := pts[k] - Vector3(r.position.x, -0.03, r.position.y)
			ends.append(b.vert(c - s * Terrain.ROAD_HW, Vector3.UP, Vector2(-Terrain.ROAD_HW, Terrain.road_len[k]), Color(1, 0, 0)))
			b.vert(c + s * Terrain.ROAD_HW, Vector3.UP, Vector2(Terrain.ROAD_HW, Terrain.road_len[k]), Color(1, 0, 0))
		b.idx.append_array([ends[0], ends[1], ends[0] + 1, ends[0] + 1, ends[1], ends[1] + 1])
	return null if b.empty() else b


func _collect() -> void:
	_lock.lock()
	var d := _done
	_done = []
	_lock.unlock()
	for e: Array in d:
		var c: Vector3i = e[0]
		if _patches.has(c) and (_want.is_empty() or _want.get(c, -1) == e[1]):
			_drop(c)
		_pending.erase(c)
		if not _want.is_empty() and _want.get(c, -1) != e[1]:      # llego tarde: ya no hace falta
			continue
		var node := Node3D.new()
		node.position = Vector3(c.x * PATCH, 0, c.y * PATCH)
		var mi := MeshInstance3D.new()
		mi.mesh = Models.mesh_from({mat: e[2]})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[1] == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		if e[3]:
			var rm := MeshInstance3D.new()
			rm.mesh = Models.mesh_from({mat: e[3]})
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(rm)
		var body: StaticBody3D = null
		if e[1] == 0:
			body = StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(e[4])
			sh.backface_collision = true
			cs.shape = sh
			body.add_child(cs)
			node.add_child(body)
		add_child(node)
		_patches[c] = {"lod": e[1], "node": node, "body": body}
	if _pending.is_empty():      # lo viejo se saca cuando ya esta todo lo nuevo: nunca queda un agujero
		for c: Vector3i in _old:
			if _patches.has(c):
				_drop(c)
		_old.clear()


func _water() -> void:
	var b := MeshBuffer.new()
	# Fina junto a la playa, para que las olas levanten; gruesa hasta donde sigue el mar del pais (Pais.NEON)
	var xs: Array = [-2560.0, -2100.0, -1750.0, -1400.0, -1100.0]
	for k in 81:
		xs.append(-800.0 + k * 20.0)
	xs.append_array([1100.0, 1400.0, 1750.0, 2100.0, 2560.0])
	var zs: Array = []
	for k in 32:
		zs.append(436.0 + k * 2.75)
	zs.append_array([ 534.0, 548.0, 566.0, 590.0, 630.0, 720.0, 1000.0, 1700.0, 2560.0])
	_mar(b, xs, zs, true)
	# Los otros tres costados de la isla
	var norte: Array = []
	for k in 9:
		norte.append(-2048.0 + k * 106.0)
	var ancho: Array = []
	for k in 33:
		ancho.append(-2560.0 + k * 160.0)
	_mar(b, ancho, norte, false)
	var lados: Array = []
	for k in 13:
		lados.append(-1200.0 + k * 136.333)
	lados[12] = 436.0
	for s: float in [-1.0, 1.0]:
		var l0: Array = [2560.0, 2300.0, 2050.0, 1850.0, 1700.0, 1550.0, 1400.0].map(func(q: float) -> float: return q * s)
		if s < 0.0:
			_mar(b, l0, lados, false)
		else:
			l0.reverse()
			_mar(b, l0, lados, false)
	_sin_tunel(b)
	var l := b.v.size()      # Lago
	b.vert(Vector3(-420, 25.4, -900), Vector3.UP, Vector2.ZERO, Color(0.1, 0, 0))
	for k in 33:
		b.vert(Vector3(-420 + cos(k * TAU / 32) * 72, 25.4, -900 + sin(k * TAU / 32) * 72), Vector3.UP, Vector2.ZERO, Color(0.7, 0, 0))
	for k in 32:
		b.idx.append_array([l, l + 1 + k, l + 2 + k])
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh_from({load("res://assets/materials/water.tres"): b})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## El tunel de la autopista cruza la superficie: ahi adentro no va mar.
static func _sin_tunel(b: MeshBuffer) -> void:
	ViaPlan.ensure()
	b.idx = ViaPlan.recortar(Vector2.ZERO, b.v, b.n, b.c, b.idx)
	b.uv.resize(b.v.size())
	b.uv2.resize(b.v.size())
	while b.t.size() < b.v.size() * 4:
		b.t.append_array([1.0, 0.0, 0.0, 1.0])


static func _mar(b: MeshBuffer, xs: Array, zs: Array, playa: bool) -> void:
	var n0 := b.v.size()
	for z: float in zs:
		for x: float in xs:
			var depth := CityPlan.WATER_Y - Terrain.height(x, z)
			var near := smoothstep(1000.0, 780.0, absf(x)) * smoothstep(610.0, 540.0, z) if playa else 0.0
			b.vert(Vector3(x, CityPlan.WATER_Y, z), Vector3.UP, Vector2.ZERO, Color(clampf(1.0 - depth / 4.0, 0.0, 1.0), clampf(0.3 + depth * 0.5, 0.0, 1.0) * near, 0))
	var nx := xs.size()
	for j in zs.size() - 1:
		for i in nx - 1:
			var a := n0 + j * nx + i
			b.idx.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])


## La isla entera en una malla liviana, para verla desde el resto del pais.
static func isla(m: Material) -> Node3D:
	Terrain.ensure()
	var nd := Node3D.new()
	var b := MeshBuffer.new()
	var st := 64.0
	var nx := 64
	var nz := 66
	for j in nz + 1:
		for i in nx + 1:
			var x := -2048.0 + i * st
			var z := -2048.0 + j * st
			b.vert(Vector3(x, Terrain.height(x, z), z), Terrain.normal(x, z), Vector2.ZERO, Color(0, 0, 1.0 if z > 413.0 or Terrain.isla(x, z) > 0.9 else 0.0))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			if maxf(maxf(b.v[a].y, b.v[a + 1].y), maxf(b.v[a + nx + 1].y, b.v[a + nx + 2].y)) > CityPlan.WATER_Y - 2.0:
				b.idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var w := MeshBuffer.new()
	var r := Pais.NEON
	w.quad_pts(Vector3(r.position.x, Pais.MAR, r.end.y), Vector3(r.end.x, Pais.MAR, r.end.y), Vector3(r.end.x, Pais.MAR, r.position.y), Vector3(r.position.x, Pais.MAR, r.position.y), Vector2.ONE, Color(0, 0, 0))
	_sin_tunel(w)
	for e: Array in [[b, m], [w, load("res://assets/materials/water.tres")]]:
		var n := MeshInstance3D.new()
		n.mesh = Models.mesh_from({e[1]: e[0]})
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nd.add_child(n)
	return nd


func _pier() -> void:
	var w := MeshBuffer.new()
	var body := StaticBody3D.new()
	add_child(body)
	var deck := func(at: Vector3, s: Vector3) -> void:
		for k in int(s.z / 1.2):
			w.box(Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -s.z * 0.5 + 0.6 + k * 1.2)), Vector3(s.x, s.y, 1.12), Color(0.26, 0.19, 0.13).lightened(fposmod(k * 0.37, 0.12)), true)
		Models.box_shape(body, s, Transform3D(Basis.IDENTITY, at))
		for k in int(s.z / 8.0):
			for sx in [-1, 1]:
				w.box(Transform3D(Basis.IDENTITY, at + Vector3(sx * (s.x * 0.5 - 0.3), -3.5, -s.z * 0.5 + 2 + k * 8)), Vector3(0.35, 7, 0.35), Color(0.14, 0.11, 0.09))
	deck.call(Vector3(60, 0.02, 485), Vector3(9, 0.3, 140))
	deck.call(Vector3(60, 0.02, 566), Vector3(26, 0.3, 22))
	# Marina: pantalanes
	for k in 4:
		deck.call(Vector3(415 + k * 26, -0.5, 455), Vector3(3, 0.3, 76))
	deck.call(Vector3(454, -0.5, 419), Vector3(84, 0.3, 4))
	Models.box_shape(body, Vector3(6, 0.2, 3.2), Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(454, -0.14, 416.4)))
	w.box(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(454, -0.14, 416.4)), Vector3(6, 0.2, 3.2), Color(0.3, 0.3, 0.3))
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): w})
	add_child(mi)
	for k in 34:
		for s in [-1, 1]:
			field.add("rail_glass", Models.street("rail_glass"), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(60 + s * 4.3, 0.17, 418 + k * 4.0)), 1)
	for k in 9:
		field.add("lamp_park", Models.street("lamp_park"), Transform3D(Basis.IDENTITY, Vector3(56.4, 0.17, 425 + k * 16)), 2)
	for e: Array in [["yacht", Vector3(406, -1.6, 470)], ["speedboat", Vector3(445.5, -1.6, 447)], ["speedboat", Vector3(471.5, -1.6, 452)], ["yacht", Vector3(484, -1.6, 474)], ["yacht", Vector3(-90, -1.6, 760)]]:
		field.add(e[0], Models.craft(e[0]), Transform3D(Basis(Vector3.UP, PI), e[1]), 4)
	# Playa
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 56:
		var x := rng.randf_range(-520, 380)
		if absf(x - 60) < 14:
			continue
		var z := rng.randf_range(424, 442)
		var at := Vector3(x, Terrain.height(x, z), z)
		field.add("parasol_beach", Models.street("parasol_beach"), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), 1)
		field.add("towel", Models.street("towel"), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), at + Vector3(1.4, 0.05, 0)), 1)
	for x in [-300, -60, 220]:
		field.add("lifeguard", Models.street("lifeguard"), Transform3D(Basis.IDENTITY, Vector3(x, Terrain.height(x, 436), 436)), 2)
	for k in 90:
		var x := -690.0 + k * 15.5
		if k % 4 == 0 or absf(x - 60) < 7:
			continue
		var t := Models.tree("palm_a")
		field.add("palma", t[0], Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.05)), Vector3(x, 0.1, 418.0 + rng.randf_range(-0.6, 1.2))), 1)
		field.add("palma_l", t[1], Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.95), Vector3(x, 0.1, 418.0)), 5)
	field.start_at("palma_l", 140.0)


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var far: Dictionary = {}
	for k in 15000:
		var x := rng.randf_range(-1450, 1450)
		var z := rng.randf_range(-1700, 380)
		var d := maxf(-548.0 - z, absf(x) - 748.0)
		if d < 0.0 or Vector2(x + 420, z + 900).length() < 80 or Vector2(x + 640, z + 760).length() < 62:
			continue
		var r := Terrain.road_info(x, z)
		if x > 700.0 and x < 1000.0 and z > 240.0 and ViaPlan.carve(x, z, 99.0) < 60.0:      # la rampa de la autopista
			continue
		if r.x < 9.0 or Terrain._noise.get_noise_2d(x * 2.2, z * 2.2) < -0.12 + (0.25 if d < 60.0 else 0.0):
			continue
		if Vector2(x - 120, z + 1330).length() < 22 or Vector2(x + 260, z + 920).length() < 15 or Vector2(x - 210, z + 1180).length() < 15:
			continue
		if Terrain.normal(x, z).y < 0.76:
			continue
		var y := Terrain.height(x, z)
		if y < 2.5:
			continue
		var id: String = ["pine_a", "pine_b", "pine_a", "broad_a"][rng.randi() % 4] if y > 22 or rng.randf() < 0.3 else ["broad_a", "broad_b", "bush_a"][rng.randi() % 3]
		var t := Models.tree(id)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.15)), Vector3(x, y - 0.25, z))
		var both := r.x < 90.0 or d < 40.0
		if both:
			field.add("cerca_" + id, t[0], xf, 0)
		field.add(("lejos_" if both else "fondo_") + id, t[1], xf, 4, Color(0, 0, 0, 0), false)
	for id: String in ["pine_a", "pine_b", "broad_a", "broad_b", "bush_a"]:
		field.start_at("lejos_" + id, 82.0)


func _farm() -> void:
	var c := Vector3(-640, 20, -760)
	field.add("tractor", Models.street("tractor"), Transform3D(Basis(Vector3.UP, 0.6), c + Vector3(14, 0, 6)), 1)
	field.add("windmill", Models.street("windmill"), Transform3D(Basis.IDENTITY, c + Vector3(-22, 0, -14)), 4)
	field.add("windmill_rotor", Models.street("windmill_rotor"), Transform3D(Basis.IDENTITY, c + Vector3(-22, 0, -14)), 4)
	for k in 12:
		field.add("hay", Models.street("hay"), Transform3D(Basis(Vector3.UP, k * 1.3), c + Vector3(-10 + (k % 4) * 7, 0, 20 + (k / 4) * 7)), 1)
	field.add("casa_0", HouseKit.mesh(0), Transform3D(Basis(Vector3.UP, 0.4), c), 3)
	for k in 26:
		var a := k * TAU / 26
		if k != 3:
			field.add("fence", Models.street("fence"), Transform3D(Basis(Vector3.UP, -a + PI * 0.5), c + Vector3(cos(a) * 44, 0, sin(a) * 44)), 1)


func _road_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in range(8, Terrain.road.size() - 8, 5):
		var a := Terrain.road[i]
		var f := (Terrain.road[i + 1] - Terrain.road[i - 1]).normalized()
		var s := f.cross(Vector3.UP).normalized()
		for k in [-1, 1]:
			var p: Vector3 = a + s * k * 14.0
			if Terrain.height(p.x, p.z) < a.y - 3.0:
				field.add("fence", Models.street("fence"), Transform3D(Basis(Vector3.UP, atan2(f.x, f.z) + PI * 0.5), a + s * k * 5.6 - Vector3(0, 0.05, 0)), 2)
	var m := Vector3(120, 0, -1330)
	m.y = Terrain.height(m.x, m.z)
	for k in 3:
		field.add("bench", Models.street("bench"), Transform3D(Basis(Vector3.UP, 0), m + Vector3(-6 + k * 6, 0, 0)), 1)
	field.add("sign_parking", Models.street("sign_parking"), Transform3D(Basis(Vector3.UP, PI), m + Vector3(9, 0, 6)), 1)

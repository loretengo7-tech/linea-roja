class_name Posado
extends Node3D
## Lo que se le queda encima a quien camina: petalos y hojas cuando pasa bajo un arbol, copos cuando nieva. Se apoyan en la cabeza, los hombros y los
## brazos (puntos de la malla que miran para arriba en esa pose, pegados a su hueso); los copos se derriten y corriendo se cae todo.

const MAX := 54
const PETALOS := 7

var _mm := MultiMesh.new()
var _nodo := MultiMeshInstance3D.new()
var _q: Array = []                     ## [hueso, lugar en el hueso, normal, clase (0 hoja, 1 petalo, 2 copo), edad, vida, tamaño, giro, velocidad o null, donde, color, esqueleto]
var _sitios: Array = []                ## [hueso, lugar, normal, esqueleto (el pelo largo trae el suyo)]
var _de: Array = []                    ## de quien y con que ropa son los sitios
var _tarea := -1
var _sale: Array = []
var _falta_p := 1.5
var _falta_n := 0.0
var _viejo := 0.0


func _init() -> void:
	name = "Posado"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(0.075, 0.10)
	p.subdivide_width = 1
	p.subdivide_depth = 1
	p.material = ShaderMaterial.new()
	(p.material as ShaderMaterial).shader = load("res://shaders/hojarasca.gdshader")
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = p
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	_nodo.multimesh = _mm
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_nodo.visible = false
	add_child(_nodo)


func _exit_tree() -> void: _espera()


func _espera() -> void:
	if _tarea >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1


func cuantos(clase: int) -> int: return _q.filter(func(e: Array) -> bool: return e[3] == clase and e[8] == null).size()


## `copa`: [colores, cuanto, es petalo] del arbol que tiene encima, o vacio. `nieva`: 0 si esta a cubierto.
func tick(dt: float, h: Human, copa: Array, nieva: float, frio: float, rapido: float) -> void:
	if h == null or h.skeleton == null or not h.is_visible_in_tree() or GraphicsSettings.look == 0:
		_q.clear()
		_nodo.visible = false
		return
	var pide := not copa.is_empty() or nieva > 0.05
	if pide or not _q.is_empty(): _busca(dt, h)
	if _de.is_empty() or _de[0] != h.skeleton.get_instance_id():      # cambio de ropa o de persona
		_q.clear()
		_nodo.visible = false
		return
	if not _sitios.is_empty():
		if not copa.is_empty() and rapido < 3.0:
			_falta_p -= dt * float(copa[1]) * (0.6 + 1.6 * Viento.fuerza)
			if _falta_p <= 0.0:
				_falta_p = randf_range(2.0, 6.0)
				if cuantos(0) + cuantos(1) < PETALOS:
					var c: Color = copa[0].pick_random()
					c.a = 1.0 if copa[2] else 0.0
					_pone(c, 1 if copa[2] else 0, randf_range(25.0, 70.0), randf_range(0.36, 0.48) if copa[2] else randf_range(0.6, 0.85))
		_falta_n -= dt * nieva * (0.6 if rapido < 3.0 else 0.25)
		while _falta_n <= 0.0 and nieva > 0.05:
			_falta_n += 0.12
			_pone(Color(0.93, 0.96, 1.0, 2.0), 2, lerpf(5.0, 26.0, frio) * randf_range(0.7, 1.4), randf_range(0.10, 0.20))
	var n := 0
	var cae := clampf(rapido - 2.6, 0.0, 4.0) * 0.35 + 0.02 * Viento.fuerza
	for i in range(_q.size() - 1, -1, -1):
		var e: Array = _q[i]
		if not is_instance_valid(e[11]):
			_q.remove_at(i)
			continue
		var sk: Skeleton3D = e[11]
		e[4] += dt * (3.0 - 2.0 * frio if e[3] == 2 else 1.0)      # en cuanto afloja el frio, el copo dura menos
		if e[8] != null:      # ya se solto
			e[8] += (Vector3(0, -1.6, 0) + Viento.dir() * Viento.fuerza * 2.5 - e[8] * 1.4) * dt
			e[9] += e[8] * dt
			if e[4] > e[5]: _q.remove_at(i)
		elif e[4] > e[5] or randf() < cae * dt:
			if e[3] == 2 and e[4] > e[5]:
				_q.remove_at(i)
			else:
				e[9] = sk.global_transform * sk.get_bone_global_pose(e[0]) * (e[1] as Vector3)
				e[8] = Viento.dir() * 0.4 + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3))
				e[4] = 0.0
				e[5] = 1.4 if e[3] < 2 else 0.5
	for e: Array in _q:
		var k: float = e[6] * smoothstep(0.0, 0.12, e[4])
		if e[3] == 2 and e[8] == null: k *= smoothstep(1.0, 0.45, e[4] / e[5])      # se derrite
		var x: Transform3D
		if e[8] == null:
			var b := (e[11] as Skeleton3D).global_transform * (e[11] as Skeleton3D).get_bone_global_pose(e[0])
			var nn: Vector3 = (b.basis * (e[2] as Vector3)).normalized()
			x = Transform3D(Basis(Quaternion(Vector3.UP, nn)) if nn.y > -0.99 else Basis.IDENTITY, b * (e[1] as Vector3) + nn * (0.006 if e[3] < 2 else 0.003))
		else:
			x = Transform3D(Basis.from_euler(Vector3(e[4] * 4.0 + e[7], e[7], e[4] * 3.0)), e[9])
		x.basis = x.basis * Basis(Vector3.UP, e[7]) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001))
		_mm.set_instance_transform(n, x)
		_mm.set_instance_color(n, e[10])
		n += 1
	_mm.visible_instance_count = n
	_mm.custom_aabb = AABB(h.global_position - Vector3.ONE * 3.0, Vector3.ONE * 6.0)
	_nodo.visible = n > 0


func _pone(c: Color, clase: int, vida: float, tam: float) -> void:
	if _q.size() >= MAX or _sitios.is_empty(): return
	var s: Array = _sitios.pick_random()
	_q.append([s[0], s[1], s[2], clase, 0.0, vida, tam, randf() * TAU, null, Vector3.ZERO, c, s[3]])


## Los sitios se calculan en otro hilo, una vez por persona y ropa.
func _busca(dt: float, h: Human) -> void:
	if _tarea >= 0:
		if WorkerThreadPool.is_task_completed(_tarea):
			_espera()
			_sitios = _sale
		return
	_viejo -= dt
	if _viejo > 0.0: return
	_viejo = 1.0
	var sk := h.skeleton
	var clave: Array = [sk.get_instance_id()]
	var piezas: Array = []
	for m: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.skin == null and not m.get_parent() is BoneAttachment3D or not m.is_visible_in_tree() or String(m.name).ends_with("LOD1"): continue
		piezas.append(m)
		clave.append(m.mesh.get_rid())
	if clave == _de: return
	_de = clave
	_q.clear()
	_sitios = []
	var datos: Array = []
	for m: MeshInstance3D in piezas:
		var pega := m.get_parent() as BoneAttachment3D
		var su := sk
		var hu: Array = []
		var de: Array = []
		if m.skin == null:      # pelo y accesorios que cuelgan enteros de un hueso
			hu = [sk.find_bone(pega.bone_name)]
			de = [m.transform]
		else:
			su = m.get_node_or_null(m.skeleton) as Skeleton3D
			if su == null: continue
			for b in m.skin.get_bind_count():
				var i := m.skin.get_bind_bone(b)
				if i < 0: i = su.find_bone(m.skin.get_bind_name(b))
				hu.append(i)
				de.append(m.skin.get_bind_pose(b))
		var giro := Transform3D(su.global_basis, su.global_position - sk.global_position)
		var pose: Array = []
		for i in hu: pose.append(giro * su.get_bone_global_pose(i) if i >= 0 else Transform3D())
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_NORMAL] == null or a[Mesh.ARRAY_INDEX] == null or m.skin and a[Mesh.ARRAY_BONES] == null: continue
			datos.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_BONES] if m.skin else PackedInt32Array(), a[Mesh.ARRAY_WEIGHTS] if m.skin else PackedFloat32Array(), a[Mesh.ARRAY_INDEX], hu, de, pose, su])
	_tarea = WorkerThreadPool.add_task(func() -> void: _sale = sitios(datos))


## Puntos de arriba de todo (nada los tapa), de la cintura para arriba, en la pose de ese momento. Uno por triangulo que mira para arriba.
static func sitios(datos: Array) -> Array:
	var todos: Array = []
	var techo := {}
	var lo := INF
	var hi := -INF
	for d: Array in datos:
		var v: PackedVector3Array = d[0]
		var n: PackedVector3Array = d[1]
		var bo: PackedInt32Array = d[2]
		var pe: PackedFloat32Array = d[3]
		var ix: PackedInt32Array = d[4]
		var p := PackedVector3Array()
		p.resize(v.size())
		var cual := PackedInt32Array()
		cual.resize(v.size())
		var w := bo.size() / maxi(v.size(), 1)
		for i in v.size():
			var k := i * w
			for j in w:
				if pe[i * w + j] > pe[k]: k = i * w + j
			cual[i] = bo[k] if w > 0 else 0
			p[i] = (d[7][cual[i]] as Transform3D) * (d[6][cual[i]] as Transform3D) * v[i]
			lo = minf(lo, p[i].y)
			hi = maxf(hi, p[i].y)
			var c := Vector2i(floori(p[i].x / 0.03), floori(p[i].z / 0.03))
			if p[i].y > techo.get(c, -INF): techo[c] = p[i].y
		for t in range(0, ix.size() - 2, 3):
			var b := cual[ix[t]]
			if d[5][b] < 0: continue
			var no := (d[6][b] as Transform3D).basis * (n[ix[t]] + n[ix[t + 1]] + n[ix[t + 2]])
			if ((d[7][b] as Transform3D).basis * no).normalized().y < 0.55: continue
			var g := (p[ix[t]] + p[ix[t + 1]] + p[ix[t + 2]]) / 3.0
			var q := (d[7][b] as Transform3D).affine_inverse() * g
			var c := Vector2i(floori(g.x / 0.03), floori(g.z / 0.03))
			todos.append([d[5][b], q, no.normalized(), g, c, d[8]])
	var r: Array = []
	var ya := {}      # uno por cuadrito de 3 cm: si no, se amontonan donde la malla es mas fina
	for t: Array in todos:
		if t[3].y < lerpf(lo, hi, 0.55): continue
		var tapa := -INF
		for a in range(-1, 2):
			for b in range(-1, 2): tapa = maxf(tapa, techo.get(t[4] + Vector2i(a, b), -INF) - 0.03 * float(absi(a) + absi(b)))
		if t[3].y > tapa - 0.02 and not ya.has(t[4]):
			ya[t[4]] = true
			r.append([t[0], t[1], t[2], t[5]])
	return r

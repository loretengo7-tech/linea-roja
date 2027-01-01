class_name ShibFolk
extends Node3D
## Multitud de Shibuya. Cada persona es una instancia de MultiMesh que camina sola en la placa (shaders/shib_people.gdshader);
## aca solo se decide por donde sigue cuando termina un tramo, asi cientos cuestan menos que un punado de personajes completos.

static var DIR := "res://assets/anime/gente/"
const LAP := 0.33                ## cada cuanto se rearma lo visible
const TOPS := ["1c1f26", "2b2f3a", "e8e4da", "5a6b52", "7c2a2a", "284a6b", "c9a24a", "d98fa8", "8a8f98", "3b2f4a", "b8c4cc", "6a4a34"]

class One:
	var v := 0
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var t0 := 0.0
	var t1 := 0.0
	var i := 0
	var prev := -1
	var next := -1
	var cr := -1
	var walking := false
	var crossing := false
	var speed := 1.3
	var gait := 1.3
	var yaw := 0.0
	var turn := 0.0
	var clip := 0
	var seed := 0.0
	var sc := 1.0
	var off := Vector2.ZERO
	var tint := Color(0, 0, 0, 0)
	var brolly := false
	var mm: MultiMesh
	var slot := -1
	var val := -1                ## y su valija
	var pie := -1                ## su lugar entre las sombras de contacto
	var techo := 0.0             ## hasta cuando no vuelve a buscar reparo
	var bajo := false            ## va hacia un alero, o ya esta debajo
	var seco := 0.0              ## hasta cuando no lo vuelven a salpicar
	var down := 0                ## 1 en el piso, 2 se levanta, 3 huye
	var hurt := 0.0
	var dead := false            ## no se levanta: cuando termina de estar en el piso aparece otro lejos
	var slide := 0.0
	var calm := 0.0              ## instante en que deja de huir
	var doble: Human             ## mientras cae, un personaje completo ocupa su lugar

var graph: ShibGraph
var folk: Array[One] = []
var clock := 0.0
var density := 1.0
var cap := 0                     ## tope para las escenas que la quieren mas chica
var _rng := RandomNumberGenerator.new()
var _info: Array = []
## Cuantos de cada tanda van en yukata: los pueblos termales y Gion, muchos; un centro moderno, alguno suelto.
const YUKATA := {"kinosaki": 12, "ginzan": 9, "kioto": 5, "kanazawa": 4, "takayama": 4, "furukawa": 4, "kamakura": 3, "shirakawa": 2, "suwa": 2, "onomichi": 2, "fuji": 2, "tokio": 2}
var _pool: Array[int] = []
var _near: Array[MultiMeshInstance3D] = []
var _far: Array[MultiMeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _umb: MultiMeshInstance3D
var _umat: ShaderMaterial
var _pies: MultiMeshInstance3D   ## sombra de contacto de cada uno
var _t := 0.0
var _k := 0
var _dir := Vector3.FORWARD
var _rain := false
var _llueve := 0.0
var viaje := false               ## es un aeropuerto: muchos llevan valija
var marco := Transform3D.IDENTITY      ## del lugar techado, ya invertido
var techado := Rect2()           ## en ese marco (x, z): ahi adentro no llueve
var _val: MultiMeshInstance3D
var _vmat: ShaderMaterial
func _dentro(o: One) -> bool:
	if not techado.has_area(): return false
	var q := marco * o.a
	return techado.has_point(Vector2(q.x, q.z))
## Va con una valija en la mano izquierda (acciones 11 al andar y 12 parado): no lleva paraguas ni mira el telefono.
func _con_valija(o: One) -> bool: return viaje and o.seed < 0.62
func _moja(o: One) -> bool: return _llueve > 0.55 and not _lleva(o) and not _dentro(o)


## Muchos con valija de ruedas.
func con_valijas() -> void:
	viaje = true
	_vmat = ShaderMaterial.new()
	_vmat.shader = load("res://shaders/valija.gdshader")
	_vmat.set_shader_parameter("reach", reach())
	_val = _multi(_valija(), _vmat)


static func _valija() -> ArrayMesh:
	var b := MeshBuffer.new()
	var caja := func(p: Vector3, s: Vector3, chapa: float, canto := 0.0) -> void:
		var d := b.v.size()
		if canto > 0.0:      # cantos redondeados: dos cajas cruzadas y las esquinas a 45 grados
			b.box(Transform3D(Basis.IDENTITY, p), Vector3(s.x - canto * 2.0, s.y, s.z), Color.WHITE, true)
			b.box(Transform3D(Basis.IDENTITY, p), Vector3(s.x, s.y - canto * 2.0, s.z), Color.WHITE, true)
			for x: float in [-1.0, 1.0]:
				for y: float in [-1.0, 1.0]:
					b.box(Transform3D(Basis(Vector3.BACK, PI * 0.25), p + Vector3((s.x * 0.5 - canto) * x, (s.y * 0.5 - canto) * y, 0)), Vector3(canto * 1.414, canto * 1.414, s.z), Color.WHITE, true)
		else:
			b.box(Transform3D(Basis.IDENTITY, p), s, Color.WHITE, true)
		for i in range(d, b.v.size()): b.uv2[i] = Vector2(chapa, 0)
	caja.call(Vector3(0, 0.39, 0.062), Vector3(0.40, 0.60, 0.115), 1.0, 0.05)
	caja.call(Vector3(0, 0.39, -0.062), Vector3(0.40, 0.60, 0.115), 1.0, 0.05)
	caja.call(Vector3(0, 0.39, 0), Vector3(0.385, 0.585, 0.02), 0.0, 0.05)      # el cierre
	for x: float in [-0.13, -0.065, 0.0, 0.065, 0.13]:      # nervios de la chapa
		for z: float in [-1.0, 1.0]: caja.call(Vector3(x, 0.39, 0.122 * z), Vector3(0.022, 0.50, 0.012), 1.0)
	caja.call(Vector3(0, 0.705, 0.03), Vector3(0.13, 0.022, 0.03), 0.0)      # manija corta de arriba
	for s: float in [-1.0, 1.0]:
		caja.call(Vector3(0.10 * s, 0.86, -0.06), Vector3(0.016, 0.36, 0.016), 0.0)
		for z: float in [-1.0, 1.0]: caja.call(Vector3(0.15 * s, 0.045, 0.085 * z), Vector3(0.032, 0.09, 0.075), 0.0)
	caja.call(Vector3(0, 1.04, -0.06), Vector3(0.22, 0.030, 0.034), 0.0)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	return m
var tifon := 0.0                 ## 0 a 1: casi nadie en la calle, y los paraguas no aguantan
var _push := PackedVector4Array([Vector4(0, 0, -1, 0), Vector4(0, 0, -1, 0), Vector4(0, 0, -1, 0), Vector4(0, 0, -1, 0)])
var _was := PackedVector4Array()


## Lo que conviene leer en otro hilo.
static func files() -> Array:
	var d := "res://assets/anime/gente/" if Estilo.anime else "res://assets/shibuya/gente/"
	return [d + "gente.res"] + range(40).map(func(i: int) -> String: return d + "%02d.png" % i).filter(func(f: String) -> bool: return ResourceLoader.exists(f))


func setup(g: ShibGraph, air: Pausa = null) -> void:
	graph = g
	DIR = "res://assets/anime/gente/" if Estilo.anime else "res://assets/shibuya/gente/"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.seed = 4077
	var p: ShibPack = load(DIR + "gente.res")
	_info = (JSON.parse_string(FileAccess.get_file_as_string(DIR + "acciones.json")) as Dictionary).gente
	for i in _info.size():
		if air and air.corto(): await air.sigue
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/shib_people.gdshader")
		m.set_shader_parameter("tex", load(DIR + "%02d.png" % i))
		m.set_shader_parameter("bones", p.parts.huesos)
		m.set_shader_parameter("base", float(_info[i].base))
		m.set_shader_parameter("stride", Vector2(_info[i].stride, _info[i].stride_fast))
		_mats.append(m)
		_near.append(_multi(p.parts["cerca_%d" % i], m))
		_far.append(_multi(p.parts["lejos_%d" % i], m))
	_pool.assign(range(mini(_info.size(), 12)))
	if _info.size() > 16:      # doce por lugar, para no dibujar de mas; en yukata, segun donde se este
		var id: String = graph.ward.id if graph.get("ward") != null else ""
		var all: Array = range(16)
		seed(hash(id))
		all.shuffle()
		randomize()
		var y: int = YUKATA.get(id, 1)
		_pool.assign(all.slice(0, 12 - mini(y, 4)))
		for i in y:
			_pool.append(16 + (i + absi(hash(id))) % 4)
	if graph.get("ward") != null and ShibuyaPlan.is_far(graph.ward.id):      # un pueblo chico no tiene el gentio de una estacion
		density = clampf(graph.ped.size() / 4500.0, 0.28, 1.0)
	_umat = ShaderMaterial.new()
	_umat.shader = load("res://shaders/shib_umbrella.gdshader")
	_umb = _multi(_umbrella(), _umat)
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/pie.gdshader")
	pm.render_priority = 1      # encima de los reflejos del piso
	var pl := PlaneMesh.new()
	pl.size = Vector2(0.95, 0.80)
	_pies = _multi(pl, pm)
	apply_quality()
	if not GraphicsSettings.profile_changed.is_connected(apply_quality):
		GraphicsSettings.profile_changed.connect(apply_quality)


## Calle cerrada por una carrera: nadie cruza ni pisa la pista, y cerca de ella se paran a mirar.
var _off := PackedByteArray()          ## por punto: 1 si esta sobre la pista, 2 si la tiene al lado
var _look := PackedVector2Array()
func watch(path: PackedVector3Array, free: PackedFloat32Array) -> void:
	_off.resize(graph.ped.size())
	_off.fill(0)
	_look.resize(graph.ped.size())
	for j in graph.ped.size():
		var q := graph.ped[j]
		var best := INF
		for i in path.size():
			var v := ShibuyaPlan.loc(path[i])
			var d := v.distance_to(q) - free[i]
			if d < best:
				best = d
				_look[j] = v
		_off[j] = 1 if best < 1.1 else 2 if best < 9.0 else 0


func _multi(mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	n.multimesh = mm
	n.material_override = mat
	n.layers = 2
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.visible = false
	add_child(n)
	return n


func reach() -> float: return [72.0, 95.0, 115.0, 135.0][GraphicsSettings.level]
func most() -> int:
	var n: int = [80, 150, 230, 320][GraphicsSettings.level]
	return mini(n, cap) if cap > 0 else n


func apply_quality() -> void:
	for m in _mats:
		m.set_shader_parameter("reach", reach())
	_umat.set_shader_parameter("reach", reach())
	for n in _near:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if GraphicsSettings.level >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in _far:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_umb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func wanted(rain: float) -> int:
	var h := Life.hour() if Life.active and _off.is_empty() else 21.0      # una carrera junta publico a cualquier hora
	var k := 0.22 if h < 5.0 else 0.6 if h < 7.5 else 1.0 if h < 23.5 else 0.6
	return int(most() * k * (0.75 if rain > 0.3 else 1.0) * (1.0 - 0.88 * tifon) * density)


## Reparte a todos de una vez alrededor de un punto.
func prime(p: Vector3, rain := 0.0) -> void:
	for o in folk:
		_drop(o)
	folk.clear()
	_rain = rain > 0.2
	_llueve = rain
	if Life.active: fresco = [1.0, 0.65, 0.0, 0.6][Life.season()]
	for i in wanted(rain):
		var o := _born()
		_place(o, p, false)
		folk.append(o)
	_t = 0.0


const LIGEROS := [0, 2, 6, 10]          ## de manga corta o pantalon corto, en la gente realista
const ABRIGADOS := [1, 4, 5, 7, 8]      ## con campera
var fresco := 0.5                       ## 0 calor, 1 frio
func _incomodo(v: int) -> float:
	if Estilo.anime: return fresco * 0.9 if v == 15 or v >= 16 and _pool.size() - _pool.count(16) > 4 else 0.0
	return clampf(fresco * 2.0 - 1.0, 0.0, 0.95) if v in LIGEROS else clampf(1.0 - fresco * 2.0, 0.0, 0.9) if v in ABRIGADOS else 0.0


func _born() -> One:
	var o := One.new()
	o.v = _pool[_rng.randi() % _pool.size()]
	for i in 3:      # segun el tiempo: con frio casi nadie sale de manga corta, y con calor casi nadie de campera
		if _rng.randf() > _incomodo(o.v): break
		o.v = _pool[_rng.randi() % _pool.size()]
	o.seed = _rng.randf() * 0.98
	o.sc = _rng.randf_range(0.93, 1.05) * (0.95 if _info[o.v].get("sex", "f" if o.v >= 6 else "m") == "f" else 1.0)
	var a := _rng.randf() * TAU
	o.off = Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * 0.75
	o.gait = _rng.randf_range(1.05, 1.55)
	if _rng.randf() < 0.75:
		o.tint = Color(Color(TOPS[_rng.randi() % TOPS.size()]).srgb_to_linear(), 0.92)
	o.brolly = _rng.randf() < 0.72
	return o


## Lo lleva a un punto de las veredas dentro del alcance; con `far_only`, donde no se lo vea aparecer.
func _place(o: One, p: Vector3, far_only: bool) -> void:
	_drop(o)
	o.down = 0
	o.hurt = 0.0
	o.dead = false
	o.bajo = false
	o.slide = 0.0
	var q := graph.loc(p)
	var r := reach()
	var cam := get_viewport().get_camera_3d()
	var pick := -1
	for i in 90:
		var j := _rng.randi() % graph.ped.size()
		var d := graph.ped[j].distance_to(q)
		if not _off.is_empty() and _off[j] == 1:
			continue
		if d > r * 0.97 or d < (r * 0.45 if far_only else 2.5) or _rng.randf() > lerpf(1.0, 0.3, clampf(graph.hub[j] / 260.0, 0.0, 1.0)):
			continue
		if far_only and d < r * 0.86 and cam and cam.is_position_in_frustum(graph.spot(j) + Vector3.UP):
			continue
		pick = j
		break
	if pick < 0:
		o.t0 = clock
		o.t1 = clock + _rng.randf_range(0.3, 1.0)
		o.a = Vector3(0, -900, 0)
		o.b = o.a
		o.walking = false
		o.i = -1
		return
	o.i = pick
	o.prev = -1
	o.a = graph.spot(pick) + Vector3(o.off.x, 0, o.off.y)
	o.b = o.a
	o.yaw = _rng.randf() * TAU
	o.turn = 0.0
	_choose(o)
	if o.walking:                                    # a mitad de camino, para que no arranquen todos juntos
		var u := _rng.randf()
		o.t0 -= (o.t1 - o.t0) * u
		o.t1 = o.t0 + o.a.distance_to(o.b) / maxf(o.speed, 0.1)


func _drop(o: One) -> void:
	if o.doble: _saca_doble(o)
	if o.crossing:
		_busy(o, -1)
	o.crossing = false
	o.slot = -1


func _busy(o: One, k: int) -> void:
	var n := graph.cross_node(o.cr)
	if not graph.lit.has(n):
		graph.busy[n] = maxi(0, graph.busy.get(n, 0) + k)


func at(o: One) -> Vector3:
	if not o.walking or o.t1 <= o.t0:
		return o.a
	return o.a.lerp(o.b, clampf((clock - o.t0) / (o.t1 - o.t0), 0.0, 1.0))


# --------------------------------------------------------------- decisiones

## Sin paraguas y con lluvia fuerte corre al alero mas cercano y espera ahi. Falso si no hay ninguno a mano.
func _reparo(o: One) -> bool:
	if clock < o.techo: return false
	o.techo = clock + 6.0
	var mejor := 9.0
	var va := Vector3.INF
	for v: Array in Cables.cerca(o.a, 9.0):
		if not v[4] or float(v[3]) < 2.0 or float(v[3]) > 8.0: continue
		var q := Geometry3D.get_closest_point_to_segment(o.a, v[0], v[1])
		var d := Vector2(q.x - o.a.x, q.z - o.a.z).length()
		if d < mejor and absf(q.y - float(v[3]) - o.a.y) < 1.2:
			mejor = d
			va = Vector3(q.x, o.a.y, q.z)
	if not va.is_finite(): return false
	var r := PhysicsRayQueryParameters3D.create(o.a + Vector3.UP, va + Vector3.UP, 1)
	if is_inside_tree() and not get_world_3d().direct_space_state.intersect_ray(r).is_empty(): return false
	o.techo = clock + _rng.randf_range(25.0, 60.0)
	o.next = o.i
	o.cr = -1
	o.bajo = true
	_go(o, 2.9)
	o.b = va
	o.t1 = clock + maxf(0.2, Vector2(va.x - o.a.x, va.z - o.a.z).length() / o.speed)
	var d := va - o.a
	if d.length() > 0.05: _face(o, atan2(-d.x, -d.z))
	o.clip = 10
	return true


func _choose(o: One) -> void:
	if o.bajo:      # ya esta debajo del alero: espera a que afloje
		o.bajo = false
		if _llueve > 0.45: o.bajo = clock < o.techo
		if o.bajo:
			_stand(o, _rng.randf_range(6.0, 14.0), 2 if o.seed < 0.5 else 5)
			return
		o.techo = clock + 40.0
	if _moja(o):
		if _off.is_empty() and _reparo(o): return
	if not _rain and _rng.randf() < 0.035:
		_stand(o, _rng.randf_range(6.0, 20.0), 5 if _rng.randf() < 0.2 else 7 if _rng.randf() < 0.3 else 3)
		return
	var n := graph.wander(o.i, o.prev, _rng, 0.55 if _rng.randf() < 0.6 else -0.1)
	if not _off.is_empty() and (n[1] >= 0 or _off[n[0]] == 1 or (_off[o.i] == 2 and _rng.randf() < 0.55)):
		var d := _look[o.i] - graph.ped[o.i]
		_stand(o, _rng.randf_range(9.0, 30.0), 5 if _rng.randf() < 0.45 else 7 if _rng.randf() < 0.35 else 2, atan2(-d.x, -d.y) + _rng.randf_range(-0.3, 0.3))
		o.prev = -1
		o.cr = -1
		return
	o.next = n[0]
	o.cr = n[1]
	if o.cr >= 0:
		_curb(o)
	else:
		_go(o, o.gait if not _moja(o) or _con_valija(o) else 2.7 + o.seed * 0.7)
		if _moja(o) and not _con_valija(o): o.clip = 10      # sin paraguas, al trote


## Con viento de tifon el paraguas se da vuelta: lo cierran.
func _lleva(o: One) -> bool: return o.brolly and tifon < 0.45


## En el cordon: cruza si alcanza el tiempo, y si no espera.
func _curb(o: One) -> void:
	var left := graph.may_cross(o.cr, clock)
	var l := graph.ped[o.i].distance_to(graph.ped[o.next])
	if left > l / 2.1 + 0.4:
		var c: Array = ShibuyaPlan.data.cross[o.cr]      # se abren a lo ancho de la senda
		o.crossing = true
		_busy(o, 1)
		var side := Vector2(float(c[3]) - float(c[1]), float(c[0]) - float(c[2])).normalized()
		_go(o, maxf(o.gait, l / (left - 0.4)), side * _rng.randf_range(-0.42, 0.42) * float(c[4]))
		return
	var d := graph.ped[o.next] - graph.ped[o.i]
	_stand(o, (-left + _rng.randf_range(0.1, 2.2)) if left < 0.0 and graph.lit.has(graph.cross_node(o.cr)) else (_rng.randf_range(20.0, 24.0) if graph.lit.has(graph.cross_node(o.cr)) else 0.5), 2 if o.seed < 0.7 else 3, atan2(-d.x, -d.y))


func _go(o: One, speed: float, extra := Vector2.ZERO) -> void:
	var e := graph.spot(o.next)
	o.b = e + Vector3(o.off.x + extra.x, 0, o.off.y + extra.y)
	if o.crossing:                                   # baja el cordon al salir y lo sube al llegar
		o.a.y = ShibuyaPlan.height(o.a.x, o.a.z) + 0.02
		o.b.y = ShibuyaPlan.height(o.b.x, o.b.z) + 0.02
	var d := o.b - o.a
	var l := Vector2(d.x, d.z).length()
	o.speed = speed * (1.0 if not _rain else 1.12)
	o.walking = true
	o.t0 = clock
	o.t1 = clock + l / o.speed
	_face(o, atan2(-d.x, -d.z) if l > 0.05 else o.yaw)
	o.clip = 11 if _con_valija(o) else 4 if _rain and _lleva(o) and not _dentro(o) else 1 if o.speed > 1.42 else 0


func _run(o: One) -> void:
	_go(o, 4.4 + o.seed * 1.4)
	o.clip = 10


## Un golpe: cae hacia atras, resbala y despues se levanta y huye.
func strike(o: One, push: Vector3, secs: float) -> void:
	if o.i < 0:
		return
	if o.down == 1:
		o.t1 = maxf(o.t1, clock + secs)
		return
	o.a = at(o)
	_drop_cross(o)
	o.b = o.a
	o.walking = false
	o.cr = -1
	o.t0 = clock
	o.t1 = clock + secs
	o.yaw = atan2(push.x, push.z)
	o.turn = 0.0
	o.slide = -clampf(push.length(), 0.0, 9.0)
	o.down = 1
	o.clip = 8
	if push.length() > 4.0: _pone_doble(o, push)
	_write(o)


const DOBLES := 3
## Color de pelo con que quedo pintado cada modelo de la multitud: el completo sale con el mismo
const PELO := ["1f1c26", "593b26", "c29e63", "1f1c26", "adb0ba", "3d261c", "472e24", "1c1a24", "4a6bb8", "66422b", "ed8fb3", "1f1c26", "1f1c26", "0d0d12", "8c7347", "1f120d", "1f1c26", "452e24", "593b26", "26242e"]
var _dobles: Array[One] = []
var _quien: Array = []             ## ropa de cada modelo de la multitud (gente.json)


## Los de uniforme de colegio: nadie los puede lastimar, siempre alcanzan a correrse.
func escolar(o: One) -> bool:
	if _quien.is_empty(): _quien = JSON.parse_string(FileAccess.get_file_as_string(DIR + "gente.json"))
	return String(_quien[o.v].get("body", "")).ends_with("_colegio")


## El dibujo de la multitud no tiene esqueleto en el procesador: para caer con fisica se lo cambia por el mismo personaje completo.
func _pone_doble(o: One, push: Vector3) -> void:
	if GraphicsSettings.level < 1 or escolar(o): return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(o.a) > 1200.0: return
	if _dobles.size() >= DOBLES: _saca_doble(_dobles[0])
	var e: Dictionary = _quien[o.v]
	var l := Look.default_look(e.sex)
	if e.has("body"):
		l.merge({"a_body": e.body, "a_hair": e.hair, "a_de": l.outfit}, true)
		if o.tint.a > 0.0: l.top = (Color(o.tint * 1.6, 1.0)).clamp().linear_to_srgb().to_html(false)
	else:
		l.outfit = e.outfit
		l.face = Look.faces(e.sex).find(e.face)
	var h := Human.create(l, true)
	add_child(h)
	if e.has("body") and o.v < PELO.size():
		for n: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
			var m := n.material_override as ShaderMaterial
			if m and m.get_shader_parameter("hair") is Color and m.get_shader_parameter("hair").a > 0.0: m.set_shader_parameter("hair", Color(PELO[o.v]))
	h.global_position = o.a
	h.rotation.y = o.yaw + PI if push.dot(Basis(Vector3.UP, o.yaw).z) < 0.0 else o.yaw
	h.scale = Vector3.ONE * o.sc
	h.play("idle", 1.0, 0.0)
	h.anim.advance(0.0)
	if not Caida.en(h, push.limit_length(11.0), 0.7):
		h.queue_free()
		return
	h.play("u_knock", 1.0, 0.0)
	o.doble = h
	o.slide = 0.0
	_dobles.append(o)


func _saca_doble(o: One) -> void:
	_dobles.erase(o)
	if is_instance_valid(o.doble): o.doble.queue_free()
	o.doble = null
	if o.i >= 0: _write(o)


func _sigue_dobles() -> void:
	for o: One in _dobles.duplicate():
		var c := Caida.de(o.doble)
		if o.i < 0 or o.down not in [1, 2] or o.down == 1 and c == null:
			_saca_doble(o)
		elif c and c.suelta:
			o.a = c.piso()
			o.b = o.a
			if c.quieto > 0.0: o.yaw = c.rumbo()
			if o.down == 2:
				if c.t < 5.0 and not c.lista():      # todavia rueda: se levanta un poco despues
					o.t0 = clock
					o.t1 = clock + 1.45
				else:
					o.yaw = c.levanta()
					o.doble.global_position = o.a
					o.doble.rotation.y = o.yaw
					o.doble.play("u_up", 1.0, 0.0)
					o.t0 = clock
					o.t1 = clock + 1.45


var _aviso := 0.0
## Un auto en marcha contra la multitud: quien esta adelante sale corriendo y a quien alcanza lo tira. Devuelve a los que tiro.
var _cerca: Array[One] = []
var _cerca_t := 0.0
var _solo := false              ## `panic` mira solo a los de `_cerca`
var _cerca_r := 0.0
var _cerca_en := Vector3.INF
func choca(car: Vehicle, dt: float) -> Array[One]:
	var out: Array[One] = []
	var v := car.linear_velocity * Vector3(1, 0, 1)
	var sp := v.length()
	if sp < 5.5: return out
	var donde := car.global_position
	_cerca_t -= dt
	if _cerca_t <= 0.0 or donde.distance_squared_to(_cerca_en) > _cerca_r * _cerca_r * 0.09:      # solo se miran los que el auto puede alcanzar en este ratito
		_cerca_t = 0.2
		_cerca_en = donde
		_cerca_r = 12.0 + sp * 1.3
		_cerca.clear()
		for o in folk:
			if at(o).distance_squared_to(donde) < _cerca_r * _cerca_r: _cerca.append(o)
	_aviso -= dt
	if _aviso <= 0.0:
		_aviso = 0.15
		if not _cerca.is_empty():
			_solo = true
			panic(donde + v * 0.75, 1.7)
			_solo = false
	var inv := car.global_transform.affine_inverse()
	var half := car.config.size * 0.5
	for o in _cerca:
		if o.i < 0 or o.down in [1, 2]: continue
		var q := at(o)
		if absf(q.x - donde.x) > 4.0 or absf(q.z - donde.z) > 4.0: continue
		var l := inv * q
		if absf(l.x) > half.x + 0.25 or absf(l.z) > half.z + 0.3 or absf(l.y) > 1.8: continue
		if escolar(o): continue
		out.append(o)
	return out


func _drop_cross(o: One) -> void:
	if o.crossing:
		_busy(o, -1)
	o.crossing = false


## Los que estan cerca de algo peligroso salen corriendo para el otro lado.
func panic(p: Vector3, r: float) -> void:
	for o in (_cerca if _solo else folk):
		if o.i < 0 or o.down in [1, 2]:
			continue
		var q := at(o)
		if q.distance_to(p) > r:
			continue
		o.calm = clock + _rng.randf_range(6.0, 11.0)
		if o.down == 3:
			continue
		o.down = 3
		o.a = q
		_drop_cross(o)
		var there := o.i if not o.walking else o.next
		if o.walking and graph.spot(o.i).distance_to(p) > graph.spot(o.next).distance_to(p):
			there = o.i
			o.i = o.next
		o.next = there
		o.cr = -1
		_run(o)
		_write(o)


## Lo salpico un auto: se frena y se da vuelta a mirarlo. Una vez cada tanto.
func salpicado(o: One, de: Vector3) -> void:
	if clock < o.seco: return
	o.seco = clock + 12.0
	var q := at(o)
	if o.walking and graph.spot(o.next).distance_squared_to(q) < graph.spot(o.i).distance_squared_to(q): o.i = o.next
	o.a = q
	_stand(o, _rng.randf_range(1.6, 2.8), 2, atan2(q.x - de.x, q.z - de.z))
	o.cr = -1
	_write(o)


func _stand(o: One, secs: float, clip: int, yaw := INF) -> void:
	o.walking = false
	o.t0 = clock
	o.t1 = clock + maxf(secs, 0.3)
	_face(o, yaw if yaw < INF else o.yaw + _rng.randf_range(-1.6, 1.6))
	o.clip = 12 if _con_valija(o) else 6 if _rain and _lleva(o) and not _dentro(o) else clip


func _face(o: One, y: float) -> void:
	o.turn = angle_difference(y, o.yaw)
	o.yaw = y


func _step(o: One, p: Vector3) -> void:
	if o.i < 0:
		_place(o, p, true)
		return
	if o.down == 1 and o.dead:
		_place(o, p, true)
		_write(o)
		return
	if o.down == 1:                                  # termino de estar en el piso: se levanta donde quedo
		o.a += Basis(Vector3.UP, o.yaw).z * -o.slide * 0.25
		o.slide = 0.0
		o.down = 2
		o.t0 = clock
		o.t1 = clock + 1.45
		o.clip = 9
		_write(o)
		return
	if o.down == 2:
		o.down = 3
		o.calm = clock + 9.0
		o.next = o.i
		_run(o)
		_write(o)
		return
	if o.walking:
		o.a = o.b
		o.prev = o.i
		o.i = o.next
		if o.crossing:
			o.crossing = false
			_busy(o, -1)
			o.a.y = graph.spot(o.i).y
		if o.down == 3 and clock < o.calm:
			var n: Array = [o.i, -1]
			for q in 5:                              # evita cruzar corriendo si puede
				n = graph.wander(o.i, o.prev, _rng, -0.1)
				if n[1] < 0:
					break
			o.next = n[0]
			o.cr = -1
			_run(o)
			_write(o)
			return
		o.down = 0
		_choose(o)
	elif o.cr >= 0:
		_curb(o)
	else:
		o.prev = -1
		_choose(o)
	_write(o)


# --------------------------------------------------------------- dibujo

func _xf(o: One) -> Transform3D:
	var b := Basis(Vector3.UP, o.yaw)
	var z := b.z
	if o.walking:
		var l := maxf(Vector2(o.b.x - o.a.x, o.b.z - o.a.z).length(), 0.05)
		z.y = -(o.b.y - o.a.y) / l
	if o.doble: return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), o.a - Vector3(0, 3, 0))
	return Transform3D(Basis(b.x * o.sc, b.y * o.sc, z * o.sc), o.a)


func _custom(o: One) -> Color:
	return Color(o.t0, o.speed if o.walking else o.slide if o.down == 1 else 0.0, o.turn, o.clip + o.seed)


## Actualiza una sola instancia (la que acaba de cambiar de tramo).
func _write(o: One) -> void:
	if o.slot >= 0 and o.mm:
		o.mm.set_instance_transform(o.slot, _xf(o))
		o.mm.set_instance_custom_data(o.slot, _custom(o))
	if o.pie >= 0:
		_pies.multimesh.set_instance_transform(o.pie, _xf(o))
		_pies.multimesh.set_instance_custom_data(o.pie, _custom(o))
	if o.val >= 0:      # arranca y frena con su dueño; si se cae o corre, la suelta y deja de dibujarse
		var va := o.clip in [11, 12]
		var h: Array = _info[o.v].valija[1 if o.clip == 12 else 0]
		_val.multimesh.set_instance_transform(o.val, _xf(o) if va else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), o.a - Vector3.UP * 20.0))
		_val.multimesh.set_instance_custom_data(o.val, _custom(o))
		_val.multimesh.set_instance_color(o.val, Color(h[0], h[1], h[2], fposmod(o.seed * 7.0, 1.0)))


func tick(dt: float, now: float, p: Vector3, rain: float) -> void:
	clock = now
	if graph == null:
		return
	_llueve = rain
	if (rain > 0.2) != _rain:
		_rain = rain > 0.2
	_sigue_dobles()
	var want := wanted(rain)
	if folk.size() < want:
		var o := _born()
		_place(o, p, true)
		folk.append(o)
	elif folk.size() > want + 6:
		if at(folk[-1]).distance_to(p) > reach() * 0.6:
			_drop(folk.pop_back())
		else:      # se van yendo los que nadie mira: lejos, o detras de la camara
			var cam_ := get_viewport().get_camera_3d()
			for q in 6:
				var j := _rng.randi() % folk.size()
				var d := at(folk[j]).distance_to(p)
				if d > reach() * 0.6 or d > 14.0 and cam_ and not cam_.is_position_in_frustum(at(folk[j]) + Vector3.UP) or cam_ == null and d > 14.0:
					_drop(folk[j])
					folk.remove_at(j)
					break
	for o in folk:
		if clock >= o.t1:
			_step(o, p)
	# Los que quedaron lejos vuelven por otro lado, de a pocos por cuadro
	for q in mini(8, folk.size()):
		_k = (_k + 1) % folk.size()
		var o := folk[_k]
		if o.i >= 0 and at(o).distance_to(p) > reach() + 8.0:
			_place(o, p, true)
	_t -= dt
	var cam := get_viewport().get_camera_3d()
	var f := -cam.global_basis.z if cam else Vector3.FORWARD
	if _t <= 0.0 or f.dot(_dir) < 0.94:
		_t = LAP
		_dir = f
		_rebuild(cam.global_position if cam else p, f)
	for m in _mats:
		m.set_shader_parameter("clock", clock)
		if _push != _was:
			m.set_shader_parameter("push", _push)
	_umat.set_shader_parameter("clock", clock)
	if _vmat:
		_vmat.set_shader_parameter("clock", clock)
		_vmat.set_shader_parameter("push", _push)
	_pies.material_override.set_shader_parameter("clock", clock)
	if _push != _was:
		_pies.material_override.set_shader_parameter("push", _push)
		_umat.set_shader_parameter("push", _push)
		_was = _push.duplicate()


## Donde se esta actuando una escena: la gente que pasaria por el medio no se dibuja.
static var corte := Vector3.INF
func _estorba(o: One) -> bool:
	if not corte.is_finite():
		return false
	var c := Geometry3D.get_closest_point_to_segment(corte, o.a, o.b) if o.walking else o.a
	return c.distance_squared_to(corte) < 100.0


func _rebuild(eye: Vector3, f: Vector3) -> void:
	var lists: Array = []
	for i in _info.size() * 2:
		lists.append([])
	var wet: Array = []
	var pies: Array = []
	var valijas: Array = []
	var split: float = [14.0, 20.0, 27.0, 38.0][GraphicsSettings.level]
	var r := reach()
	for o in folk:
		o.slot = -1
		o.pie = -1
		o.val = -1
		var v := at(o) - eye
		var d := v.length()
		if d > r + 3.0 or d > 7.0 and v.dot(f) < d * 0.2 or o.i < 0 or _estorba(o):
			continue
		lists[o.v * 2 + (0 if d < split else 1)].append(o)
		if d < 52.0: pies.append(o)
		if _rain and o.clip in [4, 6]:
			wet.append(o)
		if o.clip in [11, 12]:
			o.val = valijas.size()
			valijas.append(o)
	for i in _info.size():
		_fill(_near[i], lists[i * 2], true)
		_fill(_far[i], lists[i * 2 + 1], true)
	_fill(_umb, wet, false)
	if _val: _fill(_val, valijas, false)
	for i in pies.size(): (pies[i] as One).pie = i
	_fill(_pies, pies, false)


func _fill(n: MultiMeshInstance3D, l: Array, own: bool) -> void:
	n.visible = not l.is_empty()
	if l.is_empty():
		return
	var mm := n.multimesh
	if mm.instance_count < l.size():
		mm.instance_count = l.size() + 12
	mm.visible_instance_count = l.size()
	var buf := PackedFloat32Array()
	buf.resize(mm.instance_count * 20)
	var box := AABB(l[0].a, Vector3.ZERO)
	for i in l.size():
		var o: One = l[i]
		var t := _xf(o)
		var k := i * 20
		buf[k] = t.basis.x.x; buf[k + 1] = t.basis.y.x; buf[k + 2] = t.basis.z.x; buf[k + 3] = t.origin.x
		buf[k + 4] = t.basis.x.y; buf[k + 5] = t.basis.y.y; buf[k + 6] = t.basis.z.y; buf[k + 7] = t.origin.y
		buf[k + 8] = t.basis.x.z; buf[k + 9] = t.basis.y.z; buf[k + 10] = t.basis.z.z; buf[k + 11] = t.origin.z
		if own:
			buf[k + 12] = o.tint.r; buf[k + 13] = o.tint.g; buf[k + 14] = o.tint.b; buf[k + 15] = o.tint.a
			o.mm = mm
			o.slot = i
		else:                                       # el paraguas necesita saber donde va la mano
			var h: Array = _info[o.v].hand if n != _val else _info[o.v].valija[1 if o.clip == 12 else 0]
			buf[k + 12] = h[0]; buf[k + 13] = h[1]; buf[k + 14] = h[2]; buf[k + 15] = fposmod(o.seed * 7.0, 1.0)
		buf[k + 16] = o.t0
		buf[k + 17] = o.speed if o.walking else o.slide if o.down == 1 and n == _pies else 0.0
		buf[k + 18] = o.turn
		buf[k + 19] = o.clip + o.seed
		box = box.expand(o.a)
		box = box.expand(o.b)
	mm.buffer = buf
	mm.custom_aabb = box.grow(3.0)


## Jugador, acompañante y auto: la multitud se corre a su alrededor. `car` es null si va a pie.
func part(me: Vector3, other: Vector3, car: Node3D, size := Vector3.ZERO) -> void:
	_push[0] = Vector4(me.x, me.z, 0.75 if car == null else -1.0, me.y)
	_push[1] = Vector4(other.x, other.z, 0.7, other.y) if other.is_finite() else Vector4(0, 0, -1, 0)
	if car:
		var z := car.global_basis.z * size.z * 0.27
		for i in 2:
			var q := car.global_position + z * (1.0 if i == 0 else -1.0)
			var ve: float = (car as Vehicle).linear_velocity.length() if car is Vehicle else 0.0      # despacio le abren paso; rapido, no llegan
			_push[2 + i] = Vector4(q.x, q.z, (size.x * 0.5 + size.z * 0.27 + 0.35) * (1.0 - smoothstep(4.0, 6.5, ve)) - 0.01, q.y)
	else:
		_push[2].z = -1.0
		_push[3].z = -1.0


## Cuantos hay a la vista de un punto: lo usan las pruebas y el sonido de la calle.
func count_near(p: Vector3, r: float) -> int:
	var n := 0
	for o in folk:
		if o.i >= 0 and at(o).distance_to(p) < r:
			n += 1
	return n


## Paraguas de plastico transparente, con el mango en el origen (la mano).
static func _umbrella() -> ArrayMesh:
	var b := MeshBuffer.new()
	SignalKit._tube(b, Vector3(0, -0.12, 0), Vector3(0, 0.98, 0), 0.012, 0.008, 0, 5)
	var top := b.vert(Vector3(0, 1.0, 0), Vector3.UP, Vector2(0.5, 0), Color(1, 0, 0))
	for ring in 2:
		for i in 9:
			var a := i * TAU / 8.0
			var r: float = [0.32, 0.56][ring]
			b.vert(Vector3(cos(a) * r, [0.93, 0.72][ring], sin(a) * r), Vector3(cos(a) * 0.5, 0.8, sin(a) * 0.5).normalized(), Vector2(i, ring + 1), Color(1, 0, 0))
	for i in 8:
		b.idx.append_array([top, top + 1 + i, top + 2 + i])
		b.quad(top + 1 + i, top + 2 + i, top + 11 + i, top + 10 + i)
	for i in b.v.size():
		b.c[i] = Color.WHITE
		b.uv2[i] = Vector2(0.0 if i < top else 1.0, 0)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	return m

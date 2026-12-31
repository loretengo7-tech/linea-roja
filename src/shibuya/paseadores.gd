class_name Paseadores
extends Node3D
## La gente de los barrios que no camina porque si: quien pasea al perro con la correa por la vereda o la orilla y, si hay playa, quien se sienta bajo
## la sombrilla, mira el mar, saca fotos, y los chicos que cavan en la arena con un adulto al lado. Cuerpos enteros: pocos y cerca de la camara.

const CERCA := 62.0
const LEJOS := 88.0
const RAZAS := ["Beagle", "Pastor alemán", "Beagle negro", "Miniatura dorado"]
## En la playa: [x, metros de la costa (en el banco de una sombrilla: a que lado), rumbo (0 mira al mar), animacion, edad (-1 adulto), que tan cerca del agua (1 = se cuenta desde la orilla, 2 = sentado en la sombrilla de ese x)]
const PLAYEROS := [[-212.0, 0.4, 0.0, "sit", -1, 2], [-212.0, -0.4, 0.0, "sit", -1, 2], [-96.0, 0.35, 0.0, "sit", -1, 2], [18.0, -0.3, 0.0, "sit", -1, 2], [128.0, 0.4, 0.0, "sit", -1, 2], [246.0, 0.0, 0.0, "sit", -1, 2],
	[-70.0, -6.0, 0.5, "floor", 0.55, 1], [-68.4, -6.4, -0.6, "cheer", 0.75, 1], [-69.0, -9.0, 0.0, "idle", -1, 1], [150.0, -6.0, 0.4, "floor", 0.65, 1], [151.8, -8.2, -0.4, "idle", -1, 1],
	[-120.0, -3.0, 0.0, "camera", -1, 1], [40.0, -5.0, 0.0, "wave", -1, 1], [90.0, 13.0, 0.3, "phone_text", -1, 0], [-180.0, -4.0, 0.0, "idle", -1, 1], [-178.8, -4.2, 0.1, "idle", -1, 1],
	[205.0, 12.0, -0.2, "yoga", -1, 0], [-250.0, 14.0, 0.0, "yoga", -1, 0], [300.0, -5.0, 0.2, "camera", -1, 1], [-300.0, -4.0, -0.2, "idle", -1, 1]]

var ward: Ward
var graph: ShibGraph
var _sit: Dictionary = {}              ## indice de PLAYEROS -> Human
var _duo: Array = []                   ## [persona, perro, punto, anterior, siguiente, correa, pausa]
var _t := 0.0
var _r := RandomNumberGenerator.new()


func setup(w: Ward, g: ShibGraph) -> void:
	name = "Paseadores"
	ward = w
	graph = g
	_r.seed = hash([w.id, "paseo"])
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func tifon() -> float: return (get_parent() as ShibZone).folk.tifon if get_parent() is ShibZone and get_parent().folk else 0.0


static func _tope() -> int: return [0, 1, 2, 3][GraphicsSettings.level]


## Cuantos perros andan a esta hora: a la mañana y a la tardecita, nunca con lluvia.
static func perros(h: float, lluvia: float, tifon := 0.0) -> int:
	if lluvia > 0.12 or tifon > 0.2: return 0
	return _tope() if h > 6.0 and h < 9.5 or h > 16.0 and h < 21.0 else mini(_tope(), 1) if h > 9.4 and h < 22.5 else 0


static func hay_playeros(h: float, lluvia: float, tifon := 0.0) -> bool: return h > 7.5 and h < 18.6 and lluvia < 0.12 and tifon < 0.2


func tick(dt: float, p: Vector3, lluvia: float) -> void:
	var h := Life.hour() if Life.active else 15.0
	_t -= dt
	if _t <= 0.0:
		_t = 0.35      # de a uno por vez: armar un cuerpo lleva unos milisegundos
		_perros(p, perros(h, lluvia, tifon()))
		if Playa.hay(ward.id): _playeros(p, hay_playeros(h, lluvia, tifon()))
	for d: Array in _duo: _anda(d, dt, p)
	for i: int in _sit:
		if PLAYEROS[i][3] == "idle" and float(PLAYEROS[i][4]) < 0.0: _sit[i].play(Ocio.rato(_sit[i], "idle", Time.get_ticks_msec() * 0.001), 1.0, 0.35)


## Todos de una vez, aunque se los vea aparecer: al llegar a un lugar, con la pantalla tapada.
func llena(p: Vector3, lluvia: float) -> void:
	_ya = true
	for i in 12:
		_t = 0.0
		tick(0.0, p, lluvia)
	_ya = false


var _ya := false
# ---------------------------------------------------------------- la playa

func _lugar(e: Array) -> Transform3D:
	var x: float = e[0]
	var d: float = e[1]
	if e[5] == 2:      # del lado del banco que da al mar
		var l := signf(cos(x))
		return Transform3D(Basis.IDENTITY, ward.origin) * Playa.sombrilla(ward, x) * Transform3D(Basis(Vector3.UP, PI if l > 0.0 else 0.0), Vector3(d, 0.045, 0.75 + 0.50 * l))
	if e[5] == 1: d += Playa.ancho(x)
	var z := d - Playa.mar_adentro(ward, x, 0.0)
	return Transform3D(Basis(Vector3.UP, PI + float(e[2])), ward.origin + Vector3(x, Playa.arena(ward, x, z), z))


func _playeros(p: Vector3, si: bool) -> void:
	var tope: int = [0, 4, 7, 11][GraphicsSettings.level]
	for i: int in _sit.keys():
		var h: Human = _sit[i]
		var l := h.global_position.distance_to(p)
		if l > LEJOS or not si and (l > 30.0 or not _se_ve(h.global_position)):
			h.queue_free()
			_sit.erase(i)
		else: h.visible = h.global_position.distance_to(ShibFolk.corte) > 7.0
	if not si or _sit.size() >= tope: return
	for i in PLAYEROS.size():
		if _sit.has(i): continue
		var t := _lugar(PLAYEROS[i])
		var l := t.origin.distance_to(p)
		if l > CERCA or l < 25.0 and _se_ve(t.origin): continue
		_sit[i] = _pone(i, t)
		return


func _pone(i: int, t: Transform3D) -> Human:
	var e: Array = PLAYEROS[i]
	var r := RandomNumberGenerator.new()
	r.seed = hash([ward.id, i, Life.day() if Life.active else 0])
	var l := Look.random_look(r)
	if float(e[4]) >= 0.0:
		var k: float = e[4]
		var pelo: int = l.hair
		l = Look.default_look("m")
		l.merge({"kid": k, "height": lerpf(0.53, 0.80, k), "build": 0.4, "kid_sex": ["m", "f"][i % 2], "hair": pelo}, true)
	var h := Human.create(l, true)
	add_child(h)
	h.global_transform = t
	if GraphicsSettings.level > 1: Pies.en(h)
	h.play(e[3] if h.knows(e[3]) else "idle", r.randf_range(0.85, 1.1))
	return h


func _se_ve(q: Vector3) -> bool:
	var c := get_viewport().get_camera_3d()
	return not _ya and c != null and c.is_position_in_frustum(q + Vector3.UP)


# ---------------------------------------------------------------- los perros

func _perros(p: Vector3, quiere: int) -> void:
	for d: Array in _duo.duplicate():
		var l := (d[0] as Node3D).global_position.distance_to(p)
		if l > LEJOS or _duo.size() > quiere and (l > 40.0 or not _se_ve(d[0].global_position)):
			for k: int in [0, 1, 5]: d[k].queue_free()
			_duo.erase(d)
	if _duo.size() >= quiere: return
	for v in 30:
		var i := _r.randi() % graph.ped.size()
		var q := graph.spot(i)
		var l := q.distance_to(p)
		if l < 22.0 or l > CERCA or l < 45.0 and _se_ve(q) or graph.ways[i].is_empty(): continue
		var h := Human.create(Look.random_look(_r), true)
		var m := PetModel.create("dog", RAZAS[_r.randi() % RAZAS.size()])
		var c := MeshInstance3D.new()
		c.mesh = _correa()
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for n: Node3D in [h, m, c]: add_child(n)
		h.global_position = q
		m.global_position = q + Vector3(0.5, 0, 0.5)
		h.play("walk")
		if GraphicsSettings.level > 1: Pies.en(h)
		var d := [h, m, i, -1, i, c, 0.0]
		_sigue(d)
		_duo.append(d)
		return


static func _correa() -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.007
	m.bottom_radius = 0.007
	m.height = 1.0
	m.radial_segments = 4
	m.rings = 1
	var t := StandardMaterial3D.new()
	t.albedo_color = Color("7a1f1f")
	t.roughness = 0.8
	m.material = t
	return m


## El proximo punto, sin cruzar la calle si hay otra salida.
func _sigue(d: Array) -> void:
	var n: Array = [d[2], -1]
	for k in 6:
		n = graph.wander(d[2], d[3], _r, -0.1)
		if n[1] < 0: break
	if n[1] >= 0: n = [d[3], -1] if d[3] >= 0 else [d[2], -1]      # vuelve sobre sus pasos
	d[3] = d[2]
	d[4] = n[0]


func _anda(d: Array, dt: float, p: Vector3) -> void:
	var h: Human = d[0]
	var m: PetModel = d[1]
	if dt <= 0.0 or not is_instance_valid(h): return
	var va := graph.spot(d[4])
	var q := h.global_position
	var f := Vector3(va.x - q.x, 0, va.z - q.z)
	var paso := 1.05
	d[6] = maxf(0.0, d[6] - dt)
	if d[6] > 0.0 or q.distance_to(p) < 1.1: paso = 0.0      # el perro huele algo, o alguien le corta el paso
	if f.length() < 0.35:
		d[2] = d[4]
		_sigue(d)
		if _r.randf() < 0.10: d[6] = _r.randf_range(2.5, 6.0)
	elif paso > 0.0:
		f = f.normalized()
		q += f * paso * dt
		q.y = lerpf(q.y, piso(q, graph._walk[d[2]] == 49), minf(dt * 8.0, 1.0))
		h.global_position = q
		h.rotation.y = lerp_angle(h.rotation.y, atan2(-f.x, -f.z), minf(dt * 4.0, 1.0))
	var quiere := "walk" if paso > 0.0 else "idle"
	if h.get_meta("va", "walk") != quiere:
		h.set_meta("va", quiere)
		h.play(quiere)
	# el perro va un metro adelante y al costado; con la correa tirante no se aleja
	var g := h.global_transform * Vector3(0.45, 0, -1.05)
	var pq := m.global_position
	var a := g - pq
	a.y = 0.0
	var v := minf(a.length() * 2.2, 2.4)
	if v > 0.12:
		pq += a.normalized() * v * dt
		m.rotation.y = lerp_angle(m.rotation.y, atan2(-a.x, -a.z), minf(dt * 6.0, 1.0))
	pq.y = lerpf(pq.y, piso(pq, graph._walk[d[2]] == 49), minf(dt * 8.0, 1.0))
	m.global_position = pq
	m.speed = v
	m.state = "walk" if v > 0.12 else "idle"
	var mano := h.global_transform * Vector3(0.30, 0.86, -0.12)
	var collar := pq + m.global_basis * Vector3(0, m.height * 0.82, -m.height * 0.55)
	var c: MeshInstance3D = d[5]
	var u := collar - mano
	c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, u.normalized())).scaled_local(Vector3(1, u.length(), 1)), (mano + collar) * 0.5)


func piso(q: Vector3, vereda: bool) -> float: return ward.height(q.x, q.z) + (0.14 if vereda and not Playa.pisa(ward, q.x, q.z) else 0.0)

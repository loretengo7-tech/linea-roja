class_name TerminalMov
extends Node3D
## Lo que se mueve adentro de la terminal: las dos escaleras mecanicas (llevan de verdad a quien se para encima), la cinta de valijas y un par de
## pasajeros que suben a la terraza y vuelven. Todo en el marco del aeropuerto: `u` a la derecha y `v` hacia adentro (x = u, z = -v).
## Se apaga lejos o desde afuera.

const ALTO := 4.02                     ## del piso del hall (0.15) al del balcon (4.17)
const PISO := 0.15
const V0 := 58.2                       ## arranque y llegada de las escaleras
const V1 := 66.8
const LLANO := 0.85                    ## tramo sin pendiente de cada punta
const SUBE_U := 69.3
const BAJA_U := 71.7
const ANCHO := 1.05
const VEL := 0.5                       ## m/s, como las de verdad
const PASO := 0.40
const CINTA := Vector2(60.0, 62.0)     ## centro de la cinta de valijas
const VALIJAS := 14

var _escalones: MultiMeshInstance3D
var _valijas: MultiMeshInstance3D
var _t := 0.0
var _gente: Array = []                 ## [Human, metros recorridos]


## Altura del escalon a `s` metros (en planta) del arranque.
static func alto(s: float) -> float:
	var l := V1 - V0 - LLANO * 2.0
	return PISO + ALTO * clampf((s - LLANO) / l, 0.0, 1.0)


func armar(escalon: Mesh, valija: Mesh, m: Transform3D) -> void:
	transform = m
	_escalones = _multi(escalon, 2 * int((V1 - V0) / PASO), false)
	_valijas = _multi(valija, VALIJAS, true)
	for i in VALIJAS:
		_valijas.multimesh.set_instance_color(i, Color(["2f5fae", "c8242c", "e0a020", "3c6a4a", "4a4550", "d87a9a", "8a9ab0"][i % 7]))
	# el piso que empuja: una rampa por escalera, con la velocidad del escalon
	var l := V1 - V0 - LLANO * 2.0
	var dir := Vector3(0, ALTO, -l).normalized()
	for k in 2:
		var u := SUBE_U if k == 0 else BAJA_U
		_cinta_solida(Transform3D(Basis.looking_at(dir), Vector3(u, PISO + ALTO * 0.5 - 0.12, -(V0 + V1) * 0.5)), Vector3(ANCHO, 0.24, Vector2(l, ALTO).length()), dir * VEL * (1.0 if k == 0 else -1.0))
		for e: Array in [[(V0 + V0 + LLANO) * 0.5, PISO], [(V1 + V1 - LLANO) * 0.5, PISO + ALTO]]:      # las puntas llanas tambien caminan
			_cinta_solida(Transform3D(Basis.IDENTITY, Vector3(u, float(e[1]) - 0.1 + 0.01, -float(e[0]))), Vector3(ANCHO, 0.2, LLANO + 0.1), Vector3(0, 0, -VEL if k == 0 else VEL))
	_mueve()


func _multi(malla: Mesh, n: int, color: bool) -> MultiMeshInstance3D:
	var i := MultiMeshInstance3D.new()
	i.multimesh = MultiMesh.new()
	i.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	i.multimesh.use_colors = color
	i.multimesh.mesh = malla
	i.multimesh.instance_count = n
	i.visibility_range_end = 90.0
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


func _cinta_solida(t: Transform3D, s: Vector3, v: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = s
	b.add_child(c)
	b.transform = t
	add_child(b)
	b.constant_linear_velocity = global_basis * v if is_inside_tree() else v


func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	var cerca := c != null and c.global_position.distance_squared_to(to_global(Vector3(65, 2, -63))) < 70.0 * 70.0
	if not cerca:
		if not _gente.is_empty():
			for e: Array in _gente: e[0].queue_free()
			_gente.clear()
		return
	_t = fposmod(_t + dt, 7200.0)
	_mueve()
	_pasea(dt)


func _mueve() -> void:
	var n := _escalones.multimesh.instance_count / 2
	var largo := n * PASO
	for i in n * 2:
		var baja := i >= n
		var s := fposmod((i % n) * PASO + _t * VEL * (-1.0 if baja else 1.0), largo)
		_escalones.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(BAJA_U if baja else SUBE_U, alto(s), -(V0 + s))))
	for i in VALIJAS:
		_valijas.multimesh.set_instance_transform(i, en_cinta(_t * 0.35 + i * vuelta() / VALIJAS, i))


## La cinta es un ovalo: dos tramos rectos y dos medias vueltas.
const RECTO := 6.2
const RADIO := 1.65
static func vuelta() -> float: return RECTO * 2.0 + TAU * RADIO
static func en_cinta(s: float, i := 0) -> Transform3D:
	var q := fposmod(s, vuelta())
	var p := Vector2.ZERO
	var a := 0.0
	if q < RECTO:
		p = Vector2(-RECTO * 0.5 + q, -RADIO)
	elif q < RECTO + PI * RADIO:
		a = (q - RECTO) / RADIO
		p = Vector2(RECTO * 0.5 + sin(a) * RADIO, -cos(a) * RADIO)
	elif q < RECTO * 2.0 + PI * RADIO:
		a = PI
		p = Vector2(RECTO * 0.5 - (q - RECTO - PI * RADIO), RADIO)
	else:
		a = PI + (q - RECTO * 2.0 - PI * RADIO) / RADIO
		p = Vector2(-RECTO * 0.5 + sin(a) * RADIO, -cos(a) * RADIO)
	var k := 0.85 + 0.3 * fposmod(i * 0.618, 1.0)
	return Transform3D(Basis(Vector3.UP, a + sin(i * 7.0) * 0.35).scaled(Vector3(1, k, 1)), Vector3(CINTA.x + p.x, 0.78, -CINTA.y - p.y))


## Suben por una, miran un rato desde el balcon, bajan por la otra y dan la vuelta por el hall.
static var _ruta := PackedVector3Array([Vector3(SUBE_U, PISO, -V0), Vector3(SUBE_U, PISO, -V0 - LLANO), Vector3(SUBE_U, PISO + ALTO, -V1 + LLANO), Vector3(SUBE_U, PISO + ALTO, -V1),
	Vector3(68.6, PISO + ALTO, -71.0), Vector3(68.2, PISO + ALTO, -77.0), Vector3(70.0, PISO + ALTO, -77.6), Vector3(BAJA_U, PISO + ALTO, -70.0),
	Vector3(BAJA_U, PISO + ALTO, -V1), Vector3(BAJA_U, PISO + ALTO, -V1 + LLANO), Vector3(BAJA_U, PISO, -V0 - LLANO), Vector3(BAJA_U, PISO, -V0), Vector3(71.4, PISO, -54.6), Vector3(69.0, PISO, -54.4)])
const MIRA := 5                        ## punto de la ruta donde se para a mirar los aviones

func _pasea(dt: float) -> void:
	var quiere := clampi(GraphicsSettings.level, 1, 3)
	if _gente.size() < quiere and Engine.get_process_frames() % 20 == 0:
		var r := RandomNumberGenerator.new()
		r.seed = hash(["terminal", _gente.size(), int(global_position.x)])
		var h := Human.create(Look.random_look(r), true)
		add_child(h)
		_gente.append([h, float(_gente.size()) * 5.0 + 0.4, 0.0, ""])
	for e: Array in _gente:
		var k := int(e[1])
		var a := _ruta[k]
		var b := _ruta[(k + 1) % _ruta.size()]
		var escalera := k in [0, 1, 2, 8, 9, 10]
		var quiero := "idle" if escalera or e[2] > 0.0 else "walk"
		var h: Human = e[0]
		if e[3] != quiero:
			e[3] = quiero
			h.play(quiero)
		if e[2] > 0.0:
			e[2] -= dt
			h.rotation.y = lerp_angle(h.rotation.y, PI, 1.0 - exp(-dt * 4.0))
			continue
		var paso := dt * (VEL / absf((b - a).normalized().z) if escalera else 1.15) / a.distance_to(b)
		if escalera and _estorba(e, paso * a.distance_to(b)):
			continue
		e[1] = fposmod(e[1] + paso, _ruta.size())
		if int(e[1]) != k and int(e[1]) == MIRA:
			e[2] = 9.0
		h.position = a.lerp(b, clampf(e[1] - k if e[1] >= k else 1.0, 0.0, 1.0))
		var d := b - a
		h.rotation.y = lerp_angle(h.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 7.0))


## Nadie se sube encima de otro que todavia no arranco.
func _estorba(e: Array, _m: float) -> bool:
	for o: Array in _gente:
		if o != e and (o[0] as Node3D).position.distance_squared_to((e[0] as Node3D).position) < 0.5 and fposmod(float(o[1]) - float(e[1]), _ruta.size()) < 2.0 and o[1] != e[1]:
			return int(e[1]) in [0, 8]
	return false

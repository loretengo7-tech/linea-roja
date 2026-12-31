class_name RaceCamera
extends Camera3D
## Camaras de carrera. Suavizado por amortiguacion critica y sin balanceo de horizonte: marea menos.

enum Mode { CHASE, CHASE_FAR, HOOD, BUMPER, COCKPIT }
const NAMES := ["Persecución", "Persecución lejana", "Capó", "Paragolpes", "Interior"]

var vehicle: Vehicle
var mode := Mode.CHASE
var orbit := 0.0             ## giro extra (presentacion y mirar atras)
var look_back := false
var _view := 0.0             ## mirar alrededor con el mouse o la palanca derecha
var _view_up := 0.0
var _view_t := 0.0
var _pos := Vector3.ZERO
var _yaw := 0.0
var _fov := 62.0
var _height := 0.0
var _shake := 0.0
var _init_done := false
var _accel := 0.0
var _t := 0.0
var cabeza := CabezaConductor.new()
var _mira := 0.0             ## hacia donde lleva la vista la curva
var _dedo := -1              ## el que desliza para mirar


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.08
	far = 2600.0
	process_priority = 10


func attach(v: Vehicle) -> void:
	vehicle = v
	_init_done = false
	if v.has_meta("race_cam"):
		set_mode(clampi(int(SaveSystem.setting("camera")), 0, 4))
		return
	v.set_meta("race_cam", true)
	v.impact.connect(func(s: float, _p: Vector3, _n: Vector3) -> void: _shake = minf(_shake + s * 0.05, 0.6))
	v.respawned.connect(func() -> void: _init_done = false)
	set_mode(clampi(int(SaveSystem.setting("camera")), 0, 4))


func set_mode(m: int) -> void:
	mode = m as Mode
	_view = 0.0
	_view_up = 0.0
	cabeza.suelta()
	vehicle.visual.tiembla = 0.0
	if mode == Mode.COCKPIT and not vehicle.config.has_interior:
		mode = Mode.HOOD
	_init_done = false
	vehicle.visual.set_interior_view(mode == Mode.COCKPIT)
	vehicle.visual.visible = mode != Mode.BUMPER


## Mirar alrededor del auto; a los dos segundos de soltar vuelve atras solo.
func turn_view(d: Vector2) -> void:
	_view = wrapf(_view - d.x * 0.0036, -PI, PI)
	if mode == Mode.COCKPIT:      # sentado: de hombro a hombro, y del techo a la palanca de cambios
		_view = clampf(_view, -1.9, 1.9)
		# de costado el hombro no deja bajar tanto la cabeza
		_view_up = clampf(_view_up - d.y * 0.0030, lerpf(-0.80, -0.16, smoothstep(0.8, 1.5, absf(_view))), 0.60)
	else: _view_up = clampf(_view_up + d.y * 0.0024, -0.12, 0.75)
	_view_t = 2.0


## En el telefono: deslizar en cualquier parte sin botones mueve la vista.
func _unhandled_input(e: InputEvent) -> void:
	if not current or Pc.on: return
	if e is InputEventScreenTouch:
		if e.pressed: _dedo = e.index
		elif not e.pressed and e.index == _dedo: _dedo = -1
	elif e is InputEventScreenDrag and e.index == _dedo:
		turn_view(e.relative)


func next() -> void:
	set_mode((mode + 1) % 5)
	SaveSystem.set_setting("camera", int(mode))


func _process(dt: float) -> void:
	if vehicle == null or not is_instance_valid(vehicle):
		return
	_t += dt
	_view_t = 2.0 if _dedo >= 0 else _view_t - dt
	if _view_t < 0.0 and absf(vehicle.speed) > 4.0:
		_view = lerp_angle(_view, 0.0, 1.0 - exp(-dt * 3.0))
		_view_up = lerpf(_view_up, 0.0, 1.0 - exp(-dt * 3.0))
	var xf := vehicle.get_global_transform_interpolated()
	var v := vehicle.linear_velocity
	var sp := absf(vehicle.speed)
	var k := clampf(sp / 75.0, 0.0, 1.0)
	_accel = lerpf(_accel, clampf(vehicle.drive_train.load_factor * 0.5 - vehicle.brake * 0.9, -1.0, 1.0) * smoothstep(1.0, 8.0, sp), 1.0 - exp(-dt * 3.0))
	_shake = move_toward(_shake, 0.0, dt * 1.6)
	var nit := 1.0 if vehicle.nitro_active else 0.0
	var base := 60.0
	if mode <= Mode.CHASE_FAR:
		_chase(dt, xf, v, sp, k)
	else:
		_mounted(dt, xf, k)
		base = 66.0 if mode != Mode.COCKPIT else 76.0 if vehicle.config.two_wheels else 62.0
	_fov = lerpf(_fov, base + 14.0 * k * k + 9.0 * nit, 1.0 - exp(-dt * 3.2))
	fov = _fov
	# Vibracion fina a alta velocidad y golpes
	var amp := _shake * 0.05 + k * k * 0.0035 + nit * 0.004
	if vehicle.wheels[2].surface not in ["asphalt"] and vehicle.wheels[2].grounded:
		amp += 0.010 * clampf(sp / 25.0, 0.0, 1.0)
	if mode == Mode.COCKPIT: amp = _shake * 0.03      # adentro ya sacude la cabeza
	h_offset = sin(_t * 47.0) * amp + sin(_t * 31.7) * amp * 0.6
	v_offset = cos(_t * 53.0) * amp + sin(_t * 29.3) * amp * 0.6


func _chase(dt: float, xf: Transform3D, v: Vector3, sp: float, k: float) -> void:
	var far_mode := mode == Mode.CHASE_FAR
	var fwd := -xf.basis.z
	var dir := fwd
	if sp > 5.0 and vehicle.speed > 0.0:   # Mezcla rumbo y velocidad: en derrape se ve hacia donde va el auto
		dir = fwd.lerp(v.normalized(), 0.42 * smoothstep(5.0, 14.0, sp))
	var yaw := atan2(-dir.x, -dir.z)
	if not _init_done:
		_yaw = yaw
		_height = xf.origin.y
	_yaw = lerp_angle(_yaw, yaw, 1.0 - exp(-dt * (7.5 + 3.5 * k)))
	_height = lerpf(_height, xf.origin.y, 1.0 - exp(-dt * 13.0))
	_init_done = true
	var half := vehicle.config.size.z * 0.5
	var dist := half + (3.6 if far_mode else 2.35) + k * 0.55 + _accel * 0.32
	var h := (1.95 if far_mode else 1.42) + (0.18 if vehicle.config.size.y > 1.2 else 0.0)
	var pitch := asin(clampf(fwd.y, -0.6, 0.6))
	var turn := _yaw + orbit + _view + (PI if look_back else 0.0)
	var back := Vector3(sin(turn), 0, cos(turn))
	var t := Vector3(xf.origin.x, _height, xf.origin.z)
	_pos = t + back * dist + Vector3.UP * (h - sin(pitch) * dist * (1.0 if not look_back else -1.0))
	var look := t + Vector3.UP * (h * 0.60) - back * (4.0 + 4.0 * k) + Vector3.UP * sin(pitch) * 4.0
	if _view_up != 0.0 or _view != 0.0:
		_pos += (Vector3.UP * dist * sin(_view_up)) - back * dist * (1.0 - cos(_view_up))
		look = look.lerp(t + Vector3.UP * h * 0.6, minf(1.0, absf(_view_up) + absf(_view) * 0.5))
	_pos = _libre(t + Vector3.UP * h * 0.75, _pos, dt)
	global_position = _pos
	look_at(look, Vector3.UP)


## La camara no se mete en paredes ni adentro del terreno: se acerca al auto de golpe y vuelve de a poco.
var _corto := 1.0
func _libre(desde: Vector3, hasta: Vector3, dt: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(desde, hasta + (hasta - desde).normalized() * 0.35, 1, [vehicle.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var k := 1.0
	if not hit.is_empty() and not (hit.collider is Vehicle):
		k = clampf((desde.distance_to(hit.position) - 0.35) / maxf(desde.distance_to(hasta), 0.1), 0.25, 1.0)
	_corto = k if k < _corto else move_toward(_corto, k, dt * 0.8)
	return desde.lerp(hasta, _corto)


var _firme := Basis.IDENTITY
func _mounted(dt: float, xf: Transform3D, _k: float) -> void:
	var c := vehicle.config
	var p: Vector3 = [c.hood_camera, c.bumper_camera, vehicle.visual.ojo()][mode - 2]
	var b := xf.basis.orthonormalized()
	# El horizonte acompana solo una parte del balanceo de la carroceria
	var f := -b.z
	var up := b.y.lerp(Vector3.UP, 0.35).normalized()
	var head := 0.0
	if mode == Mode.COCKPIT:
		var suave: bool = SaveSystem.setting("mov_cabeza")
		if suave:
			var w := vehicle.wheels[0] if vehicle.wheels[0].grounded else vehicle.wheels[1]
			cabeza.anda(dt, b, vehicle.linear_velocity, w.surface, w.grounded)
		else: cabeza.suelta()
		vehicle.visual.tiembla = cabeza.tiembla
		_mira = lerpf(_mira, -vehicle.steer_angle * 0.55, 1.0 - exp(-dt * 5.0))      # la vista entra a la curva, sin saltar con cada toque
		var atras := PI if look_back else 0.0
		var lad := cabeza.ladeo()
		var ojo := Basis(Vector3.UP, _mira + _view + atras) * Basis(Vector3.RIGHT, _view_up - vehicle.visual.baja_vista() + lad.x)
		# lo rapido (pozos, balanceo) se queda en la carroceria: los ojos siguen la calle
		if not _init_done or _firme.x.dot(b.x) < 0.7 or _firme.z.dot(b.z) < 0.7: _firme = b
		_firme = _firme.slerp(b, 1.0 - exp(-dt * 14.0)).orthonormalized()
		_init_done = true
		global_basis = (_firme * Basis(Vector3.BACK, lad.z + (vehicle.visual.rotation.z * 0.55 if c.two_wheels else 0.0)) * ojo).orthonormalized()
		global_position = xf * (p + cabeza.ojos(ojo))
		return
	head += _view
	var want := Basis.looking_at(f.rotated(up, head) if not look_back else -f, up)
	if not _init_done:
		global_basis = want
	_init_done = true
	global_basis = global_basis.orthonormalized().slerp(want, 1.0 - exp(-dt * 24.0))
	global_position = xf * p

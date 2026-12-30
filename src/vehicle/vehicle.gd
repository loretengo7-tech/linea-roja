class_name Vehicle
extends RigidBody3D
## Auto jugable: suspension por rayos, neumaticos, transmision, aerodinamica, nitro y ayudas de manejo.
## Jugador e IA escriben las mismas entradas (throttle, brake, steer, handbrake, nitro_on).

signal impact(strength: float, point: Vector3, normal: Vector3)
signal respawned

const NITRO_SECONDS := 4.2
const NITRO_BOOST := 0.42
const SURFACE_MU := {"asphalt": 1.0, "curb": 0.92, "grass": 0.52, "sand": 0.46, "dirt": 0.60, "sidewalk": 0.85}
const SURFACE_DRAG := {"asphalt": 0.0, "curb": 0.1, "grass": 1.6, "sand": 2.6, "dirt": 1.0, "sidewalk": 0.2}
const WET_MU := {"asphalt": 0.74, "curb": 0.62, "grass": 0.78, "sand": 0.95, "dirt": 0.75, "sidewalk": 0.75}

var config: VehicleConfig
var track: TrackData
var ground: Object              ## mundo abierto: responde surface_at(Vector3) -> String cuando no hay circuito
var wetness := 0.0

# Entradas
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var handbrake := false
var nitro_on := false
var controls_enabled := true

# Ayudas
var assist_steer := true
var assist_tc := true
var assist_abs := true
var grip_scale := 1.0
var power_scale := 1.0
var brake_scale := 1.0
var nitro_recharge := 1.0

# Estado publico
var drive_train: Drivetrain
var wheels: Array[Wheel] = []
var speed := 0.0            ## m/s con signo
var nitro := 1.0
var nitro_active := false
var steer_angle := 0.0
var track_index := 0
var track_coord := Vector3.ZERO
var slip_angle := 0.0
var draft := 0.0
var is_player := false
var frozen := false:
	set(v):
		frozen = v
		freeze = v
var visual: VehicleVisual
var display_name := ""
var brake_light := false

var _query := PhysicsRayQueryParameters3D.new()
var _reverse_wait := 0.0
var _prev_velocity := Vector3.ZERO
var _aero := 0.0
var _ghost_time := 0.0
var _yaw_inertia := 0.0
var _static_loads: Array[float] = []


static func create(cfg: VehicleConfig, custom: Dictionary = {}) -> Vehicle:
	var v := Vehicle.new()
	v.config = cfg
	v.display_name = cfg.display_name
	v._build(custom)
	return v


func _build(custom: Dictionary) -> void:
	mass = config.mass
	collision_layer = 2
	collision_mask = 1 | 2
	can_sleep = false
	continuous_cd = true
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.25
	contact_monitor = true
	max_contacts_reported = 4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.12
	pm.bounce = 0.12
	physics_material_override = pm
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	var cz := lerpf(config.axle_r, config.axle_f, config.weight_front)
	center_of_mass = Vector3(0, config.cg_height, cz)
	var s := config.size
	var i := Vector3(s.y * s.y + s.z * s.z, s.x * s.x + s.z * s.z, s.x * s.x + s.y * s.y) * mass / 12.0
	inertia = Vector3(i.x * 1.05, i.y * 0.95, i.z * 1.25)
	_yaw_inertia = inertia.y
	# Dos cajas: carroceria baja y cabina
	var y0 := 0.24
	_add_box(Vector3(s.x * 0.93, s.y * 0.5 - y0 * 0.4, s.z * 0.97), Vector3(0, y0 + (s.y * 0.5 - y0 * 0.4) / 2.0, 0))
	_add_box(Vector3(s.x * 0.68, s.y * 0.42, s.z * 0.42), Vector3(0, s.y * 0.76, 0.15))
	drive_train = Drivetrain.new(config)
	_build_wheels()
	# Resistencia aerodinamica calibrada para que la potencia se equilibre en la velocidad maxima.
	var vt := config.top_speed_kmh / 3.6
	_aero = maxf((config.power_kw * 1000.0 * Drivetrain.EFFICIENCY / vt - mass * 9.81 * 0.013) / (vt * vt), 0.2)
	_query.collision_mask = 1
	visual = VehicleVisual.new()
	visual.name = "Visual"
	add_child(visual)
	visual.setup(config, custom)


func _add_box(size: Vector3, at: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position = at
	add_child(c)


func _build_wheels() -> void:
	for k in 4:
		var w := Wheel.new()
		w.front = k < 2
		var sx := -1.0 if k % 2 == 0 else 1.0
		w.radius = config.radius_f if w.front else config.radius_r
		w.local = Vector3(sx * (config.half_track_f if w.front else config.half_track_r), w.radius, config.axle_f if w.front else config.axle_r)
		var share := (config.weight_front if w.front else 1.0 - config.weight_front) * 0.5
		var m := mass * share
		var omega := TAU * config.spring_hz
		w.stiffness = m * omega * omega
		w.damper = 2.0 * config.damping * m * omega
		w.static_defl = 9.81 / (omega * omega)
		w.travel = config.suspension_travel * 0.5
		w.rest_load = m * 9.81
		w.driven = config.drive == VehicleConfig.Drive.AWD or (config.drive == VehicleConfig.Drive.FWD) == w.front
		wheels.append(w)
		_static_loads.append(w.rest_load)


func _ready() -> void:
	_query.exclude = [get_rid()]


func place_on_track(s: float, lateral: float, start_speed: float = 0.0) -> void:
	var xf := track.transform_at(s, lateral, 0.02)
	global_transform = xf
	linear_velocity = -xf.basis.z * start_speed
	angular_velocity = Vector3.ZERO
	_prev_velocity = linear_velocity
	track_index = track.nearest(xf.origin)
	track_coord = track.project(xf.origin, track_index)
	drive_train.gear = 1
	drive_train.shifting = 0.0
	reset_physics_interpolation()


## Devuelve el auto a la pista, sin colisiones con rivales durante un instante.
func recover(start_speed: float = 9.0) -> void:
	if track == null:
		return
	var lat := clampf(track_coord.y, -track.half_width[track_index] * 0.5, track.half_width[track_index] * 0.5)
	place_on_track(track_index * TrackData.STEP, lat, start_speed)
	_ghost_time = 2.0
	collision_mask = 1
	collision_layer = 0
	respawned.emit()


func velocity_at(p: Vector3) -> Vector3:
	return linear_velocity + angular_velocity.cross(p - to_global(center_of_mass))


func _physics_process(dt: float) -> void:
	if frozen or (track == null and ground == null):
		return
	if _ghost_time > 0.0:
		_ghost_time -= dt
		if _ghost_time <= 0.0:
			collision_mask = 1 | 2
			collision_layer = 2
	var xf := global_transform
	var b := xf.basis
	speed = -b.z.dot(linear_velocity)
	if track:
		track_index = track.nearest(xf.origin, track_index)
		track_coord = track.project(xf.origin, track_index)
	else:
		track_coord.x += speed * dt
	var planar := Vector2(linear_velocity.dot(b.x), absf(speed))
	slip_angle = atan2(planar.x, planar.y) if linear_velocity.length_squared() > 9.0 else 0.0
	_detect_impact(dt)

	var thr := throttle if controls_enabled else 0.0
	var brk := brake if controls_enabled else 1.0
	var pedals := _handle_reverse(dt, thr, brk)
	thr = pedals.x
	brk = pedals.y
	brake_light = brk > 0.05 or (handbrake and controls_enabled)
	_update_nitro(dt, thr)
	_update_steering(dt, b)

	var space := get_world_3d().direct_space_state
	var loads := 0.0
	for w in wheels:
		w.cast(space, _query, xf, velocity_at)
	for k in [0, 2]:   # Barras estabilizadoras
		var l := wheels[k]
		var r := wheels[k + 1]
		if l.grounded and r.grounded:
			var t := (l.offset - r.offset) * l.stiffness * config.anti_roll
			l.load = maxf(l.load + t, 0.0)
			r.load = maxf(r.load - t, 0.0)
	for w in wheels:
		loads += w.load

	# Transmision
	var wheel_speed := 0.0
	var driven := 0
	for w in wheels:
		if w.driven:
			wheel_speed += w.v_long + w.spin_extra
			driven += 1
	wheel_speed /= maxf(driven, 1)
	var fx := drive_train.update(dt, thr, wheel_speed, config.radius_r, NITRO_BOOST if nitro_active else 0.0) * power_scale
	var front_share := 0.0
	if config.drive == VehicleConfig.Drive.FWD:
		front_share = 1.0
	elif config.drive == VehicleConfig.Drive.AWD:
		front_share = config.awd_front_share

	# Neumaticos
	var com := to_global(center_of_mass)
	var brake_total := brk * config.brake_decel * brake_scale * mass
	for k in 4:
		var w := wheels[k]
		if not w.grounded or w.load <= 0.0:
			w.slip = 0.0
			w.spin += (w.v_long + w.spin_extra) / w.radius * dt
			continue
		if track:
			w.surface = track.surface(track_index, (w.contact - track.pos[track_index]).dot(track.right[track_index]))
		else:
			w.surface = ground.surface_at(w.contact)
		var mu: float = config.grip * grip_scale * SURFACE_MU[w.surface] * lerpf(1.0, WET_MU[w.surface], wetness)
		mu *= pow(maxf(w.load / w.rest_load, 0.2), -0.09)   # Sensibilidad a la carga
		if is_player and not track and wetness > 0.6 and speed > 21.0 and w.surface == "asphalt" and VehicleFX.hay_charco(w.contact):      # aquaplaning: a mas de 75 km/h la rueda flota
			mu *= 1.0 - 0.5 * smoothstep(21.0, 36.0, speed) * smoothstep(0.6, 1.0, wetness)
		var heading := -b.z
		if w.front:
			heading = heading.rotated(b.y, -steer_angle)
		var share := (front_share if w.front else 1.0 - front_share) * 0.5
		var brake_f := brake_total * (config.brake_bias if w.front else 1.0 - config.brake_bias) * 0.5
		var lat_scale := 1.0
		var use_abs := assist_abs
		if handbrake and controls_enabled and not w.front:
			brake_f += mass * 4.2
			lat_scale = 0.58
			use_abs = false
		if Riada.nivel > 0.01 and not track:      # calle anegada: el agua frena
			brake_f += Riada.hondo(w.contact, w.normal.y) * mass * 0.25 * minf(0.4 + absf(speed) * 0.16, 4.0)
		brake_f += SURFACE_DRAG[w.surface] * mass * 0.25 * clampf(absf(speed) / 12.0, 0.2, 1.6) + w.load * 0.012
		var f := w.tyre_force(dt, heading, velocity_at(w.contact), mu, fx * share, brake_f, lat_scale, assist_tc, use_abs)
		# Aplicada algo por encima del piso: conserva cabeceo y balanceo sin que el auto vuelque.
		var at := w.contact + b.y * config.cg_height * 0.45
		apply_force(f, at - xf.origin)
		apply_force(w.normal * w.load, w.contact - xf.origin)
		w.spin += (w.v_long + w.spin_extra) / w.radius * dt
		if w.surface == "curb" and absf(speed) > 6.0:   # Vibracion del piano
			apply_force(w.normal * w.rest_load * 0.28 * sin(track_coord.x * 5.0 + k), w.contact - xf.origin)

	# Aerodinamica
	var v := linear_velocity.length()
	apply_central_force(-linear_velocity * v * _aero * (1.0 - 0.32 * draft))
	if loads > 0.0:
		apply_central_force(-b.y * config.downforce * v * v)
	_stabilize(b, loads)
	_prev_velocity = linear_velocity
	if visual:
		visual.sync(self, dt)


## Freno mantenido con el auto detenido = marcha atras. Devuelve (acelerador, freno) efectivos.
func _handle_reverse(dt: float, thr: float, brk: float) -> Vector2:
	if not controls_enabled:
		return Vector2(0, 1)
	if drive_train.gear > 0:
		if brk > 0.3 and thr < 0.1 and speed < 1.0:
			_reverse_wait += dt
			if _reverse_wait > 0.25:
				drive_train.set_direct_gear(-1)
		else:
			_reverse_wait = 0.0
		return Vector2(thr, brk)
	if thr > 0.1:
		if speed > -1.5:
			drive_train.set_direct_gear(1)
			_reverse_wait = 0.0
		return Vector2(0, 1)
	return Vector2(brk * (0.7 if speed > -14.0 else 0.0), 0.0)


func _update_nitro(dt: float, thr: float) -> void:
	nitro_active = nitro_on and controls_enabled and nitro > 0.0 and thr > 0.1 and drive_train.gear > 0
	if nitro_active:
		nitro = maxf(nitro - dt / NITRO_SECONDS, 0.0)
		return
	var rate := 1.0 / 38.0 + draft / 16.0
	if is_drifting():
		rate += 1.0 / 7.0
	nitro = minf(nitro + rate * nitro_recharge * dt, 1.0)


func is_drifting() -> bool:
	return absf(slip_angle) > 0.17 and speed > 9.0 and wheels[2].grounded and wheels[2].slip > 0.1


func _update_steering(dt: float, b: Basis) -> void:
	var v := maxf(absf(speed), 1.0)
	var mu: float = config.grip * grip_scale * lerpf(1.0, WET_MU.asphalt, wetness)
	var max_a := deg_to_rad(config.max_steer_deg)
	# Angulo util: el del radio minimo posible a esta velocidad + la deriva de maximo agarre.
	var useful := atan(config.wheelbase() * mu * 9.81 / (v * v)) + Wheel.PEAK_SLIP * 0.95
	var lim := minf(max_a, useful if assist_steer else useful * 1.6)
	var target := (steer if controls_enabled else 0.0) * lim
	if assist_steer and speed > 7.0:
		# Contravolante automatico proporcional al deslizamiento del eje trasero
		var yaw := angular_velocity.dot(b.y)
		target += clampf(slip_angle * 0.75 + yaw * 0.035, -max_a * 0.8, max_a * 0.8) * smoothstep(0.03, 0.14, absf(slip_angle))
	target = clampf(target, -max_a, max_a)
	steer_angle = move_toward(steer_angle, target, dt * lerpf(3.6, 1.9, clampf(v / 60.0, 0.0, 1.0)))


func _stabilize(b: Basis, loads: float) -> void:
	if loads <= 0.0:   # En el aire: evita trompos
		apply_torque(-angular_velocity * inertia * 0.8)
		return
	if not assist_steer or speed < 6.0:
		return
	var yaw := -angular_velocity.dot(b.y)
	var excess := maxf(absf(slip_angle) - (0.42 if handbrake else 0.20), 0.0)
	if excess > 0.0 and signf(yaw) != signf(slip_angle):
		apply_torque(b.y * yaw * _yaw_inertia * minf(excess * 11.0, 3.4))


func _detect_impact(_dt: float) -> void:
	if get_contact_count() == 0:
		return
	var dv := linear_velocity - _prev_velocity
	dv -= Vector3.UP * dv.y * 0.6
	var s := dv.length()
	if s > 1.1:
		var n := dv.normalized()
		impact.emit(s, global_position + Vector3.UP * 0.5 - n * config.size.x * 0.5, n)


func kmh() -> float:
	return absf(speed) * 3.6


func upside_down() -> bool:
	return global_basis.y.y < 0.25

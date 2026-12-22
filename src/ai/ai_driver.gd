class_name AIDriver
extends Node
## Piloto. Usa exactamente las mismas entradas y la misma fisica que el jugador: nada de rieles ni teletransporte.

const SKILL := [0.80, 0.90, 0.975]     ## fraccion del agarre que se anima a usar
const BRAKE_USE := [0.62, 0.74, 0.86]
const REACT := [0.55, 0.80, 1.0]

var v: Vehicle
var track: TrackData
var rivals: Array[Vehicle] = []
var skill := 0.9
var brake_use := 0.75
var aggression := 0.8
var use_nitro := true
var enabled := true

var _vmax := PackedFloat32Array()
var _offset := 0.0
var _offset_goal := 0.0
var _seed := 0.0
var _stuck := 0.0
var _reverse := 0.0
var _tries := 0
var _since_stuck := 0.0
var _off := 0.0
var _t := 0.0
var _pass_hold := 0.0


func setup(vehicle: Vehicle, t: TrackData, difficulty: int, index: int) -> void:
	v = vehicle
	track = t
	_seed = index * 13.7
	skill = SKILL[difficulty] * (1.0 - 0.012 * index)
	brake_use = BRAKE_USE[difficulty]
	aggression = REACT[difficulty]
	use_nitro = difficulty > 0
	process_physics_priority = -5
	compute_profile()


func reset() -> void:
	_offset = 0.0
	_offset_goal = 0.0
	_stuck = 0.0
	_reverse = 0.0
	_tries = 0
	_off = 0.0


## Velocidad maxima por punto: agarre lateral en la curva y luego una pasada hacia atras con el frenado disponible.
func compute_profile() -> void:
	var n := track.count
	var c := v.config
	var mu := c.grip * v.grip_scale * lerpf(1.0, Vehicle.WET_MU.asphalt, v.wetness) * skill
	var top := c.top_speed_kmh / 3.6
	_vmax.resize(n)
	for i in n:
		var k := maxf(absf(track.curvature[i]), 0.0003)
		# mu*(g + D v²/m) = k v²
		var den := k - mu * c.downforce / c.mass
		var vv := mu * 9.81 / den if den > 0.0001 else INF
		_vmax[i] = minf(sqrt(vv) if is_finite(vv) else top, top)
	for pass_i in 2:
		for q in n:
			var i := n - 1 - q
			var j := (i + 1) % n
			var a := minf(c.brake_decel, mu * 9.81 * 1.05) * brake_use
			_vmax[i] = minf(_vmax[i], sqrt(_vmax[j] * _vmax[j] + 2.0 * a * TrackData.STEP))


func _physics_process(dt: float) -> void:
	if not enabled or v == null or v.frozen:
		return
	_t += dt
	if not v.controls_enabled:
		v.throttle = 0.0
		return
	_since_stuck += dt
	if _handle_stuck(dt):
		return
	var s := v.track_coord.x
	var lat := v.track_coord.y
	var sp := maxf(v.speed, 0.0)
	_traffic(dt, s, lat, sp)
	_offset = move_toward(_offset, _offset_goal, dt * (2.2 + 1.8 * aggression))
	# Direccion: persecucion pura hacia un punto adelantado
	var look := 5.5 + sp * 0.36
	var ts := s + look
	var i := track.wrap_index(int(ts / TrackData.STEP))
	var lim := track.half_width[i] - 1.25
	var wob := sin(_t * 0.37 + _seed) * 0.35 * (1.1 - aggression)
	var tl := clampf(track.sample_f(track.line, ts) + _offset + wob, -lim, lim)
	var to := v.global_transform.affine_inverse() * track.sample(ts, tl)
	var d2 := to.x * to.x + to.z * to.z
	var angle := atan(2.0 * v.config.wheelbase() * to.x / maxf(d2, 1.0))
	var mu := v.config.grip * v.grip_scale * lerpf(1.0, Vehicle.WET_MU.asphalt, v.wetness)
	# En curva el neumatico necesita deriva: se suma la que pide la aceleracion lateral
	var latg := clampf(sp * sp * track.sample_f(track.curvature, s + sp * 0.12) / (mu * 9.81), -1.0, 1.0)
	angle += latg * 0.028 + v.slip_angle * 0.25
	var useful := atan(v.config.wheelbase() * mu * 9.81 / maxf(sp * sp, 1.0)) + Wheel.PEAK_SLIP * 0.95
	v.steer = clampf(angle / minf(deg_to_rad(v.config.max_steer_deg), useful), -1.0, 1.0)
	_pedals(s, lat, sp, ts, tl)


func _pedals(s: float, lat: float, sp: float, _ts: float, _tl: float) -> void:
	var goal := track.sample_f(_vmax, s + sp * 0.10 + 2.0)
	# Fuera de linea la curva es mas cerrada
	var k := track.sample_f(track.curvature, s + sp * 0.3)
	goal *= 1.0 - clampf(absf(_offset) * absf(k) * 2.0, 0.0, 0.14)
	if absf(lat) > track.half_width[v.track_index] + 0.4:
		goal = minf(goal, 24.0)
	goal = minf(goal, _follow_limit)
	var err := goal - sp
	if err > 0.0:
		v.throttle = clampf(err * 0.5 + 0.35, 0.0, 1.0)
		v.brake = 0.0
	else:
		v.throttle = 0.0
		v.brake = clampf(-err * 0.24 - 0.05, 0.0, 1.0)
	if absf(v.slip_angle) > 0.16:
		v.throttle *= 0.45
	v.handbrake = false
	v.nitro_on = use_nitro and err > 6.0 and sp > 22.0 and absf(v.steer) < 0.25 and (v.nitro > 0.45 or v.nitro_active) and track.sample_f(_vmax, s + sp * 1.7) > sp + 5.0


var _follow_limit := INF

func _traffic(dt: float, s: float, lat: float, sp: float) -> void:
	_follow_limit = INF
	_pass_hold -= dt
	var push := 0.0
	var blocker: Vehicle = null
	var gap := INF
	for r in rivals:
		if r == v or not is_instance_valid(r):
			continue
		var ds := r.track_coord.x - s
		if ds > track.length * 0.5:
			ds -= track.length
		elif ds < -track.length * 0.5:
			ds += track.length
		var dl := r.track_coord.y - lat
		var len2 := (v.config.size.z + r.config.size.z) * 0.5
		if absf(ds) < len2 + 0.8 and absf(dl) < 2.7:   # Lado a lado: deja lugar
			push -= signf(dl) * (2.7 - absf(dl)) * 0.9
		elif ds > 0.0 and ds < len2 + 7.0 + maxf(sp - r.speed, 0.0) * 1.7 and absf(dl) < 2.3 and ds < gap:
			gap = ds - len2
			blocker = r
	if blocker:
		var i := track.wrap_index(blocker.track_index + 6)
		var lim := track.half_width[i] - 1.3
		var bl := blocker.track_coord.y
		var line := track.line[i]
		var room_r := lim - bl
		var room_l := lim + bl
		# Elige el lado con lugar; si hay de los dos, el que acorta la proxima curva
		var inside := signf(track.sample_f(track.curvature, s + 45.0))
		var side := 0.0
		if room_r > 2.4 and room_l > 2.4:
			side = inside if inside != 0.0 else 1.0
		elif room_r > 2.4:
			side = 1.0
		elif room_l > 2.4:
			side = -1.0
		if side != 0.0:
			_offset_goal = bl + side * 2.7 - line
			_pass_hold = 1.4
		if absf(blocker.track_coord.y - lat) < 1.9 and gap < 2.0 + sp * 0.22 * (1.5 - aggression):
			_follow_limit = maxf(blocker.speed + gap * 0.8 - 0.8, 4.0)
	elif _pass_hold <= 0.0:
		_offset_goal = 0.0
	if push != 0.0:
		_offset_goal = clampf(_offset + push, -5.0, 5.0)
		_pass_hold = 0.5


func _handle_stuck(dt: float) -> bool:
	if _since_stuck > 14.0:
		_tries = 0
	if _reverse > 0.0:
		_reverse -= dt
		v.throttle = 0.0
		v.brake = 1.0
		v.handbrake = false
		# Al retroceder, girar al reves endereza el auto hacia la pista
		var f := -v.global_basis.z
		var want := track.forward(v.track_index)
		v.steer = signf(f.cross(want).y) * 0.9
		return _reverse > 0.0
	if v.upside_down() or absf(v.track_coord.z) > 6.0:
		_off += dt * 2.0
	elif v.global_basis.z.dot(track.forward(v.track_index)) > 0.5:
		_off += dt
	else:
		_off = 0.0
	if _off > 2.5:
		_off = 0.0
		v.recover()
		return true
	if absf(v.speed) < 1.6:
		_stuck += dt
	else:
		_stuck = 0.0
	if _stuck > 1.8:
		_stuck = 0.0
		_since_stuck = 0.0
		_tries += 1
		if _tries >= 3:
			_tries = 0
			v.recover()
		else:
			_reverse = 1.5
		return true
	return false

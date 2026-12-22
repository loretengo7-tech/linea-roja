class_name Drivetrain
extends RefCounted
## Motor, embrague y caja automatica. Convierte acelerador en fuerza total en las ruedas motrices.

const EFFICIENCY := 0.88

var cfg: VehicleConfig
var rpm := 900.0
var gear := 1          ## -1 reversa, 0 neutro, 1..n
var shifting := 0.0
var limiter := false
var load_factor := 0.0  ## 0-1 para el audio
var _hold := 0.0
var _peak_power_torque := 0.0

signal shifted(up: bool)


func _init(config: VehicleConfig) -> void:
	cfg = config
	rpm = cfg.idle_rpm
	_peak_power_torque = cfg.power_kw * 1000.0 / (cfg.power_rpm * TAU / 60.0)


## Par maximo disponible (Nm) a un regimen dado.
func torque_at(r: float) -> float:
	if r < cfg.torque_rpm:
		return cfg.torque_nm * lerpf(0.62, 1.0, smoothstep(cfg.idle_rpm * 0.5, cfg.torque_rpm, r))
	if r < cfg.power_rpm:
		return lerpf(cfg.torque_nm, _peak_power_torque, inverse_lerp(cfg.torque_rpm, cfg.power_rpm, r))
	return _peak_power_torque * clampf(1.0 - 1.6 * inverse_lerp(cfg.power_rpm, cfg.redline * 1.12, r), 0.1, 1.0)


func ratio(g: int = gear) -> float:
	if g == 0:
		return 0.0
	if g < 0:
		return -cfg.reverse_gear * cfg.final_drive
	return cfg.gears[clampi(g, 1, cfg.gears.size()) - 1] * cfg.final_drive


## `wheel_speed`: velocidad periferica de las ruedas motrices (m/s). Devuelve fuerza de traccion total (N).
func update(dt: float, throttle: float, wheel_speed: float, radius: float, boost: float) -> float:
	var wheel_rpm := wheel_speed / radius * 60.0 / TAU
	var target := absf(wheel_rpm * ratio())
	# Embrague patinando al arrancar: el motor sube de vueltas aunque el auto este casi detenido.
	var launch := lerpf(cfg.idle_rpm, cfg.torque_rpm * 0.95, throttle) if absi(gear) == 1 else cfg.idle_rpm
	var clutch_slip := target < launch
	target = maxf(target, launch)
	limiter = target > cfg.redline
	rpm = lerpf(rpm, minf(target, cfg.redline * (1.0 - 0.015 * randf() if limiter else 1.0)), 1.0 - exp(-dt * (9.0 if clutch_slip else 28.0)))
	if shifting > 0.0:
		shifting -= dt
		load_factor = move_toward(load_factor, 0.0, dt * 14.0)
		return 0.0
	_auto_shift(dt, throttle, wheel_rpm)
	load_factor = move_toward(load_factor, throttle, dt * 9.0)
	if gear == 0:
		return 0.0
	var tq := 0.0 if limiter else torque_at(rpm) * throttle * (1.0 + boost)
	# Freno motor
	if throttle < 0.05 and absf(wheel_speed) > 2.0:
		tq -= cfg.torque_nm * 0.11 * rpm / cfg.redline * (1.0 if gear > 0 else -1.0) * signf(wheel_speed)
	return tq * ratio() * EFFICIENCY / radius


func _auto_shift(dt: float, throttle: float, wheel_rpm: float) -> void:
	_hold -= dt
	if gear < 1 or _hold > 0.0:
		return
	var r := absf(wheel_rpm * ratio())
	var up_at := cfg.redline * lerpf(0.62, 0.965, throttle)
	if gear < cfg.gears.size() and r > up_at:
		_shift_to(gear + 1)
	elif gear > 1:
		var lower := absf(wheel_rpm * ratio(gear - 1))
		if lower < cfg.redline * lerpf(0.42, 0.80, throttle):
			_shift_to(gear - 1)


func _shift_to(g: int) -> void:
	shifted.emit(g > gear)
	gear = g
	shifting = cfg.shift_time
	_hold = cfg.shift_time + 0.35


func set_direct_gear(g: int) -> void:
	if g != gear:
		gear = g
		_hold = 0.2

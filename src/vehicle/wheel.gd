class_name Wheel
extends RefCounted
## Una rueda: rayo de suspension + modelo de neumatico con angulo de deriva y circulo de friccion.

const PEAK_SLIP := 0.135   ## rad: deriva de maximo agarre en seco

## El neumatico tracciona algo mas de lo que agarra de costado (calibrado con el 0 a 100 de cada ficha).
const DRIVE_GRIP := 1.30

var local: Vector3          ## centro de la rueda en reposo, en el espacio del auto
var radius: float
var front: bool
var driven: bool
var stiffness: float
var damper: float
var rest_load: float
var static_defl: float
var travel: float

# Estado (lo leen visuales, audio y efectos)
var grounded := false
var contact := Vector3.ZERO
var normal := Vector3.UP
var load := 0.0
var offset := 0.0           ## altura de la rueda respecto del reposo
var spin := 0.0             ## angulo acumulado (rad)
var slip := 0.0             ## 0 = rueda con agarre, 1+ = patinando
var slip_long := 0.0
var v_long := 0.0
var surface := "asphalt"
var spin_extra := 0.0
var fx := 0.0
var fy := 0.0


## Rayo de suspension. Devuelve la fuerza vertical (N) antes de la barra estabilizadora.
func cast(space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D, xf: Transform3D, vel_at: Callable) -> void:
	var up := xf.basis.y
	var top := travel + 0.12
	var from := xf * (local + Vector3(0, top, 0))
	var length := top + radius + static_defl + 0.04
	query.from = from
	query.to = from - up * length
	var hit := space.intersect_ray(query)
	grounded = not hit.is_empty() and hit.normal.dot(up) > 0.35
	if not grounded:
		offset = move_toward(offset, -static_defl, 0.02)
		load = 0.0
		return
	contact = hit.position
	normal = hit.normal
	offset = clampf(top + radius - from.distance_to(contact), -static_defl, travel)
	var x := offset + static_defl
	var f := stiffness * x
	var over := offset - travel * 0.55
	if over > 0.0:
		f += stiffness * 5.0 * over   # Tope progresivo: evita que la carroceria toque el piso
	var v := (vel_at.call(contact) as Vector3).dot(normal)
	f -= damper * v * (1.15 if v > 0.0 else 0.85)
	load = maxf(f, 0.0)


static func slip_curve(x: float) -> float:
	x = absf(x)
	if x < 1.0:
		return x * (1.5 - 0.5 * x * x)
	return lerpf(1.0, 0.80, smoothstep(0.0, 1.0, (x - 1.0) / 3.5))


## Fuerza del neumatico en el plano del suelo (N). `drive` y `brake` son fuerzas longitudinales pedidas.
func tyre_force(dt: float, fwd: Vector3, vel: Vector3, mu: float, drive: float, brake: float, lateral_scale: float, tc: bool, abs_on: bool) -> Vector3:
	fwd = (fwd - normal * fwd.dot(normal)).normalized()
	var side := fwd.cross(normal)
	v_long = vel.dot(fwd)
	var v_lat := vel.dot(side)
	var share := load / 9.81
	var limit := mu * load
	# Lateral
	var alpha := atan2(v_lat, maxf(absf(v_long), 2.5))
	var peak := PEAK_SLIP * (1.0 if mu > 0.9 else 1.35)
	fy = -signf(v_lat) * limit * lateral_scale * slip_curve(alpha / peak)
	var cap := share * absf(v_lat) / dt * 0.85   # Nunca invierte la velocidad lateral en un paso
	fy = clampf(fy, -cap, cap)
	# Longitudinal
	var brake_f := -signf(v_long) * minf(brake, share * absf(v_long) / dt * 0.95)
	fx = drive + brake_f
	var room := sqrt(maxf(limit * limit - fy * fy * 0.72, limit * limit * 0.12))
	if absf(drive) > absf(brake_f):
		room *= DRIVE_GRIP
	slip_long = 0.0
	if absf(fx) > room:
		var assisted := tc if absf(drive) > absf(brake_f) else abs_on
		if assisted:
			fx = signf(fx) * room * 0.96
			slip_long = 0.12
		else:
			slip_long = clampf(absf(fx) / room - 1.0, 0.0, 2.0)
			fx = signf(fx) * room * lerpf(0.97, 0.82, minf(slip_long, 1.0))
			fy *= lerpf(1.0, 0.52, minf(slip_long, 1.0))
	slip = maxf(maxf(absf(alpha) / peak - 0.95, 0.0) * minf(absf(v_long) / 6.0 + absf(v_lat) / 5.0, 1.0), slip_long)
	# Giro visual: bloqueada al frenar sin ABS, acelerada al patinar
	var extra := 0.0
	if slip_long > 0.15:
		extra = signf(drive) * slip_long * 14.0 if absf(drive) > absf(brake_f) else -v_long * minf(slip_long * 1.5, 1.0)
	spin_extra = lerpf(spin_extra, extra, 0.25)
	return fwd * fx + side * fy

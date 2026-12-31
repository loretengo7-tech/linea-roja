class_name Crash
extends RefCounted
## Choques entre autos del transito: el golpeado sale empujado de verdad (velocidad, giro y roce), puede pegarle a otro o a una pared,
## y despues retoma su carril o queda averiado con balizas y humo. Trabaja sobre los mismos autos de Traffic, sin cuerpos fisicos extra.

const GRIP := 7.0            ## roce de costado
const ROLL := 3.4            ## roce hacia adelante, frenado
const HEAVY := 9.0           ## cambio de velocidad que lo deja averiado

var t: Traffic
var _next := 40.0            ## segundos hasta el proximo distraido
var count := 0


func _init(owner: Traffic) -> void: t = owner


## Empuja un auto: `v` es la velocidad que recibe (se suma), `at` el punto del golpe.
func push(c: Dictionary, dv: Vector3, at: Vector3) -> void:
	dv.y = 0.0
	var f: Dictionary = c.get("free", {})
	if f.is_empty():
		f = {"v": -c.xf.basis.z * float(c.v), "w": 0.0, "rest": 0.0, "dmg": 0.0, "t": 0.0}
		f.v.y = 0.0
		c["free"] = f
	f.v = (f.v + dv).limit_length(26.0)
	var arm: Vector3 = at - c.xf.origin
	f.w = clampf(f.w + arm.cross(dv).y / maxf(float(c.len) * float(c.len) * 0.28, 1.0), -4.0, 4.0)
	f.dmg += dv.length()
	f.rest = 0.0
	f.t = 0.0
	c.v = 0.0
	c.erase("off")
	count += 1


static func broken(c: Dictionary) -> bool: return c.has("free") and c.free.get("broken", false)


## Circulos que cubren el auto a lo largo.
static func _dots(c: Dictionary) -> Array:
	var r: float = c.w * 0.5
	var k: float = maxf(c.len * 0.5 - r, 0.0)
	var z: Vector3 = c.xf.basis.z
	var o: Vector3 = c.xf.origin
	return [o, o - z * k, o + z * k] if c.len < 7.0 else [o, o - z * k, o + z * k, o - z * k * 0.5, o + z * k * 0.5]


## Lugar del contacto entre dos autos: [punto, normal de a hacia b, cuanto se pisan] o vacio.
static func touch(a: Dictionary, b: Dictionary) -> Array:
	var d: Vector3 = b.xf.origin - a.xf.origin
	if absf(d.y) > 2.5 or Vector2(d.x, d.z).length() > (a.len + b.len) * 0.5 + 0.3:
		return []
	var r: float = (a.w + b.w) * 0.5
	var best := []
	var deep := 0.0
	for p: Vector3 in _dots(a):
		for q: Vector3 in _dots(b):
			var e := (q - p) * Vector3(1, 0, 1)
			var k := r - e.length()
			if k > deep:
				deep = k
				best = [(p + q) * 0.5, e.normalized() if e.length() > 0.01 else Vector3.RIGHT, k]
	return best


static func _mass(c: Dictionary) -> float: return float(c.len) * float(c.w) * float(c.h)


## Un paso de los que estan sueltos.
func step(c: Dictionary, dt: float) -> void:
	var f: Dictionary = c.free
	var xf: Transform3D = c.xf
	f.t += dt
	var fw := -xf.basis.z * Vector3(1, 0, 1)
	fw = fw.normalized() if fw.length() > 0.1 else Vector3.FORWARD
	var rt := Vector3(-fw.z, 0, fw.x)
	var a: float = f.v.dot(fw)
	var s: float = f.v.dot(rt)
	a = move_toward(a, 0.0, ROLL * dt)
	s = move_toward(s, 0.0, GRIP * dt)
	f.v = fw * a + rt * s
	f.w = move_toward(f.w * (1.0 - 1.1 * dt), 0.0, 1.2 * dt)
	var sp: float = f.v.length()
	if f.has("vy"):      # la explosion lo levanta
		f.vy -= 15.0 * dt
		xf.origin.y += f.vy * dt
		if f.vy < 0.0 and xf.origin.y <= float(f.get("y0", xf.origin.y)):
			xf.origin.y = f.y0
			f.erase("vy")
			f.erase("y0")
			_noise(xf.origin, 9.0)
		elif not f.has("y0"):
			f["y0"] = c.xf.origin.y
		xf.origin += f.v * dt
		c.xf = xf
		return
	if sp > 0.05 or absf(f.w) > 0.02:
		f.rest = 0.0
		if sp > 1.0:
			_wall(c, f, dt)
		xf.origin += f.v * dt
		xf.basis = Basis(Vector3.UP, f.w * dt) * xf.basis
		c.roll = fposmod(c.roll + a * dt / (TAU * c.r), 1.0)
		if (Engine.get_physics_frames() + int(c.len * 7.0)) % 4 == 0:
			var hit := _ray(xf.origin + Vector3.UP * 1.6, xf.origin + Vector3.DOWN * 2.0)
			if not hit.is_empty():
				f["y"] = hit.position.y
		if f.has("y"):
			xf.origin.y = lerpf(xf.origin.y, f.y, 1.0 - exp(-dt * 14.0))
		c.xf = xf
		_others(c, f)
	else:
		f.rest += dt
		_settle(c, f)
	c.brake = 1.0
	c.stun = 0.2 if f.dmg > 2.5 else 0.0      # balizas


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return t.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func _wall(c: Dictionary, f: Dictionary, dt: float) -> void:
	var d: Vector3 = f.v.normalized()
	var o: Vector3 = c.xf.origin + Vector3.UP * 0.7
	var fw: Vector3 = -c.xf.basis.z
	var reach: float = lerpf(c.w, c.len, absf(d.dot(fw))) * 0.5
	var hit := _ray(o, o + d * (reach + f.v.length() * dt + 0.05))
	if hit.is_empty() or hit.normal.y > 0.6:
		return
	var n: Vector3 = (hit.normal * Vector3(1, 0, 1)).normalized()
	var into: float = -f.v.dot(n)
	if into <= 0.0:
		return
	f.v += n * into * 1.22
	f.w += clampf((hit.position - c.xf.origin).cross(n * into).y * 0.12, -1.6, 1.6)
	f.dmg += into * 0.8
	if into > 1.5:
		_noise(hit.position, into)


func _others(c: Dictionary, f: Dictionary) -> void:
	for o: Dictionary in t.list:
		if o == c or o.has("gone"):
			continue
		var k := touch(c, o)
		if not k.is_empty():
			collide(c, o, k)
			if not f.has("v"):
				return


## Reparte el golpe entre los dos segun lo que pesan.
func collide(a: Dictionary, b: Dictionary, k: Array) -> void:
	var va: Vector3 = a.free.v if a.has("free") else -a.xf.basis.z * float(a.v)
	var vb: Vector3 = b.free.v if b.has("free") else -b.xf.basis.z * float(b.v)
	var n: Vector3 = k[1]
	var rel: float = (va - vb).dot(n)
	var ma := _mass(a)
	var mb := _mass(b)
	var apart: Vector3 = n * float(k[2]) * 0.5
	if a.has("free"):
		a.xf.origin -= apart * (2.0 if not b.has("free") else 1.0)
	if b.has("free"):
		b.xf.origin += apart
	if rel <= 0.25:
		return
	var j := rel * 1.18 / (1.0 / ma + 1.0 / mb)
	if rel > 1.0 or a.has("free"):
		push(a, -n * j / ma, k[0])
	if rel > 1.0 or b.has("free"):
		push(b, n * j / mb, k[0])
	if rel > 1.2:
		_noise(k[0], rel)


func _noise(at: Vector3, v: float) -> void:
	if at.distance_to(t.world.focus()) > 90.0:
		return
	AudioManager.at(t, "crash_%d" % clampi(int(v / 4.0), 0, 2), at, clampf(-10.0 + v, -9.0, 3.0), randf_range(0.9, 1.1), 70.0)
	t.world.fx.sparks(at + Vector3.UP * 0.5, clampf(v / 8.0, 0.3, 1.4))
	if v > 4.0:
		t.world.crowd_scare(at, 14.0)


## Ya quedo quieto: sigue viaje, o el conductor se baja a mirar.
func _settle(c: Dictionary, f: Dictionary) -> void:
	if f.get("broken", false):
		if f.t > 25.0 and c.xf.origin.distance_to(t.world.focus()) > 45.0 and not _seen(c):
			c["gone"] = true
		elif f.dmg > 14.0 and fmod(f.rest, 0.5) < 0.017:
			t.world.fx.smoke(c.xf * Vector3(0, c.h * 0.6, -c.len * 0.38), 0.6)
		return
	if f.rest < 1.4:
		return
	var back: Transform3D = t._pose(c, c.u)
	var turned: float = back.basis.z.dot(c.xf.basis.z)
	if f.dmg > HEAVY or back.origin.distance_to(c.xf.origin) > 6.5 or turned < -0.1 or c.has("robbed"):
		f["broken"] = true
		if f.dmg > HEAVY * 0.8 and not c.has("robbed") and not TrafficKit.es_moto(c.m):
			t.world.extras.step_out(c, "phone")
		return
	c.erase("free")
	c["off"] = back.affine_inverse() * c.xf      # vuelve al carril de a poco mientras avanza
	c["off_k"] = 1.0
	c.stun = 0.0
	c.v = 0.0
	c.erase("stop")


func _seen(c: Dictionary) -> bool:
	var eye := t.get_viewport().get_camera_3d()
	return eye != null and eye.is_position_in_frustum(c.xf.origin) and eye.global_position.distance_to(c.xf.origin) < 120.0


## Cada tanto alguien se distrae cerca del jugador y no frena a tiempo.
func distract(p: Vector3, dt: float) -> void:
	_next -= dt
	if _next > 0.0 or not SaveSystem.setting("npc_crashes"):
		return
	_next = randf_range(4.0, 8.0)
	for c: Dictionary in t.list:
		if c.has("free") or c.v < 5.0 or not c.has("stop"):
			continue
		var d: float = c.xf.origin.distance_to(p)
		if d > 22.0 and d < 90.0 and float(c.stop) < 16.0 and float(c.get("near", INF)) < 22.0:
			c["daze"] = 2.6
			_next = randf_range(70.0, 160.0)
			return


## Los que se mueven y pueden tocar a otro: distraidos y perseguidos.
func check(c: Dictionary) -> void:
	for o: Dictionary in t.list:
		if o != c and not o.has("gone"):
			var k := touch(c, o)
			if not k.is_empty():
				c.erase("daze")
				collide(c, o, k)
				return

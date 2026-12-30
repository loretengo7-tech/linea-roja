class_name Extras
extends Node3D
## Gente que entra en accion: conductores que se bajan del auto y policias a pie. Son pocos, se arman durante la carga y se turnan.
## Se mueven por cuentas: un rayo para el piso y otro para las paredes.

const NAVY := Color(0.045, 0.06, 0.13)

class Body:
	var h: Human
	var cop := false
	var on := false
	var hurt := 0.0
	var dead := false
	var mode := ""              ## phone run go stand down hands
	var pos := Vector3.ZERO
	var yaw := 0.0
	var goal := Vector3.INF
	var speed := 5.0
	var v := 0.0
	var t := 0.0
	var life := 60.0
	var push := Vector3.ZERO
	var from: Object            ## patrullero del que bajo
	var shot := 0.0
	var side := 0.0

var world: OpenWorld
var people: Array[Body] = []
var _rng := RandomNumberGenerator.new()


func setup(w: OpenWorld) -> void:
	world = w
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Arma una persona por llamada: se reparte durante la carga.
func grow() -> bool:
	var few: bool = GraphicsSettings.level == 0
	var n := people.size()
	if n >= (3 if few else 5):
		return false
	var b := Body.new()
	b.cop = n < (2 if few else 3)
	b.h = Human.create(cop_look(n) if b.cop else Look.random_look(_rng), true)
	if b.cop:
		b.h._accessory("cap", NAVY)
	add_child(b.h)
	_off(b)
	people.append(b)
	return true


static func cop_look(n: int) -> Dictionary:
	var f := n % 3 == 1
	return {"sex": "f" if f else "m", "outfit": "", "a_de": "", "a_body": "f_uni" if f else "m_uni", "a_tex": "f_poli" if f else "m_poli", "face": 2 + n * 3, "skin": n % 3, "hair": n % 4, "hair_style": 1 if not f else 7, "eyes": n % 5, "height": 0.98 if f else 1.03, "build": 0.6, "acc": []}


func _off(b: Body) -> void:
	b.on = false
	if b.cop:
		Upper.of(b.h).wield("")
		Upper.of(b.h).goal = 0.0
	b.from = null
	b.h.visible = false
	b.h.process_mode = Node.PROCESS_MODE_DISABLED


func _take(cop: bool) -> Body:
	var best: Body = null
	for b in people:
		if b.cop == cop:
			if not b.on:
				return b
			if not cop and (best == null or b.life < best.life):
				best = b
	return best


func put(b: Body, p: Vector3, yaw: float, mode: String) -> void:
	b.on = true
	b.hurt = 0.0
	b.dead = false
	b.pos = _floor(p)
	b.yaw = yaw
	b.mode = mode
	b.v = 0.0
	b.t = 0.0
	b.life = 60.0
	b.push = Vector3.ZERO
	b.goal = Vector3.INF
	b.h.visible = true
	b.h.process_mode = Node.PROCESS_MODE_INHERIT
	b.h.position = b.pos
	b.h.rotation.y = yaw


## El conductor de un auto del transito se baja: "phone" se queda llamando al lado, "run" sale corriendo.
func step_out(c: Dictionary, mode: String) -> void:
	var b := _take(false)
	if b == null or c.xf.origin.distance_to(world.focus()) > 70.0:
		return
	var side: Vector3 = c.xf * Vector3((c.w * 0.5 + 0.55) * (1.0 if c.m in ["taxi_neo"] else -1.0), 0.0, -0.2)
	put(b, side, c.xf.basis.get_euler().y + PI * 0.5, mode)
	AudioManager.at(self, "car_door", side, -4.0)
	if mode == "run":
		_flee(b)


func _flee(b: Body) -> void:
	var away := (b.pos - world.focus()) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.2 else Vector3.RIGHT
	b.mode = "run"
	b.goal = b.pos + away.rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 45.0
	b.speed = randf_range(4.6, 5.6)
	b.life = minf(b.life, 16.0)
	AudioManager.at(self, "gasp", b.pos, -4.0, 1.0 if b.h.look.sex == "f" else 0.8)


func _floor(p: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.3, p + Vector3.DOWN * 3.0, 1))
	return Vector3(p.x, hit.position.y, p.z) if not hit.is_empty() else p


## Lo mismo que `Crowd.aparta`: policias y gente que bajo del auto tampoco se atraviesan.
func aparta(p: Vector3) -> Vector3:
	var s := Vector3.ZERO
	for b in people:
		if not b.on or b.mode == "down" or absf(b.pos.y - p.y) > 1.2: continue
		var d := Vector3(p.x - b.pos.x, 0, p.z - b.pos.z)
		var l := d.length()
		if l < 0.52 and l > 0.01:
			s += d / l * (0.52 - l)
	return s


func cops() -> Array[Body]:
	return people.filter(func(b: Body) -> bool: return b.cop and b.on and not b.dead)


## Alguien lo golpea o lo empuja: cae sin lastimarse de verdad y despues se levanta.
func strike(b: Body, push: Vector3, secs := 6.0) -> void:
	if b.mode == "down":
		b.t = maxf(b.t, secs)
		if b.h.current == "u_up":
			b.h.play("u_knock", 1.0, 0.1)
		return
	b.mode = "down"
	if b.cop:
		Upper.of(b.h).goal = 0.0
	b.t = secs
	b.push = push * Vector3(1, 0, 1)
	if b.push.length() > 4.0 and Caida.en(b.h, b.push.limit_length(9.0), 1.1):
		b.push = Vector3.ZERO
	elif b.push.length() > 0.1:
		b.yaw = atan2(b.push.x, b.push.z)
	b.h.play("u_knock", 1.0, 0.1)


func _process(dt: float) -> void:
	var eye := world.focus()
	for i in people.size():
		var b := people[i]
		if b.on:
			_step(b, dt, i, eye)


func _step(b: Body, dt: float, i: int, eye: Vector3) -> void:
	b.life -= dt
	if not b.cop and (b.life <= 0.0 and not _seen(b.pos) or b.pos.distance_to(eye) > 100.0):
		_off(b)
		return
	match b.mode:
		"down":
			b.t -= dt
			var cae := Caida.de(b.h)
			if cae and cae.suelta:      # lo lleva la fisica
				b.pos = cae.piso()
				if cae.quieto > 0.0:
					b.yaw = cae.rumbo()
				b.push = Vector3.ZERO
				if not b.dead and b.t < 1.4:
					if cae.lista():
						b.yaw = cae.levanta()
						b.h.position = b.pos
						b.h.rotation.y = b.yaw
						b.h.play("u_up", 1.0, 0.0)
					else:
						b.t = 1.4
			b.pos += b.push * dt
			b.push = b.push.move_toward(Vector3.ZERO, dt * 11.0)
			if b.dead:
				if b.t <= 0.0:
					_off(b)
					return
			elif b.t < 1.4 and b.h.current != "u_up":
				b.h.play("u_up", 1.0, 0.15)
			if b.t <= 0.0 and not b.dead:
				if b.cop:
					b.mode = "go"
				else:
					_flee(b)
		"run", "go":
			if b.goal.is_finite():
				_walk(b, dt, i)
			else:
				b.v = move_toward(b.v, 0.0, dt * 12.0)
				b.h.locomote(b.v)
			if b.mode == "run" and b.goal.is_finite() and b.pos.distance_to(b.goal) < 1.5:
				b.mode = "phone"
		"phone":
			b.h.play("phone")
		"stand":
			b.v = 0.0
			b.h.play("idle")
	b.h.position = b.pos
	b.h.rotation.y = lerp_angle(b.h.rotation.y, b.yaw, 1.0 - exp(-dt * 11.0)) if b.mode != "down" else b.yaw


func _walk(b: Body, dt: float, i: int) -> void:
	var to := (b.goal - b.pos) * Vector3(1, 0, 1)
	var far := to.length()
	b.v = move_toward(b.v, b.speed if far > 1.2 else 0.0, dt * 9.0)
	if far < 0.05:
		b.h.locomote(b.v)
		return
	var d := to / far
	if b.side != 0.0:
		d = d.rotated(Vector3.UP, b.side)
	if (Engine.get_process_frames() + i) % 3 == 0:
		var sp := get_world_3d().direct_space_state
		var o := b.pos + Vector3.UP * 0.8
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + to / far * 1.7, 3))
		if hit.is_empty() or hit.normal.y > 0.6:
			b.side = move_toward(b.side, 0.0, 0.25)
		elif sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 1.4, 3)).size() or absf(b.side) < 0.1:      # rodea lo que tenga delante
			b.side = wrapf(b.side + (0.5 if b.side >= 0.0 else -0.5) if b.side != 0.0 else (0.5 if (i & 1) else -0.5), -2.6, 2.6)
		var f := sp.intersect_ray(PhysicsRayQueryParameters3D.create(b.pos + Vector3.UP * 1.0, b.pos + Vector3.DOWN * 2.0, 1))
		if not f.is_empty():
			b.push.y = f.position.y
	b.pos += d * b.v * dt
	b.pos.y = lerpf(b.pos.y, b.push.y if b.push.y != 0.0 else b.pos.y, 1.0 - exp(-dt * 14.0))
	b.yaw = atan2(-d.x, -d.z)
	b.h.locomote(b.v)


func _seen(p: Vector3) -> bool:
	var eye := get_viewport().get_camera_3d()
	return eye != null and eye.is_position_in_frustum(p + Vector3.UP) and eye.global_position.distance_to(p) < 80.0


func obstacles(o: Array) -> void:
	for b in people:
		if b.on:
			o.append([b.pos, 0.6, 0.4])


func clear() -> void:
	for b in people:
		if b.on:
			_off(b)

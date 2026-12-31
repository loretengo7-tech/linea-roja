class_name Crowd
extends Node3D
## Peatones: un grupo reutilizable que recorre veredas, espera el semaforo, cruza, se sienta, charla y corre si llueve.

const RING := 37.7            ## medio lado del recorrido alrededor de la manzana
const FARAWAY := 95.0

class Walk:
	var h: Human
	var block: Vector2i
	var to: Vector2i
	var side := 0              ## tramo de la vereda 0-3
	var dir := 1
	var pos := Vector3.ZERO
	var goal := Vector3.ZERO
	var speed := 1.3
	var state := "walk"        ## walk wait cross sit talk phone flee down
	var t := 0.0
	var yaw := 0.0
	var calm := 0.0
	var used := false
	var hurt := 0.0            ## daño que lleva; `dead` cuando no se levanta mas
	var dead := false
	var vel := 0.0
	var i := 0                 ## en Shibuya: punto de la red de veredas al que va, el anterior y la senda que cruza
	var prev := -1
	var cr := -1
	var home := {}             ## empleado que vuelve a su casa: {door, path [[punto, senda]]}; al llegar entra y se termina

var world: Node3D
var streets: StreetGraph
var folk: Array[Walk] = []
var density := 1.0
var enabled := true
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _spots: Dictionary = {}


func setup(w: Node3D) -> void:
	world = w
	streets = w.streets
	_rng.seed = 991


## Se llama durante la carga, una persona por cuadro.
func grow() -> bool:
	if folk.size() >= int([7, 12, 18, 24][GraphicsSettings.level]):
		return false
	var k := Walk.new()
	k.h = Human.create(Look.random_look(_rng), true)
	add_child(k.h)
	k.h.visible = false
	k.h.process_mode = Node.PROCESS_MODE_DISABLED
	k.h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	folk.append(k)
	return true


## Pasa sus personas a otro grupo (al viajar entre la ciudad y Shibuya son los mismos cuerpos).
func lend(to: Crowd) -> void:
	if to == self:
		return
	for k: Walk in folk.filter(func(q: Walk) -> bool: return not q.home.is_empty()):
		_gone(k)
	for k in folk:
		_hide(k)
		remove_child(k.h)
		to.add_child(k.h)
		to.folk.append(k)
	folk.clear()
	_spots.clear()


## Un empleado que salio de su local: camina por la vereda hasta su casa. No cuenta para el cupo de peatones.
func adopt(h: Human, at: Vector3, v: Dictionary) -> void:
	add_child(h)
	h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var k := Walk.new()
	k.h = h
	k.pos = at
	k.yaw = h.rotation.y
	k.speed = _rng.randf_range(1.15, 1.45)
	k.used = true
	k.home = _way_home(k, v)
	h.global_position = at
	folk.append(k)


## En la ciudad: por la vereda de la manzana hasta el primer portal; si no hay, sigue de largo hasta perderse de vista.
func _way_home(k: Walk, v: Dictionary) -> Dictionary:
	k.block = v.get("block", Vector2i(5, 5))
	k.dir = 1 if _rng.randf() < 0.5 else -1
	_back(k)
	var o := []
	for q: Dictionary in CityPlan.venues.values():
		if q.type == "lobby" and not q.has("zone") and q.block == k.block and q.id != v.id:
			o.append(q.out)
	return {"door": o[_rng.randi() % o.size()] if not o.is_empty() else Vector3.INF, "path": [], "in": o.size() > 0}


func _gone(k: Walk) -> void:
	Caida.soltar(k.h)
	_release(k)
	folk.erase(k)
	k.h.queue_free()


## Cerca de su puerta, entra. Devuelve true si ya no hay que moverlo.
func _homing(k: Walk, p: Vector3) -> bool:
	if k.pos.distance_to(p) > FARAWAY or k.pos.distance_to(p) > 40.0 and k.home.door == Vector3.INF:
		_gone(k)
		return true
	if k.home.door == Vector3.INF or k.state not in ["walk", "home"]:
		return false
	var d := Vector2(k.home.door.x - k.pos.x, k.home.door.z - k.pos.z).length()
	if k.state == "home" and d < 0.5:
		_gone(k)
		return true
	if k.state == "walk" and k.home.path.is_empty() and (d < 4.0 or not k.home.get("in", false)):
		k.state = "home"
		k.goal = k.home.door
	return false


func wanted() -> int:
	if not enabled or world.insides.is_flat():
		return 0
	var h := Life.hour()
	var k := 0.2 if h < 5.5 else 0.7 if h < 8.0 else 1.0 if h < 21.5 else 0.65
	if h > 21.0 and CityPlan.district_at(world.focus()) == "Distrito Neón":
		k = 1.0
	if world.sky.state.get("rain", 0.0) > 0.3:
		k *= 0.45
	k *= {"Zona Industrial": 0.4, "Altos del Lago": 0.35, "Sierras del Norte": 0.0, "Aeropuerto": 0.3}.get(CityPlan.district_at(world.focus()), 1.0)
	return int(_size() * k * density)


func _size() -> int: return folk.reduce(func(n: int, k: Walk) -> int: return n + int(k.home.is_empty()), 0)


static func corner(b: Vector2i, k: int) -> Vector3:
	return CityPlan.center(b) + Vector3([-RING, RING, RING, -RING][k % 4], CityBuilder.WALK_Y, [-RING, -RING, RING, RING][k % 4])


func _place(k: Walk, p: Vector3, far_only: bool) -> bool:
	for tries in 8:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(42.0 if far_only else 8.0, 82.0)
		var q := p + Vector3(cos(a), 0, sin(a)) * r
		if not CityPlan.in_city(q) or q.z > 402.0:
			continue
		var b := CityPlan.block_at(q)
		if not CityPlan.blocks.has(b) or CityPlan.blocks[b].kind in ["airport"]:
			continue
		k.block = b
		k.side = _rng.randi() % 4
		k.dir = 1 if _rng.randf() < 0.5 else -1
		var u := _rng.randf()
		k.pos = corner(b, k.side).lerp(corner(b, k.side + 1), u)
		if k.pos.distance_to(p) < (38.0 if far_only else 5.0) or k.pos.distance_to(p) > 90.0:
			continue
		var cam := get_viewport().get_camera_3d()
		if far_only and cam and cam.is_position_in_frustum(k.pos + Vector3.UP) and k.pos.distance_to(p) < 60.0:
			continue
		k.goal = corner(b, k.side + (1 if k.dir > 0 else 0))
		k.state = "walk"
		k.speed = _rng.randf_range(0.95, 1.6)
		k.used = true
		k.hurt = 0.0
		k.dead = false
		k.h.visible = true
		k.h.process_mode = Node.PROCESS_MODE_INHERIT
		k.h.scale = Vector3.ONE
		if _rng.randf() < 0.22:
			_settle(k)
		return true
	return false


## Banco, charla o parada cercanos.
func _settle(k: Walk) -> void:
	for s: Array in world.sectors.spots:
		if s[1].distance_to(k.pos) < 30.0 and not _spots.has(s[1]):
			_spots[s[1]] = k
			k.pos = s[1] + (Vector3.UP * 0.0)
			k.yaw = s[2] + PI if s[0] == "sit" else s[2]
			k.state = s[0] if s[0] == "sit" else "talk"
			if s[0] == "sit":
				k.pos += Vector3(sin(s[2]), 0, cos(s[2])) * 0.05 + Vector3(0, 0.02, 0)
			k.t = _rng.randf_range(15, 50)
			return
	k.state = "phone"
	k.t = _rng.randf_range(8, 22)
	k.yaw = _rng.randf() * TAU


func _release(k: Walk) -> void:
	for s: Vector3 in _spots.keys():
		if _spots[s] == k:
			_spots.erase(s)


func _hide(k: Walk) -> void:
	Caida.soltar(k.h)
	_release(k)
	k.used = false
	k.h.visible = false
	k.h.process_mode = Node.PROCESS_MODE_DISABLED


## Reparte a todos de una vez, tambien cerca: al empezar o despues de un traslado.
func prime(p: Vector3) -> void:
	for k: Walk in folk.filter(func(q: Walk) -> bool: return not q.home.is_empty()):
		_gone(k)
	var n := wanted()
	for k in folk:
		if k.used:
			_hide(k)
	for i in mini(n, folk.size()):
		_place(folk[i], p, false)


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	var p: Vector3 = world.focus()
	_t -= dt
	if _t <= 0.0:
		_t = 0.3
		var n := 0
		for k in folk:
			if k.used and k.home.is_empty():
				if k.pos.distance_to(p) > FARAWAY or n >= wanted():
					if k.pos.distance_to(p) > 40.0 or world.insides.is_flat():
						_hide(k)
				else:
					n += 1
		if n < wanted():
			for k in folk:
				if not k.used:
					_place(k, p, world.ready_t > 2.0)
					if corte.is_finite() and k.used and k.pos.distance_to(corte) < CORTE + 1.0:
						_hide(k)
					break
	var rain: float = world.sky.state.get("rain", 0.0)
	var v: Vehicle = world.fleet.driving
	for k: Walk in folk.duplicate():
		if k.used and (k.home.is_empty() or not _homing(k, p)):
			var antes := k.pos
			_step(k, dt, p, rain, v)
			if corte.is_finite() and k.used and k.pos.distance_to(corte) < CORTE and k.pos.distance_to(corte) < antes.distance_to(corte):
				_rodea(k, antes)


## Donde se esta actuando una escena: nadie cruza por el medio, pega la vuelta.
var corte := Vector3.INF
const CORTE := 11.0
func despeja(p: Vector3) -> void:
	corte = p
	for k in folk:
		if k.used and k.pos.distance_to(p) < CORTE + 1.0:
			if k.home.is_empty():
				_hide(k)
			else:
				_gone(k)


func _vuelta(k: Walk) -> void: k.dir = -k.dir
func _rodea(k: Walk, antes: Vector3) -> void:
	k.pos = antes
	k.h.position = antes
	if k.state == "walk":
		_vuelta(k)
		_resume(k)
	else:
		k.h.play("idle")


func _step(k: Walk, dt: float, p: Vector3, rain: float, v: Vehicle) -> void:
	k.calm = maxf(0.0, k.calm - dt)
	if v and k.state != "down":
		var d := k.pos - v.global_position
		d.y = 0
		var sp := v.linear_velocity.length()
		if d.length() < 2.0 + v.config.size.z * 0.35 and sp > 2.2:
			var l := v.global_transform.affine_inverse() * k.pos
			if absf(l.x) < v.config.size.x * 0.5 + 0.35 and absf(l.z) < v.config.size.z * 0.5 + 0.4:
				_knock(k, v, sp)
				return
		elif sp > 6.0 and d.length() < sp * 1.0 and v.linear_velocity.normalized().dot(d.normalized()) > 0.93 and _on_road(k.pos):
			_flee(k, k.pos - v.global_position)
	match k.state:
		"down":
			k.t -= dt
			var cae := Caida.de(k.h)
			if cae and cae.suelta:      # lo lleva la fisica
				k.pos = cae.piso()
				if cae.quieto > 0.0:
					k.yaw = cae.rumbo()
				k.vel = 0.0
				if not k.dead and k.t < 1.45:
					if cae.lista():
						k.yaw = cae.levanta()
						k.h.position = k.pos
						k.h.rotation.y = k.yaw
						k.h.play("u_up", 1.0, 0.0)
					else:
						k.t = 1.45
			k.pos += Vector3(sin(k.yaw), 0, cos(k.yaw)) * k.vel * dt
			k.vel = move_toward(k.vel, 0.0, dt * 9.0)
			if k.dead:
				if k.t <= 0.0:
					if k.home.is_empty():
						_hide(k)
					else:
						_gone(k)
				return
			if k.t < 1.45 and k.h.current == "u_knock":
				k.h.play("u_up", 1.0, 0.15)
			if k.t < 0.0:
				k.state = "walk"
				_resume(k)
				_flee(k, k.pos - p)
		"sit":
			k.h.play("sit")
			_wait(k, dt, rain)
		"talk":
			k.h.play("talk" if int(k.t) % 14 > 6 else "listen")
			_wait(k, dt, rain)
		"phone":
			k.h.play("phone")
			_wait(k, dt, rain)
		"wait":
			k.h.play(Ocio.rato(k.h, "idle", Time.get_ticks_msec() * 0.001), 1.0, 0.3)
			k.t -= dt
			if _may_cross(k):
				k.state = "cross"
				k.goal = _landing(k)
			elif k.t < -25.0:
				_turn_corner(k)
		"walk", "cross", "flee", "home":
			var to := k.goal - k.pos
			to.y = 0
			var sp := k.speed * (2.1 if k.state == "flee" or rain > 0.45 else 1.25 if k.state == "cross" else 1.0)
			# No atraviesa al jugador
			var dp := k.pos - p
			dp.y = 0
			var push := Vector3.ZERO
			if dp.length() < 0.9 and dp.length() > 0.01 and world.fleet.driving == null:
				push = dp.normalized() * (0.9 - dp.length()) * 2.5
			if to.length() < 0.35:
				if k.state == "cross":
					_crossed(k)
				elif k.state == "home":
					pass
				elif k.state == "flee":
					k.state = "walk"
					_resume(k)
				else:
					_at_corner(k)
				return
			var d := to.normalized()
			k.yaw = lerp_angle(k.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 7.0))
			k.pos += (d * sp + push) * dt
			k.pos.y = lerpf(k.pos.y, _floor(k), 1.0 - exp(-dt * 12.0))
			k.h.locomote(sp)
			if k.state == "walk" and k.home.is_empty() and _rng.randf() < dt * 0.004:
				_settle(k)
	k.h.position = k.pos
	k.h.rotation.y = k.yaw


func _resume(k: Walk) -> void: k.goal = corner(k.block, k.side + (1 if k.dir > 0 else 0))
func _floor(k: Walk) -> float: return 0.0 if _on_road(k.pos) else CityBuilder.WALK_Y


func _crossed(k: Walk) -> void:
	k.block = k.to
	_enter_block(k)


func _on_road(p: Vector3) -> bool:
	var x := absf(fposmod(p.x - CityPlan.X0 + 50.0, 100.0) - 50.0)
	var z := absf(fposmod(p.z - CityPlan.Z0 + 50.0, 100.0) - 50.0)
	return x < 9.0 or z < 9.0


func _wait(k: Walk, dt: float, rain: float) -> void:
	k.t -= dt
	if k.t < 0.0 or rain > 0.5:
		_release(k)
		k.state = "walk"
		_back(k)


## Despues de una pausa vuelve a su camino.
func _back(k: Walk) -> void:
	k.pos.y = CityBuilder.WALK_Y
	# Vuelve a la vereda mas cercana
	var best := 0
	var bd := INF
	for i in 4:
		var q := Geometry3D.get_closest_point_to_segment(k.pos, corner(k.block, i), corner(k.block, i + 1))
		if q.distance_to(k.pos) < bd:
			bd = q.distance_to(k.pos)
			best = i
	k.side = best
	k.goal = corner(k.block, best + (1 if k.dir > 0 else 0))


## Esquina: dobla o cruza.
func _at_corner(k: Walk) -> void:
	var c := (k.side + (1 if k.dir > 0 else 0)) % 4
	if k.home.is_empty() and _rng.randf() < 0.55:
		var out: Vector2i = [[Vector2i(-1, 0), Vector2i(0, -1)], [Vector2i(1, 0), Vector2i(0, -1)], [Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(-1, 0), Vector2i(0, 1)]][c][_rng.randi() % 2]
		var nb := k.block + out
		if CityPlan.blocks.has(nb) and CityPlan.blocks[nb].kind != "airport" and CityPlan.blocks[k.block].kind != "airport" and not (CityPlan.blocks[nb].kind == "park" and CityPlan.blocks[k.block].kind == "park"):
			k.to = nb
			k.state = "wait"
			k.t = 0.0
			return
	_turn_corner(k)


func _turn_corner(k: Walk) -> void:
	k.state = "walk"
	k.side = posmod(k.side + k.dir, 4)
	k.goal = corner(k.block, k.side + (1 if k.dir > 0 else 0))


func _corner_of(k: Walk) -> int: return (k.side + (1 if k.dir > 0 else 0)) % 4


func _landing(k: Walk) -> Vector3:
	var d := k.to - k.block
	var c := _corner_of(k)
	var other: int = [1, 0, 3, 2][c] if d.x != 0 else [3, 2, 1, 0][c]
	return corner(k.to, other)


func _enter_block(k: Walk) -> void:
	var best := 0
	var bd := INF
	for i in 4:
		if corner(k.block, i).distance_to(k.pos) < bd:
			bd = corner(k.block, i).distance_to(k.pos)
			best = i
	k.dir = 1 if _rng.randf() < 0.5 else -1
	k.side = best if k.dir > 0 else posmod(best - 1, 4)
	k.state = "walk"
	k.goal = corner(k.block, k.side + (1 if k.dir > 0 else 0))


func _may_cross(k: Walk) -> bool:
	var d := k.to - k.block
	var c := _corner_of(k)
	var n: Vector2i = k.block + [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)][c]
	if not StreetGraph.has_light(n):
		return k.t < -1.0
	var ax := 0 if d.x != 0 else 1
	return StreetGraph.light(n, ax, world.traffic.clock) == 2 and StreetGraph.light(n, ax, world.traffic.clock + 4.0) == 2


func _flee(k: Walk, away: Vector3) -> void:
	if k.state in ["flee", "down"]:
		return
	_release(k)
	k.state = "flee"
	var side := Vector3(-away.z, 0, away.x).normalized()
	k.goal = k.pos + (side if _rng.randf() < 0.5 else -side) * 6.0
	if k.calm <= 0.0:
		k.calm = 6.0
		AudioManager.at(self, "gasp", k.pos, -4.0, 1.0 if k.h.look.sex == "f" else 0.8)


func scare(p: Vector3, r: float) -> void:
	for k in folk:
		if k.used and k.pos.distance_to(p) < r and k.state in ["walk", "cross"] and _on_road(k.pos):
			_flee(k, k.pos - p)


func _knock(k: Walk, v: Vehicle, sp: float) -> void:
	if k.h.look.has("kid"):      # los chicos siempre alcanzan a correrse
		_flee(k, k.pos - v.global_position)
		k.pos += (Vector3(-v.global_basis.z.z, 0, v.global_basis.z.x) * signf((v.global_transform.affine_inverse() * k.pos).x + 0.01)).normalized() * -1.6
		return
	_release(k)
	k.state = "down"
	k.t = 5.0
	k.hurt += maxf(0.0, sp - 7.0) * 5.0      # despacio lo tira; rapido no se levanta
	k.dead = k.hurt >= Combat.LIFE.walk
	if k.dead:
		k.t = Combat.REST
		world.combat.kills += 1
		world.combat.fade(k.pos)
	k.vel = minf(sp * 0.7, 9.0)
	var d := v.linear_velocity.normalized()
	if Caida.en(k.h, d * minf(sp * 0.75, 11.0), 0.55):
		k.vel = 0.0
	else:
		k.yaw = atan2(d.x, d.z)
	k.h.play("u_knock", 1.0, 0.1)
	AudioManager.at(self, "crash_0", k.pos, -6.0)
	world.on_pedestrian_hit(sp, k.dead)


## Un golpe, un tiro o un poder.
func strike(k: Walk, push: Vector3, secs: float) -> void:
	if k.state == "down":      # ya estaba en el piso
		k.t = maxf(k.t, secs)
		k.vel = maxf(k.vel, minf(push.length() * 0.5, 5.0))
		if k.h.current == "u_up":
			k.h.play("u_knock", 1.0, 0.1)
		return
	_release(k)
	k.state = "down"
	k.t = secs
	k.vel = minf(push.length(), 9.0)
	if push.length() > 4.0 and Caida.en(k.h, push.limit_length(9.0), 1.1):
		k.vel = 0.0
	else:
		k.yaw = atan2(push.x, push.z)
	k.h.play("u_knock", 1.0, 0.1)


func panic(p: Vector3, r: float) -> void:
	for k in folk:
		if k.used and k.state not in ["flee", "down"] and k.pos.distance_to(p) < r:
			_flee(k, k.pos - p)
			_resume(k)                     # por la vereda, para el lado que se aleja
			if k.goal.distance_to(p) < k.pos.distance_to(p):
				k.dir = -k.dir
				if k.prev >= 0:
					var i := k.i
					k.i = k.prev
					k.prev = i
				_resume(k)


## Persona con la que se puede hablar.
func near(p: Vector3, r := 1.9) -> Walk:
	var best: Walk = null
	for k in folk:
		if k.used and k.state in ["walk", "wait", "sit", "talk", "phone"] and k.pos.distance_to(p) < r:
			r = k.pos.distance_to(p)
			best = k
	return best


## Cuanto hay que correrse para no quedar metido adentro de alguien: vector que aleja, tan largo como lo que se pisan.
func aparta(p: Vector3) -> Vector3:
	var s := Vector3.ZERO
	for k in folk:
		if not k.used or absf(k.pos.y - p.y) > 1.2: continue
		var d := Vector3(p.x - k.pos.x, 0, p.z - k.pos.z)
		var l := d.length()
		if l < 0.52 and l > 0.01:
			s += d / l * (0.52 - l)
	return s


func obstacles(out: Array, p: Vector3) -> void:
	for k in folk:
		if k.used and k.state in ["cross", "flee", "down"] and k.pos.distance_to(p) < 80.0:
			out.append([k.pos, 0.7, 0.4])

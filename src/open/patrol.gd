class_name Patrol
extends Node3D
## Patrullero: sigue las calles hasta el buscado y, cuando lo tiene cerca, lo encara y lo empuja. Se maneja por cuentas
## (sin fisica de vehiculo): dobla como un auto, siente paredes con rayos y reparte los golpes segun el peso.

const MASS := 1650.0
const TURN := 5.6               ## radio de giro minimo

var world: OpenWorld
var heat: Heat
var car: VehicleVisual
var on := false
var v := 0.0
var yaw := 0.0
var slide := Vector3.ZERO        ## velocidad que le dejo un golpe
var spin := 0.0
var top := 26.0
var goal := Vector3.INF
var parked := false              ## frenado con los policias abajo
var crew := 1
var hp := 260.0
var wreck := false               ## estallo
var empty := false               ## se quedo sin nadie que lo maneje
var _idle := 0.0
var stuck := 0.0
var back := 0.0
var far_t := 0.0
var cd := 0.0
var _route := PackedVector3Array()
var _route_t := 0.0
var _y := 0.0
var _pitch := 0.0
var _body: AnimatableBody3D
var _siren: AudioStreamPlayer3D
var _lamp: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _light: OmniLight3D
var _n := 0
var _wall := INF
var _dodge := 0.0
var box := {}                    ## mismo formato que un auto del transito, para medir contactos


func setup(w: OpenWorld, h: Heat, i: int) -> void:
	world = w
	heat = h
	_n = i
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	car = VehicleVisual.new()
	add_child(car)
	var cfg := VehicleRegistry.config("patrulla")
	car.setup(cfg, {})
	car.seat_driver(Human.create(Extras.cop_look(i), true))
	box = {"xf": Transform3D.IDENTITY, "len": cfg.size.z, "w": cfg.size.x, "h": cfg.size.y, "v": 0.0}
	_body = AnimatableBody3D.new()
	_body.collision_layer = 2
	_body.collision_mask = 0
	_body.sync_to_physics = false
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = cfg.size * Vector3(1, 0.9, 1)
	s.shape = b
	s.position.y = cfg.size.y * 0.5 + 0.1
	_body.add_child(s)
	add_child(_body)
	_siren = AudioStreamPlayer3D.new()
	_siren.stream = AudioManager.sound("sirena", true)
	_siren.unit_size = 9.0
	_siren.max_distance = 160.0
	_siren.volume_db = -7.0
	_siren.bus = "FX"
	add_child(_siren)
	for k in 2:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = preload("res://assets/textures/glow.png")
		m.albedo_color = Color(1.0, 0.10, 0.10)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 1.5
		mi.mesh = q
		mi.material_override = m
		mi.layers = 4
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(-0.42 if k == 0 else 0.42, cfg.size.y - 0.08, 0.1)
		add_child(mi)
		_lamp.append(mi)
		_mats.append(m)
	if GraphicsSettings.level > 0:
		_light = OmniLight3D.new()
		_light.omni_range = 11.0
		_light.light_color = Color(1.0, 0.12, 0.10)
		_light.position = Vector3(0, cfg.size.y + 0.8, 0)
		_light.shadow_enabled = false
		add_child(_light)
	off()


func off() -> void:
	on = false
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	_siren.stop()
	position = Vector3(0, -400, 0)
	box.xf = global_transform


func appear(xf: Transform3D) -> void:
	on = true
	hp = 260.0
	wreck = false
	empty = false
	_idle = 0.0
	_char(false)
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	position = xf.origin
	yaw = xf.basis.get_euler().y
	_y = position.y
	rotation = Vector3(0, yaw, 0)
	v = 9.0
	slide = Vector3.ZERO
	spin = 0.0
	parked = false
	stuck = 0.0
	back = 0.0
	far_t = 0.0
	crew = 1
	_route = PackedVector3Array()
	_route_t = 0.0
	_siren.play(randf() * 2.0)


func dead() -> bool: return wreck or empty


## Estalla: queda la carroceria quemada en la calle.
func blow() -> void:
	wreck = true
	parked = true
	v = 0.0
	_siren.stop()
	_char(true)
	world.heat.crime("kill_cop" if crew > 0 else "cop", position)
	crew = 0


func _char(burnt: bool) -> void:
	for m: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if burnt:
			m.set_meta("own", m.material_override)
			m.material_override = _coal()
		elif m.has_meta("own"):
			m.material_override = m.get_meta("own")
			m.remove_meta("own")
	for m in _lamp:
		m.visible = not burnt
	if _light:
		_light.visible = not burnt
	if burnt and is_instance_valid(car.driver):
		car.driver.visible = false
	elif is_instance_valid(car.driver):
		car.driver.visible = true


static var _black: StandardMaterial3D
static func _coal() -> StandardMaterial3D:
	if _black == null:
		_black = StandardMaterial3D.new()
		_black.albedo_color = Color(0.03, 0.03, 0.033)
		_black.roughness = 0.95
	return _black


func _physics_process(dt: float) -> void:
	cd -= dt
	far_t += dt
	if dead():
		_idle += dt
		parked = true
		if _idle > 3.0:
			_siren.stop()
	if not wreck:
		_blink()
	var f := -Basis(Vector3.UP, yaw).z
	var want := 0.0
	var steer := 0.0
	if not parked and goal.is_finite():
		var p := _aim(dt)
		var to := (p - position) * Vector3(1, 0, 1)
		var err := wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
		steer = clampf(err * 2.2, -1.0, 1.0)
		var left := (goal - position).length()
		want = top * clampf(1.15 - absf(err) * 0.95, 0.22, 1.0)
		if left < 9.0 and not heat.ram:
			want = 0.0
		_feel(f)
		if _wall < 6.0 + v * 0.5:
			want = minf(want, maxf(2.5, _wall * 1.1 - 1.5))
			steer = clampf(steer + _dodge, -1.0, 1.0)
		if back > 0.0:
			back -= dt
			want = -5.0
			steer = -steer
		elif absf(v) < 0.8 and want > 1.0:
			stuck += dt
			if stuck > 1.4:
				back = 1.3
				stuck = 0.4
		elif v > 3.0:
			stuck = 0.0
	v = move_toward(v, want, dt * (13.0 if want < v else 7.5 * clampf(1.2 - v / 50.0, 0.3, 1.0)))
	var rate := v / maxf(TURN, v * v / 11.0) * steer
	spin = move_toward(spin, 0.0, dt * 3.0)
	yaw += (rate + spin) * dt
	slide = slide.move_toward(Vector3.ZERO, dt * 8.0)
	position += (f * v + slide) * dt
	_ground(dt)
	rotation = Vector3(_pitch, yaw, 0)
	car.turn_wheels(v, dt)
	box.xf = global_transform
	box.v = v
	_hits(dt)


## Punto al que apunta: de lejos sigue el camino por las calles, de cerca va directo.
func _aim(dt: float) -> Vector3:
	var d := position.distance_to(goal)
	_route_t -= dt
	if d < 26.0 and _clear(goal):
		_route = PackedVector3Array()
		return goal
	if _route_t <= 0.0:
		_route_t = 2.6 + _n * 0.3
		_route = world.find_route(position, goal)
	if _route.size() < 2:
		return goal
	# tramo mas cercano y, desde ahi, unos metros adelante
	var best := 0
	var at := _route[0]
	var bd := INF
	for i in _route.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(position, _route[i], _route[i + 1])
		var e := q.distance_squared_to(position)
		if e < bd:
			bd = e
			best = i
			at = q
	var left := 6.0 + v * 0.55
	for i in range(best, _route.size() - 1):
		var s := at.distance_to(_route[i + 1])
		if s >= left:
			return at.move_toward(_route[i + 1], left) + _lane(_route[i], _route[i + 1])
		left -= s
		at = _route[i + 1]
	return at


func _lane(a: Vector3, b: Vector3) -> Vector3:
	var f := ((b - a) * Vector3(1, 0, 1)).normalized()
	return Vector3(-f.z, 0, f.x) * (_off + (0.4 if _n == 0 else -0.4))


var _off := 0.0
func _clear(p: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position + Vector3.UP, p + Vector3.UP, 1)).is_empty()


## Paredes y autos adelante.
func _feel(f: Vector3) -> void:
	if (Engine.get_physics_frames() + _n) % 3:
		return
	var sp := get_world_3d().direct_space_state
	var o := position + Vector3.UP * 0.8
	var r := Vector3(-f.z, 0, f.x)
	var reach := 6.0 + absf(v) * 0.8
	var d := [reach, reach, reach]
	for k in 3:
		var dir := (f + r * float([-0.32, 0.0, 0.32][k])).normalized()
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o + r * float([-0.8, 0.0, 0.8][k]), o + dir * reach, 1))
		if not hit.is_empty() and hit.normal.y < 0.6:
			d[k] = hit.position.distance_to(o)
	_wall = minf(d[1], minf(d[0], d[2]) * 1.3)
	_dodge = 0.0 if d[0] == d[2] else (0.7 if d[0] > d[2] else -0.7)      # mas lugar a la izquierda: dobla para alla (yaw crece)
	# el transito de adelante: se corre para pasarlo
	_off = move_toward(_off, 0.0, 0.25)
	for l: Array in [world.traffic.list, world.via.traffic.list]:
		for c: Dictionary in l:
			var q: Vector3 = c.xf.origin - position
			if absf(q.x) > 24.0 or absf(q.z) > 24.0:
				continue
			var al := q.dot(f)
			var side := q.dot(r)
			if al > 2.0 and al < 10.0 + v * 0.6 and absf(side) < 2.4:
				_off = clampf(_off + (-0.9 if side > 0.0 else 0.9), -3.4, 3.4)


func _ground(dt: float) -> void:
	if (Engine.get_physics_frames() + _n) % 2 == 0:
		var sp := get_world_3d().direct_space_state
		var f := -Basis(Vector3.UP, yaw).z
		var a := sp.intersect_ray(PhysicsRayQueryParameters3D.create(position + f * 1.4 + Vector3.UP * 1.6, position + f * 1.4 + Vector3.DOWN * 4.0, 1))
		var b := sp.intersect_ray(PhysicsRayQueryParameters3D.create(position - f * 1.4 + Vector3.UP * 1.6, position - f * 1.4 + Vector3.DOWN * 4.0, 1))
		if not a.is_empty() and not b.is_empty():
			_y = (a.position.y + b.position.y) * 0.5
			_pitch = lerpf(_pitch, atan2(a.position.y - b.position.y, 2.8), 0.25)
		elif a.is_empty() and b.is_empty():      # lejos: el piso todavia no esta armado
			_y = RoadRival.height(position, position.y)
	position.y = lerpf(position.y, _y, 1.0 - exp(-dt * 14.0))


## Golpes con el auto del jugador, con el transito y con paredes.
func _hits(_dt: float) -> void:
	var vel := -Basis(Vector3.UP, yaw).z * v + slide
	var car_: Vehicle = world.fleet.driving
	if car_ and car_.global_position.distance_squared_to(position) < 64.0:
		if not car_.get_collision_exceptions().has(_body):
			car_.add_collision_exception_with(_body)
		var o := {"xf": car_.global_transform, "len": car_.config.size.z, "w": car_.config.size.x, "h": car_.config.size.y, "v": 0.0}
		var k := Crash.touch(box, o)
		if not k.is_empty():
			var n: Vector3 = k[1]
			position -= n * float(k[2]) * 0.6
			var rel := (vel - car_.linear_velocity).dot(n)
			var m: float = car_.mass
			if rel > 0.2:
				var j := rel * 1.15 / (1.0 / MASS + 1.0 / m)
				car_.apply_impulse(n * j, (k[0] as Vector3) - car_.global_position)
				hit(-n * j / MASS, k[0])
				if cd <= 0.0 and rel > 1.5:
					cd = 0.4
					_noise(k[0], rel)
					if car_.linear_velocity.length() > absf(v) * 0.8 and heat.stars == 0 or rel > 7.0 and car_.linear_velocity.length() > absf(v):
						heat.crime("ram", position)
			elif float(k[2]) > 0.05:
				car_.apply_central_impulse(n * m * minf(float(k[2]) * 1.5, 0.6))
	for l: Array in [world.traffic.list, world.via.traffic.list]:
		for c: Dictionary in l:
			if c.xf.origin.distance_squared_to(position) < 60.0 and not c.has("gone"):
				var k := Crash.touch(box, c)
				if not k.is_empty():
					var n: Vector3 = k[1]
					var vc: Vector3 = c.free.v if c.has("free") else -c.xf.basis.z * float(c.v)
					var rel := (vel - vc).dot(n)
					position -= n * float(k[2]) * 0.4
					if rel > 0.6:
						world.traffic.crash.push(c, n * rel * 0.85, k[0]) if l == world.traffic.list else world.via.traffic.crash.push(c, n * rel * 0.85, k[0])
						hit(-n * rel * 0.35, k[0])
						_noise(k[0], rel)
	if _wall < 2.6 and v > 1.0:
		if v > 5.0:
			_noise(position - Basis(Vector3.UP, yaw).z * 2.3, v * 0.6)
		v = minf(v, 1.0)


func hit(dv: Vector3, at: Vector3) -> void:
	slide = (slide + dv * Vector3(1, 0, 1)).limit_length(18.0)
	spin = clampf(spin + (at - position).cross(dv).y * 0.12, -2.4, 2.4)
	if dv.length() > 5.0:
		v *= 0.35


func _noise(at: Vector3, s: float) -> void:
	AudioManager.at(world, "crash_%d" % clampi(int(s / 4.0), 0, 2), at, clampf(-8.0 + s, -8.0, 3.0), randf_range(0.9, 1.1), 80.0)
	world.fx.sparks(at + Vector3.UP * 0.5, clampf(s / 7.0, 0.3, 1.4))


func _blink() -> void:
	var t := fposmod(Time.get_ticks_msec() * 0.001 * 2.6 + _n * 0.3, 1.0)
	for k in 2:
		var a := 1.0 if (t < 0.5) == (k == 0) else 0.12
		_mats[k].albedo_color = Color(1.0, 0.13, 0.12) * (0.4 + a * 1.4)
	if _light:
		_light.light_energy = (2.4 if world.sky.dark() else 0.7) * (0.35 + 0.65 * absf(sin(t * TAU)))
		_light.visible = position.distance_to(world.focus()) < 60.0

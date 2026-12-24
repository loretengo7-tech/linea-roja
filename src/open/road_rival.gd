class_name RoadRival
extends Node3D
## Corredor que cruza el mundo por la calle: sigue el camino del GPS por su mano, frena en las curvas y esquiva autos.
## Se mueve por cuentas (no gasta fisica de vehiculo) y lleva un cuerpo solido para que no se lo pueda atravesar.

const BRAKE := 9.0
const LAT := 7.5                 ## agarre: aceleracion lateral que se permite

var world: OpenWorld
var who := ""
var model := ""
var skill := 0.85
var u := 0.0
var v := 0.0
var line := {}                    ## recorrido {pts, len} (ver ShibGraph._even)
var running := false
var finished := false
var finish_t := 0.0
var car: VehicleVisual
var _caps := PackedFloat32Array()  ## velocidad maxima en cada metro par
var _side := 0.0                  ## corrimiento por esquivar
var _want := 0.0
var _body: AnimatableBody3D
var _y := 0.0
var _slow := 0.0
var _voice: AudioStreamPlayer3D


func setup(w: OpenWorld, who_: String, look: Dictionary, model_: String, skill_: float, paint: String) -> void:
	world = w
	who = who_
	model = model_
	skill = skill_
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	car = VehicleVisual.new()
	add_child(car)
	var cfg := VehicleRegistry.config(model)
	car.setup(cfg, {"paint": paint} if paint != "" else {})
	var h := Human.create(look, true)
	car.seat_driver(h)
	if cfg.two_wheels:
		h.wear_helmet(Color(0.55, 0.05, 0.06))
	_body = AnimatableBody3D.new()
	_body.collision_layer = 2
	_body.collision_mask = 0
	_body.sync_to_physics = false
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = cfg.size
	s.shape = b
	s.position.y = cfg.size.y * 0.5 + 0.1
	_body.add_child(s)
	add_child(_body)
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = AudioManager.sound("engine_i6_2600_on", true)
	_voice.unit_size = 8.0
	_voice.max_distance = 90.0
	_voice.bus = "FX"
	add_child(_voice)


## Arma el recorrido desde el camino del GPS: carril derecho en la ciudad y la isla, izquierdo en los barrios.
func aim(route: PackedVector3Array, grid := 0.0) -> void:
	line = lane(route)
	_caps = PackedFloat32Array()
	var n := int(line.len / 2.0) + 1
	for i in n:
		var a := ShibGraph.along(line, i * 2.0 - 4.0).basis.z
		var b := ShibGraph.along(line, i * 2.0 + 4.0).basis.z
		var bend := a.angle_to(b)
		var top := lerpf(30.0, 47.0, clampf(skill, 0.0, 1.0))
		_caps.append(minf(top, sqrt(LAT * lerpf(0.75, 1.15, skill) * 8.0 / maxf(bend, 0.001))))
	for i in range(n - 2, -1, -1):      # frena con tiempo para cada curva
		_caps[i] = minf(_caps[i], sqrt(_caps[i + 1] * _caps[i + 1] + 2.0 * BRAKE * 2.0))
	u = 3.0
	v = 0.0
	_side = grid
	_want = grid
	_pose(0.0, true)


static func lane(route: PackedVector3Array) -> Dictionary:
	var o := PackedVector3Array()
	for i in route.size():
		var p := route[i]
		if not o.is_empty() and o[o.size() - 1].distance_squared_to(p) < 0.25:
			continue
		o.append(p)
	var e := ShibGraph._even(o)
	# Cada punto al carril que le toca segun donde esta
	var q := PackedVector3Array()
	var n := int(e.len / 4.0)
	for i in n + 1:
		var t: Transform3D = ShibGraph.along(e, i * 4.0)
		var p := t.origin
		var f := (ShibGraph.along(e, i * 4.0 + 3.0).origin - ShibGraph.along(e, i * 4.0 - 3.0).origin) * Vector3(1, 0, 1)
		f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD
		var r := Vector3(-f.z, 0, f.x)
		var s := 2.45
		if ShibuyaPlan.here(p) and not ViaPlan.on(p):
			s = -1.9
		elif ViaPlan.on(p):
			var g := ViaPlan.near(p)
			s = 4.4 if not g.is_empty() and g.id == "puente" else 0.0
		q.append(p + r * s)
	for k in 3:
		var c := q.duplicate()
		for i in range(1, q.size() - 1):
			c[i] = (q[i - 1] + q[i] * 2.0 + q[i + 1]) * 0.25
		q = c
	return ShibGraph._even(q)


func left() -> float: return maxf(0.0, line.len - u)


## `gap`: metros que le lleva al jugador (positivo si va adelante): espera un poco o aprieta, para que siempre haya carrera.
func drive(dt: float, gap: float, fast := 1.0) -> void:
	if finished or not running:
		return
	var cap := _caps[clampi(int(u / 2.0), 0, _caps.size() - 1)]
	cap *= clampf(1.0 - gap / 900.0, 0.80, 1.16) * fast
	_look_ahead()
	if _slow > 0.0:
		cap = minf(cap, _slow)
	var acc := lerpf(4.2, 6.6, skill) * clampf(1.15 - v / 60.0, 0.25, 1.0)
	v = minf(v + acc * dt, cap) if v < cap else maxf(v - BRAKE * dt, cap)
	u += v * dt
	if u >= line.len - 2.0:
		finished = true
		running = false
	_side = move_toward(_side, _want, dt * 3.4)
	_pose(dt)


## Esquiva lo que tenga adelante: autos, y el del jugador.
func _look_ahead() -> void:
	_want = 0.0
	_slow = 0.0
	var f := global_basis.z
	var r := Vector3(-f.z, 0, f.x)
	var near := INF
	var lists: Array = [world.traffic.list, world.via.traffic.list]
	var hits: Array = []
	for l: Array in lists:
		for c: Dictionary in l:
			hits.append([c.xf.origin, c.v])
	if world.fleet.driving:
		hits.append([world.fleet.driving.global_position, world.fleet.driving.speed])
	for h: Array in hits:
		var d: Vector3 = h[0] - global_position
		if absf(d.y) > 4.0:
			continue
		var al := d.dot(f)
		var la := d.dot(r)
		if al < 2.0 or al > 14.0 + v * 1.1 or absf(la) > 2.3 or al > near:
			continue
		near = al
		var way := -1.0 if ViaPlan.on(global_position) or not ShibuyaPlan.here(global_position) else 1.0
		_want = 2.9 * way
		if al < 9.0 and absf(la) < 1.7:
			_slow = maxf(3.0, float(h[1]) * 0.9)


func _pose(dt: float, snap := false) -> void:
	var t: Transform3D = ShibGraph.along(line, u)
	var ahead: Transform3D = ShibGraph.along(line, minf(u + 5.0, line.len))
	var f := (ahead.origin - t.origin) * Vector3(1, 0, 1)
	f = f.normalized() if f.length() > 0.5 else global_basis.z
	var p := t.origin + Vector3(-f.z, 0, f.x) * _side
	var y := height(p, _y if not snap else t.origin.y)
	_y = y if snap else lerpf(_y, y, 1.0 - exp(-dt * 12.0))
	p.y = _y
	var y2 := height(p + f * 3.0, _y)
	var n := (Vector3(f.x, clampf((y2 - y) / 3.0, -0.4, 0.4), f.z)).normalized()
	var b := Basis.looking_at(n, Vector3.UP, true)
	if not snap:
		b = Basis(global_basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1.0 - exp(-dt * 9.0)))
	global_transform = Transform3D(b, p)
	car.basis = Basis(Vector3.UP, PI)
	_body.global_transform = global_transform
	if dt > 0.0:
		car.turn_wheels(v, dt)
		var near := world.focus().distance_squared_to(p) < 160000.0
		visible = near
		var dark: bool = world.sky.dark() or world.tunnel
		if car.headlights_on != dark:
			car.set_headlights(dark, false)
		if _voice.stream and near:
			if not _voice.playing:
				_voice.play()
			_voice.pitch_scale = clampf(0.6 + fmod(v, 15.0) / 22.0 + v / 90.0, 0.5, 1.9)
		elif _voice.playing:
			_voice.stop()


## Altura de la calzada: la que se pisa si esta cargada cerca, y si no la del plano.
static func height(p: Vector3, near_y: float) -> float:
	var g := ViaPlan.near(p)
	if not g.is_empty() and not g.past and g.d < float(g.half) + 3.0 and absf(g.y - near_y) < 5.0:
		return g.y + 0.02
	if ViaPlan.on_isle(p):
		return ViaPlan.IY + 0.02
	if ShibuyaPlan.here(p):
		return ShibuyaPlan.of(p).height(p.x, p.z) + 0.02
	return maxf(Terrain.height(p.x, p.z), 0.0) + 0.02 if not CityPlan.in_city(p) else 0.02

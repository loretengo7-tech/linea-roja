class_name WorldCamera
extends Camera3D
## Camara del mundo a pie: tercera persona cercana y lejana, primera persona, libre (fotos y decoracion) y conversacion.
## Al manejar toma el control RaceCamera.

enum Mode { NEAR, FAR, FIRST, FREE, TALK }
const NAMES := ["Cámara cercana", "Cámara lejana", "Primera persona"]

var mode := Mode.NEAR
var target: Walker
var yaw := 0.0
var pitch := -0.16
var roll := 0.0
var sway := 0.0
var free_pos := Vector3.ZERO
var free_speed := 6.0
var free_move := Vector3.ZERO           ## x derecha, y arriba, z adelante
var talk_with: Node3D
var indoor := false
var nave := Basis.IDENTITY               ## el avion en el que se viaja: la vista se inclina con el
var ride := 0.0                        ## distancia extra al viajar en el auto de otro
var base_fov := 62.0
var limit := AABB()                     ## encierra la camara libre (decoracion)
var _dist := 3.0
var _pos := Vector3.ZERO
var _shift := 0.45
var _ready_pos := false
var _q := PhysicsRayQueryParameters3D.new()
var _ball := SphereShape3D.new()
var _keep := 0
var pan := 0.0                          ## giro extra para correr al personaje a la mitad libre de la pantalla (guardarropa)
var _pan := 0.0
var aim := 0.0                          ## 1 apuntando: se acerca sobre el hombro
var zoom := 44.0
var _aim := 0.0
var temblor := 0.0                      ## 0 a 1: sacudida de la mano por un golpe o una explosion; se va sola
var _tt := 0.0
var _ruido: FastNoiseLite
var kick := 0.0                         ## hundimiento al caer: vuelve solo


func _init_params() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.06
	far = 7000.0
	process_priority = 10


func _ready() -> void:
	_init_params()
	_ball.radius = 0.16
	fov = base_fov


var _set := {}                ## encuadre fijo (ducha, baño): {at, to, t}

## Encuadre fijo que muestra a alguien entero en un cuarto chico: busca el lugar libre con mejor vista. `face_yaw` es hacia donde mira.
func stage(feet: Vector3, face_yaw: float, sitting := false) -> void:
	_set = {}
	var body := feet + Vector3.UP * (0.62 if sitting else 0.92)
	var head := feet + Vector3.UP * (1.05 if sitting else 1.55)
	var space := get_world_3d().direct_space_state
	var top := 0.35
	for i in 24:
		var a := face_yaw + PI + (i / 2 + i % 2) * (1.0 if i % 2 == 0 else -1.0) * PI / 12.0      # primero de frente
		for dist: float in [2.7, 2.3, 1.9, 1.5, 1.2]:
			for up: float in [1.75, 1.45, 2.05]:
				var at := feet + Vector3(sin(a), 0, cos(a)) * dist + Vector3.UP * up
				var seen := 0.0
				var inside := PhysicsPointQueryParameters3D.new()
				inside.position = at
				inside.collision_mask = 3
				if not space.intersect_point(inside, 1).is_empty():
					continue
				for q: Vector3 in [head, body]:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, q, 3))
					if hit.is_empty() or Vector2(hit.position.x - feet.x, hit.position.z - feet.z).length() < (0.28 if sitting else 0.75):      # lo que lo rodea es la propia ducha
						seen += 0.5
				if seen < 1.0 or not _clear(at):
					continue
				var fwd := body - at      # espiar por una puerta no vale: tiene que verse el cuerpo entero, tambien los costados
				fwd.y = 0.0
				var side := fwd.normalized().cross(Vector3.UP)
				var open := true
				var wide := 1.0
				for q: Vector3 in [body + side * 0.42, body - side * 0.42, body + side * 0.8 - fwd * 0.35, body - side * 0.8 - fwd * 0.35]:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, q, 3))
					if not hit.is_empty() and hit.position.distance_to(at) < q.distance_to(at) * (0.72 if sitting else 0.55):
						if q.distance_to(body) > 0.6:      # solo el borde del cuadro: vale, pero menos
							wide -= 0.5
							continue
						open = false
						break
				if not open:
					continue
				var sc := seen + wide + dist * 0.35 - absf(up - 1.75) * 0.3 - absf(angle_difference(a, face_yaw + PI)) * 0.12
				if sc > top:
					top = sc
					_set = {"at": at, "to": body + Vector3.UP * 0.1, "feet": feet}


func _clear(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _ball
	q.collision_mask = 3
	q.transform = Transform3D(Basis.IDENTITY, p)
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func unstage() -> void:
	if not _set.is_empty():
		_set = {}
		_ready_pos = false


func drag(d: Vector2) -> void:
	if not _set.is_empty():
		if d.length() < 6.0:
			return
		unstage()
	var k: float = 0.0042 * float(SaveSystem.setting("look_sens")) * clampf(fov / base_fov, 0.3, 1.0)
	yaw = wrapf(yaw - d.x * k, -PI, PI)
	pitch = clampf(pitch - d.y * k * (-1.0 if SaveSystem.setting("invert_look") else 1.0), -1.35, 1.25 if mode in [Mode.FIRST, Mode.FREE] else 0.75)


func next() -> void:
	set_mode((mode + 1) % 3 if mode <= Mode.FIRST else Mode.NEAR)


func _init() -> void: cull_mask = 0xFFFFF & ~Mirrors.BODY


func set_mode(m: int) -> void:
	if m >= Mode.FREE and mode < Mode.FREE:
		_keep = mode
	mode = m as Mode
	if target:
		target.first_person = mode == Mode.FIRST
	fov = base_fov
	if mode == Mode.FREE:
		free_pos = global_position


func back() -> void: set_mode(_keep)


func snap() -> void: _ready_pos = false


## Se pone delante del personaje, del lado con mas lugar (el pedido es `toward`), y lo deja mirando a camara.
func face(toward: float) -> void:
	if mode != Mode.NEAR:
		set_mode(Mode.NEAR)
	var piv := target.global_position + Vector3.UP * 1.5
	var best := toward
	var top := -INF
	for a: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.2, -2.2, PI]:
		var free := _cast(piv, Basis(Vector3.UP, toward + a).z * 2.0) * 2.0
		var sc := minf(free, 1.8) - absf(a) * 0.12
		if sc > top + 0.01:
			top = sc
			best = toward + a
	yaw = wrapf(best, -PI, PI)
	pitch = -0.22
	target.facing = wrapf(best + PI, -PI, PI)
	_ready_pos = false


func behind() -> void:
	yaw = target.facing
	pitch = -0.16
	_ready_pos = false


## Sacudida: ruido suave en giro y corrimiento, al cuadrado para que los golpes chicos casi no se noten. Se aplica al final, nunca se acumula.
func _process(dt: float) -> void:
	_sigue(dt)
	if temblor <= 0.0:
		return
	temblor = maxf(0.0, temblor - dt * 1.5)
	if target == null or not current or mode > Mode.FIRST:
		return
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_ruido.frequency = 1.0
		_ruido.fractal_type = FastNoiseLite.FRACTAL_NONE
	_tt += dt * 11.0
	var k := temblor * temblor * (0.45 if mode == Mode.FIRST else 1.0)
	var n := func(i: float) -> float: return _ruido.get_noise_2d(_tt, i * 37.0)
	global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(n.call(1.0) * 0.045, n.call(2.0) * 0.04, n.call(3.0) * 0.05) * k), Vector3(n.call(4.0), n.call(5.0), 0.0) * 0.06 * k)


func _sigue(dt: float) -> void:
	if target == null or not current:
		return
	var b := Basis.from_euler(Vector3(pitch, yaw, roll))
	target.view_yaw = yaw
	target.view_pitch = pitch
	_aim = lerpf(_aim, aim, 1.0 - exp(-dt * 11.0))
	if mode == Mode.FREE:
		var v := b * Vector3(free_move.x, 0, -free_move.z) + Vector3.UP * free_move.y
		free_pos += v * free_speed * dt
		if limit.has_volume():
			free_pos = free_pos.clamp(limit.position, limit.end)
		global_transform = Transform3D(b, free_pos)
		return
	if not _set.is_empty():
		if mode > Mode.FIRST or Vector2(target.global_position.x - _set.feet.x, target.global_position.z - _set.feet.z).length() > 0.8:
			unstage()
		else:
			global_position = _set.at
			look_at(_set.to, Vector3.UP)
			fov = lerpf(fov, 56.0, 1.0 - exp(-dt * 8.0))
			yaw = global_rotation.y
			pitch = global_rotation.x
			target.human.visible = true
			return
	var t := target.get_global_transform_interpolated().origin
	if mode == Mode.TALK and is_instance_valid(talk_with):
		var o := talk_with.global_position
		var mid := (t + o) * 0.5 + Vector3.UP * 1.45
		var side := (o - t).cross(Vector3.UP).normalized()
		var want := t + Vector3.UP * 1.62 + side * 0.55 - (o - t).normalized() * 0.75
		_pos = _pos.lerp(want, 1.0 - exp(-dt * 5.0))
		global_position = _pos
		look_at(mid.lerp(o + Vector3.UP * 1.5, 0.75), Vector3.UP)
		fov = lerpf(fov, 46.0, 1.0 - exp(-dt * 4.0))
		return
	var h := 1.05 if target.crouched else 1.5
	if target.mode == Walker.Mode.SWIM:
		h = 1.5
	if mode == Mode.FIRST:
		if nave != Basis.IDENTITY:      # el cuerpo va sujeto a la cabina: lo que se inclina es el horizonte
			b = nave * Basis(Vector3.UP, -nave.get_euler().y) * b
		global_transform = Transform3D(b, t + Vector3.UP * (h + 0.12) - Basis(Vector3.UP, yaw).z * (0.08 if nave == Basis.IDENTITY else 0.0))
		fov = lerpf(fov, lerpf(base_fov + 8.0, zoom, _aim), 1.0 - exp(-dt * 6.0))
		_ready_pos = false
		return
	var far_ := mode == Mode.FAR
	var want_d := (3.9 if far_ else 2.35) if not indoor else (2.5 if far_ else 1.75)
	want_d += clampf(target.speed - 3.0, 0.0, 3.0) * 0.12
	want_d = lerpf(want_d, 1.35, _aim)
	if target.flying:
		want_d += 1.6
	if ride > 0.0:
		want_d = ride
	kick = lerpf(kick, 0.0, 1.0 - exp(-dt * 7.0))
	var piv := t + Vector3.UP * (h - kick)
	var sh := lerpf(0.42 if not far_ else 0.25, 0.62, _aim)
	if not _ready_pos:
		_pos = piv
		_dist = want_d
	_pos = Vector3(piv.x, lerpf(_pos.y, piv.y, 1.0 - exp(-dt * 14.0)), piv.z)
	_ready_pos = true
	var free := _cast(_pos, b * Vector3(sh, 0, 0))
	var from := _pos + b * Vector3(sh * free, 0, 0)
	var arm := b * Vector3(0, 0.05, 1.0)
	var k := _cast(from, arm * want_d)
	var d := maxf(want_d * k, 0.25)
	_dist = d if d < _dist else lerpf(_dist, d, 1.0 - exp(-dt * 4.5))
	_pan = lerpf(_pan, pan, 1.0 - exp(-dt * 7.0))
	global_transform = Transform3D(Basis(Vector3.UP, _pan) * b, from + arm * _dist)
	target.human.visible = _dist > 0.6 and target.mode != Walker.Mode.HIDDEN
	fov = lerpf(fov, lerpf(base_fov + clampf(target.speed - 3.5, 0.0, 3.0) * 1.8, zoom, _aim), 1.0 - exp(-dt * (4.0 if _aim < 0.02 else 11.0)))
	h_offset = 0.0
	v_offset = 0.0


## Fraccion libre del recorrido de una esfera.
func _cast(from: Vector3, motion: Vector3) -> float:
	var p := PhysicsShapeQueryParameters3D.new()
	p.shape = _ball
	p.collision_mask = 1 | 2
	p.transform = Transform3D(Basis.IDENTITY, from)
	p.motion = motion
	var r := get_world_3d().direct_space_state.cast_motion(p)
	return r[0] if r.size() > 0 else 1.0

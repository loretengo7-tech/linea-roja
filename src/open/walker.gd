class_name Walker
extends CharacterBody3D
## Jugador a pie: caminar, correr, esprintar, saltar, agacharse, nadar, sentarse, acostarse, caidas y escalones.
## Entradas: `move` (x derecha, y adelante, -1..1) relativo a `view_yaw`. No conoce la interfaz.

signal landed(speed: float)
signal stepped(surface: String)
signal dusty(k: float)          ## levanta polvo (o agua si llovio): salto, caida, derrape

enum Mode { FOOT, SWIM, POSE, HIDDEN }
const WALK := 1.55
const RUN := 4.3
const SPRINT := 7.2
const STEP_H := 0.36
const FALL_SAFE := 7.5
const DESPLOMA := 10.5            ## m/s: unos cuatro metros y medio

var mode := Mode.FOOT
var human: Human
var move := Vector2.ZERO           ## x derecha, y adelante
var sprint := false
var crouched := false
var want_jump := false
var view_yaw := 0.0
var view_pitch := 0.0
var mirrored := false:           ## un espejo lo refleja: en primera persona el cuerpo sigue ahi, en su propia capa
	set(v):
		mirrored = v
		if human:
			human.visible = (not first_person or v) and mode != Mode.HIDDEN
var first_person := false:
	set(v):
		first_person = v
		if human:
			human.visible = (not v or mirrored) and mode != Mode.HIDDEN
var locked := false              ## la interfaz o una animacion retienen al jugador
var loaded := false              ## lleva un paquete
var speed := 0.0
var water := -1000.0             ## altura de la superficie del agua en el lugar
var ground: Object
var surface := "asphalt"
var ocio := ""                   ## gesto que hace solo cuando se lo deja quieto (Ocio)
var stance := ""                 ## que hace quieto (mirar el telefono, acunar...) en vez de esperar
var hand_in_hand := false        ## alguien va de la mano: se camina a paso de dos
var pull := Vector3.ZERO         ## hacia donde tira quien va de la mano
var facing := 0.0
var _shape: CollisionShape3D
var _caps: CapsuleShape3D
var _air := 0.0
var _fall := 0.0
var _stride := 0.0
var _act_t := 0.0
var _act_done := Callable()
var _visual_y := 0.0
var _mv := ""                    ## movimiento de una sola vez en curso (PoseMove.ONCE)
var _mv_t := 0.0
var _buf := 0.0                  ## el salto se recuerda un instante: apretarlo justo antes de tocar el piso vale
var _lean := Vector2.ZERO        ## x hacia adelante, y hacia adentro de la curva
var _yaw0 := 0.0
var _v0 := 0.0
var _pushed := false
var gente := Callable()          ## (lugar) -> cuanto correrse de los demas
var strafe := false              ## apuntando: el cuerpo mira a donde mira la camara
var flying := false
var boost := 0.0                 ## salto de un poder: velocidad hacia arriba en el proximo paso
var soft := false                ## la proxima caida no duele (salto con poderes, vuelo)
var swift := 1.0                 ## multiplicador de velocidad de un poder
var _shove := Vector3.ZERO
var _shove_t := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.35
	floor_block_on_wall = false      # rozar el marco de una puerta desvia, no frena
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	_shape = CollisionShape3D.new()
	_caps = CapsuleShape3D.new()
	_caps.radius = 0.27
	_caps.height = 1.72
	_shape.shape = _caps
	_shape.position.y = 0.86
	add_child(_shape)
	set_look(Life.s.look if Life.active else Gente.look(Gente.PROTA[1]))


## La boca, con -Z hacia donde mira: de ahi sale el aliento.
func boca() -> Transform3D:
	var y := 1.52
	if human and human.skeleton:
		var b := human.skeleton.find_bone("Bip01 Head")
		if b >= 0:
			y = (human.skeleton.global_transform * human.skeleton.get_bone_global_pose(b)).origin.y - global_position.y + 0.05
	var b2 := Basis(Vector3.UP, facing + PI)
	return Transform3D(b2, global_position + Vector3(0, y, 0) - b2.z * 0.14)


func set_look(l: Dictionary) -> void:
	if human == null:
		human = Human.create(l)
		add_child(human)
	else:
		human.apply(l)
	human.set_shadow(true)
	if GraphicsSettings.level > 0: Mano.en(human)
	if GraphicsSettings.level > 0: Pies.en(human)
	if GraphicsSettings.level > 0: Vuelo.en(human)      # en Bajo queda la brisa, que no cuesta


func place(p: Vector3, yaw := 0.0) -> void:
	borde.suelta()
	if human: Caida.soltar(human)
	global_position = p
	facing = yaw
	velocity = Vector3.ZERO
	_fall = 0.0
	_visual_y = 0.0
	_mv_t = 0.0
	_yaw0 = yaw
	_v0 = 0.0
	_lean = Vector2.ZERO
	if human:
		human.rotation = Vector3(0, yaw, 0)
		human.position.y = 0.0
	reset_physics_interpolation()


func eye() -> Vector3: return global_position + Vector3.UP * (1.62 if not crouched else 1.05)


func hide_away(on: bool) -> void:
	borde.suelta()
	Caida.soltar(human)
	mode = Mode.HIDDEN if on else Mode.FOOT
	human.visible = not on and (not first_person or mirrored)
	_shape.set_deferred("disabled", on)
	velocity = Vector3.ZERO
	if not on:
		human.play("idle")


## Pose fija en un lugar (sentado, acostado, en la moto).
func pose(anim: String, p: Vector3, yaw: float) -> void:
	mode = Mode.POSE
	_shape.set_deferred("disabled", true)
	place(p, yaw)
	human.play(anim)


func stand(p := Vector3.INF) -> void:
	if mode == Mode.POSE:
		mode = Mode.FOOT
		_shape.set_deferred("disabled", false)
		if p.is_finite():
			place(p, facing)
		human.play("idle")


## Reproduce una accion y avisa al terminar. Caminar no la interrumpe.
func act(anim: String, seconds: float, done := Callable(), item := "") -> void:
	borde.suelta()
	human.drop_mesh()
	human.prop(item)
	human.play(anim)
	_act_t = seconds
	_act_done = done


## Impulso corto que manda sobre la palanca: estocada, esquive, empujon.
func push(v: Vector3, secs: float) -> void:
	_shove = v
	_shove_t = secs


signal atropellado(v: Vector3)     ## un auto en marcha lo embistio
var _cae_t := 0.0                 ## hace cuanto que cae con fisica
var _golpe_t := 0.0
var _toca: PhysicsShapeQueryParameters3D


## Mientras cae manda la fisica: el personaje sigue a su cuerpo, sin cruzar paredes.
func _cayendo(dt: float) -> bool:
	var c := Caida.de(human)
	if c == null or not c.suelta:
		return false
	_cae_t += dt
	var p := c.piso()
	var d := p - global_position
	velocity = (Vector3(d.x, 0, d.z) / maxf(dt, 0.001)).limit_length(14.0) + Vector3(0, -0.4 if is_on_floor() else velocity.y - dt * 14.0, 0)
	move_and_slide()
	speed = 0.0
	if _act_t <= 0.0 or c.lista() or _cae_t > 4.0:      # quieto en el piso: se levanta de ahi
		var lejos := Vector2(p.x - global_position.x, p.z - global_position.z).length() > 0.6
		facing = c.levanta()
		if lejos: c.quitar()
		human.rotation.y = facing
		act("u_up", 1.4)
	else:
		_act_t = maxf(_act_t, 0.2)
	velocity = Vector3.ZERO
	return true


## Un auto que viene andando y lo toca: no lo empuja de a poco, lo tira.
func _embiste(dt: float) -> void:
	_golpe_t -= dt
	if _golpe_t > 0.0 or mode != Mode.FOOT or locked:
		return
	if _toca == null:
		_toca = PhysicsShapeQueryParameters3D.new()
		var f := CapsuleShape3D.new()
		f.radius = 0.42
		f.height = 1.5
		_toca.shape = f
		_toca.collision_mask = 2
	_toca.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.85)
	for e: Dictionary in get_world_3d().direct_space_state.intersect_shape(_toca, 3):
		var o := e.collider as Node3D
		var v: Vector3 = o.linear_velocity if o is RigidBody3D else o.constant_linear_velocity if o is StaticBody3D else Vector3.ZERO
		v.y = 0.0
		var d := (global_position - o.global_position) * Vector3(1, 0, 1)
		if v.length() > 4.0 and v.normalized().dot(d.normalized()) > 0.45 and global_position.y < o.global_position.y + 0.6:      # viene hacia aca, y no va parado arriba del techo
			_golpe_t = 3.0
			atropellado.emit(v)
			return


## Lo tiran al piso.
func knock(v: Vector3) -> void:
	if mode != Mode.FOOT or locked:
		return
	borde.suelta()
	flying = false
	facing = atan2(v.x, v.z)
	human.rotation.y = facing
	if v.length() > 4.0 and not hand_in_hand and not first_person and Caida.en(human, v.limit_length(10.0) * Vector3(1, 0, 1), 0.9):
		_cae_t = 0.0
		act("u_knock", 5.0)
		return
	push(v * Vector3(1, 0, 1), 0.35)
	act("u_knock", 1.1, func() -> void: act("u_up", 1.4))


## Se sube a un vehiculo: camina hasta la puerta del que maneja (rodeandolo si esta del otro lado), abre y se acomoda en el asiento.
## Si la puerta quedo tapada o muy lejos, abre desde donde esta.
var _sube: Tween
func subir(v: Vehicle, puerta: Vector3, done: Callable) -> void:
	var b := v.global_transform.basis.orthonormalized()
	var q := v.global_transform.affine_inverse() * global_position
	var z := v.global_transform.affine_inverse() * puerta
	var via: Array[Vector3] = []
	if absf(puerta.y - global_position.y) < 0.8 and q.length() < 8.0:
		var w := v.config.size.x * 0.5 + 0.45
		if q.x * z.x < 0.0 and absf(q.x) > 0.3:      # del otro lado: por la punta que le quede mas cerca
			var l := (v.config.size.z * 0.5 + 0.45) * (1.0 if q.z > 0.0 else -1.0)
			if absf(q.z) < absf(l): via.append(v.global_position + b * Vector3(signf(q.x) * w, 0, l))
			via.append(v.global_position + b * Vector3(signf(z.x) * w, 0, l))
		via.append(puerta)
	var largo := 0.0
	var a := global_position
	for i in via.size():
		via[i].y = lerpf(global_position.y, puerta.y, float(i + 1) / via.size())
		largo += a.distance_to(via[i])
		a = via[i]
	var paso := clampf(largo / 0.9, 2.2, 6.0)      # si hay que dar toda la vuelta, apura el paso
	var anda := largo / paso
	var moto := v.config.two_wheels
	var abre := 0.0 if moto else 0.38
	act("run" if paso > 3.4 else "walk", anda + abre + 0.36, done)
	mode = Mode.POSE      # nadie mas lo mueve mientras tanto
	_shape.set_deferred("disabled", true)
	if _sube: _sube.kill()
	_sube = create_tween()
	a = global_position
	for p in via:
		var d := p - a
		if d.length() < 0.05: continue
		_sube.tween_callback(func() -> void: facing = atan2(-d.x, -d.z))
		_sube.tween_property(self, "global_position", p, d.length() / paso)
		_sube.parallel().tween_method(func(_k: float) -> void: human.rotation.y = lerp_angle(human.rotation.y, facing, 0.25), 0.0, 1.0, d.length() / paso)
		a = p
	var asiento := v.global_transform * v.visual.seat_for(human).origin
	var lado := asiento - a
	_sube.tween_callback(func() -> void:
		facing = atan2(-lado.x, -lado.z)
		if not moto:
			human.play("door", 1.0, 0.12)
			AudioManager.at(self, "car_door", a, -8.0))
	if abre > 0.0:
		_sube.tween_method(func(_k: float) -> void: human.rotation.y = lerp_angle(human.rotation.y, facing, 0.3), 0.0, 1.0, abre)
	_sube.tween_callback(func() -> void:
		human.play("ride" if moto else "drive", 1.0, 0.25)
		facing = atan2(b.z.x, b.z.z))
	_sube.tween_property(self, "global_position", asiento, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sube.parallel().tween_method(func(_k: float) -> void: human.rotation.y = lerp_angle(human.rotation.y, facing, 0.22), 0.0, 1.0, 0.34)


## Si al final no hubo auto (se fue, lo llevo otro), vuelve a estar parado al lado.
func no_sube(p: Vector3) -> void:
	if _sube: _sube.kill()
	if mode == Mode.POSE:
		hide_away(false)
		global_position = p


func busy() -> bool: return _act_t > 0.0 or borde.on()


func finish_act() -> void:
	_act_t = 0.0
	if not loaded:
		human.drop_mesh()
	human.prop("")
	var d := _act_done
	_act_done = Callable()
	if d.is_valid():
		d.call()


func _process(dt: float) -> void:
	if _act_t > 0.0:
		_act_t -= dt
		if _act_t <= 0.0:
			finish_act()


func _physics_process(dt: float) -> void:
	if mode == Mode.HIDDEN or mode == Mode.POSE:
		_straight()
		Life.needs.effort = 0.0
		return
	if _cayendo(dt):
		return
	var m := move.limit_length(1.0) if not locked and _act_t <= 0.0 else Vector2.ZERO
	var dir := Vector3(m.x, 0, -m.y).rotated(Vector3.UP, view_yaw)
	if hand_in_hand and pull.length() > 0.12 and _act_t <= 0.0:
		dir = (dir + pull).limit_length(1.0)
		m = Vector2(0.0, dir.length())
	if borde.tick(dt, dir):
		return
	var depth := water - global_position.y
	if depth > 1.25 and water > -900.0 and mode == Mode.FOOT:
		mode = Mode.SWIM
		_fall = 0.0
		AudioManager.at(self, "splash", global_position, -2.0)
		Life.deed.emit("swim", {})
	elif depth < 1.05 and mode == Mode.SWIM:
		mode = Mode.FOOT
	if mode == Mode.SWIM:
		_swim(dt, dir, m)
		return
	var vig := Life.needs.vigor() * (1.0 + Life.skill("fitness") * 0.012) if Life.active else 1.0
	var run := sprint and m.length() > 0.5 and not crouched and not loaded and not hand_in_hand and human.carry == false and _stamina() > 2.0
	var top := (1.1 if crouched else WALK if loaded or human.carry else 2.1 if hand_in_hand else SPRINT if run else lerpf(WALK, RUN, smoothstep(0.62, 0.95, m.length()))) * vig * swift
	var want := dir.normalized() * top * clampf(m.length() * 1.3, 0.0, 1.0) if m.length() > 0.08 else Vector3.ZERO
	var flat := Vector3(velocity.x, 0, velocity.z)
	_mv_t -= dt
	if _shove_t > 0.0:
		_shove_t -= dt
		want = _shove
		flat = Vector3(_shove.x, 0, _shove.z)
	if flying:
		_fly(dt, m)
		return
	if boost > 0.0:
		velocity.y = boost
		_air = 0.2
	var floor_ := is_on_floor() and boost <= 0.0
	boost = 0.0
	var pushing := want != Vector3.ZERO
	if floor_ and _act_t <= 0.0 and not crouched and not loaded and not hand_in_hand and not human.carry:
		if _pushed and not pushing and speed > 2.7:
			_do("skid_fast" if speed > 4.5 else "skid", 0.56 if speed > 4.5 else 0.40)
		elif pushing and speed > 2.7 and flat.normalized().dot(want.normalized()) < -0.35 and _mv != "pivot":
			_do("pivot", 0.30)
	_pushed = pushing
	if _mv_t > 0.0 and _mv == "roll":            # la rodada lleva su propio envion
		want = Vector3(-sin(facing), 0, -cos(facing)) * 4.4
	elif _mv_t > 0.35 and _mv == "land_hard":
		want = Vector3.ZERO
	flat = flat.move_toward(want, dt * ((11.0 if _mv == "skid_fast" and _mv_t > 0.0 else 14.0) if floor_ else 3.5))
	velocity.x = flat.x
	velocity.z = flat.z
	_buf = 0.13 if want_jump else _buf - dt
	var can := floor_ or (_air < 0.10 and velocity.y <= 0.0)      # recien salido de un borde todavia vale saltar
	if floor_:
		if _air > 0.12:
			_land(m.length())
		_air = 0.0
		_salto = false
		velocity.y = -0.4
	else:
		if is_on_wall() and velocity.y < -1.0 and absf(get_real_velocity().y) < 0.05:      # calzado en un filo: no esta cayendo
			velocity.y = -0.4
			_fall = 0.0
		_air += dt
		# El salto sube con impulso y cae con peso; pasada la altura de salida es una caida comun
		velocity.y -= dt * (12.5 if not _salto or global_position.y < _salto_y - 0.25 else SUBE if velocity.y > 0.0 else BAJA)
		_fall = maxf(_fall, -velocity.y)
	if can and _buf > 0.0 and not locked and _act_t <= 0.0 and not crouched and not loaded and not (_mv_t > 0.1 and _mv in ["roll", "land_hard"]):
		_buf = 0.0
		if _puede_trepar() and borde.desde_piso(want if want != Vector3.ZERO else Vector3(-sin(facing), 0, -cos(facing)), flat.length()):
			want_jump = false
			return
		var k := lerpf(0.9, 1.0, minf(vig, 1.0))
		var impulso := IMPULSO
		# Aumentar el impulso solo frente a un obstaculo alcanzable. Probar la
		# capsula completa arriba y adelante, sin teleportar ni ignorar el techo.
		if want.length_squared() > 0.5 and not human.carry:
			var paso := want.normalized() * clampf(flat.length() * 0.36, 0.75, 2.7)
			var arriba := Vector3.UP * 1.51
			if test_move(global_transform.translated(Vector3.UP * 1.10), paso) and not test_move(global_transform, arriba) and not test_move(global_transform.translated(arriba), paso):
				impulso = 6.25
		velocity.y = impulso * k
		_air = 0.2
		_salto = true
		_salto_y = global_position.y
		_do(("jump_run" if human.lead() else "jump_run_r") if flat.length() > 2.4 else "jump_up", VUELO * k * impulso / IMPULSO + 0.03)
		dusty.emit(0.5)
		Life.needs.add("stamina", -5.0)
	want_jump = false
	if not floor_ and crouched and _air < 0.2 and _puede_trepar() and borde.descuelga(flat):
		return
	if not floor_ and _air > 0.10 and _puede_trepar() and velocity.y < 2.2:
		if borde.en_aire(want if want != Vector3.ZERO else Vector3(-sin(facing), 0, -cos(facing)) if _salto else flat):
			return
	var hot := 0.0
	if run and flat.length() > 3.6:
		hot = 1.0
		if Life.active and not Life.free_mode():
			Life.needs.add("stamina", -7.0 * dt / (1.0 + Life.skill("fitness") * 0.1))
	elif Life.active:
		hot = 0.4 if flat.length() > 2.2 else 0.0
		Life.needs.add("stamina", 9.0 * dt * vig)
	Life.needs.effort = hot
	if is_on_wall() and want.length() > 0.2 and flat.length() < 0.9:
		var e := _ease(want)
		if e != Vector3.ZERO:
			flat += e
			velocity.x += e.x
			velocity.z += e.z
	# Apoyado en el filo de un escalon no cuenta como estar en el piso, y ahi es justo cuando hay que subir
	if want.length() > 0.2 and (is_on_floor() and flat.length() > 0.2 or is_on_wall() and velocity.y <= 0.0 and get_real_velocity().y > -1.5):
		_climb((flat if flat.length() > 0.2 else want) * dt)
	if gente.is_valid():      # nadie se atraviesa: se frena contra la persona y resbala por el costado
		var o: Vector3 = gente.call(global_position)
		if o != Vector3.ZERO:
			var n := o.normalized()
			velocity += n * (o.length() * 5.0 - minf(Vector3(velocity.x, 0, velocity.z).dot(n), 0.0))
	move_and_slide()
	_embiste(dt)
	flat = Vector3(velocity.x, 0, velocity.z)
	speed = flat.length()
	if ground:
		surface = ground.surface_at(global_position)
	_turn(dt, flat, m.length())
	_tilt(dt, flat)
	if _mv_t > 0.12 and pushing and _mv in ["skid", "skid_fast", "land"]:      # si arranca de nuevo, no espera
		_mv_t = 0.0
	if _act_t > 0.0 or (_mv_t > 0.0 and (_mv.begins_with("jump") or not (_air > 0.0 and velocity.y < -1.2))):
		pass
	elif _air >= 0.18:
		if velocity.y < -1.2:
			human.play("fall", 1.0, 0.25)
	else:
		if stance != "" and speed < 0.12 and not crouched and not loaded:
			human.play(stance)
		elif ocio != "" and speed < 0.12 and not crouched and not loaded:
			human.play(ocio, 1.0, 0.35)
		else:
			human.locomote(speed, crouched, loaded)
			if strafe and _back and speed > 0.12:
				human.anim.speed_scale = -absf(human.anim.speed_scale)
	_visual_y = lerpf(_visual_y, 0.0, 1.0 - exp(-dt * 14.0))
	human.position.y = _visual_y
	_stride += speed * dt
	var ph := human.step_phase()
	if ph >= 0.0:      # el sonido sale cuando el pie toca de verdad
		if int(ph) != _foot and is_on_floor() and speed > 0.4:
			stepped.emit(surface)
		_foot = int(ph)
	elif is_on_floor() and _stride > (0.74 if speed < 2.2 else 1.25):
		_stride = 0.0
		stepped.emit(surface)


## Vuelo: va hacia donde mira la camara; saltar sube.
var rise := 0.0
func _fly(dt: float, m: Vector2) -> void:
	var b := Basis.from_euler(Vector3(view_pitch, view_yaw, 0))
	var v := b * Vector3(m.x, 0, -m.y) * (15.0 if sprint else 9.0) + Vector3.UP * rise * 6.0
	velocity = velocity.lerp(v, 1.0 - exp(-dt * 4.0))
	want_jump = false
	_air = 1.0
	_fall = 0.0
	soft = true
	move_and_slide()
	var flat := Vector3(velocity.x, 0, velocity.z)
	speed = 0.0
	if flat.length() > 0.6:
		facing = lerp_angle(facing, atan2(-flat.x, -flat.z), 1.0 - exp(-dt * 6.0))
	human.rotation = Vector3(-clampf(flat.length() * 0.05, 0.0, 0.75), facing, 0)
	if _act_t <= 0.0:
		human.play("u_air", 0.5, 0.3)
	if ground:
		surface = ground.surface_at(global_position)


## Se puede agarrar de un borde: a pie, con las manos libres y al aire libre.
var trepa := true
var borde := Borde.new(self)
func _puede_trepar() -> bool:
	return trepa and mode == Mode.FOOT and not locked and _act_t <= 0.0 and not loaded and not hand_in_hand and not human.carry and not flying and swift < 1.6


## Se solto de un borde: desde aca es una caida comun.
func _soltado() -> void:
	_air = 0.2
	_fall = 0.0
	_salto = false
	human.play("fall", 1.0, 0.2)


## Termino de subir o de pasar la valla.
func _llega(v: float) -> void:
	_air = 0.0
	_fall = 0.0
	velocity = Vector3(0, -0.4, 0)
	speed = v
	human.current = ""
	human.locomote(v)
	reset_physics_interpolation()


func land() -> void:
	flying = false
	soft = true
	human.rotation.x = 0.0


func _stamina() -> float: return Life.needs.v("stamina") if Life.active else 100.0


func _turn(dt: float, flat: Vector3, m_len := 1.0) -> void:
	if first_person:
		facing = view_yaw
	elif strafe:      # las piernas van hacia donde camina; si retrocede, camina para atras. El torso lo gira Upper
		var goal := view_yaw
		_back = false
		if flat.length() > 0.4:
			var a := wrapf(atan2(-flat.x, -flat.z) - view_yaw, -PI, PI)
			_back = absf(a) > 1.75
			goal = view_yaw + clampf(wrapf(a + PI, -PI, PI) if _back else a, -1.2, 1.2)
		facing = lerp_angle(facing, goal, 1.0 - exp(-dt * 13.0))
	elif flat.length() > 0.3 and m_len > 0.08:
		facing = lerp_angle(facing, atan2(-flat.x, -flat.z), 1.0 - exp(-dt * 11.0))
	human.rotation.y = facing


## Escalones y cordones: prueba el mismo avance un poco mas arriba y apoya el pie. La base del cuerpo es redonda: apoyada justo en el
## borde del escalon parece una pendiente imposible, por eso se mira tambien el piso que hay un paso mas adelante.
func _climb(motion: Vector3) -> void:
	var probe := motion.normalized() * maxf(motion.length(), 0.09)
	if not test_move(global_transform, probe):
		return
	if test_move(global_transform, Vector3.UP * STEP_H):
		return
	var up := global_transform.translated(Vector3.UP * STEP_H)
	if test_move(up, probe):
		return
	var k := KinematicCollision3D.new()
	for ahead: Vector3 in [probe, motion.normalized() * 0.2, motion.normalized() * 0.34]:
		if test_move(up, ahead):
			return
		if test_move(up.translated(ahead), Vector3.DOWN * STEP_H, k) and k.get_normal().y > 0.6:
			var rise := STEP_H + k.get_travel().y
			if rise > 0.02:
				global_position.y += rise + 0.004
				_visual_y -= rise
				var v := Vector3(velocity.x, 0, velocity.z)      # con envion suficiente para pasar el filo y no resbalar para atras
				if v.length() < 2.0:
					v = motion.normalized() * 2.0
				velocity = Vector3(v.x, 0.0, v.z)
				return


## Ayuda en puertas y esquinas: si empuja contra algo y corriendose menos de medio metro pasaria, lo acomoda solo.
func _ease(want: Vector3) -> Vector3:
	var dir := want.normalized()
	var up := global_transform.translated(Vector3.UP * STEP_H)
	if test_move(global_transform, Vector3.UP * STEP_H) or not test_move(up, dir * 0.12):
		return Vector3.ZERO
	var side := dir.cross(Vector3.UP)
	for d: float in [0.12, 0.26, 0.42]:
		for s: float in [1.0, -1.0]:
			var o := side * s * d
			if not test_move(up, o) and not test_move(up.translated(o), dir * 0.5):
				return side * s * 1.9
	return Vector3.ZERO


## Movimiento -> [animacion libre, velocidad, desde que segundo].
const MOVES := {"land_hard": ["u_land", 0.95, 0.0], "roll": ["u_roll", 1.9, 0.10], "roll_f": ["u_land", 1.6, 0.0]}
const IMPULSO := 5.2      ## m/s al despegar
const SUBE := 16.0        ## gravedad del salto al subir y al bajar
const BAJA := 19.0
const VUELO := 0.62       ## lo que dura en terreno parejo: lo mismo que la animacion
var _salto := false
var _salto_y := 0.0
var _foot := 0
var _back := false
## Movimiento de una sola vez: mientras dura, manda sobre el ciclo de caminar.
func _do(n: String, t: float) -> void:
	if _act_t > 0.0:
		return
	var antes := _mv
	_mv = n
	_mv_t = t
	if n in ["skid", "skid_fast", "pivot", "roll", "land_hard"]:
		dusty.emit(1.0)
	elif n in ["land", "land_run"]:
		dusty.emit(0.6)
	if n == "land_run":      # cae sobre la pierna de adelante y sigue corriendo desde ese mismo paso
		human.current = ""
		human.locomote(Vector2(velocity.x, velocity.z).length(), crouched, loaded)
		human.pisa(antes != "jump_run_r")
		_lean.x += 0.09
		return
	var m: Array = MOVES.get(n + ("_f" if human.look.get("sex", "m") == "f" else ""), MOVES.get(n, [n, 1.0, 0.0]))
	human.current = ""
	human.play(m[0], m[1], 0.09)
	if m[2] > 0.0:
		human.anim.seek(m[2])


const TROPIEZO := 0.75
var _trop := 0.0
var _trop_lado := 1.0
var _y0 := 0.0
var _dy := 0.0
var _escalon_t := 9.0
## Corriendo fuerte, un cordon o un desnivel suelto a veces hace tropezar. Una escalera no: ahi se ve venir cada peldaño. `azar`: 0 a 1.
func tropieza(dy: float, v: float, dt: float, azar: float) -> bool:
	_escalon_t += dt
	var golpe := absf(dy - _dy)      # una cuesta sube parejo; un escalon, de golpe
	_dy = lerpf(_dy, dy, 0.25)
	if golpe < 0.055 or golpe > 0.5:
		return false
	var suelto := _escalon_t > 1.4
	_escalon_t = 0.0
	return suelto and v > 4.6 and _trop <= 0.0 and azar < 0.35


## El cuerpo acompaña: se inclina al acelerar y hacia adentro de la curva.
func _tilt(dt: float, flat: Vector3) -> void:
	var v := flat.length()
	var turn := wrapf(facing - _yaw0, -PI, PI) / maxf(dt, 0.001)
	var gain := (v - _v0) / maxf(dt, 0.001)
	_yaw0 = facing
	_v0 = v
	var on := is_on_floor() and v > 1.8 and not first_person and (_mv_t <= 0.0 or _mv == "land_run")
	var goal := Vector2(clampf(gain * 0.010, -0.09, 0.13), clampf(turn * v * 0.016, -0.20, 0.20)) if on else Vector2.ZERO
	if on and tropieza(global_position.y - _y0, v, dt, randf()):
		_trop = TROPIEZO
		_trop_lado = -1.0 if randf() < 0.5 else 1.0
		dusty.emit(0.5)
	_y0 = global_position.y
	if _trop > 0.0:
		_trop = maxf(0.0, _trop - dt)
		human.tropezon(1.0 - _trop / TROPIEZO if on else 1.0, _trop_lado)
	if on and _trop > 0.0:      # se va para adelante de golpe y se endereza de a poco, con un vaiven al otro lado
		var u := 1.0 - _trop / TROPIEZO
		goal += Vector2(0.20 * sin(PI * pow(u, 0.45)), _trop_lado * 0.22 * sin(TAU * u) * (1.0 - u))
	_lean = _lean.lerp(goal, 1.0 - exp(-dt * (7.0 if _trop <= 0.0 else 13.0)))
	human.rotation.x = -_lean.x
	human.rotation.z = _lean.y


func _straight() -> void:
	if _trop > 0.0:
		_trop = 0.0
		human.tropezon(1.0, 1.0)
	_mv_t = 0.0
	_pushed = false
	if _lean != Vector2.ZERO:
		_lean = Vector2.ZERO
		human.rotation.x = 0.0
		human.rotation.z = 0.0


func _land(push: float) -> void:
	landed.emit(_fall)
	if _act_t <= 0.0 and depth_here() < 0.5:
		var v := Vector2(velocity.x, velocity.z).length()
		if _fall > 6.0 and not loaded and not human.carry:
			if push > 0.3 and v > 1.8:
				_do("roll", 0.62)
			else:
				_do("land_hard", 0.86)
		elif push > 0.1 and v > 1.2:
			_do("land_run", 0.0)
		else:
			_do("land", 0.40)
	AudioManager.at(self, "land", global_position, -10.0 + minf(_fall, 8.0))
	if soft:
		soft = false
		_fall = 0.0
		return
	if _fall > FALL_SAFE and depth_here() < 0.5:
		var d := (_fall - FALL_SAFE) * 9.0
		Life.needs.hurt(d, "Te caíste desde muy alto.")
		Haptics.pulse(80, 0.9)
		if _fall > DESPLOMA and not first_person and not hand_in_hand and _act_t <= 0.0:      # desde muy alto no queda parado
			if Caida.en(human, Vector3(velocity.x, -2.0, velocity.z).limit_length(6.0), 0.9):
				_cae_t = 0.0
				act("u_knock", 5.0)
	_fall = 0.0


func depth_here() -> float: return water - global_position.y


func _swim(dt: float, dir: Vector3, m: Vector2) -> void:
	var fast := sprint and _stamina() > 2.0
	var v := dir * (2.1 if fast else 1.35)
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(v, 1.0 - exp(-dt * 3.0))
	_straight()
	var goal := water - 1.42
	velocity = Vector3(flat.x, clampf((goal - global_position.y) * 3.0, -2.0, 1.6), flat.z)
	move_and_slide()
	speed = flat.length()
	_turn(dt, flat)
	var moving := m.length() > 0.1
	human.position.y = lerpf(human.position.y, 1.32 if moving else 0.0, 1.0 - exp(-dt * 5.0))
	human.play("swim" if moving else "tread", 1.35 if fast else 1.0)
	Life.needs.effort = 1.0 if moving else 0.4
	if Life.active and not Life.free_mode():
		Life.needs.add("stamina", (-4.0 if fast else 0.5) * dt)
		Life.needs.add("hygiene", 0.6 * dt)
	want_jump = false
	_air = 0.0
	_fall = 0.0

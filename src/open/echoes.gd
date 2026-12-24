class_name Echoes
extends Extras
## Ecos: las sombras de la historia. Salen del piso, rodean a quien juega y pegan por turnos; se deshacen a golpes, tiros o poderes.
## El jefe es un personaje entero: marca en el piso donde va a caer el golpe, asi se puede esquivar.

signal cleared
signal fallen

const RED := Color(1.0, 0.16, 0.18)
const FEW := 4

var fighting := false
var left := 0                      ## los que faltan caer
var total := 0
var middle := Vector3.ZERO
var boss := ""
var hp_max := 0.0
var _hp := {}                      ## Body -> aguante
var _mats := {}                    ## Body -> material de sombra
var _cool := {}
var _next := 0.0
var _turn := 0.0
var _mark := Vector3.INF
var _mark_t := 0.0
var _slam_cd := 4.0
var _chief: Body
var _calls := 0


## Los cuerpos se arman de a uno antes de la pelea: `true` mientras falte alguno.
func grow() -> bool:
	if people.size() < FEW:
		_add({"sex": "f" if people.size() % 2 else "m", "a_body": ["m_buzo", "f_uni", "m_uni", "f_buzo"][people.size()], "a_de": "", "outfit": "", "face": people.size() * 2, "acc": []}, true)
		return true
	if boss != "" and (_chief == null or _chief.h.get_meta("who") != boss):
		if _chief:
			people.erase(_chief)
			_chief.h.queue_free()
		_chief = _add(StoryRun.look_of(boss), false)
		_chief.h.set_meta("who", boss)
		return true
	return false


func _add(l: Dictionary, shadow: bool) -> Body:
	var b := Body.new()
	b.h = Human.create(Look.default_look(l.get("sex", "m")).merged(l, true), true)
	b.h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(b.h)
	if shadow:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/eco.gdshader")
		_mats[b] = m
		for n: MeshInstance3D in b.h.find_children("*", "MeshInstance3D", true, false):
			n.material_override = m
			n.material_overlay = null
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_off(b)
	people.append(b)
	return b


func begin(at: Vector3, n: int, who := "", hp := 0.0) -> void:
	boss = who
	while grow():
		pass
	middle = at
	total = n
	left = n
	_calls = n
	hp_max = hp
	fighting = true
	_next = 0.3
	_turn = 1.6
	_slam_cd = 4.0
	if boss != "":
		_calls = 0
		var f := -world.cam.global_basis.z * Vector3(1, 0, 1)      # de frente y a unos pasos, nunca encima
		var p := world.focus() + f.normalized() * 6.0
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(world.focus() + Vector3.UP, p + Vector3.UP, 1))
		_rise(_chief, _place(world.focus()) if hit or absf(_floor(p).y - world.focus().y) > 1.2 else p)
		_hp[_chief] = hp


## Se corta la pelea (se cayo quien juega, se fue lejos o termino).
func stop() -> void:
	fighting = false
	_mark = Vector3.INF
	clear()


func health() -> float: return clampf(float(_hp.get(_chief, 0.0)) / maxf(hp_max, 1.0), 0.0, 1.0) if boss != "" else float(left) / maxf(total, 1)


func _rise(b: Body, p: Vector3) -> void:
	put(b, p, atan2(-(world.focus() - p).x, -(world.focus() - p).z), "rise")
	b.t = 0.7
	b.life = 9999.0
	b.speed = 4.4 if b == _chief else randf_range(3.6, 4.6)
	_hp[b] = 34.0
	_cool[b] = randf_range(0.8, 1.6)
	if _mats.has(b):
		_mats[b].set_shader_parameter("gone", 0.0)
		_mats[b].set_shader_parameter("hit", 0.0)
	b.h.play("idle", 1.0, 0.0)
	world.fx.ring(b.pos + Vector3.UP * 0.05, 1.4, RED, 0.5)
	world.fx.smoke(b.pos + Vector3.UP * 0.3, 0.9, Color(0.05, 0.01, 0.04, 0.8))
	AudioManager.at(self, "magia_carga", b.pos, -12.0, 0.7)


func strike(b: Body, push: Vector3, _secs := 6.0) -> void: wound(b, push, 14.0)


## Un golpe: descuenta aguante; si queda, se tambalea; si no, se deshace.
func wound(b: Body, push: Vector3, dmg: float) -> void:
	if not b.on or b.mode in ["gone", "rise"] or not _hp.has(b):
		return
	_hp[b] = float(_hp[b]) - dmg
	b.push = push.limit_length(7.0) * Vector3(1, 0, 1) * (0.35 if b == _chief else 0.8)
	world.fx.sparks(b.pos + Vector3.UP * 1.1, 0.7, RED)
	if _mats.has(b):
		var m: ShaderMaterial = _mats[b]
		m.set_shader_parameter("hit", 0.9)
		create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("hit", v), 0.9, 0.0, 0.22)
	if float(_hp[b]) <= 0.0:
		b.mode = "gone"
		b.t = 0.0
		left -= 1
		AudioManager.at(self, "magia_hielo", b.pos, -6.0, 1.3)
		world.fx.ring(b.pos + Vector3.UP * 0.4, 2.2, RED, 0.4)
		if b == _chief:
			b.h.play("u_knock", 1.0, 0.1)
			world.fx.flash(b.pos + Vector3.UP, RED, 6.0)
		if left <= 0:
			_mark = Vector3.INF
			var k := fighting
			fighting = false
			if k:
				get_tree().create_timer(1.3).timeout.connect(func() -> void: cleared.emit())
	elif b != _chief or dmg > 30.0:
		b.mode = "hurt"
		b.t = 0.45
		b.h.play("u_hit" if b.h.knows("u_hit") else "u_knock", 1.4, 0.05)


func _process(dt: float) -> void:
	var me := world.focus()
	if fighting:
		_next -= dt
		if _next <= 0.0 and _calls > 0:
			var up := people.filter(func(q: Body) -> bool: return q.on and q != _chief).size()
			var idle := people.filter(func(q: Body) -> bool: return not q.on and q != _chief)
			if up < (3 if GraphicsSettings.level > 0 else 2) and not idle.is_empty():
				_calls -= 1
				_rise(idle[0], _place(me))
				_next = 0.9
		_turn -= dt
		if me.distance_to(middle) > 65.0:
			stop()
			fallen.emit()
			return
	for i in people.size():
		var b := people[i]
		if b.on:
			_step(b, dt, i, me)
	if _mark.is_finite():
		_slam(dt, me)


## Un lugar libre alrededor, a la vista y sin paredes en el medio.
func _place(me: Vector3) -> Vector3:
	for k in 10:
		var p := me + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(5.0, 8.0)
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(me + Vector3.UP, p + Vector3.UP, 1)).is_empty() and absf(_floor(p).y - me.y) < 1.2:
			return p
	return me + Vector3(2.5, 0, 2.5)


func _step(b: Body, dt: float, i: int, me: Vector3) -> void:
	var to := (me - b.pos) * Vector3(1, 0, 1)
	var far := to.length()
	match b.mode:
		"rise":
			b.t -= dt
			b.h.position = b.pos - Vector3.UP * maxf(b.t, 0.0) * 2.6
			if b.t <= 0.0:
				b.mode = "go"
			return
		"gone":
			b.t += dt / (0.55 if b != _chief else 1.1)
			if _mats.has(b):
				_mats[b].set_shader_parameter("gone", minf(b.t, 1.0))
			b.pos += b.push * dt
			b.push = b.push.move_toward(Vector3.ZERO, dt * 12.0)
			if b.t >= 1.0:
				_off(b)
		"hurt":
			b.t -= dt
			b.pos += b.push * dt
			b.push = b.push.move_toward(Vector3.ZERO, dt * 16.0)
			if b.t <= 0.0:
				b.push = Vector3.ZERO
				b.mode = "go"
		"hit":      # golpe en curso
			b.t -= dt
			if b.t < b.shot and b.shot > 0.0:
				b.shot = 0.0
				if far < 1.9 and absf(me.y - b.pos.y) < 1.4:
					_land(b, to / maxf(far, 0.01))
			if b.t <= 0.0:
				b.mode = "go"
		"cast":
			b.t -= dt
			b.h.play("u_cast" if b.h.knows("u_cast") else "idle")
			if b.t <= 0.0:
				b.mode = "go"
		"go":
			_cool[b] = float(_cool[b]) - dt
			var ring := 1.25 if _turn <= 0.0 and float(_cool[b]) <= 0.0 else 3.0 + (i % 2) * 0.7
			var side := to.normalized().rotated(Vector3.UP, PI * 0.5 * (1.0 if i % 2 else -1.0)) if far > 0.1 else Vector3.RIGHT
			b.goal = me - to.normalized() * ring + (side * 1.4 if ring > 2.0 else Vector3.ZERO)
			for q in people:      # sin encimarse
				if q != b and q.on and q.pos.distance_to(b.pos) < 1.1:
					b.goal += (b.pos - q.pos) * 1.2
			if world.walker.mode != Walker.Mode.FOOT:
				b.goal = b.pos
			_walk(b, dt, i)
			if far < 7.0:
				b.yaw = atan2(-to.x, -to.z)
			if b == _chief:
				_slam_cd -= dt
				if _slam_cd <= 0.0 and far < 16.0:
					_slam_cd = lerpf(3.0, 5.0, health())
					_mark = _floor(me)
					_mark_t = 1.0
					b.mode = "cast"
					b.t = 1.1
					AudioManager.at(self, "magia_carga", b.pos, -4.0, 0.8)
			if far < 1.6 and _turn <= 0.0 and float(_cool[b]) <= 0.0 and b.mode == "go":
				_turn = 0.75 if boss == "" else 0.5
				_cool[b] = randf_range(1.4, 2.4)
				b.mode = "hit"
				b.t = 0.72
				b.shot = 0.36
				b.h.play(["u_jab", "u_cross", "u_hook"][randi() % 3], 1.0, 0.08)
				AudioManager.at(self, "silbido_%d" % (randi() % 4), b.pos, -8.0, 0.8)
	b.h.position = b.pos
	b.h.rotation.y = lerp_angle(b.h.rotation.y, b.yaw, 1.0 - exp(-dt * 12.0))


func _land(b: Body, d: Vector3) -> void:
	if world.powers.blocks(b.pos) or world.walker.mode != Walker.Mode.FOOT or world.safe_t > 0.0:
		return
	world.hurt_me(9.0 if b == _chief else 5.0, b.pos)
	world.walker.push(d * 3.0, 0.15)
	AudioManager.at(self, "golpe_%d" % (randi() % 5), world.focus(), -2.0)


## El circulo rojo avisa un segundo antes.
func _slam(dt: float, me: Vector3) -> void:
	var before := _mark_t
	_mark_t -= dt
	if int(before * 5.0) != int(_mark_t * 5.0) and _mark_t > 0.0:
		world.fx.ring(_mark + Vector3.UP * 0.06, 2.9, RED, 0.3)
	if _mark_t > 0.0:
		return
	var at := _mark
	_mark = Vector3.INF
	world.fx.flash(at + Vector3.UP * 0.5, RED, 5.0)
	world.fx.ring(at + Vector3.UP * 0.1, 3.4, Color(1.0, 0.5, 0.4), 0.45)
	world.fx.smoke(at, 1.4, Color(0.10, 0.02, 0.05, 0.85))
	AudioManager.at(self, "explosion_chica", at, -2.0)
	if me.distance_to(at) < 2.8 and not world.powers.blocks(at):
		world.hurt_me(16.0, at)
		if world.safe_t <= 0.0:
			var d := (me - at) * Vector3(1, 0, 1)
			world.walker.knock((d.normalized() if d.length() > 0.1 else Vector3.BACK) * 6.0)

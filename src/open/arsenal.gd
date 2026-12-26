class_name Arsenal
extends Node3D
## Armas del jugador: rueda, apuntar, disparar, recargar y pelear cuerpo a cuerpo. Los poderes (Powers) usan los mismos botones.
## Solo en la calle: adentro de casas y locales se guarda sola.

signal changed

const LIST := {      ## id -> datos. row: fila del dibujo en assets/ui/armas.png
	"puños": {"name": "Puños", "jp": "素手", "melee": true, "mesh": "", "reach": 1.5, "power": 4.0, "secs": 5.0, "dmg": 9.0, "crime": "punch", "row": -1, "moves": [["u_jab", 2.0, 0.22, 0.40], ["u_cross", 2.0, 0.24, 0.44], ["u_hook", 1.0, 0.24, 0.46]]},
	"nudillos": {"name": "Manopla", "jp": "鉄拳", "melee": true, "mesh": "", "reach": 1.5, "power": 6.0, "secs": 6.5, "dmg": 14.0, "crime": "punch", "row": 4, "price": 90, "moves": [["u_jab", 2.0, 0.22, 0.40], ["u_cross", 2.0, 0.24, 0.44], ["u_hook", 1.0, 0.24, 0.46]]},
	"bate": {"name": "Bate con púas", "jp": "釘バット", "melee": true, "mesh": "bate", "reach": 2.0, "power": 7.5, "secs": 6.5, "dmg": 20.0, "crime": "wound", "row": 5, "price": 160, "moves": [["u_slash_a", 1.0, 0.20, 0.42], ["u_slash_b", 1.0, 0.24, 0.50]]},
	"katana": {"name": "Katana", "jp": "刀", "melee": true, "mesh": "katana", "reach": 2.3, "power": 6.0, "secs": 7.0, "dmg": 26.0, "crime": "wound", "row": 6, "price": 2400, "arc": true, "moves": [["u_slash_a", 1.15, 0.16, 0.36], ["u_slash_b", 1.15, 0.20, 0.44], ["u_slash_c", 2.2, 0.36, 0.72]]},
	"pistola": {"name": "Pistola", "jp": "拳銃", "mesh": "pistola", "rate": 0.26, "mag": 12, "spread": 0.010, "range": 70.0, "power": 3.0, "secs": 7.0, "dmg": 18.0, "sound": "tiro_pistola", "row": 0, "price": 1200, "ammo": [36, 60], "kick": 0.10, "crime": "wound"},
	"sub": {"name": "Subfusil", "jp": "短機関銃", "mesh": "sub", "rate": 0.085, "auto": true, "mag": 32, "spread": 0.030, "range": 55.0, "power": 2.2, "secs": 6.0, "dmg": 10.0, "sound": "tiro_sub", "row": 1, "price": 4800, "ammo": [96, 110], "kick": 0.045, "crime": "wound"},
	"escopeta": {"name": "Escopeta", "jp": "散弾銃", "mesh": "escopeta", "long": true, "rate": 0.80, "mag": 6, "spread": 0.060, "pellets": 7, "range": 26.0, "power": 8.5, "secs": 8.0, "dmg": 9.0, "sound": "tiro_escopeta", "row": 2, "price": 3600, "ammo": [18, 90], "kick": 0.22, "crime": "wound"},
	"rifle": {"name": "Rifle con mira", "jp": "狙撃銃", "mesh": "rifle", "long": true, "rate": 1.05, "mag": 5, "spread": 0.0015, "range": 220.0, "power": 6.0, "secs": 9.0, "dmg": 45.0, "sound": "tiro_rifle", "row": 3, "price": 9500, "ammo": [15, 120], "kick": 0.18, "zoom": 22.0, "crime": "wound"},
	"poderes": {"name": "Poderes", "jp": "異能", "mesh": "", "row": -1},
}
const SHOP := ["nudillos", "bate", "katana", "pistola", "sub", "escopeta", "rifle"]

static var _mesh := {}
var world: OpenWorld
var out := false                 ## arma en mano
var aiming := false
var trigger := false             ## boton de disparo apretado
var _tap := 0.0                  ## toque corto que todavia no salio: espera a que el arma este levantada
var reload_t := 0.0
var hit_t := 0.0                 ## marca de acierto en la mira
var hot_t := 0.0                 ## sigue apuntando un rato despues de disparar
var up: Upper
var _cd := 0.0
var _combo := 0
var _combo_t := 0.0
var _swing := {}                 ## golpe en curso: {t, at, d}
var _was := false
var _warn := 0.0
var _load_n := 0


static func mesh(n: String) -> Mesh:
	if _mesh.is_empty():
		var r: Node = (load("res://assets/models/armas.glb") as PackedScene).instantiate()
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			_mesh[String(m.name)] = m.mesh
		r.free()
	return _mesh.get(n)


func setup(w: OpenWorld) -> void:
	world = w
	mesh("pistola")


static func data() -> Dictionary:
	if not Life.s.has("arms"):
		Life.s["arms"] = {"own": {}, "mag": {}, "cur": "puños", "el": ""}
	return Life.s.arms


func cur() -> String:
	var c: String = data().cur
	return c if owned().has(c) else "puños"


func owned() -> Array:
	var o := ["puños"]
	for k: String in SHOP:
		if data().own.has(k):
			o.append(k)
	if world.powers.kit() != "":
		o.append("poderes")
	return o


func spec() -> Dictionary: return LIST[cur()]
func gun() -> bool: return spec().has("rate")
func ammo() -> int: return int(data().own.get(cur(), 0))
func mag() -> int: return int(data().mag.get(cur(), 0))


## Las de fuego son para mayores; el resto, para cualquiera.
static func allowed(n: String) -> bool: return not LIST[n].has("rate") or Look.years(Life.s.look) >= 18


func buy(n: String) -> bool:
	if data().own.has(n) or not allowed(n) or not Life.bank.pay(float(LIST[n].price), "Armería: " + LIST[n].name):
		return false
	data().own[n] = int(LIST[n].ammo[0]) if LIST[n].has("ammo") else 0
	data().mag[n] = int(LIST[n].get("mag", 0))
	changed.emit()
	return true


func buy_ammo(n: String) -> bool:
	if not data().own.has(n) or not LIST[n].has("ammo") or int(data().own[n]) >= int(LIST[n].ammo[0]) * 10 or not Life.bank.pay(float(LIST[n].ammo[1]), "Munición: " + LIST[n].name):
		return false
	data().own[n] = int(data().own[n]) + int(LIST[n].ammo[0])
	changed.emit()
	return true


# --------------------------------------------------------------- estado

func can() -> bool:
	var w := world.walker
	return world.ready_ok and world.fleet.driving == null and w.mode == Walker.Mode.FOOT and not w.locked and not w.loaded and not w.human.carry and world.insides.at == "" and not world.ride.on and not world.net.duo.riding and not world.craft.piloting and not world.ui.blocked()


func choose(n: String) -> void:
	if not owned().has(n):
		return
	data().cur = n
	reload_t = 0.0
	_swing = {}
	if can():
		draw(true)
	changed.emit()


func cycle(d: int) -> void:
	var o := owned()
	choose(o[posmod(o.find(cur()) + d, o.size())])


func draw(on: bool) -> void:
	if on and not can():
		if world.insides.at != "":
			Life.notify("Acá adentro no", "Salí a la calle para usar armas o poderes.", "warn")
		return
	if out == on:
		return
	out = on
	aiming = false
	trigger = false
	reload_t = 0.0
	world.walker.strafe = false
	if on:
		AudioManager.at(self, "espada_saca" if cur() == "katana" else "recarga" if gun() else "swish", world.focus(), -8.0)
	else:
		if is_instance_valid(up):
			up.goal = 0.0
		world.powers.stop_all()
	changed.emit()


## El boton del puño: pega siempre a mano limpia, tenga lo que tenga elegido.
func punch() -> void:
	if not can():
		draw(true)
		return
	if cur() != "puños":
		choose("puños")
	press(0)


## Botones: 0 disparar o pegar, 1 apuntar, 2 recargar. Con poderes, uno para cada uno.
func press(k: int) -> void:
	if not out:
		draw(true)
		if k > 0:
			return
	if not out:
		return
	if cur() == "poderes":
		if k == 3:
			world.powers.last()
		else:
			world.powers.use(k)
		return
	match k:
		0:
			trigger = true
			_tap = 0.6 if gun() else 0.0
		1:
			if gun():
				aiming = not aiming
		2: _reload()


## Apuntar mientras se mantiene apretado (mouse y mando).
func aim(on: bool) -> void: aiming = on and out and gun()


func release(k: int) -> void:
	if k == 0:
		trigger = false


func _reload() -> void:
	var s := spec()
	if not gun() or reload_t > 0.0 or mag() >= int(s.mag) or ammo() <= 0 and not Life.free_mode():
		return
	reload_t = 1.25
	if up:
		up.once("u_reload", 1.3)
	AudioManager.at(self, "recarga", world.focus(), -4.0)
	changed.emit()


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	_cd -= dt
	hit_t = maxf(0.0, hit_t - dt)
	hot_t = maxf(0.0, hot_t - dt)
	_combo_t -= dt
	if out and not can():
		draw(false)
	if not out:
		if is_instance_valid(up) and up.id != "" and up.weight < 0.05:
			up.wield("")
		world.cam.aim = 0.0
		return
	var w := world.walker
	if not is_instance_valid(up) or up.get_parent() != w.human.skeleton:
		up = Upper.of(w.human)
	up.wield(cur() if spec().get("mesh", "") != "" else "")
	if reload_t > 0.0:
		reload_t -= dt
		if reload_t <= 0.0:
			var need := int(spec().mag) - mag()
			var got := need if Life.free_mode() else mini(need, ammo())
			data().mag[cur()] = mag() + got
			if not Life.free_mode():
				data().own[cur()] = ammo() - got
			changed.emit()
	if gun():
		_gun(dt)
	else:
		up.goal = 0.0
		w.strafe = false
		world.cam.aim = 0.0
		if spec().get("melee", false):
			_melee(dt)


# --------------------------------------------------------------- de fuego

func _gun(_dt: float) -> void:
	var w := world.walker
	var s := spec()
	var ready := aiming or hot_t > 0.0 or trigger or _tap > 0.0
	w.strafe = ready
	up.goal = 1.0 if ready else 0.0
	up.pitch = clampf(world.cam.pitch + 0.03, -0.9, 0.9)
	up.yaw = wrapf(world.cam.yaw - w.facing, -PI, PI)
	world.cam.aim = 1.0 if aiming else 0.0
	world.cam.zoom = float(s.get("zoom", 44.0))
	if ready:
		_warn -= _dt
		if _warn <= 0.0 and world.combat.people(world.focus(), 14.0).size() > 0:
			_warn = 18.0
			world.heat.crime("weapon", world.focus())
	_tap = maxf(0.0, _tap - _dt)
	if not trigger and _tap <= 0.0:
		_was = false
		return
	if _was and not s.get("auto", false) or _cd > 0.0 or reload_t > 0.0 or up.weight < 0.75:
		return
	_was = true
	_tap = 0.0
	if mag() <= 0:
		AudioManager.at(self, "lock", world.focus(), -8.0, 1.5)
		_reload()
		_cd = 0.3
		return
	_cd = float(s.rate)
	hot_t = 1.6
	data().mag[cur()] = mag() - 1
	_shoot(s)
	changed.emit()


func _shoot(s: Dictionary) -> void:
	var c := world.cam.global_transform
	var far: float = s.range
	var from := c.origin
	var dir := -c.basis.z
	var skip := maxf(0.0, dir.dot(world.walker.eye() - from))      # nada entre la camara y el jugador cuenta
	from += dir * skip
	dir = assist(from, dir, far, 0.045 if aiming else 0.10)
	var tip := up.tip()
	var n: int = s.get("pellets", 1)
	var any := false
	var struck := {}
	for i in n:
		var sp: float = float(s.spread) * (0.45 if aiming else 1.0) * (1.0 + world.walker.speed * 0.12)
		var d := (dir + c.basis.x * randf_range(-sp, sp) + c.basis.y * randf_range(-sp, sp)).normalized()
		var h := world.combat.ray(from, d, far)
		var end: Vector3 = h.pos if not h.is_empty() else from + d * far
		if i < 4:
			world.fx.beam(tip, end, 0.014, Color(1.0, 0.9, 0.62), 0.07)
		if h.is_empty():
			continue
		if h.kind in ["walk", "body", "folk", "friend", "eco"]:
			any = true
			if not struck.has(h.ref):
				struck[h.ref] = true
				world.combat.strike(h.kind, h.ref, d * float(s.power), float(s.secs), s.crime, float(s.dmg) * (n * 0.6 if n > 1 else 1.0))
		elif Combat.is_car(h.kind):
			any = true
			world.fx.sparks(h.pos, 0.6)
			if i == 0:
				AudioManager.at(self, "golpe_metal", h.pos, -6.0, randf_range(0.9, 1.2))
			world.combat.dent(h.kind, h.ref, float(s.dmg), d * 0.05 if n == 1 else d * 0.25, h.pos)
		elif i < 3:
			world.fx.sparks(h.pos + h.n * 0.03, 0.35, Color(0.9, 0.85, 0.75))
	if any:
		hit_t = 0.25
	world.fx.flash(tip, Color(1.0, 0.82, 0.5), 2.6)
	up.once("u_shoot", 1.6)
	up.kick = float(s.kick)
	world.cam.pitch = clampf(world.cam.pitch + float(s.kick) * 0.12, -1.35, 0.75)
	AudioManager.at(self, s.sound, tip, 0.0, randf_range(0.96, 1.04), 140.0)
	Haptics.pulse(18, 0.6)
	world.heat.crime("shot", world.focus())
	world.combat.panic(world.focus(), 38.0)
	world.net.fired(cur(), tip, tip + dir * minf(far, 60.0))


## Ayuda de punteria: si hay alguien casi en la mira, se corrige hacia el pecho.
func assist(from: Vector3, dir: Vector3, far: float, wide: float) -> Vector3:
	var best := wide
	var o := dir
	for t: Array in world.combat.people(from, minf(far, 60.0)):
		var d: Vector3 = t[2] + Vector3.UP * 1.15 - from
		if d.length() < 0.8:
			continue
		var a := dir.angle_to(d)
		if a < best and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 0.97, 1)).is_empty():
			best = a
			o = d.normalized()
	return o


# --------------------------------------------------------------- cuerpo a cuerpo

func _melee(dt: float) -> void:
	var w := world.walker
	if not _swing.is_empty():
		_swing.t += dt
		if _swing.t >= _swing.at and not _swing.done:
			_swing.done = true
			_land()
		if _swing.t >= _swing.len:
			_swing = {}
		return
	if not trigger or w.busy() or not w.is_on_floor():
		return
	trigger = false
	if _combo_t <= 0.0:
		_combo = 0
	var mv: Array = spec().moves[_combo % spec().moves.size()]
	_combo += 1
	_combo_t = float(mv[3]) + 0.55
	# Se acomoda solo hacia el que tiene mas cerca
	var near := nearest(3.6)
	var piso: bool = not near.is_empty() and world.combat._lying(near)
	if piso:      # ya esta en el piso: lo remata ahi, con el pie o con el filo hacia abajo
		mv = ["u_sword", 1.5, 0.30, 0.62] if spec().get("mesh", "") != "" else ["pisoton", 1.0, 0.27, 0.56]
		_combo_t = float(mv[3]) + 0.55
		near = [near[0], near[1], world.combat.chest(near)]
	var yaw := w.facing
	if not near.is_empty():
		var d: Vector3 = near[2] - w.global_position
		yaw = atan2(-d.x, -d.z)
	elif w.move.length() > 0.2:
		yaw = world.cam.yaw + atan2(-w.move.x, w.move.y)
	var go := Vector3(-sin(yaw), 0, -cos(yaw)) * 3.2
	if piso:      # se para al costado del pecho, no arriba de las piernas
		var eje := Vector3(sin(float(t_yaw(near))), 0, cos(float(t_yaw(near))))
		var lado := Vector3(eje.z, 0, -eje.x)
		if lado.dot(w.global_position - near[2]) < 0.0:
			lado = -lado
		var va: Vector3 = (near[2] + lado * 0.46 - w.global_position) * Vector3(1, 0, 1)
		go = (va / 0.2).limit_length(9.0)
		yaw = atan2(lado.x, lado.z)
	elif not near.is_empty():
		go = Vector3(-sin(yaw), 0, -cos(yaw)) * clampf((w.global_position.distance_to(near[2]) - 0.95) / 0.2, 0.0, 9.0)
	w.facing = yaw
	w.push(go, 0.2)
	w.act(mv[0], float(mv[3]))
	w.human.anim.speed_scale = float(mv[1])
	_swing = {"t": 0.0, "at": float(mv[2]), "len": float(mv[3]), "done": false}
	AudioManager.at(self, "silbido_%d" % (randi() % 4), w.global_position, -2.0)
	world.net.swung(mv[0])


func t_yaw(t: Array) -> float: return float(t[1].yaw) if t[0] in ["walk", "body"] else world.walker.facing


func nearest(r: float) -> Array:
	var w := world.walker
	var best := []
	var bd := INF
	var fw := Vector3(-sin(w.facing), 0, -cos(w.facing))
	for t: Array in world.combat.people(w.global_position, r):
		var d: Vector3 = t[2] - w.global_position
		var k := d.length() * (1.0 if d.normalized().dot(fw) > 0.2 else 1.8)
		if k < bd and absf(d.y) < 1.5:
			bd = k
			best = t
	return best


func _land() -> void:
	var w := world.walker
	var s := spec()
	var fw := Vector3(-sin(w.facing), 0, -cos(w.facing))
	var any := false
	if s.get("arc", false):
		world.fx.arc(w.global_position + Vector3.UP * 1.1, fw, float(s.reach), Color(0.85, 0.95, 1.0), 0.16, 0.5 if _combo % 2 == 0 else -0.5)
	for t: Array in world.combat.people(w.global_position, float(s.reach) + 0.3):
		var piso := world.combat._lying(t)
		var d: Vector3 = ((world.combat.chest(t) if piso else t[2]) - w.global_position) * Vector3(1, 0, 1)
		if piso:
			if d.length() > maxf(1.15, float(s.reach) * 0.8):
				continue
			any = true
			world.combat.strike(t[0], t[1], fw * 0.5, float(s.secs), s.crime, float(s.dmg) * 1.4)
			break
		if d.length() > 0.5 and d.normalized().dot(fw) < 0.35 or absf(t[2].y - w.global_position.y) > 1.6:
			continue
		any = true
		world.combat.strike(t[0], t[1], (fw + d.normalized() * 0.5).normalized() * float(s.power), float(s.secs), s.crime, float(s.dmg))
		if not s.get("arc", false):
			break
	if any:
		hit_t = 0.25
		AudioManager.at(self, "golpe_%d" % (randi() % 5), w.global_position + fw, 0.0)
		Haptics.pulse(25, 0.7)
		world.combat.panic(w.global_position, 12.0)
		return
	var h := world.combat.ray(w.global_position + Vector3.UP * 0.9, fw, float(s.reach))
	if not h.is_empty() and Combat.is_car(h.kind):
		world.fx.sparks(h.pos, 0.8)
		AudioManager.at(self, "golpe_metal", h.pos, -2.0)
		world.combat.dent(h.kind, h.ref, float(s.dmg), fw * 0.2, h.pos)

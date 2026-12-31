class_name Heat
extends Node3D
## Busqueda policial con estrellas. Un delito cuenta si alguien lo ve: el testigo llama y a los segundos salen los patrulleros.
## Mientras te ven, siguen; si los perdes de vista las estrellas parpadean y se van solas al rato.
## Con una o dos te detienen; de tres para arriba tambien tiran. Si te bajan, te despertas en el hospital.

signal changed

const CRIMES := {      ## delito -> [puntos, texto]
	"steal": [1.0, "Robo de vehículo"], "hit": [1.0, "Atropello"], "punch": [0.7, "Pelea en la calle"], "weapon": [0.6, "Arma a la vista"],
	"shot": [1.4, "Disparos"], "wound": [1.6, "Ataque armado"], "power": [1.0, "Poderes en la vía pública"], "wreck": [0.8, "Daños"], "ram": [1.6, "Choque a un patrullero"], "cop": [2.6, "Ataque a un policía"],
	"kill": [2.4, "Homicidio"], "kill_cop": [3.4, "Mataste a un policía"]}
const STEP := [0.0, 0.95, 2.6, 5.4, 9.5, 15.0]      ## puntos para cada estrella
const PATROLS := [0, 1, 2, 2, 3, 3]
const TOP := [0.0, 23.0, 27.0, 31.0, 35.0, 39.0]
const SEE_CAR := 62.0
const SEE_COP := 38.0

var world: OpenWorld
var stars := 0
var points := 0.0
var seen := false
var spot := Vector3.ZERO           ## ultimo lugar donde lo vieron
var lost := 0.0                    ## cuanto lleva perdido
var need := 1.0                    ## cuanto hace falta para que abandonen
var arrest := 0.0                  ## 0..1
var ram := false
var call_t := 0.0                  ## testigo llamando
var cars: Array[Patrol] = []
var quiet := false                 ## en escenas de la historia no cuenta
var _calls: Array = []
var _look_t := 0.0
var _send_t := 0.0
var _who := ""
var _busy := false
var _around := Vector3.ZERO
var _around_t := 0.0


func setup(w: OpenWorld) -> void:
	world = w
	for i in (2 if GraphicsSettings.level == 0 else 3):
		var p := Patrol.new()
		p.name = "Patrulla%d" % i
		add_child(p)
		p.setup(w, self, i)
		cars.append(p)


func on() -> bool: return stars > 0 or call_t > 0.0
func active() -> Array[Patrol]: return cars.filter(func(p: Patrol) -> bool: return p.on)


## Algo que no se debe hacer. Sin testigos cerca no pasa nada.
func crime(kind: String, at: Vector3) -> void:
	if quiet or world.story.on or not SaveSystem.setting("police") or _busy:
		return
	var c: Array = CRIMES[kind]
	if stars > 0 and seen or kind in ["ram", "cop", "kill_cop"]:
		_raise(c[0], c[1])
		spot = at
		return
	if not _witness(at, 55.0 if kind in ["shot", "wound", "kill"] else 32.0):
		return
	_calls.append([c[0], c[1]])
	if call_t <= 0.0:
		call_t = 4.0
		spot = at
		Life.notify("Alguien te vio", "%s: están llamando a la policía." % c[1], "warn")
	changed.emit()


func _witness(at: Vector3, r: float) -> bool:
	for k in world.crowd.folk:
		if k.used and k.state != "down" and k.pos.distance_to(at) < r:
			return true
	for b in world.extras.people:
		if b.on and b.mode != "down" and b.pos.distance_to(at) < r:
			return true
	if world.in_tokyo() and world.shib.folk.count_near(at, r) > 0:
		return true
	for c: Dictionary in world.traffic.list:
		if c.xf.origin.distance_to(at) < r and not c.has("gone") and not TrafficKit.es_moto(c.m):
			return true
	return false


func _raise(k: float, why: String) -> void:
	points += k
	var n := 0
	for i in range(1, 6):
		if points >= STEP[i] - 0.001:
			n = i
	if n > stars:
		if stars == 0:
			_send_t = 1.0
			_who = _face()
		stars = n
		lost = 0.0
		need = 11.0 + 8.0 * stars
		AudioManager.ui("sirena_corta", -8.0)
		Life.notify("Te buscan: %s" % "★".repeat(stars), why, "bad")
	lost = 0.0
	changed.emit()


## Como lo describio el testigo: si cambia de auto o de ropa lo buscan peor.
func _face() -> String:
	var l: Dictionary = Life.s.look
	return "%s/%s/%s" % [world.fleet.uid if world.fleet.driving else "", l.get("outfit", ""), l.get("top", "")]


func _zona() -> String:
	var n := ShibuyaPlan.name_of(world.focus())
	return n if n != "" else "la ruta"


func clear(msg := "") -> void:
	var was := stars
	stars = 0
	points = 0.0
	lost = 0.0
	arrest = 0.0
	call_t = 0.0
	seen = false
	_calls.clear()
	for p in cars:
		if p.on:
			p.goal = Vector3.INF
	for b in world.extras.cops():
		if world.extras._seen(b.pos):
			b.mode = "stand"
		else:
			world.extras._off(b)
	if was > 0 and msg != "":
		Life.notify(msg, "", "good")
	changed.emit()


func obstacles(o: Array) -> void:
	for p in cars:
		if p.on:
			o.append([p.position, 1.0, 2.4])


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	if call_t > 0.0:
		call_t -= dt
		if call_t <= 0.0:
			for c: Array in _calls:
				_raise(c[0], c[1])
			_calls.clear()
			seen = false
	if stars == 0:
		_retire()
		return
	var p := world.focus()
	var in_car := world.fleet.driving != null
	var sp := world.fleet.driving.linear_velocity.length() if in_car else world.walker.speed
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = 0.25
		seen = _sees(p)
		if seen:
			spot = p
			_who = _face()
	if seen:
		lost = maxf(0.0, lost - dt * 6.0)
		need = 11.0 + 8.0 * stars
	else:
		var k := 1.0
		if world.insides.at != "":
			k += 0.6
		if _face() != _who:
			k += 0.9
		if p.distance_to(spot) > 160.0:
			k += 0.6
		lost += dt * k
		if lost >= need:
			clear("Los perdiste")
			Life.add_rep(1.0)
			return
	ram = in_car and (stars >= 2 or sp > 9.0)
	_send(dt, p)
	_orders(dt, p, in_car, sp)
	_arrest(dt, p, in_car, sp)


func _sees(p: Vector3) -> bool:
	if world.insides.is_flat() or world.ride.on and world.ride.train.dark():
		return false
	var sp := get_world_3d().direct_space_state
	var eye := p + Vector3.UP * 1.1
	for c in cars:
		if c.on and not c.dead() and c.position.distance_to(p) < SEE_CAR and sp.intersect_ray(PhysicsRayQueryParameters3D.create(c.position + Vector3.UP * 1.3, eye, 1)).is_empty():
			return true
	for b in world.extras.cops():
		if b.mode != "down" and b.pos.distance_to(p) < SEE_COP and sp.intersect_ray(PhysicsRayQueryParameters3D.create(b.pos + Vector3.UP * 1.5, eye, 1)).is_empty():
			return true
	return false


## Manda patrulleros: aparecen sobre una calle, fuera de la vista. El que quedo lejos o trabado vuelve a salir de otro lado.
func _send(dt: float, p: Vector3) -> void:
	_send_t -= dt
	for c in cars:
		if c.on and (c.position.distance_to(p) > 260.0 or c.dead() and c._idle > 6.0 and (c._idle > 30.0 or not world.extras._seen(c.position)) or c.stuck > 1.2 and c.position.distance_to(p) > 45.0 and not world.extras._seen(c.position)):
			c.off()
	if _send_t > 0.0 or world.insides.is_flat():
		return
	_send_t = 1.6
	if active().filter(func(c: Patrol) -> bool: return not c.dead()).size() >= mini(PATROLS[stars], cars.size()):
		return
	var free: Patrol = null
	for c in cars:
		if not c.on:
			free = c
			break
	var xf := _entry(p)
	if xf.origin != Vector3.INF and free:
		free.top = TOP[stars]
		free.appear(xf)


func _entry(p: Vector3) -> Transform3D:
	var l: Traffic = world.via.traffic if ViaPlan.side(p) and ViaPlan.on(p) else world.traffic
	var best := Transform3D(Basis.IDENTITY, Vector3.INF)
	var score := INF
	for i in 14:
		var c := l._somewhere(p)
		if c.is_empty():
			continue
		var xf := l._pose(c, c.u)
		var d := xf.origin.distance_to(p)
		if d < 55.0 or d > 200.0 or world.extras._seen(xf.origin) and d < 130.0:
			continue
		var clear_ := true
		for o: Dictionary in l.list:
			if o.xf.origin.distance_squared_to(xf.origin) < 64.0:
				clear_ = false
				break
		if clear_ and absf(d - 90.0) < score:
			score = absf(d - 90.0)
			best = xf
	if best.origin != Vector3.INF:      # que venga hacia el jugador
		if (-best.basis.z).dot(p - best.origin) < 0.0:
			best.basis = best.basis.rotated(Vector3.UP, PI)
	return best


## Que hace cada patrullero y cada policia.
func _orders(dt: float, p: Vector3, in_car: bool, sp: float) -> void:
	var slow := sp < (3.0 if in_car else 99.0)
	_around_t -= dt
	if _around_t <= 0.0:
		_around_t = 7.0
		_around = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(20.0, 60.0)
	for c in cars:
		if not c.on or c.dead():
			continue
		c.top = TOP[stars]
		c.goal = p if seen else spot + _around.rotated(Vector3.UP, c._n * 2.1)
		var d := c.position.distance_to(p)
		var mine: Extras.Body = null
		for b in world.extras.cops():
			if b.from == c:
				mine = b
		c.parked = false
		if mine:
			c.parked = true
			if mine.mode != "down":
				var away := mine.pos.distance_to(p)
				if in_car and sp > 5.0 or away > 42.0 or not seen and lost > 4.0:      # vuelve al auto
					mine.goal = c.global_transform * Vector3(-1.5, 0, 0)
					mine.speed = 5.6
					mine.mode = "go"
					if mine.pos.distance_to(mine.goal) < 1.4 or mine.pos.distance_to(c.position) > 60.0:
						world.extras._off(mine)
						c.crew = 1
						c.parked = false
						c.stuck = 0.0
				else:
					_cop(mine, dt, p, in_car, away)
		elif seen and slow and d < (16.0 if not in_car else 11.0) and c.crew > 0 and insides_ok():
			c.parked = true
			if absf(c.v) < 1.0:
				var b := world.extras._take(true)
				if b:
					c.crew = 0
					var door := c.global_transform * Vector3(-1.55, 0, -0.2)
					world.extras.put(b, door, c.yaw + PI * 0.5, "go")
					b.from = c
					AudioManager.at(self, "car_door", door, -4.0)


func insides_ok() -> bool: return world.insides.at == "" or not world.insides.is_flat()


func _cop(b: Extras.Body, dt: float, p: Vector3, in_car: bool, away: float) -> void:
	var shoot := stars >= 3
	var up := Upper.of(b.h)
	up.wield("pistola" if shoot else "")      # desenfunda recien cuando la cosa es seria
	up.goal = 1.0 if shoot and seen and away < 26.0 and away > 3.0 else 0.0
	up.yaw = 0.0
	up.pitch = clampf(atan2(p.y - b.pos.y - 0.2, maxf(away, 1.0)), -0.6, 0.6)
	b.speed = 5.9 if stars < 3 else 6.4
	b.shot -= dt
	if shoot and away < 24.0 and away > 4.0 and seen:
		b.goal = Vector3.INF if away < 17.0 else p
		b.mode = "go"
		var to := p - b.pos
		b.yaw = atan2(-to.x, -to.z)
		if b.shot <= 0.0 and world.safe_t <= 0.0:
			b.shot = randf_range(1.1, 1.9)
			_fire(b, p, in_car, away)
	else:
		b.mode = "go"
		b.goal = p + (b.pos - p).normalized() * (1.0 if not in_car else 1.9)


func _fire(b: Extras.Body, p: Vector3, in_car: bool, away: float) -> void:
	var from := b.pos + Vector3.UP * 1.42 - Basis(Vector3.UP, b.yaw).z * 0.55
	var sp := world.fleet.driving.linear_velocity.length() if in_car else world.walker.speed
	var hit := randf() < clampf(0.75 - away * 0.018 - sp * 0.035, 0.08, 0.7)
	var to := p + Vector3(0, 1.1, 0) + (Vector3.ZERO if hit else Vector3(randf_range(-1, 1), randf_range(-0.2, 1.0), randf_range(-1, 1)) * 1.6)
	var block := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if not block.is_empty():
		to = block.position
		hit = false
	var up := Upper.of(b.h)
	up.kick = 0.16
	from = up.tip()
	world.fx.beam(from, to, 0.012, Color(1.0, 0.9, 0.6), 0.08)
	world.fx.flash(from, Color(1.0, 0.8, 0.5), 2.0)
	AudioManager.at(self, "tiro_pistola", from, 0.0, randf_range(0.95, 1.05), 90.0)
	if hit:
		world.hurt_me(3.0 + stars, from, in_car)


func _arrest(dt: float, p: Vector3, in_car: bool, sp: float) -> void:
	var close := false
	if stars <= 2 and not world.net.duo.riding and not world.ride.on:
		for b in world.extras.cops():
			if b.mode != "down" and b.pos.distance_to(p) < (2.9 if in_car else 1.8) and absf(b.pos.y - p.y) < 2.0:
				close = true
	if close and sp < (1.5 if in_car else 6.5):
		arrest += dt / 2.6
		if arrest >= 1.0:
			bust()
	else:
		arrest = maxf(0.0, arrest - dt * 0.9)


## Lo detienen: multa, le sacan el auto robado y las armas quedan guardadas; sale por la puerta de la comisaria mas cercana.
func bust() -> void:
	if _busy:
		return
	_busy = true
	var n := stars
	Cronica.anota("POLICIALES", "La policía cerró una persecución en %s" % _zona(), "persecucion")
	await world.ui.fade(func() -> void:
		world.ui.close()
		world.jobs.abort("")
		var stolen := world.fleet.borrowed_why == "stolen"
		if world.fleet.driving:
			world.leave_car(true)
		if stolen:
			world.fleet.return_borrowed()
		clear()
		var cost := 150.0 * n
		if Life.bank.can(cost):
			Life.bank.pay(cost, "Multa policial")
		else:
			Life.bank.bill("Multa policial", cost)
		Life.add_rep(-4.0 * n)
		Life.advance(60.0 * n)
		var at := station(world.focus())
		world.teleport(at[0], at[1])
		Life.notify("Detenido", "Pagaste %s y te dejaron ir.%s" % [Life.money(cost), " El auto volvió a su dueño." if stolen else ""], "bad"), 1.2)
	_busy = false


## Comisaria mas cercana: los koban de los barrios, ciudades y pueblos, o la del Nucleo.
static func station(p: Vector3) -> Array:
	var v := CityPlan.refuge(p, ["koban", "bank"] if ShibuyaPlan.zone(p) == "" else ["koban"])
	return [v.out + Vector3.UP * 0.2, CityPlan.venue_yaw(v)]


## Ya no lo buscan: los patrulleros se van despacio y desaparecen lejos de la vista.
func _retire() -> void:
	for c in cars:
		if c.on:
			c.top = 9.0
			if c.goal == Vector3.INF:
				c.parked = false
				c.goal = c.position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 160.0
				c._siren.stop()
				c.parked = false
				c.stuck = 0.0
			if not world.extras._seen(c.position) or c.position.distance_to(world.focus()) > 110.0:
				c.off()
	for b in world.extras.cops():
		if not world.extras._seen(b.pos) or b.pos.distance_to(world.focus()) > 70.0:
			world.extras._off(b)

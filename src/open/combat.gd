class_name Combat
extends Node3D
## A quien alcanza un golpe, un tiro o un poder, y que le pasa. Junta peatones, multitud de los barrios, conductores, policias, autos,
## patrulleros y amigos conectados (solo si los dos aceptaron). Los chicos no se pueden apuntar ni golpear.
## Cada persona aguanta cierto daño: un golpe la voltea y se levanta; cuando se le acaba la vida no se levanta mas y se desvanece en luces
## (sin sangre). Los autos se prenden fuego y estallan, y la explosion alcanza a los de al lado.

var world: OpenWorld
var _scream := 0.0
var magic := false               ## lo que se esta repartiendo sale de un poder: pega mucho mas fuerte
var kills := 0

const LIFE := {"walk": 36.0, "folk": 36.0, "body": 36.0, "cop": 85.0}
const MAGIC := 5.0
const FUSE := 3.2                ## segundos entre que se prende fuego y estalla
const REST := 9.0                ## cuanto queda en el piso antes de desvanecerse
var _fires: Array = []           ## [auto o patrullero, segundos, estalla]
var _gone: Array = []            ## objetos rotos que vuelven cuando nadie mira: [sectores, lista, solidos, maquinas, segundos, lugar]


func setup(w: OpenWorld) -> void: world = w
func _process(dt: float) -> void:
	_scream -= dt
	_burn(dt)
	for i in range(_gone.size() - 1, -1, -1):
		_gone[i][4] -= dt
		if _gone[i][4] <= 0.0:
			if not is_instance_valid(_gone[i][0]) or (_gone[i][5] as Vector3).distance_to(world.focus()) > 140.0:
				_mend(_gone[i])
				_gone.remove_at(i)


## Personas a menos de `r`: [clase, quien, lugar de los pies].
func people(p: Vector3, r: float) -> Array:
	var o := []
	for k in world.crowd.folk:
		if k.used and not k.dead and not k.h.look.has("kid") and k.pos.distance_to(p) < r:
			o.append(["walk", k, k.pos])
	for b in world.extras.people:
		if b.on and not b.dead and b.pos.distance_to(p) < r:
			o.append(["body", b, b.pos])
	for b in world.echoes.people:
		if b.on and not b.mode in ["gone", "rise"] and b.pos.distance_to(p) < r:
			o.append(["eco", b, b.pos])
	if world.in_tokyo():
		for f in world.shib.folk.folk:
			if f.i >= 0 and not f.dead and not world.shib.folk.escolar(f):
				var q := world.shib.folk.at(f)
				if q.distance_to(p) < r:
					o.append(["folk", f, q])
	for id: int in world.net.friends:
		var f: Dictionary = world.net.friends[id]
		if f.car == null and f.node.visible and world.net.fights(f) and f.to.is_finite() and f.to.distance_to(p) < r:
			o.append(["friend", id, f.node.global_position])
	return o


## Autos a menos de `r`: [clase, cual, lugar].
func cars(p: Vector3, r: float) -> Array:
	var o := []
	for c: Dictionary in world.traffic.list:
		if not c.has("gone") and c.xf.origin.distance_to(p) < r:
			o.append(["car", c, c.xf.origin])
	for q in world.heat.active():
		if q.position.distance_to(p) < r:
			o.append(["patrol", q, q.position])
	for id: String in world.fleet.cars:
		var v: Vehicle = world.fleet.cars[id]
		if is_instance_valid(v) and v != world.fleet.driving and not v.has_meta("burnt") and v.global_position.distance_to(p) < r:
			o.append(["own", v, v.global_position])
	for e: Array in world.calles().parked:
		if absf(e[1].origin.x - p.x) < r and e[1].origin.distance_to(p) < r:
			o.append(["parked", e, e[1].origin])
	return o


## Medidas de cualquier auto: [ancho, alto, largo, lugar].
func _size(kind: String, ref: Variant) -> Array:
	match kind:
		"car": return [ref.w, ref.h, ref.len, ref.xf]
		"patrol": return [ref.box.w, ref.box.h, ref.box.len, ref.global_transform]
		"own": return [ref.config.size.x, ref.config.size.y, ref.config.size.z, ref.global_transform]
	var i := TrafficKit.info(ref[0])
	return [float(i.W), float(i.H), float(i.L), ref[1]]


static func is_car(kind: String) -> bool: return kind in ["car", "patrol", "own", "parked"]


## Lo primero que toca una linea: {} si nada. `fat` ensancha a las personas (ayuda de punteria y poderes gruesos).
func ray(from: Vector3, dir: Vector3, far: float, fat := 0.0) -> Dictionary:
	var best := {}
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * far, 1))
	if not hit.is_empty():
		far = hit.position.distance_to(from)
		best = {"kind": "wall", "ref": null, "pos": hit.position, "n": hit.normal, "d": far}
	for t: Array in people(from + dir * minf(far, 60.0) * 0.5, minf(far, 60.0) * 0.5 + 3.0):
		var d := dir.dot(t[2] + Vector3.UP * 0.95 - from)
		if d < 0.3 or d > far:
			continue
		var q := from + dir * d
		if _lying(t):      # en el piso: se le apunta abajo
			if Vector2(q.x - t[2].x, q.z - t[2].z).length() < 0.8 + fat and q.y < t[2].y + 0.55 + fat and q.y > t[2].y - 0.2:
				far = d
				best = {"kind": t[0], "ref": t[1], "pos": q, "n": -dir, "d": d}
			continue
		if Vector2(q.x - t[2].x, q.z - t[2].z).length() < 0.27 + fat and q.y > t[2].y - 0.1 - fat and q.y < t[2].y + 1.78 + fat:
			far = d
			best = {"kind": t[0], "ref": t[1], "pos": q, "n": -dir, "d": d}
	for t: Array in cars(from + dir * far * 0.5, far * 0.5 + 8.0):
		var b := _size(t[0], t[1])
		var xf: Transform3D = b[3]
		var inv := xf.affine_inverse()
		var q: Variant = AABB(Vector3(-b[0] * 0.5, 0.15, -b[2] * 0.5), Vector3(b[0], maxf(float(b[1]) - 0.2, 0.8), b[2])).intersects_segment(inv * from, inv * (from + dir * far))
		if q != null:
			var g: Vector3 = xf * (q as Vector3)
			far = g.distance_to(from)
			best = {"kind": t[0], "ref": t[1], "pos": g, "n": -dir, "d": far}
	return best


## Si ya esta en el piso (golpeado, no muerto).
func _lying(t: Array) -> bool:
	match t[0]:
		"walk": return t[1].state == "down"
		"body": return t[1].mode == "down"
		"folk": return t[1].down == 1
	return false


## Donde tiene el pecho alguien que esta en el piso.
func chest(t: Array) -> Vector3:
	if t[0] in ["walk", "body"] and is_instance_valid(t[1].h):
		var sk: Skeleton3D = t[1].h.skeleton
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 Spine2")).origin
	return t[2]


## Suma daño a una persona. Devuelve true si se le acabo la vida.
func _wound(ref: Object, kind: String, dmg: float) -> bool:
	ref.hurt += dmg * (MAGIC if magic else 1.0)
	if ref.hurt < LIFE[kind]:
		return false
	ref.dead = true
	kills += 1
	Life.stat("kills")
	return true


## Golpea a una persona: cae para el lado de `push`. `crime` es el delito que cuenta ("" si ninguno).
func strike(kind: String, ref: Variant, push: Vector3, secs: float, crime: String, dmg := 14.0) -> void:
	var at := Vector3.ZERO
	var girl := false
	var dead := false
	var cop := false
	match kind:
		"walk":
			at = ref.pos
			girl = ref.h.look.sex == "f"
			dead = _wound(ref, "walk", dmg)
			world.crowd.strike(ref, push, REST if dead else secs)
		"body":
			at = ref.pos
			girl = ref.h.look.sex == "f"
			dead = _wound(ref, "cop" if ref.cop else "body", dmg)
			world.extras.strike(ref, push, REST if dead else secs)
			cop = ref.cop
			if cop:
				crime = "cop"
				if dead and ref.from is Patrol:
					ref.from.empty = true
		"eco":
			world.echoes.wound(ref, push, dmg)
			world.powers.charge(6.0)
			return
		"folk":
			at = world.shib.folk.at(ref)
			dead = _wound(ref, "folk", dmg)
			world.shib.folk.strike(ref, push, REST if dead else secs)
		"friend":
			at = world.net.friends[ref].node.global_position
			world.net.harm(ref, push, dmg)
			crime = ""
		_: return
	world.powers.charge(5.0)
	world.fx.stars(at + Vector3.UP * 1.2, 0.8)
	if _scream <= 0.0 and kind != "friend":
		_scream = 0.5
		AudioManager.at(self, "gasp", at, -4.0, 1.0 if girl else 0.8)
	if dead:
		fade(at)
	if crime != "":
		world.heat.crime(crime, at)
		if dead:
			world.heat.crime("kill_cop" if cop else "kill", at)
		Life.add_rep(-4.0 if dead else -1.0)


## Se desvanece en luces justo antes de desaparecer.
func fade(at: Vector3) -> void:
	get_tree().create_timer(REST - 0.5, false).timeout.connect(func() -> void:
		if is_inside_tree():
			world.fx.stars(at + Vector3.UP * 0.4, 1.6, Color(0.7, 0.85, 1.0))
			world.fx.stars(at + Vector3.UP * 0.9, 1.1, Color(1.0, 0.9, 0.7)))


## Daño a un auto. `push` es el cambio de velocidad. Con poco aguante el conductor escapa y se prende fuego; a los segundos estalla.
func dent(kind: String, ref: Variant, dmg: float, push: Vector3, at: Vector3) -> void:
	if magic:
		dmg *= MAGIC
	match kind:
		"patrol":
			if ref.wreck:
				return
			ref.slide += push * 0.7
			ref.hp -= dmg
			world.heat.crime("cop", at)
			if ref.hp <= 0.0:
				_light(ref, 0.0)
			elif ref.hp <= 90.0:
				_light(ref, FUSE)
			return
		"own":
			var v: Vehicle = ref
			var c := world.fleet.rec(v.get_meta("uid"))
			if v.has_meta("burnt") or c.is_empty():
				return
			v.frozen = false
			v.apply_impulse(push * v.mass, at - v.global_position)
			c.body = maxf(4.0, float(c.body) - dmg * 0.6)
			if float(c.body) <= 14.0:
				_light(v, 0.0 if dmg > 90.0 else FUSE)
			return
		"parked":      # deja de ser un adorno: pasa a ser un auto suelto, sin conductor
			var i: int = world.calles().parked.find_custom(func(e: Array) -> bool: return is_same(e, ref))
			if i < 0:
				return
			world.calles().take_parked(i)
			ref = world.traffic.loose(ref[0], ref[1], ref[2])
	var c: Dictionary = ref
	var hp := float(c.get("hp", 100.0)) - dmg
	c["hp"] = hp
	if push.length() > 0.8:
		world.traffic.crash.push(c, push, at)
	if hp <= 40.0 and not c.has("left") and not TrafficKit.es_moto(c.m):
		c["left"] = true
		if not c.has("free"):
			world.traffic.crash.push(c, push + Vector3(0.01, 0, 0), at)
		c.free["broken"] = true
		c.free["dmg"] = 20.0
		if hp > -60.0:      # si la rompio de una, no llega a bajarse
			world.extras.step_out(c, "run")
	if hp <= 0.0 and not c.has("burnt"):
		_light(c, 0.0 if hp < -30.0 else FUSE * randf_range(0.35, 0.8))
	elif hp <= 25.0 and not c.has("burnt"):
		_light(c, FUSE * randf_range(1.0, 1.5))
	elif push.length() > 0.8 or dmg > 20.0:
		world.heat.crime("wreck", at)


## Prende fuego un auto: estalla a los `secs` segundos.
func _light(ref: Variant, secs: float) -> void:
	for f: Array in _fires:
		if is_same(f[0], ref):
			if f[2]:
				f[1] = minf(f[1], secs)
			return
	_fires.append([ref, secs, true, 0.0])


func ablaze(ref: Variant) -> bool:
	return _fires.any(func(f: Array) -> bool: return is_same(f[0], ref))


func _place_of(ref: Variant) -> Vector3:
	if ref is Dictionary:
		return ref.xf.origin if not ref.has("gone") else Vector3.INF
	return ref.global_position if is_instance_valid(ref) and (not ref is Patrol or ref.on) else Vector3.INF


func _burn(dt: float) -> void:
	for i in range(_fires.size() - 1, -1, -1):
		var f: Array = _fires[i]
		var at := _place_of(f[0])
		if not at.is_finite():
			_fires.remove_at(i)
			continue
		f[1] -= dt
		f[3] -= dt
		if f[3] <= 0.0:      # llamas y humo negro
			f[3] = 0.16
			var o := Vector3(randf_range(-0.7, 0.7), randf_range(0.7, 1.3), randf_range(-0.7, 0.7))
			world.fx.sparks(at + o, 1.8, Color(1.0, randf_range(0.35, 0.65), 0.12))
			world.fx.smoke(at + o + Vector3.UP * 0.6, 1.5, Color(0.10, 0.10, 0.12, 0.8))
		if f[1] > 0.0:
			continue
		if not f[2]:
			_fires.remove_at(i)
			continue
		f[2] = false
		f[1] = 11.0      # sigue ardiendo un rato
		_wreck(f[0], at)


func _wreck(ref: Variant, at: Vector3) -> void:
	if ref is Dictionary:
		ref["burnt"] = true
		ref["left"] = true
		ref["col"] = Color(0.012, 0.012, 0.014)
		ref["dirt"] = 1.0
		world.traffic.crash.push(ref, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), at)
		ref.free["broken"] = true
		ref.free["dmg"] = 20.0
		ref.free["vy"] = 6.5
	elif ref is Patrol:
		ref.blow()
	else:
		world.fleet.blow(ref)
	var was := magic
	magic = false
	boom(at + Vector3.UP * 0.6, 6.0, "wreck")
	magic = was


## Explosion de dibujo: luz, humo y un empujon a todo lo que haya cerca, incluido quien juega.
func boom(at: Vector3, r: float, crime := "wreck", c := Color(1.0, 0.6, 0.25)) -> void:
	world.fx.flash(at, c, 12.0)
	for i in 3:
		world.fx.sparks(at + Vector3(randf_range(-1, 1), i * 0.8, randf_range(-1, 1)), 4.0, c.lerp(Color(1.0, 0.85, 0.4), i * 0.4))
		world.fx.smoke(at + Vector3(randf_range(-1.4, 1.4), 0.5 + i * 1.1, randf_range(-1.4, 1.4)), 3.4, Color(0.14, 0.13, 0.14, 0.88))
	world.fx.ring(at, r, c, 0.5)
	world.fx.ring(at + Vector3.UP * 0.4, r * 0.6, Color.WHITE, 0.32)
	AudioManager.at(self, "explosion", at, 4.0, randf_range(0.9, 1.05), 220.0)
	var d := world.focus().distance_to(at)
	if d < 45.0:
		world.cam.kick = maxf(world.cam.kick, 0.28 * (1.0 - d / 45.0))
		world.cam.temblor = maxf(world.cam.temblor, 1.0 - d / 45.0)
	blast(at, r, 11.0, crime, c, 130.0)
	if d < r and world.insides.at == "":
		var k := 1.0 - 0.6 * d / r
		world.hurt_me(55.0 * k, at, world.fleet.driving != null)
		if world.fleet.driving == null and not world.powers.blocks(at):
			world.walker.knock(((world.focus() - at) * Vector3(1, 0, 1)).normalized() * 8.0 * k)
	panic(at, 55.0)


## Rompe lo que hay en la calle: tachos, carteles, bicicletas, expendedoras, macetas, arboles. Vuelve solo cuando el jugador esta lejos.
func smash(at: Vector3, r: float) -> int:
	var s: CitySectors = world.sectors
	if s == null or s.field == null:
		return 0
	if world.volcables:      # lo liviano no desaparece: vuela
		world.volcables.estalla(s, at, r)
	var lost := s.smash(at, r)
	if lost[0].is_empty():
		return 0
	for k in mini(lost[0].size(), 7):
		var p: Vector3 = lost[0][k][1].origin
		world.fx.sparks(p + Vector3.UP * 0.8, 1.8, Color(0.9, 0.8, 0.6))
		world.fx.smoke(p + Vector3.UP * 0.5, 1.2, Color(0.5, 0.48, 0.45, 0.7))
	AudioManager.at(self, "golpe_metal", at, 2.0, randf_range(0.7, 0.9), 90.0)
	_gone.append([s, lost[0], lost[1], lost[2], 60.0, at])
	return lost[0].size()


func _mend(g: Array) -> void:
	if is_instance_valid(g[0]):
		(g[0] as CitySectors).mend(g[1], g[2], g[3])


## Empuja todo alrededor. Devuelve a cuantos alcanzo.
func blast(at: Vector3, r: float, power: float, crime: String, _c := Color.WHITE, dmg := 20.0, cone := Vector3.ZERO, half := 0.0) -> int:
	var n := 0
	for t: Array in people(at, r):
		var d: Vector3 = (t[2] - at) * Vector3(1, 0, 1)
		if absf(t[2].y - at.y) > 3.5 or cone != Vector3.ZERO and d.length() > 0.6 and d.normalized().dot(cone) < half:
			continue
		var k := 1.0 - 0.6 * d.length() / r
		strike(t[0], t[1], (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * power * k, randf_range(4.5, 6.5), crime, dmg * k)
		n += 1
	for t: Array in cars(at, r + 1.5):
		var d: Vector3 = (t[2] - at) * Vector3(1, 0, 1)
		if d.length() < 0.2 or cone != Vector3.ZERO and d.normalized().dot(cone) < half:
			continue
		dent(t[0], t[1], dmg * (1.0 - 0.6 * minf(d.length() / r, 1.0)), d.normalized() * power * 0.55, at)
		n += 1
	if magic or dmg > 100.0:
		smash(at if cone == Vector3.ZERO else at + cone * r * 0.5, r * (0.8 if cone == Vector3.ZERO else 0.5))
	return n


## Los que oyen un tiro o ven un poder salen corriendo.
func panic(at: Vector3, r: float) -> void:
	world.crowd.panic(at, r)
	if world.in_tokyo():
		world.shib.folk.panic(at, r)
	for b in world.extras.people:
		if b.on and not b.cop and b.mode in ["phone", "stand"] and b.pos.distance_to(at) < r:
			world.extras._flee(b)

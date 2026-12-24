class_name PetWorld
extends Node3D
## Mascotas en el mundo: siguen, se quedan, duermen, comen, juegan con la pelota y viven en su casa.

var world: OpenWorld
var live: Dictionary = {}      ## uid -> {m: PetModel, pos, goal, t, mode}
var ball: MeshInstance3D
var _ball_v := Vector3.ZERO
var _ball_t := 0.0
var _bark := 9.0


func setup(w: OpenWorld) -> void:
	world = w
	ball = MeshInstance3D.new()
	ball.mesh = Models.item("ball")
	ball.visible = false
	add_child(ball)


static func breed_of(kind: String) -> String:
	return {"dog_beagle": "Beagle", "dog_shepherd": "Pastor alemán", "cat_grey": "Atigrado gris", "cat_orange": "Naranja", "cat_black": "Negro"}.get(kind, "")


## Mis mascotas y las de quienes estan en la ciudad: las del otro llevan "peer". Clave: "12" propia, "p7:12" ajena.
func all() -> Array:
	var o: Array = Life.s.pets.duplicate()
	for l: Array in world.net.share.pets.values() if world.net else []:
		o.append_array(l)
	return o


static func id_of(p: Dictionary) -> String: return ("p%d:" % int(p.peer) if p.has("peer") else "") + str(int(p.uid))


func rec(uid: String) -> Dictionary:
	for p: Dictionary in all():
		if id_of(p) == uid:
			return p
	return {}


func _key(p: Dictionary) -> String:
	return "p%s_%d" % [world.net.duo.peers.get(p.peer, {}).get("id", "") if p.has("peer") else Life.duo.me(), int(p.uid)]


## La lleva alguien: "" si anda con su dueno o esta en casa.
func _with_me(p: Dictionary) -> bool:
	return p.follow and (p.get("lead", "") == Life.duo.me() or p.get("lead", "") == "" and not p.has("peer"))


## "" no se ve, "sim" la mueve este telefono, "net" la mueve el otro.
func _where(p: Dictionary) -> String:
	if _with_me(p):
		return "" if world.fleet.driving != null or world.craft.piloting != null or world.net.duo.riding != 0 or world.ride.on else "sim"
	var away: bool = p.get("lead", "") != "" and world.net.share.peer_of(p.lead) != 0
	if p.has("peer") or away:
		var st := world.net.share.stream(_key(p))
		if not st.is_empty():
			return "net" if st.p.distance_to(world.focus()) < 60.0 and (not world.insides.is_flat() or p.follow or world.insides.at == p.home) else ""
		if p.follow:
			return ""
	var at := world.insides.at
	return "sim" if p.home != "" and not p.follow and (at == p.home or world.insides.houses.has(p.home) and world.insides.houses[p.home].is_live()) else ""


func stream() -> Array:
	var o := []
	if world.net.share.on():
		for id: String in live:
			var p := rec(id)
			if not p.is_empty() and not live[id].net and not (p.has("peer") and not _with_me(p)) and not Life.pets.info(p).get("still", false):
				var a: Dictionary = live[id]
				o.append([_key(p), a.pos, a.yaw, a.m.speed, a.m.state])
	return o


func on_place(at: String) -> void:
	for p: Dictionary in all():
		var id := id_of(p)
		if _with_me(p) and live.has(id) and at != "" and CityPlan.properties.has(at):
			live[id].pos = world.walker.global_position + Vector3(0.7, 0, 0.7).rotated(Vector3.UP, world.walker.facing)
			live[id].m.global_position = live[id].pos


func _process(dt: float) -> void:
	if not world.ready_ok:
		return
	var seen := {}
	for p: Dictionary in all():
		var id := id_of(p)
		var w := _where(p)
		if w == "":
			continue
		seen[id] = true
		if not live.has(id):
			_spawn(p, id)
		live[id].net = w == "net"
		if w == "net":
			_show(p, live[id], dt)
		else:
			_step(p, live[id], dt)
	for id: String in live.keys():
		if not seen.has(id):
			live[id].m.queue_free()
			live.erase(id)
	if _ball_t > 0.0:
		_ball_t -= dt
		_ball_v.y -= 9.8 * dt
		ball.global_position += _ball_v * dt
		var g := _ground(ball.global_position)
		if ball.global_position.y < g + 0.06:
			ball.global_position.y = g + 0.06
			_ball_v = Vector3(_ball_v.x * 0.7, -_ball_v.y * 0.5, _ball_v.z * 0.7)
		if _ball_t <= 0.0:
			ball.visible = false


func _show(p: Dictionary, a: Dictionary, dt: float) -> void:
	var st := world.net.share.stream(_key(p))
	if st.is_empty():
		return
	var f := 1.0 - exp(-dt * 9.0)
	a.pos = a.pos.lerp(st.p, f) if a.pos.distance_to(st.p) < 8.0 else st.p
	a.yaw = lerp_angle(a.yaw, st.yaw, f)
	a.m.set_dirt(1.0 - float(p.clean) / 100.0)
	a.m.global_position = a.pos
	a.m.rotation.y = a.yaw
	a.m.speed = st.v
	a.m.state = st.st


func _spawn(p: Dictionary, id: String) -> void:
	var k := Life.pets.info(p)
	var m := PetModel.create(k.species, breed_of(p.kind))
	add_child(m)
	var pos := world.walker.global_position + Vector3(0.8, 0, 0.6)
	var st := world.net.share.stream(_key(p))
	if not st.is_empty() and not _with_me(p):
		pos = st.p
	elif not p.follow and world.insides.get_live(p.home):
		var it := world.insides.get_live(p.home)
		pos = it.world(0.6, 0.05, 2.2)
		for f: Dictionary in it.records:
			if f.id == ("aquarium" if k.species == "fish" else "pet_bed" if k.species != "bird" else "cat_tree"):
				pos = it.global_transform * Interior.xf_of(f) * Vector3(0, 0.12 if k.species != "fish" else 0.95, 0)
				break
	pos.y = _ground(pos)
	m.global_position = pos
	live[id] = {"m": m, "pos": pos, "goal": pos, "t": 0.0, "mode": "", "yaw": 0.0, "home": pos, "net": false}


func _ground(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 4.0, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position.y if not h.is_empty() else world.walker.global_position.y


func _step(p: Dictionary, a: Dictionary, dt: float) -> void:
	var m: PetModel = a.m
	var k := Life.pets.info(p)
	a.t -= dt
	m.set_dirt(1.0 - float(p.clean) / 100.0)
	if k.get("still", false):
		m.state = "idle"
		return
	var pl := world.walker.global_position
	var d: float = a.pos.distance_to(pl)
	if a.mode in ["eat", "sleep", "lie", "sit"] and a.t > 0.0:
		m.state = a.mode
		m.speed = 0.0
		return
	if a.mode == "ball":
		a.goal = ball.global_position
		if a.pos.distance_to(ball.global_position) < 0.45 and _ball_t < 7.0 or _ball_t <= 0.0:
			ball.visible = false
			_ball_t = 0.0
			a.mode = "back"
	elif a.mode == "back":
		a.goal = pl
		if d < 1.3:
			a.mode = "sit"
			a.t = 2.0
			var was := p.duplicate()
			Life.pets.play(p)
			_tell(p, was)
			_voice(p, a)
			return
	elif _with_me(p) and a.mode != "stay":
		a.goal = world.trail_next(a.pos, 1.2) if d > 1.9 else a.pos      # por donde paso la persona: no corta paredes
		if d > 26.0:
			a.pos = world.trail_near(pl, 1.5)
		if d < 1.9 and a.t < -8.0:
			a.mode = ["sit", "lie"].pick_random()
			a.t = 4.0
	elif a.t <= 0.0 and a.mode != "stay":
		a.t = randf_range(5, 14)
		if float(p.energy) < 30.0 or Life.hour() < 6.5:
			a.mode = "sleep"
			a.t = 25.0
		elif randf() < 0.5:
			a.mode = ["sit", "lie"].pick_random()
		else:
			a.mode = ""
			a.goal = a.home + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.2, 1.2))
	if a.mode in ["sit", "lie"] and _with_me(p) and d > 2.6:
		a.mode = ""
	var to: Vector3 = a.goal - a.pos
	to.y = 0
	var far := to.length()
	var sp := 0.0
	if far > 0.3 and a.mode != "stay":
		sp = minf(maxf(far * 1.8, (d - 1.7) * 2.0 if _with_me(p) and a.mode == "" else 0.0), 5.6 if a.mode in ["ball", "back"] else maxf(world.walker.speed * (1.1 if d < 3.5 else 1.5), 1.3) if far < 5.0 else 5.6)
		a.pos += to.normalized() * sp * dt
		a.yaw = lerp_angle(a.yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * 8.0))
	if Engine.get_process_frames() % 4 == 0 or sp > 2.0:
		a.pos.y = lerpf(a.pos.y, _ground(a.pos), 0.4)
	m.global_position = a.pos
	m.rotation.y = a.yaw
	m.speed = sp
	m.state = "walk" if sp > 0.15 else ("sit" if a.mode == "stay" else "idle")
	_bark -= dt
	if _bark < 0.0:
		_bark = randf_range(16, 45)
		_voice(p, a)


func _voice(p: Dictionary, a: Dictionary) -> void:
	var s: String = Life.pets.info(p).species
	if s in ["dog", "cat", "bird"]:
		AudioManager.at(world, s, a.m.global_position, -4.0, 1.0 if s != "dog" or p.kind == "dog_shepherd" else 1.25)


func prompts(o: Array, p: Vector3) -> void:
	for id: String in live:
		var d: float = live[id].m.global_position.distance_to(p)
		if d < 1.7 and live[id].mode not in ["ball", "back"]:
			o.append({"text": rec(id).name, "act": "pet", "data": {"uid": id}, "pos": live[id].m.global_position, "d": d + 0.3, "pri": 2})


## Si es la mascota del otro, le avisa lo que cambio: se cuidan entre los dos.
func _tell(p: Dictionary, was: Dictionary) -> void:
	if p.has("peer"):
		world.net.share.care(p, was)


## Ordenes desde el menu de la mascota.
func command(uid: String, what: String, item := "") -> void:
	var p := rec(uid)
	if p.is_empty():
		return
	var was := p.duplicate()
	var me := Life.duo.me()
	_command(p, live.get(uid, {}), what, item)
	if what in ["come", "home", "stay"]:
		p["lead"] = "" if what == "home" or not p.has("peer") else me
	if p != was:
		_tell(p, was)


## El otro la cuido: se nota en lo que hace.
func react(p: Dictionary, d: Dictionary) -> void:
	var a: Dictionary = live.get(id_of(p), {})
	if a.is_empty() or a.net:
		return
	a.mode = "eat" if float(d.get("hunger", 0.0)) > 2.0 or float(d.get("thirst", 0.0)) > 2.0 else "sit"
	a.t = 4.0
	_voice(p, a)


func _command(p: Dictionary, a: Dictionary, what: String, item: String) -> void:
	match what:
		"stroke":
			world.actions.perform("pet", 2.4, 2.0, func() -> void:
				var was := p.duplicate()
				Life.pets.stroke(p)
				_tell(p, was)
				Doing.puff(a.m if not a.is_empty() else world.walker.human, "heart", 0.7)
				Life.notify(p.name + " está feliz", "+ confianza", "good"))
			if not a.is_empty():
				a.mode = "sit"
				a.t = 3.0
				_voice(p, a)
		"feed":
			if Life.pets.feed(p, item):
				world.actions.perform("plant", 1.8, 1.0, Callable(), "bowl")
				if not a.is_empty():
					a.mode = "eat"
					a.t = 5.0
				Life.notify(p.name + " está comiendo", "", "good")
		"water":
			Life.pets.water(p)
			world.actions.perform("plant", 1.6, 1.0, Callable(), "bowl")
			if not a.is_empty():
				a.mode = "eat"
				a.t = 3.0
		"play":
			if a.is_empty() or float(p.energy) < 12.0:
				Life.pets.play(p)
				return
			var f := Basis(Vector3.UP, world.cam.yaw) * Vector3.FORWARD
			world.walker.act("darts", 0.8)
			ball.visible = true
			ball.global_position = world.walker.global_position + Vector3.UP * 1.3
			_ball_v = f * (3.0 if world.insides.at != "" else 7.0) + Vector3.UP * 3.0
			_ball_t = 9.0
			a.mode = "ball"
		"stay":
			if not a.is_empty() and Life.pets.obeys(p):
				a.mode = "stay"
				Life.pets.add(p, "trust", 1.0)
			else:
				Life.notify(p.name + " no te hizo caso", "Con más confianza va a obedecer.")
		"come":
			p.follow = true
			if not a.is_empty():
				a.mode = ""
			elif randf() < 2.0:
				Life.notify(p.name + " viene con vos", "")
		"home":
			p.follow = false
			if not p.has("peer"):
				p.home = Life.s.home
			Life.notify(p.name + " vuelve a casa", Life.estate.info(p.home).name if CityPlan.properties.has(p.home) else "")
		"bath":
			if Life.pets.bath(p):
				world.actions.perform("tickle", 4.0, 15.0, func() -> void: Life.notify(p.name + " quedó impecable", "", "good"), "sponge")
				if not a.is_empty():
					a.mode = "sit"
					a.t = 4.0


func fill_bowl() -> void:
	var done := false
	for p: Dictionary in all():
		var was := p.duplicate()
		if p.home == world.insides.at or _with_me(p):
			for i in ["pet_food", "pet_treat"]:
				if not done and Life.bag.count("player", i) > 0 and Life.pets.feed(p, i):
					done = true
			Life.pets.water(p)
			_tell(p, was)
	world.actions.perform("plant", 2.0, 1.0, Callable(), "bowl")
	Life.notify("Comedero lleno" if done else "Agua fresca", "" if done else "Comprá alimento balanceado en la tienda de mascotas.")

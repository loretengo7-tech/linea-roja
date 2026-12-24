class_name KidWorld
extends Node3D
## Los hijos en el mundo: el bebe en la cuna o en brazos; los mas grandes caminan, juegan, duermen y siguen a mama o papa.
## Con los dos telefonos conectados lo mueve uno solo (a quien sigue, o el primero de los dos) y el otro lo ve.

const TOYS := ["toy_chest", "teddy", "play_tent", "kid_table", "rug_kids", "bookcase", "tv_unit", "tv_wall", "tv_large"]
const BEDS := ["bed_kid", "bed_bunk", "bed_single", "bed_basic"]

var world: OpenWorld
var live := {}                 ## id -> {n, h, pos, yaw, goal, mode, t, sp, baby}
var held := ""                 ## bebe que llevo en brazos
var _busy := {}                ## id -> hasta cuando esta quieto en una actividad con alguien
var _t := 0.0


func setup(w: OpenWorld) -> void:
	world = w
	Life.look_changed.connect(func() -> void: _reprop.call_deferred())
	Life.deed.connect(_on_deed)


## Muebles que llegan solos (cuna, encargos): se ven enseguida, tambien en el otro telefono.
func _on_deed(_what: String, info: Dictionary) -> void:
	if info.has("piece"):
		if world.insides.get_live(info.home):
			world.insides.furnish_home(info.home)
		world.net.duo.piece(info.home, info.piece)


func key(k: Dictionary) -> String: return "k" + String(k.id)
func leading(k: Dictionary) -> bool: return k.get("lead", "") == Life.duo.me()


## Si este telefono decide por donde anda.
func mine(k: Dictionary) -> bool:
	if leading(k):
		return true
	if k.lead != "" and world.net.share.peer_of(k.lead):
		return false
	return world.net.share.stream(key(k)).is_empty() or Life.duo.me() < String(Life.duo.d().get("id", "~"))


## Que hay que mostrar: "" nada, "sim" lo muevo yo, "net" lo mueve el otro.
func _where(k: Dictionary) -> String:
	if Life.kids.coming(k) or held == k.id:
		return ""
	var hid := world.fleet.driving != null or world.craft.piloting != null or world.net.duo.riding != 0 or world.ride.on
	if leading(k):
		return "" if hid or world.walker.mode == Walker.Mode.SWIM else "sim"
	var s := world.net.share.stream(key(k))
	if not mine(k):
		return "net" if not s.is_empty() and s.st != "held" and s.p.distance_to(world.focus()) < 60.0 and _seen(s.p, k) else ""
	if Life.kids.at_school(k):
		return ""
	var it: Interior = world.insides.get_live(Life.kids.home(k))
	return "sim" if it and it.is_live() and (world.insides.at == it.id or not world.insides.is_flat() and CityPlan.properties[it.id].kind == "house") else ""


func _seen(_p: Vector3, k: Dictionary) -> bool:
	return not world.insides.is_flat() or k.lead != "" or world.insides.at == Life.kids.home(k)


func _process(dt: float) -> void:
	if not world.ready_ok:
		return
	for k: Dictionary in Life.kids.all():
		var id: String = k.id
		var w := _where(k)
		var baby := Life.kids.baby(k)
		if live.has(id) and (w == "" or live[id].baby != baby):
			_drop(id)
		if w == "":
			continue
		if not live.has(id):
			_spawn(k, id, baby)
		if w == "net":
			_show(k, live[id], dt)
		elif not baby:
			_step(k, live[id], dt)
	for id: String in live.keys():
		if Life.kids.rec(id).is_empty():
			_drop(id)
	_t -= dt
	if _t <= 0.0:
		_t = 0.4
		_reprop()


func _drop(id: String) -> void:
	live[id].n.queue_free()
	live.erase(id)


func refresh(id: String) -> void:
	if live.has(id):
		_drop(id)


func _spawn(k: Dictionary, id: String, baby: bool) -> void:
	var a := {"n": null, "h": null, "pos": Vector3.ZERO, "yaw": 0.0, "goal": Vector3.INF, "mode": "", "t": 1.0, "sp": 0.0, "baby": baby}
	if baby:
		var n := MeshInstance3D.new()
		n.mesh = HandProp.mesh_of("baby")
		n.layers = 2
		n.add_child(HandProp.baby_head(int(k.skin), int(k.hair), int(k.eyes)))
		a.n = n
	else:
		a.h = Human.create(Life.kids.look(k))
		a.n = a.h
		(a.h as Human).set_shadow(true)
	add_child(a.n)
	live[id] = a
	var s := world.net.share.stream(key(k))
	if not s.is_empty() and not mine(k):
		a.pos = s.p
		a.yaw = s.yaw
	elif leading(k):
		a.pos = world.walker.global_position + Vector3(0.7, 0, 0.5).rotated(Vector3.UP, world.walker.facing)
		a.pos.y = _ground(a.pos)
	else:
		var it: Interior = world.insides.get_live(Life.kids.home(k))
		var c := _furn(it, ["crib"] if baby else BEDS)
		if c.is_empty():
			a.pos = it.door_spot()
		elif baby:
			a.pos = c.x * Vector3(0, 0.62, 0)
			a.yaw = c.x.basis.get_euler().y + PI * 0.5
		else:
			a.pos = beside(it, c.f)
			a["bed"] = c
	a.n.global_position = a.pos
	a.n.rotation.y = a.yaw


## Primer mueble de esa lista en la casa: {f, x}.
func _furn(it: Interior, ids: Array) -> Dictionary:
	for i: String in ids:
		for f: Dictionary in it.records:
			if f.id == i:
				return {"f": f, "x": it.global_transform * Interior.xf_of(f)}
	return {}


## Lugar libre al lado de un mueble.
static func beside(it: Interior, f: Dictionary) -> Vector3:
	var x := it.global_transform * Interior.xf_of(f)
	var a := Models.furn_box(f.id)
	var c := a.get_center()
	for g: float in [0.4, 0.7, 1.1]:
		for o: Vector3 in [Vector3(c.x, 0.05, a.end.z + g), Vector3(a.end.x + g, 0.05, c.z), Vector3(a.position.x - g, 0.05, c.z), Vector3(c.x, 0.05, a.position.z - g)]:
			var p := x * o
			if it.stand_ok(p):
				return p
	return it.door_spot()


func _ground(p: Vector3) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 3.0, 1))
	return h.position.y if not h.is_empty() else p.y


func _free_way(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.35, b + Vector3.UP * 0.35, 1)).is_empty()


## Lo mueve el otro telefono.
func _show(k: Dictionary, a: Dictionary, dt: float) -> void:
	var s := world.net.share.stream(key(k))
	if s.is_empty():
		return
	var f := 1.0 - exp(-dt * 9.0)
	a.pos = a.pos.lerp(s.p, f) if a.pos.distance_to(s.p) < 8.0 else s.p
	a.yaw = lerp_angle(a.yaw, s.yaw, f)
	a.sp = s.v
	a.mode = s.st
	_pose(k, a)


func _step(k: Dictionary, a: Dictionary, dt: float) -> void:
	var h: Human = a.h
	a.t -= dt
	if _busy.has(k.id):
		if a.t > 0.0:
			a.sp = 0.0
			_pose(k, a)
			return
		_busy.erase(k.id)
		if a.mode == "sleep" and a.has("bed"):
			a.pos = beside(world.insides.get_live(Life.kids.home(k)), a.bed.f) if world.insides.get_live(Life.kids.home(k)) else a.pos
		a.mode = ""
	var pl := world.walker.global_position
	var d: float = a.pos.distance_to(pl)
	var top := 3.4
	if leading(k):
		a.goal = Vector3.INF
		if d > 24.0:
			a.pos = world.trail_near(pl, 1.0)
		elif d > 1.5:
			a.goal = world.trail_next(a.pos, 1.1)
			top = maxf(world.walker.speed * (1.12 if d < 3.0 else 1.4), 1.2)
			a.mode = "walk"
		elif a.mode == "walk":
			a.mode = ""
			a.t = randf_range(4.0, 8.0)
		elif a.t <= 0.0 and a.mode == "":
			a.mode = ["wave", "step_dance", "cheer"].pick_random()
			a.t = randf_range(3.0, 5.0)
		elif a.t <= 0.0:
			a.mode = ""
			a.t = randf_range(6.0, 12.0)
	else:
		_at_home(k, a)
		top = 1.3
	var sp := 0.0
	if a.goal != Vector3.INF:
		var to: Vector3 = a.goal - a.pos
		to.y = 0.0
		if to.length() > 0.22:
			sp = minf(maxf(to.length() * 2.6, (d - 1.3) * 2.2 if leading(k) else 0.0), top)
			a.pos += to.normalized() * sp * dt
			a.yaw = lerp_angle(a.yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * 9.0))
		elif not leading(k):
			a.goal = Vector3.INF
			a.mode = a.get("next", "")
	if a.mode != "sleep" and (sp > 0.1 or Engine.get_process_frames() % 8 == 0):
		var g := _ground(a.pos)
		a.pos.y = lerpf(a.pos.y, g, 0.35) if absf(g - a.pos.y) < 1.0 else g
	a.sp = sp
	_pose(k, a)


## En casa: duerme de noche; de dia juega, lee, mira la tele o da vueltas por el ambiente.
func _at_home(k: Dictionary, a: Dictionary) -> void:
	var it: Interior = world.insides.get_live(Life.kids.home(k))
	if it == null:
		return
	var late := Life.hour() >= 21.0 or Life.hour() < 7.0
	if late or float(k.energy) < 15.0:
		if a.mode != "sleep":
			var c := _furn(it, BEDS)
			if not c.is_empty():
				a.mode = "sleep"
				a.goal = Vector3.INF
				a.pos = c.x * Vector3(0, float(Doing.BEDS.get(c.f.id, 0.5)), 0.12)
				a.yaw = c.x.basis.get_euler().y + PI
				a.t = 6.0
				a["bed"] = c
		return
	if a.mode == "sleep":
		a.mode = ""
		if a.has("bed"):
			a.pos = beside(it, a.bed.f)
	if a.t > 0.0 or a.goal != Vector3.INF:
		return
	a.t = randf_range(9.0, 20.0)
	var near: bool = a.pos.distance_to(world.walker.global_position) < 4.0
	if near and randf() < 0.35:
		var to: Vector3 = world.walker.global_position - a.pos
		a.yaw = atan2(-to.x, -to.z)
		a.mode = "wave"
		a.t = 2.5
		return
	for i in 8:                                 # proximo lugar: cerca de un juguete o un paso al azar, sin cruzar paredes
		var p: Vector3 = a.pos + Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
		var c := _furn(it, [TOYS.pick_random()]) if i < 4 else {}
		if not c.is_empty():
			p = beside(it, c.f)
		if absf(p.y - a.pos.y) < 0.4 and it.stand_ok(p) and _free_way(a.pos, p):
			a.goal = p
			a["next"] = ["play", "play", "read", "step_dance", "robot", ""].pick_random()
			a.mode = "walk"
			return
	a.mode = "play"


const POSES := {"play": ["floor", "toy"], "read": ["floor", "book"], "eat": ["eat", "item:sandwich"], "study": ["write", "pen"], "listen": ["floor", ""], "hug": ["hug", ""], "sleep": ["sleep", ""]}

func _pose(_k: Dictionary, a: Dictionary) -> void:
	a.n.global_position = a.pos
	a.n.rotation.y = a.yaw
	if a.baby:
		return
	var h: Human = a.h
	h.shut_eyes(a.mode == "sleep")
	if a.sp > 0.12:
		h.prop("")
		h.locomote(a.sp)
		return
	var p: Array = POSES.get(a.mode, [a.mode if a.mode != "" and a.mode != "walk" else "idle", ""])
	h.play(p[0])
	h.prop(p[1])


## Lo que mueve este telefono, para el otro.
func stream() -> Array:
	var o := []
	if Life.duo.on() and world.net.duo.online():
		for k: Dictionary in Life.kids.all():
			if held == k.id:
				o.append([key(k), world.walker.global_position, 0.0, 0.0, "held"])
			elif live.has(k.id) and not live[k.id].baby and mine(k):
				var a: Dictionary = live[k.id]
				o.append([key(k), a.pos, a.yaw, a.sp, a.mode])
	return o


func prompts(o: Array, p: Vector3) -> void:
	if held != "":
		o.append({"text": Life.kids.rec(held).get("name", "Bebé"), "act": "kid", "data": {"id": held}, "pos": p, "d": 0.9, "pri": 3})
	for id: String in live:
		var d: float = live[id].pos.distance_to(p)
		if d < (1.9 if live[id].baby else 1.7):
			o.append({"text": Life.kids.rec(id).name, "act": "kid", "data": {"id": id}, "pos": live[id].pos, "d": d + 0.25, "pri": 2})


# ---------------------------------------------------------------- en brazos

func pick_up(id: String) -> void:
	var k := Life.kids.rec(id)
	if k.is_empty() or world.walker.mode != Walker.Mode.FOOT:
		return
	held = id
	k["lead"] = Life.duo.me()
	if live.has(id):
		_drop(id)
	_reprop()


func put_down() -> void:
	var k := Life.kids.rec(held)
	held = ""
	if not k.is_empty():
		k["lead"] = ""
	world.walker.human.carry = false
	if world.walker.stance == "cradle":
		world.walker.stance = ""
	if world.walker.human.prop_id.begins_with("baby"):
		world.walker.human.prop("")


## Vuelve a ponerlo en brazos cuando una accion lo solto de las manos.
func _reprop() -> void:
	if held == "":
		return
	var w := world.walker
	if Life.kids.rec(held).is_empty():
		put_down()
	elif w.mode == Walker.Mode.FOOT and not w.busy() and not world.doing.on() and not w.loaded and world.ui.page == "":
		w.human.carry = true
		w.stance = "cradle"
		w.human.prop(Life.kids.prop_of(Life.kids.rec(held)))
	else:
		w.human.carry = false


# ---------------------------------------------------------------- cuidados

## [texto, animacion del adulto, objeto, segundos, actividad del chico, cambios, minutos, frase para el otro telefono]
const BABY := {
	"bottle": ["Dar la mamadera", "bottle", "baby", 5.0, "", {"hunger": 60.0, "love": 6.0}, 10.0, "le dio la mamadera a %s"],
	"cradle": ["Acunar", "cradle", "baby", 6.0, "", {"energy": 45.0, "love": 12.0}, 12.0, "hizo dormir a %s"],
	"laugh": ["Hacer reír", "cradle", "baby", 4.0, "", {"happy": 40.0, "love": 8.0}, 5.0, "está jugando con %s"],
	"change": ["Cambiar los pañales", "fold", "towel", 4.0, "", {"clean": 70.0}, 6.0, "cambió a %s"],
}
const KID := {
	"hug": ["Abrazar", "kneel", "", 3.0, "hug", {"love": 24.0, "happy": 8.0}, 1.0, "abrazó a %s"],
	"tickle": ["Cosquillas", "tickle", "", 3.4, "laugh", {"happy": 24.0, "love": 8.0}, 2.0, "le hace cosquillas a %s"],
	"story": ["Leer un cuento", "read", "book", 8.0, "listen", {"love": 12.0, "happy": 14.0, "study": 4.0, "energy": 8.0}, 15.0, "le leyó un cuento a %s"],
	"play": ["Jugar juntos", "floor", "toy", 8.0, "play", {"happy": 38.0, "love": 10.0, "energy": -6.0}, 15.0, "jugó con %s"],
	"dance": ["Bailar juntos", "dance4", "", 8.0, "dance5", {"happy": 30.0, "love": 8.0, "energy": -8.0}, 8.0, "bailó con %s"],
	"bath": ["Bañar", "wash", "sponge", 5.0, "play", {"clean": 80.0}, 15.0, "bañó a %s"],
	"homework": ["Ayudar con la tarea", "think", "", 7.0, "study", {"study": 14.0, "love": 6.0, "happy": -3.0}, 25.0, "ayudó a %s con la tarea"],
	"cook": ["Prepararle la comida", "offer", "plate", 3.5, "eat", {"hunger": 65.0, "love": 4.0}, 15.0, "le dio de comer a %s"],
	"sleep": ["Mandar a dormir", "tale", "", 3.0, "sleep", {"energy": 40.0}, 5.0, "hizo dormir a %s"],
}


## Se queda un rato en una actividad, mirando a quien lo cuida.
func attend(k: Dictionary, mode: String, secs: float, at: Vector3) -> void:
	var a: Dictionary = live.get(k.id, {})
	if a.is_empty() or a.baby:
		return
	var it: Interior = world.insides.get_live(Life.kids.home(k))
	var c := _furn(it, BEDS) if mode == "sleep" and it else {}
	if not c.is_empty() and c.x.origin.distance_to(a.pos) < 9.0:
		a.pos = c.x * Vector3(0, float(Doing.BEDS.get(c.f.id, 0.5)), 0.12)
		a.yaw = c.x.basis.get_euler().y + PI
		a["bed"] = c
	else:
		a.yaw = atan2(a.pos.x - at.x, a.pos.z - at.z)
	a.mode = mode
	a.t = secs
	a.goal = Vector3.INF
	_busy[k.id] = true


func care(id: String, what: String) -> void:
	var k := Life.kids.rec(id)
	var baby := Life.kids.baby(k)
	var c: Array = (BABY if baby else KID)[what]
	var w := world.walker
	if w.mode == Walker.Mode.POSE:
		world.doing.stop()
		w.stand()
	var a: Dictionary = live.get(id, {})
	if not a.is_empty() and not baby:
		var to: Vector3 = w.global_position - a.pos
		if Vector2(to.x, to.z).length() > 0.05:
			w.facing = atan2(to.x, to.z)
			w.human.rotation.y = w.facing
		if mine(k):
			attend(k, c[4], float(c[3]) + 0.6, w.global_position)
		else:
			world.net.share.kid_act(k, c[4], float(c[3]) + 0.6, w.global_position)
	world.actions.perform(c[1], c[3], c[6], func() -> void:
		var d := Life.kids.care(k, c[5])
		if what == "homework":
			k["homework"] = false
		Life.needs.add("stress", -6.0)
		for i in 3:
			Doing.puff(w.human, "heart")
		tell(k, d, c[7] % k.name), Life.kids.prop_of(k) if c[2] == "baby" else c[2])


## Comida de la mochila.
func give(id: String, item: String) -> void:
	var k := Life.kids.rec(id)
	var it: Dictionary = Life.data.items[item]
	if live.has(id):
		if mine(k):
			attend(k, "eat", 4.0, world.walker.global_position)
		else:
			world.net.share.kid_act(k, "eat", 4.0, world.walker.global_position)
	world.actions.perform("offer", 1.6, 2.0, func() -> void: tell(k, Life.kids.care(k, {"hunger": float(it.hunger) * 1.3, "love": 4.0, "happy": 4.0}), "le dio de comer a " + k.name), "item:" + it.mesh)


## Cuenta el cuidado al otro telefono.
func tell(k: Dictionary, d: Dictionary, what := "") -> void: world.net.share.care_kid(k, d, what)


func follow(id: String, on: bool) -> void:
	var k := Life.kids.rec(id)
	k["lead"] = Life.duo.me() if on else ""
	if live.has(id):
		live[id].mode = ""
		live[id].goal = Vector3.INF
		if not on and world.insides.at != Life.kids.home(k):      # vuelve a casa con la ninera
			_drop(id)
	_busy.erase(id)
	Life.notify(("%s va con vos" if on else "%s se queda en casa") % k.name, "")
	tell(k, {})

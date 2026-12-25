class_name NetShare
extends Node
## Lo que comparten quienes estan en la misma ciudad: los autos que dejo cada uno, las mascotas, los hijos,
## la hora de dormir, los mensajes y la agenda de contactos. El movimiento de las personas esta en NetPlay.

signal changed

const SEE := 120.0               ## hasta donde se arma el auto de otro
const HIDE := 160.0
const MAX_TEXT := 200
const PET := ["hunger", "thirst", "energy", "happy", "health", "clean", "trust"]
const KID := ["hunger", "energy", "happy", "clean", "love", "study"]

var net: NetPlay
var world: OpenWorld
var pets: Dictionary = {}        ## par -> [fichas de sus mascotas]
var lent: Dictionary = {}        ## uid propio -> par que lo maneja
var bed: Dictionary = {}         ## lo que espero acostado: {h, c, back, after}
var beds: Dictionary = {}        ## par -> horas que quiere dormir
var night := false
var _borrowed := []              ## [par, uid] del auto ajeno que manejo
var _streams: Dictionary = {}    ## clave -> {p, yaw, v, st, t}
var _cars_h := 0
var _pets_h := 0
var _kids_h := 0
var _t := 0.0
var _ghost_t := 0.0
var _walk_t := 0.0
var _z := 0.0
var _ultima := {}                ## cuando llego la ultima publicacion de cada amigo


func setup(n: NetPlay) -> void:
	net = n
	world = n.world
	world.fleet.exited.connect(func(_v: Vehicle) -> void: _give_back.call_deferred())


func on() -> bool: return net.state in ["host", "guest"] and not net.friends.is_empty()


func hello(_id: int) -> void:
	_cars_h = 0
	_pets_h = 0
	_kids_h = 0
	_t = 0.0


func gone(id: int) -> void:
	pets.erase(id)
	beds.erase(id)
	for u: String in lent.keys():
		if lent[u] == id:
			lent.erase(u)
	if _borrowed.size() and _borrowed[0] == id:
		_borrowed = []
		if world.fleet.uid == "job":
			world.leave_car(true)
		world.fleet.return_borrowed()
	for p: Dictionary in Life.s.pets + Life.s.get("kids", []):      # lo que habia llevado el otro vuelve
		if p.get("lead", "") != "" and p.lead != Life.duo.me():
			p.lead = ""
	(func() -> void:
		if not bed.is_empty():
			_night_check()
		changed.emit()).call_deferred()


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	if not bed.is_empty():
		_z -= dt
		if _z <= 0.0:
			_z = 1.2
			Doing.puff(world.walker.human, "z", 0.7)
		if not night and world.walker.mode != Walker.Mode.POSE:
			get_up()
	if not on():
		return
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		_send()
	_ghost_t -= dt
	if _ghost_t <= 0.0:
		_ghost_t = 0.12
		_ghosts()
	_walk_t -= dt
	if _walk_t <= 0.0:
		_walk_t = 1.0 / 7.0
		var l := world.pets.stream() + world.kids.stream() + world.courier.stream()
		if not l.is_empty():
			_walk.rpc(l)


func _send() -> void:
	var c := _my_cars()
	var h := hash(c.map(func(e: Array) -> Array: return [e[0], e[1], e[2], 0 if e[0] == world.fleet.uid else (e[3] as Vector3).snapped(Vector3.ONE * 0.25)]))
	if h != _cars_h:
		_cars_h = h
		_cars.rpc(c)
	var p: Array = Life.s.pets.map(func(x: Dictionary) -> Dictionary: return pack_pet(x))
	h = hash(p)
	if h != _pets_h:
		_pets_h = h
		_pets.rpc(p)
	var u := net.duo.partner()
	if u:
		var k: Array = Life.s.get("kids", []).map(func(x: Dictionary) -> Dictionary: return LifeKids.pack(x))
		h = hash(Life.s.get("kids", []).map(func(x: Dictionary) -> Array: return LifeKids.stamp(x)))
		if h != _kids_h:
			_kids_h = h
			_kids.rpc_id(u, k)


# ---------------------------------------------------------------- autos

func _my_cars() -> Array:
	var o := []
	var f := world.focus()
	for c: Dictionary in Life.s.cars:
		if c.garage == "" and c.pos.size() == 3 and not lent.has(str(int(c.uid))):
			o.append(_car(c, str(int(c.uid))))
	if world.fleet.cars.has("job"):
		o.append(_car(world.fleet.borrowed, "job"))
	o.sort_custom(func(a: Array, b: Array) -> bool: return a[3].distance_squared_to(f) < b[3].distance_squared_to(f))
	return o.slice(0, 24)


func _car(c: Dictionary, id: String) -> Array:
	var v: Variant = world.fleet.cars.get(id)
	if is_instance_valid(v):
		return [id, c.model, clean_custom(c.custom), v.global_position, v.global_basis.get_rotation_quaternion()]
	return [id, c.model, clean_custom(c.custom), Vector3(c.pos[0], c.pos[1], c.pos[2]), Quaternion(Vector3.UP, float(c.yaw))]


static func clean_custom(c: Dictionary) -> Dictionary:
	var o := {}
	for k in ["paint", "rim"]:
		if c.get(k) is String and c[k].is_valid_html_color():
			o[k] = c[k].left(9)
	for k in ["metallic", "gloss"]:
		if (c.get(k) is float or c.get(k) is int) and is_finite(c[k]):
			o[k] = clampf(c[k], 0.0, 1.0)
	return o


## Autos que el otro tiene en la calle. Llegan al cambiar algo: asi se ven aunque nadie este subido.
@rpc("any_peer", "reliable")
func _cars(l: Array) -> void:
	var f: Dictionary = net.friends.get(multiplayer.get_remote_sender_id(), {})
	if f.is_empty() or l.size() > 24:
		return
	var was: Dictionary = f.fleet
	var now := {}
	for e: Variant in l:
		if not e is Array or e.size() != 5 or not e[0] is String or not e[1] is String or not VehicleRegistry.has(e[1]) or not e[2] is Dictionary or not e[3] is Vector3 or not e[4] is Quaternion or not e[3].is_finite() or not e[4].is_finite():
			continue
		var id: String = e[0].left(12)
		var c := clean_custom(e[2])
		var old: Dictionary = was.get(id, {})
		if not old.is_empty() and old.model == e[1]:
			if old.custom != c and is_instance_valid(old.node):
				old.node.apply_custom(c)
			old.custom = c
			if id != f.uid:
				old.pos = e[3]
				old.q = e[4].normalized()
				if is_instance_valid(old.node):
					old.node.global_transform = Transform3D(Basis(old.q), old.pos)
			now[id] = old
		else:
			now[id] = {"model": e[1], "custom": c, "pos": e[3], "q": e[4].normalized(), "node": null}
	for id: String in was:
		if now.get(id) != was[id] and is_instance_valid(was[id].node):
			was[id].node.queue_free()
	f.fleet = now
	net.pick_car(f)


## Arma y desarma los autos ajenos segun la distancia, de a uno por vez para no trabar.
func _ghosts() -> void:
	var p := world.focus()
	var made := false
	for id: int in net.friends:
		var f: Dictionary = net.friends[id]
		for u: String in f.fleet:
			var c: Dictionary = f.fleet[u]
			var d: float = c.pos.distance_to(p)
			if is_instance_valid(c.node):
				if d > HIDE:
					c.node.queue_free()
					c.node = null
					net.pick_car(f)
				else:
					c.body.collision_layer = 0 if u == f.uid else 2
			elif d < SEE and not made:
				made = true
				_build(c)
				net.pick_car(f)


func _build(c: Dictionary) -> void:
	var v := VehicleVisual.new()
	world.add_child(v)
	v.setup(VehicleRegistry.config(c.model), c.custom)
	v.global_transform = Transform3D(Basis(c.q), c.pos)
	v.set_wetness(world.sky.wetness)
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	var s := v.config.size
	Models.box_shape(b, Vector3(s.x * 0.95, s.y * 0.9, s.z * 0.97), Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0)))
	v.add_child(b)
	c["body"] = b
	c.node = v


## Lugares ocupados por autos de otros: [posicion, medio ancho, medio largo].
func obstacles(o: Array) -> void:
	for f: Dictionary in net.friends.values():
		for u: String in f.fleet:
			if u != f.uid:
				o.append([f.fleet[u].pos, 0.75, 2.3])


func car_prompts(o: Array, p: Vector3) -> void:
	if not Life.duo.can("cars") or world.jobs.active():
		return
	var id := net.duo.partner()
	if id == 0:
		return
	var f: Dictionary = net.friends[id]
	for u: String in f.fleet:
		var c: Dictionary = f.fleet[u]
		if u != f.uid and u != "job" and c.pos.distance_to(p) < 3.4:
			o.append({"text": "Manejar %s de %s" % [VehicleRegistry.config(c.model).display_name, f.name], "act": "net", "data": {"do": "take", "id": id, "uid": u}, "pos": c.pos, "d": 0.6, "pri": 1})


func ask_car(id: int, u: String) -> void: _take.rpc_id(id, u)


@rpc("any_peer", "reliable")
func _take(u: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var c := Life.garage.car(u)
	if id != net.duo.partner() or not Life.duo.gives("cars") or c.is_empty() or c.garage != "" or world.fleet.uid == u or lent.has(u):
		return
	lent[u] = id
	var e := _car(c, u)
	world.fleet.store_all()
	world.fleet._free(u)
	_taken.rpc_id(id, e, float(c.fuel))
	Life.notify("%s se llevó tu %s" % [net.friends[id].name, Life.garage.title(c)], "Te lo devuelve donde lo estacione.")
	_t = 0.0


@rpc("any_peer", "reliable")
func _taken(e: Array, fuel: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if id != net.duo.partner() or e.size() != 5 or not e[0] is String or not e[1] is String or not VehicleRegistry.has(e[1]) or not e[2] is Dictionary or not e[3] is Vector3 or not e[4] is Quaternion or world.fleet.driving:
		return
	var f: Dictionary = net.friends[id]
	if f.fleet.has(e[0]):
		if is_instance_valid(f.fleet[e[0]].node):
			f.fleet[e[0]].node.free()
		f.fleet.erase(e[0])
	var v := world.fleet.lend(e[1], e[3], "duo", "", clean_custom(e[2]))
	world.fleet.place(v, Transform3D(Basis(e[4].normalized()), e[3] + Vector3.UP * 0.1))
	world.fleet.borrowed.fuel = clampf(fuel, 0.0, float(Life.garage.spec(e[1]).tank)) if is_finite(fuel) else 10.0
	_borrowed = [id, e[0]]
	world.fleet.enter("job")


## Al bajar, el auto queda en ese lugar y vuelve a ser del dueno.
func _give_back() -> void:
	if _borrowed.is_empty() or world.fleet.driving or not world.fleet.cars.has("job"):
		return
	var v: Vehicle = world.fleet.cars.job
	if net.friends.has(_borrowed[0]):
		_given.rpc_id(_borrowed[0], _borrowed[1], v.global_position, v.global_rotation.y, float(world.fleet.borrowed.fuel))
	_borrowed = []
	world.fleet.return_borrowed()


@rpc("any_peer", "reliable")
func _given(u: String, p: Vector3, yaw: float, fuel: float) -> void:
	if lent.get(u, 0) != multiplayer.get_remote_sender_id():
		return
	lent.erase(u)
	var c := Life.garage.car(u)
	if c.is_empty() or not p.is_finite() or not is_finite(yaw):
		return
	c.pos = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	c.yaw = yaw
	if is_finite(fuel):
		c.fuel = clampf(fuel, 0.0, float(Life.garage.spec(c.model).tank))
	_t = 0.0
	Life.touch()


# ---------------------------------------------------------------- mascotas e hijos en movimiento

## Posiciones de los que mueve este telefono: [clave, posicion, giro, velocidad, estado].
@rpc("any_peer", "unreliable_ordered")
func _walk(l: Array) -> void:
	if not net.friends.has(multiplayer.get_remote_sender_id()) or l.size() > 16:
		return
	for e: Variant in l:
		if e is Array and e.size() == 5 and e[0] is String and e[1] is Vector3 and e[1].is_finite() and e[2] is float and e[3] is float and e[4] is String and is_finite(e[2]) and is_finite(e[3]):
			_streams[e[0].left(40)] = {"p": e[1], "yaw": e[2], "v": clampf(e[3], 0.0, 9.0), "st": e[4].left(16), "t": Time.get_ticks_msec()}


## Posicion que manda el otro, si es reciente.
func stream(key: String) -> Dictionary:
	var s: Dictionary = _streams.get(key, {})
	return s if not s.is_empty() and Time.get_ticks_msec() - s.t < 1600 else {}


## Par conectado con esa identidad (0 si no esta).
func peer_of(uid: String) -> int:
	for id: int in net.duo.peers:
		if net.duo.peers[id].id == uid and net.friends.has(id):
			return id
	return 0


static func pack_pet(p: Dictionary) -> Dictionary:
	var o := {"uid": int(p.uid), "kind": p.kind, "name": p.name, "born": int(p.born), "trait": p.trait, "home": p.home, "follow": p.follow, "lead": p.get("lead", "")}
	for k: String in PET:
		o[k] = roundf(float(p[k]))
	return o


@rpc("any_peer", "reliable")
func _pets(l: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not net.friends.has(id) or l.size() > 6:
		return
	var o := []
	for e: Variant in l:
		if not e is Dictionary or not e.get("kind") is String or not Life.data.pets.has(e.kind) or not e.get("name") is String or not (e.get("uid") is int or e.get("uid") is float):
			continue
		var p := {"uid": int(e.uid), "kind": e.kind, "name": e.name.left(18), "born": int(e.get("born", 0)), "trait": String(e.get("trait", "tranquila")).left(16), "home": String(e.get("home", "")).left(24), "follow": e.get("follow", false) == true, "lead": String(e.get("lead", "")).left(16), "peer": id}
		for k: String in PET:
			p[k] = clampf(float(e.get(k, 50.0)), 0.0, 100.0)
		o.append(p)
	pets[id] = o
	changed.emit()


## Lo que hizo uno con la mascota del otro: cuanto cambio cada cosa, y con quien se queda.
func care(p: Dictionary, was: Dictionary) -> void:
	var d := {}
	for k: String in PET:
		if absf(float(p[k]) - float(was[k])) > 0.01:
			d[k] = float(p[k]) - float(was[k])
	if net.friends.has(p.peer):
		_care.rpc_id(p.peer, int(p.uid), d, String(p.get("lead", "")), p.follow)


@rpc("any_peer", "reliable")
func _care(uid: int, d: Dictionary, lead: String, follow: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	var p := world.pets.rec(str(uid))
	if p.is_empty() or not net.friends.has(id):
		return
	for k: Variant in d:
		if k is String and k in PET and d[k] is float and is_finite(d[k]):
			Life.pets.add(p, k, clampf(d[k], -30.0, 100.0))
	if lead in ["", net.duo.peers.get(id, {}).get("id", "-")]:
		p["lead"] = lead
		p.follow = follow
	world.pets.react(p, d)
	if float(d.get("hunger", 0.0)) > 5.0:
		Life.notify("%s le dio de comer a %s" % [net.friends[id].name, p.name], "", "good")
	elif d.has("trust") or d.has("clean"):
		Life.notify("%s está cuidando a %s" % [net.friends[id].name, p.name], "", "good")
	Life.touch()
	_t = 0.0


@rpc("any_peer", "reliable")
func _kids(l: Array) -> void:
	if multiplayer.get_remote_sender_id() == net.duo.partner() and l.size() <= LifeKids.MAX:
		Life.kids.merge(l)
		changed.emit()


## Lo que esta haciendo un hijo con quien lo cuida, para que lo muestre el telefono que lo mueve.
func kid_act(k: Dictionary, mode: String, secs: float, at: Vector3) -> void:
	if net.duo.partner():
		_kid_act.rpc_id(net.duo.partner(), String(k.id), mode, secs, at)


@rpc("any_peer", "reliable")
func _kid_act(id: String, mode: String, secs: float, at: Vector3) -> void:
	var k := Life.kids.rec(id)
	if multiplayer.get_remote_sender_id() == net.duo.partner() and not k.is_empty() and is_finite(secs) and at.is_finite():
		world.kids.attend(k, mode.left(16), clampf(secs, 0.0, 12.0), at)


## Cuidado de un hijo en comun: se aplica igual en los dos telefonos.
func care_kid(k: Dictionary, d: Dictionary, what: String) -> void:
	if net.duo.partner():
		_care_kid.rpc_id(net.duo.partner(), String(k.id), d, String(k.get("lead", "")), what.left(40))


@rpc("any_peer", "reliable")
func _care_kid(id: String, d: Dictionary, lead: String, what: String) -> void:
	var u := multiplayer.get_remote_sender_id()
	var k := Life.kids.rec(id)
	if u != net.duo.partner() or k.is_empty():
		return
	for n: Variant in d:
		if n is String and n in KID and d[n] is float and is_finite(d[n]):
			k[n] = clampf(float(k[n]) + clampf(d[n], -60.0, 100.0), 0.0, 100.0 if n != "study" else 1000.0)
	if lead in ["", Life.duo.d().id, Life.duo.me()]:
		k["lead"] = lead
	if what != "":
		Life.notify("%s %s" % [net.friends[u].name, what], "", "good")
	Life.touch()


# ---------------------------------------------------------------- dormir

## Descansar: solo, pasa la noche; con alguien en la ciudad, la hora es de los dos y tienen que acostarse ambos.
func rest(h: float, comfort: float, back: Vector3, after := Callable()) -> void:
	bed = {"h": h, "c": comfort, "back": back, "after": after}
	if not on():
		_night_run(h, -1.0)
		return
	_bed.rpc(h)
	_night_check()
	if not night:
		Life.notify("Esperando a %s" % ", ".join(awake()), "Para pasar la noche tienen que acostarse todos.")


func awake() -> Array:
	var o := []
	for id: int in net.friends:
		if float(beds.get(id, 0.0)) <= 0.0:
			o.append(net.friends[id].name)
	return o


func waiting() -> String:
	if bed.is_empty() or night or not on():
		return ""
	var n := net.friends.size() + 1
	return "Durmiendo %d de %d · falta %s" % [n - awake().size(), n, ", ".join(awake())]


func get_up() -> void:
	bed = {}
	if on():
		_bed.rpc(0.0)


@rpc("any_peer", "reliable")
func _bed(h: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not net.friends.has(id) or not is_finite(h):
		return
	var was: float = beds.get(id, 0.0)
	beds[id] = clampf(h, 0.0, 24.0)
	if h > 0.0:
		if bed.is_empty():
			Life.notify("%s se acostó a dormir" % net.friends[id].name, "Acostate vos también para pasar la noche.")
			AudioManager.ui("phone", -10.0)
	elif was > 0.0 and not night:
		Life.notify("%s se levantó" % net.friends[id].name, "")
	_night_check()
	changed.emit()


## Quien abrio la ciudad da la orden cuando estan todos. Manda el que quiere dormir menos.
func _night_check() -> void:
	if bed.is_empty() or night:
		return
	if not on():
		_night_run(bed.h, -1.0)
		return
	if net.state != "host" or not awake().is_empty():
		return
	var h: float = bed.h
	for id: int in net.friends:
		h = minf(h, beds[id])
	var end := fposmod(float(Life.s.minutes) + h * 60.0, 1440.0)
	_go_night.rpc(h, end)
	_night_run(h, end)


@rpc("authority", "reliable")
func _go_night(h: float, end: float) -> void:
	if is_finite(h) and is_finite(end) and not bed.is_empty():
		_night_run(clampf(h, 0.1, 24.0), end)


func _night_run(h: float, end: float) -> void:
	night = true
	beds.clear()
	var b := bed
	var w := world.walker
	await get_tree().create_timer(1.4).timeout
	await world.ui.fade(func() -> void:
		Life.shared = false
		Life.needs.sleep_for(h, b.c)
		if end >= 0.0:                 # los dos relojes quedan en el mismo minuto
			Life.s.minutes += fposmod(end - float(Life.s.minutes) + 720.0, 1440.0) - 720.0
		Life.shared = on()
		if w.mode == Walker.Mode.POSE:
			w.stand(b.back)
		if b.after.is_valid():
			b.after.call()
		world.sky.snap(Life.hour(), Life.weather())
		world.remember()
		Life.save_game(), 0.8)
	bed = {}
	night = false
	Life.notify("Buen día" if Life.hour() < 12.0 else "Descansaste", "%.1f horas de sueño. Partida guardada." % h, "good")
	Life.deed.emit("slept", {"together": end >= 0.0})


# ---------------------------------------------------------------- contactos y mensajes

func book() -> Dictionary:
	if not Life.s.has("players"):
		Life.s["players"] = {}
	return Life.s.players


## Se conocieron: queda en la agenda con su cara y su nombre.
func met(id: int) -> void:
	var uid: String = net.duo.peers[id].id
	if uid == "" or not net.friends.has(id):
		return
	var b := book()
	if not b.has(uid):
		if b.size() >= 24:
			return
		b[uid] = {"name": "", "look": {}, "met": Life.day(), "chat": [], "out": []}
		Life.notify("Nuevo contacto", net.friends[id].name + " quedó en tu agenda.", "good")
	b[uid].name = net.friends[id].name
	b[uid].look = net.friends[id].node.look.duplicate(true)
	b[uid]["seen"] = int(Time.get_unix_time_from_system())
	for t: String in b[uid].out:
		_chat.rpc_id(id, t)
	b[uid].out = []
	Life.touch()


## Escribe a un contacto. Si no esta conectado, le llega cuando se encuentren.
func write(uid: String, text: String) -> void:
	text = text.strip_edges().left(MAX_TEXT)
	var c: Dictionary = book().get(uid, {})
	if text == "" or c.is_empty():
		return
	_log(c, true, text)
	var id := peer_of(uid)
	if id:
		_chat.rpc_id(id, text)
	elif c.out.size() < 20:
		c.out.append(text)
	Life.touch()
	changed.emit()


func _log(c: Dictionary, me: bool, text: String) -> void:
	c.chat.append({"me": me, "t": text, "at": Life.s.minutes})
	if c.chat.size() > 60:
		c.chat = c.chat.slice(-60)


@rpc("any_peer", "reliable")
func _chat(text: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var c: Dictionary = book().get(net.duo.peers.get(id, {}).get("id", ""), {})
	if c.is_empty() or not net.friends.has(id):
		return
	text = text.strip_edges().left(MAX_TEXT)
	if text == "":
		return
	_log(c, false, text)
	c["new"] = int(c.get("new", 0)) + 1
	Life.notify(net.friends[id].name, text, "msg")
	Life.touch()
	changed.emit()


## "Vení": le marca al otro donde estoy.
func call_over(id: int) -> void:
	if net.friends.has(id):
		_come.rpc_id(id, world.focus())
		Life.notify("Le pasaste tu ubicación a " + net.friends[id].name, "Le aparece marcada en el mapa.", "good")


@rpc("any_peer", "reliable")
func _come(p: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if net.friends.has(id) and p.is_finite():
		world.set_target(net.friends[id].name, p)
		Life.notify("%s te espera" % net.friends[id].name, "Su ubicación quedó marcada en el mapa.", "msg")


## Lo que se publica en Tanzaku les llega a los amigos conectados, con la foto chica.
func tanzaku(p: Dictionary) -> void:
	if not on():
		return
	var im := FileAccess.get_file_as_bytes(p.foto) if p.get("foto", "") != "" else PackedByteArray()
	if im.size() > 90000:
		im = PackedByteArray()
	for id: int in net.friends:
		_publico.rpc_id(id, String(p.t), im)


@rpc("any_peer", "reliable")
func _publico(t: String, jpg: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	var uid: String = net.duo.peers.get(id, {}).get("id", "")
	if not net.friends.has(id) or uid == "" or jpg.size() > 90000 or t.length() > 200:
		return
	if Time.get_ticks_msec() - int(_ultima.get(id, -9999)) < 1500:      # nadie puede llenarle el inicio al otro
		return
	_ultima[id] = Time.get_ticks_msec()
	var foto := ""
	var im := Image.new()
	if not jpg.is_empty() and im.load_jpg_from_buffer(jpg) == OK and im.get_width() <= 640 and im.get_height() <= 640:
		foto = Life.red.guardar_foto(im)
	Life.red.recibir(uid, net.friends[id].name, t, foto)
	Life.notify(net.friends[id].name + " publicó en Tanzaku", t.left(60), "msg")
	changed.emit()


func unread() -> int:
	var n := 0
	for c: Dictionary in Life.s.get("players", {}).values():
		n += int(c.get("new", 0))
	return n

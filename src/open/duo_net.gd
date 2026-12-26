class_name DuoNet
extends Node
## La parte en vivo de vivir de a dos: propuestas, abrazos, ir de la mano, viajar en el auto del otro, citas,
## y decoracion simultanea. Los datos que quedan guardados estan en LifeDuo.

const ASK := {   ## texto del pedido, texto para aceptar, solo adultos
	"pareja": ["quiere ser tu pareja", "Aceptar ser pareja de", true], "casa": ["quiere vivir con vos", "Aceptar vivir con", false],
	"hug": ["quiere darte un abrazo", "Abrazar a", true], "hand": ["quiere ir de la mano", "Dar la mano a", true], "kiss": ["quiere darte un beso", "Besar a", true], "slow": ["te saca a bailar un lento", "Bailar un lento con", true],
	"dance": ["te invita a bailar", "Bailar con", false], "five": ["te ofrece chocar los cinco", "Chocar los cinco con", false], "kid": ["quiere que agranden la familia", "Agrandar la familia con", true]}
## Distancia entre los dos y cuanto dura (0 = hasta que alguno se mueve).
const PAIR := {"hug": [0.27, 3.4], "dance": [1.15, 0.0], "five": [0.82, 1.3], "kiss": [0.33, 2.4], "slow": [0.44, 0.0]}
const DATES := {"restaurant": "Cena", "cafe": "Café", "arcade": "Tarde de arcade", "bar": "Unos tragos", "club": "Noche de baile"}

signal changed

var net: NetPlay
var world: OpenWorld
var peers: Dictionary = {}        ## par -> {id, adult}
var asks: Dictionary = {}         ## par -> [pedido, tiempo]
var _gap := 0.56
var holding := 0                  ## par al que sigo de la mano
var led := 0                      ## par que va de mi mano. Los dos manejan: se suman las dos palancas
var with := 0                     ## par con el que bailo
var _kid := {}                    ## hijo que propuse adoptar juntos
var _pull := Vector3.ZERO
var _pull_t := 0.0
var riding := 0                   ## par en cuyo auto viajo
var date := {}                    ## {name, pos, venue, t}
var _t := 0.0
var _live_t := 0.0
var _seen := {}
var _near := 0.0


func setup(n: NetPlay) -> void:
	net = n
	world = n.world
	Life.duo.home_changed.connect(_on_home)


func partner() -> int:
	if Life.duo.on():
		for id: int in peers:
			if peers[id].id == Life.duo.d().id:
				return id
	return 0


func online() -> bool: return partner() != 0


## Donde esta la pareja, o muy abajo si no esta conectada.
func partner_at() -> Vector3:
	var k := partner()
	var to: Vector3 = net.friends[k].to if k != 0 and net.friends.has(k) else Vector3.INF
	return to if to.is_finite() else Vector3(0, -99, 0)


func hello(id: int) -> void: _me.rpc_id(id, Life.duo.me(), LifeDuo.adult(Life.s.look))


func gone(id: int) -> void:
	peers.erase(id)
	asks.erase(id)
	if holding == id: let_go()
	if led == id: _led(0)
	if with == id: with = 0
	if riding == id: get_off()
	changed.emit()


@rpc("any_peer", "reliable")
func _me(uid: String, adult: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	peers[id] = {"id": uid.left(16), "adult": adult}
	net.share.met(id)
	if id == partner():
		_send_all()
		Life.notify("%s está en la ciudad" % Life.duo.d().name, "Se sincronizan la casa, la decoración y la cuenta conjunta.", "good")
	changed.emit()


## Par remitente si es mi pareja o companero; 0 si no.
func _from() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 and id == partner() else 0


# ---------------------------------------------------------------- sincronizacion

func _cars() -> Array:
	return Life.s.cars.map(func(c: Dictionary) -> Dictionary: return {"model": c.model, "custom": c.custom, "name": Life.garage.title(c)}) if Life.duo.gives("cars") else []


func _send_all() -> void:
	var u := partner()
	if u == 0:
		return
	var d := Life.duo.d()
	var h := []
	for id: String in Life.s.props:
		if Life.duo.shared(id) and Life.estate.rec(id).started:
			h.append(Life.duo.pack(id))
	_sync.rpc_id(u, {"give": d.give, "homes": d.homes, "packs": h, "pot": d.pot, "bond": d.bond, "cars": _cars(), "kind": d.kind, "name": Life.full_name()})


@rpc("any_peer", "reliable")
func _sync(m: Dictionary) -> void:
	if _from() == 0:
		return
	var d := Life.duo.d()
	if m.get("give") is Dictionary:
		for k: String in LifeDuo.PERMS:
			d.got[k] = m.give.get(k, false) == true
	if m.get("name") is String:
		d.name = m.name.left(34)
	if m.get("pot") is Dictionary:
		Life.duo.merge_pot(m.pot)
	if m.get("bond") is float:
		d.bond = clampf(maxf(d.bond, m.bond), 0.0, 100.0)
	if m.get("cars") is Array:
		d.cars = m.cars.filter(func(c: Variant) -> bool: return c is Dictionary and c.get("model") is String and VehicleRegistry.has(c.model) and c.get("custom") is Dictionary and c.get("name") is String).slice(0, 40)
	if m.get("packs") is Array:
		for p: Variant in m.packs:
			if p is Dictionary:
				Life.duo.merge_home(p)
	if m.get("homes") is Array:      # dejo de compartir: se retira la llave
		for id: String in Life.s.props.keys():
			if Life.duo.guest(id) and not id in m.homes:
				if world.insides.at == id:
					Life.notify("%s dejó de compartir esta casa" % d.name, "", "warn")
					if world.insides.is_flat():
						world.actions._ride("", "lobby")
				Life.duo.drop_guest(id)
	Life.save_game()
	changed.emit()


func push() -> void: _send_all()


## Cambio puntual de un mueble. `live`: se esta arrastrando y todavia no se confirmo.
func piece(home: String, f: Dictionary, live := false) -> void:
	if not Life.duo.shared(home):
		return
	if live:
		if online() and _live_t <= 0.0 and f.has("u"):
			_live_t = 0.08
			_preview.rpc_id(partner(), home, f)
		return
	LifeDuo.stamp(f)
	_one(home, [f], {})


func erased(home: String, f: Dictionary) -> void:
	Life.duo.removed(home, f)
	if Life.duo.shared(home) and f.has("u"):
		_one(home, [], {f.u: LifeDuo.now()})


func _one(home: String, fs: Array, dead: Dictionary) -> void:
	if online():
		_home.rpc_id(partner(), {"id": home, "owner": Life.duo.d().id if Life.duo.guest(home) else Life.duo.me(), "furniture": fs, "gone": dead})


@rpc("any_peer", "reliable")
func _home(p: Dictionary) -> void:
	if _from() != 0:
		Life.duo.merge_home(p)


@rpc("any_peer", "unreliable_ordered")
func _preview(home: String, e: Dictionary) -> void:
	if _from() == 0 or not Life.duo.shared(home) or not (Life.duo.guest(home) or Life.duo.gives("decor")):
		return
	var f := LifeDuo._piece(e)
	var it: Interior = world.insides.get_live(home)
	if f.is_empty() or it == null or not it.is_live():
		return
	it.edit()
	for n: Node3D in it.furniture:
		if is_instance_valid(n) and n.get_meta("rec").get("u", "") == f.u:
			n.transform = Interior.xf_of(f)


## Lleva a la escena lo que cambio en los datos.
func _on_home(id: String, units: Array) -> void:
	var it: Interior = world.insides.get_live(id)
	if it == null or not it.is_live():
		return
	if "#colors" in units and world.ui.decor == null:
		world.insides.set_colors(id, Life.estate.rec(id).colors)
		return
	var recs := {}
	it.edit()
	for f: Dictionary in Life.estate.rec(id).furniture:
		recs[f.get("u", "")] = f
	it.records = Life.estate.rec(id).furniture
	for u: String in units:
		var node: Node3D = null
		for n: Node3D in it.furniture:
			if is_instance_valid(n) and n.get_meta("rec").get("u", "") == u:
				node = n
		if not recs.has(u):
			if node:
				if world.ui.decor and world.ui.decor.sel == node:
					world.ui.decor.lost()
				it.furniture.erase(node)
				node.queue_free()
		elif node == null:
			it.add_piece(recs[u])
		elif not (world.ui.decor and world.ui.decor.sel == node):
			node.set_meta("rec", recs[u])
			node.transform = Interior.xf_of(recs[u])
			Interior.tint_piece(node.get_node("M"), recs[u].tint)
	it._uses()


# ---------------------------------------------------------------- pedidos y gestos

func romance_ok(id: int) -> bool: return LifeDuo.adult(Life.s.look) and peers.get(id, {}).get("adult", false)


## Para bailar se puede elegir el paso: "dance:robot".
func ask(id: int, k: String) -> void:
	if not peers.has(id) or ASK[k.get_slice(":", 0)][2] and not romance_ok(id):
		return
	_ask.rpc_id(id, k)
	Life.notify("Esperando a " + net.friends[id].name, "Tiene que aceptar en su teléfono.")


@rpc("any_peer", "reliable")
func _ask(k: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var b := k.get_slice(":", 0)
	if peers.has(id) and net.friends.has(id) and ASK.has(b) and b != "kid" and not (ASK[b][2] and not romance_ok(id)):
		asks[id] = [k.left(24), 40.0 if b in ["pareja", "casa"] else 16.0]
		Life.notify("%s %s" % [net.friends[id].name, ASK[b][0]], "Tocá el botón de acción para aceptar.", "good")
		AudioManager.ui("phone", -8.0)
		changed.emit()


func accept(id: int) -> void:
	if not asks.has(id):
		return
	var k: String = asks[id][0]
	asks.erase(id)
	var w := world.walker
	if k in ["pareja", "casa"]:
		_bind(id, k)
	elif k == "kid":
		_kid_yes(id)
		return
	elif w.mode != Walker.Mode.FOOT:
		if not world.doing.on():
			Life.notify("Parate primero", "", "warn")
			return
		world.doing.stop()
	_accepted.rpc_id(id, k, w.global_position, w.facing)
	if k == "hand":
		_led(id)
	elif not k in ["pareja", "casa"]:
		_gesture(k, id, true)


@rpc("any_peer", "reliable")
func _accepted(k: String, p: Vector3, yaw: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	var b := k.get_slice(":", 0)
	if not peers.has(id) or not ASK.has(b) or b == "kid" or not p.is_finite() or not is_finite(yaw):
		return
	if k in ["pareja", "casa"]:
		_bind(id, k)
		return
	var w := world.walker
	if world.doing.on():
		world.doing.stop()
	if w.mode != Walker.Mode.FOOT or w.global_position.distance_to(p) > 12.0:
		Life.notify("Están muy lejos", "Acercate y probá otra vez.", "warn")
		_led_off.rpc_id(id)
		return
	if k == "hand":
		holding = id
		w.pose("idle", p + Basis(Vector3.UP, yaw) * Vector3(0.56, 0, 0), yaw)
		w.human.hand = "L"
		Life.duo.bond(1.0)
		return
	w.place(p + Basis(Vector3.UP, yaw) * Vector3(0, 0, -PAIR[b][0]), yaw + PI)
	_gesture(k, id, false)


func _bind(id: int, k: String) -> void:
	Life.duo.begin(peers[id].id, net.friends[id].name, k)
	Life.notify("Ahora son pareja" if k == "pareja" else "Ahora viven juntos", "En el teléfono, app Juntos, elegí qué permisos le das y qué casas comparten.", "good")
	Life.gain("style", 10.0)
	_send_all.call_deferred()
	changed.emit()


## `guide`: el que acepto queda quieto y guia el lento; el otro se acomoda enfrente.
func _gesture(k: String, id: int, guide: bool) -> void:
	var b := k.get_slice(":", 0)
	var anim := b
	match b:
		"slow": anim = "slow_a" if guide else "slow_b"
		"dance":
			anim = k.get_slice(":", 1) if ":" in k else "dance"
			anim = anim if anim in Doing.DANCES else "dance"
	Life.needs.add("stress", {"hug": -14.0, "dance": -8.0, "five": -4.0, "kiss": -12.0, "slow": -10.0}[b])
	if online():
		Life.duo.bond({"hug": 2.0, "dance": 2.5, "five": 0.6, "kiss": 2.5, "slow": 3.0}[b])
	if PAIR[b][1] > 0.0:
		world.walker.act(anim, PAIR[b][1])
		var otro: Variant = net.friends[id].node if net.friends.has(id) else null
		if b == "hug" and is_instance_valid(otro) and otro is Human:
			_abrazo(world.walker.human, otro)
		if b in ["hug", "kiss"]:
			for i in 3:
				Doing.puff(world.walker.human, "heart")
		return
	with = id
	world.doing.begin({"a": anim, "at": "here", "s": 0.0, "m": 4.0, "fx": {"stress": -7.0, "energy": -0.6}, "xp": {"style": 1.0}, "fxn": "note", "snd": "piano" if b == "slow" else "", "pair": true}, anim)


## Los brazos de los dos rodean al otro; se sueltan un poco antes de que termine el gesto.
func _abrazo(a: Human, c: Human) -> void:
	Abrazo.juntar(a, c)
	await get_tree().create_timer(PAIR.hug[1] - Abrazo.SALE).timeout
	if is_instance_valid(a):
		Abrazo.soltar(a)
	if is_instance_valid(c):
		Abrazo.soltar(c)


func _led(id: int) -> void:
	led = id
	_pull = Vector3.ZERO
	world.walker.hand_in_hand = id != 0
	world.walker.human.hand = "R" if id != 0 else ""


@rpc("any_peer", "reliable")
func _led_off() -> void:
	if led == multiplayer.get_remote_sender_id():
		_led(0)


## Lo que empuja la palanca de quien va de mi mano, en direccion del mundo.
@rpc("any_peer", "unreliable_ordered")
func _steer(v: Vector3) -> void:
	if multiplayer.get_remote_sender_id() == led and v.is_finite():
		_pull = Vector3(v.x, 0, v.z).limit_length(1.0)


@rpc("any_peer", "reliable")
func _drop_hand() -> void:
	if multiplayer.get_remote_sender_id() == holding:
		let_go()


func let_go() -> void:
	if led:                                 # suelta el que iba guiando
		if multiplayer.get_peers().has(led):
			_drop_hand.rpc_id(led)
		_led(0)
	if holding:
		if multiplayer.get_peers().has(holding):
			_led_off.rpc_id(holding)
		holding = 0
		world.walker.human.hand = ""
		world.walker.stand(world.walker.global_position)


## Separarse avisa al otro si esta conectado.
func leave() -> void:
	if online():
		_left.rpc_id(partner())
	let_go()
	get_off()
	Life.duo.finish()
	changed.emit()


@rpc("any_peer", "reliable")
func _left() -> void:
	if _from() == 0:
		return
	var n: String = Life.duo.d().name
	if Life.duo.guest(world.insides.at) and world.insides.is_flat():
		world.actions._ride("", "lobby")
	let_go()
	get_off()
	Life.duo.finish()
	Life.notify("%s dejó de vivir con vos" % n, "Cada uno conserva lo suyo y la mitad de la cuenta conjunta.")
	changed.emit()


## Uno dejo de bailar: el otro tambien se detiene.
@rpc("any_peer", "reliable")
func _enough() -> void:
	if with == multiplayer.get_remote_sender_id():
		with = 0
		if world.doing.on() and world.doing.d.get("pair", false):
			world.doing.stop()


# ---------------------------------------------------------------- hijos

## Adoptar juntos: el otro tiene que aceptar. Si no esta conectado, el chico se suma a su partida cuando se encuentren.
func propose_kid(f: Dictionary) -> void:
	_kid = f
	_ask_kid.rpc_id(partner(), String(f.name).left(18), float(f.base) < LifeKids.TOWN)
	Life.notify("Esperando a " + Life.duo.d().name, "Tiene que aceptar en su teléfono.")


@rpc("any_peer", "reliable")
func _ask_kid(n: String, baby: bool) -> void:
	var id := _from()
	if id == 0 or not net.friends.has(id):
		return
	asks[id] = ["kid", 60.0]
	Life.notify("%s quiere que adopten %s" % [net.friends[id].name, "un bebé" if baby else "juntos"], ("Se llamaría %s. " % n.left(18) if n != "" else "") + "Tocá el botón de acción para aceptar.", "good")
	AudioManager.ui("phone", -8.0)
	changed.emit()


func _kid_yes(id: int) -> void:
	_kid_ok.rpc_id(id)
	Life.notify("¡Van a agrandar la familia!", "El hogar Semillas prepara los papeles.", "good")


@rpc("any_peer", "reliable")
func _kid_ok() -> void:
	if _from() == 0 or _kid.is_empty():
		return
	var k := Life.kids.adopt(_kid)
	_kid = {}
	if not k.is_empty():
		k.parents.append(Life.duo.d().id)
		k.t = LifeDuo.now()
		Life.duo.bond(12.0)
		Life.save_game()


# ---------------------------------------------------------------- regalos

func gift_item(index: int) -> void:
	var b := Life.bag.box("player")
	if not online() or index >= b.size():
		return
	var id: String = b[index].id
	if Life.bag.remove("player", id, 1):
		_got.rpc_id(partner(), id)
		Life.notify("Le regalaste " + Life.data.items[id].name, "", "good")
		Life.duo.bond(4.0 if id == "flowers" else 1.0)
		Life.save_game()


@rpc("any_peer", "reliable")
func _got(id: String) -> void:
	if _from() == 0:
		return
	var n: String = Life.duo.d().name
	if Life.data.items.has(id):
		if not Life.bag.add("player", id, 1):
			Life.bag.add("home", id, 1)
		Life.notify("%s te regaló %s" % [n, Life.data.items[id].name], "", "good")
		Life.needs.add("stress", -12.0 if id == "flowers" else -4.0)
		Life.duo.bond(4.0 if id == "flowers" else 1.0)
	Life.save_game()


# ---------------------------------------------------------------- autos

func borrow(i: int) -> void:
	var c: Dictionary = Life.duo.d().cars[i]
	if not Life.duo.can("cars") or world.jobs.active() or world.fleet.driving:
		Life.notify("Ahora no se puede", "Bajate del vehículo y terminá el turno primero.", "warn")
		return
	var v := world.fleet.lend(c.model, world.walker.global_position, "duo", "", c.custom)
	world.set_target(c.name, v.global_position)
	Life.notify("%s te espera en la calle" % c.name, "Es de %s." % Life.duo.d().name, "good")


func get_on(id: int) -> void:
	riding = id
	world.walker.hide_away(true)
	world.cam.ride = 6.0


func get_off() -> void:
	if riding == 0:
		return
	var f: Dictionary = net.friends.get(riding, {})
	riding = 0
	world.cam.ride = 0.0
	var p := world.walker.global_position
	if not f.is_empty() and is_instance_valid(f.car):
		p = f.car.global_transform * Vector3(1.9, 0.2, 0)
	world.walker.hide_away(false)
	world.walker.place(p + Vector3.UP * 0.2, world.walker.facing)


# ---------------------------------------------------------------- citas

func plan_date(venue: String, first := true) -> void:
	var v := CityPlan.venue(venue)
	if v.is_empty() or not DATES.has(v.type):
		return
	date = {"name": "%s en %s" % [DATES[v.type], v.name], "pos": v.out, "venue": venue, "t": 0.0}
	world.set_target(date.name, v.out)
	if first and online():
		_date.rpc_id(partner(), venue)


@rpc("any_peer", "reliable")
func _date(venue: String) -> void:
	if _from() != 0:
		plan_date(venue, false)
		if not date.is_empty():
			Life.notify("%s te invitó: %s" % [Life.duo.d().name, date.name], "Quedó marcado en el mapa.", "good")


# ---------------------------------------------------------------- por cuadro

func _process(dt: float) -> void:
	_live_t -= dt
	for id: int in asks.keys():
		asks[id][1] -= dt
		if asks[id][1] <= 0.0:
			asks.erase(id)
	if holding:
		_follow(dt)
	if led:
		world.walker.pull = _pull
		var g: Dictionary = net.friends.get(led, {})
		if g.is_empty() or g.to == Vector3.INF or world.walker.mode != Walker.Mode.FOOT or g.to.distance_to(world.walker.global_position) > 14.0:
			let_go()
	if with and not world.doing.on():
		if multiplayer.get_peers().has(with):
			_enough.rpc_id(with)
		with = 0
	if riding:
		var f: Dictionary = net.friends.get(riding, {})
		if f.is_empty() or not is_instance_valid(f.car):
			get_off()
		else:
			world.walker.global_position = f.car.global_position
	_t -= dt
	if _t > 0.0 or not online():
		return
	_t = 1.0
	var f: Dictionary = net.friends[partner()]
	var close: bool = f.to != Vector3.INF and f.to.distance_to(world.focus()) < 14.0
	if close:
		Life.needs.add("stress", -0.12)
		_near += 1.0
		if _near >= 60.0:
			_near = 0.0
			Life.duo.bond(1.0)
	if not date.is_empty():
		if close and (world.insides.at == date.venue or world.focus().distance_to(date.pos) < 16.0):
			date.t += 1.0
			if date.t >= 25.0:
				Life.duo.bond(10.0)
				Life.duo.d().dates += 1
				Life.needs.add("stress", -30.0)
				Life.notify("Una gran salida", date.name, "good")
				date = {}
				changed.emit()
	# Cambios hechos por otras pantallas (compras, heladera, permisos, autos)
	for id: String in Life.s.props:
		if not Life.duo.shared(id):
			continue
		var r := Life.estate.rec(id)
		var h := hash(Life.bag.box("fridge_" + id))
		if _seen.has(id) and _seen[id][0] != h and Life.duo.allowed(id, "fridge") and not _seen[id][2] < float(r.get("ft", 0.0)):
			r["ft"] = LifeDuo.now()
			_home.rpc_id(partner(), {"id": id, "owner": Life.duo.d().id if Life.duo.guest(id) else Life.duo.me(), "furniture": [], "gone": {}, "fridge": Life.bag.box("fridge_" + id), "ft": r.ft})
		var n: int = r.furniture.size()
		if _seen.has(id) and _seen[id][1] != n:
			_home.rpc_id(partner(), Life.duo.pack(id))
		_seen[id] = [h, n, float(r.get("ft", 0.0))]
	var s := hash([Life.duo.d().give, Life.duo.d().homes, Life.duo.d().pot.get(Life.duo.me(), []), _cars()])
	if _seen.get("#", s) != s:
		_send_all()
	_seen["#"] = s


## Voy de la mano: camino al lado y mi palanca tambien cuenta.
func _follow(dt: float) -> void:
	var f: Dictionary = net.friends.get(holding, {})
	var w := world.walker
	if f.is_empty() or f.car or f.to == Vector3.INF or f.to.distance_to(w.global_position) > 9.0 or w.mode != Walker.Mode.POSE:
		let_go()
		return
	_pull_t -= dt
	if _pull_t <= 0.0:
		_pull_t = 0.07
		var m := w.move.limit_length(1.0) if not w.locked else Vector2.ZERO
		_steer.rpc_id(holding, Vector3(m.x, 0, -m.y).rotated(Vector3.UP, w.view_yaw))
	var n: Node3D = f.node
	var yaw := n.global_rotation.y
	w.global_position = n.global_position + Basis(Vector3.UP, yaw) * Vector3(_gap, 0, 0)
	w.facing = yaw
	w.human.rotation.y = yaw
	w.speed = f.v
	w.human.hand = "L"
	w.human.locomote(f.v)
	if f.node is Human:      # cada cuerpo tiene su ancho: se acercan hasta que las manos se juntan
		_gap = lerpf(_gap, (f.node as Human).hand_out() + w.human.hand_out(), 1.0 - exp(-4.0 * dt))


func prompts(o: Array, p: Vector3) -> void:
	for id: int in asks:
		if net.friends.has(id):
			o.append({"text": ASK[String(asks[id][0]).get_slice(":", 0)][1] + " " + net.friends[id].name, "act": "net", "data": {"do": "accept", "id": id}, "pos": p, "d": -3.0, "pri": 0})
	for id: int in net.friends:
		var f: Dictionary = net.friends[id]
		if f.to == Vector3.INF:
			continue
		if f.car and absf(f.v) < 2.5 and f.to.distance_to(p) < 4.2:
			o.append({"text": "Subir con " + f.name, "act": "net", "data": {"do": "ride", "id": id}, "pos": f.to, "d": 0.2, "pri": 1})
		elif f.car == null and f.node.visible and f.to.distance_to(p) < 2.6 and peers.has(id):
			o.append({"text": "Interactuar con " + f.name, "act": "net", "data": {"do": "menu", "id": id}, "pos": f.to, "d": 0.4, "pri": 2})


func use(q: Dictionary) -> void:
	match q.get("do", ""):
		"accept": accept(q.id)
		"ride": get_on(q.id)
		"off": get_off()
		"let_go": let_go()
		"steps":
			world.ui.choose("Bailar juntos", "Bailan hasta que alguno se mueva", Doing.MOVES.Bailes.map(func(m: Array) -> Array: return [m[0], ask.bind(q.id, "dance:" + m[1])]))
		"menu":
			if not net.friends.has(q.id):
				return
			var id: int = q.id
			var l := [["Saludar", func() -> void: net.emote("wave")], ["Chocar los cinco", ask.bind(id, "five")], ["Bailar juntos", func() -> void: use.call_deferred({"do": "steps", "id": id})]]
			if romance_ok(id):
				l += [["Abrazar", ask.bind(id, "hug")], ["Ir de la mano", ask.bind(id, "hand")]]
				if Life.duo.couple() and Life.duo.d().id == peers[id].id:
					l += [["Dar un beso", ask.bind(id, "kiss")], ["Bailar un lento", ask.bind(id, "slow")]]
			l.append(["Selfie", world.ui.photo_mode])
			if not Life.duo.on() or Life.duo.d().id == peers[id].id:
				if romance_ok(id) and not Life.duo.couple():
					l.append(["Proponer ser pareja", ask.bind(id, "pareja")])
				if not Life.duo.on():
					l.append(["Proponer vivir juntos", ask.bind(id, "casa")])
			world.ui.choose(net.friends[id].name, "", l)

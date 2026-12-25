class_name NetPlay
extends Node
## Recorrer la ciudad con amigos en la misma red Wi-Fi. Sin servidores: un telefono crea la partida y los demas entran.
## Cada uno conserva su propia vida; con quien viva se comparten casa, decoracion, autos y cuenta (ver DuoNet).

signal changed

static var port := 24570
static var beacon := 24571
const MAX := 4
const SEND_MAX := 1.0e9
static var extra := PackedStringArray()      ## redes que agregan las pruebas
static var HOLA := "LINEAROJA?".to_utf8_buffer()

var world: OpenWorld
var friends: Dictionary = {}      ## par -> {name, look, node, car, model, to, yaw, anim, v}
var found: Dictionary = {}        ## ip -> nombre
var state := ""                   ## "", "host", "guest", "joining"
var code := ""                    ## sala por internet en la que se esta
var _key := ""                    ## para recuperar la sala propia si se corta
var _mine := false
var _tries := 0
var _bye_from := false
var duo: DuoNet
var share: NetShare
var _udp: PacketPeerUDP
var _clock_t := 0.0
var _listen: PacketPeerUDP
var _t := 0.0
var _ask := 0
var _ask_t := 0.0
var _search_t := 0.0
var _sent := {}                   ## envio -> [par, monto, nombre], hasta que el otro confirma
var _sent_n := 0


func setup(w: OpenWorld) -> void:
	world = w
	duo = DuoNet.new()
	duo.name = "Duo"
	add_child(duo)
	duo.setup(self)
	share = NetShare.new()
	share.name = "Share"
	add_child(share)
	share.setup(self)
	Updater.offered.connect(func(v: String) -> void:
		if Life.running:
			Life.notify("Hay una versión nueva: %s" % v, "El otro teléfono te la pasa por Wi-Fi: Menú, Ajustes, Actualizar.", "good"))
	multiplayer.peer_connected.connect(func(id: int) -> void:
		_hello.rpc_id(id, Life.full_name(), JSON.stringify(Life.s.look))
		duo.hello(id)
		share.hello(id)
		var e := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if e and e.get_peer(id):
			e.get_peer(id).set_timeout(0, 5000, 12000)
		if state == "host":
			_clock.rpc_id(id, fposmod(Life.s.minutes, 1440.0), Life.weather(), true))
	multiplayer.peer_disconnected.connect(_gone)
	multiplayer.connected_to_server.connect(func() -> void:
		_tries = 0
		state = "guest"
		Life.notify("Conectado", "Ya estás en la ciudad con tus amigos.", "good")
		changed.emit()
		_check_version(multiplayer.multiplayer_peer))
	multiplayer.connection_failed.connect(func() -> void:
		if code != "":
			_cut()
			return
		stop()
		Life.notify("No se pudo conectar", "Revisá que ambos usen el mismo Wi-Fi.", "bad"))
	multiplayer.server_disconnected.connect(func() -> void:
		if code != "":
			_cut()
			return
		stop()
		Life.notify("La partida en red terminó", ""))


## Direcciones de red local, primero las de Wi-Fi o internet compartido (la de datos moviles suele ser 10.x).
static func addresses() -> PackedStringArray:
	var o := extra.duplicate()
	for pre in ["192.168.", "172.", "10."]:
		for a: String in IP.get_local_addresses():
			if a.begins_with(pre) and (pre != "172." or int(a.get_slice(".", 1)) in range(16, 32)):
				o.append(a)
	return o


static func address() -> String:
	var l := addresses()
	return "sin red" if l.is_empty() else "  o  ".join(l)


func host() -> bool:
	stop()
	var p := ENetMultiplayerPeer.new()
	if p.create_server(port, MAX - 1) != OK:
		Life.notify("No se pudo crear la partida", "El puerto está ocupado o no hay red.", "bad")
		return false
	multiplayer.multiplayer_peer = p
	state = "host"
	_udp = PacketPeerUDP.new()
	if _udp.bind(beacon) != OK:
		_udp = null
	changed.emit()
	return true


## Pregunta direccion por direccion en la red local: iOS no deja difundir a todos sin un permiso especial de Apple.
func search() -> void:
	if _listen == null:
		_listen = PacketPeerUDP.new()
		if _listen.bind(0) != OK:
			_listen = null
	_search_t = 20.0


func _probe(dt: float) -> void:
	_search_t -= dt
	_ask_t -= dt
	if _ask_t > 0.0 or state != "":
		return
	_ask_t = 0.05
	var nets := addresses()
	if nets.is_empty():
		return
	for i in 8:
		var a := nets[(_ask / 254) % nets.size()]
		var ip := a.substr(0, a.rfind(".") + 1) + str(_ask % 254 + 1)
		_ask += 1
		_listen.set_dest_address(ip, beacon)
		_listen.put_packet(HOLA)


func join(ip: String) -> bool:
	stop()
	if not ip.is_valid_ip_address():
		Life.notify("Dirección no válida", "Se ve como 192.168.0.12.", "bad")
		return false
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, port) != OK:
		return false
	multiplayer.multiplayer_peer = p
	state = "joining"
	changed.emit()
	return true


# ---------------------------------------------------------------- por internet

static var relay := ""            ## direccion del rele; las pruebas usan una local
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"


static func relay_url() -> String:
	if relay == "" and FileAccess.file_exists("res://data/red.json"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/red.json"))
		relay = String(d.get("url", "")) if d is Dictionary else ""
	return relay


## Abre una sala privada: solo entra quien tenga el codigo.
func open_room() -> bool:
	var c := ""
	var b := Crypto.new().generate_random_bytes(6)
	for i in 6:
		c += LETTERS[b[i] % LETTERS.length()]
	_key = Crypto.new().generate_random_bytes(12).hex_encode()
	_tries = 0
	return _online(c, true)


func join_room(c: String) -> bool:
	c = c.to_upper().replace(" ", "").replace("-", "")
	if c.length() != 6 or RegEx.create_from_string("^[A-HJ-NP-Z2-9]{6}$").search(c) == null:
		Life.notify("Código incompleto", "Son seis letras y números, sin O, I, 0 ni 1.", "bad")
		return false
	_key = ""
	_tries = 0
	return _online(c, false)


func _online(c: String, mine: bool) -> bool:
	stop()
	var p := RelayPeer.new()
	if relay_url() == "" or p.start(relay_url(), c, mine, _key, str(Updater.base())) != OK:
		Life.notify("No se pudo conectar", "Revisá la conexión a internet.", "bad")
		return false
	code = c
	_mine = mine
	multiplayer.multiplayer_peer = p
	state = "joining"
	changed.emit()
	return true


## Se corto la conexion de una sala. Si no fue a proposito, se vuelve a entrar sola durante medio minuto.
func _cut() -> void:
	var p := multiplayer.multiplayer_peer as RelayPeer
	var why := p.reason if p else 0
	var c := code
	var mine := _mine
	var k := _key
	var was := state
	var n := _tries
	stop()
	var back := why in [0, 4001] or why == 4004 and n > 0 or why == 4009 and mine
	if _bye_from or not back or n >= 6 or was == "joining" and n == 0:
		_bye_from = false
		Life.notify("No se pudo entrar" if was == "joining" else "La sala terminó", RelayPeer.REASONS.get(why, "Se cortó la conexión a internet."), "bad")
		return
	if n == 0:
		Life.notify("Se cortó la conexión", "Reconectando con la sala %s…" % c, "warn")
	state = "joining"
	changed.emit()
	await get_tree().create_timer(1.5 + n * 1.5).timeout
	if state != "joining" or code != "" or not is_inside_tree():
		return                      # mientras tanto se eligio otra cosa
	_key = k
	_online(c, mine)
	_tries = n + 1


func stop() -> void:
	code = ""
	for id: int in friends.keys():
		_gone(id)
	if state in ["host", "guest"] and multiplayer.multiplayer_peer is RelayPeer and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_bye.rpc()
	if state in ["host", "guest"] and multiplayer.multiplayer_peer is ENetMultiplayerPeer and (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host:
		_bye.rpc()                     # que el otro se entere ya y no por espera agotada
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).host.flush()
	if state != "" and multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	state = ""
	_udp = null
	Life.shared_weather = ""
	Life.shared = false
	Life.wait = 0.0
	changed.emit()


## Si el otro no se presenta es porque su juego es de otra version y no se entienden.
func _check_version(p: MultiplayerPeer) -> void:
	await get_tree().create_timer(8.0).timeout
	if state == "guest" and friends.is_empty() and multiplayer.multiplayer_peer == p:
		stop()
		Life.notify("Tienen versiones distintas del juego", "Instalen la misma versión en los dos teléfonos.", "bad")


@rpc("any_peer", "reliable")
func _bye() -> void:
	var id := multiplayer.get_remote_sender_id()
	_gone(id)
	if id == 1:
		_bye_from = code != ""
		stop.call_deferred()


func _exit_tree() -> void:
	if state != "":
		stop()


func _gone(id: int) -> void:
	duo.gone(id)
	refund(id)
	share.gone(id)
	if friends.has(id):
		Life.notify(friends[id].name + " salió de la ciudad", "")
		for n: Variant in [friends[id].node, friends[id].box] + friends[id].fleet.values().map(func(c: Dictionary) -> Variant: return c.node):
			if is_instance_valid(n):
				n.queue_free()
		friends.erase(id)
		Life.shared = not friends.is_empty()
		changed.emit()


@rpc("any_peer", "reliable")
func _hello(n: String, look: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var l: Variant = JSON.parse_string(look.left(2000))
	if friends.has(id) or friends.size() >= MAX or not l is Dictionary:
		return
	var d := Look.hero_look(l.hero) if l.get("hero") is String and Look.HEROES.has(l.hero) else Look.default_look()
	for k: String in d:                 # solo claves conocidas y del mismo tipo
		if l.has(k) and typeof(l[k]) == typeof(d[k]) or l.has(k) and l[k] is float and d[k] is int:
			d[k] = l[k]
	if not d.sex in ["m", "f"] or not d.outfit in Look.FACES_M + Look.FACES_F:
		d = Look.default_look()
	var h := Human.create(d)
	world.add_child(h)
	var tag := Label3D.new()
	tag.text = n.left(24)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.05
	tag.font_size = 40
	tag.pixel_size = 0.004
	tag.outline_size = 10
	h.add_child(tag)
	h.visible = false
	# fleet: autos que tiene en la calle (uid -> {model, custom, pos, q, node}); uid: el que maneja; box: vehiculo sin ficha (barco, helicoptero)
	friends[id] = {"name": n.left(24), "node": h, "car": null, "model": "", "fleet": {}, "uid": "", "box": null, "prop": "", "puff": 1.0, "to": Vector3.INF, "yaw": 0.0, "anim": "idle", "v": 0.0, "place": "", "quat": Quaternion.IDENTITY}
	Life.shared = true
	Life.notify(n.left(24) + " llegó a la ciudad", "Lo ves en el mapa.", "good")
	changed.emit()


@rpc("any_peer", "unreliable_ordered")
func _state(p: Vector3, q: Quaternion, speed: float, anim: String, prop: String, model: String, uid: String, place: String) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if f.is_empty() or not p.is_finite() or not q.is_finite() or not is_finite(speed):
		return
	if f.to == Vector3.INF or f.to.distance_to(p) > 40.0:
		f.node.global_position = p
		if is_instance_valid(f.car):
			f.car.global_position = p
	f.to = p
	f.quat = q.normalized()
	f.v = clampf(speed, -120.0, 120.0)
	f.anim = anim.left(16)
	f.prop = prop.left(24)
	f.place = place.left(24)
	model = model if VehicleRegistry.has(model) else ""
	uid = uid.left(12) if model != "" else ""
	if model != f.model or uid != f.uid:
		f.model = model
		f.uid = uid
		if is_instance_valid(f.box):
			f.box.queue_free()
		f.box = null
		pick_car(f)


## El auto que maneja es el mismo que ya se veia estacionado. Si todavia no llego la ficha, se arma uno provisorio.
func pick_car(f: Dictionary) -> void:
	f.car = null
	if f.model == "":
		return
	var c: Dictionary = f.fleet.get(f.uid, {})
	if not c.is_empty() and c.model == f.model:
		if is_instance_valid(c.node):
			f.car = c.node
			if is_instance_valid(f.box):
				f.box.queue_free()
				f.box = null
			return
	if not is_instance_valid(f.box):
		var v := VehicleVisual.new()
		world.add_child(v)
		v.setup(VehicleRegistry.config(f.model), c.get("custom", {}))
		v.global_transform = Transform3D(Basis(f.quat), f.to)
		f.box = v
	f.car = f.box


@rpc("any_peer", "reliable")
func _emote(k: String) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if f.is_empty() or not _near(f):
		return
	if k in Doing.DANCES:
		Life.notify(f.name + " está bailando", "Acercate para bailar juntos.")
	elif k in ["wave", "clap", "heart", "vsign"]:
		Life.notify(f.name, {"wave": "te saluda", "clap": "aplaude", "heart": "te manda un corazón", "vsign": "amor y paz"}[k])


func _near(f: Dictionary) -> bool: return f.to != Vector3.INF and f.to.distance_to(world.focus()) < 40.0
func emote(k: String) -> void: world.doing.move(k)


## Avisa que empezo un gesto o baile (la animacion misma viaja con la posicion).
func emoted(k: String) -> void:
	if state in ["host", "guest"] and not friends.is_empty():
		_emote.rpc(k)


# ------------------------------------------------------------- armas y poderes

var _arm := ""
var _arm_t := 0.0

## Se pueden golpear solo si los dos lo activaron en Ajustes, y nunca con un personaje menor de por medio.
func fights(f: Dictionary) -> bool: return bool(SaveSystem.setting("pvp")) and f.get("pvp", false) and _grown()
func _grown() -> bool: return Look.years(Life.s.look) >= 18


## Que lleva en la mano, si apunta y hacia donde. Solo sale cuando cambia algo o mientras apunta.
func _send_arm(dt: float) -> void:
	_arm_t -= dt
	var a := world.arsenal
	var up := a.up if is_instance_valid(a.up) else null
	var on := a.out and up != null and up.goal > 0.5
	var k := "%s/%s/%s/%s" % [a.cur() if a.out else "", on, bool(SaveSystem.setting("pvp")) and _grown(), world.powers.shield > 0.0]
	if _arm_t > 0.0 and k == _arm or k == _arm and not on and _arm_t > -4.0:
		return
	_arm = k
	_arm_t = 0.1
	_armed.rpc(a.cur() if a.out else "", on, up.yaw if up else 0.0, up.pitch if up else 0.0, bool(SaveSystem.setting("pvp")) and _grown())


@rpc("any_peer", "unreliable_ordered")
func _armed(id: String, on: bool, yaw: float, pitch: float, pvp: bool) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if f.is_empty() or not is_finite(yaw) or not is_finite(pitch):
		return
	f["pvp"] = pvp
	if not Arsenal.LIST.has(id) and not f.has("up"):
		return
	if not is_instance_valid(f.get("up")) or f.up.get_parent() != f.node.skeleton:
		f["up"] = Upper.of(f.node)
	f.up.wield(id if Arsenal.LIST.has(id) else "")
	f.up.goal = 1.0 if on else 0.0
	f.up.yaw = clampf(yaw, -PI, PI)
	f.up.pitch = clampf(pitch, -1.0, 1.0)


func fired(id: String, a: Vector3, b: Vector3) -> void:
	if not friends.is_empty():
		_fired.rpc(id, a, b)


@rpc("any_peer", "unreliable")
func _fired(id: String, a: Vector3, b: Vector3) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if f.is_empty() or not Arsenal.LIST.has(id) or not Arsenal.LIST[id].has("sound") or not a.is_finite() or not b.is_finite() or a.distance_to(b) > 90.0:
		return
	world.fx.beam(a, b, 0.014, Color(1.0, 0.9, 0.62), 0.07)
	world.fx.flash(a, Color(1.0, 0.82, 0.5), 2.6)
	AudioManager.at(self, Arsenal.LIST[id].sound, a, 0.0, 1.0, 140.0)
	if is_instance_valid(f.get("up")):
		f.up.once("u_shoot", 1.6)


func swung(anim: String) -> void:
	if not friends.is_empty():
		_swung.rpc(anim)


@rpc("any_peer", "unreliable")
func _swung(anim: String) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if not f.is_empty() and f.car == null and anim.begins_with("u_") and f.node.anim.has_animation(anim):
		f.node.current = ""
		f.node.play(anim, 1.4, 0.08)
		f["act_t"] = 0.4
		AudioManager.at(self, "silbido_0", f.node.global_position, -2.0)


func power(kind: String, at: Vector3, v: Vector3, c: Color) -> void:
	if not friends.is_empty():
		_power.rpc(kind, at, v, c)


@rpc("any_peer", "reliable")
func _power(kind: String, at: Vector3, v: Vector3, c: Color) -> void:
	if friends.has(multiplayer.get_remote_sender_id()) and at.is_finite() and v.is_finite() and v.length() < 90.0:
		world.powers.remote(kind, at, v, Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1)))


func harm(id: int, push: Vector3, dmg: float) -> void:
	if friends.has(id) and fights(friends[id]):
		_harm.rpc_id(id, push, dmg)


@rpc("any_peer", "reliable")
func _harm(push: Vector3, dmg: float) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if f.is_empty() or not fights(f) or not push.is_finite() or not is_finite(dmg) or world.fleet.driving or world.insides.at != "":
		return
	if world.powers.blocks(f.node.global_position):
		return
	world.hurt_me(clampf(dmg, 0.0, 30.0) * 0.5, f.node.global_position)
	if push.length() > 4.5 and world.safe_t <= 0.0:
		world.walker.knock(push.limit_length(12.0))


# ------------------------------------------------------------- dinero

## Manda dinero a cualquiera que este conectado. Sale de la cuenta al enviar y vuelve si el otro no llega a recibirlo.
func send_money(id: int, a: float) -> bool:
	a = Life.whole(a) if is_finite(a) else 0.0
	if not friends.has(id) or not is_finite(a) or a <= 0.0 or a > SEND_MAX:
		return false
	var who: String = friends[id].name
	if not Life.bank.pay(a, "Transferencia a " + who):
		return false
	_sent_n += 1
	_sent[_sent_n] = [id, a, who]
	_money.rpc_id(id, _sent_n, a)
	return true


## Se corto antes de que el otro confirmara: vuelve a la cuenta.
func refund(id: int) -> void:
	for k: int in _sent.keys():
		if _sent[k][0] == id:
			Life.bank.earn(_sent[k][1], "Transferencia devuelta")
			Life.notify("La transferencia no llegó", "%s volvieron a tu cuenta." % Life.money(_sent[k][1]), "warn")
			_sent.erase(k)


@rpc("any_peer", "reliable")
func _money(n: int, a: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not friends.has(id) or not is_finite(a) or a <= 0.0 or a > SEND_MAX:
		return
	var who: String = friends[id].name
	Life.bank.earn(a, "Transferencia de " + who)
	Life.notify("%s te mandó %s" % [who, Life.money(a)], "Ya están en tu cuenta del banco.", "good")
	Life.message(who, "Te transferí %s." % Life.money(a))
	Life.save_game()
	_money_ok.rpc_id(id, n)


@rpc("any_peer", "reliable")
func _money_ok(n: int) -> void:
	if _sent.has(n) and _sent[n][0] == multiplayer.get_remote_sender_id():
		Life.notify("Transferencia enviada", "%s recibió %s." % [_sent[n][2], Life.money(_sent[n][1])], "good")
		_sent.erase(n)
		Life.save_game()


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	if _listen:
		while _listen.get_available_packet_count() > 0:
			var t := _listen.get_packet().get_string_from_utf8()
			if t.begins_with("LINEAROJA|"):
				var ip := _listen.get_packet_ip()
				var who := t.get_slice("|", 1).left(24)
				if found.get(ip, "") != who:
					found[ip] = who
					changed.emit()
		if _search_t > 0.0:
			_probe(dt)
	if _udp:
		while _udp.get_available_packet_count() > 0:
			if _udp.get_packet() == HOLA:
				_udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port())
				_udp.put_packet(("LINEAROJA|" + Life.full_name()).to_utf8_buffer())
	if state == "joining" and code != "" and _mine and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		state = "host"
		_tries = 0
		Life.notify("Sala abierta: " + code, "Pasales el código a tus amigos.", "good")
		changed.emit()
	if state == "host" and not friends.is_empty():
		_clock_t -= dt
		if _clock_t <= 0.0:
			_clock_t = 6.0
			_clock.rpc(fposmod(Life.s.minutes, 1440.0), Life.weather(), false)
	if state in ["host", "guest"] and not friends.is_empty() and not Life.shared:
		Life.shared = true
	if state in ["host", "guest"] and not friends.is_empty():
		_send_arm(dt)
		_t -= dt
		if _t <= 0.0:
			_t = 1.0 / 14.0
			var v := world.fleet.driving
			var w := world.walker
			if v:
				_state.rpc(v.global_position, v.global_basis.get_rotation_quaternion(), v.speed, "", "", v.config.id, world.fleet.uid, "")
			elif duo.riding:
				_state.rpc(w.global_position, Quaternion.IDENTITY, 0.0, "ride_along", "", "", "", "")
			elif w.mode != Walker.Mode.HIDDEN:
				_state.rpc(w.global_position, Quaternion(Vector3.UP, w.facing), w.speed, w.human.current, w.human.prop_id, "", "", world.insides.at)
	for id: int in friends:
		var f: Dictionary = friends[id]
		if f.to == Vector3.INF:
			continue
		if f.model != "" and not is_instance_valid(f.car):
			pick_car(f)
		var n: Node3D = f.car if f.car else f.node
		f.node.visible = f.car == null and f.anim != "ride_along" and (f.place == world.insides.at or not (_flat(f.place) or _flat(world.insides.at)))
		var k := 1.0 - exp(-dt * 11.0)
		var to: Vector3 = f.to
		var q: Quaternion = f.quat
		var me := world.walker
		# Quien va de mi mano se dibuja a mi lado: por internet su posicion llega atrasada
		if id == duo.led and f.car == null and to.distance_to(me.global_position) < 6.0:
			q = Quaternion(Vector3.UP, me.facing)
			to = me.global_position + q * Vector3((f.node as Human).hand_out() + me.human.hand_out(), 0, 0)
			k = 1.0 - exp(-dt * 30.0)
		n.global_position = n.global_position.lerp(to, k)
		n.global_basis = Basis(n.global_basis.get_rotation_quaternion().slerp(q, k))
		if f.car:
			if f.fleet.has(f.uid):
				f.fleet[f.uid].pos = f.to
				f.fleet[f.uid].q = f.quat
			f.car.turn_wheels(f.v, dt)
			f.node.visible = true                 # se lo ve manejando
			f.node.global_transform = f.car.global_transform * f.car.seat_for(f.node)
			f.node.prop("")
			f.node.play("ride" if f.car.config.two_wheels else "drive")
			var dark: bool = world.sky.dark()
			if f.car.headlights_on != dark:
				f.car.set_headlights(dark, false)
		else:
			f.node.carry = f.anim.begins_with("cradle")
			f.node.hand = f.anim.right(1) if f.anim in ["idle_L", "idle_R", "walk_L", "walk_R"] else ""
			f.node.prop(f.prop)
			f["act_t"] = maxf(0.0, float(f.get("act_t", 0.0)) - dt)
			if f.act_t > 0.0:
				pass
			elif f.anim != "" and (absf(f.v) < 0.12 or f.anim in PoseMove.ONCE) and f.node.knows(f.anim):
				f.node.play(f.anim)
			else:
				f.node.locomote(f.v, f.anim == "walk_slow", f.anim.begins_with("lift"))
			f.puff -= dt
			if f.puff <= 0.0:
				f.puff = randf_range(0.8, 1.4)
				var m := Doing.mood(f.anim)
				if m != "":
					Doing.puff(f.node, m, 0.7 if m == "z" else 1.75)


func obstacles(o: Array) -> void:
	for f: Dictionary in friends.values():
		if f.to != Vector3.INF:
			o.append([f.to, 1.0, 2.4 if f.car else 0.5])
	share.obstacles(o)


func prompts(o: Array, p: Vector3) -> void:
	duo.prompts(o, p)
	share.car_prompts(o, p)
	for id: int in friends:
		var f: Dictionary = friends[id]
		if f.to != Vector3.INF and f.car == null and f.node.visible and not duo.peers.has(id) and f.to.distance_to(p) < 2.5:
			o.append({"text": "Saludar a " + f.name, "act": "net", "data": {}, "pos": f.to, "d": 0.5, "pri": 2})


func use(d: Dictionary) -> void:
	if d.get("do", "") == "take":
		share.ask_car(d.id, d.uid)
	elif d.has("do"):
		duo.use(d)
	else:
		emote("wave")


static func _flat(id: String) -> bool: return CityPlan.properties.has(id) and CityPlan.properties[id].kind == "flat"


## Misma hora y mismo clima para todos. `jump`: al entrar, el reloj del que llega se pone en hora (sin gastar necesidades).
## Despues, cada tanto, se corrige lo poco que se hayan separado: el atrasado avanza y el adelantado espera.
@rpc("any_peer", "reliable")
func _clock(m: float, w: String, jump: bool) -> void:
	if not is_finite(m) or state != "guest" or multiplayer.get_remote_sender_id() != 1:
		return
	if LifeUI.WEATHER_NAMES.has(w):
		Life.shared_weather = w
	var d := fposmod(m - Life.s.minutes + 720.0, 1440.0) - 720.0      # -720 a 720
	Life.wait = 0.0
	if jump:
		d = fposmod(d, 1440.0)
		if d > 2.0 and d < 1430.0:
			Life.s.minutes += d
			if d > 30.0:
				world.sky.snap(Life.hour(), Life.weather())
	elif share.night:
		return
	elif d > 0.4:
		Life.s.minutes += minf(d, 30.0)
	elif d < -0.4:
		Life.wait = minf(-d, 60.0)

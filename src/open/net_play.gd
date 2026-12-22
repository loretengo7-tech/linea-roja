class_name NetPlay
extends Node
## Recorrer la ciudad con amigos en la misma red Wi-Fi. Sin servidores: un telefono crea la partida y los demas entran.
## Cada uno conserva su propia vida (dinero, casa, necesidades); se comparten las personas y sus vehiculos.

signal changed

const PORT := 24570
const BEACON := 24571
const MAX := 4

var world: OpenWorld
var friends: Dictionary = {}      ## par -> {name, look, node, car, model, to, yaw, anim, v}
var found: Dictionary = {}        ## ip -> nombre
var state := ""                   ## "", "host", "guest", "joining"
var _udp: PacketPeerUDP
var _listen: PacketPeerUDP
var _t := 0.0
var _b := 0.0


func setup(w: OpenWorld) -> void:
	world = w
	multiplayer.peer_connected.connect(func(id: int) -> void: _hello.rpc_id(id, Life.full_name(), JSON.stringify(Life.s.look)))
	multiplayer.peer_disconnected.connect(_gone)
	multiplayer.connected_to_server.connect(func() -> void:
		state = "guest"
		Life.notify("Conectado", "Ya estás en la ciudad con tus amigos.", "good")
		changed.emit())
	multiplayer.connection_failed.connect(func() -> void:
		stop()
		Life.notify("No se pudo conectar", "Revisá que ambos usen el mismo Wi-Fi.", "bad"))
	multiplayer.server_disconnected.connect(func() -> void:
		stop()
		Life.notify("La partida en red terminó", ""))


static func address() -> String:
	for a: String in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			return a
	return "sin red"


func host() -> bool:
	stop()
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX - 1) != OK:
		Life.notify("No se pudo crear la partida", "El puerto está ocupado o no hay red.", "bad")
		return false
	multiplayer.multiplayer_peer = p
	state = "host"
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)
	_udp.set_dest_address("255.255.255.255", BEACON)
	changed.emit()
	return true


func search() -> void:
	if _listen == null:
		_listen = PacketPeerUDP.new()
		if _listen.bind(BEACON) != OK:
			_listen = null


func join(ip: String) -> bool:
	stop()
	if not ip.is_valid_ip_address():
		Life.notify("Dirección no válida", "Se ve como 192.168.0.12.", "bad")
		return false
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, PORT) != OK:
		return false
	multiplayer.multiplayer_peer = p
	state = "joining"
	changed.emit()
	return true


func stop() -> void:
	for id: int in friends.keys():
		_gone(id)
	if state != "" and multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	state = ""
	_udp = null
	changed.emit()


func _exit_tree() -> void:
	if state != "":
		stop()


func _gone(id: int) -> void:
	if friends.has(id):
		Life.notify(friends[id].name + " salió de la ciudad", "")
		for k in ["node", "car"]:
			if is_instance_valid(friends[id][k]):
				friends[id][k].queue_free()
		friends.erase(id)
		changed.emit()


@rpc("any_peer", "reliable")
func _hello(n: String, look: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var l: Variant = JSON.parse_string(look.left(2000))
	if friends.has(id) or friends.size() >= MAX or not l is Dictionary:
		return
	var d := Look.default_look()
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
	friends[id] = {"name": n.left(24), "node": h, "car": null, "model": "", "to": Vector3.INF, "yaw": 0.0, "anim": "idle", "v": 0.0, "quat": Quaternion.IDENTITY}
	Life.notify(n.left(24) + " llegó a la ciudad", "Lo ves en el mapa.", "good")
	changed.emit()


@rpc("any_peer", "unreliable_ordered")
func _state(p: Vector3, q: Quaternion, speed: float, anim: String, model: String, paint: String) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if f.is_empty() or not p.is_finite() or not q.is_finite():
		return
	if f.to == Vector3.INF or f.to.distance_to(p) > 40.0:
		f.node.global_position = p
	f.to = p
	f.quat = q.normalized()
	f.v = clampf(speed, -120.0, 120.0)
	f.anim = anim
	if model != f.model and (model == "" or VehicleRegistry.has(model)):
		f.model = model
		if is_instance_valid(f.car):
			f.car.queue_free()
		f.car = null
		if model != "":
			var v := VehicleVisual.new()
			world.add_child(v)
			v.setup(VehicleRegistry.config(model), {"paint": paint} if paint.is_valid_html_color() else {})
			v.global_position = p
			f.car = v


@rpc("any_peer", "reliable")
func _emote(k: String) -> void:
	var f: Dictionary = friends.get(multiplayer.get_remote_sender_id(), {})
	if not f.is_empty() and k in ["wave", "dance", "clap"]:
		f["emote"] = [k, 3.0]
		Life.notify(f.name, {"wave": "te saluda", "dance": "está bailando", "clap": "aplaude"}[k])


func emote(k: String) -> void:
	world.walker.act(k, 2.6)
	if state in ["host", "guest"]:
		_emote.rpc(k)


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	if _listen:
		while _listen.get_available_packet_count() > 0:
			var t := _listen.get_packet().get_string_from_utf8()
			if t.begins_with("LINEAROJA|"):
				found[_listen.get_packet_ip()] = t.get_slice("|", 1).left(24)
				changed.emit()
	if _udp:
		_b -= dt
		if _b < 0.0:
			_b = 1.5
			_udp.put_packet(("LINEAROJA|" + Life.full_name()).to_utf8_buffer())
	if state in ["host", "guest"] and not friends.is_empty():
		_t -= dt
		if _t <= 0.0:
			_t = 1.0 / 14.0
			var v := world.fleet.driving
			if v:
				_state.rpc(v.global_position, v.global_basis.get_rotation_quaternion(), v.speed, "", v.config.id, String(world.fleet.rec().get("custom", {}).get("paint", "")))
			elif world.walker.mode != Walker.Mode.HIDDEN and world.insides.at == "":
				_state.rpc(world.walker.global_position, Quaternion(Vector3.UP, world.walker.facing), world.walker.speed, world.walker.human.current, "", "")
	for id: int in friends:
		var f: Dictionary = friends[id]
		if f.to == Vector3.INF:
			continue
		var n: Node3D = f.car if f.car else f.node
		f.node.visible = f.car == null
		var k := 1.0 - exp(-dt * 11.0)
		n.global_position = n.global_position.lerp(f.to, k)
		n.global_basis = Basis(n.global_basis.get_rotation_quaternion().slerp(f.quat, k))
		if f.car == null:
			if f.has("emote"):
				f.node.play(f.emote[0])
				f.emote[1] -= dt
				if f.emote[1] <= 0.0:
					f.erase("emote")
			else:
				f.node.locomote(f.v, f.anim == "crouch")


func obstacles(o: Array) -> void:
	for f: Dictionary in friends.values():
		if f.to != Vector3.INF:
			o.append([f.to, 1.0, 2.4 if f.car else 0.5])


func prompts(o: Array, p: Vector3) -> void:
	for id: int in friends:
		var f: Dictionary = friends[id]
		if f.to != Vector3.INF and f.car == null and f.to.distance_to(p) < 2.5:
			o.append({"text": "Saludar a " + f.name, "act": "net", "data": {}, "pos": f.to, "d": 0.5, "pri": 2})


func use(_d: Dictionary) -> void: emote("wave")

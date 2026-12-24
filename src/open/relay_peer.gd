class_name RelayPeer
extends MultiplayerPeerExtension
## Conexion por internet a traves del rele (servidor/src/index.js): una sola conexion WebSocket segura por jugador, sin abrir puertos.
## Para el resto del juego es igual que la red local. Los paquetes salen juntos 14 veces por segundo, para gastar poco del plan gratuito.

const TICK := 1.0 / 14.0
const FULL := 120 * 1024
const REASONS := {4004: "Esa sala no existe o ya se cerró. Revisá el código.", 4003: "La sala está llena: entran hasta cuatro.", 4001: "Quien abrió la sala se fue.", 4009: "Ese código está en uso: probá de nuevo.", 4008: "La conexión mandó demasiados datos.", 4010: "Tienen versiones distintas del juego. Actualicen los dos."}

var reason := 0                     ## por que se corto (0: se cayo la conexion)
var _ws := WebSocketPeer.new()
var _st := CONNECTION_CONNECTING
var _id := 0
var _peers := {}
var _in: Array = []                 ## [origen, modo, datos]
var _out := PackedByteArray()
var _to := 0
var _mode := TRANSFER_MODE_RELIABLE
var _chan := 0
var _late := ""                     ## aviso que espera a que el juego lea los paquetes que llegaron antes
var _refuse := false
var _last := 0.0
var _beat := 0.0
var _heard := 0.0
var _born := 0.0


static func _now() -> float: return Time.get_ticks_msec() / 1000.0


## Abre la sala (`owner`) o entra. `key` deja recuperar la propia sala si se corto la conexion.
func start(url: String, code: String, owner: bool, key: String, version: String) -> Error:
	_ws.inbound_buffer_size = 2 * 1024 * 1024
	_ws.outbound_buffer_size = 2 * 1024 * 1024
	_ws.max_queued_packets = 8192
	_born = _now()
	return _ws.connect_to_url("%s/sala/%s?rol=%s&k=%s&v=%s" % [url, code, "abre" if owner else "entra", key.uri_encode(), version.uri_encode()])


func _poll() -> void:
	if _st == CONNECTION_DISCONNECTED:
		return
	_ws.poll()
	var t := _now()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if t - _born > 15.0:
				_drop(0)
			return
		WebSocketPeer.STATE_CLOSED:
			_read(t)
			if _st == CONNECTION_DISCONNECTED or _late != "" or not _in.is_empty():
				return
			_drop(maxi(_ws.get_close_code(), 0) if _ws.get_close_code() >= 4000 else 0)
			return
	_read(t)
	if _st == CONNECTION_DISCONNECTED:
		return
	if t - _beat > 10.0:
		_beat = t
		_ws.send_text("p")
	if _heard > 0.0 and t - _heard > 25.0:      # ni el latido vuelve: la conexion esta muerta aunque el telefono no lo sepa
		_drop(0)
		return
	if t - _last >= TICK:
		_last = t
		flush()


func _read(t: float) -> void:
	if _late != "":
		if not _in.is_empty():
			return
		var l := _late
		_late = ""
		_say(l)
		if _st == CONNECTION_DISCONNECTED:
			return
	while _ws.get_available_packet_count() > 0:
		var b := _ws.get_packet()
		_heard = t
		if _ws.was_string_packet():
			if not _in.is_empty() and b.size() > 1:
				_late = b.get_string_from_utf8()
				return
			_say(b.get_string_from_utf8())
			if _st == CONNECTION_DISCONNECTED:
				return
			continue
		var i := 0
		while i + 9 <= b.size():
			var n := b.decode_u32(i + 5)
			if i + 9 + n > b.size():
				break
			var who := b.decode_s32(i)
			if _peers.has(who):
				_in.append([who, b[i + 4], b.slice(i + 9, i + 9 + n)])
			i += 9 + n


func _say(s: String) -> void:
	if s == "P":
		return
	var d: Variant = JSON.parse_string(s)
	if not d is Dictionary:
		return
	match String(d.get("t", "")):
		"hola":
			_id = int(d.id)
			_st = CONNECTION_CONNECTED
			for p: Variant in d.pares:
				_join(int(p))
		"entra": _join(int(d.id))
		"sale": _leave(int(d.id))
		"fin": _drop(int(d.c))


func _join(p: int) -> void:
	if p != _id and not _peers.has(p):
		_peers[p] = true
		peer_connected.emit(p)


func _leave(p: int) -> void:
	if _peers.erase(p):
		_in = _in.filter(func(e: Array) -> bool: return e[0] != p)
		peer_disconnected.emit(p)


func _drop(why: int) -> void:
	reason = why
	_st = CONNECTION_DISCONNECTED
	for p: int in _peers.keys():
		_leave(p)
	_ws.close()


## Manda ya lo que este esperando.
func flush() -> void:
	if _out.is_empty() or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if _ws.put_packet(_out) == OK:
		_out = PackedByteArray()


func _put_packet_script(b: PackedByteArray) -> Error:
	if _st != CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if _mode != TRANSFER_MODE_RELIABLE and _ws.get_current_outbound_buffered_amount() > 48 * 1024:      # red lenta: las posiciones viejas no sirven
		return OK
	if _out.size() + b.size() + 9 > FULL:
		flush()
	var h := PackedByteArray()
	h.resize(9)
	h.encode_s32(0, _to)
	h[4] = _mode
	h.encode_u32(5, b.size())
	_out.append_array(h)
	_out.append_array(b)
	return OK


func _get_packet_script() -> PackedByteArray: return PackedByteArray() if _in.is_empty() else _in.pop_front()[2]
func _get_available_packet_count() -> int: return _in.size()
func _get_packet_peer() -> int: return 1 if _in.is_empty() else _in[0][0]
func _get_packet_mode() -> MultiplayerPeer.TransferMode: return (TRANSFER_MODE_RELIABLE if _in.is_empty() else _in[0][1]) as MultiplayerPeer.TransferMode
func _get_packet_channel() -> int: return 0
func _get_max_packet_size() -> int: return 200 * 1024
func _get_transfer_channel() -> int: return _chan
func _set_transfer_channel(c: int) -> void: _chan = c
func _get_transfer_mode() -> MultiplayerPeer.TransferMode: return _mode as MultiplayerPeer.TransferMode
func _set_transfer_mode(m: MultiplayerPeer.TransferMode) -> void: _mode = m
func _set_target_peer(p: int) -> void: _to = p
func _get_unique_id() -> int: return _id
func _is_server() -> bool: return _id == 1
func _is_server_relay_supported() -> bool: return false      # el rele ya le llega a todos
func _get_connection_status() -> MultiplayerPeer.ConnectionStatus: return _st as MultiplayerPeer.ConnectionStatus
func _is_refusing_new_connections() -> bool: return _refuse
func _set_refuse_new_connections(e: bool) -> void: _refuse = e
func _disconnect_peer(p: int, _force: bool) -> void: _leave(p)


func _close() -> void:
	if _st == CONNECTION_DISCONNECTED:
		return
	flush()
	_st = CONNECTION_DISCONNECTED
	_peers.clear()
	_in.clear()
	var w := _ws                 # el aviso de cierre se adelanta a lo que falte mandar: primero que salga todo
	var tree := Engine.get_main_loop() as SceneTree
	for i in 90:
		w.poll()
		if tree == null or w.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			return
		if i == 12:
			w.close()
		await tree.process_frame

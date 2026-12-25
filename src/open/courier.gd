class_name Courier
extends Node3D
## Pedidos por telefono: se paga, se prepara y una persona lo trae en moto por las calles, camina hasta la puerta, toca el
## timbre y lo entrega en mano. Si no sale nadie, lo deja en la puerta. En un departamento sube por el ascensor.

const FEE := 3.0
const SEAT := Vector3(0, 0.36, 0.22)
const SPEED := 9.5
const WAIT := 100.0            ## segundos que espera con el paquete
const SHOPS := {"restaurant": "Restaurante", "fastfood": "Comida rápida", "cafe": "Cafetería", "supermarket": "Supermercado", "pharmacy": "Farmacia", "petshop": "Mascotas", "hardware": "Ferretería", "electronics": "Electrónica", "workshop": "Repuestos", "furniture": "Muebles"}

signal changed

var world: OpenWorld
var state := ""                ## "", ride, walk, wait, back, leave
var man: Human
var moto: MeshInstance3D
var _path := PackedVector3Array()
var _i := 0
var _u := 0.0
var _v := 0.0
var _t := 0.0
var _at := Vector3.ZERO        ## donde entrega
var _curb := Transform3D.IDENTITY
var _from := Vector3.ZERO      ## local del que salio
var _yaw := 0.0
var _inside := false           ## sube al departamento
var _rng := RandomNumberGenerator.new()
var _ghost := {}               ## el del otro telefono {man, moto}
var _last := Vector3.ZERO


func setup(w: OpenWorld) -> void:
	world = w
	_rng.randomize()
	for o: Dictionary in orders():          # habia uno en camino al guardar
		o.left = minf(float(o.left), 10.0)


static func orders() -> Array:
	if not Life.s.has("orders"):
		Life.s["orders"] = []
	return Life.s.orders


func current() -> Dictionary: return orders()[0] if not orders().is_empty() else {}


func status(o: Dictionary) -> String:
	if o != current() or state == "" and float(o.left) > 0.0:
		return "Preparando el pedido"
	match state:
		"ride": return "En camino, a %d m" % int(moto.global_position.distance_to(_at))
		"walk", "wait": return "¡Está en la puerta!"
	return "Sale enseguida"


## `lines`: [[clase, id, cantidad]], clase "item" o "furn". `here`: traerlo donde estoy y no a casa.
func order(lines: Array, here := false, tag := "Pedido a domicilio") -> bool:
	if lines.is_empty():
		return false
	if orders().size() >= 4:
		Life.notify("Esperá un poco", "Ya hay cuatro pedidos en camino.", "warn")
		return false
	if not here and Life.s.home == "":
		Life.notify("Necesitás una casa", "O elegí que lo traigan donde estás.", "warn")
		return false
	var sum := FEE
	for e: Array in lines:
		sum += price(e[0], e[1]) * int(e[2])
	if not Life.bank.pay(sum, tag):
		return false
	var p := world.focus()
	if here and world.insides.at != "":
		p = CityPlan.venues[world.insides.at].out if CityPlan.venues.has(world.insides.at) else Life.estate.door(world.insides.at) if CityPlan.properties.has(world.insides.at) else p
	orders().append({"lines": lines.duplicate(true), "sum": sum, "home": "" if here else Life.s.home, "pos": [p.x, p.y, p.z], "left": _rng.randf_range(14.0, 24.0)})
	Life.notify("Pedido confirmado", "%s · te avisan cuando llegue" % Life.money(sum), "good")
	Life.deed.emit("order", {})
	Life.save_game()
	changed.emit()
	return true


static func price(kind: String, id: String) -> float: return float(Life.data.furniture[id].price) if kind == "furn" else Life.bag.price(id)


func _process(dt: float) -> void:
	if world == null or not world.ready_ok or not Life.active:
		return
	_ghosts(dt)
	var o := current()
	if o.is_empty():
		if state in ["ride", "walk", "wait"]:
			_clear()
		elif state != "":
			_move(dt, {})
		return
	if state == "":
		o.left = float(o.left) - dt
		if float(o.left) <= 0.0:
			_start(o)
		return
	_move(dt, o)


# ---------------------------------------------------------------- viaje

func _start(o: Dictionary) -> void:
	var me := world.focus()
	var home: String = o.home
	_inside = home != "" and world.insides.at == home and world.insides.is_flat()
	_at = Life.estate.door(home) if home != "" else Vector3(o.pos[0], o.pos[1], o.pos[2])
	if home == "" and Vector2(me.x - _at.x, me.z - _at.z).length() < 260.0 and world.insides.at == "" and world.fleet.driving == null:
		_at = me                               # lo sigue hasta donde este
	if world.insides.is_flat() and not _inside:      # estoy en otro departamento, lejos de todo
		_drop_off(o, "Se lo dejamos al encargado.")
		return
	if _inside:
		var it := world.insides.current()
		_at = it.door_spot()
		_make_man()
		_yaw = _away(it, _at)
		man.global_position = _at
		_last = _at
		_arrive()
		return
	if Vector2(me.x - _at.x, me.z - _at.z).length() > 260.0:
		if home == "":
			_drop_off(o, "No te encontraron: quedó en el depósito.")
		else:
			_drop_off(o, "Como no había nadie, quedó en tu casa.")
		return
	_curb = world.fleet.street_spot(_at, 2.4)
	var kinds := ["restaurant", "supermarket", "fastfood", "cafe"]
	var near_ := _at + Vector3(_rng.randf_range(-250, 250), 0, _rng.randf_range(-250, 250))
	var shop := CityPlan.venue_here(near_, [kinds.pick_random()])
	if shop.is_empty():
		shop = CityPlan.venue_here(near_, kinds + ["ramen", "sushi", "convenience"])
	var from: Vector3 = shop.out
	_from = from
	_path = lane(world.streets.route(from, _curb.origin), _curb.origin)
	var l := StreetGraph.length(_path)
	while l > 210.0 and _path.size() > 3:           # arranca fuera de la vista, no en la otra punta de la ciudad
		l -= _path[0].distance_to(_path[1])
		_path.remove_at(0)
	_i = 0
	_u = 0.0
	_v = SPEED * 0.6
	_make_man()
	_make_moto()
	man.wear_helmet(Color("d4371a").srgb_to_linear())
	state = "ride"
	_ride(0.0)
	Life.notify("Tu pedido salió", "Viene en moto.")
	changed.emit()


## Altura de la calle: la ciudad es plana, Shibuya no.
static func ground(p: Vector3) -> Vector3: return Vector3(p.x, 0.05 + (ShibuyaPlan.height(p.x, p.z) if ShibuyaPlan.here(p) else 0.0), p.z)


## Mano derecha de la calle (izquierda en Shibuya) y esquinas redondeadas.
static func lane(r: PackedVector3Array, end: Vector3) -> PackedVector3Array:
	var jp := ShibuyaPlan.here(end)
	var off := -2.2 if jp else 4.6
	var a := PackedVector3Array()
	for i in range(1, r.size() - 1):          # el primero y el ultimo son la puerta y el cordon
		if a.is_empty() or a[-1].distance_to(r[i]) > 1.0:
			a.append(ground(r[i]))
	if a.size() < 2:
		return PackedVector3Array([end + Vector3(0, 0, 0.1), end])
	var o := PackedVector3Array()
	for i in a.size():
		var f0 := (a[i] - a[i - 1]).normalized() if i > 0 else Vector3.ZERO
		var f1 := (a[i + 1] - a[i]).normalized() if i < a.size() - 1 else Vector3.ZERO
		var r0 := Vector3(-f0.z, 0, f0.x) * off
		var r1 := Vector3(-f1.z, 0, f1.x) * off
		if i == 0 or i == a.size() - 1 or f0.dot(f1) > 0.95:
			o.append(a[i] + (r1 if i == 0 else r0))
		elif f0.dot(f1) < -0.9:
			o.append(a[i] + r0)
			o.append(a[i] + r1)
		else:
			var c := a[i] + r0 + r1            # cruce de los dos carriles
			var p := c - f0 * 5.0
			var q := c + f1 * 5.0
			for k in 6:
				var u := k / 5.0
				o.append(p.lerp(c, u).lerp(c.lerp(q, u), u))
	if o.size() > 1:                       # se arrima al cordon; si queda en la otra mano, cruza de a poco
		var d := (o[-1] - o[-2]).normalized()
		var mid := a[-1] - end
		mid.y = 0.0
		mid = mid.normalized()
		var same := Vector3(-d.z, 0, d.x).dot(mid) * off < 0.0
		var from := o[-2]
		o.remove_at(o.size() - 1)
		for e: Array in [[8.0, 1.0]] if same else [[17.0, -1.0], [5.0, 1.0]]:
			var q := end - d * float(e[0]) + mid * (2.6 if e[1] > 0.0 else 5.0 if jp else 12.0)
			if (q - from).dot(d) > 1.0:
				o.append(ground(q))
	o.append(end)
	return o


func _make_man() -> void:
	if is_instance_valid(man):
		man.queue_free()
	var l := Look.random_look(_rng)
	l["top"] = "c03018"
	man = Human.create(l, true)
	add_child(man)
	_last = Vector3.ZERO


func _make_moto() -> void:
	if is_instance_valid(moto):
		moto.queue_free()
	moto = bike()
	add_child(moto)


static func bike() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = TrafficKit.mesh("raya_moto")
	m.layers = 2
	m.set_instance_shader_parameter("paint", Color.WHITE)
	var b := MeshInstance3D.new()
	var x := BoxMesh.new()
	x.size = Vector3(0.46, 0.44, 0.44)
	b.mesh = x
	b.layers = 2
	var s := StandardMaterial3D.new()
	s.albedo_color = Color("d4371a")
	s.roughness = 0.55
	b.material_override = s
	m.add_child(b)
	b.position = Vector3(0, 1.08, 0.82)
	var c := MeshInstance3D.new()
	var y := BoxMesh.new()
	y.size = Vector3(0.47, 0.07, 0.45)
	c.mesh = y
	c.layers = 2
	var w := StandardMaterial3D.new()
	w.albedo_color = Color(0.92, 0.90, 0.86)
	c.material_override = w
	b.add_child(c)
	c.position.y = 0.09
	return m


func _ride(dt: float) -> void:
	var p := _path[_i].lerp(_path[_i + 1], _u)
	var f := (_path[_i + 1] - _path[_i])
	var far := 0.0
	for k in range(_i + 1, _path.size() - 1):
		far += _path[k].distance_to(_path[k + 1])
		if far > 30.0: break
	far += _path[_i + 1].distance_to(p)
	var want := SPEED if state == "ride" else SPEED * 0.8
	if state == "ride":
		want = minf(want, sqrt(2.0 * 3.2 * maxf(0.0, far - 0.2)) + 0.5)
	if _i + 2 < _path.size():
		var g := _path[mini(_i + 3, _path.size() - 1)] - _path[_i + 1]
		if f.normalized().dot(g.normalized()) < 0.93:
			want = minf(want, 5.0)
	want = minf(want, _room(p, f.normalized()))
	_v = move_toward(_v, want, (4.0 if want > _v else 9.0) * dt)
	var step := _v * dt
	while step > 0.0 and _i < _path.size() - 1:
		var l := maxf(0.001, _path[_i].distance_to(_path[_i + 1]))
		var left := l * (1.0 - _u)
		if step < left:
			_u += step / l
			step = 0.0
		else:
			step -= left
			if _i + 2 >= _path.size():
				_u = 1.0
				break
			_i += 1
			_u = 0.0
	p = _path[_i].lerp(_path[_i + 1], _u)
	f = _path[_i + 1] - _path[_i]
	var to := atan2(-f.x, -f.z)
	var turn := angle_difference(_yaw, to)
	_yaw = to if dt <= 0.0 else lerp_angle(_yaw, to, 1.0 - exp(-dt * 7.0))
	var n := f.normalized() * 0.8
	var pitch := atan2(ground(p + n).y - ground(p - n).y, 1.6)
	moto.global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, clampf(turn * _v * 0.10, -0.42, 0.42)), ground(p))
	man.global_transform = moto.global_transform * Transform3D(Basis.IDENTITY, SEAT)
	man.play("ride")


## Velocidad que deja lo que tiene adelante: autos del transito y el jugador.
func _room(p: Vector3, f: Vector3) -> float:
	var out := 99.0
	for c: Dictionary in world.traffic.list:
		var d: Vector3 = c.xf.origin - p
		var ahead := d.dot(f)
		if ahead > 0.0 and ahead < 14.0 and absf(d.cross(f).y) < 1.7:
			out = minf(out, maxf(0.0, (ahead - c.len * 0.5 - 2.2) * 1.2))
	var q := world.focus() - p
	var a := q.dot(f)
	if a > 0.0 and a < 9.0 and absf(q.cross(f).y) < (1.6 if world.fleet.driving else 1.0) and absf(q.y) < 2.0:
		out = minf(out, maxf(0.0, (a - (3.4 if world.fleet.driving else 1.8)) * 1.2))
	return out


func _move(dt: float, o: Dictionary) -> void:
	_t += dt
	match state:
		"ride":
			_ride(dt)
			if _i >= _path.size() - 2 and (_u > 0.985 or _v < 0.4 and _path[-1].distance_to(moto.global_position) < 2.0):
				state = "walk"
				_t = 0.0
				man.global_position = moto.global_position + moto.global_basis.x * _side() * 0.8
				man.prop(_prop())
				changed.emit()
		"walk":
			var near := world.walker.global_position - man.global_position
			if near.length() < 1.45 and _t > 0.5 and man.global_position.distance_to(_at) < 4.0 or _t > 0.5 and _go(_at, 1.5, dt):
				_arrive()
			elif _t > 40.0:
				man.global_position = _at
				_arrive()
		"wait":
			var me := world.walker.global_position
			var d := me - man.global_position
			d.y = 0.0
			if d.length() < 9.0 and d.length() > 0.2:
				_yaw = lerp_angle(_yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 6.0))
				man.rotation.y = _yaw
			if fmod(_t, 14.0) < dt and _t > 5.0:
				AudioManager.at(world, "bell", _at, -6.0)
			if _t > WAIT:
				_drop_off(o, "Nadie salió: lo dejaron en la puerta.")
				_go_back()
		"back":
			if _inside:
				if _t > 1.6:
					_clear()
			elif _t > 1.2 and (_go(moto.global_position + moto.global_basis.x * _side() * 0.8, 1.7, dt) or _t > 40.0):
				var f := -moto.global_basis.z
				_path = PackedVector3Array([moto.global_position, moto.global_position + f * 12.0 - moto.global_basis.x * 2.6, moto.global_position + f * 80.0 - moto.global_basis.x * 2.6])
				if ShibuyaPlan.here(moto.global_position):      # las calles no son rectas: vuelve por donde vino
					_path = lane(world.streets.route(moto.global_position, _from), _from)
				_i = 0
				_u = 0.0
				_v = 0.0
				_t = 0.0
				state = "leave"
		"leave":
			_ride(dt)
			if _t > 13.0 or moto.global_position.distance_to(world.focus()) > 90.0 or _u > 0.98 and _i >= 1:
				_clear()


## Bolsa para la comida, caja para el resto.
func _prop() -> String:
	var o := current()
	return "bag" if not o.is_empty() and o.lines.all(func(e: Array) -> bool: return e[0] == "item" and Life.data.items[e[1]].cat in ["comida", "bebida", "ingrediente"]) else "box"


func _side() -> float: return 1.0 if moto.global_basis.x.dot(_at - moto.global_position) > 0.0 else -1.0


## Camina hacia `p`. Devuelve si llego.
func _go(p: Vector3, sp: float, dt: float) -> bool:
	var to := p - man.global_position
	to.y = 0.0
	if to.length() < 0.35:
		return true
	_yaw = lerp_angle(_yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * 8.0))
	man.rotation = Vector3(0, _yaw, 0)
	var q := man.global_position + to.normalized() * minf(sp * dt, to.length())
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.0, q + Vector3.DOWN * 2.0, 1))
	q.y = lerpf(q.y, h.position.y if not h.is_empty() else p.y, 0.3)
	man.global_position = q
	man.locomote(sp)
	man.prop(_prop() if state == "walk" else "")
	return false


func _away(it: Interior, p: Vector3) -> float:
	var c := it.global_transform * AABB(Vector3.ZERO, Vector3.ZERO).position
	for r: Dictionary in it.records:
		c = it.global_transform * Vector3(r.x, 0, r.z)
		break
	return atan2(p.x - c.x, p.z - c.z)


func _arrive() -> void:
	state = "wait"
	_t = 0.0
	man.rotation = Vector3(0, _yaw, 0)
	man.play("offer")
	man.prop(_prop())
	AudioManager.at(world, "bell", man.global_position, 2.0)
	AudioManager.ui("bell", -8.0)
	Life.message("Delivery", "¡Hola! Estoy en la puerta con tu pedido.")
	Life.notify("Tocan timbre", "Llegó tu pedido: salí a recibirlo." if not _inside else "Llegó tu pedido: está en la entrada.", "good")
	changed.emit()


func prompts(o: Array, p: Vector3) -> void:
	if state == "wait" and man.global_position.distance_to(p) < 2.6:
		o.append({"text": "Recibir el pedido", "act": "courier", "data": {}, "pos": man.global_position, "d": 0.0, "pri": 0})
		o.append({"text": "Recibir y dejar ¥750 de propina", "act": "courier", "data": {"tip": 5.0}, "pos": man.global_position, "d": 0.1, "pri": 0})


func receive(q: Dictionary) -> void:
	if state != "wait":
		return
	var o := current()
	var w := world.walker
	var d := man.global_position - w.global_position
	w.facing = atan2(-d.x, -d.z)
	w.human.rotation.y = w.facing
	state = "hand"
	var pack := _prop()
	world.actions.perform("offer", 1.4, 1.0, func() -> void:
		man.prop("")
		_give(o)
		var tip: float = q.get("tip", 0.0)
		if tip > 0.0 and Life.bank.can(tip):
			Life.bank.pay(tip, "Propina del delivery")
			man.play("bow")
			Doing.puff(man, "heart")
		else:
			man.play("wave")
		_go_back())
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if state == "hand":
			w.human.prop(_prop())
			man.prop(""))


func _go_back() -> void:
	state = "back"
	_t = 0.0
	changed.emit()


## Entrega: lo de comer y chico va a la mochila; lo que no entra, a casa; los muebles se acomodan solos.
func _give(o: Dictionary, bag := true) -> void:
	orders().erase(o)
	var home: String = o.home if o.home != "" and Life.estate.mine(o.home) else Life.s.home
	var kept := false
	var laid := false
	for e: Array in o.lines:
		if e[0] == "item":
			Life.gain("trade", 0.4 * int(e[2]))
			if Life.data.items[e[1]].cat in ["comida", "bebida", "ingrediente"]:
				Life.deed.emit("buy_food", {})
			Life.deed.emit("buy", {"id": e[1]})
		if e[0] == "furn":
			for i in int(e[2]):
				var f := Life.estate.add_piece(home, e[1]) if home != "" else {}
				if f.is_empty():
					Life.estate.depot().append({"id": e[1], "tint": "", "bought": true})
				else:
					laid = true
					Life.deed.emit("furnish", {"id": e[1], "home": home, "piece": f})
		elif bag and Life.bag.fits("player", e[1], int(e[2])) and Life.bag.add("player", e[1], int(e[2])):
			kept = true
		elif home == "" or not Life.bag.add("home", e[1], int(e[2])):
			Life.bank.earn(price("item", e[1]) * int(e[2]), "Reintegro: no entraba en ningún lado")
	if bag:
		Life.notify("¡Buen provecho!" if o.lines.any(func(e: Array) -> bool: return e[0] == "item" and float(Life.data.items[e[1]].get("hunger", 0)) > 8.0) else "Pedido recibido", "Está en tu mochila." if kept else "Ya quedó acomodado en tu casa." if laid else "Quedó en tu casa.", "good")
	Life.save_game()
	changed.emit()


func _drop_off(o: Dictionary, why: String) -> void:
	_give(o, false)
	Life.message("Delivery", "Entregamos tu pedido. " + why)


func _clear() -> void:
	state = ""
	for n: Node in [man, moto]:
		if is_instance_valid(n):
			n.queue_free()
	man = null
	moto = null
	changed.emit()


## Lugar para el mapa (INF si no hay nadie en camino).
func where() -> Vector3:
	return man.global_position if state in ["ride", "walk", "wait"] and is_instance_valid(man) and not _inside else Vector3.INF


func obstacles(o: Array) -> void:
	if is_instance_valid(moto):
		o.append([moto.global_position, 0.5, 1.1])


# ---------------------------------------------------------------- el otro telefono

func stream() -> Array:
	if state == "" or not is_instance_valid(man) or _inside:
		return []
	var o := [["dm", moto.global_position, _yaw if state in ["ride", "leave"] else moto.rotation.y, 0.0, ""]]
	if not state in ["ride", "leave"]:
		o.append(["dh", man.global_position, man.rotation.y, 1.5 if state in ["walk", "back"] and _t > 1.2 else 0.0, state])
	return o


func _ghosts(dt: float) -> void:
	var m := world.net.share.stream("dm")
	if m.is_empty():
		if not _ghost.is_empty():
			_ghost.man.queue_free()
			_ghost.moto.queue_free()
			_ghost = {}
		return
	if _ghost.is_empty():
		var l := Look.random_look(_rng)
		l["top"] = "c03018"
		_ghost = {"man": Human.create(l, true), "moto": bike()}
		add_child(_ghost.man)
		add_child(_ghost.moto)
		_ghost.man.wear_helmet(Color("d4371a").srgb_to_linear())
		_ghost.moto.global_position = m.p
	var f := 1.0 - exp(-dt * 8.0)
	var g: Node3D = _ghost.moto
	g.global_position = g.global_position.lerp(m.p, f)
	g.rotation.y = lerp_angle(g.rotation.y, m.yaw, f)
	var h: Human = _ghost.man
	var s := world.net.share.stream("dh")
	if s.is_empty():
		h.global_transform = g.global_transform * Transform3D(Basis.IDENTITY, SEAT)
		h.play("ride")
		h.prop("")
	else:
		h.global_position = h.global_position.lerp(s.p, f)
		h.rotation = Vector3(0, lerp_angle(h.rotation.y, s.yaw, f), 0)
		if s.v > 0.1: h.locomote(s.v)
		else: h.play("offer" if s.st == "wait" else "idle")
		h.prop("bag" if s.st in ["walk", "wait"] else "")

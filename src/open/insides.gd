class_name Insides
extends Node3D
## Interiores vivos: arma y desarma locales cercanos, casas y departamentos, con su gente, horarios, luces y llaves.

const SHOP_IN := 27.0
const SHOP_OUT := 40.0
const HOUSE_IN := 40.0
const HOUSE_FAR := 300.0

signal built(it: Interior)

var world: Node3D
var live: Dictionary = {}            ## id -> Interior (locales y departamentos)
var houses: Dictionary = {}          ## id -> Interior (casas: la cascara existe siempre)
var vivas: Dictionary = {}           ## casas amuebladas ahora: son las unicas con puertas y luces que mover
var _a_la_vista: Dictionary = {}     ## casas a menos de HOUSE_FAR en la ultima vuelta
var people: Dictionary = {}          ## id -> [Human]
var visiting := ""                   ## propiedad en visita guiada
var at := ""                         ## interior donde esta el jugador ("" = calle)
var _t := 0.0
var _busy := false
var _npc_nodes: Dictionary = {}      ## personaje -> Human
var _plans := {}      ## planos ya calculados, a la espera de levantarse
var _rising := {}     ## local que se esta levantando de a pasos: {v, it}
var turnos: Turnos
var _stock := {}      ## locales que se estan preparando: id -> [muebles que faltan, tarea]


func setup(w: Node3D) -> void:
	world = w
	turnos = Turnos.new()
	add_child(turnos)
	turnos.setup(w)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Models.furn_ids()      # el indice queda leido antes de que lo pidan otros hilos
	for id: String in Life.s.props:      # muebles de una version anterior: se ordenan antes de compartirlos
		if Life.s.props[id].get("started", false):
			Life.estate.records(id)
	var t := Time.get_ticks_msec()
	for id: String in CityPlan.properties:
		if CityPlan.properties[id].kind == "house":
			_house(id)
			if Time.get_ticks_msec() - t > 24:      # de a tandas: la pantalla de carga sigue moviendose
				await get_tree().process_frame
				t = Time.get_ticks_msec()
	_clear_lots()


## Autos que quedaron guardados donde ahora hay una pared: se corren a la entrada de esa casa.
func _exit_tree() -> void:
	for id: String in _stock:
		if _stock[id][1] >= 0:
			Warm.esperar(_stock[id][1])


func free_drive() -> void: _clear_lots()


func _clear_lots() -> void:
	for c: Dictionary in Life.s.cars:
		if c.garage != "" or c.pos.size() != 3:
			continue
		var p := Vector3(c.pos[0], c.pos[1], c.pos[2])
		for id: String in houses:
			var pr: Dictionary = CityPlan.properties[id]
			if pr.origin.distance_squared_to(p) > 1600.0:
				continue
			var g: HomeGrid = houses[id].get_meta("plan").grid
			var l := xf_of(pr).affine_inverse() * p
			if Rect2(g.x0, g.z0, g.nx, g.nz).grow(1.2).has_point(Vector2(l.x, l.z)) and not (l.x > 4.0 and l.x < 9.0 and l.z < 5.5):
				p = xf_of(pr) * Vector3(6.5, 0.5, -3.4)
				c.pos = [p.x, p.y, p.z]
				if c.has("yaw"):
					c.yaw = float(pr.yaw)


## Casa en el mundo. Un terreno sin construir no tiene interior.
func _house(id: String) -> void:
	if houses.has(id):
		houses[id].queue_free()
		houses.erase(id)
	var plan := Life.estate.plan(id)
	if plan.is_empty():
		return
	var it := Interior.new()
	it.name = id
	it.visible = false
	it.set_meta("plan", plan)
	houses[id] = it


## Muros y fisica: recien cuando se esta cerca.
func _raise(id: String, now := false) -> void:
	var it: Interior = houses[id]
	if it.plan.is_empty():
		add_child(it)
		it.setup(id, it.get_meta("plan"), xf_of(CityPlan.properties[id]), Life.estate.rec(id).get("colors", {}), not now)
	elif now:
		it._solidify()
	it.raise_shell(now)


static func xf_of(p: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, p.yaw), p.origin + Vector3(0, 0.17 if p.kind == "house" and p.building < 0 and p.has("lot") else 0.0, 0))


func get_live(id: String) -> Interior: return live.get(id, houses.get(id))
func current() -> Interior: return get_live(at) if at != "" else null
func is_flat() -> bool: return CityPlan.properties.has(at) and CityPlan.properties[at].kind == "flat"


func update(p: Vector3, dt: float) -> void:
	for k: String in live:
		live[k].animate(p, dt)
	for k: String in vivas:
		if houses.has(k) and houses[k].is_live():
			houses[k].animate(p, dt)
	if not _rising.is_empty() and (not _rising.it.busy() or p.distance_to(_rising.v.out) < 3.5):
		_rising.it.settle()
		var e := _rising
		_rising = {}
		_finish(e.v, e.it)
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.2
	_locate(p)
	_tower()
	if is_flat() or _busy:
		return
	# A velocidad de auto no se arman interiores que nadie va a ver: era el tiron al pasar frente a los locales
	var car: Vehicle = world.fleet.driving if world.get("fleet") else null
	var fast: bool = car != null and car.linear_velocity.length() > 9.0
	for k: String in live.keys():
		var v: Dictionary = CityPlan.venues.get(k, {})
		if v and k != at and p.distance_to(v.out) > SHOP_OUT + maxf(v.w, v.d) * 0.4:
			_drop(k)
	for v: Dictionary in CityPlan.locales_cerca(p, 80.0):
		var d := p.distance_to(v.out)
		var has := live.has(v.id)
		var big: float = maxf(v.w, v.d) * 0.4
		if not has and not fast and d < SHOP_IN + big and (v.type == "lobby" or CityPlan.open_now(v, Life.hour())):      # cerrado: solo la persiana
			if _rising.is_empty() and _stocked(v, d < 5.0):
				_shop(v, d > 5.0)
			return          # uno por vuelta: reparte el costo
	var lejos := _a_la_vista
	_a_la_vista = {}
	for pr: Dictionary in CityPlan.viviendas_cerca(p, HOUSE_FAR):
		if houses.has(pr.id):
			_a_la_vista[pr.id] = true
	for id: String in lejos:
		if not _a_la_vista.has(id) and houses.has(id):
			houses[id].visible = false
	for id: String in vivas.duplicate():
		if not houses.has(id) or not houses[id].is_live():
			vivas.erase(id)
		elif p.distance_to(CityPlan.properties[id].origin) > HOUSE_IN + 14.0:
			houses[id].clear_furniture()
			vivas.erase(id)
	for id: String in _a_la_vista:
		var h: Interior = houses[id]
		var d := p.distance_to(CityPlan.properties[id].origin)
		h.visible = d < HOUSE_FAR
		if h.plan.is_empty():
			if d < HOUSE_FAR:
				_raise(id)
				return
			continue
		if not h.is_live() and not fast and d < HOUSE_IN:
			furnish_home(id)
			return
	_locks()


func _locks() -> void:
	for id: String in live:
		if CityPlan.venues.has(id):
			live[id].set_locked((CityPlan.venues[id].type != "lobby" and not CityPlan.open_now(CityPlan.venues[id], Life.hour())) and at != id)
	for id: String in vivas:
		if houses.has(id) and houses[id].is_live():
			houses[id].set_locked(not (Life.estate.has_key(id) or visiting == id) and at != id)


func _locate(p: Vector3) -> void:
	var now := ""
	for k: String in live:
		if live[k].contains(p):
			now = k
	if now == "":
		for pr: Dictionary in CityPlan.viviendas_cerca(p, 40.0):
			var k: String = pr.id
			if houses.has(k) and not houses[k].plan.is_empty() and houses[k].contains(p):
				now = k
	if now != at:
		var was := at
		at = now
		world.on_place(was, now)


## El plano de un local y su mercaderia se calculan en otro hilo, y las mallas suben a la placa de a poco, antes de armarlo.
func _stocked(v: Dictionary, now: bool) -> bool:
	if not _stock.has(v.id):
		var out := {}
		_stock[v.id] = [[], WorkerThreadPool.add_task(func() -> void:
			var pl := InteriorPlans.shop(v)
			var ids := {}
			for f: Array in pl.base:
				ids[f[0]] = true
			for q: String in ids:
				Models.furn_data(q)
			out["plan"] = pl
			out["ids"] = ids.keys()), out]
	var e: Array = _stock[v.id]
	if e[1] >= 0:
		if not now and not WorkerThreadPool.is_task_completed(e[1]):
			return false
		Warm.esperar(e[1])
		e[1] = -1
		e[0] = e[2].ids.filter(func(q: String) -> bool: return not Models.furn_ready(q)) if not v.has("zone") else []      # en Tokio van todos en una malla
	for i in (e[0].size() if now else mini(4, e[0].size())):
		Models.furn(e[0].pop_back())
	if e[0].is_empty():
		_plans[v.id] = e[2].plan
		_stock.erase(v.id)
		return true
	return false


## `slow`: se levanta de a pasos detras de la fachada y recien al terminar la reemplaza (ver update).
func _shop(v: Dictionary, slow := false) -> void:
	var it := Interior.new()
	it.name = v.id
	add_child(it)
	var pl: Dictionary = _plans[v.id] if _plans.has(v.id) else InteriorPlans.shop(v)
	_plans.erase(v.id)
	it.setup(v.id, pl, Transform3D(Basis(Vector3.UP, v.yaw), v.front + Vector3(0, 0.15, 0)), {}, slow)
	if slow:
		_rising = {"v": v, "it": it}
	else:
		_finish(v, it)


func _finish(v: Dictionary, it: Interior) -> void:
	it.furnish(Interior.to_records(it.plan.base))
	live[v.id] = it
	world.front_of(v.id).set_front(v.id, false)
	var open := CityPlan.open_now(v, Life.hour())
	it.set_lights(open or v.type == "lobby")
	people[v.id] = []
	built.emit(it)
	if open:
		_populate(v, it)


func _populate(v: Dictionary, it: Interior, llegan := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([v.id, Life.day()])
	var named := _named_at(v.id)
	var i := 0
	var list: Array = it.plan.staff + it.plan.guests
	for e: Array in list:
		if not is_instance_valid(it):
			return
		var staff_: bool = i < it.plan.staff.size()
		i += 1
		if not staff_ and rng.randf() < 0.25:
			continue
		var h: Human
		var npc := ""
		if staff_ and not named.is_empty():
			npc = named.pop_front()
			h = Human.create(npc_look(npc, e[3] if v.type in ["vet", "gym", "workshop"] else ""), true)
			_npc_nodes[npc] = h
			h.set_meta("npc", npc)
		else:
			h = Human.create(Look.random_look(rng, e[3] if staff_ else ""), true)
		it.add_child(h)
		h.position = Vector3(e[0], float(e[4]) if not staff_ and e.size() > 4 else (float(e[5]) if staff_ and e.size() > 5 else 0.0), e[1])
		h.rotation_degrees.y = float(e[2]) + 180.0
		if not staff_ and e[3] == "run_slow":      # el que corre va sobre la cinta, mirando la pantalla
			var cerca := 5.0
			for f: Dictionary in it.records:
				var x := Interior.xf_of(f)
				if f.id == "treadmill" and x.origin.distance_to(Vector3(e[0], 0, e[1])) < cerca:
					cerca = x.origin.distance_to(Vector3(e[0], 0, e[1]))
					h.position = x * Vector3(0, 0.19, 0.12)
					h.rotation.y = x.basis.get_euler().y
		h.play(e[4] if staff_ else e[3])
		h.anim.seek(rng.randf() * 3.0)
		h.set_meta("staff", staff_)
		people[v.id].append(h)
		if llegan and h.position.y < 0.6:
			turnos.enter(v, it, h, i * 1.3 if staff_ else 6.0 + i * 3.0)
		if npc == "" and not staff_:
			h.set_meta("chat", true)
		if npc != "" or not staff_:
			it.things.append({"local": h.position + Vector3.UP, "pos": h.global_position + Vector3.UP, "text": "Hablar con " + (Life.data.npcs[npc].name if npc != "" else "la persona"), "act": "talk", "data": {"npc": npc, "node": h}, "r": 1.7, "f": true})
		await get_tree().process_frame


func _named_at(venue: String) -> Array:
	var o := []
	for id: String in Life.data.npcs:
		var pl := Life.social.place(id)
		if pl.get("venue", "") == venue and not pl.out:
			o.append(id)
	return o


static func npc_look(id: String, outfit := "") -> Dictionary:
	var n: Dictionary = Life.data.npcs[id]
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	var l := Look.random_look(r, outfit if outfit != "" and outfit.contains("Female") == (n.sex == "f") else "")
	if l.sex != n.sex:
		l.sex = n.sex
		l.outfit = Look.faces(n.sex)[r.randi() % 7]
	l.face = int(n.face)
	l.skin = int(n.skin)
	return l


func npc_node(id: String) -> Human:
	var h: Variant = _npc_nodes.get(id)
	return h if is_instance_valid(h) else null


func _drop(id: String) -> void:
	live[id].queue_free()
	live.erase(id)
	people.erase(id)
	if CityPlan.venues.has(id):
		world.front_of(id).set_front(id, true)


## Al abrir o cerrar un local cambia la gente y la luz.
func on_hour() -> void:
	for id: String in live.keys():
		if CityPlan.venues.has(id):
			var v: Dictionary = CityPlan.venues[id]
			var open := CityPlan.open_now(v, Life.hour())
			if v.type == "lobby":
				if people[id].is_empty():
					_populate(v, live[id])
			elif open:
				live[id].set_lights(true)
				if people[id].is_empty():
					_populate(v, live[id], turnos.watching(v))
			elif at != id and not turnos.leaving(id):
				var gente: Array = people[id].filter(func(h: Variant) -> bool: return is_instance_valid(h))
				people[id] = []
				live[id].things = live[id].things.filter(func(t: Dictionary) -> bool: return t.act != "talk")
				if turnos.watching(v) and gente.size():
					if live[id].busy():
						live[id].settle()
					turnos.close(v, live[id], gente)
				else:
					shut(id)
			elif at == id and not live[id].has_meta("avisa"):
				live[id].set_meta("avisa", true)
				Life.notify(v.name, "Ya es hora de cerrar: cuando salgas bajan la persiana.")
	refresh_smart()


## Se fue el ultimo: persiana abajo y el interior sale de la memoria. El vecino que justo lo mira ve la persiana.
func shut(id: String) -> void:
	if live.has(id) and at != id and not CityPlan.open_now(CityPlan.venues[id], Life.hour()):
		AudioManager.at(world, "door", CityPlan.venues[id].out, -4.0, 0.6)
		_drop(id)


# ---------------------------------------------------------------- viviendas

func home_records(id: String) -> Array: return Life.estate.records(id)


func furnish_home(id: String, now := false) -> void:
	if houses.has(id):
		_raise(id, true)
	var it := get_live(id)
	if it == null:
		return
	it.furnish(home_records(id))
	if houses.has(id):
		vivas[id] = true
	if now:
		it.settle()
	_apply_smart(id)
	built.emit(it)


func _apply_smart(id: String) -> void:
	var it := get_live(id)
	if it == null or not it.is_live():
		return
	var sm: Dictionary = Life.estate.rec(id).get("smart", {})
	var h := Life.hour()
	var dark: bool = h > 18.5 or h < 7.5 or world.sky.dark()
	var on: bool = it.get_meta("lamp", dark if id == at else (dark and h > 18.0 and h < 23.5))
	it.set_lights(on, String(sm.get("color", "")), float(sm.get("light", 1.0)))


func refresh_smart() -> void:
	for id: String in houses:
		_apply_smart(id)
	if is_flat():
		_apply_smart(at)


func toggle_lamp() -> bool:
	var it := current()
	if it == null:
		return false
	it.set_meta("lamp", not it.lit)
	_apply_smart(at)
	return it.lit


func set_colors(id: String, colors: Dictionary) -> void:
	Life.estate.rec(id).colors = colors
	rebuild(id)


## Vuelve a levantar la vivienda (colores, estilo o diseño nuevos).
func rebuild(id: String) -> void:
	if CityPlan.properties[id].kind == "house":
		var near: bool = not houses.has(id) or houses[id].visible
		_house(id)
		if houses.has(id) and near:
			houses[id].visible = true
			_a_la_vista[id] = true
			furnish_home(id, true)
	elif live.has(id):
		live[id].queue_free()
		_build_flat(id)


func _build_flat(id: String) -> Interior:
	var it := Interior.new()
	it.name = id
	add_child(it)
	it.setup(id, Life.estate.plan(id), xf_of(CityPlan.properties[id]), Life.estate.rec(id).get("colors", {}))
	live[id] = it
	furnish_home(id, true)
	return it


## Entra a un departamento (ascensor o carga de partida).
func enter_flat(id: String) -> Vector3:
	for k: String in live.keys():
		if k != id:
			_drop(k)
	var it: Interior = live[id] if live.has(id) else _build_flat(id)
	at = id
	_tower()
	it.set_locked(false)
	return it.world(0, 0.05, float(it.plan.d) + 1.3)


func leave_flat() -> Dictionary:
	var id := at
	var p: Dictionary = CityPlan.properties[id]
	_drop(id)
	at = ""
	_tower()
	var v: Dictionary = CityPlan.venues[p.lobby]
	_shop(v)
	return v


## Mientras se esta en un departamento, su torre deja pasar (el volumen macizo lo taparia) y la fachada se abre a su altura.
## Se revisa en cada vuelta: saliendo por donde sea (ascensor, balcon, traslado, desmayo) la torre vuelve a ser maciza.
var _open := ""
func _tower() -> void:
	var want := at if is_flat() else ""
	if want == _open:
		return
	if _open != "":
		_solid(CityPlan.properties[_open].building, true)
		world.town().open_facade(-1)
		if live.has(_open) and at != _open:
			_drop(_open)
	_open = want
	if _open != "":
		var p: Dictionary = CityPlan.properties[_open]
		_solid(p.building, false)
		var it := get_live(_open)
		if it and it.grid:
			var g := it.grid
			world.town().open_facade(p.building, it.global_transform, Vector3(g.x0 + 0.02, 0.0, -1.0), Vector3(g.x0 + g.nx - 0.02, g.step * g.levels() - 0.05, float(it.plan.d) + 2.6))


func _solid(b: int, on: bool) -> void:
	world.town().tower_solid(b, on)


## Desarma los locales abiertos (al cambiar de ciudad).
func empty() -> void:
	at = ""
	if not _rising.is_empty():
		_rising.it.queue_free()
		_rising = {}
	_tower()
	for id: String in live.keys():
		_drop(id)


## Pileta en el lugar: altura de la superficie o -1000.
func water_at(p: Vector3) -> float:
	for pr: Dictionary in CityPlan.viviendas_cerca(p, 42.0):
		var h: Interior = houses.get(pr.id)
		if is_instance_valid(h) and not h.pool.is_empty() and p.distance_squared_to(h.global_position) < 1600.0:
			var d := h.in_pool(p)
			if d > -3.0 and d != -1.0:
				return p.y + d
	return -1000.0

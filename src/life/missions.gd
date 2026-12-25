class_name LifeMissions
extends RefCounted
## Misiones definidas por datos: cada una espera un hecho (`deed`) una cantidad de veces.
## Las principales van en orden; las secundarias estan todas activas. Un hecho anterior nunca queda perdido.

signal completed(m: Dictionary)


func all() -> Array: return Life.data.missions
func done(id: String) -> bool: return id in Life.s.missions.done
func count(m: Dictionary) -> int: return mini(int(Life.s.missions.count.get(m.on, 0)), int(m.count))


func current() -> Dictionary:
	for m: Dictionary in all():
		if "main" in m.tags and not done(m.id):
			return m
	return {}


func side() -> Array:
	return all().filter(func(m: Dictionary) -> bool: return "side" in m.tags and not done(m.id))


func on_deed(what: String, _info: Dictionary) -> void:
	if not Life.active or what == "skill":
		return
	Life.s.missions.count[what] = int(Life.s.missions.count.get(what, 0)) + 1
	_check.call_deferred()


func _check() -> void:
	if not Life.active:
		return
	while true:
		var m := current()
		if m.is_empty() or count(m) < int(m.count):
			break
		_finish(m)
	for m: Dictionary in side():
		if count(m) >= int(m.count):
			_finish(m)


func _finish(m: Dictionary) -> void:
	Life.s.missions.done.append(m.id)
	Life.bank.earn(m.reward, "Misión: " + m.name)
	Life.add_rep(1.5)
	Life.notify("Misión cumplida", "%s · %s" % [m.name, Life.money(m.reward)], "good")
	completed.emit(m)
	Life.touch()


## La que se sigue en pantalla: la que eligio el jugador, o la principal.
func tracked() -> Dictionary:
	var id: String = Life.s.missions.get("track", "")
	if id != "" and not done(id):
		for m: Dictionary in all():
			if m.id == id:
				return m
	return current()


## Destino en el mapa de la mision que se sigue.
func hint(from: Vector3) -> Dictionary: return where(tracked(), from)


## Lugar donde se hace una mision: {name, out}; vacio si se hace en cualquier lado.
func where(m: Dictionary, from: Vector3) -> Dictionary:
	if m.is_empty():
		return {}
	match String(m.on):
		"leave_home": return _door(Life.s.home)
		"buy_food": return _near(from, ["convenience", "supermarket"])
		"consume": return {} if _eats() else _near(from, ["convenience", "supermarket", "fastfood"])
		"get_job": return _near(from, ["jobcenter"])
		"shift":
			if not Life.s.job.is_empty():
				return Life.events.job_place(Life.s.job.id, from)
			return _near(from, ["jobcenter"])
		"deliver": return Life.events.job_place("courier", from) if Life.data.jobs.has("courier") else _near(from, ["jobcenter"])
		"buy_car": return CityPlan.venues.used_cars_0
		"refuel": return _near(from, ["gas"])
		"race", "podium", "win": return _race(from)
		"buy_home", "luxury_home": return _near(from, ["realty"])
		"furnish": return _near(from, ["furniture", "zakka"])
		"cook", "sleep": return _door(Life.s.home)
		"adopt": return _near(from, ["petshop"])
		"buy_business": return CityPlan.venues.business_0
		"train": return _near(from, ["gym"])
		"savings": return _near(from, ["bank"])
		"restore": return CityPlan.venues.restoration_0
		"swim": return {"name": "Playa Coral", "out": Vector3(-300, 0.2, 420)}
		"fly": return {"name": "Helipuerto", "out": CraftWorld.RIGS.heli_a.pos}
		"sail": return {"name": "Marina", "out": Vector3(CraftWorld.RIGS.boat_a.pos.x, 0.2, 440.0)}
		"viewpoint": return {"name": "Mirador de las Sierras", "out": CityPlan.landmarks["Mirador de las Sierras"]}
		"transit": return _stop(from)
		"friend": return _npc(from)
	return {}


## Como se cumple y a donde lleva la marca.
func how(m: Dictionary, from: Vector3) -> String:
	var h := where(m, from)
	if not h.is_empty():
		return "Lugar: %s" % h.name
	match String(m.on):
		"consume": return "Abrí la mochila y usá lo que tengas."
		"photo": return "En cualquier lugar: Menú › Modo foto."
	return "En cualquier lugar."


func _eats() -> bool:
	for id: String in Life.data.items:
		if Life.data.items[id].cat in ["comida", "bebida", "snack"] and Life.bag.count("player", id) > 0:
			return true
	return false


func _door(id: String) -> Dictionary:
	if id == "" or not CityPlan.properties.has(id):
		return {}
	return {"name": CityPlan.properties[id].name, "out": Life.estate.door(id)}


func _near(from: Vector3, types: Array) -> Dictionary:
	var best := {}
	for t: String in types:
		var v := CityPlan.nearest_open(from, t, Life.hour())
		if not v.is_empty() and (best.is_empty() or from.distance_to(v.out) < from.distance_to(best.out)):
			best = v
	return best


func _race(from: Vector3) -> Dictionary:
	var o := Life.events.races(from)
	for k: String in RoadRace.LIST:
		o.append({"name": RoadRace.LIST[k][0], "out": RoadRace.start_of(k)})
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.out) < from.distance_squared_to(b.out))
	return o[0] if not o.is_empty() else {}


func _stop(from: Vector3) -> Dictionary:
	var best := {}
	for s: Dictionary in Transit.STOPS:
		if best.is_empty() or from.distance_to(s.pos) < from.distance_to(best.out):
			best = {"name": "Parada " + String(s.name), "out": s.pos}
	var z := ShibuyaPlan.zone(from)
	if z != "" and z != "pais":
		return {"name": "Estación", "out": ShibuyaPlan.arrival(z)}
	return best


func _npc(from: Vector3) -> Dictionary:
	var best := {}
	for id: String in Life.data.npcs:
		var pl := Life.social.place(id)
		if pl.is_empty():
			continue
		var v: Dictionary = CityPlan.venues[pl.venue]
		if best.is_empty() or from.distance_to(v.out) < from.distance_to(best.out):
			best = {"name": "%s, en %s" % [Life.data.npcs[id].name, v.name], "out": v.out}
	return best

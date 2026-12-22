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


## Destino sugerido en el mapa para la mision principal.
func hint(from: Vector3) -> Dictionary:
	var m := current()
	if m.is_empty():
		return {}
	match String(m.on):
		"buy_food": return CityPlan.nearest_venue(from, "convenience")
		"get_job": return CityPlan.venues.jobcenter_0
		"shift":
			if not Life.s.job.is_empty():
				return Life.events.job_place(Life.s.job.id, from)
		"buy_car": return CityPlan.venues.used_cars_0
		"refuel": return CityPlan.nearest_venue(from, "gas")
		"race", "podium":
			var r := Life.events.races(from)
			return r[0] if not r.is_empty() else {}
		"buy_home": return CityPlan.venues.realty_0
		"furnish": return CityPlan.nearest_venue(from, "furniture")
		"adopt": return CityPlan.nearest_venue(from, "petshop")
		"buy_business": return CityPlan.venues.business_0
	return {}

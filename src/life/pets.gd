class_name LifePets
extends RefCounted
## Mascotas: necesidades, confianza y personalidad.

const TRAITS := ["juguetona", "tranquila", "curiosa", "glotona", "mimosa", "independiente"]
const NAMES := {"hunger": "Hambre", "thirst": "Sed", "energy": "Energía", "happy": "Felicidad", "health": "Salud", "clean": "Higiene", "trust": "Confianza"}


func adopt(kind: String, name: String) -> bool:
	var k: Dictionary = Life.data.pets[kind]
	if Life.s.pets.size() >= 6:
		Life.notify("Ya tenés seis mascotas", "", "bad")
		return false
	if not Life.bank.pay(k.price, "Adopción: " + k.name):
		return false
	Life.s.pets.append({"uid": Life.uid(), "kind": kind, "name": name if name.strip_edges() != "" else "Luna", "born": Life.day() - randi_range(60, 900), "trait": TRAITS.pick_random(), "home": Life.s.home, "follow": not k.get("still", false),
		"hunger": 70.0, "thirst": 70.0, "energy": 90.0, "happy": 60.0, "health": 100.0, "clean": 85.0, "trust": 25.0})
	Life.deed.emit("adopt", {"kind": kind})
	Life.save_game()
	return true


func info(p: Dictionary) -> Dictionary: return Life.data.pets[p.kind]
func age_text(p: Dictionary) -> String:
	var d := Life.day() - int(p.born)
	return "%d años" % (d / 360) if d >= 720 else "1 año" if d >= 360 else "%d meses" % maxi(1, d / 30)


func add(p: Dictionary, k: String, v: float) -> void: p[k] = clampf(float(p[k]) + v, 0.0, 100.0)


func tick(minutes: float) -> void:
	var h := minutes / 60.0 * float(SaveSystem.setting("needs_speed"))
	for p: Dictionary in Life.s.pets:
		var auto: bool = p.home != "" and Life.estate._has(p.home, "pet_bowl") and not p.follow
		add(p, "hunger", (-1.0 if auto else -2.2 if p.trait != "glotona" else -3.0) * h)
		add(p, "thirst", (-1.0 if auto else -2.8) * h)
		add(p, "energy", 5.0 * h if Life.hour() < 7.0 or not p.follow else -2.0 * h)
		add(p, "clean", -0.9 * h)
		add(p, "happy", (-0.8 if p.trait == "independiente" else -1.5) * h)
		if float(p.hunger) < 5.0 or float(p.thirst) < 5.0:
			add(p, "health", -1.2 * h)
			add(p, "trust", -0.8 * h)
		elif float(p.health) > 40.0:
			add(p, "health", 0.6 * h)


func feed(p: Dictionary, item: String) -> bool:
	var it: Dictionary = Life.data.items[item]
	if not it.has("pet_food") or not Life.bag.remove("player", item):
		return false
	add(p, "hunger", it.pet_food)
	add(p, "happy", float(it.get("pet_happy", 4)))
	add(p, "trust", 5.0)
	return true


func water(p: Dictionary) -> void:
	add(p, "thirst", 100.0)
	add(p, "trust", 2.0)


func stroke(p: Dictionary) -> void:
	add(p, "happy", 14.0 if p.trait == "mimosa" else 8.0)
	add(p, "trust", 3.0)
	Life.needs.add("stress", -5.0)


func play(p: Dictionary) -> bool:
	if float(p.energy) < 12.0:
		Life.notify(p.name + " está cansad@", "Dejá que duerma un rato.")
		return false
	add(p, "happy", 28.0 if p.trait == "juguetona" else 18.0)
	add(p, "energy", -14.0)
	add(p, "trust", 6.0)
	Life.needs.add("stress", -9.0)
	return true


func bath(p: Dictionary) -> bool:
	if not Life.bag.remove("player", "pet_shampoo"):
		Life.notify("Falta champú para mascota", "Se compra en la tienda de mascotas.", "bad")
		return false
	p.clean = 100.0
	return true


func heal(p: Dictionary) -> bool:
	if not Life.bank.pay(45.0 + (100.0 - float(p.health)) * 1.2, "Veterinaria: " + p.name):
		return false
	p.health = 100.0
	return true


## Obedece segun confianza y animo.
func obeys(p: Dictionary) -> bool:
	return randf() < 0.35 + float(p.trust) / 130.0 + (0.1 if p.trait != "independiente" else -0.15)


func on_day() -> void:
	for p: Dictionary in Life.s.pets:
		if float(p.health) < 25.0:
			Life.message("Veterinaria San Roque", "%s necesita atención. Traé a tu mascota cuanto antes." % p.name)
		elif float(p.hunger) < 15.0:
			Life.notify(p.name + " tiene hambre", "Dale alimento balanceado.", "warn")

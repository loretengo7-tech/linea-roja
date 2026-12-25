class_name LifeSocial
extends RefCounted
## Relaciones con los personajes importantes. Los dialogos son locales (data/life/dialogue.json).

func rec(id: String) -> Dictionary:
	if not Life.s.social.has(id):
		Life.s.social[id] = {"f": 0.0, "t": 0.0, "met": false, "talk": -9999.0, "gift": -1}
	return Life.s.social[id]


func stage(id: String) -> String:
	var f := float(rec(id).f)
	return "Mejor amig@" if f >= 80 else "Amig@" if f >= 45 else "Conocid@" if f >= 15 else "Desconocid@"


func add(id: String, f: float, t: float) -> void:
	var r := rec(id)
	var was := float(r.f)
	r.f = clampf(was + f, 0.0, 100.0)
	r.t = clampf(float(r.t) + t, 0.0, 100.0)
	if was < 45.0 and float(r.f) >= 45.0:
		Life.notify("Nueva amistad", Life.data.npcs[id].name, "good")
		Life.deed.emit("friend", {"id": id})
		Life.add_rep(3.0)
	if was < 80.0 and float(r.f) >= 80.0:
		perk(id)


## Cada mejor amistad abre algo concreto.
func perk(id: String) -> void:
	match id:
		"tito": Life.gain("mechanics", 120.0); Life.message("Tito Ferreyra", "Te enseño lo que sé. Pasá por el taller cuando quieras.")
		"eva": Life.gain("business", 120.0); Life.message("Eva Montes", "Te voy a avisar antes que a nadie de las buenas propiedades.")
		"bruno": Life.gain("racing", 120.0); Life.message("Bruno Sala", "Hablé con el club: ya podés correr las fechas grandes.")
		"ciro": Life.gain("cooking", 120.0); Life.message("Ciro Bianchi", "La receta de la casa es tuya. No se la muestres a nadie.")
		"gael": Life.gain("fitness", 120.0); Life.message("Gael Ortiz", "Tenés pase libre al entrenamiento avanzado.")
		_: Life.bank.earn(250.0, "Regalo de " + Life.data.npcs[id].name, "cash")


func greeting(id: String) -> String:
	var r := rec(id)
	if not r.met:
		r.met = true
		return Life.data.npcs[id].intro
	return (Life.data.dialogue.greet_friend if float(r.f) >= 45.0 else Life.data.dialogue.greet).pick_random()


## Opciones disponibles ahora.
func topics(id: String) -> Array:
	var o := []
	for i in Life.data.dialogue.topics.size():
		var t: Dictionary = Life.data.dialogue.topics[i]
		if float(rec(id).f) >= float(t.get("need", 0)):
			o.append(i)
	return o


func talk(id: String, i: int) -> String:
	var t: Dictionary = Life.data.dialogue.topics[i]
	var r := rec(id)
	var fresh: bool = Life.s.minutes - float(r.talk) > 90.0
	r.talk = Life.s.minutes
	Life.advance(6.0)
	Life.needs.add("stress", -3.0)
	if randf() < float(t.get("risk", 0.0)):
		add(id, -2.0, 0.0)
		return Life.data.dialogue.bad.pick_random()
	var k := 1.0 if fresh else 0.25
	add(id, float(t.f) * k, float(t.t) * k)
	if i == 4:
		Life.advance(60.0)
		Life.needs.add("stress", -20.0)
		Life.needs.add("comfort", 20.0)
	return String(t.a.pick_random()).replace("{like}", Life.data.npcs[id].likes.pick_random())


func gift(id: String, item: String) -> String:
	var r := rec(id)
	if int(r.gift) == Life.day():
		return "¡Otro más hoy? Guardalo, en serio."
	if not Life.bag.remove("player", item):
		return ""
	r.gift = Life.day()
	add(id, float(Life.data.items[item].gift), 4.0)
	return "¿Para mí? ¡Muchas gracias!"


## Donde esta cada personaje segun la hora: trabajo, paseo o casa.
func place(id: String) -> Dictionary:
	var n: Dictionary = Life.data.npcs[id]
	var h := Life.hour()
	var v: String = n.venue
	if v == "racing":
		return {"venue": "gas_0", "out": true} if h >= 17.0 or h < 2.0 else {}
	var type: String = CityPlan.venues[v].type
	if CityPlan.open_now(CityPlan.venues[v], h) and (type != "arcade" or h >= 10.0) and h >= 7.0:
		return {"venue": v, "out": false}
	return {}

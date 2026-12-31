class_name LifeEvents
extends RefCounted
## Eventos dinamicos y carreras del mundo. Se generan por dia con semilla: funcionan sin conexion.

const KINDS := {
	"fair": ["Feria de Autos", "used_cars_0", 11, 20, "Usados con 15 % de descuento."], "festival": ["Festival de Neón", "plaza", 18, 26, "Música y puestos: baja el estrés."], "market": ["Mercado Costero", "pier", 9, 16, "Comida más barata frente al mar."],
	"sale": ["Oferta en Autos Aurora", "dealer_new_0", 9, 20, "10 % menos en 0 km."], "urgent": ["Trabajo urgente", "depot_0", 8, 21, "Los turnos de reparto pagan el doble."], "storm": ["Alerta de tormenta", "", 14, 21, "Conducí con cuidado."],
	"show": ["Exhibición de Clásicos", "restoration_0", 12, 20, "Tu auto clásico suma reputación."], "estate": ["Remate inmobiliario", "realty_0", 9, 18, "8 % menos en propiedades."], "pet": ["Jornada de adopción", "petshop_0", 9, 20, "Adopciones a mitad de precio."], "night": ["Noche de picadas", "gas_0", 21, 28, "Premios dobles en carreras de calle."]}
const RACE_AT := {"street": Vector3(-88, 0, -196), "core": Vector3(6, 0, -88), "trial": Vector3(-206, 0, -88), "drift": Vector3(494, 0, 296), "coast": Vector3(-300, 0, 396), "mount": Vector3(-394, 0, -494), "night": Vector3(306, 0, 6), "desert": Vector3(594, 0, 106), "gp": Vector3(-206, 0, -394),
	"shibuya": Vector3(2532.0, -0.07, -8293.0)}


func today(d := -1) -> Array:
	if d < 0: d = Life.day()
	var r := RandomNumberGenerator.new()
	r.seed = hash([Life.s.seed, d, "ev"])
	if d == 0:
		return ["fair"]
	var k := KINDS.keys()
	var a: String = k[r.randi() % k.size()]
	var b: String = k[r.randi() % k.size()]
	return [a] if a == b or r.randf() < 0.45 else [a, b]


func now(id: String) -> bool:
	if not id in today():
		return false
	var h := Life.hour()
	return h >= KINDS[id][2] and h < KINDS[id][3]


func storm() -> bool: return Life.active and now("storm")


func position(id: String) -> Vector3:
	var w: String = KINDS[id][1]
	if CityPlan.venues.has(w):
		return CityPlan.venues[w].out
	return CityPlan.landmarks["Muelle"] + Vector3(0, 0, -46) if w == "pier" else CityPlan.center(Vector2i(12, 7))


func discount(kind: String) -> float:
	return {"cars_new": 0.9 if now("sale") else 1.0, "used": 0.85 if now("fair") else 1.0, "property": 0.92 if now("estate") else 1.0, "pet": 0.5 if now("pet") else 1.0}.get(kind, 1.0)


func on_hour(h: int) -> void:
	_tifon()
	for id: String in today():
		if h == KINDS[id][2]:
			Life.message("Ciudad Neón", "%s · hasta las %02d h. %s" % [KINDS[id][0], int(KINDS[id][3]) % 24, KINDS[id][4]], {"go": id})
	if h == 19 and Life.day() % 2 == 1:
		var o := unlocked()
		var r: String = o[Life.day() % o.size()]
		Life.message("Club Akai Yoru", "Esta noche corre %s. Inscripción %s, primer premio %s." % [Life.data.races[r].name, Life.money(Life.data.races[r].fee), Life.money(prize(r)[0])], {"race": r})


## Avisos del tifon: el dia antes, tres horas antes, al empezar y cuando paso.
func _tifon() -> void:
	if Life._manda(): return
	var m: float = floorf(Life.s.minutes / 60.0) * 60.0
	var de := Life.proximo_tifon(1500.0, m - 1.0)
	var faltan := int(round((de - m) / 60.0)) if de >= 0.0 else -1
	if faltan == 24 or faltan == 12:
		Life.message("Servicio Meteorológico", "Aviso de tifón: llega el %s a las %s y dura unas once horas. Puede haber calles anegadas, cortes de luz y vuelos cancelados." % [Life.date_text(int(de / 1440.0)), Life.time_text(de)])
	elif faltan == 3:
		Life.notify("Tifón en 3 horas", "Guardá el auto y buscá dónde pasarlo. Los trenes van a andar con demora.", "warn")
	var u := Life._en_tifon(m)
	if u == 0.0: Life.notify("Llegó el tifón", "Lo peor empieza en unas cuatro horas. En un rato los negocios bajan la persiana; quedan abiertos los de 24 horas.", "bad")
	elif u == 5.0: Life.notify("Se acerca el ojo del tifón", "Va a aflojar un rato. Después vuelve con la misma fuerza.", "warn")
	elif u == Life.TIFON_DURA: Life.notify("Pasó el tifón", "El agua de las calles tarda unas horas en irse.", "good")


# -------------------------------------------------- carreras

func open(id: String) -> bool: return Life.free_mode() or Life.skill("racing") >= int(Life.data.races[id].rep)
func unlocked() -> Array: return Life.data.races.keys().filter(open)


func prize(id: String) -> Array:
	var k := 2.0 if now("night") and Life.data.races[id].type in ["street", "drift"] else 1.0
	return Life.data.races[id].prize.map(func(v: float) -> float: return v * k)


## Carreras abiertas ordenadas por cercania, con forma de lugar para el GPS.
func races(from: Vector3) -> Array:
	var o := []
	for id: String in unlocked():
		var p: Vector3 = RACE_AT[id]
		o.append({"id": "race_" + id, "race": id, "type": "race", "name": Life.data.races[id].name, "out": p})
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.out) < from.distance_squared_to(b.out))
	return o


## Paga la inscripcion y deja preparada la vuelta al mundo.
func enter_race(id: String, car_uid: String) -> bool:
	var r: Dictionary = Life.data.races[id]
	var c := Life.garage.car(car_uid)
	if c.is_empty():
		Life.notify("Necesitás un vehículo propio", "Comprá uno o pedí un auto prestado al club.", "bad")
		return false
	if float(c.fuel) < 3.0 or Life.garage.condition(c) < 0.2:
		Life.notify("El auto no está en condiciones", "Cargá combustible o pasá por el taller.", "bad")
		return false
	if not Life.bank.pay(r.fee, "Inscripción: " + r.name):
		return false
	Life.race_return = {"id": id, "car": car_uid}
	Life.save_game()
	return true


## Cierra la carrera: premio, desgaste y experiencia. `value`: tiempo o puntos segun el tipo.
func finish_race(position_: int, value: float, km: float, damage: float) -> Dictionary:
	if Life.race_return.is_empty():
		return {}
	var id: String = Life.race_return.id
	var r: Dictionary = Life.data.races[id]
	var c := Life.garage.car(Life.race_return.car)
	Life.race_return = {}
	var place := position_
	if r.type == "time_trial":
		place = 1 if value > 0.0 and value <= float(r.target) else 2 if value > 0.0 and value <= float(r.target) * 1.12 else 3 if value > 0.0 and value <= float(r.target) * 1.3 else 9
	elif r.type == "drift":
		place = 1 if value >= float(r.target) else 2 if value >= float(r.target) * 0.6 else 3 if value >= float(r.target) * 0.3 else 9
	if not c.is_empty():
		Life.garage.drive(c, km, 0.9, 0.05, 0.1)
		c.body = maxf(4.0, float(c.body) - damage * 4.0)
		c.fuel = maxf(1.5, float(c.fuel))
	var pr := 0.0
	if place <= 3 and position_ > 0:
		pr = prize(id)[place - 1]
		Life.bank.earn(pr, "Premio: " + r.name)
		Life.deed.emit("podium", {})
	if place == 1:
		Life.deed.emit("win", {})
		Life.stat("race_wins")
	Life.stat("races")
	if place <= 3 and position_ > 0:
		Cronica.anota("CARRERAS", "%s %s %s" % [Life.s.name, ["ganó", "quedó en el segundo puesto de", "quedó en el tercer puesto de"][place - 1], r.name], "carrera_" + id)
	Life.gain("racing", [0, 40, 28, 20][place] if place <= 3 else 9)
	Life.gain("driving", 14.0)
	Life.add_rep(4.0 if place == 1 else 1.5)
	Life.advance(45.0)
	Life.deed.emit("race", {})
	Life.save_game()
	return {"place": place, "prize": pr, "name": r.name}


func job_place(job: String, from: Vector3) -> Dictionary:
	var v: String = Life.work.info(job).venue
	if v == "parks":
		return {"id": "parks", "type": "park", "name": "Parque Central", "out": CityPlan.center(Vector2i(3, 4)) + Vector3(38, 0, 0)}
	if v == "racing":
		return races(from)[0]
	var o := CityPlan.nearest_venue(from, v)
	return o

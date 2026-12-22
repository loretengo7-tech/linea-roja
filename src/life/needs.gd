class_name LifeNeeds
extends RefCounted
## Necesidades 0-100. Las consecuencias son moderadas: bajan el ritmo, no castigan con perder la partida.

const NAMES := {"hunger": "Hambre", "thirst": "Sed", "energy": "Energía", "sleep": "Sueño", "health": "Salud", "hygiene": "Higiene", "stress": "Estrés", "stamina": "Resistencia", "comfort": "Comodidad"}
const RATE := {"hunger": -3.4, "thirst": -4.6, "energy": -2.6, "sleep": -4.0, "hygiene": -2.6, "stress": 0.7}   ## por hora de juego

var _warned: Dictionary = {}
var effort := 0.0          ## actividad fisica actual 0-1 (la fija el jugador)
var exposed := 0.0         ## lluvia o frio sobre el jugador


func on() -> bool: return Life.active and Life.s.needs_on
func v(k: String) -> float: return float(Life.s.needs[k])


func add(k: String, d: float) -> void:
	Life.s.needs[k] = clampf(float(Life.s.needs[k]) + d, 0.0, 100.0)
	if v(k) > 30.0:
		_warned.erase(k)


func tick(minutes: float, resting := "") -> void:
	if not on():
		return
	var h := minutes / 60.0 * float(SaveSystem.setting("needs_speed"))
	var sleeping := resting == "sleep"
	for k: String in RATE:
		var r: float = RATE[k]
		if sleeping:
			r = {"hunger": -1.6, "thirst": -2.0, "energy": 11.0, "sleep": 12.5, "hygiene": -1.0, "stress": -7.0}[k]
		else:
			if k in ["thirst", "energy", "hygiene"]:
				r *= 1.0 + effort * 1.6
			if k == "hygiene":
				r -= exposed * 1.5
			if k == "stress":
				r += exposed * 1.2 + (1.4 if v("sleep") < 25.0 else 0.0) - v("comfort") * 0.012
		add(k, r * h)
	var hurt := 0.0
	if v("hunger") <= 0.0: hurt += 2.2
	if v("thirst") <= 0.0: hurt += 3.4
	if v("sleep") <= 0.0: hurt += 1.6
	if hurt > 0.0:
		add("health", -hurt * h)
	elif v("hunger") > 35.0 and v("thirst") > 35.0:
		add("health", (4.5 if sleeping else 1.0) * h * (0.4 if v("hygiene") < 15.0 else 1.0))
	for k in ["hunger", "thirst", "energy", "sleep", "hygiene", "health"]:
		if v(k) < 20.0 and not _warned.has(k):
			_warned[k] = true
			Life.need_warning.emit(k)
			Life.notify(NAMES[k] + " baja", {"hunger": "Comé algo cuando puedas.", "thirst": "Tomá agua o jugo.", "energy": "Descansá o tomá un café.", "sleep": "Buscá una cama.", "hygiene": "Una ducha te vendría bien.", "health": "Usá un botiquín o andá al hospital."}[k], "warn")
	if v("health") <= 0.5:
		Life.fainted.emit("Te desmayaste por agotamiento.")


## Factor de rendimiento al moverse o trabajar.
func vigor() -> float:
	if not on():
		return 1.0
	return clampf(0.62 + minf(v("energy"), 40.0) / 40.0 * 0.22 + minf(v("hunger"), 30.0) / 30.0 * 0.08 + minf(v("thirst"), 30.0) / 30.0 * 0.08, 0.6, 1.0)


## Reflejos al volante: con sueno la direccion responde mas lento.
func focus() -> float:
	return 1.0 if not on() else clampf(0.72 + minf(v("sleep"), 35.0) / 35.0 * 0.28 - maxf(v("stress") - 70.0, 0.0) * 0.004, 0.65, 1.0)


func hurt(d: float, why := "") -> void:
	if not Life.active or Life.free_mode() and not on():
		return
	add("health", -d)
	add("stress", d * 0.4)
	if v("health") <= 0.5:
		Life.fainted.emit(why if why != "" else "Quedaste inconsciente.")


func apply(it: Dictionary, k := 1.0) -> void:
	for n in ["hunger", "thirst", "energy", "health", "stress"]:
		if it.has(n):
			add(n, float(it[n]) * (k if float(it[n]) > 0.0 else 1.0))


func sleep_for(hours: float, comfort: float) -> void:
	Life.advance(hours * 60.0, "sleep")
	Life.s.needs.comfort = clampf(comfort * 6.0, 0.0, 100.0)
	add("health", comfort * 0.5)
	add("energy", comfort * 0.6)
	Life.deed.emit("sleep", {})
	Life.save_game()


func shower() -> void:
	Life.advance(12.0)
	add("hygiene", 100.0)
	add("stress", -8.0)


func hospital() -> float:
	var cost := 0.0 if Life.free_mode() else minf(180.0, maxf(0.0, Life.bank.total() * 0.25))
	if cost > 0.0:
		Life.bank.pay(cost, "Atención en el Hospital General")
	Life.advance(180.0)
	for k in ["hunger", "thirst", "energy", "sleep"]:
		Life.s.needs[k] = maxf(v(k), 45.0)
	Life.s.needs.health = 80.0
	return cost

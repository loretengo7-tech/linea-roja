class_name LifeKids
extends RefCounted
## Hijos: la familia se agranda adoptando en el hogar Semillas. Crecen, van a la escuela y necesitan cuidado y carino.
## Si nadie los atiende un rato largo, la ninera se ocupa sola: nunca les pasa nada malo.

const MAX := 3
const NEEDS := {"hunger": "Comida", "energy": "Energía", "happy": "Alegría", "clean": "Higiene", "love": "Cariño"}
const FEE := 1200.0
const TOWN := 2.5                ## anos hasta que deja de ser bebe
const YEAR := 5.0                ## dias de juego por ano
const TRAITS := ["alegre", "curios@", "tranquil@", "traviesa como nadie", "fan de los autos", "amante de los animales"]
const CLOTHES := [["Male_Adult_09", "Remera"], ["Male_Adult_01", "Campera"], ["Male_Adult_08", "Polo y bermuda"], ["Male_Adult_06", "Buzo"], ["Male_Adult_17", "Camisa"]]


func all() -> Array:
	if not Life.active:
		return []
	if not Life.s.has("kids"):
		Life.s["kids"] = []
	return Life.s.kids


func rec(id: String) -> Dictionary:
	for k: Dictionary in all():
		if k.id == id:
			return k
	return {}


func age(k: Dictionary) -> float: return minf(float(k.base) + maxf(0.0, Life.s.minutes / 1440.0 - float(k.born)) / YEAR, 12.0)
func baby(k: Dictionary) -> bool: return age(k) < TOWN
func home(k: Dictionary) -> String: return k.home if Life.s.props.has(k.home) else Life.s.home
## Todavia estan preparando los papeles.
func coming(k: Dictionary) -> bool: return Life.s.minutes < float(k.get("ready", 0.0))


func age_text(k: Dictionary) -> String:
	var a := age(k)
	return "%d meses" % maxi(1, int(a * 12.0)) if a < 2.0 else "%d años" % int(a)


func at_school(k: Dictionary) -> bool:
	return age(k) >= 4.0 and Life.weekday() < 5 and Life.hour() >= 8.0 and Life.hour() < 13.0 and k.get("lead", "") == ""


## Aspecto para Human: mismo guardarropa para todos, cabeza propia.
func look(k: Dictionary) -> Dictionary:
	var l := Look.default_look("m")
	var t := clampf((age(k) - 3.0) / 9.0, 0.0, 1.0)
	l.merge({"kid": t, "height": lerpf(0.53, 0.80, t), "build": 0.4, "kid_sex": k.get("sex", "m"), "skin": int(k.skin), "hair": int(k.hair), "hair_style": int(k.hair_style), "eyes": int(k.eyes), "outfit": k.outfit, "top": k.top, "bottom": k.bottom}, true)
	return l


func prop_of(k: Dictionary) -> String: return "baby:%d:%d:%d" % [int(k.skin), int(k.hair), int(k.eyes)]


static func fresh() -> Dictionary:
	var pl: Dictionary = Life.s.look
	return {"name": "", "sex": ["f", "m"].pick_random(), "base": 0.3, "skin": clampi(int(pl.get("skin", 1)), 0, 6), "hair": randi() % 7, "hair_style": randi() % 6, "eyes": randi() % 6, "outfit": CLOTHES.pick_random()[0], "top": ["c8443a", "2f6fb0", "e0b030", "3f9a5a", "8a5ac0", "e07aa0"].pick_random(), "bottom": ""}


## Pide la adopcion. Los papeles tardan unas horas.
func adopt(f: Dictionary) -> Dictionary:
	if Look.minor():
		Life.notify("Todavía sos chico para eso", "Hace falta ser mayor de edad.", "warn")
		return {}
	if all().size() >= MAX:
		Life.notify("La casa ya está llena", "Pueden ser hasta %d hijos." % MAX, "warn")
		return {}
	if Life.s.home == "":
		Life.notify("Primero hace falta una casa", "", "warn")
		return {}
	if not Life.bank.pay(FEE, "Hogar Semillas: trámite de adopción"):
		return {}
	var k := f.duplicate(true)
	k.merge({"id": LifeDuo._uid(10), "born": Life.s.minutes / 1440.0 + 0.125, "ready": Life.s.minutes + 180.0, "home": Life.s.home, "lead": "", "trait": TRAITS.pick_random(), "parents": [Life.duo.me()], "t": LifeDuo.now(),
		"hunger": 80.0, "energy": 80.0, "happy": 70.0, "clean": 90.0, "love": 50.0, "study": 0.0, "nanny": -1}, true)
	if String(k.name).strip_edges() == "":
		k.name = ("Luna" if k.sex == "f" else "Teo")
	all().append(k)
	Life.message("Hogar Semillas", "Estamos terminando los papeles de %s. En unas tres horas llega a tu casa." % k.name)
	Life.save_game()
	return k


func add(k: Dictionary, n: String, v: float) -> void:
	k[n] = clampf(float(k.get(n, 50.0)) + v, 0.0, 100.0 if n != "study" else 1000.0)


## Aplica un cuidado. Devuelve lo que cambio, para contarselo al otro telefono.
func care(k: Dictionary, d: Dictionary) -> Dictionary:
	for n: String in d:
		add(k, n, d[n])
	Life.touch()
	Life.deed.emit("kid_care", {"id": k.id})
	return d


func tick(minutes: float) -> void:
	var h := minutes / 60.0 * float(SaveSystem.setting("needs_speed"))
	for k: Dictionary in all():
		if coming(k):
			continue
		if not k.get("here", false):
			k["here"] = true
			Life.deed.emit("kid_home", {"id": k.id})
			Life.message("Hogar Semillas", "¡%s ya está en casa! Felicitaciones por la familia." % k.name)
			k["cot"] = ""
		var want := "crib" if baby(k) else "bed_kid"
		if k.get("cot", "") != want:
			k["cot"] = want
			_bedding(k, want)
		var night := Life.hour() >= 21.0 or Life.hour() < 7.0
		add(k, "hunger", (-1.2 if night else -3.4) * h)
		add(k, "energy", (9.0 if night else -2.2) * h)
		add(k, "happy", (0.0 if night else 1.0 if at_school(k) else -2.2) * h)
		add(k, "clean", -1.6 * h)
		add(k, "love", -1.0 * h)
		if at_school(k):
			add(k, "study", 1.6 * h)
		var low := false
		for n: String in ["hunger", "clean", "energy"]:
			low = low or float(k[n]) < 12.0
		if low:
			for n: String in ["hunger", "clean", "energy"]:
				k[n] = maxf(float(k[n]), 55.0)
			if int(k.get("nanny", -1)) != Life.day():
				k["nanny"] = Life.day()
				Life.bank.pay(minf(35.0, Life.bank.total()), "Niñera de " + k.name)
				Life.message("Niñera", "Le di de comer, lo bañé y descansó. %s te extraña." % k.name if k.sex == "m" else "Le di de comer, la bañé y descansó. %s te extraña." % k.name)


## Cuna o cama propia: si en la casa no alcanza, llega una de regalo y se acomoda sola (o queda en el deposito).
func _bedding(k: Dictionary, want: String) -> void:
	var h := home(k)
	if not Life.estate.mine(h) or k.get("parents", [Life.duo.me()])[0] != Life.duo.me():
		return
	var need := 0
	for o: Dictionary in all():
		need += 1 if not coming(o) and home(o) == h and baby(o) == baby(k) else 0
	var have := 0
	for f: Dictionary in Life.estate.records(h):
		have += {"crib": 1, "bed_kid": 0, "bed_bunk": 0}.get(f.id, 0) if want == "crib" else {"bed_kid": 1, "bed_bunk": 2}.get(f.id, 0)
	if have >= need:
		return
	var nm: String = Life.data.furniture[want].name.to_lower()
	var e := Life.estate.add_piece(h, want)
	if e.is_empty():
		Life.estate.depot().append({"id": want, "tint": "", "bought": true})
		Life.message("Hogar Semillas", "Te mandamos una %s de regalo para %s. No entraba: quedó en tu depósito, ponela con Decorar." % [nm, k.name])
	else:
		Life.deed.emit("kid_room", {"id": want, "home": h, "piece": e})
		Life.message("Hogar Semillas", "Dejamos armada una %s de regalo para %s." % [nm, k.name])


func on_hour(h: int) -> void:
	for k: Dictionary in all():
		if coming(k) or age(k) < 4.0 or Life.weekday() >= 5:
			continue
		if h == 13 and k.get("lead", "") == "":
			k["homework"] = true
			Life.notify("%s volvió de la escuela" % k.name, "Tiene tarea para hacer.")


func on_day() -> void:
	for k: Dictionary in all():
		if coming(k):
			continue
		var a := int(age(k))
		if a > int(k.get("told", int(k.base))) and a >= 1:
			k["told"] = a
			Life.message("Familia", "%s cumple %d año%s. ¡Cómo crece!" % [k.name, a, "" if a == 1 else "s"])
			add(k, "happy", 20.0)


## Animo general, 0 a 100.
func mood(k: Dictionary) -> float:
	var t := 0.0
	for n: String in NEEDS:
		t += float(k[n])
	return t / NEEDS.size()


func mood_text(k: Dictionary) -> String:
	if at_school(k):
		return "en la escuela"
	for e: Array in [["hunger", "tiene hambre"], ["energy", "tiene sueño"], ["clean", "necesita un baño"], ["love", "quiere mimos"], ["happy", "está aburrid@"]]:
		if float(k[e[0]]) < 30.0:
			return e[1]
	return "está feliz" if mood(k) > 65.0 else "está bien"


# ---------------------------------------------------------------- dos telefonos

const TEXTS := ["id", "name", "sex", "outfit", "top", "bottom", "home", "lead", "trait"]
const NUMS := ["base", "skin", "hair", "hair_style", "eyes", "born", "ready", "t", "hunger", "energy", "happy", "clean", "love", "study"]


static func pack(k: Dictionary) -> Dictionary:
	var o := {}
	for n: String in TEXTS + NUMS:
		o[n] = k[n]
	o["parents"] = k.parents.duplicate()
	o["ago"] = Life.s.minutes / 1440.0 - float(k.born)            # cada telefono tiene su propio calendario
	o["left"] = float(k.ready) - Life.s.minutes
	return o


## Lo que, al cambiar, hay que volver a mandar.
static func stamp(k: Dictionary) -> Array: return [k.id, k.name, k.outfit, k.top, k.bottom, k.hair, k.hair_style, k.home, k.t]


static func clean(e: Variant) -> Dictionary:
	if not e is Dictionary:
		return {}
	var o := {}
	for n: String in TEXTS:
		if not e.get(n) is String:
			return {}
		o[n] = e[n].left(24)
	for n: String in NUMS + ["ago", "left"]:
		var v: Variant = e.get(n)
		if not (v is float or v is int) or not is_finite(v):
			return {}
		o[n] = float(v)
	if o.id == "" or not CLOTHES.any(func(c: Array) -> bool: return c[0] == o.outfit) or not o.sex in ["m", "f"]:
		return {}
	for n: String in ["top", "bottom"]:
		if o[n] != "" and not o[n].is_valid_html_color():
			o[n] = ""
	for n: String in ["skin", "hair", "hair_style", "eyes"]:
		o[n] = clampi(int(o[n]), 0, 11)
	for n: String in NEEDS:
		o[n] = clampf(o[n], 0.0, 100.0)
	o.study = clampf(o.study, 0.0, 1000.0)
	o.base = clampf(o.base, 0.0, 12.0)
	var p := []
	for x: Variant in (e.get("parents") if e.get("parents") is Array else []):
		if x is String and p.size() < 2:
			p.append(x.left(16))
	o["parents"] = p
	return o


## Hijos que tambien son de quien juega con vos: los nuevos se suman, y de los conocidos gana el ultimo cambio de nombre o ropa.
func merge(l: Array) -> void:
	for e: Variant in l:
		var n := clean(e)
		if n.is_empty() or not Life.duo.me() in n.parents:
			continue
		var k := rec(n.id)
		if k.is_empty():
			if all().size() >= MAX:
				continue
			n["nanny"] = -1
			n.born = Life.s.minutes / 1440.0 - clampf(n.ago, -1.0, 400.0)
			n.ready = Life.s.minutes + clampf(n.left, -1.0, 600.0)
			if not Life.s.props.has(n.home):
				n.home = Life.s.home
			n.erase("ago")
			n.erase("left")
			all().append(n)
			Life.notify("%s ya es parte de la familia" % n.name, "", "good")
		elif float(k.t) < n.t:
			for m: String in ["name", "outfit", "top", "bottom", "hair", "hair_style", "home", "t"]:
				if m != "home" or Life.s.props.has(n.home):
					k[m] = n[m]
	Life.touch()

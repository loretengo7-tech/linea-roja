class_name LifeDuo
extends RefCounted
## Vivir de a dos: vinculo, permisos que cada uno le da al otro, casas compartidas y cuenta conjunta.
## Todo queda en las dos partidas. Cada mueble lleva identificador y hora de cambio: al reencontrarse gana el cambio mas
## nuevo, asi que cada uno puede decorar por su lado y despues se juntan los dos trabajos.

const PERMS := {
	"enter": ["Entrar a tu casa", "Tiene llave de las casas que compartas"],
	"decor": ["Decorar", "Agregar, mover, pintar y vender muebles"],
	"fridge": ["Usar la heladera", "Sacar y guardar comida"],
	"cars": ["Manejar tus vehículos", "Pedirlos prestados cuando quiera"],
	"money": ["Usar la cuenta conjunta", "Retirar además de depositar"],
}
const MAX_PIECES := 400
const LEVELS := ["Se están conociendo", "Buena onda", "Mucha confianza", "Inseparables", "Para toda la vida"]

signal home_changed(id: String, units: Array)      ## muebles tocados desde el otro telefono


func d() -> Dictionary: return Life.s.get("duo", {}) if Life.active else {}
func on() -> bool: return not d().is_empty()
func couple() -> bool: return on() and d().kind == "pareja"
func title() -> String: return "Tu pareja" if couple() else "Compañero de casa"
func level() -> String: return LEVELS[clampi(int(float(d().bond) / 20.0), 0, 4)]


## Identidad de esta partida para reconocerse entre telefonos.
func me() -> String:
	if String(Life.s.get("net_id", "")) == "":
		Life.s["net_id"] = _uid(12)
	return Life.s.net_id


static func _uid(n: int) -> String:
	return Crypto.new().generate_random_bytes(n).hex_encode().left(n)


static func now() -> float: return floorf(Time.get_unix_time_from_system() * 1000.0)


static func adult(look: Dictionary) -> bool:
	var h := Look.hero(look)
	return int(look.get("age", Look.AGE)) >= 18 and (h == "" or Look.HEROES[h].adult)


func begin(id: String, name_: String, kind: String) -> void:
	if on() and d().id == id:
		d().kind = kind
		return
	if on():
		finish()
	var g := {}
	for k: String in PERMS:
		g[k] = false
	Life.s["duo"] = {"id": id, "name": name_, "kind": kind, "since": Life.day(), "bond": 10.0, "give": g, "got": g.duplicate(), "homes": [], "pot": {}, "dates": 0, "stash": {}, "cars": []}
	Life.save_game()


## Separarse: cada uno conserva lo suyo y la mitad de la cuenta conjunta.
func finish() -> void:
	if not on():
		return
	var half := floorf(pot() * 50.0) / 100.0
	if half > 0.0:
		Life.s.bank += half
		Life.bank.log_move(half, "Cierre de la cuenta conjunta", "bank")
	for id: String in Life.s.props.keys():
		if guest(id):
			drop_guest(id)
	Life.s.erase("duo")
	Life.save_game()


# ---------------------------------------------------------------- permisos

func give(k: String, v: bool) -> void:
	for p: String in (PERMS.keys() if k == "all" else [k]):
		d().give[p] = v
	Life.touch()


func gives(k: String) -> bool: return on() and d().give.get(k, false)
func can(k: String) -> bool: return on() and d().got.get(k, false)
func guest(id: String) -> bool: return Life.s.props.get(id, {}).get("guest", false)
## Permiso sobre una propiedad: en la propia, todo; en la ajena, lo que el otro habilito.
func allowed(id: String, k: String) -> bool: return can(k) if guest(id) else true
func shared(id: String) -> bool: return on() and (guest(id) or id in d().homes)


# ---------------------------------------------------------------- casas

func share(id: String, on_: bool) -> void:
	if not on() or guest(id) or not Life.estate.mine(id):
		return
	d().homes.erase(id)
	if on_:
		d().homes.append(id)
		stamp_all(id)
	Life.touch()


func drop_guest(id: String) -> void:
	if not guest(id) or Life.s.inside == id:
		if Life.s.inside == id:
			Life.s.inside = ""
	Life.s.props.erase(id)
	if d().stash.has(id):
		Life.s.props[id] = d().stash[id]
		d().stash.erase(id)
	if Life.s.home == id and not Life.s.props.has(id):
		Life.s.home = Life.s.props.keys()[0] if not Life.s.props.is_empty() else ""


static func stamp(f: Dictionary) -> void:
	if not f.has("u"):
		f["u"] = _uid(10)
	f["t"] = now()


func stamp_all(id: String) -> void:
	for f: Dictionary in Life.estate.rec(id).get("furniture", []):
		if not f.has("u"):
			stamp(f)


func removed(id: String, f: Dictionary) -> void:
	if f.has("u"):
		var r := Life.estate.rec(id)
		if not r.has("gone"):
			r["gone"] = {}
		r.gone[f.u] = now()


## Lo que viaja de una casa.
func pack(id: String) -> Dictionary:
	Life.estate.records(id)
	var r := Life.estate.rec(id)
	stamp_all(id)
	return {"id": id, "owner": d().id if guest(id) else me(), "furniture": r.furniture.duplicate(true), "gone": r.get("gone", {}).duplicate(), "colors": r.colors.duplicate(), "ct": r.get("ct", 0.0), "style": r.get("style", ""), "design": r.get("design", {}).duplicate(true),
		"fridge": Life.bag.box("fridge_" + id).duplicate(true), "ft": r.get("ft", 0.0)}


static func _piece(e: Variant) -> Dictionary:
	if not e is Dictionary or not e.get("id") is String or not Models.has_furn(e.id):
		return {}
	var o := {"id": e.id, "u": String(e.get("u", "")).left(16), "tint": String(e.get("tint", "")).left(9), "bought": e.get("bought", false) == true}
	for k in ["x", "y", "z", "rot", "t"]:
		var v: Variant = e.get(k, 0.0)
		if not (v is float or v is int) or not is_finite(v):
			return {}
		o[k] = float(v)
	return {} if o.u == "" or absf(o.x) > 80.0 or absf(o.z) > 80.0 or absf(o.y) > 20.0 or (o.tint != "" and not o.tint.is_valid_html_color()) else o


## Recibe una casa del otro y la une con la copia local. Devuelve los muebles que cambiaron.
func merge_home(p: Dictionary) -> Array:
	var id := String(p.get("id", ""))
	if not on() or not CityPlan.properties.has(id) or not p.get("furniture") is Array or not p.get("gone") is Dictionary or p.furniture.size() > MAX_PIECES:
		return []
	var theirs: bool = p.get("owner", "") == d().id
	if theirs:
		if not guest(id):
			if Life.s.props.has(id):
				d().stash[id] = Life.s.props[id]
			Life.estate._new(id, false)
			Life.s.props[id].merge({"guest": true, "started": true}, true)
	elif not id in d().homes or not Life.estate.mine(id) or not gives("decor"):
		return []
	var r := Life.estate.rec(id)
	r.started = true
	if not r.has("gone"):
		r["gone"] = {}
	var have := {}
	for f: Dictionary in r.furniture:
		have[f.get("u", "")] = f
	var out := []
	for e: Variant in p.furniture:
		var f := _piece(e)
		if f.is_empty() or float(r.gone.get(f.u, 0.0)) >= f.t:
			continue
		if not have.has(f.u):
			if r.furniture.size() < MAX_PIECES:
				r.furniture.append(f)
				out.append(f.u)
		elif float(have[f.u].get("t", 0.0)) < f.t:
			have[f.u].merge(f, true)
			out.append(f.u)
	for u: Variant in p.gone:
		var t: Variant = p.gone[u]
		if not u is String or not (t is float or t is int) or float(r.gone.get(u, 0.0)) >= t:
			continue
		r.gone[u.left(16)] = float(t)
		if have.has(u) and float(have[u].get("t", 0.0)) <= t:
			r.furniture.erase(have[u])
			out.append(u)
	if p.get("colors") is Dictionary and float(p.get("ct", 0.0)) > float(r.get("ct", 0.0)):
		var c := {}
		for k in ["wall", "floor"]:
			if p.colors.get(k) is String:
				c[k] = p.colors[k].left(14)
		r.colors = c
		if p.get("style") is String and (p.style == "" or HomeStyles.S.has(p.style)):
			r["style"] = p.style
		if p.get("design") is Dictionary and Life.estate.info(id).template == "own":
			var ds := HomeDesign.clean(p.design)
			if not ds.is_empty():
				r["design"] = ds
		r["ct"] = float(p.ct)
		out.append("#colors")
	if p.get("fridge") is Array and p.fridge.size() <= 80 and float(p.get("ft", 0.0)) > float(r.get("ft", 0.0)) and (theirs or gives("fridge")):
		var b := []
		for e: Variant in p.fridge:
			if e is Dictionary and e.get("id") is String and Life.data.items.has(e.id) and (e.get("n") is float or e.get("n") is int):
				b.append({"id": e.id, "n": clampi(int(e.n), 1, 99), "exp": float(e.get("exp", 0.0))})
		var box := Life.bag.box("fridge_" + id)
		box.assign(b)
		r["ft"] = float(p.ft)
	if not out.is_empty():
		Life.touch()
		home_changed.emit(id, out)
	return out


# ---------------------------------------------------------------- cuenta conjunta
# Cada uno solo suma en su propia fila [depositado, retirado]: unir dos copias es tomar el mayor, y nada se duplica.

func pot() -> float:
	var t := 0.0
	for v: Array in d().get("pot", {}).values():
		t += float(v[0]) - float(v[1])
	return t


func put_in(a: float) -> bool:
	if a <= 0.0 or not Life.bank.pay(a, "A la cuenta conjunta"):
		return false
	_row()[0] = float(_row()[0]) + a
	Life.save_game()
	return true


func take_out(a: float) -> bool:
	if a <= 0.0 or not can("money") or pot() < a:
		return false
	_row()[1] = float(_row()[1]) + a
	Life.bank.earn(a, "De la cuenta conjunta", "cash")
	Life.save_game()
	return true


func _row() -> Array:
	if not d().pot.has(me()):
		d().pot[me()] = [0.0, 0.0]
	return d().pot[me()]


func merge_pot(p: Dictionary) -> void:
	var v: Variant = p.get(d().id)
	if v is Array and v.size() == 2 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int):
		var o: Array = d().pot.get(d().id, [0.0, 0.0])
		d().pot[d().id] = [maxf(float(o[0]), float(v[0])), maxf(float(o[1]), float(v[1]))]


func bond(x: float) -> void:
	if on():
		var was := level()
		d().bond = clampf(float(d().bond) + x, 0.0, 100.0)
		if level() != was and x > 0.0:
			Life.notify("%s y vos: %s" % [d().name, level()], "", "good")
			Life.gain("style", 10.0)

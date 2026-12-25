class_name LifeEstate
extends RefCounted
## Propiedades: compra, alquiler, llaves, muebles, casa inteligente, facturas y mercado inmobiliario.

const KIND := {"room": "Habitación", "studio": "Monoambiente", "capsule": "Cápsula", "flat": "Departamento", "family": "Departamento familiar", "loft": "Loft", "modern": "Departamento moderno", "duplex": "Dúplex", "penthouse": "Penthouse", "tiny": "Casa container", "house": "Casa", "townhouse": "Casa de dos plantas", "patio_house": "Casa con patio", "modern_house": "Casa moderna", "villa": "Villa", "machiya": "Casa japonesa", "mansion": "Mansión", "beach_house": "Casa de playa", "cabin": "Cabaña", "own": "Terreno", "tatami": "Departamento tatami", "otaku": "Cuarto otaku", "galeria": "Galería", "cielo": "Residencia Cielo", "kyomachiya": "Machiya", "minka": "Minka", "angosta": "Casa angosta", "dojo": "Casa con dōjō"}
const BAYS := {"room": 0, "studio": 1, "capsule": 1, "flat": 1, "family": 2, "loft": 2, "modern": 2, "duplex": 3, "penthouse": 4, "tiny": 1, "house": 2, "townhouse": 2, "patio_house": 2, "modern_house": 3, "villa": 4, "machiya": 2, "mansion": 8, "beach_house": 2, "cabin": 2, "own": 2, "tatami": 1, "otaku": 1, "galeria": 2, "cielo": 4, "kyomachiya": 1, "minka": 2, "angosta": 1, "dojo": 2}
const FURN_V := 3                 ## version de los planos: si cambia, la casa se vuelve a amueblar
const RESTYLE := 0.012            ## redecorar con otro estilo cuesta esta parte del precio

var _plans: Dictionary = {}       ## id -> [clave, plano]


func info(id: String) -> Dictionary: return CityPlan.properties[id]
## Punto de la calle por donde se entra.
func door(id: String) -> Vector3:
	var i := info(id)
	return CityPlan.venues[i.lobby].out if i.get("lobby") is String and CityPlan.venues.has(i.lobby) else i.entry

## Plano de la propiedad con el estilo (o el diseño propio) vigente. Un terreno sin construir devuelve {}.
func plan(id: String) -> Dictionary:
	var i := info(id)
	var r := rec(id)
	var own: Dictionary = r.get("design", {}) if i.template == "own" else {}
	var st: String = r.get("style", "") if r.get("style", "") != "" else i.style
	if i.template == "own" and own.is_empty():
		return {}
	var key := "%s|%s|%d" % [st, i.template, own.hash() if not own.is_empty() else 0]
	if not _plans.has(id) or _plans[id][0] != key:
		_plans[id] = [key, HomePlans.plan(i.template, st, hash(id + st) & 0xFFFFFF, own)]
	return _plans[id][1]


func empty_lot(id: String) -> bool: return info(id).template == "own" and rec(id).get("design", {}).is_empty()


## Superficie, ambientes, baños y lugares de garaje.
func spec(id: String) -> Array:
	var p := plan(id)
	if p.is_empty():
		return [0, 0, 0, 0]
	var g: HomeGrid = p.grid
	return [g.area(), maxi(1, g.count(["living", "studio", "bed", "kid", "study", "game", "lounge", "gym", "music", "tatami", "dining"])), g.count(["bath"]), BAYS[info(id).template]]


## Muebles de una vivienda. La primera vez (o si cambio el plano) queda amueblada por completo segun su estilo.
func records(id: String) -> Array:
	if not mine(id):
		var p := plan(id)
		if p.is_empty():
			return []
		if not p.has("furniture"):
			p["furniture"] = HomeFurnish.make(p.grid, p.style, p.seed)
		return p.furniture
	var r := rec(id)
	if int(r.get("v", 0)) < FURN_V:
		var old: Array = r.get("furniture", [])
		r["v"] = FURN_V
		if r.get("guest", false):       # la copia buena es la de quien la compro
			r.furniture = []
			r["gone"] = {}
			return r.furniture
		_store(id, old)
		r["started"] = false
	if not r.started and not empty_lot(id):
		var p := plan(id)
		r.furniture = HomeFurnish.make(p.grid, p.style, p.seed)
		r.started = true
	return r.furniture


## Retira muebles de la casa: los comprados pasan al deposito y se pueden volver a colocar gratis.
func _store(id: String, list: Array) -> void:
	for f: Dictionary in list:
		Life.duo.removed(id, f)
		if f.get("bought", false):
			depot().append({"id": f.id, "tint": f.get("tint", "")})


## Suma un mueble comprado en el primer lugar libre de la casa. Vacio si no entra.
func add_piece(h: String, id: String) -> Dictionary:
	var p := plan(h)
	if p.is_empty() or not mine(h):
		return {}
	var recs := records(h)
	var e := HomeFurnish.spot(p.grid, recs, id)
	if not e.is_empty():
		e.bought = true
		recs.append(e)
	return e


func depot() -> Array:
	if not Life.s.has("depot"):
		Life.s["depot"] = []
	return Life.s.depot


## Cambia el estilo completo: terminaciones y muebles. Lo comprado va al deposito.
func restyle(id: String, style: String) -> void:
	var r := rec(id)
	_store(id, r.furniture)
	r["style"] = style
	r["colors"] = {}
	r["ct"] = LifeDuo.now()
	r.started = false
	records(id)


func restyle_price(id: String) -> float: return snappedf(maxf(400.0, float(info(id).price) * RESTYLE), 10.0)


## Guarda el diseño propio y amuebla lo nuevo.
func build(id: String, design: Dictionary) -> void:
	var r := rec(id)
	_store(id, r.get("furniture", []))
	r["design"] = design
	r["style"] = design.get("style", "nordic")
	r["colors"] = {}
	r["ct"] = LifeDuo.now()
	r["v"] = FURN_V
	r.started = false
	if design.get("empty", false):
		r.furniture = []
		r.started = true
	records(id)


func rec(id: String) -> Dictionary: return Life.s.props.get(id, {})
func mine(id: String) -> bool: return Life.s.props.has(id)
func owned(id: String) -> bool: return mine(id) and rec(id).get("owner", false)


## Se puede entrar: propia, alquilada o en visita guiada.
func has_key(id: String) -> bool: return mine(id) and not rec(id).get("let", false) and Life.duo.allowed(id, "enter")


func price(id: String) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash([id, Life.day() / 5, Life.s.seed])
	return snappedf((float(info(id).price) + float(rec(id).get("built", 0.0))) * Life.s.index.property * r.randf_range(0.95, 1.05) * (1.0 - Life.skill("business") * 0.005), 100.0)


func sale_price(id: String) -> float:
	var f := 0.0
	for e: Dictionary in rec(id).get("furniture", []):
		f += float(Life.data.furniture.get(e.id, {}).get("price", 0)) * 0.35 if e.get("bought", false) else 0.0
	return snappedf(price(id) * (0.86 + 0.09 * float(rec(id).get("state", 1.0))) + f, 10.0)


func rent_price(id: String) -> float: return float(rec(id).rent) if rec(id).has("rent") else snappedf(maxf(70.0, price(id) * 0.004), 5.0)      ## por semana


## La pieza mas barata y mas cerca del suelo de un barrio, para empezar la partida ahi.
func starter(barrio: String) -> String:
	var best := ""
	for id: String in CityPlan.properties:
		var p: Dictionary = CityPlan.properties[id]
		if p.get("zone", "") == barrio and p.kind == "flat" and (best == "" or int(p.price) < int(CityPlan.properties[best].price)):
			best = id
	return best


func _new(id: String, owner: bool) -> void:
	Life.s.props[id] = {"owner": owner, "furniture": [], "started": false, "state": 1.0, "let": false, "locked": true, "colors": {}, "smart": {"light": 1.0, "color": "", "clima": 22, "alarm": false}, "since": Life.day(), "v": FURN_V}


func grant_rental(id: String) -> void:
	_new(id, false)
	Life.s.home = id


func buy(id: String, finance := false) -> bool:
	if owned(id) or Life.duo.guest(id):
		return false
	var p := price(id)
	if finance:
		if not Life.bank.mortgage(id, p):
			return false
	elif not Life.bank.pay(p, "Compra: " + info(id).name):
		return false
	var old: Array = rec(id).get("furniture", [])
	var st: bool = rec(id).get("started", false)
	_new(id, true)
	rec(id).furniture = old
	rec(id).started = st
	if not empty_lot(id):
		Life.s.home = id
	Life.gain("business", 40.0)
	Life.add_rep(clampf(p / 60000.0, 1.0, 20.0))
	Life.message("Inmobiliaria Horizonte", "¡Felicitaciones! Ya tenés las llaves de %s. %s" % [info(id).name, "Quedó como tu residencia principal." if not empty_lot(id) else "Andá al terreno y tocá Construir para diseñar tu casa."])
	Life.deed.emit("buy_home", {"id": id})
	if info(id).template in ["penthouse", "mansion"]:
		Life.deed.emit("luxury_home", {"id": id})
	Life.save_game()
	return true


func rent(id: String) -> bool:
	if mine(id) or not Life.bank.pay(rent_price(id), "Alquiler: " + info(id).name):
		return false
	grant_rental(id)
	Life.message("Inmobiliaria Horizonte", "Contrato firmado. El alquiler de %s se factura cada semana." % info(id).name)
	return true


func sell(id: String) -> bool:
	if not owned(id) or Life.s.inside == id:
		if Life.s.inside == id:
			Life.notify("Estás adentro", "Salí de la propiedad para venderla.", "bad")
		return false
	var v := sale_price(id)
	for l: Dictionary in Life.s.loans.duplicate():
		if l.prop == id:
			v -= float(l.quota) * (int(l.n) - int(l.paid)) * 0.93
			Life.s.loans.erase(l)
	_leave(id)
	if v >= 0.0:
		Life.bank.earn(v, "Venta: " + info(id).name)
	else:
		Life.s.bank += v
		Life.bank.log_move(v, "Saldo de hipoteca", "bank")
	Life.gain("business", 25.0)
	Life.save_game()
	return true


func leave_rental(id: String) -> bool:
	if not mine(id) or owned(id) or Life.duo.guest(id) or Life.s.inside == id:
		return false
	_leave(id)
	return true


func _leave(id: String) -> void:
	for e: Dictionary in Life.bag.box("fridge_" + id):     # nada se pierde: la heladera va al deposito
		Life.bag.box("home").append(e)
	Life.s.inv.erase("fridge_" + id)
	Life.s.props.erase(id)
	if Life.duo.on():
		Life.duo.d().homes.erase(id)
	if Life.s.home == id:
		Life.s.home = Life.s.props.keys()[0] if not Life.s.props.is_empty() else ""
	for c: Dictionary in Life.s.cars:
		if c.garage == id:
			c.garage = ""


func repossess(id: String) -> void:
	if Life.s.inside == id:
		Life.s.inside = ""
	_leave(id)
	Life.message("Banco Meridiano", "Por falta de pago ejecutamos la hipoteca de %s." % info(id).name)


func let_out(id: String, on: bool) -> void:
	if owned(id) and Life.s.inside != id:
		rec(id).let = on
		if on and Life.s.home == id:
			for k: String in Life.s.props:
				if k != id and has_key(k):
					Life.s.home = k
					break
		Life.notify("En alquiler" if on else "Disponible para vos", info(id).name, "good")


func comfort(id: String) -> float:
	var c := 0.0
	for e: Dictionary in rec(id).get("furniture", []):
		c += float(Life.data.furniture.get(e.id, {}).get("comfort", 1)) * 0.35
	return 2.0 + 14.0 * (1.0 - exp(-c / 30.0))


func issue_bills() -> void:
	for id: String in Life.s.props:
		var r := rec(id)
		var m2 := float(spec(id)[0])
		if r.get("guest", false):
			continue          # la paga su dueno
		if not r.owner:
			Life.bank.bill("Alquiler · " + info(id).name, rent_price(id), id)
			continue
		if r.let:
			continue
		var eco := 0.8 if _has(id, "smart_hub") else 1.0
		var power: float = 6.0 + m2 * 0.09 + r.furniture.size() * 0.25
		Life.bank.bill("Electricidad · " + info(id).name, power * eco, id)
		Life.bank.bill("Agua · " + info(id).name, 3.0 + m2 * 0.04, id)
		Life.bank.bill("Internet · " + info(id).name, 9.0, id)
		Life.bank.bill("Mantenimiento · " + info(id).name, price(id) * 0.00045, id)
		Life.bank.bill("Seguro del hogar · " + info(id).name, price(id) * 0.00012, id)


func _has(id: String, f: String) -> bool:
	for e: Dictionary in rec(id).get("furniture", []):
		if e.id == f:
			return true
	return false


func on_hour(_h: int) -> void:
	pass


func on_day(d: int) -> void:
	for id: String in Life.s.props:
		var r := rec(id)
		if r.let and d % 7 == 0:
			Life.bank.earn(rent_price(id) * 0.9, "Renta cobrada: " + info(id).name)
		if r.owner and not r.let and Life.s.home != id and not _has(id, "alarm_panel") and not _has(id, "cam_security"):
			var g := RandomNumberGenerator.new()
			g.seed = hash([Life.s.seed, d, id, "robo"])
			if g.randf() < 0.012:
				var v := minf(400.0, float(info(id).price) * 0.001)
				Life.bank.bill("Reparación por intrusión · " + info(id).name, v, id)
				Life.message("Seguridad Barrial", "Forzaron la puerta de %s. Una alarma o cámara evita esto (Domótica Hogar Seguro)." % info(id).name)

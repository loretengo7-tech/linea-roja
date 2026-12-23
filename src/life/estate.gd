class_name LifeEstate
extends RefCounted
## Propiedades: compra, alquiler, llaves, muebles, casa inteligente, facturas y mercado inmobiliario.

const KIND := {"room": "Habitación", "studio": "Monoambiente", "flat": "Departamento", "loft": "Loft", "modern": "Departamento moderno", "penthouse": "Penthouse", "house": "Casa", "modern_house": "Casa moderna", "mansion": "Mansión", "beach_house": "Casa de playa", "cabin": "Cabaña"}
const SPEC := {   ## superficie, habitaciones, banos, plazas de garaje
	"room": [16, 1, 1, 0], "studio": [38, 1, 1, 1], "flat": [64, 2, 1, 1], "loft": [92, 1, 1, 2], "modern": [110, 2, 2, 2], "penthouse": [260, 3, 2, 4], "house": [120, 3, 2, 2], "modern_house": [170, 3, 2, 2], "mansion": [620, 6, 4, 8], "beach_house": [140, 3, 2, 2], "cabin": [70, 2, 1, 2]}


func info(id: String) -> Dictionary: return CityPlan.properties[id]
## Punto de la calle por donde se entra.
func door(id: String) -> Vector3:
	var i := info(id)
	return CityPlan.venues[i.lobby].out if i.get("lobby") is String and CityPlan.venues.has(i.lobby) else i.entry
func spec(id: String) -> Array: return SPEC[info(id).template]
func rec(id: String) -> Dictionary: return Life.s.props.get(id, {})
func mine(id: String) -> bool: return Life.s.props.has(id)
func owned(id: String) -> bool: return mine(id) and rec(id).get("owner", false)


## Se puede entrar: propia, alquilada o en visita guiada.
func has_key(id: String) -> bool: return mine(id) and not rec(id).get("let", false) and Life.duo.allowed(id, "enter")


func price(id: String) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash([id, Life.day() / 5, Life.s.seed])
	return snappedf(float(info(id).price) * Life.s.index.property * r.randf_range(0.95, 1.05) * (1.0 - Life.skill("business") * 0.005), 100.0)


func sale_price(id: String) -> float:
	var f := 0.0
	for e: Dictionary in rec(id).get("furniture", []):
		f += float(Life.data.furniture.get(e.id, {}).get("price", 0)) * 0.35 if e.get("bought", false) else 0.0
	return snappedf(price(id) * (0.86 + 0.09 * float(rec(id).get("state", 1.0))) + f, 10.0)


func rent_price(id: String) -> float: return snappedf(maxf(70.0, price(id) * 0.004), 5.0)      ## por semana


func _new(id: String, owner: bool) -> void:
	Life.s.props[id] = {"owner": owner, "furniture": [], "started": false, "state": 1.0, "let": false, "locked": true, "colors": {}, "smart": {"light": 1.0, "color": "", "clima": 22, "alarm": false}, "since": Life.day()}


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
	Life.s.home = id
	Life.gain("business", 40.0)
	Life.add_rep(clampf(p / 60000.0, 1.0, 20.0))
	Life.message("Inmobiliaria Horizonte", "¡Felicitaciones! Ya tenés las llaves de %s. Quedó como tu residencia principal." % info(id).name)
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
	var c := 2.0
	for e: Dictionary in rec(id).get("furniture", []):
		c += float(Life.data.furniture.get(e.id, {}).get("comfort", 1)) * 0.35
	return minf(c, 16.0)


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

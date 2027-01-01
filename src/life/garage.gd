class_name LifeGarage
extends RefCounted
## Vehiculos del jugador: compra, venta, desgaste, combustible, taller, mejoras, seguro, usados y restauracion.

const PARTS := {"engine": "Motor", "tyres": "Neumáticos", "brakes": "Frenos", "body": "Carrocería", "susp": "Suspensión", "battery": "Batería"}
const UPGRADES := {"power": ["Motor", 1800, 0.07], "grip": ["Neumáticos deportivos", 900, 0.05], "brakes": ["Frenos", 750, 0.08], "weight": ["Reducción de peso", 1400, 0.04], "susp": ["Suspensión", 850, 0.06]}


func spec(model: String) -> Dictionary: return Life.data.vehicles[model]


func car(uid: String) -> Dictionary:
	for c: Dictionary in Life.s.cars:
		if str(int(c.uid)) == uid:
			return c
	return {}


func current() -> Dictionary: return car(Life.s.car)
func title(c: Dictionary) -> String: return c.get("alias", VehicleRegistry.config(c.model).display_name)


func price(model: String) -> float:
	return snappedf(float(spec(model).price) * Life.s.index.cars * (1.0 - Life.skill("trade") * 0.004), 10.0)


func _plate() -> String:
	var a := ""
	for i in 7:
		a += "ABCDEFGHJKLMNPRSTUVWXYZ"[randi() % 23] if i in [0, 1, 5, 6] else str(randi() % 10)
	return a.insert(2, " ").insert(6, " ")


func make(model: String, state := 1.0, km := 0.0) -> Dictionary:
	var v := func() -> float: return clampf(state * randf_range(0.92, 1.05), 0.05, 1.0) * 100.0
	var c := {"uid": Life.uid(), "model": model, "plate": _plate(), "km": km, "fuel": float(spec(model).tank) * (0.9 if state >= 1.0 else 0.35), "price": price(model), "custom": {}, "up": {}, "pos": [], "yaw": 0.0, "garage": "", "dirt": 0.0 if state >= 1.0 else 0.45, "insured": false, "locked": true, "nitro": 1.0, "quality": "nafta"}
	for p: String in PARTS:
		c[p] = 100.0 if state >= 1.0 else v.call()
	return c


func buy(model: String, paint := "", finance := false) -> Dictionary:
	var p := price(model)
	if finance:
		var limit := Life.bank.credit_limit() + p * 0.3
		if p * 0.7 > limit or not Life.bank.pay(p * 0.3, "Anticipo: " + VehicleRegistry.config(model).display_name):
			if p * 0.7 > limit:
				Life.notify("Crédito rechazado", "Necesitás más ingresos o menos deuda.", "bad")
			return {}
		Life.s.loans.append({"id": Life.uid(), "kind": "Prendario " + VehicleRegistry.config(model).display_name, "total": p * 0.7, "quota": Life.bank.quote(p * 0.7, 20), "n": 20, "paid": 0, "next": Life.day() + 3, "late": 0, "prop": ""})
	elif not Life.bank.pay(p, "Compra: " + VehicleRegistry.config(model).display_name):
		return {}
	return _own(make(model), paint)


func _own(c: Dictionary, paint := "") -> Dictionary:
	if paint != "":
		c.custom["paint"] = paint
	Life.s.cars.append(c)
	Life.s.car = str(int(c.uid))
	Life.gain("style", 8.0)
	Life.add_rep(clampf(float(c.price) / 40000.0, 0.5, 12.0))
	Life.deed.emit("buy_car", {"model": c.model})
	return c


## Vehiculo gratis en modo libre.
func spawn_free(model: String) -> Dictionary:
	return _own(make(model)) if Life.free_mode() else {}


func condition(c: Dictionary) -> float:
	return (c.engine * 0.34 + c.body * 0.24 + c.tyres * 0.12 + c.brakes * 0.1 + c.susp * 0.12 + c.battery * 0.08) / 100.0


func value(c: Dictionary) -> float:
	var base := float(spec(c.model).price)
	var q := condition(c)
	if spec(c.model).has("classic") and q > 0.93:
		base = float(spec(c.model).classic)
	var up := 0.0
	for k: String in c.up:
		up += float(UPGRADES[k][1]) * int(c.up[k]) * 0.45
	return snappedf((base * Life.s.index.cars * (0.22 + 0.62 * q) * maxf(0.55, 1.0 - float(c.km) / 260000.0) + up), 10.0)


func sell(uid: String, por := -1.0) -> bool:
	var c := car(uid)
	if c.is_empty():
		return false
	for e: Dictionary in Life.bag.box("trunk_" + uid):
		Life.bag.box("home").append(e)
	Life.s.inv.erase("trunk_" + uid)
	Life.s.cars.erase(c)
	if Life.s.car == uid:
		Life.s.car = str(int(Life.s.cars[0].uid)) if not Life.s.cars.is_empty() else ""
	Life.bank.earn(value(c) if por < 0.0 else por, "Venta: " + title(c))
	Life.gain("trade", 20.0)
	Life.save_game()
	return true


# -------------------------------------------------- usados

func refresh_used() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([Life.s.seed, Life.day() / 3, "usados"])
	var pool := ["nimbo_hatch", "aurora_sedan", "brisa_hatch", "aurora_wagon", "nido_van", "pampa_pickup", "raya_moto", "centella_coupe", "duna_4x4", "cargo_van", "kodiak_suv", "koto_kei", "mori_mini", "kumo_hatch", "sora_hatch", "akane_hatch", "hako_kei", "hachi_86", "sakura_s", "hana_5", "zeta_35", "savia_7", "tsubame_2000", "hakobu_van", "koi_125", "kaeru_135", "matsu_650", "mikan_19", "kuro_125", "suzume_50", "kaminari_7", "aoi_3"]
	Life.s.used = []
	for i in 6:
		var m: String = "halcon_82" if i == 0 else "nimbo_hatch" if i == 1 else pool[r.randi() % pool.size()]
		var q := r.randf_range(0.18, 0.32) if i == 0 else r.randf_range(0.48, 0.62) if i == 1 else r.randf_range(0.42, 0.93)
		var km := r.randf_range(140000, 230000) if q < 0.5 else r.randf_range(18000, 130000)
		var p := float(spec(m).price) * (0.13 + 0.62 * q * q + 0.06)
		if i == 1:
			p = minf(p, 2600.0)
		Life.s.used.append({"model": m, "q": q, "km": roundf(km), "price": snappedf(p, 50.0), "paint": TrafficKit.PAINTS[r.randi() % TrafficKit.PAINTS.size()].linear_to_srgb().to_html(false)})


func buy_used(i: int) -> Dictionary:
	if i >= Life.s.used.size():
		return {}
	var u: Dictionary = Life.s.used[i]
	if not Life.bank.pay(u.price, "Usado: " + VehicleRegistry.config(u.model).display_name):
		return {}
	Life.s.used.remove_at(i)
	var c := make(u.model, u.q, u.km)
	c.price = u.price
	c["was"] = float(u.q)
	return _own(c, u.paint)


# -------------------------------------------------- uso diario

## Consumo y desgaste. `load` 0-1 acelerador, `km` recorridos en este paso.
func drive(c: Dictionary, km: float, load: float, hours: float, rough: float) -> void:
	var sp := spec(c.model)
	var use := float(sp.use) / 100.0 * km * (0.55 + 0.9 * load) + (0.0 if sp.fuel == "eléctrico" else 0.9 * hours)
	c.fuel = maxf(0.0, float(c.fuel) - use * float(SaveSystem.setting("fuel_use")))
	c.km = float(c.km) + km
	c.engine = maxf(4.0, float(c.engine) - km * (0.010 + 0.02 * load))
	c.tyres = maxf(3.0, float(c.tyres) - km * (0.03 + 0.05 * load + rough * 0.05))
	c.susp = maxf(5.0, float(c.susp) - km * (0.008 + rough * 0.06))
	c.battery = maxf(5.0, float(c.battery) - km * 0.004)
	c.dirt = minf(1.0, float(c.dirt) + km * (0.006 + rough * 0.06))


func brake_wear(c: Dictionary, v: float) -> void:
	c.brakes = maxf(3.0, float(c.brakes) - v)


func crash(c: Dictionary, strength: float) -> void:
	c.body = maxf(4.0, float(c.body) - strength * 9.0)
	c.susp = maxf(5.0, float(c.susp) - strength * 3.0)
	if strength > 0.6:
		c.engine = maxf(4.0, float(c.engine) - strength * 4.0)
	Life.stat("crashes")


func up(c: Dictionary, k: String) -> float: return int(c.up.get(k, 0)) * float(UPGRADES[k][2])


## Multiplicadores que se aplican a la fisica.
func factors(c: Dictionary) -> Dictionary:
	return {"power": float(c.get("tune", 1.0)) * (0.62 + 0.38 * minf(1.0, float(c.engine) / 70.0)) * (1.0 + up(c, "power")) * (1.0 + up(c, "weight")) * (1.03 if c.get("quality", "") == "premium" else 1.0),
		"grip": lerpf(1.0, float(c.get("tune", 1.0)), 0.12) * (0.80 + 0.20 * minf(1.0, float(c.tyres) / 60.0)) * (1.0 + up(c, "grip") + up(c, "susp") * 0.5) * (0.95 + 0.05 * minf(1.0, float(c.susp) / 50.0)), "brake": lerpf(1.0, float(c.get("tune", 1.0)), 0.18) * (0.68 + 0.32 * minf(1.0, float(c.brakes) / 60.0)) * (1.0 + up(c, "brakes"))}


func fuel_price(kind: String) -> float:
	return Life.whole(float(Life.data.vehicles._fuel[kind]) * Life.s.index.fuel)


func refuel(c: Dictionary, liters: float, kind: String) -> float:
	liters = minf(liters, float(spec(c.model).tank) - float(c.fuel))
	if liters <= 0.05 or not Life.bank.pay(liters * fuel_price(kind), "Combustible %.1f %s" % [liters, "kWh" if kind == "eléctrico" else "L"]):
		return 0.0
	c.fuel = float(c.fuel) + liters
	c.quality = kind
	Life.deed.emit("refuel", {})
	Life.touch()
	return liters


var nearby := ""      ## auto propio al alcance del jugador (lo fija el mundo)
func _near_car() -> Dictionary:
	var c := car(nearby)
	if c.is_empty():
		Life.notify("Sin vehículo cerca", "Acercate a uno de tus vehículos.", "bad")
	return c


func pour_can(l: float) -> bool:
	var c := _near_car()
	if c.is_empty() or spec(c.model).fuel == "eléctrico":
		return false
	c.fuel = minf(float(spec(c.model).tank), float(c.fuel) + l)
	Life.notify("Bidón cargado", "%.0f L en %s." % [l, title(c)], "good")
	return true


func field_repair(v: float) -> bool:
	var c := _near_car()
	if c.is_empty():
		return false
	c.engine = minf(100.0, float(c.engine) + v)
	c.battery = minf(100.0, float(c.battery) + v)
	Life.gain("mechanics", 8.0)
	return true


func field_tyres() -> bool:
	var c := _near_car()
	if c.is_empty():
		return false
	c.tyres = 100.0
	Life.gain("mechanics", 6.0)
	return true


# -------------------------------------------------- taller

func repair_cost(c: Dictionary, part: String) -> float:
	var k: float = {"engine": 0.09, "tyres": 0.022, "brakes": 0.018, "body": 0.06, "susp": 0.035, "battery": 0.012}[part]
	return snappedf((60.0 + float(spec(c.model).price) * k) * (100.0 - float(c[part])) / 100.0 * (0.6 if c.insured and part == "body" else 1.0) * (1.0 - Life.skill("mechanics") * 0.02), 1.0)


func repair(c: Dictionary, part: String) -> bool:
	if float(c[part]) > 99.0 or not Life.bank.pay(repair_cost(c, part), "Taller: " + PARTS[part]):
		return false
	c[part] = 100.0
	Life.advance(20.0)
	_restored(c)
	return true


## Reparacion propia con repuesto (restauracion).
func fit_part(c: Dictionary, item_id: String, quality: float) -> bool:
	var it: Dictionary = Life.data.items[item_id]
	if not it.has("part"):
		return false
	var from := "player" if Life.bag.count("player", item_id) > 0 else "home" if Life.bag.count("home", item_id) > 0 else "trunk_" + str(int(c.uid))
	if not Life.bag.remove(from, item_id):
		return false
	c[it.part] = minf(100.0, float(c[it.part]) + 45.0 + 55.0 * quality)
	Life.gain("mechanics", 25.0)
	Life.advance(90.0)
	_restored(c)
	return true


func _restored(c: Dictionary) -> void:
	if c.has("was") and float(c.was) < 0.4 and condition(c) >= 0.95:
		c.erase("was")
		Life.deed.emit("restore", {})
		Life.notify("Restauración completa", "%s ahora vale %s." % [title(c), Life.money(value(c))], "good")


func upgrade_cost(c: Dictionary, k: String) -> float:
	return snappedf(float(UPGRADES[k][1]) * (1.0 + int(c.up.get(k, 0)) * 0.9) * (1.0 + float(spec(c.model).price) / 90000.0), 10.0)


func upgrade(c: Dictionary, k: String) -> bool:
	if int(c.up.get(k, 0)) >= 4 or not Life.bank.pay(upgrade_cost(c, k), "Mejora: " + UPGRADES[k][0]):
		return false
	c.up[k] = int(c.up.get(k, 0)) + 1
	Life.gain("style", 12.0)
	return true


func paint(c: Dictionary, custom: Dictionary) -> bool:
	if not Life.bank.pay(320.0 + float(spec(c.model).price) * 0.004, "Pintura"):
		return false
	c.custom = custom
	c.dirt = 0.0
	Life.gain("style", 10.0)
	Life.advance(45.0)
	return true


func wash(c: Dictionary, premium: bool) -> bool:
	if not Life.bank.pay(28.0 if premium else 10.0, "Lavado " + ("premium" if premium else "básico")):
		return false
	c.dirt = 0.0 if premium else float(c.dirt) * 0.15
	if premium:
		c.body = minf(100.0, float(c.body) + 2.0)
	Life.advance(15.0 if premium else 6.0)
	return true


func insure(c: Dictionary, on: bool) -> void: c.insured = on
func insurance_cost(c: Dictionary) -> float: return snappedf(8.0 + float(spec(c.model).price) * 0.0009, 1.0)


func issue_bills() -> void:
	for c: Dictionary in Life.s.cars:
		if c.insured:
			Life.bank.bill("Seguro · " + title(c), insurance_cost(c))
		if c.get("gift", false):
			continue
		Life.bank.bill("Patente · " + title(c), 3.0 + float(spec(c.model).price) * 0.00025)


func on_day(d: int) -> void:
	if d % 3 == 0:
		refresh_used()


## Personalizacion para VehicleVisual.
func custom(c: Dictionary) -> Dictionary: return c.custom


## Autos que el jugador tiene desde el principio: los cinco modelos que trajo y los once de sus packs.
const GIFT := ["bmw_m4", "lexus_lc500", "amg_gt3", "laferrari", "veneno", "rayo_gt", "centella_coupe", "duna_4x4", "nimbo_hatch", "aurora_sedan", "brisa_hatch", "aurora_wagon", "nido_van", "pampa_pickup", "kodiak_suv", "taxi_neo"]


## Llena el garaje propio una sola vez por partida. Los regalados no pagan patente.
func give_pack() -> void:
	if Life.s.get("pack", false):
		return
	Life.s["pack"] = true
	for m: String in GIFT:
		var c := make(m)
		c["gift"] = true
		c.fuel = float(spec(m).tank)
		c.garage = OwnGarage.ID
		c["bay"] = free_bay()
		Life.s.cars.append(c)
	if Life.s.car == "":
		Life.s.car = str(int(Life.s.cars[0].uid))


func free_bay() -> int:
	var used: Array = Life.s.cars.filter(func(c: Dictionary) -> bool: return c.garage == OwnGarage.ID).map(func(c: Dictionary) -> int: return int(c.get("bay", -1)))
	for i in OwnGarage.BAYS:
		if not used.has(i):
			return i
	return -1


## Nombre del lugar donde esta guardado un auto.
func where(c: Dictionary) -> String:
	return "" if c.garage == "" else "Mi garaje" if c.garage == OwnGarage.ID else String(Life.estate.info(c.garage).name)


func slots_free(prop: String) -> int:
	var n := OwnGarage.BAYS if prop == OwnGarage.ID else int(Life.estate.spec(prop)[3])
	for c: Dictionary in Life.s.cars:
		if c.garage == prop:
			n -= 1
	return n

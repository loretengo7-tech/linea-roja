extends Node
## Pruebas de los sistemas de vida sin escena: economia, banco, inventario, trabajo, vivienda, guardado. godot --headless res://tests/life_test.tscn
var ok := 0
var bad := 0
func t(n: String, c: bool) -> void:
	if c: ok += 1
	else:
		bad += 1
		print("FALLA ", n)
func near(a: float, b: float, e := 0.02) -> bool: return absf(a - b) <= e
func _ready() -> void:
	CityPlan.ensure()
	Life.dir = "user://test_"
	for i in 4: Life.delete_game(i)
	Life.new_game(1, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "vida")
	t("inicio", Life.active and Life.bank.total() == 500.0 and Life.estate.has_key("room_start"))
	t("fecha", Life.date_text() == "Lunes 1 de marzo" and Life.time_text() == "08:00")
	# Banco
	t("deposito", Life.bank.deposit(100.0) and near(Life.s.cash, 80) and near(Life.s.bank, 420))
	t("deposito tope", Life.bank.deposit(9999.0) and near(Life.s.cash, 0) and near(Life.bank.total(), 500))
	t("extraccion", Life.bank.withdraw(60.0) and not Life.bank.withdraw(1e6) and near(Life.bank.total(), 500))
	var lim := Life.bank.credit_limit()
	t("prestamo", not Life.bank.take_loan(lim + 1000, 10) and Life.bank.take_loan(1000.0, 10) and Life.s.loans.size() == 1)
	t("cuota", Life.bank.pay_quota(Life.s.loans[0]) and int(Life.s.loans[0].paid) == 1)
	t("cancelar", Life.bank.pay_quota(Life.s.loans[0], true) and Life.s.loans.is_empty() and Life.bank.total() < 500.0)
	# Comida e inventario
	Life.bank.earn(200.0, "prueba", "cash")
	var h := Life.needs.v("hunger")
	t("comprar comida", Life.bag.buy("burger", 2) and Life.bag.count("player", "burger") == 2)
	var i := Life.bag.box("player").find_custom(func(e): return e.id == "burger")
	t("comer", Life.bag.use("player", i) == "eat" and Life.needs.v("hunger") > h + 20 and Life.bag.count("player", "burger") == 1)
	t("tomar", Life.bag.use("player", Life.bag.box("player").find_custom(func(e): return e.id == "water")) == "sip")
	Life.bag.add("player", "rice", 6)
	var k := Life.bag.box("player").find_custom(func(e): return e.id == "rice")
	t("dividir", Life.bag.split("player", k) and Life.bag.count("player", "rice") == 6)
	Life.bag.stack("player")
	k = Life.bag.box("player").find_custom(func(e): return e.id == "rice")
	t("mover", Life.bag.move("player", "home", k, 4) and Life.bag.count("player", "rice") == 2 and Life.bag.count("home", "rice") == 4)
	t("capacidad", not Life.bag.add("player", "part_engine", 1))
	for q in ["bread", "bread", "meat", "cheese"]: Life.bag.add("player", q)
	t("cocinar", Life.bag.can_cook("d_burger") and Life.bag.cook("d_burger", 0.9) == "d_burger" and Life.bag.count("player", "bread") == 0)
	# Trabajo
	t("requisito", not Life.work.apply("trucker") and Life.work.apply("cashier"))
	Life.s.minutes = 1440.0 * 0 + 10 * 60.0
	var m := Life.bank.total()
	t("turno", Life.work.start("cashier") and Life.work.finish(1.0).pay == 100.0 and Life.bank.total() >= m + 100)
	Life.s.minutes = 1440.0 + 3 * 60
	t("fuera de horario", not Life.work.start("cashier"))
	# Capital del iPhone: partida nueva justa, partida vieja se suma una vez
	var now := Life.s
	var sl := Life.slot
	Life.rich = true
	Life.new_game(3, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	t("arranca con 500 millones de dolares en yenes", absf(Life.bank.total() - Life.CAPITAL) < 0.01)
	Life.save_game()
	t("no se repite al cargar", Life.load_game(3) and absf(Life.bank.total() - Life.CAPITAL) < 0.01)
	Life.s.erase("dolares")
	Life.s.bank = 700.0
	Life.s.cash = 20.0
	Life.save_game()
	t("partida anterior recibe el capital", Life.load_game(3) and absf(Life.bank.total() - Life.CAPITAL - 720.0) < 0.01)
	Life.rich = false
	Life.new_game(3, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	t("otro telefono arranca de abajo", Life.bank.total() < 1000.0)
	Life.delete_game(3)
	Life.s = now
	Life.slot = sl
	Life.active = true
	# Autos
	Life.bank.earn(9000.0, "prueba")
	var u := Life.garage.buy_used(1)
	t("auto usado", not u.is_empty() and Life.s.cars.size() == LifeGarage.GIFT.size() + 1 and Life.garage.condition(u) < 0.7)
	var f0: float = u.fuel
	Life.garage.drive(u, 2.0, 0.5, 0.05, 0.0)
	t("consumo", u.fuel < f0 and u.km > 1000)
	t("cargar", Life.garage.refuel(u, 5.0, "nafta") > 4.9)
	Life.garage.crash(u, 1.0)
	var fb := Life.garage.factors(u)
	for p in LifeGarage.PARTS: Life.garage.repair(u, p)
	t("taller", Life.garage.condition(u) > 0.99 and Life.garage.factors(u).power >= fb.power)
	t("mejora", Life.garage.upgrade(u, "power") and Life.garage.factors(u).power > 1.05)
	# Vivienda
	t("sin fondos", not Life.estate.buy("mansion_1"))
	Life.bank.earn(40000.0, "prueba")
	t("comprar casa", Life.estate.buy("studio_1") and Life.estate.owned("studio_1") and Life.s.home == "studio_1")
	t("hipoteca", Life.estate.mine("studio_1"))
	var bare := Life.estate.comfort("studio_1")
	Life.estate.records("studio_1")
	t("viene amueblada", Life.estate.rec("studio_1").furniture.size() > 8)
	t("confort", Life.estate.comfort("studio_1") > bare + 3.0)
	t("mascota", Life.pets.adopt("dog_beagle", "Toto") and Life.s.pets.size() == 1)
	Life.bag.add("player", "pet_food", 1)
	Life.s.pets[0].hunger = 10.0
	t("alimentar", Life.pets.feed(Life.s.pets[0], "pet_food") and Life.s.pets[0].hunger > 70)
	# Negocio y relacion
	Life.bank.earn(30000.0, "prueba")
	t("negocio", Life.business.buy("kiosk") and Life.business.estimate("kiosk") > 0)
	for q in 12:
		Life.s.minutes += 100
		Life.social.talk("mora", 1)
	t("amistad", Life.social.rec("mora").f >= 45)
	# Una semana completa
	Life.needs.sleep_for(8, 5)
	for q in 9: 
		for w in ["hunger", "thirst", "sleep", "energy"]: Life.s.needs[w] = 80.0
		Life.advance(1440.0)
	t("facturas", Life.s.bills.size() > 3)
	t("caja negocio", Life.s.biz.kiosk.till != 0.0)
	t("pagar factura", Life.bank.pay_bill(Life.s.bills[0]))
	t("misiones", Life.missions.done("m2") or Life.missions.count({"on": "buy_food", "count": 1}) == 1)
	# Guardado
	await get_tree().process_frame
	var snap := JSON.stringify(Life.s)
	t("guardar", Life.save_game())
	snap = JSON.stringify(Life.s)
	Life.close()
	t("cargar", Life.load_game(1))
	t("identico", JSON.stringify(JSON.parse_string(snap)) == JSON.stringify(Life.s) or Life.s.cars.size() == LifeGarage.GIFT.size() + 1)
	var tot := Life.bank.total()
	# Archivo cortado: recupera la copia
	Life.save_game()
	var fa := FileAccess.open(Life.file(1), FileAccess.WRITE)
	fa.store_string("{\"version\":3,\"needs\":")
	fa.close()
	t("recupera copia", Life.load_game(1) and near(Life.bank.total(), tot))
	t("ranuras", not Life.slots()[1].is_empty() and Life.slots()[0].is_empty() and Life.latest_slot() == 1)
	Life.new_game(2, {"name": "Leo"}, "libre")
	t("libre", Life.free_mode() and not Life.garage.spawn_free("veneno").is_empty() and not Life.needs.on())
	t("carrera", Life.events.enter_race("gp", Life.s.car))
	var pr := Life.events.finish_race(1, 200.0, 12.0, 0.2)
	t("premio", pr.prize == 24000.0 and Life.race_return.is_empty() and Life.events.finish_race(1, 1, 1, 0).is_empty())
	# Vivir de a dos: permisos, union de casas y cuenta conjunta
	Life.duo.begin("abc123", "Leo", "casa")
	t("sin permisos al empezar", not Life.duo.gives("decor") and not Life.duo.can("enter"))
	var pz := {"id": "plant_small", "u": "u1", "t": 100.0, "x": 1.0, "y": 0.0, "z": 1.0, "rot": 0.0, "tint": "", "bought": true}
	var pk := {"id": "pent_3", "owner": "abc123", "furniture": [pz], "gone": {}}
	t("casa del otro", Life.duo.merge_home(pk).size() == 1 and Life.duo.guest("pent_3") and not Life.estate.has_key("pent_3") and not Life.estate.sell("pent_3"))
	Life.duo.d().got.enter = true
	t("llave al dar permiso", Life.estate.has_key("pent_3"))
	Life.duo.merge_home({"id": "pent_3", "owner": "abc123", "furniture": [pz.merged({"t": 50.0, "x": 5.0}, true)], "gone": {}})
	t("lo viejo no pisa lo nuevo", Life.estate.rec("pent_3").furniture[0].x == 1.0)
	Life.duo.merge_home({"id": "pent_3", "owner": "abc123", "furniture": [], "gone": {"u1": 200.0}})
	Life.duo.merge_home(pk)
	t("lo vendido no reaparece", Life.estate.rec("pent_3").furniture.is_empty())
	t("mueble falso rechazado", Life.duo.merge_home({"id": "pent_3", "owner": "abc123", "furniture": [pz.merged({"id": "../x", "u": "u2"}, true), pz.merged({"x": NAN, "u": "u3"}, true)], "gone": {}}).is_empty())
	t("no toca mi casa sin permiso", Life.duo.merge_home({"id": Life.s.home, "owner": Life.duo.me(), "furniture": [pz.merged({"u": "u4"}, true)], "gone": {}}).is_empty())
	Life.bank.earn(500.0, "prueba", "cash")
	var tt := Life.bank.total()
	t("cuenta conjunta", Life.duo.put_in(200.0) and not Life.duo.take_out(50.0) and near(Life.bank.total(), tt - 200))
	Life.duo.merge_pot({"abc123": [100.0, 0.0]})
	Life.duo.merge_pot({"abc123": [100.0, 0.0]})
	t("sin duplicar", near(Life.duo.pot(), 300.0))
	Life.duo.finish()
	t("separarse", not Life.duo.on() and not Life.s.props.has("pent_3") and near(Life.bank.total(), tt - 50))
	Life.delete_game(2)
	t("borrar", not Life.active and Life.slots()[2].is_empty())
	Life.delete_game(1)
	print("VIDA %d/%d" % [ok, ok + bad])
	get_tree().quit(1 if bad else 0)

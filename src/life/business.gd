class_name LifeBusiness
extends RefCounted
## Negocios propios: insumos, personal, precios, mejoras y caja diaria.

func info(id: String) -> Dictionary: return Life.data.businesses[id]
func mine(id: String) -> bool: return Life.s.biz.has(id)
func rec(id: String) -> Dictionary: return Life.s.biz[id]


func buy(id: String) -> bool:
	if mine(id) or not Life.bank.pay(info(id).price, "Compra de negocio: " + info(id).name):
		return false
	Life.s.biz[id] = {"staff": int(info(id).staff), "stock": 6.0, "price": 1.0, "level": 1, "till": 0.0, "days": 0, "last": 0.0, "rep": 50.0}
	Life.gain("business", 60.0)
	Life.add_rep(6.0)
	Life.deed.emit("buy_business", {"id": id})
	Life.save_game()
	return true


func wage() -> float: return 62.0
func costs(id: String) -> float: return float(info(id).rent) + int(rec(id).staff) * wage()


## Demanda: baja si el precio es alto, sube con reputacion y mejoras; sin personal o insumos no se vende.
func demand(id: String) -> float:
	var r := rec(id)
	var need := float(info(id).staff)
	return clampf(1.9 - 0.9 * float(r.price), 0.15, 1.6) * minf(1.0, float(r.staff) / need) * (0.75 + float(r.rep) / 200.0) * (1.0 + 0.22 * (int(r.level) - 1))


func estimate(id: String) -> float:
	var g := float(info(id).income) * demand(id) * float(rec(id).price) * (1.45 if int(rec(id).staff) > 0 else 0.0)
	return g - costs(id) - supply_cost(id) * demand(id)


func supply_cost(id: String) -> float: return float(info(id).supply)


func restock(id: String, days: int) -> bool:
	if not Life.bank.pay(supply_cost(id) * days, "Insumos: " + info(id).name):
		return false
	rec(id).stock = float(rec(id).stock) + days
	return true


func hire(id: String, d: int) -> void:
	rec(id).staff = clampi(int(rec(id).staff) + d, 0, int(info(id).staff) * 2)


func set_price(id: String, v: float) -> void: rec(id).price = clampf(v, 0.6, 1.8)
func upgrade_cost(id: String) -> float: return snappedf(float(info(id).price) * 0.22 * int(rec(id).level), 10.0)


func upgrade(id: String) -> bool:
	if int(rec(id).level) >= 5 or not Life.bank.pay(upgrade_cost(id), "Mejora de " + info(id).name):
		return false
	rec(id).level = int(rec(id).level) + 1
	return true


func collect(id: String) -> float:
	var v := float(rec(id).till)
	if v == 0.0:
		return 0.0
	rec(id).till = 0.0
	if v > 0.0:
		Life.bank.earn(v, "Ganancias: " + info(id).name)
	elif not Life.bank.pay(-v, "Pérdidas: " + info(id).name):
		rec(id).till = v
		return 0.0
	return v


func sell(id: String) -> bool:
	if not mine(id):
		return false
	collect(id)
	var v := float(info(id).price) * (0.7 + 0.1 * (int(rec(id).level) - 1) + float(rec(id).rep) / 1000.0)
	Life.s.biz.erase(id)
	Life.bank.earn(v, "Venta de negocio: " + info(id).name)
	return true


func on_day(_d: int) -> void:
	for id: String in Life.s.biz:
		var r := rec(id)
		var dm := demand(id) * randf_range(0.82, 1.18)
		var sold := minf(dm, float(r.stock))
		r.stock = maxf(0.0, float(r.stock) - dm)
		var net := float(info(id).income) * 1.45 * sold * float(r.price) - costs(id)
		r.till = snappedf(float(r.till) + net, 0.01)
		r.last = net
		r.days = int(r.days) + 1
		r.rep = clampf(float(r.rep) + (2.0 if sold >= dm * 0.98 and float(r.price) <= 1.15 else -4.0), 0.0, 100.0)
		if float(r.stock) < 1.5:
			Life.message(info(id).name, "Nos quedamos casi sin insumos. Hacé un pedido desde Negocios.")

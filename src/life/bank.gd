class_name LifeBank
extends RefCounted
## Billetera, cuenta, prestamos, hipotecas, facturas y movimientos.

const LOAN_RATE := 0.09           ## interes total por cada 10 cuotas
const TERMS := [10, 20, 40]


func total() -> float: return Life.s.cash + Life.s.bank


func log_move(v: float, why: String, account: String) -> void:
	Life.s.log.push_front({"v": snappedf(v, 0.01), "why": why, "at": Life.s.minutes, "acc": account})
	if Life.s.log.size() > 120:
		Life.s.log.resize(120)
	Life.money_changed.emit(v, why)
	Life.touch()


## Paga con efectivo o tarjeta. `method`: "" elige lo que alcance.
func pay(v: float, why: String, method := "") -> bool:
	v = snappedf(v, 0.01)
	if v <= 0.0:
		return true
	var acc := method
	if acc == "":
		acc = "cash" if Life.s.cash >= v and (v < 120.0 or Life.s.bank < v) else "bank"
	if Life.s[acc] + 0.001 < v:
		if method == "" and total() >= v:       # combina ambos
			var c: float = Life.s.cash
			Life.s.cash = 0.0
			Life.s.bank -= v - c
			log_move(-v, why, "bank")
			Life.stat("spent", v)
			return true
		Life.notify("Fondos insuficientes", "%s cuesta %s y tenés %s." % [why, Life.money(v), Life.money(Life.s[acc] if method != "" else total())], "bad")
		return false
	Life.s[acc] -= v
	log_move(-v, why, acc)
	Life.stat("spent", v)
	return true


func can(v: float) -> bool: return total() + 0.001 >= v


func earn(v: float, why: String, account := "bank") -> void:
	v = snappedf(v, 0.01)
	Life.s[account] += v
	log_move(v, why, account)
	Life.stat("earned", v)


func deposit(v: float) -> bool:
	v = minf(snappedf(v, 0.01), Life.s.cash)
	if v <= 0.0:
		return false
	Life.s.cash -= v
	Life.s.bank += v
	log_move(v, "Depósito", "bank")
	if Life.s.bank >= 10000.0:
		Life.deed.emit("savings", {})
	return true


func withdraw(v: float) -> bool:
	v = snappedf(v, 0.01)
	if v <= 0.0 or Life.s.bank < v:
		return false
	Life.s.bank -= v
	Life.s.cash += v
	log_move(-v, "Extracción", "bank")
	return true


func transfer(who: String, v: float) -> bool:
	if not pay(v, "Transferencia a " + Life.data.npcs[who].name, "bank"):
		return false
	Life.social.add(who, minf(v / 20.0, 8.0), minf(v / 15.0, 10.0))
	Life.message(Life.data.npcs[who].name, "¡Me llegó la transferencia! Gracias, te debo una.")
	return true


# -------------------------------------------------- credito

func debt() -> float:
	var d := 0.0
	for l: Dictionary in Life.s.loans:
		d += float(l.quota) * (int(l.n) - int(l.paid))
	return d


func income_estimate() -> float:
	var v := 60.0
	if not Life.s.job.is_empty():
		v += Life.work.salary(Life.s.job.id)
	for b: String in Life.s.biz:
		v += Life.business.estimate(b) * 0.6
	return v


## Lo maximo que presta el banco segun ingresos y deuda.
func credit_limit() -> float:
	return maxf(0.0, snappedf(income_estimate() * 22.0 + float(Life.s.bank) * 0.8 - debt(), 100.0))


func quote(v: float, n: int, mortgage := false) -> float:
	return snappedf(v * (1.0 + (LOAN_RATE * 0.55 if mortgage else LOAN_RATE) * n / 10.0) / n, 0.01)


func take_loan(v: float, n: int) -> bool:
	if v <= 0.0 or v > credit_limit():
		Life.notify("Préstamo rechazado", "Tu límite actual es %s." % Life.money(credit_limit()), "bad")
		return false
	Life.s.loans.append({"id": Life.uid(), "kind": "Préstamo personal", "total": v, "quota": quote(v, n), "n": n, "paid": 0, "next": Life.day() + 3, "late": 0, "prop": ""})
	earn(v, "Préstamo acreditado")
	return true


func mortgage(prop: String, price: float, n := 40) -> bool:
	var down := price * 0.2
	if income_estimate() * 160.0 + total() < price:
		Life.notify("Hipoteca rechazada", "Tus ingresos no alcanzan para financiar esta propiedad.", "bad")
		return false
	if not pay(down, "Entrada de la hipoteca"):
		return false
	Life.s.loans.append({"id": Life.uid(), "kind": "Hipoteca", "total": price - down, "quota": quote(price - down, n, true), "n": n, "paid": 0, "next": Life.day() + 3, "late": 0, "prop": prop})
	return true


func pay_quota(l: Dictionary, all := false) -> bool:
	var left := int(l.n) - int(l.paid)
	var v: float = float(l.quota) * left * 0.93 if all else float(l.quota)
	if not pay(v, "Cuota: " + l.kind):
		return false
	l.paid = int(l.n) if all else int(l.paid) + 1
	l.late = 0
	l.next = Life.day() + 3
	if int(l.paid) >= int(l.n):
		Life.s.loans.erase(l)
		Life.notify(l.kind + " cancelada", "No quedan cuotas pendientes.", "good")
	return true


# -------------------------------------------------- facturas

func bill(kind: String, v: float, ref := "") -> void:
	if v <= 0.0:
		return
	Life.s.bills.append({"id": Life.uid(), "kind": kind, "v": snappedf(v, 0.01), "due": Life.day() + 6, "ref": ref, "late": false})


func pay_bill(b: Dictionary) -> bool:
	if not pay(b.v, b.kind):
		return false
	Life.s.bills.erase(b)
	return true


func on_day(d: int) -> void:
	for l: Dictionary in Life.s.loans.duplicate():
		if d >= int(l.next):
			if Life.s.bank >= l.quota:
				pay_quota(l)
			else:
				l.late = int(l.late) + 1
				l.next = d + 1
				l.quota = snappedf(float(l.quota) * 1.02, 0.01)
				Life.message("Banco Meridiano", "Tu cuota de %s está vencida: %s. Se suma un recargo del 2 %%." % [Life.money(l.quota), l.kind])
				if int(l.late) >= 8 and l.prop != "":
					Life.s.loans.erase(l)
					Life.estate.repossess(l.prop)
	for b: Dictionary in Life.s.bills:
		if d > int(b.due) and not b.late:
			b.late = true
			b.v = snappedf(float(b.v) * 1.1, 0.01)
			Life.message("Servicios", "Venció: %s (%s con recargo). Podés pagarla desde Banco." % [b.kind, Life.money(b.v)])
	if d % 7 == 0:
		Life.estate.issue_bills()
		Life.garage.issue_bills()
		if not Life.s.bills.is_empty():
			Life.message("Banco Meridiano", "Llegaron tus facturas de la semana. Vencen en 6 días.")


func overdue(kind: String) -> bool:
	for b: Dictionary in Life.s.bills:
		if b.late and Life.day() > int(b.due) + 4 and String(b.kind).begins_with(kind):
			return true
	return false

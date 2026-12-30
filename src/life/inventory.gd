class_name LifeInventory
extends RefCounted
## Objetos por contenedor. Cada pila: {id, n, exp (minuto de vencimiento o -1)}.

const NAMES := {"player": "Conmigo", "home": "Depósito"}
const SOLID := ["", ]


func item(id: String) -> Dictionary: return Life.data.items.get(id, {})


func box(c: String) -> Array:
	if not Life.s.inv.has(c):
		Life.s.inv[c] = []
	return Life.s.inv[c]


func capacity(c: String) -> float:
	if c == "player":
		return 25.0 + (15.0 if "backpack" in Life.s.look.acc else 0.0) + Life.skill("fitness") * 1.5
	if c.begins_with("trunk_"):
		var car := Life.garage.car(c.trim_prefix("trunk_"))
		return float(Life.data.vehicles[car.model].trunk) if not car.is_empty() else 0.0
	if c.begins_with("fridge_"):
		return 60.0
	return 400.0


func weight(c: String) -> float:
	var w := 0.0
	for e: Dictionary in box(c):
		w += float(item(e.id).get("weight", 0.0)) * int(e.n)
	return w


func count(c: String, id: String) -> int:
	var n := 0
	for e: Dictionary in box(c):
		if e.id == id:
			n += int(e.n)
	return n


func fits(c: String, id: String, n := 1) -> bool:
	return weight(c) + float(item(id).get("weight", 0.0)) * n <= capacity(c) + 0.001


func add(c: String, id: String, n := 1, exp := 0.0) -> bool:
	if n <= 0 or item(id).is_empty():
		return false
	if not fits(c, id, n):
		Life.notify("No entra", "%s supera la capacidad (%.0f kg)." % [item(id).name, capacity(c)], "bad")
		return false
	var e: float = exp
	if e == 0.0:
		e = Life.s.minutes + float(item(id).expiry) * 1440.0 if item(id).has("expiry") else -1.0
	for p: Dictionary in box(c):
		if p.id == id and absf(float(p.exp) - e) < 720.0:
			p.n = int(p.n) + n
			Life.touch()
			return true
	box(c).append({"id": id, "n": n, "exp": e})
	Life.touch()
	return true


func remove(c: String, id: String, n := 1) -> bool:
	if count(c, id) < n:
		return false
	var b := box(c)
	b.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.exp) < float(y.exp))
	for i in range(b.size()):
		if b[i].id == id and n > 0:
			var k := mini(n, int(b[i].n))
			b[i].n = int(b[i].n) - k
			n -= k
	Life.s.inv[c] = b.filter(func(p: Dictionary) -> bool: return int(p.n) > 0)
	Life.touch()
	return true


## Mueve una pila (o parte) entre contenedores: entra y sale en la misma operacion.
func move(from: String, to: String, index: int, n: int) -> bool:
	var b := box(from)
	if from == to or index < 0 or index >= b.size():
		return false
	var e: Dictionary = b[index]
	n = clampi(n, 1, int(e.n))
	if not add(to, e.id, n, e.exp):
		return false
	e.n = int(e.n) - n
	if int(e.n) <= 0:
		b.remove_at(index)
	return true


func split(c: String, index: int) -> bool:
	var b := box(c)
	if index >= b.size() or int(b[index].n) < 2:
		return false
	var h := int(b[index].n) / 2
	b[index].n = int(b[index].n) - h
	b.insert(index + 1, {"id": b[index].id, "n": h, "exp": b[index].exp})
	return true


func stack(c: String) -> void:
	var o := {}
	for e: Dictionary in box(c):
		var k := "%s|%d" % [e.id, int(float(e.exp) / 1440.0)]
		if o.has(k):
			o[k].n = int(o[k].n) + int(e.n)
		else:
			o[k] = e.duplicate()
	Life.s.inv[c] = o.values()


func sort(c: String, by: String) -> void:
	box(c).sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := item(a.id)
		var y := item(b.id)
		return x.name < y.name if by == "name" else float(x.weight) > float(y.weight) if by == "weight" else float(x.price) > float(y.price) if by == "price" else x.cat < y.cat)


func price(id: String) -> float:
	var it := item(id)
	var k: float = Life.s.index.food if it.cat in ["comida", "bebida", "ingrediente"] else 1.0
	return snappedf(float(it.price) * k * local() * (1.0 - Life.skill("trade") * 0.01), 0.1)


## En los pueblos todo sale menos, y en los pueblitos de montaña todavia menos.
const ALDEAS := ["ouchi", "miyama", "magome", "ine", "oze", "kamikochi", "shirakawa"]
var lugar := ""      ## donde esta el jugador (lo avisa el mundo)
func local() -> float:
	return 0.7 if lugar in ALDEAS else 0.85 if ShibuyaPlan.infos.get(lugar, {}).get("clase", "") == "pueblo" else 1.0


func sell_price(id: String) -> float:
	return snappedf(float(item(id).price) * (0.4 + Life.skill("trade") * 0.02), 0.1)


const ALCOHOL := ["beer", "wine", "sake", "highball", "umeshu"]
## Los menores no compran ni toman alcohol.
static func adult_only(id: String) -> bool:
	if not ALCOHOL.has(id) or not Look.minor():
		return false
	Life.notify("Solo para mayores", "Tu personaje tiene %d años." % Look.years(Life.s.look), "warn")
	return true


func buy(id: String, n := 1, to := "player", method := "") -> bool:
	if adult_only(id):
		return false
	if not fits(to, id, n):
		Life.notify("No entra", "Dejá algo o usá el baúl.", "bad")
		return false
	if not Life.bank.pay(price(id) * n, item(id).name + (" ×%d" % n if n > 1 else ""), method):
		return false
	add(to, id, n)
	Life.gain("trade", 0.4 * n)
	if item(id).cat in ["comida", "bebida", "ingrediente"]:
		Life.deed.emit("buy_food", {})
	Life.deed.emit("buy", {"id": id})
	return true


func sell(c: String, index: int, n: int) -> bool:
	var b := box(c)
	if index >= b.size() or item(b[index].id).get("quest", false):
		return false
	n = clampi(n, 1, int(b[index].n))
	var id: String = b[index].id
	b[index].n = int(b[index].n) - n
	if int(b[index].n) <= 0:
		b.remove_at(index)
	Life.bank.earn(sell_price(id) * n, "Venta: " + item(id).name, "cash")
	Life.gain("trade", 1.0)
	return true


func spoiled(e: Dictionary) -> bool:
	return float(e.exp) > 0.0 and Life.s.minutes > float(e.exp)


## Usa o consume un objeto. Devuelve la animacion a mostrar ("" si no se pudo).
func use(c: String, index: int) -> String:
	var b := box(c)
	if index < 0 or index >= b.size():
		return ""
	var e: Dictionary = b[index]
	var it := item(e.id)
	if adult_only(e.id):
		return ""
	var bad := spoiled(e)
	var anim := ""
	if it.cat in ["comida", "bebida", "ingrediente"]:
		Life.needs.apply(it, 0.3 if bad else 1.0)
		if bad:
			Life.needs.add("health", -12.0)
			Life.notify("Estaba en mal estado", "Perdiste algo de salud.", "warn")
		anim = "sip" if it.cat == "bebida" else "eat"
		Life.deed.emit("consume", {"id": e.id, "drink": it.cat == "bebida"})
	elif it.has("health"):
		Life.needs.apply(it)
		anim = "work_mid"
	elif it.has("stress"):
		Life.needs.apply(it)
		anim = "sit_relax" if e.id == "book" else "idle2"
		if e.id == "book":
			Life.gain("business", 6.0)
	elif it.has("liters"):
		if not Life.garage.pour_can(float(it.liters)):
			return ""
		anim = "fix"
	elif it.has("repair"):
		if not Life.garage.field_repair(float(it.repair)):
			return ""
		anim = "fix"
	elif it.has("tyres"):
		if not Life.garage.field_tyres():
			return ""
		anim = "fix"
	else:
		Life.notify(it.name, "Se usa en su lugar (mascota, cocina, regalo o taller).")
		return ""
	Life.advance(float(it.get("minutes", 2)))
	if not it.get("keep", false):
		e.n = int(e.n) - 1
		if int(e.n) <= 0:
			b.erase(e)
	Life.touch()
	return anim


# -------------------------------------------------- cocina

func pantry() -> Array:
	return ["player", "fridge_" + String(Life.s.inside)]


func have(id: String) -> int:
	var n := 0
	for c: String in pantry():
		n += count(c, id)
	return n


func can_cook(r: String) -> bool:
	var need: Dictionary = Life.data.recipes[r].need
	for k: String in need:
		if have(k) < int(need[k]):
			return false
	return Life.skill("cooking") >= int(Life.data.recipes[r].level)


## `quality` 0-1 viene del minijuego de cocina.
func cook(r: String, quality: float) -> String:
	if not can_cook(r):
		return ""
	var rec: Dictionary = Life.data.recipes[r]
	for k: String in rec.need:
		var n := int(rec.need[k])
		for c: String in pantry():
			var t := mini(n, count(c, k))
			if t > 0:
				remove(c, k, t)
				n -= t
	Life.advance(float(rec.minutes) * (1.0 - Life.skill("cooking") * 0.03))
	var out := r if quality > 0.22 else "d_burnt"
	add("player", out, int(rec.get("yields", 1)))
	Life.gain("cooking", 8.0 + 14.0 * quality)
	Life.deed.emit("cook", {"id": out})
	return out


func on_day() -> void:
	for c: String in Life.s.inv:
		var keep := []
		for e: Dictionary in box(c):
			if float(e.exp) > 0.0 and Life.s.minutes > float(e.exp) + 5.0 * 1440.0:
				continue
			keep.append(e)
		Life.s.inv[c] = keep


# -------------------------------------------------- ropa

## Ropa que ya viene en el placard, para que nunca este vacio.
const BASICS := ["m_0", "m_3", "m_4", "f_0", "f_2", "f_3", "top_0", "top_1", "top_3", "bottom_0", "bottom_1", "bottom_3", "shoes_0", "shoes_1"]


func owns_clothes(id: String) -> bool: return id in Life.s.clothes or id in BASICS


func buy_clothes(id: String) -> bool:
	var c: Dictionary = Life.data.clothes[id]
	if owns_clothes(id) or not Life.bank.pay(c.price, c.name):
		return false
	Life.s.clothes.append(id)
	Life.gain("style", 6.0)
	wear(id)
	return true


func wearing(id: String) -> bool:
	var c: Dictionary = Life.data.clothes[id]
	match String(c.slot):
		"outfit": return Life.s.look.outfit == c.outfit and (Life.s.look.get("a_body", "") == c.cuerpo and Life.s.look.get("a_de", "") == c.outfit if c.has("cuerpo") else not Look.ROPA.has(Look.anime(Life.s.look).body))
		"acc": return c.acc in Life.s.look.acc
	return String(Life.s.look.get(c.slot, "")).trim_prefix("#") == String(c.color).trim_prefix("#")


func wear(id: String) -> void:
	var c: Dictionary = Life.data.clothes[id]
	match String(c.slot):
		"outfit":
			Life.s.look.outfit = c.outfit
			Life.s.look.erase("a_de")
			if c.has("cuerpo"):      # con modelo propio: el resto del aspecto no cambia
				Life.s.look.a_body = c.cuerpo
				Life.s.look.a_de = c.outfit
			for k in ["top", "bottom", "shoes"]:
				Life.s.look[k] = ""
		"acc":
			var a: Array = Life.s.look.acc
			if c.acc in a:
				a.erase(c.acc)
			else:
				for g in [["cap", "beanie", "headphones"], ["glasses", "visor"]]:
					if c.acc in g:
						for x: String in g:
							a.erase(x)
				a.append(c.acc)
		_:
			Life.s.look[c.slot] = "" if wearing(id) else String(c.color).trim_prefix("#")
	Life.look_changed.emit()
	Life.touch()


func undress() -> void:      # vuelve al color original de la prenda
	for k in ["top", "bottom", "shoes"]:
		Life.s.look[k] = ""
	Life.look_changed.emit()

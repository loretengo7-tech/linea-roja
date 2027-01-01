class_name LifeRuedas
extends RefCounted
## Rueda Libre, la pagina para comprar y vender autos y motos: los 0 km de las concesionarias, los avisos de la gente y los propios.

const POR_TANDA := 10
const ENVIO := 35.0


func rec() -> Dictionary:
	if not Life.s.get("ruedas") is Dictionary:
		Life.s["ruedas"] = {"d": -1, "avisos": []}
	return Life.s.ruedas


func book() -> Dictionary: return Life.data.ruedas
static func es_moto(m: String) -> bool: return Life.data.vehicles[m].get("moto", false)
static func foto(m: String) -> String: return "res://assets/red/v_%s.webp" % m


## Los 0 km, del mas barato al mas caro. `cual`: "", "auto" o "moto".
func nuevos(cual := "") -> Array:
	var o: Array = Life.data.vehicles.keys().filter(func(m: String) -> bool:
		return m != "_fuel" and Life.data.vehicles[m].get("shop", "") in ["dealer_new", "dealer_lux"] and (cual == "" or es_moto(m) == (cual == "moto")))
	o.sort_custom(func(a: String, b: String) -> bool: return Life.garage.price(a) < Life.garage.price(b))
	return o


## Los avisos de la gente cambian cada dos dias.
func avisos() -> Array:
	var r := rec()
	var tanda := Life.day() / 2
	if int(r.d) == tanda:
		return r.avisos
	var g := RandomNumberGenerator.new()
	g.seed = hash([Life.s.seed, tanda, "ruedas"])
	var gente: Array = Life.data.red.cuentas.keys().filter(func(x: String) -> bool: return Life.red.existe(x) and not Life.red.cuenta(x).get("of", false))
	var autos: Array = nuevos("auto").filter(func(m: String) -> bool: return Life.garage.spec(m).shop == "dealer_new")
	var motos := nuevos("moto")
	r.d = tanda
	r.avisos = []
	for i in POR_TANDA:
		var de: Array = autos if i % 2 == 0 else motos
		var m: String = de[g.randi() % de.size()]
		var q := g.randf_range(0.38, 0.95)
		var km := roundf(g.randf_range(90000, 210000) * (1.0 if not es_moto(m) else 0.35) if q < 0.55 else g.randf_range(4000, 80000) * (1.0 if not es_moto(m) else 0.4))
		var f: Array = book().frases["mal" if q < 0.55 else "bien" if q > 0.8 else "medio"]
		r.avisos.append({"id": Life.uid(), "model": m, "q": q, "km": km, "price": snappedf(float(Life.garage.spec(m).price) * Life.s.index.cars * (0.20 + 0.58 * q * q) * g.randf_range(0.86, 1.12), 50.0), "de": gente[g.randi() % gente.size()], "t": f[g.randi() % f.size()], "baja": -1.0})
	return r.avisos


## Pedir rebaja: una vez por aviso. Devuelve si acepto.
func regatear(a: Dictionary) -> bool:
	if float(a.baja) >= 0.0:
		return false
	var si := randf() < 0.45 + Life.skill("trade") * 0.02 + (0.2 if float(a.q) < 0.55 else 0.0)
	a.baja = 0.08 if si else 0.0
	if si:
		a.price = snappedf(float(a.price) * 0.92, 10.0)
		Life.gain("trade", 6.0)
	Life.touch()
	return si


func comprar(a: Dictionary) -> Dictionary:
	if not a in rec().avisos or not Life.bank.pay(float(a.price) + ENVIO, "Rueda Libre: " + VehicleRegistry.config(a.model).display_name):
		return {}
	rec().avisos.erase(a)
	var c := Life.garage.make(a.model, a.q, a.km)
	c.price = a.price
	c["was"] = float(a.q)
	return Life.garage._own(c, book().color.get(a.model, ""))


# ---------------------------------------------------------------- vender

func publicar(c: Dictionary) -> void:
	c["aviso"] = {"at": Life.s.minutes, "no": 0}
	Life.touch()


func bajar(c: Dictionary) -> void:
	c.erase("aviso")
	Life.touch()


## La oferta que hay ahora: la primera llega en dos horas, y si se rechaza viene otra. Despues de cuatro nadie mas pregunta.
func oferta(c: Dictionary) -> Dictionary:
	if not c.has("aviso") or int(c.aviso.no) >= 4 or Life.s.minutes - float(c.aviso.at) < 120.0:
		return {}
	var g := RandomNumberGenerator.new()
	g.seed = hash([Life.s.seed, int(c.uid), int(c.aviso.no), int(c.aviso.at)])
	var gente: Array = Life.data.red.cuentas.keys().filter(func(x: String) -> bool: return Life.red.existe(x) and not Life.red.cuenta(x).get("of", false))
	return {"de": gente[g.randi() % gente.size()], "price": snappedf(Life.garage.value(c) * g.randf_range(0.92, 1.18), 10.0), "t": book().ofertas[g.randi() % book().ofertas.size()]}


func rechazar(c: Dictionary) -> void:
	c.aviso.no = int(c.aviso.no) + 1
	c.aviso.at = Life.s.minutes
	Life.touch()


## Cuantas ofertas esperan respuesta: el numero en el icono.
func esperan() -> int: return Life.s.cars.filter(func(c: Dictionary) -> bool: return not oferta(c).is_empty()).size()

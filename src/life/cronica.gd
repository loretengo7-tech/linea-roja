class_name Cronica
extends RefCounted
## Las noticias de verdad: solo lo que paso o esta pasando en la partida, con su lugar y su hora. Lo que sale del reloj (apagones, trenes, vuelos,
## obras) se calcula en el momento y deja de anunciarse cuando termina; lo que hizo alguien se anota aca y dura un dia y medio.

const DURA := 2160.0                   ## minutos
const TOPE := 12


static func lista() -> Array: return Life.s.get_or_add("cronica", [])


## Se anota algo que acaba de pasar. `clave`: si ya hay una con la misma, la reemplaza.
static func anota(volanta: String, texto: String, clave := "") -> void:
	if not Life.active: return
	var l := lista()
	if clave != "":
		for i in range(l.size() - 1, -1, -1):
			if l[i].get("k", "") == clave: l.remove_at(i)
	l.push_front({"m": Life.s.minutes, "v": volanta, "t": texto, "k": clave})
	if l.size() > TOPE: l.resize(TOPE)
	Life.touch()


## [volanta, texto, sigue pasando], primero lo que esta pasando.
static func hechos() -> Array:
	var o := []
	if not Life.active: return o
	var m: float = Life.s.minutes
	ShibuyaPlan.ensure()
	var va: Array[String] = []; var vuelve: Array[String] = []
	for id: String in ShibuyaPlan.infos:
		var n: String = ShibuyaPlan.infos[id].name
		if Life.corte(id).x > 0.03:
			va.append(n)
		else:
			for h in [30.0, 90.0, 150.0]:
				if Life.corte(id, m - h).x > 0.03:
					vuelve.append(n)
					break
		for i in Obras.sitios(id).size():
			var d := Life.day() - Life.START_DAY
			var e := Obras.etapa(i, d)
			if e != Obras.etapa(i, d - 1) and e in [Obras.CIMIENTOS, Obras.CASA]:
				o.append(["OBRAS", ("%s: empieza la construcción de una casa" if e == Obras.CIMIENTOS else "%s: terminaron la casa nueva y ya sacaron las vallas") % n, e == Obras.CIMIENTOS])
	if not va.is_empty(): o.push_front(["APAGÓN", "Cayó un rayo: parte de %s está sin luz" % junta(va), true])
	if not vuelve.is_empty(): o.append(["VOLVIÓ LA LUZ", "Ya hay electricidad en %s" % junta(vuelve), false])
	var tarde := int(TrainRide.demora())
	if tarde > 0:
		o.append(["TRENES", "Las líneas corren con unos %d minutos de demora por el tifón" % tarde, true])
	if Life.tifon() > 0.2:
		o.append(["AEROPUERTOS", "No sale ningún vuelo hasta que pase el tifón", true])
	if Life.cierran_por_tifon():
		o.append(["COMERCIOS", "Los negocios bajaron la persiana: abren solo los de 24 horas", true])
	for e: Dictionary in lista():
		if m - float(e.m) < DURA and m >= float(e.m):
			o.append([e.v, "%s (%s)" % [e.t, hace(m - float(e.m))], false])
	var orden := func(a: Array, b: Array) -> bool: return a[2] and not b[2]
	o.sort_custom(orden)
	return o


## "Kioto, Nagoya y otros 3 lugares"
static func junta(l: Array[String]) -> String:
	if l.size() == 1: return l[0]
	if l.size() == 2: return l[0] + (" e " if l[1][0] in ["I", "Í"] or l[1].begins_with("Hi") else " y ") + l[1]
	return "%s, %s y %s" % [l[0], l[1], l[2] if l.size() == 3 else "otros %d lugares" % (l.size() - 2)]


static func hace(d: float) -> String:
	return "recién" if d < 20.0 else "hace %d min" % (int(d / 10.0) * 10) if d < 60.0 else "hace una hora" if d < 120.0 else "hace %d horas" % int(d / 60.0) if d < 1440.0 else "ayer"

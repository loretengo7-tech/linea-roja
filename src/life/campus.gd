class_name LifeCampus
extends RefCounted
## Vida escolar: horario, asistencia, notas por materia, examenes de los viernes, compañeros y club.
## Los datos viven en Life.s.campus; una partida vieja lo crea al consultarlo.

const AT := "school_0"
const START := 8.5
## [desde, hasta, que pasa]
const DAY := [[7.5, 8.5, "arrive"], [8.5, 10.0, "class"], [10.0, 10.333, "break"], [10.333, 11.833, "class"], [11.833, 12.667, "lunch"], [12.667, 14.167, "class"], [14.167, 16.0, "club"], [16.0, 16.8, "leave"]]
const NAMES := {"arrive": "Entrada", "class": "Clase", "break": "Recreo", "lunch": "Almuerzo", "club": "Clubes", "leave": "Salida", "fiesta": "Día de fiesta", "": "Fuera de horario"}
## Las fechas del año escolar japones: [mes (0 = enero), dia] -> [cual, nombre, cartel, que se dice]
const FIESTAS := {
	[2, 20]: ["graduacion", "Graduación", "卒業式", "Se despide el último curso. Hay fotos en la puerta."],
	[3, 8]: ["ingreso", "Ceremonia de ingreso", "入学式", "Empieza el año escolar. Hay fotos en la puerta."],
	[5, 6]: ["deportes", "Festival deportivo", "大運動会", "Rojos contra blancos. Se puede correr."],
	[9, 12]: ["deportes", "Festival deportivo", "大運動会", "Rojos contra blancos. Se puede correr."],
	[10, 3]: ["cultura", "Festival cultural", "文化祭", "Los cursos ponen puestos de comida y juegos."],
}
const FIESTA_H := [9.0, 15.0]


## Lo que se festeja ese dia, [] si nada.
static func fiesta(day := -1) -> Array:
	var f := Life.date(day)
	return FIESTAS.get([int(f.month), int(f.day)], [])
const FEE := 180.0


func d() -> Dictionary:
	if not Life.s.has("campus"):
		Life.s["campus"] = {"on": false, "marks": {}, "n": {}, "done": [], "went": 0, "missed": 0, "pals": {}, "club": "", "days": 0, "last": -1, "late": 0, "skipped": []}
	return Life.s.campus


func enrolled() -> bool: return d().on


## Escuela donde uno esta anotado (la de Ciudad Neon o la de un pueblito).
func at() -> String:
	var v: String = d().get("at", AT)
	return v if CityPlan.venues.has(v) else AT


## La que corresponde a un lugar: la propia si uno ya cursa, y si no la mas cercana.
func near(p: Vector3) -> String:
	if enrolled():
		return at()
	var best := AT
	for id: String in schools():
		if CityPlan.venues[id].front.distance_squared_to(p) < CityPlan.venues[best].front.distance_squared_to(p):
			best = id
	return best


static func schools() -> Array: return CityPlan.venues.keys().filter(func(k: String) -> bool: return CityPlan.venues[k].type == "school")
func school_day(day := -1) -> bool: return (Life.day() if day < 0 else day) % 7 < 5 and fiesta(day).is_empty()


func level() -> String:
	var y := Look.years(Life.s.look)
	return "Secundaria 中学" if y < 15 else "Preparatoria 高校" if y < 18 else "Universidad 大学"


## Momento del dia escolar: {kind, i (numero de clase 0-2), from, to}.
func now(h := -1.0) -> Dictionary:
	h = Life.hour() if h < 0.0 else h
	if not fiesta().is_empty():      # se entra mas tarde, no hay clases y se sale temprano
		for e: Array in [[8.0, FIESTA_H[0], "arrive"], [FIESTA_H[0], FIESTA_H[1], "fiesta"], [FIESTA_H[1], 16.0, "leave"]]:
			if h >= e[0] and h < e[1]:
				return {"kind": e[2], "i": -1, "from": e[0], "to": e[1]}
		return {"kind": "", "i": -1, "from": 0.0, "to": 24.0}
	if not school_day():
		return {"kind": "", "i": -1, "from": 0.0, "to": 24.0}
	var n := -1
	for e: Array in DAY:
		if e[2] == "class":
			n += 1
		if h >= e[0] and h < e[1]:
			return {"kind": e[2], "i": n if e[2] == "class" else -1, "from": e[0], "to": e[1]}
	return {"kind": "", "i": -1, "from": 0.0, "to": 24.0}


func subject(i: int, day := -1) -> String:
	return Life.data.campus.week[clampi((Life.day() if day < 0 else day) % 7, 0, 4)][clampi(i, 0, 2)]


func exam() -> bool: return Life.weekday() == 4


func enroll(where := AT) -> bool:
	if Look.years(Life.s.look) >= 18 and not Life.bank.pay(FEE, "Matrícula"):
		return false
	d().on = true
	d()["at"] = where
	d().last = Life.day()
	Life.notify("¡Inscripción lista!", "Clases de lunes a viernes, 8:30. El horario está en la app Escuela.", "good")
	Life.message(CityPlan.venues[at()].name, "Te damos la bienvenida a %s. Entrada 8:30, almuerzo 11:50, clubes desde las 14:10. ¡Nos vemos!" % level())
	return true


func quit() -> void:
	d().on = false
	Life.notify("Dejaste la escuela", "Podés volver a anotarte cuando quieras; tus notas quedan guardadas.")


func attended(i: int) -> bool: return d().done.has(Life.day() * 10 + i)


func average() -> float:
	var t := 0.0
	var m: Dictionary = d().marks
	for k: String in m:
		t += float(m[k])
	return t / m.size() if m.size() else 0.0


## Guarda la nota de una clase o examen (0 a 10). Los examenes pesan el triple.
func mark(k: String, v: float, i: int, test: bool) -> void:
	var c := d()
	c.done.append(Life.day() * 10 + i)
	while c.done.size() > 40:
		c.done.pop_front()
	c.went = int(c.went) + 1
	var n := float(c.n.get(k, 0.0))
	var w := 3.0 if test else 1.0
	c.marks[k] = snappedf((float(c.marks.get(k, 0.0)) * minf(n, 9.0) + v * w) / (minf(n, 9.0) + w), 0.01)
	c.n[k] = n + w
	Life.gain(Life.data.campus.subjects[k].skill, 6.0 + v * (2.4 if test else 1.6))
	Life.deed.emit("study", {"skill": Life.data.campus.subjects[k].skill})


func pal(id: String) -> float: return float(d().pals.get(id, 0.0))


func befriend(id: String, v: float) -> void:
	var was := pal(id)
	d().pals[id] = clampf(was + v, 0.0, 100.0)
	if was < 50.0 and pal(id) >= 50.0:
		var p: Dictionary = Life.data.campus.pals.filter(func(q: Dictionary) -> bool: return q.id == id)[0]
		Life.notify("Amistad nueva", "%s ahora te cuenta entre sus amistades." % p.name, "good")
		Life.message(p.name, "¡Gracias por estar! Si algún día faltás, te paso los apuntes.")


## Al terminar el dia: faltas, boletin de los viernes y beca.
func on_day(new_day: int) -> void:
	for e: Array in [[new_day + 1, "Mañana"], [new_day, "Hoy"]]:
		var f := fiesta(e[0])
		if not f.is_empty():
			Life.message("Secretaría 事務室", "%s: %s %s, de 9 a 15. %s No hay clases." % [e[1], f[1], f[2], f[3]])
	if not enrolled():
		return
	var c := d()
	var y := new_day - 1
	if y < 0 or not school_day(y) or y <= int(c.last):
		return
	c.days = int(c.days) + 1
	var got := 0
	for i in 3:
		if c.done.has(y * 10 + i):
			got += 1
		elif c.skipped.size() < 12:
			c.skipped.append(subject(i, y))
	if got == 0:
		c.missed = int(c.missed) + 1
		var helper := ""
		for p: Dictionary in Life.data.campus.pals:
			if pal(p.id) >= 50.0:
				helper = p.name
		Life.message("Preceptoría", "Ayer no te vimos en clase. Faltas: %d.%s" % [c.missed, " %s dejó apuntes para vos." % helper if helper != "" else ""])
		if int(c.missed) % 5 == 0 and not Life.free_mode():
			Life.add_rep(-3.0)
	if y % 7 == 4:
		var a := average()
		var pay := 0.0
		if a >= 8.5 and int(c.missed) < 3:
			pay = 160.0
		elif a >= 7.0:
			pay = 70.0
		if pay > 0.0:
			Life.bank.earn(pay, "Beca por promedio")
		Life.message("Boletín semanal", "Promedio %.1f · faltas %d.%s" % [a, c.missed, " Beca acreditada: %s." % Life.money(pay) if pay > 0.0 else " Con 7 o más hay beca."])
		c.missed = maxi(0, int(c.missed) - 1)

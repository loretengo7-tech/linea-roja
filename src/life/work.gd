class_name LifeWork
extends RefCounted
## Contratos, turnos, sueldos y ascensos. La parte jugable (objetivos en el mundo) esta en world/job_runner.gd.

var shift: Dictionary = {}       ## {id, score, done, total, started}


func info(id: String) -> Dictionary: return Life.data.jobs[id]


func rec(id: String) -> Dictionary:
	if not Life.s.jobs.has(id):
		Life.s.jobs[id] = {"level": 1, "xp": 0.0, "shifts": 0, "rep": 50.0}
	return Life.s.jobs[id]


func hours(id: String) -> String:
	var h: Array = info(id).hours
	return "las 24 h" if int(h[1]) - int(h[0]) >= 24 else "%02d a %02d h" % [int(h[0]), int(h[1]) % 24]


func level(id: String) -> int: return int(Life.s.jobs[id].level) if Life.s.jobs.has(id) else 1
func salary(id: String) -> float: return snappedf(float(info(id).pay) * (1.0 + 0.16 * (level(id) - 1)), 1.0)
func rank(id: String) -> String: return ["Aprendiz", "Junior", "Titular", "Senior", "Encargad@", "Jefe/a de turno"][clampi(level(id) - 1, 0, 5)]


func missing(id: String) -> String:
	var o := []
	for k: String in info(id).req:
		if Life.skill(k) < int(info(id).req[k]):
			o.append("%s %d" % [Life.data.skills[k], int(info(id).req[k])])
	return ", ".join(o)


func apply(id: String) -> bool:
	var m := missing(id)
	if m != "" and not Life.free_mode():
		Life.notify("No te tomaron", "Falta: %s." % m, "bad")
		return false
	Life.s.job = {"id": id, "since": Life.day()}
	rec(id)
	Life.message(info(id).company, "¡Contratad@! Puesto: %s. Horario %02d a %02d h, %s por turno. Presentate en el lugar de trabajo." % [info(id).name, int(info(id).hours[0]), int(info(id).hours[1]) % 24, Life.money(salary(id))])
	Life.deed.emit("get_job", {"id": id})
	return true


func quit() -> void:
	Life.s.job = {}


func in_hours(id: String) -> bool:
	var h: Array = info(id).hours
	return Life.hour() >= float(h[0]) and Life.hour() < float(h[1]) or Life.hour() + 24.0 < float(h[1])      # turnos que cruzan la medianoche


func start(id: String) -> bool:
	if not shift.is_empty():
		return false
	if not in_hours(id):
		Life.notify("Fuera de horario", "El turno es de %02d a %02d h." % [int(info(id).hours[0]), int(info(id).hours[1]) % 24], "bad")
		return false
	if Life.needs.on() and (Life.needs.v("energy") < 8.0 or Life.needs.v("health") < 15.0):
		Life.notify("No estás en condiciones", "Descansá o comé antes de trabajar.", "bad")
		return false
	shift = {"id": id, "score": 0.0, "done": 0, "total": 1, "started": Life.s.minutes, "tips": 0.0}
	return true


## Cobra segun desempeno (0-1). Devuelve el detalle.
func finish(score: float, tips := 0.0) -> Dictionary:
	var id: String = shift.id
	var r := rec(id)
	score = clampf(score, 0.0, 1.0)
	var pay := snappedf(salary(id) * (0.45 + 0.55 * score) + tips, 0.01)
	shift = {}
	Life.bank.earn(pay, "Sueldo: " + info(id).name)
	r.shifts = int(r.shifts) + 1
	r.xp = float(r.xp) + float(info(id).xp) * (0.5 + score)
	r.rep = clampf(float(r.rep) + (score - 0.45) * 14.0, 0.0, 100.0)
	var up := false
	while int(r.level) < 6 and float(r.xp) >= 45.0 * int(r.level):
		r.xp = float(r.xp) - 45.0 * int(r.level)
		r.level = int(r.level) + 1
		up = true
	Life.gain("work", 10.0 + 10.0 * score)
	var k: String = {"courier": "driving", "taxi": "driving", "bus": "driving", "trucker": "driving", "mechanic": "mechanics", "gas": "mechanics", "office": "business", "realtor": "business", "cashier": "trade", "waiter": "cooking", "gardener": "fitness", "racer": "racing"}.get(id, info(id).get("skill", "work"))
	Life.gain(k, 8.0 + 14.0 * score)
	Life.add_rep(0.5 + score)
	Life.needs.add("energy", -14.0)
	Life.needs.add("stress", 9.0 - 6.0 * score)
	Life.advance(90.0)
	Life.stat("shifts")
	Life.deed.emit("shift", {"id": id, "score": score})
	if up:
		Life.message(info(id).company, "¡Ascenso! Ahora sos %s y cobrás %s por turno." % [rank(id), Life.money(salary(id))])
	Life.save_game()
	return {"pay": pay, "score": score, "level": int(r.level), "up": up, "xp": r.xp, "next": 45.0 * int(r.level)}


func cancel() -> void:
	if shift.is_empty():
		return
	rec(shift.id).rep = maxf(0.0, float(rec(shift.id).rep) - 8.0)
	shift = {}


func on_hour(h: int) -> void:
	if not Life.s.job.is_empty() and shift.is_empty() and h == int(info(Life.s.job.id).hours[0]):
		Life.notify("Turno disponible", "%s abre su turno de hoy." % info(Life.s.job.id).company)

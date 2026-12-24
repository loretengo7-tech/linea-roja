class_name LifeStory
extends RefCounted
## La historia de la noche roja: capitulos, reparto y avance guardado. El texto vive en data/life/story.json; lo que pasa en el
## mundo lo hace StoryRun.

signal changed

const EMPTY := {"id": "", "st": 0, "done": [], "red": false}


func rec() -> Dictionary:
	if not Life.s.get("story") is Dictionary:
		Life.s["story"] = EMPTY.duplicate(true)
	return Life.s.story


func book() -> Dictionary: return Life.data.story
func chapters() -> Array: return book().chapters
func side() -> Array: return book().side
func cast(who: String) -> Dictionary: return book().cast.get(who, {})
func done(id: String) -> bool: return id in rec().done


func find(id: String) -> Dictionary:
	for c: Dictionary in chapters() + side():
		if c.id == id:
			return c
	return {}


## Capitulo que sigue, o vacio si ya se termino la historia.
func next() -> Dictionary:
	for c: Dictionary in chapters():
		if not done(c.id):
			return c
	return {}


func open(c: Dictionary) -> bool:
	if c.has("n"):
		var i := chapters().find(c)
		return i == 0 or done(chapters()[i - 1].id) or done(c.id)
	return done(c.get("after", chapters()[0].id)) or done(c.id) or done({"e8": "c7", "e10": "c8"}.get(c.get("after", ""), "c1"))      # quien jugo la primera historia las conserva


## Se termino alguna de las dos historias: el cielo rojo queda para usar cuando se quiera.
func over() -> bool: return done("e10") or done("c8")


## Lo que se puede empezar ahora: el capitulo que sigue y las cronicas abiertas sin hacer.
func offers() -> Array:
	var o := []
	var n := next()
	if not n.is_empty():
		o.append(n)
	for c: Dictionary in side():
		if open(c) and not done(c.id):
			o.append(c)
	return o


func finish(c: Dictionary, first: bool) -> void:
	var r := rec()
	if first:
		r.done.append(c.id)
		Life.bank.earn(float(c.reward), "Historia: " + c.name)
		Life.add_rep(float(c.rep))
	r.id = ""
	r.st = 0
	Life.deed.emit("story", {"id": c.id})
	Life.touch()
	changed.emit()


# ---------------------------------------------------------------- lugares

## Lugar del mundo a partir de su clave:
## v:local · t:barrio:rubro · y:barrio:puesto · k:barrio (punto de encuentro) · m:barrio:accion de un monumento · w:barrio:x:z ·
## c:x:z (ciudad) · i:x:z (isla).
static func place(key: String) -> Vector3:
	var k := key.split(":")
	match k[0]:
		"v":
			var v: Dictionary = CityPlan.venues[k[1]]
			return v.out + _face(v) * 1.4 + Vector3.UP * 0.14
		"t":
			for id: String in CityPlan.venues:
				var v: Dictionary = CityPlan.venues[id]
				if v.get("zone", "") == k[1] and v.raw.tema == k[2]:
					return v.out + _face(v) * 0.8
		"y":
			var w: Ward = ShibuyaPlan.wards[k[1]]
			var y: Array = w.data.yatai[int(k[2])]
			return w.at(float(y[0]) + cos(y[2]) * 1.9, float(y[1]) + sin(y[2]) * 1.9, 0.14)
		"k":
			var w: Ward = ShibuyaPlan.wards[k[1]]
			return w.at(w.info.meet.x, w.info.meet.z, 0.14)
		"m":
			var w: Ward = ShibuyaPlan.wards[k[1]]
			for q: Array in ShibMarks.spots(w):
				if q[2] == k[2]:
					return q[0] - Vector3.UP * 1.05
		"w":
			var w: Ward = ShibuyaPlan.wards[k[1]]
			return w.at(float(k[2]), float(k[3]), 0.14)
		"c": return Vector3(float(k[1]), 0.14, float(k[2]))
		"i": return Vector3(float(k[1]), ViaPlan.IY + 0.02, float(k[2]))
	push_error("Lugar de la historia desconocido: " + key)
	return Vector3.ZERO


## Hacia la calle.
static func _face(v: Dictionary) -> Vector3: return Vector3(-sin(v.yaw), 0, -cos(v.yaw))


## Hacia donde mira alguien parado ahi (de espaldas al local); vacio si el lugar no tiene frente.
static func facing(key: String) -> Vector3:
	var k := key.split(":")
	var v: Dictionary = {}
	if k[0] == "v":
		v = CityPlan.venues[k[1]]
	elif k[0] == "t":
		for id: String in CityPlan.venues:
			if CityPlan.venues[id].get("zone", "") == k[1] and CityPlan.venues[id].raw.tema == k[2]:
				v = CityPlan.venues[id]
				break
	if v.is_empty():
		return Vector3.ZERO
	return _face(v)

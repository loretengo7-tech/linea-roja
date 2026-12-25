class_name LifeStory
extends RefCounted
## «Las luces de Akari»: 32 episodios, uno por lugar. Episodios, reparto, lo que se eligio, las fotos y el avance guardado.
## El texto se escribe en tools/historia/*.txt y tools/historia.py lo pasa a data/life/story.json; lo que pasa en el mundo lo hace StoryRun.

signal changed

const EMPTY := {"v": 2, "id": "", "st": 0, "done": [], "red": false, "marcas": [], "fotos": [], "llamada": false}
const PRECIO := 25                ## desde este episodio las fotos se empiezan a borrar


## Las partidas de antes traen el avance de la historia vieja: se empieza la nueva, y lo ganado queda.
func rec() -> Dictionary:
	if not Life.s.get("story") is Dictionary or int(Life.s.story.get("v", 1)) != 2:
		Life.s["story"] = EMPTY.duplicate(true)
	return Life.s.story


func book() -> Dictionary: return Life.data.story
func chapters() -> Array: return book().chapters
func side() -> Array: return book().side
func cast(who: String) -> Dictionary: return book().cast.get(who, {})
func done(id: String) -> bool: return id in rec().done
func marca(m: String) -> bool: return m in rec().marcas


func marcar(m: String) -> void:
	if not marca(m):
		rec().marcas.append(m)
		Life.touch()


func find(id: String) -> Dictionary:
	for c: Dictionary in chapters() + side():
		if c.id == id:
			return c
	return {}


## Episodio que sigue, o vacio si ya se termino la historia.
func next() -> Dictionary:
	for c: Dictionary in chapters():
		if not done(c.id):
			return c
	return {}


func open(c: Dictionary) -> bool:
	if c.has("n"):
		var i := chapters().find(c)
		return i == 0 or done(chapters()[i - 1].id) or done(c.id)
	return done(c.get("after", chapters()[0].id)) or done(c.id)


## Se termino la historia: Akari se queda, y la noche roja se puede volver a ver.
func over() -> bool: return done(chapters()[-1].id)


## Cuanto se borro una foto: 0 nitida, 1 ya no se ve quien estaba. Al terminar vuelven todas.
func borrosa(n: int) -> float:
	if over():
		return 0.0
	var k := rec().done.size() as int
	return clampf((k - 6 - n * 0.75) / 9.0, 0.0, 1.0) if k >= 8 else 0.0


## Lo que se puede empezar ahora: el episodio que sigue y las cronicas abiertas sin hacer.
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
## v:local · t:barrio:rubro · y:barrio:puesto · k:barrio (punto de encuentro) · m:barrio:accion de un monumento[:cual] · w:barrio:x:z ·
## p:barrio:metros:grados (vereda a la que se llega caminando desde el encuentro) · s:sitio famoso[:accion] · c:x:z (ciudad) · i:x:z (isla).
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
			var cual := int(k[3]) if k.size() > 3 else 0
			for q: Array in ShibMarks.spots(w):
				if q[2] == k[2]:
					if cual == 0:
						return q[0] - Vector3.UP * 1.05
					cual -= 1
		"p": return _vereda(k[1], float(k[2]), float(k[3]))
		"s":
			for q: Array in PaisSitios.puntos():
				if q[3].get("s", "") == k[1] and (k.size() < 3 or q[2] == k[2]):
					return q[0] - Vector3.UP * 1.15
			if k.size() > 2:
				return place("s:" + k[1])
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


static var _pasos := {}           ## barrio -> metros caminando desde el encuentro a cada punto de vereda

## Punto de la vereda a `m` metros caminando del encuentro, para el lado de `g` grados (0 = este, 90 = sur).
static func _vereda(z: String, m: float, g: float) -> Vector3:
	var w: Ward = ShibuyaPlan.wards[z]
	var gr := ShibGraph.of(w)
	var c := w.at(w.info.meet.x, w.info.meet.z, 0.0)
	if not _pasos.has(z):
		var d := PackedFloat32Array()
		d.resize(gr.ped.size())
		d.fill(-1.0)
		var q := PackedInt32Array([gr.nearest_ped(c)])
		d[q[0]] = 0.0
		var i := 0
		while i < q.size():
			var a := q[i]
			i += 1
			var ws: PackedInt32Array = gr.ways[a]
			for e in range(0, ws.size(), 2):
				if d[ws[e]] < 0.0:
					d[ws[e]] = d[a] + gr.ped[a].distance_to(gr.ped[ws[e]])
					q.append(ws[e])
		_pasos[z] = d
	var ds: PackedFloat32Array = _pasos[z]
	var o := Vector2(w.info.meet.x, w.info.meet.z)
	var dir := Vector2.from_angle(deg_to_rad(g))
	var best := gr.nearest_ped(c)
	var bs := INF
	for i in ds.size():
		if ds[i] < 0.0:
			continue
		var v := gr.ped[i] - o
		var s := absf(ds[i] - m) / maxf(m, 20.0) + (1.0 - v.normalized().dot(dir)) * 0.8
		if s < bs:
			bs = s
			best = i
	return gr.spot(best)

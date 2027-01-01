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
## "yo" es quien juega: lo suyo es lo que trae Ella o Él (src/people/gente.gd); en una partida vieja, nada.
func cast(who: String) -> Dictionary:
	if who == "yo":
		var k := Gente.prota(Life.s.look)
		return Gente.LISTA[k] if k != "" else {"name": Life.s.name, "sex": Life.s.look.get("sex", "m"), "hair": int(Life.s.look.get("hair", 0))}
	return book().cast.get(who, {})
## Conjunto que se le eligio a alguien de la historia desde el telefono; vacio = el suyo.
func ropa(who: String) -> Dictionary:
	if who == "yo":
		var a := Look.anime(Life.s.look)
		return {"a_body": a.body, "a_hair": a.hair, "hair": int(Life.s.look.get("hair", 0))}
	return rec().get("ropa", {}).get(who, {})
## Pasa a jugar con Ella o con Él. La plata, la casa, la historia y todo lo demas siguen igual.
func encarnar(id: String) -> void:
	var l := Gente.look(id)
	l.acc = Life.s.look.get("acc", l.acc)
	Life.s.look = l
	Life.look_changed.emit()
func vestir(who: String, cuerpo: String) -> void: _elige(who, {"a_body": cuerpo})
## Peinado y su color (lugar en Look.ANIME_HAIRS). El propio vuelve con su color de siempre.
func peinar(who: String, pelo: String, color: int) -> void:
	_elige(who, {"a_hair": pelo, "hair": -1 if pelo == cast(who).get("a_hair", "") else color})


func _elige(who: String, que: Dictionary) -> void:
	if who == "yo":
		var l: Dictionary = Life.s.look
		if que.has("a_body"):
			l.a_body = que.a_body
			l.a_de = l.outfit
			for k: String in ["top", "bottom", "shoes"]: l[k] = ""      # cada conjunto con sus colores
		else:
			l.a_hair = que.a_hair
			l.hair_style = 0
			l.hair = que.hair if que.hair >= 0 else cast(who).get("hair", 0)
		Life.look_changed.emit()
		return
	var r: Dictionary = rec().get_or_add("ropa", {})
	var o: Dictionary = r.get(who, {})
	for k: String in que:
		if str(que[k]) in ["", "-1"] or k != "hair" and que[k] == cast(who).get(k, ""):
			o.erase(k)
		else:
			o[k] = que[k]
	if o.is_empty():
		r.erase(who)
	else:
		r[who] = o


func done(id: String) -> bool: return id in rec().done
func marca(m: String) -> bool: return Look.years(Life.s.look) >= 18 if m == "adulto" else m in rec().marcas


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
## v:local · t:barrio:rubro · y:barrio:puesto · k:barrio (punto de encuentro) · m:barrio:accion de un monumento[:cual] · w:barrio:x:z[:grados hacia donde mira] ·
## p:barrio:metros:grados (vereda a la que se llega caminando desde el encuentro) · s:sitio famoso[:accion] · c:x:z (ciudad) · i:x:z (isla) ·
## b:metros (banquina del puente de Ciudad Neon, contando desde la ciudad).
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
				if (q[3].get("s", "") == k[1] or q[3].get("a", "") == k[1]) and (k.size() < 3 or q[2] == k[2]):
					return q[0] - Vector3.UP * 1.15
			if k.size() > 2:
				return place("s:" + k[1])
		"w":
			var w: Ward = ShibuyaPlan.wards[k[1]]
			return w.at(float(k[2]), float(k[3]), 0.14)
		"c": return Vector3(float(k[1]), 0.14, float(k[2]))
		"b":
			ViaPlan.ensure()
			var r: Dictionary = ViaPlan.roads.puente
			var i := clampi((r.at as PackedFloat32Array).bsearch(float(k[1])), 1, r.pts.size() - 2)
			var f: Vector3 = ((r.pts[i + 1] - r.pts[i - 1]) * Vector3(1, 0, 1)).normalized()
			return r.pts[i] + Vector3(-f.z, 0, f.x) * 7.0 + Vector3.UP * 0.05
		"i": return Vector3(float(k[1]), ViaPlan.IY + 0.02, float(k[2]))
	push_error("Lugar de la historia desconocido: " + key)
	return Vector3.ZERO


## Hacia la calle.
static func _face(v: Dictionary) -> Vector3: return Vector3(-sin(v.yaw), 0, -cos(v.yaw))


## Hacia donde mira alguien parado ahi (de espaldas al local); vacio si el lugar no tiene frente.
static func facing(key: String) -> Vector3:
	var k := key.split(":")
	var v: Dictionary = {}
	if k[0] == "w" and k.size() > 4:
		var g := deg_to_rad(float(k[4]))
		return Vector3(cos(g), 0, sin(g))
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


static var _pasos := {}           ## barrio -> {punto de la calle: metros caminando desde el encuentro}


## Punto a `m` metros caminando del encuentro, para el lado de `g` grados (0 = este, 90 = sur). En la vereda, o contra el borde donde no hay.
static func _vereda(z: String, m: float, g: float) -> Vector3:
	var w: Ward = ShibuyaPlan.wards[z]
	var gr := ShibGraph.of(w)
	var c := w.at(w.info.meet.x, w.info.meet.z, 0.0)
	var s := gr.astar
	if not _pasos.has(z):
		var n0 := s.get_closest_point(c)
		var d := {n0: 0.0}
		var q := PackedInt64Array([n0])
		var i := 0
		while i < q.size():
			var p := q[i]
			i += 1
			for e in s.get_point_connections(p):
				var x: float = d[p] + s.get_point_position(p).distance_to(s.get_point_position(e))
				if x < d.get(e, INF) - 0.5:
					d[e] = x
					q.append(e)
		_pasos[z] = d
	var dir := Vector2.from_angle(deg_to_rad(g))
	var best := c
	var bs := INF
	for i: int in _pasos[z]:
		var p := s.get_point_position(i)
		var v := Vector2(p.x - c.x, p.z - c.z)
		var k: float = absf(_pasos[z][i] - m) / maxf(m, 20.0) + (1.0 - v.normalized().dot(dir)) * 0.8 + (0.25 if i < 1000 else 0.0)      # en una cuadra, no en el medio del cruce
		if k < bs:
			bs = k
			best = p
	return orilla(w, best)


## Del eje de la calle a donde se puede estar parado: la vereda mas cercana, o el borde si es un callejon.
static func orilla(w: Ward, p: Vector3) -> Vector3:
	var e := w.nearest_street(p)
	var st: Dictionary = w.streets[e[0]]
	var gr := ShibGraph.of(w)
	if not gr.ped.is_empty():
		var v := gr.spot(gr.nearest_ped(p))
		if Vector2(v.x - p.x, v.z - p.z).length() < float(st.w) * 0.5 + 5.0:
			return v
	var b := borde(st, p, 1.0)
	return w.at(b.x - w.origin.x, b.z - w.origin.z, 0.05)


## Contra el cordon, del lado `lado`, siguiendo la calle.
static func borde(st: Dictionary, p: Vector3, lado: float) -> Vector3:
	var q: PackedVector3Array = st.pts
	var k := 0
	for i in q.size():
		if q[i].distance_squared_to(p) < q[k].distance_squared_to(p):
			k = i
	var d := ((q[mini(k + 1, q.size() - 1)] - q[maxi(k - 1, 0)]) * Vector3(1, 0, 1)).normalized()
	return p + Vector3(-d.z, 0, d.x) * lado * maxf(float(st.w) * 0.5 - 0.9, 0.0)

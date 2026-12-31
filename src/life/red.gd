class_name LifeRed
extends RefCounted
## Tanzaku, la red social del pais: publicaciones de vecinos, locales y gente de la historia, y las de quien juega.
## Se arma sola con las horas del juego y con lo que va pasando (clima, estacion, eventos del dia, episodios); no necesita conexion.

const MAX := 90
const EMPTY := {"h": -1, "posts": [], "sigo": ["akai", "familia24", "gatos"], "seg": 3.0, "mios": 0, "vistos": 0, "usados": {}}


func rec() -> Dictionary:
	if not Life.s.get("red") is Dictionary:
		Life.s["red"] = EMPTY.duplicate(true)
	return Life.s.red


func book() -> Dictionary: return Life.data.red
func cuenta(id: String) -> Dictionary: return book().cuentas.get(id, {})
func sigue(id: String) -> bool: return id in rec().sigo
func existe(id: String) -> bool: return not cuenta(id).has("cap") or Life.story.done(cuenta(id).cap)
func usuario() -> String: return String(Life.s.name).to_lower().replace(" ", "_")
func seguidores() -> int: return int(rec().seg)


func seguir(id: String) -> void:
	var r := rec()
	if id in r.sigo:
		r.sigo.erase(id)
	else:
		r.sigo.append(id)
	Life.touch()


## Al abrir la aplicacion (y cada hora) se pone al dia: lo que se publico mientras tanto, como mucho dos dias atras.
func on_hour() -> void: al_dia()


func al_dia() -> void:
	var r := rec()
	var ahora := int(Life.s.minutes / 60.0)
	var h := maxi(int(r.h) + 1, ahora - 48)
	if int(r.h) < 0:
		h = maxi(ahora - 14, 0)
	while h <= ahora:
		_hora(h)
		h += 1
	r.h = maxi(ahora, int(r.h))
	_crece()


func _hora(h: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash([Life.s.seed, h, "red"])
	var hd := h % 24
	var d := h / 24
	if hd == 7:
		var c: String = Life.forecast(d, 3)
		_pone("tiempo", book().tiempo.get(c, book().tiempo.clear), h, g)
	if hd == 12 and d % 2 == 0:
		var zonas: Array = Life.story.chapters().map(func(c: Dictionary) -> String: return c.zone)
		var n: Array = book().noticias
		_pone("akai", String(n[(d / 2) % n.size()]).replace("El {zona}", "{zona}").replace("{zona}", zonas[g.randi() % zonas.size()]), h, g)
	if hd == 10 and d == Life.day():
		for e: String in Life.events.today():
			_pone("akai", "Hoy: %s. De %02d a %02d h. %s" % [LifeEvents.KINDS[e][0], LifeEvents.KINDS[e][2], int(LifeEvents.KINDS[e][3]) % 24, LifeEvents.KINDS[e][4]], h, g, {"ir": e})
	var m := h * 60.0
	var g2 := RandomNumberGenerator.new()
	g2.seed = hash([Life.s.seed, h, "hechos"])
	if Life.tifon(m) > 0.0 and Life.tifon(m - 60.0) <= 0.0 and not Life._manda():
		_pone("akai", "Llegó el tifón. Trenes con demora, vuelos cancelados y negocios con la persiana baja hasta que pase.", h, g2)
	var va: Array[String] = []; var vuelve: Array[String] = []      # apagones de verdad, y cuando terminan, tambien
	for z: String in ShibuyaPlan.infos:
		var hay := Life.corte(z, m).x > 0.03
		if hay != (Life.corte(z, m - 60.0).x > 0.03): (va if hay else vuelve).append(String(ShibuyaPlan.infos[z].name))
	if not va.is_empty(): _pone("akai", "Sin luz en %s: cayó un rayo y ya hay cuadrillas trabajando." % Cronica.junta(va), h, g2)
	if not vuelve.is_empty(): _pone("akai", "Volvió la luz en %s." % Cronica.junta(vuelve), h, g2)
	var cuantas := 0 if g.randf() < (0.75 if hd < 6 else 0.35) else 1
	for i in cuantas:
		var o := _posibles(h, hd, d)
		if not o.is_empty():
			var k: int = o[g.randi() % o.size()]
			var p: Dictionary = book().posts[k]
			rec().usados[str(k)] = h
			_pone(p.de, String(p.t).replace("{hora}", "%02d:%02d" % [hd, g.randi() % 60]), h, g, {"f": p.f} if p.has("f") else {})


## Lo que cada uno podria escribir a esa hora: ni repetido hace poco, ni adelantado a la historia.
func _posibles(h: int, hd: int, d: int) -> Array:
	var o := []
	var u: Dictionary = rec().usados
	var clima: String = Life.forecast(d, hd / 3)
	for k in book().posts.size():
		var p: Dictionary = book().posts[k]
		if h - int(u.get(str(k), -9999)) < 24 * 21 or not existe(p.de):
			continue
		if p.has("cap") and not Life.story.done(p.cap) or p.has("hasta") and Life.story.done(p.hasta):
			continue
		if p.has("h") and (hd < int(p.h[0]) or hd >= int(p.h[1])) or p.has("w") and not clima in p.w:
			continue
		if p.has("s") and not Life.season() in p.s.map(func(x: float) -> int: return int(x)):
			continue
		o.append(k)
		if p.has("cap") and not u.has(str(k)):      # lo de la gente que ya conociste sale antes
			o.append(k)
			o.append(k)
	return o


func _pone(de: String, t: String, h: int, g: RandomNumberGenerator, mas := {}) -> void:
	var base := 900.0 if cuenta(de).get("of", false) else 60.0
	var p := {"id": Life.uid(), "de": de, "t": t, "at": h * 60.0 + g.randi() % 58, "l": 0.0, "tope": floorf(base * g.randf_range(0.3, 2.4)), "mg": false, "com": []}
	p.merge(mas)
	var n := g.randi() % 4
	var c: Array = book().comentarios.gen
	var quien: Array = book().cuentas.keys().filter(func(x: String) -> bool: return existe(x) and x != de and not cuenta(x).get("of", false))
	for i in n:
		p.com.append([quien[g.randi() % quien.size()], c[g.randi() % c.size()]])
	_guarda(p)


func _guarda(p: Dictionary) -> void:
	var l: Array = rec().posts
	var i := 0
	while i < l.size() and float(l[i].at) > float(p.at):
		i += 1
	l.insert(i, p)
	if l.size() > MAX:      # se van las mas viejas de los demas; las propias quedan
		for k in range(l.size() - 1, -1, -1):
			if l[k].de != "yo":
				l.remove_at(k)
				break


## Los me gusta llegan de a poco: casi todos en las primeras horas.
func _crece() -> void:
	for p: Dictionary in rec().posts:
		var h := maxf(Life.s.minutes - float(p.at), 0.0) / 60.0
		p.l = floorf(float(p.tope) * (1.0 - exp(-h / 5.0)))
		while p.has("cola") and not p.cola.is_empty() and h >= float(p.cola[0][0]):
			var c: Array = p.cola.pop_front()
			p.com.append([c[1], c[2]])


func gustar(p: Dictionary) -> void:
	p.mg = not p.mg
	if p.mg and Life.data.npcs.has(p.de) and int(p.get("dio", 0)) == 0:      # un detalle, una sola vez por publicacion
		p["dio"] = 1
		Life.social.add(p.de, 0.4, 0.0)
	Life.touch()


func comentar(p: Dictionary, t: String) -> void:
	t = t.strip_edges().left(140)
	if t == "":
		return
	p.com.append(["yo", t])
	if p.de != "yo" and not cuenta(p.de).get("of", false):
		if not p.has("cola"):
			p["cola"] = []
		if p.cola.is_empty() and randf() < 0.7:
			p.cola.append([(Life.s.minutes - float(p.at)) / 60.0 + randf_range(0.1, 0.8), p.de, ["Jajaja, gracias.", "¡Gracias por pasar!", "Cuando quieras venís.", "Te leo siempre.", "Eso mismo pensé.", "Un abrazo."].pick_random()])
		if Life.data.npcs.has(p.de):
			Life.social.add(p.de, 0.6, 0.2)
	Life.touch()


## Publica quien juega. La foto queda aparte, chica; suma seguidores segun la reputacion y las ganas que le ponga.
func publicar(t: String, foto := "") -> Dictionary:
	t = t.strip_edges().left(200)
	if t == "" and foto == "":
		return {}
	var r := rec()
	var hoy: int = r.posts.filter(func(p: Dictionary) -> bool: return p.de == "yo" and Life.s.minutes - float(p.at) < 1440.0).size()
	var gana := 1.0 / (1.0 + hoy)      # publicar todo el dia cansa
	var p := {"id": Life.uid(), "de": "yo", "t": t, "at": Life.s.minutes, "l": 0.0, "mg": false, "com": [], "cola": [],
		"tope": floorf((3.0 + float(r.seg) * randf_range(0.25, 0.6)) * (1.6 if foto != "" else 1.0) * (0.4 + 0.6 * gana))}
	if foto != "":
		p["foto"] = foto
	var amigos: Array = Life.data.npcs.keys().filter(func(x: String) -> bool: return float(Life.social.rec(x).f) >= 15.0) + book().cuentas.keys().filter(func(x: String) -> bool: return cuenta(x).has("cap") and existe(x))
	if amigos.is_empty():
		amigos = ["mora", "yui", "rinko"]
	amigos.shuffle()
	var frases: Array = book().comentarios.yo.duplicate() + (book().comentarios.foto if foto != "" else [])
	if foto != "" and not Life.story.over() and Life.story.done("a01"):
		frases += book().comentarios.vacio
	frases.shuffle()
	for i in mini(randi_range(1, 3), amigos.size()):
		p.cola.append([0.15 + i * randf_range(0.4, 1.4), amigos[i], frases[i]])
	r.seg = float(r.seg) + (1.0 + Life.s.rep * 0.12 + float(r.seg) * 0.02) * gana * (1.5 if foto != "" else 1.0)
	r.mios = int(r.mios) + 1
	_guarda(p)
	Life.stat("tanzaku")
	Life.touch()
	return p


func borrar(p: Dictionary) -> void:
	if p.has("foto") and String(p.foto).begins_with(Life.dir + "tz_"):
		DirAccess.remove_absolute(p.foto)
	rec().posts.erase(p)
	Life.touch()


## Publicacion de otro jugador conectado.
func recibir(uid: String, nombre: String, t: String, foto: String) -> void:
	_guarda({"id": Life.uid(), "de": "@" + uid, "n": nombre.left(24), "t": t.left(200), "at": Life.s.minutes, "l": 0.0, "tope": 12.0, "mg": false, "com": [], "foto": foto})
	Life.touch()


## Copia chica de una foto, para que el celular no tenga que abrir la original cada vez.
func achicar(ruta: String) -> String:
	var im := Image.load_from_file(ruta) if FileAccess.file_exists(ruta) else null
	if im == null:
		return ""
	return guardar_foto(im)


func guardar_foto(im: Image) -> String:
	var w := im.get_width()
	var h := mini(im.get_height(), int(w * 0.62))
	im = im.get_region(Rect2i(0, (im.get_height() - h) / 2, w, h))
	im.convert(Image.FORMAT_RGB8)
	im.resize(480, int(480.0 * h / w), Image.INTERPOLATE_LANCZOS)
	var out := Life.dir + "tz_%d_%d.jpg" % [Life.slot, Life.uid()]
	return out if im.save_jpg(out, 0.78) == OK else ""


func nuevas() -> int:
	var n := 0
	for p: Dictionary in rec().posts:
		if p.de != "yo" and float(p.at) > float(rec().vistos) and float(p.at) <= Life.s.minutes and (sigue(p.de) or String(p.de).begins_with("@")):
			n += 1
	return n


func ver() -> void: rec().vistos = Life.s.minutes


static func hace(m: float) -> String:
	return "ahora" if m < 2.0 else "%d min" % int(m) if m < 60.0 else "%d h" % int(m / 60.0) if m < 1440.0 else "%d d" % int(m / 1440.0)

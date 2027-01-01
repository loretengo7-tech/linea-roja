class_name LifeMado
extends LifeRed
## Mado (窓, ventana), la red de fotos: lo que la gente del pais ve por la camara del celular. Las cuentas y a quien se sigue son las mismas que en Tanzaku.
## Las fotos se sacaron adentro del juego (tests/dev/fotografo.gd); las «vivas» las saca alguien que anda cerca, en el momento (src/open/foto_viva.gd).

const VIVAS := 5                  ## cuantas de esas se guardan
## La ruleta: -1 es el auto, que no sale nunca (y las bases lo dicen).
const PREMIOS := [-1.0, 0.0, 2.0, 0.5, 10.0, 0.0, 5.0, 1.0]


func rec() -> Dictionary:
	if not Life.s.get("mado") is Dictionary:
		Life.s["mado"] = EMPTY.duplicate(true)
	return Life.s.mado


func book() -> Dictionary: return Life.data.mado
func sigue(id: String) -> bool: return Life.red.sigue(id)
func seguir(id: String) -> void: Life.red.seguir(id)
func lugar(p: Dictionary) -> String: return ShibuyaPlan.infos.get(p.get("z", ""), {}).get("name", "")


func al_dia() -> void:
	if int(rec().h) < 0:      # la primera vez ya hay cosas para mirar
		var g := RandomNumberGenerator.new()
		g.seed = hash([Life.s.seed, "mado"])
		var ahora := int(Life.s.minutes / 60.0)
		for i in range(8, 0, -1):
			_una(ahora - i * 5, g)
		rec().h = ahora
	super()


func _hora(h: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash([Life.s.seed, h, "mado"])
	if g.randf() < (0.02 if posmod(h, 24) < 7 else 0.11):
		_una(h, g)


func _una(h: int, g: RandomNumberGenerator) -> void:
	var o := _posibles(h, posmod(h, 24), maxi(h, 0) / 24)
	if o.is_empty():
		return
	var k: int = o[g.randi() % o.size()]
	var p: Dictionary = book().posts[k]
	rec().usados[str(k)] = h
	_pone(p.de, p.t, h, g, {"f": p.f, "z": p.get("z", ""), "com": p.get("c", []).filter(func(x: Array) -> bool: return existe(x[0])).duplicate(true)})


## Una foto que alguien acaba de sacar cerca de quien juega. Las viejas se borran del disco.
func viva(de: String, t: String, foto: String, z: String, com: Array) -> void:
	_guarda({"id": Life.uid(), "de": de, "t": t, "at": Life.s.minutes - 1.0, "l": 0.0, "tope": floorf(randf_range(20.0, 160.0)), "mg": false, "com": com, "foto": foto, "z": z, "viva": true})
	rec()["ult"] = Life.s.minutes
	var v: Array = rec().posts.filter(func(p: Dictionary) -> bool: return p.get("viva", false))
	for p: Dictionary in v.slice(VIVAS):
		DirAccess.remove_absolute(p.foto)
		rec().posts.erase(p)
	Life.touch()


func toca_viva() -> bool: return Life.s.minutes - float(rec().get("ult", -9999.0)) > 300.0


## Lo de los dos ultimos dias, una por cuenta: primero la gente que se sigue.
func momentos() -> Array:
	var ya := {}
	for p: Dictionary in rec().posts:
		if not p.de in ya and p.de != "yo" and float(p.at) <= Life.s.minutes and Life.s.minutes - float(p.at) < 2880.0:
			ya[p.de] = p
	var l: Array = ya.values().filter(func(p: Dictionary) -> bool: return sigue(p.de)) + ya.values().filter(func(p: Dictionary) -> bool: return not sigue(p.de))
	return l.slice(0, 12)


func puede_girar() -> bool: return int(rec().get("giro", -1)) != Life.day()


## Un giro por dia. Devuelve el gajo y paga en efectivo.
func girar() -> int:
	if not puede_girar():
		return 1
	rec()["giro"] = Life.day()
	var i := randi_range(1, PREMIOS.size() - 1)
	Life.s.cash += PREMIOS[i]
	Life.touch()
	return i

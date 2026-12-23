class_name ShibActs
extends RefCounted
## Lo que se hace en Shibuya: puestos, expendedoras, templo, grua de peluches, pachinko, purikura, karaoke, cine, cafe manga, sento, cartas... y como llegar.

const YATAI := [
	["Yatai de ramen «Rojo Akai»", "Comer ramen en el puesto", ["r_shoyu", "r_miso", "r_tantan", "gyoza", "egg_aji", "beer", "ramune"]],
	["Yatai de takoyaki «Tako Tako»", "Comer takoyaki en el puesto", ["takoyaki", "okonomi", "taiyaki", "karaage", "ramune", "melon_soda"]],
	["Yatai de oden y sake «Abuela Umi»", "Comer oden en el puesto", ["oden", "yakitori", "nabe", "onigiri", "sake", "umeshu", "tea"]],
]
const VEND := [
	["Expendedora de bebidas", ["water", "tea", "cola", "melon_soda", "ramune", "energy", "coffee"]],
	["Expendedora de café y sopa", ["coffee", "latte", "tea", "r_shoyu", "matcha"]],
	["Expendedora de antojos", ["snack", "chocolate", "onigiri", "melonpan", "icecream", "juice"]],
	["Expendedora de cápsulas", ["capsule_toy", "cards", "omamori", "fan"]],
]
const FORTUNE := [
	["大吉 · Gran fortuna", "Hoy todo te sale. Animate a pedir lo que querés.", -26.0], ["中吉 · Buena fortuna", "Lo que empezaste va a florecer despacio.", -18.0], ["小吉 · Pequeña fortuna", "Una alegría chiquita te espera a la vuelta de la esquina.", -14.0],
	["吉 · Fortuna", "Alguien que querés está pensando en vos.", -16.0], ["末吉 · Fortuna futura", "Todavía no, pero ya falta poco.", -10.0], ["凶 · Mala fortuna", "Atá el papelito en el templo y dejá la mala suerte acá.", -6.0],
]
## Cartas originales: [nombre, rareza 0-3, color].
const CARDS := [
	["Zorro de papel", 0, "d8783c"], ["Farol dormido", 0, "e8b04a"], ["Gato de la estación", 0, "8a94a8"], ["Paraguas travieso", 0, "7a5ab0"], ["Ramen eterno", 0, "d04a2a"], ["Tren de medianoche", 0, "3a6ab0"],
	["Rana del charco", 0, "4a9a5a"], ["Tambor de fiesta", 0, "b03a3a"], ["Pez de feria", 0, "e87a4a"], ["Viento de bambú", 0, "5aa87a"], ["Campanita fūrin", 0, "7ac0d8"], ["Daruma tuerto", 0, "c8302a"],
	["Piloto Raiden", 1, "4a7ae0"], ["Hoshino en escena", 1, "f07ab8"], ["Maestra del té", 1, "7aa04a"], ["Corredora nocturna", 1, "e04a2a"], ["Detective Neko", 1, "6a6a90"], ["Guardián de piedra", 1, "8a8a80"], ["Bruja del konbini", 1, "9a5ad0"],
	["Dragón del cruce", 2, "30b0a0"], ["Raiden Cero", 2, "3a50e8"], ["Reina de los cerezos", 2, "f0a0c8"], ["Espíritu del río", 2, "4ab8f0"],
	["Luna Roja", 3, "ff3a2a"],
]
const RARE := ["Común", "Rara", "Épica", "Legendaria"]
const ODDS := [0.72, 0.21, 0.06, 0.01]

var world: OpenWorld
var acts: WorldActions


func _init(a: WorldActions, w: OpenWorld) -> void:
	acts = a
	world = w


# ---------------------------------------------------------------- lugares

static func fixtures(w: OpenWorld) -> void:
	w.add_fixture(Transit.TRAIN + Vector3.UP, "Tren a Shibuya", "travel", {}, 4.0)
	w.add_fixture(Transit.HIGHWAY + Vector3.UP, "Ir a Shibuya por la autopista", "highway", {}, 11.0)
	w.add_fixture(ShibuyaPlan.arrival() + Vector3.UP, "Tren a la ciudad", "travel", {}, 5.0)
	for e: Array in ShibuyaPlan.exits():
		w.add_fixture(e[0] + Vector3.UP, "Salir de Shibuya", "travel", {}, 9.0)
		w.add_fixture(e[0] + Vector3.UP, "Volver a la ciudad por la autopista", "highway", {}, 12.0)
	var at := func(v: Array) -> Vector3: return ShibuyaPlan.at(float(v[0]), float(v[1]), 0.14)
	for v: Array in ShibuyaPlan.data.yatai:
		var f := Vector3(cos(v[2]), 0, sin(v[2]))
		w.add_fixture(at.call(v) + f * 1.35 + Vector3.UP, YATAI[int(v[3])][1], "yatai", {"k": int(v[3]), "face": atan2(f.x, f.z)}, 1.9)
	for v: Array in ShibuyaPlan.data.vend:
		var f := Vector3(cos(v[2]), 0, sin(v[2]))
		w.add_fixture(at.call(v) + f * 0.75 + Vector3.UP, VEND[int(v[3]) % VEND.size()][0], "vend_jp", {"k": int(v[3]) % VEND.size()}, 1.15)
	for v: Array in ShibuyaPlan.data.extra:
		var p: Vector3 = at.call([v[1], v[2]]) + Vector3(cos(v[3]), 0, sin(v[3])) * 1.0 + Vector3.UP
		match v[0]:
			"jp_santuario": w.add_fixture(p, "Rezar en el altar ($1)", "shrine", {}, 1.8)
			"jp_perro": w.add_fixture(p, "Foto con el perro fiel", "loyal_dog", {}, 2.6)
			"jp_piedras": w.add_fixture(p, "Mirar el jardín", "garden_jp", {}, 1.6)


## Devuelve falso si la accion no es de aca.
func run(act: String, d: Dictionary, v: Dictionary) -> bool:
	var ui := world.ui
	match act:
		"travel": ui.open("travel", {})
		"highway": _highway()
		"yatai":
			var y: Array = YATAI[d.k]
			ui.open("shop", {"type": "fastfood", "name": y[0], "stock": y[2], "eat": true})
		"vend_jp": ui.open("shop", {"type": "vending", "name": VEND[d.k][0], "stock": VEND[d.k][1]})
		"shrine": _shrine()
		"loyal_dog":
			acts.perform("vsign", 3.0, 3.0, func() -> void:
				Life.needs.add("stress", -12.0)
				Life.deed.emit("viewpoint", {})
				_together("Se sacaron la foto donde todos se encuentran")
				Life.notify("Foto con el perro fiel", "El punto de encuentro más famoso del barrio.", "good"))
		"garden_jp": acts.perform("think", 3.5, 6.0, func() -> void:
			Life.needs.add("stress", -12.0)
			Life.notify("Un minuto de calma", "Entre las piedras no se oye el cruce.", "good"))
		"cats":
			if _pay(8.0, "Café de gatos"):
				acts.perform("floor", 6.0, 30.0, func() -> void:
					Life.needs.add("stress", -30.0)
					Life.needs.add("comfort", 10.0)
					AudioManager.ui("cat", -6.0)
					_together("Mimaron gatos toda la tarde")
					Life.notify(["Mochi se te durmió encima", "Kuro te ronronea", "Sora te robó el asiento"].pick_random(), "Bajó mucho tu estrés.", "good"))
		"gacha": _gacha()
		"claw": _claw()
		"rhythm":
			if _pay(2.0, "Juego de ritmo"):
				acts._playing("arcade", d, "beat", {"title": "Taiko Neón", "rounds": 34}, func(s: float) -> void: _score("rhythm_best", s, 12.0, {"style": 4.0, "fitness": 2.0}))
		"photo":
			if _pay(5.0, "Purikura"):
				acts.perform("heart" if world.net.duo.online() else "vsign", 3.4, 8.0, func() -> void:
					AudioManager.ui("shutter", -6.0)
					Life.bag.add("player", "photo_strip")
					Life.needs.add("stress", -14.0)
					_together("Tienen su tira de fotos juntos")
					Life.notify("Tira de fotos lista", "Con brillitos y ojos enormes. Está en tu mochila: se puede regalar.", "good"))
		"pachinko":
			if _pay(4.0, "Bolitas de pachinko"):
				acts._playing("arcade", d, "pachinko", {"title": "Pachinko Sakura", "rounds": 12}, _pachinko_prize)
		"karaoke":
			if _pay(12.0, "Sala de karaoke"):
				acts._playing("sing", {}, "beat", {"title": "Karaoke: seguí la canción", "rounds": 40}, func(s: float) -> void:
					Life.needs.add("stress", -22.0)
					_together("Cantaron a dúo")
					_score("karaoke_best", s, 45.0, {"style": 7.0}))
		"mangaroom":
			if _pay(8.0, "Cubículo de manga"):
				_rest("read", 120.0, func() -> void:
					Life.needs.add("stress", -26.0)
					Life.needs.add("energy", 14.0)
					Life.gain("style", 5.0)
					Life.notify("Dos tomos de un tirón", "Leíste dos horas en tu cubículo, con bebida libre.", "good"))
		"cinema": _cinema(v)
		"sento":
			if _pay(6.0, "Baño público"):
				_rest("", 50.0, func() -> void:
					Life.needs.shower()
					Life.needs.add("stress", -34.0)
					Life.needs.add("energy", 8.0)
					Life.notify("Como nuevo", "Agua caliente frente al Fuji y un té helado a la salida.", "good"))
		"song":
			world.doing.begin({"a": "clap_dance" if world.walker.human.knows("clap_dance") else "clap", "at": "here", "m": 6.0, "fx": {"stress": -9.0}, "fxn": "note", "snd": "guitar"}, "song", {})
			_together("Fueron a un recital")
		"listen": world.doing.begin({"a": "groove", "at": "here", "m": 5.0, "fx": {"stress": -8.0}, "xp": {"style": 1.0}, "fxn": "note", "snd": "piano"}, "listen", {})
		"cards": ui.open("cards", {})
		"koban": _koban()
		_: return false
	return true


func _pay(v: float, why: String) -> bool:
	if Life.bank.pay(v, why):
		return true
	Life.notify("No alcanza la plata", why + " cuesta " + Life.money(v), "bad")
	return false


## Si la pareja esta al lado, el plan suma a la relacion.
func _together(why: String) -> void:
	if world.net.duo.partner_at().distance_to(world.walker.global_position) < 8.0:
		Life.duo.bond(3.0)
		Life.notify(why, "Suma a la relación.", "good")


func _score(key: String, s: float, minutes: float, xp: Dictionary) -> void:
	if s < 0.0:
		return
	Life.advance(minutes)
	Life.needs.add("stress", -8.0 - s * 10.0)
	for k: String in xp:
		Life.gain(k, float(xp[k]) * (0.4 + s))
	if s > float(Life.s.get(key, 0.0)):
		Life.s[key] = s
		Life.notify("Nuevo récord", "%d puntos" % int(s * 1000.0), "good")


func _rest(anim: String, minutes: float, done: Callable) -> void:
	acts.busy = true
	if anim != "":
		world.walker.act(anim, 1.6, Callable())
		await world.get_tree().create_timer(1.4).timeout
	await world.ui.fade(func() -> void:
		Life.advance(minutes)
		world.sky.snap(Life.hour(), Life.weather()), 1.0)
	acts.busy = false
	done.call()


func _shrine() -> void:
	if not _pay(1.0, "Ofrenda"):
		return
	acts.perform("pray", 4.0, 4.0, func() -> void:
		AudioManager.ui("bell", -8.0)
		if int(Life.s.get("omikuji", -1)) == Life.day():
			Life.needs.add("stress", -5.0)
			Life.notify("Pediste un deseo", "El papel de la fortuna es uno por día.")
			return
		Life.s["omikuji"] = Life.day()
		var f: Array = FORTUNE[randi() % FORTUNE.size()]
		Life.needs.add("stress", f[2])
		Life.notify(f[0], f[1], "good" if f[2] < -8.0 else "warn"))


# ---------------------------------------------------------------- premios

## Un peluche o figura para la casa principal; si no hay casa o lugar, queda en el deposito para colocarlo despues.
func _prize(id: String) -> void:
	var h: String = Life.s.home
	var e := Life.estate.add_piece(h, id) if h != "" else {}
	if e.is_empty():
		Life.estate.depot().append({"id": id, "tint": ""})
		Life.notify("Premio: " + Life.data.furniture[id].name, "Quedó en tu depósito: colocalo desde Decorar.", "good")
	else:
		Life.notify("Premio: " + Life.data.furniture[id].name, "Ya está en %s." % Life.estate.info(h).name, "good")
	Life.touch()


func _gacha() -> void:
	if not _pay(4.0, "Gachapon"):
		return
	acts.perform("arcade", 2.0, 1.0, func() -> void:
		if randf() < 0.12:
			_prize("jp_figura%d" % (randi() % 6))
		elif Life.bag.add("player", "capsule_toy"):
			Life.notify(["Salió un gatito astronauta", "Salió un onigiri con cara", "Salió un farol de llavero", "Salió un robot diminuto", "Salió una ranita con paraguas", "Salió un zorro dormido"].pick_random(), "Guardaste la cápsula en la mochila."))


func _claw() -> void:
	if not _pay(2.0, "Grúa de peluches"):
		return
	acts._playing("arcade", {}, "claw", {"title": "Grúa de peluches", "rounds": 3}, func(s: float) -> void:
		Life.advance(6.0)
		Life.needs.add("stress", -6.0)
		if s > 0.6:
			_prize(["jp_peluche0", "jp_peluche1", "jp_peluche2", "jp_peluche3", "teddy"].pick_random())
		elif s > 0.25:
			Life.bag.add("player", "capsule_toy")
			Life.notify("Cayó un muñequito", "Está en tu mochila.", "good")
		else:
			Life.notify("Se resbaló", "La garra aflojó justo antes de la salida."))


func _pachinko_prize(s: float) -> void:
	if s < 0.0:
		return
	Life.advance(10.0)
	Life.needs.add("stress", -8.0)
	if s > 0.75:
		_prize(["jp_maneki", "jp_peluche2"].pick_random())
	elif s > 0.35:
		var k: String = ["chocolate", "cards", "omamori"].pick_random()
		Life.bag.add("player", k)
		Life.notify("Cambiaste las bolitas", "Te llevás: " + Life.data.items[k].name, "good")
	else:
		Life.notify("Casi", "Entraron pocas bolitas. Los premios son cosas, no plata.")


# ---------------------------------------------------------------- cine

func _cinema(v: Dictionary) -> void:
	var o := []
	for i in Tele.ANIME.size():
		var id: String = Tele.ANIME[i]
		if id != "avisos" and Tele.ANIME.find(id) == i:
			o.append([Tele.NAMES.get(id, id), _film.bind(v.id, "anime", i)])
	if Tele.has_free():
		o.append(["Función de animé libre", _film.bind(v.id, "libre", 0)])
	world.ui.choose("Cine Akai", "¿Qué función? La entrada cuesta $14.", o)


func _film(id: String, ch: String, i: int) -> void:
	if not _pay(14.0, "Entrada de cine"):
		return
	var it := world.insides.current()
	if it == null:
		return
	world.tele.tune(id, ch, false, i)
	for f: Dictionary in it.records:
		if f.id == "jp_pantalla_cine":
			world.doing.begin({"a": "idle2", "sit": "watch", "at": "seat", "gap": 3.0, "m": 9.0, "fx": {"stress": -9.0, "comfort": 3.0}}, "cinema", {"piece": f, "home": it.id})
			break
	_together("Fueron al cine")
	Life.notify("Empieza la función", "Tocá Pantalla completa para verla entera.")


# ---------------------------------------------------------------- cartas

static func album() -> Dictionary:
	if not Life.s.get("cards") is Dictionary:
		Life.s["cards"] = {}
	return Life.s.cards


## Abre un sobre: cinco cartas, con una rara asegurada.
static func open_pack() -> Array:
	var o := []
	var al := album()
	for k in 5:
		var u := randf()
		var r := 0
		while r < 3 and u > ODDS[r]:
			u -= ODDS[r]
			r += 1
		r = maxi(r, 1) if k == 4 else r
		var l := range(CARDS.size()).filter(func(i: int) -> bool: return CARDS[i][1] == r)
		var i: int = l.pick_random()
		al[str(i)] = int(al.get(str(i), 0)) + 1
		o.append(i)
	Life.touch()
	return o


# ---------------------------------------------------------------- comisaria

func _koban() -> void:
	var o := []
	for e: Array in [["Ramen", "ramen"], ["Animé y figuras", "anime"], ["Karaoke", "karaoke"], ["Cine", "cine"], ["Baño público", "sento"], ["Ropa", "clothes"], ["Inmobiliaria", "realty"], ["Banco", "bank"]]:
		o.append([e[0], func() -> void:
			var q := CityPlan.nearest_venue(world.walker.global_position, e[1])
			if not q.is_empty():
				world.set_target(q.name, q.out)
				Life.notify("Seguí la línea hasta " + q.name, ShibuyaPlan.address(q.out) if ShibuyaPlan.here(q.out) else "Queda en la otra ciudad.", "good")])
	world.ui.choose("Kōban", "«Buenas. ¿Qué estás buscando?»", o)


# ---------------------------------------------------------------- viajes

## Pasa a la otra ciudad manejando.
func _highway() -> void:
	var back := world.in_shibuya()
	if world.fleet.driving == null or world.jobs.active():
		Life.notify("Ahora no podés salir a la autopista", "Terminá el turno o subite a un auto.", "warn")
		return
	world.ui.choose("Autopista 246", "Son 18 minutos hasta %s." % ("la ciudad" if back else "Shibuya"), [["Ir", drive_over]])


func drive_over() -> void:
	var v := world.fleet.driving
	if v == null:
		return
	acts.busy = true
	AudioManager.ui("wind", -8.0)
	await world.ui.fade(func() -> void:
		var xf := way_in(not world.in_shibuya())
		world._load_around(xf.origin)
		world.fleet.place(v, xf)
		Life.advance(18.0)
		world.sky.snap(Life.hour(), Life.weather()), 0.8)
	acts.busy = false
	Life.notify("Llegaste a " + ("Shibuya" if world.in_shibuya() else "Akai Yoru"), "Acá se maneja por la izquierda." if world.in_shibuya() else Life.time_text())


## Donde aparece el auto al salir de la autopista.
static func way_in(to_shibuya: bool) -> Transform3D:
	if not to_shibuya:
		return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(660.0, 0.1, 197.55))
	for e: Array in ShibuyaPlan.exits():
		if e[1].begins_with("Ruta 246") and e[0].x < ShibuyaPlan.ORIGIN.x:
			var f: Vector3 = e[2]
			var at: Vector3 = e[0] + f * 14.0 + Vector3(f.z, 0, -f.x) * 2.6
			at.y = ShibuyaPlan.height(at.x, at.z) + 0.1
			return Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), at)
	return Transform3D(Basis.IDENTITY, ShibuyaPlan.arrival())

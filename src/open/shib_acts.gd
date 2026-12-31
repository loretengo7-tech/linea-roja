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
## Objetos de la calle que se usan (tools/objetos_japon.py): texto, accion, cuanto adelante, radio.
const JAPON := {
	"gacha": ["Girar una cápsula (¥600)", "gacha", 0.9, 0.8], "kakigori": ["Comprar raspado y dulces de feria", "feria", 1.7, 1.8], "oden": ["Comer oden en el carrito", "feria", 1.8, 1.8], "carrito": ["Comer ramen en el carrito", "feria", 1.6, 1.8],
	"sombrilla": ["Tomar matcha bajo la sombrilla", "feria", 1.3, 1.9], "taiko": ["Tocar el tambor taiko", "taiko", 1.1, 1.5], "daruma": ["Pedir un deseo al daruma", "suerte", 1.0, 1.1], "neko": ["Tocar la patita del gato de la suerte", "suerte", 1.2, 1.2],
	"tanuki": ["Saludar al tanuki", "suerte", 0.9, 1.0], "jizo": ["Saludar a los jizō", "suerte", 0.9, 1.2], "kitsune": ["Saludar al zorro guardián", "suerte", 1.0, 1.2], "buzon": ["Mandar una postal", "carta", 0.8, 0.9],
}
const FERIA := {
	"kakigori": ["Puesto de feria «Verano»", ["kakigori", "taiyaki", "dango", "takoyaki", "ramune", "melon_soda"]], "oden": ["Carrito de oden «Luna llena»", ["oden", "yakitori", "onigiri", "gyoza", "sake", "tea"]],
	"carrito": ["Ramen ambulante «Flauta»", ["r_shoyu", "r_miso", "r_tantan", "gyoza", "egg_aji", "ramune"]], "sombrilla": ["Casa de té al aire libre", ["matcha", "dango", "taiyaki", "melonpan", "tea"]],
	"p_fideos": ["Yakisoba del festival", ["yakisoba", "gyoza", "ramune", "beer"]], "p_manzanas": ["Manzanas acarameladas", ["manzana_caramelo", "dango", "melonpan"]], "p_pulpo": ["Takoyaki del festival", ["takoyaki", "ramune", "tea"]],
	"p_hielo": ["Raspado de hielo", ["kakigori", "melon_soda", "ramune"]], "p_algodon": ["Algodón de azúcar", ["algodon", "dango", "taiyaki"]], "p_brochettes": ["Parrilla del festival", ["yakitori", "onigiri", "beer", "sake"]],
	"p_bebidas": ["Bebidas frías", ["ramune", "melon_soda", "tea", "matcha"]], "p_taiyaki": ["Taiyaki caliente", ["taiyaki", "dango", "matcha"]],
}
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
	w.add_fixture(Transit.TRAIN + Vector3.UP, "Trenes a Tokio", "travel", {}, 4.0)
	for id: String in ShibuyaPlan.WARDS:
		fixtures_of(w, id)
	for q: Array in PaisSitios.puntos():
		w.add_fixture(q[0], q[1], q[2], q[3], q[4])


static var _put: Dictionary = {}
## Cosas para usar en la calle de un barrio. Las de un lugar lejano se suman al llegar.
static func fixtures_of(w: OpenWorld, id: String) -> void:
	if _put.get(id, 0) == w.get_instance_id():
		return
	_put[id] = w.get_instance_id()
	if true:
		var wd: Ward = ShibuyaPlan.wards[id]
		w.add_fixture(wd.arrival() + Vector3.UP, "Tomar el tren", "travel", {}, 5.0)
		var at := func(v: Array) -> Vector3: return wd.at(float(v[0]), float(v[1]), 0.14)
		for v: Array in wd.data.yatai:
			var f := Vector3(cos(v[2]), 0, sin(v[2]))
			w.add_fixture(at.call(v) + f * 1.35 + Vector3.UP, YATAI[int(v[3])][1], "yatai", {"k": int(v[3]), "face": atan2(f.x, f.z)}, 1.9)
		for v: Array in wd.data.vend:
			var f := Vector3(cos(v[2]), 0, sin(v[2]))
			w.add_fixture(at.call(v) + f * 0.75 + Vector3.UP, VEND[int(v[3]) % VEND.size()][0], "vend_jp", {"k": int(v[3]) % VEND.size()}, 1.15)
		for v: Array in wd.data.extra:
			var p: Vector3 = at.call([v[1], v[2]]) + Vector3(cos(v[3]), 0, sin(v[3])) * 1.0 + Vector3.UP
			match v[0]:
				"jp_santuario": w.add_fixture(p, "Rezar en el altar (¥150)", "shrine", {}, 1.8)
				"jp_perro": w.add_fixture(p, "Foto con el perro fiel", "loyal_dog", {}, 2.6)
				"jp_piedras": w.add_fixture(p, "Mirar el jardín", "garden_jp", {}, 1.6)
		for v: Array in wd.data.get("japon", []):
			if JAPON.has(v[0]):
				var j: Array = JAPON[v[0]]
				w.add_fixture(at.call([v[1], v[2]]) + Vector3(cos(v[3]), 0, sin(v[3])) * float(j[2]) + Vector3.UP, j[0], j[1], {"k": v[0]}, j[3])
		for q: Array in ShibMarks.spots(wd):
			w.add_fixture(q[0], q[1], q[2], q[3], q[4])


## Devuelve falso si la accion no es de aca.
func run(act: String, d: Dictionary, v: Dictionary) -> bool:
	var ui := world.ui
	match act:
		"travel": ui.open("travel", {})
		"meet": _meet()
		"yatai":
			var y: Array = YATAI[d.k]
			ui.open("shop", {"type": "fastfood", "name": y[0], "stock": y[2], "eat": true})
		"parador":
			match d.k:
				"local": ui.open("shop", {"type": "convenience", "name": "Mercado del parador «%s»" % d.n, "stock": Parador.STOCK})
				"comedor": ui.open("shop", {"type": "fastfood", "name": "Comedor del parador «%s»" % d.n, "stock": Parador.MENU, "eat": true})
				"bano":
					_rest("", 4.0, func() -> void:
						Life.needs.add("comfort", 14.0)
						Life.notify("Listo para seguir", "Baño limpio y gratis, como en todos los paradores.", "good"))
				"mapa": Life.notify("Ruta: " + String(d.r), Parador.que_hay(world.walker.global_position), "info")
		"feria":
			var f: Array = FERIA[d.k]
			ui.open("shop", {"type": "fastfood", "name": f[0], "stock": f[1], "eat": true})
		"peces":
			if _pay(2.0, "Pesca de peces dorados"):
				acts._playing("arcade", {}, "claw", {"title": "Pesca de peces dorados", "rounds": 3}, func(p: float) -> void:
					Life.advance(5.0)
					Life.needs.add("stress", -10.0)
					_together("Pescaron peces dorados en el festival")
					Life.notify("¡Un pez dorado!" if p > 0.5 else "Se rompió la redecilla", "Lo soltaste en el estanque del santuario." if p > 0.5 else "Es de papel: hay que ser rápido y suave.", "good"))
		"tiro":
			if _pay(3.0, "Tiro al blanco"):
				acts._playing("arcade", {}, "arcade", {"title": "Tiro al blanco"}, func(p: float) -> void:
					Life.advance(5.0)
					Life.needs.add("stress", -8.0)
					if p > 0.55: _prize(["jp_peluche0", "jp_peluche1", "jp_peluche2", "jp_peluche3", "jp_maneki"].pick_random())
					else: Life.notify("Casi", "El premio se movió, pero no se cayó."))
		"sorteo":
			if _pay(3.0, "Sorteo del festival"):
				if randf() < 0.3: _prize(["jp_peluche0", "jp_peluche2", "jp_maneki", "teddy"].pick_random())
				else:
					Life.bag.add("player", "capsule_toy")
					Life.notify("Premio consuelo", "Un muñequito. Está en tu mochila.", "good")
		"mascara": acts.perform("vsign", 3.0, 2.0, func() -> void:
			AudioManager.ui("shutter", -6.0)
			Life.needs.add("stress", -7.0)
			_together("Se probaron máscaras de zorro")
			Life.notify("Máscara de zorro", "Dicen que en los festivales, detrás de una máscara puede haber cualquiera.", "good"))
		"bon": acts.perform("dance2", 12.0, 12.0, func() -> void:
			Life.needs.add("stress", -22.0)
			_together("Bailaron bon odori bajo los faroles")
			Life.notify("Bon odori", "Bailaste en ronda con todo el barrio.", "good"))
		"taiko": acts._playing("arcade", d, "beat", {"title": "Tambor taiko", "rounds": 24}, func(s: float) -> void: _score("taiko_best", s, 6.0, {"style": 3.0, "fitness": 3.0}))
		"suerte": acts.perform("pray", 2.0, 2.0, func() -> void:
			Life.needs.add("stress", -6.0)
			Life.notify({"daruma": "Pediste un deseo al daruma", "neko": "El gato de la suerte te saluda", "tanuki": "El tanuki te desea buenos negocios", "jizo": "Saludaste a los jizō del camino", "kitsune": "El zorro guardián te mira"}.get(d.k, "Buena suerte"), ["Cuando se cumpla, volvé a pintarle el otro ojo.", "Dicen que trae buena fortuna.", "Seguís tu camino más liviano."].pick_random(), "good"))
		"carta": acts.perform("think", 2.0, 2.0, func() -> void:
			Life.needs.add("stress", -5.0)
			var wd := ShibuyaPlan.of(world.walker.global_position)
			Life.notify("Mandaste una postal", "Con el sello de %s." % (wd.info.name if wd else "Japón"), "good"))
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
			if Look.minor():
				Life.notify("Solo para mayores", "El salón pide 18 años.", "warn")
			elif _pay(4.0, "Bolitas de pachinko"):
				acts._playing("arcade", d, "pachinko", {"title": "Pachinko Sakura", "rounds": 12}, _pachinko_prize)
		"karaoke":
			if _pay(12.0, "Sala de karaoke"):
				acts._playing("sing", {}, "beat", {"title": "Karaoke: seguí la canción", "rounds": 40}, func(s: float) -> void:
					Life.needs.add("stress", -22.0)
					_together("Cantaron a dúo")
					_score("karaoke_best", s, 45.0, {"style": 7.0}))
		"mangaroom": ui.open("mangacafe", {"name": v.get("name", "Café manga")})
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
		"deck_up":
			if _pay(float(d.cost), "Entrada al mirador"):
				_ride(d, true)
		"deck_down": _ride(d, false)
		"scope": _scope(float(d.yaw))
		"bell":
			if _pay(2.0, "Campana del templo"):
				acts.perform("reach" if world.walker.human.knows("reach") else "pray", 2.2, 3.0, func() -> void:
					AudioManager.at(world, "bell", world.walker.global_position, 2.0, 0.42)
					Life.needs.add("stress", -10.0)
					_together("Hicieron sonar la campana del templo")
					Life.notify("Un golpe de campana", "Suena grave y tarda en apagarse.", "good"))
		"amulet":
			if _pay(6.0, "Amuleto"):
				Life.bag.add("player", "omamori")
				Life.notify("Amuleto omamori", "Está en tu mochila. Dicen que da suerte y también se puede regalar.", "good")
		"ema":
			if _pay(4.0, "Tablilla de deseos"):
				acts.perform("write" if world.walker.human.knows("write") else "think", 3.4, 6.0, func() -> void:
					Life.needs.add("stress", -9.0)
					_together("Colgaron un deseo juntos")
					Life.notify("Colgaste tu deseo", ["Que la lluvia no nos agarre sin paraguas.", "Un año más de rutas y ramen.", "Que siempre haya lugar para estacionar.", "Volver acá con la misma persona."].pick_random(), "good"))
		"toytrain":
			acts.perform("work_mid", 4.0, 2.0, func() -> void:
				Life.needs.add("stress", -7.0)
				_together("Manejaron la maqueta de trenes")
				Life.notify("Jefe de estación", "Le diste toda la potencia: la formación salió del túnel a los tumbos.", "good"))
			for n: Node in world.get_tree().root.find_children("*", "ShibDiorama", true, false):
				(n as ShibDiorama).boost = 14.0
		"mark_photo":
			acts.perform("heart" if world.net.duo.online() else "vsign", 3.0, 3.0, func() -> void:
				AudioManager.ui("shutter", -6.0)
				Life.needs.add("stress", -9.0)
				Life.deed.emit("viewpoint", {})
				_together("Se sacaron una foto con %s" % d.n)
				var h := Life.hour()
				Life.notify("Foto con %s" % d.n, "Salió con toda la noche atrás." if h < 4.5 or h > 19.5 else "Salió con la luz del amanecer." if h < 8.0 else "Salió con el atardecer atrás." if h > 16.5 else "Salió con un cielo hermoso.", "good"))
		"vuelos": world.ui.open("vuelos", d)
		"sello": _sello(d.s)
		"feed":
			if _pay(d.get("v", 2.0), d.n):
				acts.perform("wave", 3.0, 3.0, func() -> void:
					Life.needs.add("stress", -11.0)
					_together(d.t)
					Life.notify(d.n, d.t, "good"))
		"onsen_pies":
			_rest("sit", 20.0, func() -> void:
				Life.needs.add("stress", -20.0)
				Life.needs.add("comfort", 25.0)
				Life.notify("Pies al agua caliente", "Los monos ni se inmutaron.", "good"))
		"crane":
			acts.perform("pray", 4.0, 5.0, func() -> void:
				Life.needs.add("stress", -10.0)
				_together("Dejaron una grulla de papel")
				Life.notify("Grulla de papel", "La dejaste junto a miles más. Un rato de silencio.", "good"))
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


## Ascensor de un monumento: fundido y se aparece del otro lado.
func _ride(d: Dictionary, up: bool) -> void:
	acts.busy = true
	AudioManager.at(world, "lift", world.walker.global_position, -6.0)
	await world.ui.fade(func() -> void:
		world.teleport(d.to, float(d.yaw)), 0.7)
	acts.busy = false
	if up:
		Life.needs.add("stress", -14.0)
		Life.deed.emit("viewpoint", {})
		_together("Subieron al mirador de la Torre Akai")
		Life.notify("Mirador de la Torre Akai", "Ciento cuarenta y seis metros. Desde acá se ve hasta el puente.", "good")


## Mira por el telescopio: la camara se acerca de a poco y barre el horizonte.
func _scope(yaw: float) -> void:
	acts.busy = true
	var c := Camera3D.new()
	world.add_child(c)
	c.global_position = world.walker.global_position + Vector3(sin(yaw), 0, cos(yaw)) * 0.9 + Vector3.UP * 1.62
	c.far = 7000.0
	var back := world.get_viewport().get_camera_3d()
	c.attributes = back.attributes if back else null
	c.make_current()
	var t := world.create_tween()
	t.tween_method(func(k: float) -> void:
		c.fov = lerpf(48.0, 9.0, smoothstep(0.0, 0.3, k)) if k < 0.7 else lerpf(9.0, 48.0, smoothstep(0.75, 1.0, k))
		c.rotation = Vector3(-0.07 - 0.03 * sin(k * TAU), yaw + PI + sin((k - 0.5) * PI) * 0.55, 0.0), 0.0, 1.0, 8.0)
	await t.finished
	if is_instance_valid(back) and c.current:
		back.make_current()
	c.queue_free()
	Life.needs.add("stress", -6.0)
	acts.busy = false


## Un sello por cada lugar famoso. Completar el cuaderno tiene premio, una sola vez.
func _sello(id: String) -> void:
	var c: Dictionary = Life.s.get("sellos", {})
	var s: Dictionary = {}
	for e: Dictionary in Pais.sitios:
		if e.id == id:
			s = e
	var total := Pais.sitios.size() - Aeropuerto.lista().size()
	if c.has(id):
		Life.notify(s.n, "%s Ya tenés este sello (%d de %d)." % [s.t, c.size(), total])
		return
	acts.perform("phone_text", 2.0, 2.0, func() -> void:
		c[id] = Life.day()
		Life.s["sellos"] = c
		AudioManager.ui("bell", -8.0)
		Life.needs.add("stress", -12.0)
		_together("Llegaron a %s" % s.n)
		Life.deed.emit("sello", {"s": id})
		Life.notify("%s · %s" % [s.n, s.jp], "%s Sello %d de %d." % [s.t, c.size(), total], "good")
		if c.size() == total and not Life.s.get("sellos_premio", false):
			Life.s["sellos_premio"] = true
			Life.bank.earn(20000.0, "Cuaderno de viaje completo")
			Life.notify("Recorriste todo Japón", "Completaste el cuaderno: %s de premio." % Life.money(20000.0), "good"))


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
	world.ui.choose("Cine Akai", "¿Qué función? La entrada cuesta ¥2.100.", o)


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
				Life.notify("Seguí la línea hasta " + q.name, CityPlan.address(q.block, q.out), "good")])
	world.ui.choose("Kōban", "«Buenas. ¿Qué estás buscando?»", o)


# ---------------------------------------------------------------- encuentro de autos

## Playa de la isla: de noche se juntan los tuneados. Mostrar el auto propio suma reputacion una vez por noche.
func _meet() -> void:
	var v := world.fleet.driving
	var h := Life.hour()
	if h > 5.0 and h < 19.0:
		Life.notify("Todavía no llegó nadie", "Los autos se juntan de noche, desde las 19.", "warn")
		return
	if v == null:
		acts.perform("clap", 4.0, 10.0, func() -> void:
			Life.needs.add("stress", -14.0)
			_together("Pasaron la noche mirando autos en la isla")
			Life.notify("Qué máquinas", "Charlaste de motores un rato largo.", "good"))
		return
	var night := Life.day() if h >= 19.0 else Life.day() - 1
	if int(Life.s.get("meet_day", -9)) == night:
		Life.notify("Ya lo mostraste esta noche", "Volvé mañana con algo nuevo.")
		return
	Life.s["meet_day"] = night
	var c: Dictionary = world.fleet.rec()
	var q := clampf(Life.garage.value(c) / 1000.0, 5.0, 400.0)
	AudioManager.ui("shutter", -4.0)
	Life.add_rep(snappedf(3.0 + sqrt(q), 1.0))
	Life.gain("driving", 6.0)
	Life.notify("Todos sacaron el celular", "%s se llevó las fotos de la noche." % Life.garage.title(c), "good")
